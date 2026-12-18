// Our own phone login (owner request 2026-12-14), ported from CashAlert (../cash_alert, its D-69)
// without Truecaller. The app sends and checks the OTP here and gets a session from here, so
// Supabase Auth never signs the user in or refreshes their token. Rules in _shared/phone_login.ts;
// tables and limits in migration 20261214120000_phone_login.sql.
//
// OFF until app_config phone_login_enabled is 'true' (numbers in phone_login_test_phones may use it
// before). Renewing and signing out always work for a session already issued, so switching off
// only stops new logins here. The app has no other login: switching off signs nobody new in.
//
// Secrets: PHONE_LOGIN_JWT_SECRET (the project's legacy JWT secret, which Supabase still trusts to
// verify tokens). Never in the app or git. SMS: the same Fast2SMS rows and DLT template as sms-hook
// (_shared/otp_sms.ts). The store-review number is a test phone with a fixed code: no SMS, real session.
//
// POST, JSON body; the app sends the publishable key as apikey, no user token:
//   { action: "send",     phone }                 -> 200 { ok, retry_after, challenge_id }
//   { action: "verify",   phone, challenge_id, code, app_version? } -> 200 session (Supabase Auth's shape)
//   { action: "number",   phone, app_version? }   -> 200 session, the same as verify, with no code
//                                                     (only while app_config login_otp_required is
//                                                     'false'; else 409 otp_required, and always for
//                                                     the review number and test phones). Rules in
//                                                     _shared/phone_login_number.ts.
//   { action: "refresh",  refresh_token }         -> 200 session
//   { action: "logout",   refresh_token }         -> 200 { ok }
//   { action: "exchange", supabase_refresh_token, app_version? } -> 200 session  (one-time move from
//                                                     a Supabase Auth session; that session is removed)
// Errors: 4xx/5xx { error: <code>, retry_after? }. Phone numbers are never logged.
//
// Carried over from CashAlert's review fixes of 2026-12-05: IPv6 limited per
// /64, field length caps, an unconfirmed account is secured on first login, no Fast2SMS or unexpected
// error text in logs, a failed SMS says when to retry, an 'ok' renewal without a phone is a 500.

import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { createServiceClient, getConfigValue, loadConfigMap } from "../_shared/app_config.ts";
import { configWithin, fast2SmsBody, resolveOtpSmsSettings } from "../_shared/otp_sms.ts";
import { type Account, type AccountResult, type AccountStore, findOrCreateAccount } from "../_shared/phone_login_account.ts";
import { numberLogin } from "../_shared/phone_login_number.ts";
import {
  generateOtp,
  hashIp,
  hashOtp,
  hashRefreshToken,
  hourlyCap,
  isLoginAllowed,
  type LoginMethod,
  MAX_FIELD_LENGTH,
  mintAccessToken,
  networkKey,
  newRefreshToken,
  normalizePhone,
  OTP_MAX_ATTEMPTS,
  OTP_TTL_SECONDS,
  PHONE_LOGIN_KEYS,
  REFRESH_GRACE_SECONDS,
  REFRESH_TOKEN_DAYS,
  SEND_POLICY,
  sessionResponse,
  testOtpFor,
} from "../_shared/phone_login.ts";

const FN = "phone-login";
const FAST2SMS_ENDPOINT = "https://www.fast2sms.com/dev/bulkV2";
const CONFIG_READ_TIMEOUT_MS = 1_500;
const SMS_TIMEOUT_MS = 8_000;
/** Codes a test number may ask for. Ours, not CashAlert's (2026-12-14). */
const TEST_PHONE_PER_HOUR = 60;
const TEST_PHONE_PER_DAY = 200;

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}

function fail(error: string, status: number, extra: Record<string, unknown> = {}): Response {
  return json({ error, ...extra }, status);
}

function log(step: string, data: Record<string, unknown> = {}, level: "info" | "warn" | "error" = "info") {
  const line = JSON.stringify({ level, function: FN, step, ts: new Date().toISOString(), ...data });
  if (level === "error") console.error(line);
  else if (level === "warn") console.warn(line);
  else console.log(line);
}

