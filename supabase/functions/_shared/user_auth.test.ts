// Run with: deno test --allow-env supabase/functions/_shared/user_auth_test.ts
//
// ported from CashAlert: functions that need the signed-in user check the token themselves, so a token
// from our own login (HS256) and one from Supabase Auth (ES256) both work. Extended 2026-12-05 with
// the review fixes (session liveness, key rotation, non-user tokens, timeouts, missing migration).

import { assertEquals, assertRejects } from "https://deno.land/std@0.224.0/assert/mod.ts";

import { mintAccessToken } from "./phone_login.ts";
import { authenticatedUser, type UserAuthDeps } from "./user_auth.ts";

const SECRET = "test-secret-at-least-32-characters-long!!";
const USER = "11111111-1111-1111-1111-111111111111";
const NOW = Date.now();

const enc = (o: unknown) => btoa(JSON.stringify(o)).replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_");
const b64 = (bytes: Uint8Array) =>
  btoa(String.fromCharCode(...bytes)).replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_");

async function supabaseKeys(kid = "kid-1") {
  const pair = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"]);
  const jwk = { ...(await crypto.subtle.exportKey("jwk", pair.publicKey)), kid, alg: "ES256", use: "sig" };
  const sign = async (payload: Record<string, unknown>, signKid = kid) => {
    const input = `${enc({ alg: "ES256", typ: "JWT", kid: signKid })}.${enc(payload)}`;
    const sig = new Uint8Array(
      await crypto.subtle.sign({ name: "ECDSA", hash: "SHA-256" }, pair.privateKey, new TextEncoder().encode(input)),
    );
    return `${input}.${b64(sig)}`;
  };
  return { jwks: { keys: [jwk] }, sign };
}

function request(token?: string): Request {
  return new Request("https://x/functions/v1/f", { headers: token ? { Authorization: `Bearer ${token}` } : {} });
}

const ACCOUNT = { id: USER, phone: "919876543210", created_at: "2026-11-01T00:00:00Z" };

function deps(overrides: Partial<UserAuthDeps> = {}, account: Record<string, unknown> | null = ACCOUNT) {
  const calls = { fallback: 0, lookups: 0, alive: [] as [string, boolean][] };
  const base: UserAuthDeps = {
    secret: SECRET,
    jwks: () => Promise.resolve({ keys: [] }),
    account: (id) => {
      calls.lookups++;
      return Promise.resolve(account && account.id === id ? account as never : null);
    },
    fallback: () => {
      calls.fallback++;
      return Promise.resolve(null);
    },
    sessionAlive: (id, isOurs) => {
      calls.alive.push([id, isOurs]);
      return Promise.resolve(true);
    },
    now: () => NOW,
  };
  return { deps: { ...base, ...overrides }, calls };
}

const claims = {
  sub: USER,
  role: "authenticated",
  aud: "authenticated",
  session_id: "sb-session",
  exp: Math.floor(NOW / 1000) + 600,
};
const ours = (secret = SECRET) =>
  mintAccessToken({
    secret,
    issuer: "i",
    userId: USER,
    phone: "919876543210",
    sessionId: "s",
    method: "otp",
    now: NOW,
  });

Deno.test("our own login's token: accepted, account read for phone, email and sign-up date", async () => {
  const { deps: d, calls } = deps();
  assertEquals(await authenticatedUser(request(await ours()), d), {
    id: USER,
    phone: "919876543210",
    email: undefined,
    created_at: "2026-11-01T00:00:00Z",
  });
  assertEquals(calls, { fallback: 0, lookups: 1, alive: [["s", true]] });
});

Deno.test("Supabase Auth's token (ES256): accepted against the published public key", async () => {
  const keys = await supabaseKeys();
  const { deps: d, calls } = deps({ jwks: () => Promise.resolve(keys.jwks) });
  assertEquals((await authenticatedUser(request(await keys.sign(claims)), d))?.id, USER);
  assertEquals(calls.fallback, 0);
  assertEquals(calls.alive, [["sb-session", false]]);
});

Deno.test("refused: no token, expired, wrong signature, another role, forged HS256, banned or missing account", async () => {
  const keys = await supabaseKeys();
  const impostor = await supabaseKeys(); // same kid, different private key
  const { deps: d, calls } = deps({ jwks: () => Promise.resolve(keys.jwks) });
  assertEquals(await authenticatedUser(request(), d), null);
  assertEquals(await authenticatedUser(request("Bearer"), d), null);
  assertEquals(
    await authenticatedUser(request(await keys.sign({ ...claims, exp: Math.floor(NOW / 1000) - 1 })), d),
    null,
  );
  assertEquals(await authenticatedUser(request(await impostor.sign(claims)), d), null);
  assertEquals(await authenticatedUser(request(await keys.sign({ ...claims, role: "service_role" })), d), null);
  assertEquals(calls.fallback, 0);
  // A forged HS256 token goes to Supabase Auth's own check (in case our secret were wrong), which refuses it.
  assertEquals(await authenticatedUser(request(await ours(SECRET + "x")), d), null);
  assertEquals(calls.fallback, 1);
  const banned = deps({ jwks: () => Promise.resolve(keys.jwks) }, { ...ACCOUNT, banned: true });
  assertEquals(await authenticatedUser(request(await keys.sign(claims)), banned.deps), null);
  const missing = deps({ jwks: () => Promise.resolve(keys.jwks) }, null);
  assertEquals(await authenticatedUser(request(await keys.sign(claims)), missing.deps), null);
});

