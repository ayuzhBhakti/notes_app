// Run with: deno test supabase/functions/_shared/otp_sms_test.ts

import {
  configWithin,
  fast2SmsBody,
  OTP_SMS_KEYS,
  resolveOtpSmsSettings,
} from "./otp_sms.ts";

function assertEquals(actual: unknown, expected: unknown, message = ""): void {
  const a = JSON.stringify(actual);
  const e = JSON.stringify(expected);
  if (a !== e) throw new Error(`${message} expected ${e}, got ${a}`);
}

function assertThrows(fn: () => unknown, message: string): void {
  try {
    fn();
  } catch {
    return;
  }
  throw new Error(`expected a throw: ${message}`);
}

const SECRETS: Record<string, string> = {
  FAST2SMS_API_KEY: "secret-key",
  FAST2SMS_SENDER_ID: "SECRET",
  FAST2SMS_MESSAGE_ID: "111111",
};
const env = (name: string) => SECRETS[name];
const noEnv = (_name: string) => undefined;

const CONFIG = {
  [OTP_SMS_KEYS.apiKey]: "table-key",
  [OTP_SMS_KEYS.senderId]: "TABLES",
  [OTP_SMS_KEYS.messageId]: "222222",
};

// --- Where the settings come from ---

Deno.test("app_config is used when all three values are there", () => {
  const settings = resolveOtpSmsSettings(CONFIG, "+919876543210", env);
  assertEquals(settings, {
    apiKey: "table-key",
    senderId: "TABLES",
    messageId: "222222",
    source: "app_config",
    nextTemplate: false,
  });
});

Deno.test("secrets are used when app_config could not be read", () => {
  const settings = resolveOtpSmsSettings(null, "+919876543210", env);
  assertEquals(settings, {
    apiKey: "secret-key",
    senderId: "SECRET",
    messageId: "111111",
    source: "secrets",
    nextTemplate: false,
  });
});

Deno.test("secrets are used whole when one app_config value is empty, never a mix", () => {
  const partial = { ...CONFIG, [OTP_SMS_KEYS.senderId]: "  " };
  const settings = resolveOtpSmsSettings(partial, "+919876543210", env);
  assertEquals([settings.source, settings.apiKey, settings.senderId, settings.messageId], [
    "secrets",
    "secret-key",
    "SECRET",
    "111111",
  ]);
});

Deno.test("values are trimmed", () => {
  const padded = {
    [OTP_SMS_KEYS.apiKey]: " table-key ",
    [OTP_SMS_KEYS.senderId]: "TABLES\n",
    [OTP_SMS_KEYS.messageId]: " 222222",
  };
  const settings = resolveOtpSmsSettings(padded, "+919876543210", noEnv);
  assertEquals([settings.apiKey, settings.senderId, settings.messageId], ["table-key", "TABLES", "222222"]);
});

Deno.test("throws when neither app_config nor secrets are complete", () => {
  assertThrows(() => resolveOtpSmsSettings({}, "+919876543210", noEnv), "nothing configured");
});

// --- The new template for test numbers only ---

const WITH_NEXT = {
  ...CONFIG,
  [OTP_SMS_KEYS.nextMessageId]: "231890",
  [OTP_SMS_KEYS.nextTestPhones]: "9876543210, 919811112222",
};

Deno.test("a listed test number gets the next template", () => {
  const settings = resolveOtpSmsSettings(WITH_NEXT, "+919876543210", env);
  assertEquals([settings.messageId, settings.nextTemplate, settings.senderId], ["231890", true, "TABLES"]);
});

Deno.test("a test number listed with 91 matches the hook's number", () => {
  const settings = resolveOtpSmsSettings(WITH_NEXT, "919811112222", env);
  assertEquals(settings.messageId, "231890");
});

Deno.test("every other number keeps the current template", () => {
  const settings = resolveOtpSmsSettings(WITH_NEXT, "+919000000000", env);
  assertEquals([settings.messageId, settings.nextTemplate], ["222222", false]);
});

Deno.test("an empty test list sends nobody the next template", () => {
  const map = { ...WITH_NEXT, [OTP_SMS_KEYS.nextTestPhones]: "" };
  assertEquals(resolveOtpSmsSettings(map, "+919876543210", env).messageId, "222222");
});

Deno.test("a test number without a next message ID keeps the current template", () => {
  const map = { ...WITH_NEXT, [OTP_SMS_KEYS.nextMessageId]: "" };
  assertEquals(resolveOtpSmsSettings(map, "+919876543210", env).messageId, "222222");
});

Deno.test("a list entry shorter than 10 digits matches nobody", () => {
  const map = { ...WITH_NEXT, [OTP_SMS_KEYS.nextTestPhones]: "3210" };
  assertEquals(resolveOtpSmsSettings(map, "+919876543210", env).messageId, "222222");
});

Deno.test("the next template also applies when the base settings fall back to secrets", () => {
  const map = { [OTP_SMS_KEYS.nextMessageId]: "231890", [OTP_SMS_KEYS.nextTestPhones]: "9876543210" };
  const settings = resolveOtpSmsSettings(map, "+919876543210", env);
  assertEquals([settings.source, settings.messageId, settings.senderId], ["secrets", "231890", "SECRET"]);
});

// --- The request Fast2SMS receives ---

Deno.test("the request body is byte-for-byte what sms-hook sends today", () => {
  const settings = resolveOtpSmsSettings(null, "+919876543210", env);
  // The body the deployed sms-hook built before this change, for the same inputs.
  const today = new URLSearchParams({
    route: "dlt",
    sender_id: "SECRET",
    message: "111111",
    variables_values: "482913",
    flash: "0",
    numbers: "+919876543210".replace(/^\+?91/, "").replace(/\D/g, ""),
  }).toString();
  assertEquals(fast2SmsBody(settings, "+919876543210", "482913").toString(), today);
});

Deno.test("the number is sent without +91 or 91", () => {
  const settings = resolveOtpSmsSettings(CONFIG, "919876543210", noEnv);
  assertEquals(fast2SmsBody(settings, "919876543210", "000731").get("numbers"), "9876543210");
});

// --- Reading app_config must never hold up the SMS ---

Deno.test("configWithin returns the map when the read is quick", async () => {
  assertEquals(await configWithin(() => Promise.resolve(CONFIG), 1000), CONFIG);
});

Deno.test("configWithin returns null when the read fails, and reports it", async () => {
  let reported = "";
  const result = await configWithin(
    () => Promise.reject(new Error("connection refused")),
    1000,
    (err) => reported = (err as Error).message,
  );
  assertEquals([result, reported], [null, "connection refused"]);
});

Deno.test("configWithin returns null when the read is too slow", async () => {
  let timer: ReturnType<typeof setTimeout> | undefined;
  const slow = () => new Promise<Record<string, string>>((resolve) => {
    timer = setTimeout(() => resolve(CONFIG), 500);
  });
  const result = await configWithin(slow, 20);
  clearTimeout(timer);
  assertEquals(result, null);
});