interface Context {
  client: SupabaseClient;
  config: (key: string) => string;
  secret: string;
  issuer: string;
}

/**
 * The caller's address for the per-network limit: Cloudflare's own header, which a caller cannot
 * set, before the first x-forwarded-for entry, which a caller can (security review H3).
 */
function clientIp(req: Request): { ip: string; source: "cf" | "xff" | "none" } {
  const cf = req.headers.get("cf-connecting-ip")?.trim();
  if (cf) return { ip: cf, source: "cf" };
  const xff = (req.headers.get("x-forwarded-for") ?? "").split(",")[0]?.trim() ?? "";
  return xff ? { ip: xff, source: "xff" } : { ip: "", source: "none" };
}

/** A trimmed string field, or "" when it is missing, not a string, or longer than any real value. */
function str(value: unknown): string {
  const text = typeof value === "string" ? value.trim() : "";
  return text.length <= MAX_FIELD_LENGTH ? text : "";
}

function appVersion(value: unknown): string | null {
  const text = str(value);
  return text ? text.slice(0, 32) : null;
}

/** Our own thrown messages: "<step> <code>", nothing else. */
const OWN_MESSAGE = /^[a-z_ ]+ [A-Za-z0-9_]+$/;

/** A Postgres or API error as a short code for logs, never its text (which can echo values). */
function errorCode(error: unknown): string {
  const e = error as { code?: unknown; name?: unknown } | null;
  return String(e?.code ?? e?.name ?? "error").replace(/[^A-Za-z0-9_]/g, "").slice(0, 40) || "error";
}

function testPhones(config: (key: string) => string): string[] {
  return config(PHONE_LOGIN_KEYS.testPhones).split(",").map((p) => normalizePhone(p)).filter((p): p is string => !!p);
}

async function issueSession(
  ctx: Context,
  userId: string,
  phone: string,
  method: LoginMethod,
  version: unknown,
  isNewUser: boolean,
): Promise<Response> {
  const refreshToken = newRefreshToken();
  const { data: sessionId, error } = await ctx.client.rpc("phone_login_start_session", {
    p_user_id: userId,
    p_refresh_hash: await hashRefreshToken(refreshToken),
    p_method: method,
    p_ttl_days: REFRESH_TOKEN_DAYS,
    p_app_version: appVersion(version),
  });
  if (error || typeof sessionId !== "string") throw new Error(`start_session ${error ? errorCode(error) : "no_id"}`);
  const now = Date.now();
  const accessToken = await mintAccessToken({ secret: ctx.secret, issuer: ctx.issuer, userId, phone, sessionId, method, now });
  log("session_issued", { method });
  // is_new_user is ours, not CashAlert's: the app reports a first sign-in as a registration.
  return json({ ...sessionResponse({ accessToken, refreshToken, userId, phone, now }), is_new_user: isNewUser });
}

/**
 * Confirms the phone on an account Supabase made before its code was typed, and replaces any
 * password someone may have set on it (review M2). Not a sign-in.
 */
async function secureAccount(ctx: Context, userId: string): Promise<void> {
  const password = btoa(String.fromCharCode(...crypto.getRandomValues(new Uint8Array(32))));
  const { error } = await ctx.client.auth.admin.updateUserById(userId, { phone_confirm: true, password });
  if (error) throw new Error(`secure_account ${errorCode(error)}`);
  log("account_secured");
}

async function existingAccount(ctx: Context, phone: string): Promise<Account | null> {
  const { data, error } = await ctx.client.rpc("phone_login_account", { p_phone: phone });
  if (error) throw new Error(`account lookup ${errorCode(error)}`);
  const row = (Array.isArray(data) ? data[0] : data) as Account | undefined;
  return row?.user_id ? row : null;
}

/** The database and Supabase's admin API behind findOrCreateAccount. */
function accountStore(ctx: Context): AccountStore {
  return {
    lookup: (phone) => existingAccount(ctx, phone),
    create: async (phone) => {
      const { data, error } = await ctx.client.auth.admin.createUser({ phone: `+${phone}`, phone_confirm: true });
      if (data?.user?.id) {
        log("account_created");
        return { userId: data.user.id };
      }
      return { error: errorCode(error) };
    },
    secure: (userId) => secureAccount(ctx, userId),
  };
}

