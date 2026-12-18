// Our own phone login (owner request 2026-12-14), ported from CashAlert (../cash_alert, its D-69),
// Truecaller left out. Keep the two in step: a fix there is a fix here.
//
// Supabase bills every account that signs in or refreshes a token through Supabase Auth during a
// billing cycle (monthly active users). Here the OTP is sent and checked by our function (phone-login), and our
// function issues the session: a short-lived access token in Supabase's own format, signed with
// the project's legacy JWT secret (still trusted by every Supabase product),
// and a refresh token that only our function can renew. Supabase Auth never sees the login, so the
// user is not counted. The token carries the user's existing auth.users id, so every RLS
// policy (auth.uid()) and every table that references auth.users keeps working unchanged.
//
// The signing secret lives only in the edge-function secret PHONE_LOGIN_JWT_SECRET. It never goes
// into the app or git. OTPs, refresh tokens and IP addresses are stored only as hashes.
//
// Pure rules here, tested in phone_login_test.ts; the database side is migration
// 20261214120000_phone_login.sql, the endpoint supabase/functions/phone-login.

/** Access token lifetime: as Supabase Auth's default. */
export const ACCESS_TOKEN_SECONDS = 3600;
/** A refresh token is good for this long after its last use (sliding). */
export const REFRESH_TOKEN_DAYS = 60;
/** How long an OTP can be entered. */
export const OTP_TTL_SECONDS = 300;
/** Wrong codes allowed per OTP before it is locked. */
export const OTP_MAX_ATTEMPTS = 5;
/**
 * The refresh token just replaced still renews for this long: the reply to a renewal can be lost on
 * a phone's network, or Android can kill the app before it saves the new token, and the app then
 * renews with the old one at its next chance, often hours later on a sleeping phone (10 minutes
 * signed out 5 CashAlert users overnight on 2026-12-10). Only the immediately previous token
 * gets this: an older one is theft at once, and a thief using the previous one is caught when the
 * user's phone next renews (its token is then retired). Later than this, the session is ended.
 */
export const REFRESH_GRACE_SECONDS = 72 * 60 * 60;

/** Limits on sending OTPs, against SMS-pumping and guessing. The overall hourly cap is in app_config. */
export const SEND_POLICY = {
  cooldownSeconds: 30,
  phonePerHour: 5,
  phonePerDay: 10,
  ipPerHour: 20,
  /** Wrong codes a day for one phone, across all its codes (security review H2). */
  phoneFailsPerDay: 10,
} as const;

/** app_config keys. Everything is off until phone_login_enabled is 'true'. */
export const PHONE_LOGIN_KEYS = {
  enabled: "phone_login_enabled",
  testPhones: "phone_login_test_phones",
  testOtps: "phone_login_test_otps",
  hourlyCap: "phone_login_hourly_cap",
} as const;
export const DEFAULT_HOURLY_CAP = 5_000;

const encoder = new TextEncoder();

// ---------------------------------------------------------------- phone numbers

/** "91" + the 10-digit Indian mobile number (first digit 6-9), as auth.users.phone stores it; else null. */
export function normalizePhone(input: unknown): string | null {
  if (typeof input !== "string") return null;
  let digits = input.replace(/[\s\-()]/g, "");
  if (!/^\+?\d+$/.test(digits)) return null;
  digits = digits.replace(/^\+/, "");
  if (digits.length === 12 && digits.startsWith("91")) digits = digits.slice(2);
  else if (digits.length === 11 && digits.startsWith("0")) digits = digits.slice(1);
  return /^[6-9]\d{9}$/.test(digits) ? `91${digits}` : null;
}

/** Longest token, challenge id, phone or version accepted from a request (ours are 43 characters). */
export const MAX_FIELD_LENGTH = 256;

/**
 * The caller's network for the per-network send limit: an IPv4 address as it is, an IPv6 address by
 * its /64 (one home or mobile network hands out a whole /64, so per-address limits would not hold).
 * Review fix 2026-12-05.
 */
export function networkKey(ip: string): string {
  const value = ip.trim().toLowerCase();
  const mapped = value.match(/^::ffff:(\d+\.\d+\.\d+\.\d+)$/);
  if (mapped) return mapped[1];
  if (!value.includes(":") || !/^[0-9a-f:]+$/.test(value)) return value;
  const [head, tail = ""] = value.split("::");
  const left = head ? head.split(":") : [];
  const right = value.includes("::") && tail ? tail.split(":") : [];
  const groups = value.includes("::")
    ? [...left, ...Array(Math.max(0, 8 - left.length - right.length)).fill("0"), ...right]
    : left;
  if (groups.length !== 8) return value;
  return `${groups.slice(0, 4).map((g) => g.replace(/^0+(?=.)/, "")).join(":")}::/64`;
}

// ---------------------------------------------------------------- codes, tokens and hashes

