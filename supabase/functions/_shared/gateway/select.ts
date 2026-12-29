// Which gateway a new checkout uses (docs/PHONEPE_PLAN.md). Ported from CashAlert. Pure: the caller reads
// app_config (phonepe_percent, phonepe_test_phones) and the app's body.
//
// A mandate keeps the gateway it was opened on for life (its id says which: gatewayOf), so these
// rules only ever affect new checkouts. phonepe_percent 0 and an empty test list keep everyone on
// Cashfree; setting the percent back to 0 is the kill switch.
//
// Only new accounts: one created before app_config.new_scheme_users_since always gets Cashfree,
// and so does everyone while it is empty. Test phones skip this, so the owner can keep testing.
// The gateway never decides the plan or the price: plan_scheme.ts does, from its own rows and its
// own bucket (new_plan_users_since, new_plan_percent), so both gateways carry the same mix.

import { isOnDemandPhone } from "../on_demand.ts";
import { parseCutoff } from "../plan_scheme.ts";
import type { GatewayName } from "./types.ts";

export type GatewayChoiceReason =
  | "app_without_phonepe"
  | "phonepe_not_configured"
  | "phonepe_sandbox"
  | "test_phone"
  | "existing_account"
  | "percent"
  | "default";

export interface GatewayChoiceInput {
  /** The body's gateways list: an app that can open a PhonePe mandate sends "phonepe" in it. */
  appGateways: unknown;
  phonepeConfigured: boolean;
  /** app_config.phonepe_environment is exactly "production". */
  phonepeTakesRealMoney: boolean;
  phone: string | null;
  userId: string;
  testPhones: string[];
  /** app_config.phonepe_percent, parsed. */
  percent: number;
  /** When the account was made (profiles.created_at, else the login's), or null if unknown. */
  accountCreatedAt: string | null;
  /** app_config.new_scheme_users_since (ISO time, none given: UTC); empty or unreadable: nobody is new. */
  newUsersSince: string | null;
}

/** Whether the account was made at or after [since]. False when either time is missing or unreadable. */
export function isNewAccount(accountCreatedAt: string | null, since: string | null): boolean {
  const created = Date.parse(accountCreatedAt ?? "");
  const cutOff = parseCutoff(since);
  return Number.isFinite(created) && cutOff !== null && created >= cutOff;
}

/** Whole numbers 0 to 100; anything else is 0 (off). */
export function parsePhonePePercent(value: string | null | undefined): number {
  const trimmed = (value ?? "").trim();
  const percent = Number(trimmed);
  return trimmed !== "" && Number.isInteger(percent) && percent >= 0 && percent <= 100 ? percent : 0;
}

/** 0..99, the same for a user every time (FNV-1a of the user id), so a second tap keeps the gateway. */
export function userBucket(userId: string): number {
  let hash = 0x811c9dc5;
  for (let i = 0; i < userId.length; i++) {
    hash ^= userId.charCodeAt(i);
    hash = Math.imul(hash, 0x01000193) >>> 0;
  }
  return hash % 100;
}

export function chooseGateway(input: GatewayChoiceInput): { gateway: GatewayName; reason: GatewayChoiceReason } {
  const appCanPhonePe = Array.isArray(input.appGateways) && input.appGateways.includes("phonepe");
  if (!appCanPhonePe) return { gateway: "cashfree", reason: "app_without_phonepe" };
  if (!input.phonepeConfigured) return { gateway: "cashfree", reason: "phonepe_not_configured" };
  if (isOnDemandPhone(input.phone, input.testPhones)) return { gateway: "phonepe", reason: "test_phone" };
  // A sandbox payment costs nothing and would give real access: for test phones only.
  if (!input.phonepeTakesRealMoney) return { gateway: "cashfree", reason: "phonepe_sandbox" };
  if (!isNewAccount(input.accountCreatedAt, input.newUsersSince)) return { gateway: "cashfree", reason: "existing_account" };
  if (userBucket(input.userId) < input.percent) return { gateway: "phonepe", reason: "percent" };
  return { gateway: "cashfree", reason: "default" };
}