/**
 * The user's account for [phone]: the existing one, or a new one created without signing in;
 * "blocked" for a banned or deleted account. The same for "verify" and "number".
 */
function accountFor(ctx: Context, phone: string): Promise<AccountResult> {
  return findOrCreateAccount(accountStore(ctx), phone);
}

async function sendSms(ctx: Context, phone: string, code: string): Promise<boolean> {
  const configMap = await configWithin(() => loadConfigMap(ctx.client), CONFIG_READ_TIMEOUT_MS);
  const settings = resolveOtpSmsSettings(configMap, phone, (name) => Deno.env.get(name));
  try {
    const res = await fetch(FAST2SMS_ENDPOINT, {
      method: "POST",
      headers: { authorization: settings.apiKey, "Content-Type": "application/x-www-form-urlencoded" },
      body: fast2SmsBody(settings, phone, code).toString(),
      signal: AbortSignal.timeout(SMS_TIMEOUT_MS),
    });
    const body = await res.json().catch(() => ({}));
    if (!res.ok || body?.return === false) {
      // Status codes only: Fast2SMS's message can repeat the number.
      log("sms_failed", { status: res.status, status_code: String(body?.status_code ?? "none") }, "warn");
      return false;
    }
    return true;
  } catch (error) {
    log("sms_failed", { reason: errorCode(error) }, "warn");
    return false;
  }
}

async function send(ctx: Context, req: Request, body: Record<string, unknown>): Promise<Response> {
  const phone = normalizePhone(str(body.phone));
  if (!phone) return fail("invalid_phone", 400);
  if (!isLoginAllowed(ctx.config, phone)) return fail("disabled", 403);
  const caller = clientIp(req);
  const fixed = testOtpFor(ctx.config, phone);
  const code = fixed ?? generateOtp();
  // Only this caller learns the challenge id; a code can be checked only with it (review H1).
  const challengeId = newRefreshToken();
  const { data, error } = await ctx.client.rpc("phone_login_create_otp", {
    p_phone: phone,
    p_challenge_hash: await hashRefreshToken(challengeId),
    p_code_hash: await hashOtp(ctx.secret, phone, code),
    p_ip_hash: await hashIp(ctx.secret, networkKey(caller.ip)),
    p_ttl_seconds: OTP_TTL_SECONDS,
    p_cooldown_seconds: SEND_POLICY.cooldownSeconds,
    // A test number (the store-review account) is sent no SMS, so the limits that stop SMS pumping
    // need not lock a reviewer or a tester out after five tries. Still bounded: its requests count
    // towards the per-network limit and the hourly cap like any other.
    p_phone_per_hour: fixed ? TEST_PHONE_PER_HOUR : SEND_POLICY.phonePerHour,
    p_phone_per_day: fixed ? TEST_PHONE_PER_DAY : SEND_POLICY.phonePerDay,
    p_ip_per_hour: SEND_POLICY.ipPerHour,
    p_global_per_hour: hourlyCap(ctx.config),
  });
  if (error) throw new Error(`create otp ${errorCode(error)}`);
  const row = (Array.isArray(data) ? data[0] : data) as { status: string; retry_after: number } | undefined;
  if (!row || row.status !== "ok") {
    log("send_refused", { reason: row?.status ?? "unknown" }, row?.status === "busy" ? "warn" : "info");
    return fail(row?.status ?? "busy", 429, { retry_after: row?.retry_after ?? 60 });
  }
  if (!fixed && !(await sendSms(ctx, phone, code))) return fail("sms_failed", 502, { retry_after: row.retry_after });
  log("otp_sent", { test: !!fixed, ip_source: caller.source });
  return json({ ok: true, retry_after: row.retry_after, challenge_id: challengeId });
}

