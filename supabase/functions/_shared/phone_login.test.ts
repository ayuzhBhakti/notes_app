// Run with: deno test --allow-env supabase/functions/_shared/phone_login_test.ts
//
// Our own phone login (ported from CashAlert): the OTP and the session are ours, so Supabase Auth never signs
// the user in or refreshes their token, and they are not a billed monthly active user.

import { assertEquals, assertNotEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";

import {
  ACCESS_TOKEN_SECONDS,
  base64UrlDecode,
  decideSend,
  generateOtp,
  hashIp,
  hashOtp,
  hashRefreshToken,
  isLoginAllowed,
  isTestPhone,
  MAX_FIELD_LENGTH,
  mintAccessToken,
  networkKey,
  newRefreshToken,
  normalizePhone,
  parseTestOtps,
  SEND_POLICY,
  type SendStats,
  sessionResponse,
  testOtpFor,
  verifyAccessToken,
} from "./phone_login.ts";

const SECRET = "test-secret-at-least-32-characters-long!!";
const NOW = Date.parse("2026-12-05T06:00:00Z");
const USER = "11111111-1111-1111-1111-111111111111";
const SESSION = "22222222-2222-2222-2222-222222222222";
const ISSUER = "https://wvkmrsnrrjcydocyxger.supabase.co/auth/v1";

// ---------------------------------------------------------------- phone numbers

Deno.test("normalizePhone: Indian mobile numbers in any common form become 91 + 10 digits", () => {
  for (const input of ["9876543210", "+919876543210", "919876543210", "09876543210", " 98765 43210 ", "+91-98765-43210"]) {
    assertEquals(normalizePhone(input), "919876543210", input);
  }
});

Deno.test("normalizePhone: anything that is not a 10-digit Indian mobile is refused", () => {
  for (const input of ["", "12345", "5876543210", "98765432101", "+1 415 555 0100", "abcdefghij", null, undefined, 9876543210]) {
    assertEquals(normalizePhone(input as unknown as string), null, String(input));
  }
});

// ---------------------------------------------------------------- codes and hashes

Deno.test("generateOtp: six digits, varying", () => {
  const codes = new Set(Array.from({ length: 200 }, () => generateOtp()));
  for (const code of codes) assertEquals(/^\d{6}$/.test(code), true, code);
  assertEquals(codes.size > 150, true);
});

Deno.test("hashOtp: depends on the phone, the code and the secret; never the code itself", async () => {
  const a = await hashOtp(SECRET, "919876543210", "123456");
  assertEquals(a, await hashOtp(SECRET, "919876543210", "123456"));
  assertEquals(/^[0-9a-f]{64}$/.test(a), true);
  assertNotEquals(a, await hashOtp(SECRET, "919876543211", "123456"));
  assertNotEquals(a, await hashOtp(SECRET, "919876543210", "123457"));
  assertNotEquals(a, await hashOtp(SECRET + "x", "919876543210", "123456"));
  assertEquals(a.includes("123456"), false);
});

Deno.test("hashIp and hashRefreshToken: stable, hex, and never the input", async () => {
  const ip = await hashIp(SECRET, "203.0.113.7");
  assertEquals(ip, await hashIp(SECRET, "203.0.113.7"));
  assertEquals(ip?.includes("203"), false);
  assertEquals(await hashIp(SECRET, ""), null);
  const token = newRefreshToken();
  assertEquals(/^[A-Za-z0-9_-]{43}$/.test(token), true);
  assertNotEquals(token, newRefreshToken());
  assertEquals(/^[0-9a-f]{64}$/.test(await hashRefreshToken(token)), true);
});

// ---------------------------------------------------------------- send limits

const quiet: SendStats = { lastSentAt: null, phoneLastHour: 0, phoneLastDay: 0, ipLastHour: 0, globalLastHour: 0 };

Deno.test("decideSend: a first request is sent", () => {
  assertEquals(decideSend(quiet, 5_000, NOW), { ok: true });
});

Deno.test("decideSend: a second request within 30 s waits for the rest of the 30 s", () => {
  const result = decideSend({ ...quiet, lastSentAt: new Date(NOW - 10_000).toISOString(), phoneLastHour: 1 }, 5_000, NOW);
  assertEquals(result, { ok: false, reason: "too_soon", retryAfterSeconds: 20 });
});

Deno.test("decideSend: per-phone hour and day caps, per-network cap, and the overall hourly cap", () => {
  const old = new Date(NOW - 120_000).toISOString();
  const reason = (stats: SendStats, cap = 5_000) =>
    (decideSend(stats, cap, NOW) as { reason?: string }).reason;
  assertEquals(reason({ ...quiet, lastSentAt: old, phoneLastHour: SEND_POLICY.phonePerHour }), "phone_limit");
  assertEquals(reason({ ...quiet, lastSentAt: old, phoneLastDay: SEND_POLICY.phonePerDay }), "phone_limit");
  assertEquals(reason({ ...quiet, ipLastHour: SEND_POLICY.ipPerHour }), "network_limit");
  assertEquals(reason({ ...quiet, globalLastHour: 5_000 }), "busy");
  assertEquals(decideSend({ ...quiet, globalLastHour: 4_999 }, 5_000, NOW), { ok: true });
});

// ---------------------------------------------------------------- the switch and test numbers

Deno.test("isLoginAllowed: off for everyone unless switched on; test numbers always allowed", () => {
  const config = (values: Record<string, string>) => (key: string) => values[key] ?? "";
  assertEquals(isLoginAllowed(config({}), "919876543210"), false);
  assertEquals(isLoginAllowed(config({ phone_login_enabled: "true" }), "919876543210"), true);
  assertEquals(isLoginAllowed(config({ phone_login_enabled: " TRUE " }), "919876543210"), true);
  assertEquals(isLoginAllowed(config({ phone_login_enabled: "false", phone_login_test_phones: "9876543210, 9000000001" }), "919876543210"), true);
  assertEquals(isLoginAllowed(config({ phone_login_test_phones: "9000000001" }), "919876543210"), false);
});

Deno.test("parseTestOtps: fixed codes for review and test numbers, bad entries ignored", () => {
  const map = parseTestOtps("9876543210:123456, +919000000001:000111, bad, 98765:1, 9111111111:12ab56");
  assertEquals(map.get("919876543210"), "123456");
  assertEquals(map.get("919000000001"), "000111");
  assertEquals(map.size, 2);
  assertEquals(parseTestOtps("").size, 0);
});

// ---------------------------------------------------------------- tokens

Deno.test("mintAccessToken: a Supabase-shaped HS256 token for the user's own account", async () => {
  const token = await mintAccessToken({ secret: SECRET, issuer: ISSUER, userId: USER, phone: "919876543210", sessionId: SESSION, method: "otp", now: NOW });
  const [header, payload] = token.split(".").slice(0, 2).map((part) => JSON.parse(new TextDecoder().decode(base64UrlDecode(part))));
  assertEquals(header, { alg: "HS256", typ: "JWT" });
  assertEquals(payload.sub, USER);
  assertEquals(payload.role, "authenticated");
  assertEquals(payload.aud, "authenticated");
  assertEquals(payload.iss, ISSUER);
  assertEquals(payload.phone, "919876543210");
  assertEquals(payload.session_id, SESSION);
  assertEquals(payload.iat, NOW / 1000);
  assertEquals(payload.exp, NOW / 1000 + ACCESS_TOKEN_SECONDS);
  assertEquals(payload.is_anonymous, false);
  assertEquals(payload.app_metadata, { provider: "phone", providers: ["phone"] });
});

Deno.test("verifyAccessToken: accepts our own token, refuses a forged, altered or expired one", async () => {
  const token = await mintAccessToken({ secret: SECRET, issuer: ISSUER, userId: USER, phone: "919876543210", sessionId: SESSION, method: "otp", now: NOW });
  assertEquals((await verifyAccessToken(token, SECRET, NOW + 1000))?.sub, USER);
  assertEquals(await verifyAccessToken(token, SECRET + "x", NOW + 1000), null);
  assertEquals(await verifyAccessToken(token, SECRET, NOW + (ACCESS_TOKEN_SECONDS + 1) * 1000), null);
  const [h, p, s] = token.split(".");
  const altered = JSON.parse(new TextDecoder().decode(base64UrlDecode(p)));
  altered.role = "service_role";
  const tampered = `${h}.${btoa(JSON.stringify(altered)).replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_")}.${s}`;
  assertEquals(await verifyAccessToken(tampered, SECRET, NOW + 1000), null);
  assertEquals(await verifyAccessToken("not.a.token", SECRET, NOW), null);
  assertEquals(await verifyAccessToken("", SECRET, NOW), null);
});

Deno.test("verifyAccessToken: an 'alg: none' token is refused", async () => {
  const enc = (o: unknown) => btoa(JSON.stringify(o)).replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_");
  const none = `${enc({ alg: "none", typ: "JWT" })}.${enc({ sub: USER, role: "authenticated", exp: NOW / 1000 + 60 })}.`;
  assertEquals(await verifyAccessToken(none, SECRET, NOW), null);
});

Deno.test("sessionResponse: the shape the app imports as its session", () => {
  const body = sessionResponse({ accessToken: "a.b.c", refreshToken: "r", userId: USER, phone: "919876543210", now: NOW });
  assertEquals(body, {
    access_token: "a.b.c",
    token_type: "bearer",
    expires_in: ACCESS_TOKEN_SECONDS,
    expires_at: NOW / 1000 + ACCESS_TOKEN_SECONDS,
    refresh_token: "r",
    user: { id: USER, aud: "authenticated", role: "authenticated", phone: "919876543210" },
  });
});

Deno.test("testOtpFor: a fixed code only for a number on both test lists", () => {
  const config = (values: Record<string, string>) => (key: string) => values[key] ?? "";
  const otps = { phone_login_test_otps: "9876543210:123456" };
  assertEquals(testOtpFor(config(otps), "919876543210"), null);
  assertEquals(testOtpFor(config({ ...otps, phone_login_test_phones: "9876543210" }), "919876543210"), "123456");
  assertEquals(testOtpFor(config({ phone_login_test_phones: "9876543210" }), "919876543210"), null);
});

// Ours, not CashAlert's: a test number (the store-review account) has a real session here, and
// its code is known to anyone who has read the repository, so it must never start a payment.
Deno.test("isTestPhone: a listed number in any spelling, and nothing else", () => {
  const config = (values: Record<string, string>) => (key: string) => values[key] ?? "";
  const listed = config({ phone_login_test_phones: "9876543210, 9000000001" });
  assertEquals(isTestPhone(listed, "919876543210"), true);
  assertEquals(isTestPhone(listed, "+91 98765 43210"), true);
  assertEquals(isTestPhone(listed, "9000000001"), true);
  assertEquals(isTestPhone(listed, "919876543211"), false);
  assertEquals(isTestPhone(listed, undefined), false);
  assertEquals(isTestPhone(listed, "not a number"), false);
  assertEquals(isTestPhone(config({}), "919876543210"), false);
});

Deno.test("verifyAccessToken: a validly signed token for another role or audience is refused", async () => {
  const enc = (o: unknown) => btoa(JSON.stringify(o)).replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_");
  const sign = async (payload: Record<string, unknown>) => {
    const input = `${enc({ alg: "HS256", typ: "JWT" })}.${enc(payload)}`;
    const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(SECRET), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
    const sig = new Uint8Array(await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(input)));
    return `${input}.${btoa(String.fromCharCode(...sig)).replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_")}`;
  };
  const base = { sub: USER, exp: NOW / 1000 + 60 };
  assertEquals((await verifyAccessToken(await sign({ ...base, role: "authenticated", aud: "authenticated" }), SECRET, NOW))?.sub, USER);
  assertEquals(await verifyAccessToken(await sign({ ...base, role: "service_role", aud: "authenticated" }), SECRET, NOW), null);
  assertEquals(await verifyAccessToken(await sign({ ...base, role: "authenticated", aud: "other" }), SECRET, NOW), null);
});

