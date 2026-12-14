// The signed-in user of a request, checked here instead of by Supabase Auth. Ported from CashAlert
// (../cash_alert, _shared/user_auth.ts) unchanged in behaviour: session must be live, non-user
// tokens refused without a call, timeouts, JWKS stale-on-error.
//
// supabase.auth.getUser() asks Supabase Auth, which only knows its own sessions, so a token from
// our own login (phone-login, HS256 with the legacy JWT secret) would be refused. Here both kinds
// are checked locally:
//   - HS256: our own login's tokens, with PHONE_LOGIN_JWT_SECRET (_shared/phone_login.ts);
//   - ES256: Supabase Auth's tokens, with the project's published public keys (JWKS, cached).
// Then the account is read with the admin API (not a sign-in, so never a billed active user) for
// the phone, email and sign-up date the functions use, and a banned or deleted account is refused.
//
// Like auth.getUser(), the session behind the token must still be live (ours in login_sessions,
// Supabase's in auth.sessions: public.phone_login_session_alive), so a signed-out token is refused.
//
// Never worse than today: if the public keys cannot be fetched, the token names a key we have not
// cached (Supabase rotated its key), uses another real algorithm, carries no session id, fails our
// HS256 check (in case the secret were wrong), or the login secret is not set, Supabase Auth's own
// check decides, exactly as before. A failing account or session lookup throws (the caller answers
// 500), because the app reads a 401 as "signed out". Each lookup gives up after 5 s.

import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { base64UrlDecode, verifyAccessToken } from "./phone_login.ts";

/** The fields of Supabase's User the functions read, in the same shape (absent, not null). */
export interface AuthenticatedUser {
  id: string;
  phone?: string;
  email?: string;
  created_at?: string;
}

interface Account extends AuthenticatedUser {
  banned?: boolean;
}

interface Jwk {
  kid?: string;
  kty?: string;
  crv?: string;
  x?: string;
  y?: string;
  alg?: string;
}

export interface UserAuthDeps {
  /** PHONE_LOGIN_JWT_SECRET; empty when our login is not set up. */
  secret: string;
  jwks: () => Promise<{ keys: Jwk[] }>;
  /** The account, or null when there is none; throws when the lookup itself fails. */
  account: (userId: string) => Promise<Account | null>;
  /** Supabase Auth's own check of the token (the old way). */
  fallback: (token: string) => Promise<AuthenticatedUser | null>;
  /**
   * Whether the session is still live: ours (login_sessions) or Supabase's (auth.sessions); null when
   * the database cannot say (its function is not there yet: deployed before the migration). Throws on failure.
   */
  sessionAlive: (sessionId: string, ours: boolean) => Promise<boolean | null>;
  now: () => number;
}

const JWKS_CACHE_MS = 10 * 60_000;
const JWKS_TIMEOUT_MS = 3_000;
const LOOKUP_TIMEOUT_MS = 5_000;
let jwksCache: { at: number; value: { keys: Jwk[] } } | null = null;
let jwksPending: Promise<{ keys: Jwk[] }> | null = null;

/** [promise], or an error after [ms] (a hung lookup becomes a 500, never a wait forever). */
function within<T>(promise: PromiseLike<T>, ms: number, what: string): Promise<T> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  const timeout = new Promise<never>((_, reject) => {
    timer = setTimeout(() => reject(new Error(`${what} timeout`)), ms);
  });
  return Promise.race([Promise.resolve(promise), timeout]).finally(() => clearTimeout(timer));
}

function bearer(req: Request): string {
  return (req.headers.get("Authorization") ?? "").replace(/^Bearer\s*/i, "").trim();
}

function decodePart(part: string): Record<string, unknown> | null {
  try {
    const value = JSON.parse(new TextDecoder().decode(base64UrlDecode(part)));
    return value && typeof value === "object" ? value : null;
  } catch {
    return null;
  }
}

/** Claims of a valid, unexpired ES256 token signed by [jwk]; null otherwise. */
async function verifyEs256(token: string, jwk: Jwk, now: number): Promise<Record<string, unknown> | null> {
  const [h, p, s] = token.split(".");
  if (!s) return null;
  try {
    const key = await crypto.subtle.importKey(
      "jwk",
      { kty: "EC", crv: "P-256", x: jwk.x, y: jwk.y },
      { name: "ECDSA", namedCurve: "P-256" },
      false,
      ["verify"],
    );
    const ok = await crypto.subtle.verify(
      { name: "ECDSA", hash: "SHA-256" },
      key,
      base64UrlDecode(s),
      new TextEncoder().encode(`${h}.${p}`),
    );
    if (!ok) return null;
  } catch {
    return null;
  }
  const claims = decodePart(p ?? "");
  if (!claims || typeof claims.sub !== "string" || typeof claims.exp !== "number") return null;
  if (claims.exp * 1000 <= now) return null;
  if (claims.role !== "authenticated" || claims.aud !== "authenticated") return null;
  return claims;
}

/** The claims an ES256 token proves, null when it proves nothing, or "ask" for Supabase Auth's check. */
async function es256Claims(token: string, deps: UserAuthDeps): Promise<Record<string, unknown> | null | "ask"> {
  const kid = decodePart(token.split(".")[0] ?? "")?.kid;
  let keys: Jwk[];
  try {
    keys = (await deps.jwks()).keys ?? [];
  } catch {
    return "ask";
  }
  const jwk = keys.find((k) => k.kid === kid && k.kty === "EC" && k.crv === "P-256");
  if (!jwk) return "ask";
  return await verifyEs256(token, jwk, deps.now());
}

