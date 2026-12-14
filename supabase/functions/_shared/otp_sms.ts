// Fast2SMS settings for the login OTP SMS (`phone-login`), and the request it sends. Ported from
// CashAlert (../cash_alert, _shared/otp_sms.ts) unchanged; `sms-hook` here still reads its own.
//
// Settings come from `app_config` (the place the owner manages them). The edge-function secrets
// are the fallback, used whole, when the table cannot be read in time or a value is missing:
// a slow or broken config read must never stop a login SMS.
//
// Rollout of a new DLT template (unused here until the two `_next` rows exist): numbers listed in `fast2sms_next_test_phones` get
// the template in `fast2sms_dlt_te_id_next`; everyone else keeps `fast2sms_dlt_te_id`.

import type { AppConfigMap } from "./app_config.ts";

export const OTP_SMS_KEYS = {
  apiKey: "fast2sms",
  senderId: "fast2sms_dlt_sender_id",
  /** The Fast2SMS message ID of the approved DLT template. */
  messageId: "fast2sms_dlt_te_id",
  nextMessageId: "fast2sms_dlt_te_id_next",
  /** Comma-separated numbers (10 digits, `91` prefix allowed) that get the next template. */
  nextTestPhones: "fast2sms_next_test_phones",
} as const;

const SECRET_NAMES = {
  apiKey: "FAST2SMS_API_KEY",
  senderId: "FAST2SMS_SENDER_ID",
  messageId: "FAST2SMS_MESSAGE_ID",
} as const;

const NATIONAL_NUMBER_DIGITS = 10;

export type EnvReader = (name: string) => string | undefined;

export interface OtpSmsSettings {
  apiKey: string;
  senderId: string;
  messageId: string;
  source: "app_config" | "secrets";
  /** True when this number is on the test list and got the next template. */
  nextTemplate: boolean;
}

type BaseSettings = Omit<OtpSmsSettings, "nextTemplate">;

function clean(value: string | null | undefined): string {
  return value?.trim() ?? "";
}

/** All three values from one source, or null: a sender ID must never be paired with another source's template. */
function complete(
  source: BaseSettings["source"],
  apiKey: string,
  senderId: string,
  messageId: string,
): BaseSettings | null {
  if (!apiKey || !senderId || !messageId) return null;
  return { apiKey, senderId, messageId, source };
}

function fromConfig(map: AppConfigMap | null): BaseSettings | null {
  if (!map) return null;
  return complete(
    "app_config",
    clean(map[OTP_SMS_KEYS.apiKey]),
    clean(map[OTP_SMS_KEYS.senderId]),
    clean(map[OTP_SMS_KEYS.messageId]),
  );
}

function fromSecrets(env: EnvReader): BaseSettings | null {
  return complete(
    "secrets",
    clean(env(SECRET_NAMES.apiKey)),
    clean(env(SECRET_NAMES.senderId)),
    clean(env(SECRET_NAMES.messageId)),
  );
}

/** The last 10 digits, so "+91…", "91…" and a bare number compare equal. Shorter input matches nothing. */
function nationalDigits(phone: string): string | null {
  const digits = phone.replace(/\D/g, "");
  return digits.length >= NATIONAL_NUMBER_DIGITS ? digits.slice(-NATIONAL_NUMBER_DIGITS) : null;
}

function isTestPhone(map: AppConfigMap | null, phone: string): boolean {
  const target = nationalDigits(phone);
  if (!map || !target) return false;
  return clean(map[OTP_SMS_KEYS.nextTestPhones])
    .split(",")
    .some((entry) => nationalDigits(entry) === target);
}

/**
 * The settings for an OTP SMS to [phone]. [map] is `app_config`, or null when it could not be read.
 * Throws when neither `app_config` nor the secrets hold all three values.
 */
export function resolveOtpSmsSettings(map: AppConfigMap | null, phone: string, env: EnvReader): OtpSmsSettings {
  const base = fromConfig(map) ?? fromSecrets(env);
  if (!base) {
    throw new Error(
      "Fast2SMS settings missing: set fast2sms, fast2sms_dlt_sender_id and fast2sms_dlt_te_id in app_config " +
        "(or FAST2SMS_API_KEY, FAST2SMS_SENDER_ID and FAST2SMS_MESSAGE_ID as secrets).",
    );
  }
  const nextMessageId = clean(map?.[OTP_SMS_KEYS.nextMessageId]);
  if (nextMessageId && isTestPhone(map, phone)) {
    return { ...base, messageId: nextMessageId, nextTemplate: true };
  }
  return { ...base, nextTemplate: false };
}

/** The form body for Fast2SMS's DLT route. The OTP is the template's only variable. */
export function fast2SmsBody(settings: OtpSmsSettings, phone: string, otp: string): URLSearchParams {
  return new URLSearchParams({
    route: "dlt",
    sender_id: settings.senderId,
    message: settings.messageId,
    variables_values: otp,
    flash: "0",
    numbers: phone.replace(/^\+?91/, "").replace(/\D/g, ""),
  });
}

/** The result of [load], or null when it throws or takes longer than [timeoutMs]. */
export async function configWithin(
  load: () => Promise<AppConfigMap>,
  timeoutMs: number,
  onError: (err: unknown) => void = () => {},
): Promise<AppConfigMap | null> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  try {
    const timeout = new Promise<null>((resolve) => {
      timer = setTimeout(() => resolve(null), timeoutMs);
    });
    return await Promise.race([load(), timeout]);
  } catch (err) {
    onError(err);
    return null;
  } finally {
    clearTimeout(timer);
  }
}