// ---------------------------------------------------------------- review fixes (2026-12-05)

Deno.test("networkKey: IPv4 as it is; IPv6 by its /64, so one home or phone network is one bucket", () => {
  assertEquals(networkKey("203.0.113.7"), "203.0.113.7");
  assertEquals(networkKey(" 203.0.113.7 "), "203.0.113.7");
  assertEquals(networkKey("2401:4900:1c2a:5f00:1234:5678:9abc:def0"), "2401:4900:1c2a:5f00::/64");
  assertEquals(networkKey("2401:4900:1c2a:5f00::1"), "2401:4900:1c2a:5f00::/64");
  assertEquals(networkKey("2401:4900::1"), "2401:4900:0:0::/64");
  assertEquals(networkKey("2401:4900:1C2A:5F00::abcd"), "2401:4900:1c2a:5f00::/64");
  assertEquals(networkKey("::ffff:203.0.113.7"), "203.0.113.7");
  assertEquals(networkKey(""), "");
  assertEquals(networkKey("not-an-ip"), "not-an-ip");
});

Deno.test("MAX_FIELD_LENGTH: generous for every real value (43-char tokens, 12-char Supabase tokens)", () => {
  assertEquals(MAX_FIELD_LENGTH >= 64 && MAX_FIELD_LENGTH <= 512, true);
  assertEquals(newRefreshToken().length <= MAX_FIELD_LENGTH, true);
});
