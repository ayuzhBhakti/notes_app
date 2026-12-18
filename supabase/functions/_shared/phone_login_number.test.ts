// Run with: deno test --allow-env supabase/functions/_shared/phone_login_number.test.ts
//
// Sign-in with the mobile number alone (phone-login action "number"), used while
// app_config.login_otp_required is 'false'. Ported from SpacePdf's auth-phone-login.

import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";

import { type Account, type AccountStore, findOrCreateAccount } from "./phone_login_account.ts";
import {
  isOtpRequired,
  needsCode,
  NUMBER_LOGIN_DEFAULTS,
  NUMBER_LOGIN_KEYS,
  type NumberAttempt,
  numberLogin,
  type NumberLoginDeps,
  numberLoginLimits,
  REVIEW_PHONE,
} from "./phone_login_number.ts";

const USER = "11111111-1111-1111-1111-111111111111";
const NEW_USER = "33333333-3333-3333-3333-333333333333";
const IP_HASH = "a".repeat(64);

/** The live settings with the switch off and the login on. */
const OFF: Record<string, string> = {
  login_otp_required: "false",
  phone_login_enabled: "true",
  phone_login_test_phones: "9931133385, 9000000001",
  phone_login_test_otps: "9931133385:123456",
};

function reader(rows: Record<string, string>) {
  return (key: string) => (rows[key] ?? "").trim();
}

/** An in-memory auth.users, shared by the number and the code paths. */
class Users implements AccountStore {
  rows = new Map<string, Account>();
  created: string[] = [];
  secured: string[] = [];
  lookup(phone: string): Promise<Account | null> {
    return Promise.resolve(this.rows.get(phone) ?? null);
  }
  create(phone: string): Promise<{ userId: string } | { error: string }> {
    this.created.push(phone);
    const account = { user_id: NEW_USER, blocked: false, confirmed: true };
    this.rows.set(phone, account);
    return Promise.resolve({ userId: NEW_USER });
  }
  secure(userId: string): Promise<void> {
    this.secured.push(userId);
    return Promise.resolve();
  }
}

interface Harness {
  deps: NumberLoginDeps;
  users: Users;
  attempts: NumberAttempt[];
}

function harness(
  rows: Record<string, string> = OFF,
  answer: { status: string; retryAfter: number } = { status: "ok", retryAfter: 0 },
): Harness {
  const users = new Users();
  const attempts: NumberAttempt[] = [];
  return {
    users,
    attempts,
    deps: {
      config: reader(rows),
      ipHash: IP_HASH,
      recordAttempt: (attempt) => {
        attempts.push(attempt);
        return Promise.resolve(answer);
      },
      account: (phone) => findOrCreateAccount(users, phone),
    },
  };
}

// ---------------------------------------------------------------- the switch

Deno.test("isOtpRequired: only the word false switches the code off; anything else keeps it", () => {
  for (const value of ["false", " FALSE ", "False"]) assertEquals(isOtpRequired(reader({ login_otp_required: value })), false);
  for (const value of ["true", "", "no", "0", "off", "falsey", "garbage"]) {
    assertEquals(isOtpRequired(reader({ login_otp_required: value })), true, value);
  }
  // A missing row (or settings that could not be read) asks for a code.
  assertEquals(isOtpRequired(reader({})), true);
});

Deno.test("numberLogin: switch on (or garbage, or missing) answers 409 otp_required and records nothing", async () => {
  for (const value of ["true", "maybe", undefined]) {
    const rows = { ...OFF };
    if (value === undefined) delete rows.login_otp_required;
    else rows.login_otp_required = value;
    const h = harness(rows);
    assertEquals(await numberLogin("9876543210", h.deps), { ok: false, status: 409, error: "otp_required" });
    assertEquals(h.attempts.length, 0);
    assertEquals(h.users.created.length, 0);
  }
});

Deno.test("numberLogin: switch off signs a new number in, creating its account", async () => {
  const h = harness();
  assertEquals(await numberLogin("+91 98765 43210", h.deps), { ok: true, userId: NEW_USER, phone: "919876543210", isNew: true });
  assertEquals(h.users.created, ["919876543210"]);
  assertEquals(h.attempts, [{ phone: "919876543210", ipHash: IP_HASH, ipPerHour: 30, newPerHour: 5000 }]);
});

Deno.test("numberLogin: an existing number reaches its own account, not a new one", async () => {
  const h = harness();
  h.users.rows.set("919876543210", { user_id: USER, blocked: false, confirmed: true });
  assertEquals(await numberLogin("9876543210", h.deps), { ok: true, userId: USER, phone: "919876543210", isNew: false });
  assertEquals(h.users.created.length, 0);
  assertEquals(h.users.secured.length, 0);
});