async function verify(ctx: Context, body: Record<string, unknown>): Promise<Response> {
  const phone = normalizePhone(str(body.phone));
  const code = str(body.code);
  const challengeId = str(body.challenge_id);
  if (!phone) return fail("invalid_phone", 400);
  if (!/^\d{6}$/.test(code) || !challengeId) return fail("wrong_code", 400);
  if (!isLoginAllowed(ctx.config, phone)) return fail("disabled", 403);
  const { data: status, error } = await ctx.client.rpc("phone_login_check_otp", {
    p_phone: phone,
    p_challenge_hash: await hashRefreshToken(challengeId),
    p_code_hash: await hashOtp(ctx.secret, phone, code),
    p_max_attempts: OTP_MAX_ATTEMPTS,
    p_phone_fails_per_day: SEND_POLICY.phoneFailsPerDay,
  });
  if (error) throw new Error(`check otp ${errorCode(error)}`);
  if (status !== "ok") {
    const map: Record<string, [string, number]> = {
      wrong: ["wrong_code", 400],
      locked: ["code_locked", 429],
      // One answer for both, so a caller cannot tell whether a phone has a live code (review L1).
      expired: ["code_expired", 400],
      none: ["code_expired", 400],
    };
    const [reason, httpStatus] = map[String(status)] ?? ["wrong_code", 400];
    log("verify_refused", { reason });
    return fail(reason, httpStatus);
  }
  const account = await accountFor(ctx, phone);
  if (account === "blocked") {
    log("verify_refused", { reason: "account_blocked" }, "warn");
    return fail("account_blocked", 403);
  }
  const isTest = testOtpFor(ctx.config, phone) !== null;
  if (isTest) log("test_login");
  return await issueSession(ctx, account.userId, phone, isTest ? "test" : "otp", body.app_version, account.isNew);
}

/**
 * Sign-in with the number alone, while login_otp_required is 'false' (owner request 2026-12-17).
 * The same session as verify. 409 otp_required sends the app to the code screen.
 */
async function number(ctx: Context, req: Request, body: Record<string, unknown>): Promise<Response> {
  const caller = clientIp(req);
  const outcome = await numberLogin(str(body.phone), {
    config: ctx.config,
    ipHash: await hashIp(ctx.secret, networkKey(caller.ip)),
    recordAttempt: async (attempt) => {
      const { data, error } = await ctx.client.rpc("phone_login_number_attempt", {
        p_phone: attempt.phone,
        p_ip_hash: attempt.ipHash,
        p_ip_per_hour: attempt.ipPerHour,
        p_new_per_hour: attempt.newPerHour,
      });
      if (error) throw new Error(`number attempt ${errorCode(error)}`);
      const row = (Array.isArray(data) ? data[0] : data) as { status: string; retry_after: number } | undefined;
      return { status: row?.status ?? "unknown", retryAfter: row?.retry_after ?? 0 };
    },
    account: (phone) => accountFor(ctx, phone),
  });
  if (!outcome.ok) {
    log("number_refused", { reason: outcome.error }, outcome.error === "busy" ? "warn" : "info");
    return fail(outcome.error, outcome.status, outcome.retryAfter === undefined ? {} : { retry_after: outcome.retryAfter });
  }
  log("number_login", { ip_source: caller.source });
  return await issueSession(ctx, outcome.userId, outcome.phone, "number", body.app_version, outcome.isNew);
}

async function refresh(ctx: Context, body: Record<string, unknown>): Promise<Response> {
  const token = str(body.refresh_token);
  if (!token) return fail("invalid_session", 401);
  const newToken = newRefreshToken();
  const { data, error } = await ctx.client.rpc("phone_login_rotate", {
    p_old_hash: await hashRefreshToken(token),
    p_new_hash: await hashRefreshToken(newToken),
    p_ttl_days: REFRESH_TOKEN_DAYS,
    p_grace_seconds: REFRESH_GRACE_SECONDS,
  });
  if (error) throw new Error(`rotate ${errorCode(error)}`);
  const row = (Array.isArray(data) ? data[0] : data) as
    | { status: string; session_id: string; user_id: string; phone: string | null }
    | undefined;
  // 'ok' without a phone cannot happen; a 500 (try again) is safer than a 401 (signed out).
  if (row?.status === "ok" && !row.phone) throw new Error("rotate no_phone");
  if (!row || row.status !== "ok" || !row.phone) {
    const reason = row?.status ?? "invalid";
    log("refresh_refused", { reason }, reason === "reused" ? "warn" : "info");
    // 'rotated': a second refresh raced the first; the app keeps the session the first one got.
    return fail(reason === "rotated" ? "already_refreshed" : `session_${reason}`, reason === "rotated" ? 409 : 401);
  }
  const now = Date.now();
  const accessToken = await mintAccessToken({
    secret: ctx.secret, issuer: ctx.issuer, userId: row.user_id, phone: row.phone, sessionId: row.session_id, method: "otp", now,
  });
  return json(sessionResponse({ accessToken, refreshToken: newToken, userId: row.user_id, phone: row.phone, now }));
}