Deno.test("another real algorithm goes to Supabase Auth's own check; 'none' and garbage are refused outright", async () => {
  const { deps: d, calls } = deps();
  const rs = `${enc({ alg: "RS256", typ: "JWT" })}.${enc(claims)}.c2ln`;
  const none = `${enc({ alg: "none", typ: "JWT" })}.${enc(claims)}.`;
  assertEquals(await authenticatedUser(request(none), d), null);
  assertEquals(await authenticatedUser(request("garbage"), d), null);
  assertEquals(calls.fallback, 0);
  assertEquals(await authenticatedUser(request(rs), d), null);
  assertEquals(calls.fallback, 1);
  assertEquals(calls.lookups, 0);
});

Deno.test("a signed-out or ended session is refused, as auth.getUser() did", async () => {
  const keys = await supabaseKeys();
  const { deps: d } = deps({ jwks: () => Promise.resolve(keys.jwks), sessionAlive: () => Promise.resolve(false) });
  assertEquals(await authenticatedUser(request(await keys.sign(claims)), d), null);
  assertEquals(await authenticatedUser(request(await ours()), d), null);
});

Deno.test("the session check failing is an error (500), not a refusal (401)", async () => {
  const { deps: d } = deps({ sessionAlive: () => Promise.reject(new Error("db down")) });
  const token = await ours();
  await assertRejects(() => authenticatedUser(request(token), d));
});

Deno.test("a token without a session id: Supabase Auth's own check decides", async () => {
  const keys = await supabaseKeys();
  const { session_id: _ignored, ...noSession } = claims;
  const { deps: d, calls } = deps({ jwks: () => Promise.resolve(keys.jwks) });
  assertEquals(await authenticatedUser(request(await keys.sign(noSession)), d), null);
  assertEquals([calls.fallback, calls.alive.length], [1, 0]);
});

Deno.test("a Supabase key we have not cached (a rotation): Supabase Auth's own check decides, as today", async () => {
  const cached = await supabaseKeys("kid-old");
  const rotated = await supabaseKeys("kid-new");
  const { deps: d, calls } = deps({
    jwks: () => Promise.resolve(cached.jwks),
    fallback: () => {
      calls.fallback++;
      return Promise.resolve({ id: USER, phone: "919876543210" });
    },
  });
  assertEquals((await authenticatedUser(request(await rotated.sign(claims)), d))?.id, USER);
  assertEquals(calls.fallback, 1);
});

Deno.test("public keys unreachable: falls back to Supabase Auth's own check, as before", async () => {
  const keys = await supabaseKeys();
  const { deps: d, calls } = deps({
    jwks: () => Promise.reject(new Error("offline")),
    fallback: () => {
      calls.fallback++;
      return Promise.resolve({ id: USER, phone: "919876543210" });
    },
  });
  assertEquals((await authenticatedUser(request(await keys.sign(claims)), d))?.id, USER);
  assertEquals(calls.fallback, 1);
});

Deno.test("without the login secret configured, HS256 tokens go to Supabase Auth's own check", async () => {
  const { deps: d, calls } = deps({ secret: "" });
  assertEquals(await authenticatedUser(request(await ours()), d), null);
  assertEquals(calls.fallback, 1);
});

Deno.test("the account lookup failing (not 'no such account') is an error, so the function answers 500, not 401", async () => {
  // The app reads a 401 from these functions as "signed out"; a passing admin-API outage must not
  // send a paying user back to the sign-in screen.
  const { deps: d } = deps({ account: () => Promise.reject(new Error("admin api down")) });
  const token = await ours();
  await assertRejects(() => authenticatedUser(request(token), d));
});

Deno.test("functions deployed before the migration (no session check in the database yet): Supabase Auth decides", async () => {
  const keys = await supabaseKeys();
  const { deps: d, calls } = deps({
    jwks: () => Promise.resolve(keys.jwks),
    sessionAlive: () => Promise.resolve(null),
  });
  assertEquals(await authenticatedUser(request(await keys.sign(claims)), d), null);
  assertEquals(calls.fallback, 1);
});

Deno.test("the anon or service key sent as a bearer (push pings do this) is not a user: refused, Supabase never asked", async () => {
  const keys = await supabaseKeys();
  const { deps: d, calls } = deps({ jwks: () => Promise.resolve(keys.jwks) });
  const hsAnon = `${enc({ alg: "HS256", typ: "JWT" })}.${enc({ role: "anon", iss: "supabase", exp: 4102444800 })}.c2ln`;
  const hsService = `${enc({ alg: "HS256", typ: "JWT" })}.${enc({ role: "service_role", exp: 4102444800 })}.c2ln`;
  const esAnon = await keys.sign({ role: "anon", exp: 4102444800 }, "kid-unknown");
  const rsAnon = `${enc({ alg: "RS256", typ: "JWT" })}.${enc({ role: "anon" })}.c2ln`;
  for (const token of [hsAnon, hsService, esAnon, rsAnon, "sb_publishable_abc123"]) {
    assertEquals(await authenticatedUser(request(token), d), null, token.slice(0, 20));
  }
  assertEquals([calls.fallback, calls.lookups, calls.alive.length], [0, 0, 0]);
});