/** Six random digits, uniformly (rejection sampling over a multiple of 10^6). */
export function generateOtp(): string {
  const limit = 4_294_000_000; // 4,294 x 10^6, the largest multiple of 10^6 below 2^32
  const buf = new Uint32Array(1);
  do crypto.getRandomValues(buf); while (buf[0] >= limit);
  return String(buf[0] % 1_000_000).padStart(6, "0");
}

function toHex(bytes: ArrayBuffer): string {
  return [...new Uint8Array(bytes)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

export function base64UrlEncode(bytes: Uint8Array): string {
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

export function base64UrlDecode(text: string): Uint8Array<ArrayBuffer> {
  const padded = text.replace(/-/g, "+").replace(/_/g, "/").padEnd(Math.ceil(text.length / 4) * 4, "=");
  const binary = atob(padded);
  return Uint8Array.from(binary, (c) => c.charCodeAt(0));
}

async function hmacKey(secret: string, usages: KeyUsage[]): Promise<CryptoKey> {
  return await crypto.subtle.importKey("raw", encoder.encode(secret), { name: "HMAC", hash: "SHA-256" }, false, usages);
}

async function hmacHex(secret: string, message: string): Promise<string> {
  const key = await hmacKey(secret, ["sign"]);
  return toHex(await crypto.subtle.sign("HMAC", key, encoder.encode(message)));
}

/** What is stored for an OTP: an HMAC of phone and code, keyed by the server secret. */
export function hashOtp(secret: string, phone: string, code: string): Promise<string> {
  return hmacHex(secret, `otp:${phone}:${code}`);
}

/** What is stored of the caller's IP, for the per-network limit; null without an IP. */
export async function hashIp(secret: string, ip: string): Promise<string | null> {
  const value = ip.trim();
  return value ? await hmacHex(secret, `ip:${value}`) : null;
}

/**
 * 32 random bytes, base64url: the refresh token the app keeps, and the challenge id of an OTP
 * request (only the app that asked for a code learns it). Only their hashes are stored.
 */
export function newRefreshToken(): string {
  return base64UrlEncode(crypto.getRandomValues(new Uint8Array(32)));
}

export async function hashRefreshToken(token: string): Promise<string> {
  return toHex(await crypto.subtle.digest("SHA-256", encoder.encode(token)));
}

// ---------------------------------------------------------------- send limits

export interface SendStats {
  /** When the last OTP for this phone was created (ISO), or null. */
  lastSentAt: string | null;
  phoneLastHour: number;
  phoneLastDay: number;
  ipLastHour: number;
  globalLastHour: number;
}

export type SendDecision =
  | { ok: true }
  | { ok: false; reason: "too_soon" | "phone_limit" | "network_limit" | "busy"; retryAfterSeconds: number };

/** Whether another OTP may be sent now. The database applies the same decision under a lock. */
export function decideSend(stats: SendStats, hourlyCap: number, now: number): SendDecision {
  const last = stats.lastSentAt ? Date.parse(stats.lastSentAt) : Number.NaN;
  if (Number.isFinite(last)) {
    const wait = Math.ceil((last + SEND_POLICY.cooldownSeconds * 1000 - now) / 1000);
    if (wait > 0) return { ok: false, reason: "too_soon", retryAfterSeconds: wait };
  }
  if (stats.phoneLastHour >= SEND_POLICY.phonePerHour || stats.phoneLastDay >= SEND_POLICY.phonePerDay) {
    return { ok: false, reason: "phone_limit", retryAfterSeconds: 3600 };
  }
  if (stats.ipLastHour >= SEND_POLICY.ipPerHour) return { ok: false, reason: "network_limit", retryAfterSeconds: 3600 };
  if (stats.globalLastHour >= hourlyCap) return { ok: false, reason: "busy", retryAfterSeconds: 300 };
  return { ok: true };
}

// ---------------------------------------------------------------- the switch and test numbers

export type ConfigReader = (key: string) => string;

function phoneList(value: string): string[] {
  return value.split(",").map((entry) => normalizePhone(entry)).filter((p): p is string => p !== null);
}

/** Our login is off for everyone until phone_login_enabled is 'true'; listed test numbers always may. */
export function isLoginAllowed(config: ConfigReader, phone: string): boolean {
  if (config(PHONE_LOGIN_KEYS.enabled).trim().toLowerCase() === "true") return true;
  return phoneList(config(PHONE_LOGIN_KEYS.testPhones)).includes(phone);
}

/** phone_login_test_otps: "9876543210:123456, ..." — fixed codes, no SMS (Play review, test phones). */
export function parseTestOtps(value: string): Map<string, string> {
  const map = new Map<string, string>();
  for (const entry of value.split(",")) {
    const [rawPhone, rawCode] = entry.split(":").map((part) => part?.trim() ?? "");
    const phone = normalizePhone(rawPhone);
    if (phone && /^\d{6}$/.test(rawCode ?? "")) map.set(phone, rawCode);
  }
  return map;
}

/**
 * The fixed test code for [phone], only when the number is on both phone_login_test_phones and
 * phone_login_test_otps (security review M4): a real user's number put on one list by mistake
 * never gets a guessable code.
 */
export function testOtpFor(config: ConfigReader, phone: string): string | null {
  if (!phoneList(config(PHONE_LOGIN_KEYS.testPhones)).includes(phone)) return null;
  return parseTestOtps(config(PHONE_LOGIN_KEYS.testOtps)).get(phone) ?? null;
}

/**
 * Whether [phone] (in any spelling) is on phone_login_test_phones. Ours, not CashAlert's: a test
 * number has a real session here and a code that is no secret, so the payment functions refuse it.
 */
export function isTestPhone(config: ConfigReader, phone: unknown): boolean {
  const normalized = normalizePhone(phone);
  return normalized !== null && phoneList(config(PHONE_LOGIN_KEYS.testPhones)).includes(normalized);
}

export function hourlyCap(config: ConfigReader): number {
  const value = Number(config(PHONE_LOGIN_KEYS.hourlyCap).trim());
  return Number.isInteger(value) && value > 0 ? value : DEFAULT_HOURLY_CAP;
}

// ---------------------------------------------------------------- tokens

/** "number": signed in with the number alone, while login_otp_required is off (phone_login_number.ts). */
export type LoginMethod = "otp" | "test" | "exchange" | "number";

export interface MintInput {
  secret: string;
  /** https://<project>.supabase.co/auth/v1, as Supabase Auth's own tokens. */
  issuer: string;
  userId: string;
  phone: string;
  sessionId: string;
  method: LoginMethod;
  now: number;
}

/** An access token in Supabase Auth's format (HS256), so the Data API and RLS treat it as the user's. */
export async function mintAccessToken(input: MintInput): Promise<string> {
  const iat = Math.floor(input.now / 1000);
  const header = { alg: "HS256", typ: "JWT" };
  const payload = {
    aud: "authenticated",
    exp: iat + ACCESS_TOKEN_SECONDS,
    iat,
    iss: input.issuer,
    sub: input.userId,
    phone: input.phone,
    role: "authenticated",
    aal: "aal1",
    amr: [{ method: input.method === "test" ? "otp" : input.method, timestamp: iat }],
    session_id: input.sessionId,
    is_anonymous: false,
    app_metadata: { provider: "phone", providers: ["phone"] },
    user_metadata: {},
  };
  const signingInput = `${base64UrlEncode(encoder.encode(JSON.stringify(header)))}.${
    base64UrlEncode(encoder.encode(JSON.stringify(payload)))
  }`;
  const key = await hmacKey(input.secret, ["sign"]);
  const signature = new Uint8Array(await crypto.subtle.sign("HMAC", key, encoder.encode(signingInput)));
  return `${signingInput}.${base64UrlEncode(signature)}`;
}

export interface AccessClaims {
  sub: string;
  role: string;
  aud?: string;
  phone?: string;
  session_id?: string;
  exp: number;
}

/** The claims of a valid, unexpired HS256 token signed with [secret]; null for anything else. */
export async function verifyAccessToken(token: string, secret: string, now = Date.now()): Promise<AccessClaims | null> {
  const parts = typeof token === "string" ? token.split(".") : [];
  if (parts.length !== 3 || !parts[2]) return null;
  try {
    const header = JSON.parse(new TextDecoder().decode(base64UrlDecode(parts[0])));
    if (header?.alg !== "HS256") return null;
    const key = await hmacKey(secret, ["verify"]);
    const valid = await crypto.subtle.verify("HMAC", key, base64UrlDecode(parts[2]), encoder.encode(`${parts[0]}.${parts[1]}`));
    if (!valid) return null;
    const claims = JSON.parse(new TextDecoder().decode(base64UrlDecode(parts[1]))) as AccessClaims;
    if (typeof claims.sub !== "string" || typeof claims.exp !== "number") return null;
    // Only a user's own session token (security review L3): never anon or service_role.
    if (claims.role !== "authenticated" || claims.aud !== "authenticated") return null;
    if (claims.exp * 1000 <= now) return null;
    return claims;
  } catch {
    return null;
  }
}

/** The session the app stores, in Supabase Auth's response shape so the app reads it like any Supabase session. */
export function sessionResponse(input: { accessToken: string; refreshToken: string; userId: string; phone: string; now: number }) {
  const iat = Math.floor(input.now / 1000);
  return {
    access_token: input.accessToken,
    token_type: "bearer",
    expires_in: ACCESS_TOKEN_SECONDS,
    expires_at: iat + ACCESS_TOKEN_SECONDS,
    refresh_token: input.refreshToken,
    user: { id: input.userId, aud: "authenticated", role: "authenticated", phone: input.phone },
  };
}
