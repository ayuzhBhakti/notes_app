// The plan a user is offered: which mandate scheme, which period, which prices. One rule, used by
// create-cashfree-subscription to decide what to open. Its SQL twin is public.my_plan (migration
// 20261229181000_price_test.sql, first in 20261216120000), which the app calls to know what to show: keep the two in
// step, rule for rule (supabase/tests/my_plan.sql runs the same cases against the SQL).
//
// - legacy: today's PERIODIC monthly mandate at cashfree_recurring_amount. Every account created
//   before app_config.new_plan_users_since (blank: every account), for good (owner's D-3), and
//   every newer account outside app_config.new_plan_percent.
// - on_demand: an ON_DEMAND mandate on-demand-debits drives. Accounts created at or after the
//   cut-off whose bucket (from the account id, so it never changes) is below new_plan_percent, and
//   phones in on_demand_test_phones whatever their age or bucket. The period is the install
//   source's webview_sources.plan_period, else app_config.plan_period; the price is monthly_amount
//   or weekly_amount. A week with no usable weekly_amount is offered as a month: never an unpriced
//   week. A phone in price_test_phones pays price_test_amount instead, on this scheme only, so a
//   real debit can be tried cheaply without changing anyone else's price (CashAlert's rows).
//
// Pure: the caller reads the rows (with the source's pricing already overlaid, as
// applySourcePricing does) and passes a reader.

import { isOnDemandPhone, parseTestPhones } from "./on_demand.ts";

export type Period = "month" | "week";
export type Scheme = "legacy" | "on_demand";

/** What my_plan returns, and what checkout opens. Field names are the RPC's JSON keys. */
export interface UserPlan {
  scheme: Scheme;
  period: Period;
  trial_amount: number;
  recurring_amount: number;
}

export type ConfigReader = (key: string) => string;

export const DEFAULT_TRIAL_AMOUNT = 3;
export const DEFAULT_RECURRING_AMOUNT = 299;
/** Amounts in money rows: digits, an optional decimal part, above zero. The SQL uses the same. */
const AMOUNT_PATTERN = /^[0-9]+(\.[0-9]+)?$/;
/** The cut-off: an ISO date, optional time, optional zone (none = UTC). The SQL uses the same. */
const CUTOFF_PATTERN = /^\d{4}-\d{2}-\d{2}([T ]\d{2}:\d{2}(:\d{2}(\.\d{1,6})?)?)?(Z|[+-]\d{2}(:?\d{2})?)?$/;
const PERCENT_PATTERN = /^[0-9]{1,3}$/;
const UUID_PATTERN = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;
/** Accounts are split into this many buckets, so one bucket is one percent. */
const BUCKETS = 100;
/** How close a shown amount must be to the server's (float noise from JSON). */
const AMOUNT_TOLERANCE = 0.005;

export function parseAmount(value: string | null | undefined): number | null {
  const trimmed = (value ?? "").trim();
  if (!AMOUNT_PATTERN.test(trimmed)) return null;
  // Rounded to paise, as numeric(10,2) stores it, so a mandate's cap is the amount it keeps.
  const amount = Math.round(Number(trimmed) * 100) / 100;
  return Number.isFinite(amount) && amount > 0 ? amount : null;
}

export function asPeriod(value: unknown): Period | null {
  if (typeof value !== "string") return null;
  const normalized = value.trim().toLowerCase();
  return normalized === "month" || normalized === "week" ? normalized : null;
}

/** new_plan_users_since as epoch ms, or null when blank or unreadable (nobody is new). */
export function parseCutoff(value: string | null | undefined): number | null {
  const trimmed = (value ?? "").trim();
  if (!CUTOFF_PATTERN.test(trimmed)) return null;
  let iso = trimmed.replace(" ", "T");
  if (iso.length === 10) iso += "T00:00:00";
  const zone = /(Z|[+-]\d{2}(:?\d{2})?)$/.exec(iso.slice(10))?.[0];
  if (!zone) {
    iso += "Z";
  } else if (/^[+-]\d{2}$/.test(zone)) {
    iso += ":00";
  } else if (/^[+-]\d{4}$/.test(zone)) {
    iso = `${iso.slice(0, -2)}:${iso.slice(-2)}`;
  }
  const at = Date.parse(iso);
  return Number.isFinite(at) ? at : null;
}