Deno.test("numberLogin: the number and the code paths reach the same account for one number", async () => {
  const h = harness();
  const byNumber = await numberLogin("9876543210", h.deps);
  // What verify does once the code is right.
  const byCode = await findOrCreateAccount(h.users, "919876543210");
  assertEquals(byNumber.ok && byNumber.userId, NEW_USER);
  assertEquals(byCode !== "blocked" && byCode.userId, NEW_USER);
  assertEquals(h.users.created.length, 1);
});

Deno.test("numberLogin: a blocked account is refused as verify refuses it", async () => {
  const h = harness();
  h.users.rows.set("919876543210", { user_id: USER, blocked: true, confirmed: true });
  assertEquals(await numberLogin("9876543210", h.deps), { ok: false, status: 403, error: "account_blocked" });
});

// ---------------------------------------------------------------- numbers that always need their code

Deno.test("numberLogin: the review number needs its code, even with the switch off and off the test list", async () => {
  for (const rows of [OFF, { ...OFF, phone_login_test_phones: "", phone_login_test_otps: "" }]) {
    const h = harness(rows);
    assertEquals(await numberLogin("9931133385", h.deps), { ok: false, status: 409, error: "otp_required" });
    assertEquals(h.attempts.length, 0);
  }
  assertEquals(REVIEW_PHONE, "919931133385");
});

Deno.test("numberLogin: every number on phone_login_test_phones needs its code", async () => {
  const h = harness();
  assertEquals(await numberLogin("+919000000001", h.deps), { ok: false, status: 409, error: "otp_required" });
  assertEquals(needsCode(reader(OFF), "919000000001"), true);
  assertEquals(needsCode(reader(OFF), "919876543210"), false);
});

// ---------------------------------------------------------------- the same refusals as send

Deno.test("numberLogin: an invalid number gets send's invalid_phone", async () => {
  for (const input of ["", "12345", "5876543210", "+14155550100", "98765432101"]) {
    const h = harness();
    assertEquals(await numberLogin(input, h.deps), { ok: false, status: 400, error: "invalid_phone" });
  }
});

Deno.test("numberLogin: login switched off gets send's disabled", async () => {
  const h = harness({ ...OFF, phone_login_enabled: "false" });
  assertEquals(await numberLogin("9876543210", h.deps), { ok: false, status: 403, error: "disabled" });
  assertEquals(h.attempts.length, 0);
});

// ---------------------------------------------------------------- limits

Deno.test("numberLogin: over a limit gets send's 429 shape, and no account is touched", async () => {
  for (const [status, retryAfter] of [["network_limit", 3600], ["busy", 300]] as const) {
    const h = harness(OFF, { status, retryAfter });
    assertEquals(await numberLogin("9876543210", h.deps), { ok: false, status: 429, error: status, retryAfter });
    assertEquals(h.users.created.length, 0);
  }
});

Deno.test("numberLogin: an unknown store answer is refused as busy, never signed in", async () => {
  const h = harness(OFF, { status: "surprise", retryAfter: 0 });
  assertEquals(await numberLogin("9876543210", h.deps), { ok: false, status: 429, error: "busy", retryAfter: 300 });
});

Deno.test("numberLoginLimits: app_config rows, a missing or bad row meaning the default", () => {
  assertEquals(numberLoginLimits(reader({})), { ipPerHour: 30, newPerHour: 5000 });
  assertEquals(NUMBER_LOGIN_DEFAULTS, { ipPerHour: 30, newPerHour: 5000 });
  assertEquals(
    numberLoginLimits(reader({ [NUMBER_LOGIN_KEYS.ipPerHour]: "12", [NUMBER_LOGIN_KEYS.newPerHour]: "800" })),
    { ipPerHour: 12, newPerHour: 800 },
  );
  for (const bad of ["0", "-3", "2.5", "lots", ""]) {
    assertEquals(
      numberLoginLimits(reader({ [NUMBER_LOGIN_KEYS.ipPerHour]: bad, [NUMBER_LOGIN_KEYS.newPerHour]: bad })),
      { ipPerHour: 30, newPerHour: 5000 },
      bad,
    );
  }
});

Deno.test("numberLogin: the limits from app_config reach the store", async () => {
  const h = harness({ ...OFF, phone_login_number_ip_per_hour: "7", phone_login_number_new_per_hour: "90" });
  await numberLogin("9876543210", h.deps);
  assertEquals(h.attempts[0].ipPerHour, 7);
  assertEquals(h.attempts[0].newPerHour, 90);
});

Deno.test("numberLogin: no network address is passed on as null (one shared bucket in the database)", async () => {
  const h = harness();
  h.deps = { ...h.deps, ipHash: null };
  await numberLogin("9876543210", h.deps);
  assertEquals(h.attempts[0].ipHash, null);
});
