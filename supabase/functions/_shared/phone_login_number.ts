// Sign-in with the mobile number alone: phone-login's action "number" (owner request 2026-12-17,
// ported from SpacePdf's auth-phone-login, its DESIGN.md §2.3). Used only while the public
// app_config row login_otp_required is 'false'; the app sends no SMS code then. "send" and "verify"
// are unchanged, so switching the code back on needs no release, and older app versions (which only
// know send/verify) keep working whatever the switch says.
//
// ACCEPTED RISK (docs/07-known-issues.md): with the switch off, whoever types a number is signed in
// as it. The store-review number and every number on phone_login_test_phones are always refused
// here (409 otp_required): their fixed code stays the only way in, or anyone could take them.
//
// Limits, counted and recorded under one lock in public.phone_login_number_attempt (migration
// 20261217120000_login_by_number.sql): per network address (keyed hash, IPv6 by /64, as "send"),
// and an overall hourly cap on NEW accounts that never blocks an existing one.
//
// Pure apart from the injected store; tested in phone_login_number.test.ts.

import type { AccountResult } from "./phone_login_account.ts";
import { type ConfigReader, isLoginAllowed, isTestPhone, normalizePhone } from "./phone_login.ts";

export const NUMBER_LOGIN_KEYS = {
  /** Public. Anything but the word 'false' means a code is required (fail safe). */
  otpRequired: "login_otp_required",
  ipPerHour: "phone_login_number_ip_per_hour",
  newPerHour: "phone_login_number_new_per_hour",
} as const;

export const NUMBER_LOGIN_DEFAULTS = {
  /** Secondary only: carrier NAT puts many phones behind one address. */
  ipPerHour: 30,
  /** Brake on mass account creation; raise it with sign-ups. */
  newPerHour: 5000,
} as const;

/** The store-review number: always its fixed code, even if it is taken off the test list. */
export const REVIEW_PHONE = "919931133385";

/** True unless login_otp_required is the word 'false'. A missing or unreadable row requires the code. */
export function isOtpRequired(config: ConfigReader): boolean {
  return config(NUMBER_LOGIN_KEYS.otpRequired).trim().toLowerCase() !== "false";
}

/** Numbers that may sign in only with their code: the review number and every listed test phone. */
export function needsCode(config: ConfigReader, phone: string): boolean {
  return phone === REVIEW_PHONE || isTestPhone(config, phone);
}

function positiveInt(value: string, fallback: number): number {
  return /^\d+$/.test(value.trim()) && Number(value) > 0 ? Number(value) : fallback;
}

export function numberLoginLimits(config: ConfigReader): { ipPerHour: number; newPerHour: number } {
  return {
    ipPerHour: positiveInt(config(NUMBER_LOGIN_KEYS.ipPerHour), NUMBER_LOGIN_DEFAULTS.ipPerHour),
    newPerHour: positiveInt(config(NUMBER_LOGIN_KEYS.newPerHour), NUMBER_LOGIN_DEFAULTS.newPerHour),
  };
}

export interface NumberAttempt {
  phone: string;
  /** Keyed hash of the caller's network, or null without one. Never the raw address. */
  ipHash: string | null;
  ipPerHour: number;
  newPerHour: number;
}

export interface NumberLoginDeps {
  config: ConfigReader;
  ipHash: string | null;
  /** public.phone_login_number_attempt: ok, network_limit or busy, counted and recorded under one lock. */
  recordAttempt(attempt: NumberAttempt): Promise<{ status: string; retryAfter: number }>;
  /** The same lookup-or-create as "verify" (findOrCreateAccount). */
  account(phone: string): Promise<AccountResult>;
}

export type NumberLoginOutcome =
  | { ok: true; userId: string; phone: string; isNew: boolean }
  | { ok: false; status: number; error: string; retryAfter?: number };

const BUSY_RETRY_SECONDS = 300;

function refuse(status: number, error: string): NumberLoginOutcome {
  return { ok: false, status, error };
}

/**
 * The rules, in order: a bad number and a switched-off login get send's own answers; then 409
 * otp_required while the code is required or for a number that needs its code; then the limits;
 * then the account, found or made as "verify" does. The caller starts the session.
 */
export async function numberLogin(rawPhone: string, deps: NumberLoginDeps): Promise<NumberLoginOutcome> {
  const phone = normalizePhone(rawPhone);
  if (!phone) return refuse(400, "invalid_phone");
  if (!isLoginAllowed(deps.config, phone)) return refuse(403, "disabled");
  if (isOtpRequired(deps.config) || needsCode(deps.config, phone)) return refuse(409, "otp_required");
  const attempt = await deps.recordAttempt({ phone, ipHash: deps.ipHash, ...numberLoginLimits(deps.config) });
  if (attempt.status !== "ok") {
    // Only the database's own refusals pass through; anything else is the cautious one.
    const known = attempt.status === "network_limit" || attempt.status === "busy";
    return {
      ok: false,
      status: 429,
      error: known ? attempt.status : "busy",
      retryAfter: known ? attempt.retryAfter : BUSY_RETRY_SECONDS,
    };
  }
  const account = await deps.account(phone);
  if (account === "blocked") return refuse(403, "account_blocked");
  return { ok: true, userId: account.userId, phone, isNew: account.isNew };
}