/**
 * new_plan_percent: how many in 100 of the accounts made since the cut-off get the new plan. Blank
 * or anything but a whole number from 0 to 100 is 0: a typo must never put everyone on it.
 */
export function parsePercent(value: string | null | undefined): number {
  const trimmed = (value ?? "").trim();
  if (!PERCENT_PATTERN.test(trimmed)) return 0;
  const percent = Number(trimmed);
  return percent <= BUCKETS ? percent : 0;
}

/**
 * The account's bucket, 0 to 99, from the last 8 hex digits of its id: the same on every request,
 * so a user always sees the same plan, and raising the percent only adds users. Null for no id.
 */
export function planBucket(userId: string | null | undefined): number | null {
  const id = (userId ?? "").trim();
  return UUID_PATTERN.test(id) ? parseInt(id.slice(-8), 16) % BUCKETS : null;
}

export interface PlanInput {
  /** app_config rows, with the install source's pricing columns overlaid. */
  config: ConfigReader;
  /** The active webview_sources row's plan_period for the install source, if any. */
  sourcePeriod: string | null | undefined;
  /** profiles.created_at, else the account's sign-up time. */
  createdAt: string | null | undefined;
  /** profiles.phone, else the account's phone. */
  phone: string | null | undefined;
  /** The account id: decides its bucket for new_plan_percent. */
  userId: string | null | undefined;
}

export function isNewPlanUser(input: PlanInput): boolean {
  if (isOnDemandPhone(input.phone, parseTestPhones(input.config("on_demand_test_phones")))) return true;
  const cutoff = parseCutoff(input.config("new_plan_users_since"));
  if (cutoff === null) return false;
  const created = input.createdAt ? Date.parse(input.createdAt) : NaN;
  if (!Number.isFinite(created) || created < cutoff) return false;
  const bucket = planBucket(input.userId);
  return bucket !== null && bucket < parsePercent(input.config("new_plan_percent"));
}

export function resolveUserPlan(input: PlanInput): UserPlan {
  const trial = parseAmount(input.config("cashfree_trial_amount")) ?? DEFAULT_TRIAL_AMOUNT;
  const legacyRecurring = parseAmount(input.config("cashfree_recurring_amount")) ?? DEFAULT_RECURRING_AMOUNT;
  if (!isNewPlanUser(input)) {
    return { scheme: "legacy", period: "month", trial_amount: trial, recurring_amount: legacyRecurring };
  }
  const wanted = asPeriod(input.sourcePeriod) ?? asPeriod(input.config("plan_period")) ?? "month";
  const weekly = parseAmount(input.config("weekly_amount"));
  const testPrice = isOnDemandPhone(input.phone, parseTestPhones(input.config("price_test_phones")))
    ? parseAmount(input.config("price_test_amount"))
    : null;
  if (wanted === "week" && weekly !== null) {
    return { scheme: "on_demand", period: "week", trial_amount: trial, recurring_amount: testPrice ?? weekly };
  }
  const monthly = parseAmount(input.config("monthly_amount")) ?? legacyRecurring;
  return { scheme: "on_demand", period: "month", trial_amount: trial, recurring_amount: testPrice ?? monthly };
}

/** Whether the app showed this plan: same period, same recurring amount. */
export function matchesShownPlan(plan: UserPlan, shownPeriod: unknown, shownAmount: unknown): boolean {
  const amount = typeof shownAmount === "number"
    ? (Number.isFinite(shownAmount) ? shownAmount : null)
    : typeof shownAmount === "string"
    ? parseAmount(shownAmount)
    : null;
  return asPeriod(shownPeriod) === plan.period && amount !== null &&
    Math.abs(amount - plan.recurring_amount) < AMOUNT_TOLERANCE;
}

/** The name UPI apps show for an ON_DEMAND mandate: plan_name_<period>, else "<app> Monthly/Weekly". */
export function planNameFor(config: ConfigReader, period: Period, appName: string): string {
  return config(`plan_name_${period}`) || `${appName} ${period === "week" ? "Weekly" : "Monthly"}`;
}