/** The user who sent [req], or null (no, invalid or expired token; ended session; banned or missing account). */
export async function authenticatedUser(
  req: Request,
  deps: UserAuthDeps = defaultDeps(),
): Promise<AuthenticatedUser | null> {
  const token = bearer(req);
  if (!token) return null;
  const [headerPart = "", payloadPart = ""] = token.split(".");
  const alg = decodePart(headerPart)?.alg;
  if (typeof alg !== "string" || alg.toLowerCase() === "none") return null;
  // Only a token that says it is a signed-in user can be one: the anon or service key (sent as a bearer
  // by some callers) is refused here, without asking Supabase Auth. A forged claim is caught below.
  if (decodePart(payloadPart)?.role !== "authenticated") return null;

  let claims: { sub?: unknown; session_id?: unknown } | null;
  let ours = false;
  if (alg === "HS256") {
    if (!deps.secret) return await deps.fallback(token);
    claims = await verifyAccessToken(token, deps.secret, deps.now());
    // Not ours (or our secret is wrong): Supabase Auth's own check refuses a forgery as before.
    if (!claims) return await deps.fallback(token);
    ours = true;
  } else if (alg === "ES256") {
    const result = await es256Claims(token, deps);
    if (result === "ask") return await deps.fallback(token);
    claims = result;
  } else {
    return await deps.fallback(token);
  }
  if (!claims || typeof claims.sub !== "string") return null;
  if (typeof claims.session_id !== "string" || !claims.session_id) return await deps.fallback(token);
  const alive = await deps.sessionAlive(claims.session_id, ours);
  if (alive === null) return await deps.fallback(token);
  if (!alive) return null;

  const account = await deps.account(claims.sub);
  if (!account || account.banned) return null;
  return { id: account.id, phone: account.phone, email: account.email, created_at: account.created_at };
}

/** Real dependencies: env secret, the project's JWKS (cached 10 min), the admin API, Supabase Auth. */
export function defaultDeps(client?: SupabaseClient): UserAuthDeps {
  const supabaseUrl = (Deno.env.get("SUPABASE_URL") ?? "").replace(/\/+$/, "");
  return {
    secret: (Deno.env.get("PHONE_LOGIN_JWT_SECRET") ?? "").trim(),
    jwks: async () => {
      if (jwksCache && Date.now() - jwksCache.at < JWKS_CACHE_MS) return jwksCache.value;
      // One fetch at a time; on failure, keys from an earlier fetch are still good (a rotation keeps
      // the old key published for a while), else the caller asks Supabase Auth.
      jwksPending ??= (async () => {
        try {
          const res = await fetch(`${supabaseUrl}/auth/v1/.well-known/jwks.json`, {
            signal: AbortSignal.timeout(JWKS_TIMEOUT_MS),
          });
          if (!res.ok) throw new Error(`jwks ${res.status}`);
          const value = await res.json() as { keys: Jwk[] };
          jwksCache = { at: Date.now(), value };
          return value;
        } catch (error) {
          if (jwksCache) return jwksCache.value;
          throw error;
        } finally {
          jwksPending = null;
        }
      })();
      return await jwksPending;
    },
    account: async (userId) => {
      const admin = client ?? (await serviceClient());
      const { data, error } = await within(admin.auth.admin.getUserById(userId), LOOKUP_TIMEOUT_MS, "account");
      if (error) {
        const status = (error as { status?: number }).status;
        if (status === 404) return null;
        throw new Error(`account lookup ${status ?? "error"}`);
      }
      if (!data?.user) return null;
      const u = data.user as {
        id: string;
        phone?: string;
        email?: string;
        created_at?: string;
        banned_until?: string;
        deleted_at?: string;
      };
      const banned = !!u.deleted_at || (!!u.banned_until && Date.parse(u.banned_until) > Date.now());
      return { id: u.id, phone: u.phone ?? undefined, email: u.email ?? undefined, created_at: u.created_at, banned };
    },
    fallback: async (token) => {
      const admin = client ?? (await serviceClient());
      // Any failure here is a refusal, exactly as the old auth.getUser() call answered.
      const result = await within(admin.auth.getUser(token), LOOKUP_TIMEOUT_MS, "fallback").catch(() => null);
      const user = result && !result.error ? result.data?.user : null;
      if (!user) return null;
      return {
        id: user.id,
        phone: user.phone ?? undefined,
        email: user.email ?? undefined,
        created_at: user.created_at,
      };
    },
    sessionAlive: async (sessionId, ours) => {
      const admin = client ?? (await serviceClient());
      const { data, error } = await within(
        admin.rpc("phone_login_session_alive", { p_session: sessionId, p_ours: ours }),
        LOOKUP_TIMEOUT_MS,
        "session",
      );
      const code = (error as { code?: string } | null)?.code;
      // PGRST202: no such function yet (functions deployed before the migration) — let Supabase Auth decide.
      if (code === "PGRST202") return null;
      if (error) throw new Error(`session check ${code ?? "error"}`);
      return data === true;
    },
    now: () => Date.now(),
  };
}

async function serviceClient(): Promise<SupabaseClient> {
  const { createServiceClient } = await import("./app_config.ts");
  return createServiceClient();
}