async function logout(ctx: Context, body: Record<string, unknown>): Promise<Response> {
  const token = str(body.refresh_token);
  if (token) {
    const { error } = await ctx.client.rpc("phone_login_revoke", { p_refresh_hash: await hashRefreshToken(token) });
    if (error) throw new Error(`revoke ${errorCode(error)}`);
  }
  return json({ ok: true });
}

async function exchange(ctx: Context, body: Record<string, unknown>): Promise<Response> {
  const token = str(body.supabase_refresh_token);
  if (!token) return fail("invalid_session", 401);
  const enabled = ctx.config(PHONE_LOGIN_KEYS.enabled).trim().toLowerCase() === "true";
  const refreshToken = newRefreshToken();
  // Our session is created and the Supabase one removed in one transaction (review M1).
  const { data, error } = await ctx.client.rpc("phone_login_exchange_supabase", {
    p_refresh_token: token,
    p_enabled: enabled,
    p_test_phones: testPhones(ctx.config),
    p_refresh_hash: await hashRefreshToken(refreshToken),
    p_ttl_days: REFRESH_TOKEN_DAYS,
    p_app_version: appVersion(body.app_version),
    p_exchange_hash: await hashRefreshToken(`supabase:${token}`),
  });
  if (error) throw new Error(`exchange ${errorCode(error)}`);
  const row = (Array.isArray(data) ? data[0] : data) as { session_id: string; user_id: string; phone: string } | undefined;
  if (!row?.session_id || !row.user_id || !row.phone) {
    log("exchange_refused");
    return fail("invalid_session", 401);
  }
  const now = Date.now();
  const accessToken = await mintAccessToken({
    secret: ctx.secret, issuer: ctx.issuer, userId: row.user_id, phone: row.phone, sessionId: row.session_id, method: "exchange", now,
  });
  log("session_issued", { method: "exchange" });
  return json(sessionResponse({ accessToken, refreshToken, userId: row.user_id, phone: row.phone, now }));
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return fail("method_not_allowed", 405);
  const secret = (Deno.env.get("PHONE_LOGIN_JWT_SECRET") ?? "").trim();
  const supabaseUrl = (Deno.env.get("SUPABASE_URL") ?? "").replace(/\/+$/, "");
  if (secret.length < 32 || !supabaseUrl) {
    log("not_configured", {}, "error");
    return fail("not_configured", 503);
  }
  try {
    const body = (await req.json().catch(() => null)) as Record<string, unknown> | null;
    if (!body || typeof body !== "object") return fail("invalid_request", 400);
    const client = createServiceClient();
    const configMap = (await configWithin(() => loadConfigMap(client), CONFIG_READ_TIMEOUT_MS)) ?? {};
    const ctx: Context = {
      client,
      config: (key) => getConfigValue(configMap, key),
      secret,
      issuer: `${supabaseUrl}/auth/v1`,
    };
    switch (body.action) {
      case "send":
        return await send(ctx, req, body);
      case "verify":
        return await verify(ctx, body);
      case "number":
        return await number(ctx, req, body);
      case "refresh":
        return await refresh(ctx, body);
      case "logout":
        return await logout(ctx, body);
      case "exchange":
        return await exchange(ctx, body);
      default:
        return fail("invalid_request", 400);
    }
  } catch (error) {
    // Our own messages only (an action and an error code); never Postgres or API text (review L8).
    const own = String((error as Error)?.message ?? "");
    log("failed", { message: OWN_MESSAGE.test(own) ? own : errorCode(error) }, "error");
    return fail("server_error", 500);
  }
});
