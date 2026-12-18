// On-demand mandates: we send the pre-debit notice and take each period's amount ourselves.
// Ported from Clean Wire (../Clenio, live since 2026-11-13), itself from Reelo, made period-aware
// with CashAlert's weekly rules (its T-159 / D-65): a mandate has a period, `month` or `week`, and
// an amount, both fixed when it is approved (on_demand_mandates) and never re-read from settings.
//
// A PERIODIC mandate (every legacy user) is debited by Cashfree on its own schedule, with its own
// pre-debit notice. create-cashfree-subscription opens an ON_DEMAND mandate instead for a user
// public.my_plan / plan_scheme.ts puts on the on_demand scheme. on-demand-debits then drives every
// debit with Cashfree's controlled flow (API 2026-01-01, UPI AutoPay only):
//   1. send the notice for the next debit: five minutes after the trial (or after any payment on
//      the test cycle), otherwise a day before the paid period (month or week) ends
//   2. 24 h and 5 min after the notice (NPCI's minimum is 24 h), execute the debit; NPCI blocks
//      debits in peak hours, and Cashfree names the time to try again
//   3. read the result; a paid debit is recorded like any other and starts the next period, a
//      failed one is recorded as failed and ends access; a soft decline (no funds, a bank-side
//      problem) may be tried again on the retry ladder (debit_retry.ts)
// The debit therefore lands a little after the paid period ends, hours later in peak hours, so an
// on-demand subscriber's access runs ACCESS_GRACE_MS past the period (accessEndsAt), on
// profiles.subscription_ends_at only: the ledger keeps the real period, which times the next debit.
//
// The rules are here, without network or database, and covered by on_demand.test.ts.

import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import type { Period } from "./plan_scheme.ts";

export type { Period } from "./plan_scheme.ts";

/** The controlled notify and execute APIs exist only in this version. */
export const CONTROLLED_API_VERSION = "2026-01-01";

const MINUTE_MS = 60 * 1000;
const HOUR_MS = 60 * MINUTE_MS;
const IST_OFFSET_MS = 330 * MINUTE_MS;
export const NOTICE_DELAY_MS = 5 * MINUTE_MS;
/** The notice goes out a day before the paid period ends, so the debit lands as it ends. */
export const PERIOD_NOTICE_LEAD_MS = 24 * HOUR_MS;
/** A notice that fell due longer ago than this is never sent (the job was off, say): too late. */
export const LATE_NOTICE_MS = 3 * 24 * HOUR_MS;
/** NPCI wants 24 h between the notice and the debit; the 5 min margin covers clock drift. */
export const EXECUTE_WAIT_MS = 24 * HOUR_MS + 5 * MINUTE_MS;
export const RETRY_AFTER_MS = 30 * MINUTE_MS;
/** Six tries half an hour apart for a refusal that names no time to try again. */
export const MAX_TRIES = 6;
/**
 * How long an on-demand subscriber keeps access past the paid period. has_active_subscription has
 * no grace, and the debit comes 10 min or more after the period ends; NPCI's evening peak block
 * (17:00–21:30) can hold it 4½ h more (Reelo's first debit: 2 h 13 min after the trial ended).
 */
export const ACCESS_GRACE_MS = 6 * HOUR_MS;

/** The debit states on-demand-debits still has work for. */
export const OPEN_STATUSES = ["planned", "notified", "executing"] as const;
export type DebitStatus = typeof OPEN_STATUSES[number] | "paid" | "failed" | "skipped";

/** "9818599939, +91 98185 99930" -> ["9818599939", "9818599930"]. Anything shorter is dropped. */
export function parseTestPhones(value: string | null | undefined): string[] {
  return (value ?? "")
    .split(",")
    .map((part) => part.replace(/\D/g, ""))
    .filter((digits) => digits.length >= 10)
    .map((digits) => digits.slice(-10));
}

export function isOnDemandPhone(phone: string | null | undefined, testPhones: string[]): boolean {
  const digits = (phone ?? "").replace(/\D/g, "");
  return digits.length >= 10 && testPhones.includes(digits.slice(-10));
}

/**
 * When the next notice goes out. test_daily: five minutes after each payment, so renewal can be
 * tested in a day; only while the phone is in on_demand_test_phones. regular: a day before the
 * paid period (the mandate's month or week) ends. Separate from the period, which says how much
 * access a paid debit buys.
 */
export type Cadence = "test_daily" | "regular";

/** The cadence of an on-demand checkout: the daily test cycle for a test phone, else regular. */
export function checkoutCadence(phone: string | null | undefined, testPhones: string[]): Cadence {
  return isOnDemandPhone(phone, testPhones) ? "test_daily" : "regular";
}

/**
 * An ON_DEMAND plan has no amount or interval: only the most one debit may take, here the
 * period's own price, which is also what every debit of the mandate asks for.
 */
export function onDemandPlanDetails(input: { planName: string; amount: number; period: Period }) {
  return {
    plan_name: input.planName,
    plan_type: "ON_DEMAND",
    plan_max_amount: input.amount,
    plan_currency: "INR",
    plan_note: `₹${input.amount}/${input.period} after 24-hour trial`,
  };
}

/** The end of an on-demand subscriber's access: the paid period plus ACCESS_GRACE_MS. */
export function accessEndsAt(planEndsAt: string, onDemand: boolean): string {
  return onDemand ? new Date(Date.parse(planEndsAt) + ACCESS_GRACE_MS).toISOString() : planEndsAt;
}

/** The calendar day in India, "YYYY-MM-DD". */
export function istDate(at: Date = new Date()): string {
  return new Date(at.getTime() + IST_OFFSET_MS).toISOString().slice(0, 10);
}

export function debitPaymentId(subscriptionId: string, cycle: number): string {
  return `${subscriptionId}_d${cycle}`;
}

/** A debit or retry on-demand-debits made: <subscription id>_d<cycle>[_r<attempt>]. */
const DEBIT_PAYMENT_ID = /_d\d+(_r\d+)?$/;

export function isDebitPaymentId(paymentId: string | null | undefined): boolean {
  return DEBIT_PAYMENT_ID.test(paymentId ?? "");
}

/**
 * One id per try and debit day, also used as the idempotency key: a repeat after a network error
 * is the same request, while a try after a refusal, or a notice for a later day, is a new one
 * (Cashfree would replay the refusal, or refuse a different body under the same key).
 */
export function noticeId(paymentId: string, tries: number, scheduleDate: string): string {
  return `${paymentId}_n${tries + 1}_${scheduleDate.slice(0, 10).replace(/-/g, "")}`;
}

export function executionId(paymentId: string, tries: number): string {
  return `${paymentId}_e${tries + 1}`;
}

/** A successful payment, as subscription_payments has it; plan_ends_at is the end of what it bought. */
export interface PaymentTimes {
  paid_at: string | null;
  created_at: string;
  plan_ends_at: string | null;
}

function paidTime(payment: PaymentTimes): string {
  return payment.paid_at ?? payment.created_at;
}

/**
 * When the notice for the debit after [payment] goes out. Never sooner than five minutes after it.
 * Regular: a day before the period it bought ends (a month or a week: plan_ends_at already says
 * which), so the debit, 24 h 5 min after the notice, lands as it ends; for the 24-hour trial that
 * is already past, so five minutes after the trial.
 */
export function noticeDueAt(payment: PaymentTimes, cadence: Cadence): Date {
  const soonest = Date.parse(paidTime(payment)) + NOTICE_DELAY_MS;
  if (cadence === "test_daily" || !payment.plan_ends_at) return new Date(soonest);
  return new Date(Math.max(soonest, Date.parse(payment.plan_ends_at) - PERIOD_NOTICE_LEAD_MS));
}

/**
 * When a debit noticed at [notifiedAt] may be executed, and the date the notice gives the bank.
 * Cashfree reads only the date; it must be the day of the execution, T+1 or T+2 here.
 */
export function debitSchedule(notifiedAt: Date): { executeAfter: Date; scheduleDate: string } {
  const executeAfter = new Date(notifiedAt.getTime() + EXECUTE_WAIT_MS);
  return { executeAfter, scheduleDate: `${istDate(executeAfter)}T00:00:00+05:30` };
}

/**
 * Whether the debit was not taken on the day its notice named (the job was late, or retries
 * crossed midnight IST). The bank expects the debit on that day, so a new notice is needed.
 */
export function isNoticeStale(scheduleDate: string | null | undefined, now: Date): boolean {
  return !!scheduleDate && istDate(now) > scheduleDate;
}

// A mandate in any other state (pending bank approval, on hold, paused) may still become ACTIVE.
const CLOSED_MANDATE_STATUSES = new Set([
  "CANCELLED",
  "CUSTOMER_CANCELLED",
  "EXPIRED",
  "LINK_EXPIRED",
  "CARD_EXPIRED",
  "COMPLETED",
]);

/** Cashfree's mandate status: debit it, wait for it, or end the cycle. */
export function mandateVerdict(status: string | null | undefined): "go" | "wait" | "end" {
  const normalized = (status ?? "").toUpperCase();
  if (normalized === "ACTIVE") return "go";
  return CLOSED_MANDATE_STATUSES.has(normalized) ? "end" : "wait";
}

const FAILED_STATUSES = new Set(["FAILED", "CANCELLED", "REJECTED", "EXPIRED"]);

/** Cashfree's status of a controlled notice or execution. */
export function attemptOutcome(status: string | null | undefined): "done" | "failed" | "wait" {
  const normalized = (status ?? "").toUpperCase();
  if (normalized === "SUCCESS") return "done";
  return FAILED_STATUSES.has(normalized) ? "failed" : "wait";
}

export type RetryPlan = { kind: "retry"; tries: number; at: string } | { kind: "give_up"; tries: number };

/**
 * The time Cashfree names when NPCI blocks AutoPay debits in peak hours ("Payment execution is
 * blocked during peak hours. Next allowed timestamp: 2026-11-07 21:31:00", in IST), or null.
 */
export function nextAllowedAt(message: string | null | undefined): Date | null {
  const match = /Next allowed timestamp:\s*(\d{4}-\d{2}-\d{2})[ T](\d{2}:\d{2}:\d{2})/i.exec(message ?? "");
  if (!match) return null;
  const at = Date.parse(`${match[1]}T${match[2]}+05:30`);
  return Number.isFinite(at) ? new Date(at) : null;
}

/**
 * After a refusal or a try that could not go ahead: half an hour later, or never. A peak-hour block
 * is not a refusal of the debit: it is tried again a minute after the time Cashfree names, and never
 * gives up (the row's 3-day limit still applies). It takes a new id all the same, since the old key
 * would replay the block.
 */
export function retryPlan(tries: number, now: Date, refusal?: string | null): RetryPlan {
  const allowedAt = nextAllowedAt(refusal);
  if (allowedAt && allowedAt > now) {
    return { kind: "retry", tries: tries + 1, at: new Date(allowedAt.getTime() + MINUTE_MS).toISOString() };
  }
  const next = tries + 1;
  if (next >= MAX_TRIES) return { kind: "give_up", tries: next };
  return { kind: "retry", tries: next, at: new Date(now.getTime() + RETRY_AFTER_MS).toISOString() };
}

/** A successful payment on an on-demand mandate, as the view on_demand_payments_due lists it. */
export interface PaidPayment extends PaymentTimes {
  cashfree_subscription_id: string;
  user_id: string;
  payment_id: string;
  cadence: Cadence;
  /** The mandate's own price (on_demand_mandates.amount), fixed at approval. */
  mandate_amount: number | string;
}

export interface DebitSummary {
  cashfree_subscription_id: string;
  cycle: number;
  source_payment_id: string;
  status: string;
}

export interface DebitPlan {
  user_id: string;
  cashfree_subscription_id: string;
  cycle: number;
  payment_id: string;
  source_payment_id: string;
  amount: number;
  next_at: string;
}

/**
 * The next debit of each mandate: planned from its latest successful payment (the trial, or the
 * debit just paid) once its notice is due, unless that payment already started one or a debit is
 * still under way. A row is made only when there is work for it, so a mandate has no row during
 * its paid period. Every debit asks for the mandate's own price, never today's settings.
 */
export function paymentsToPlan(payments: PaidPayment[], debits: DebitSummary[], now: Date): DebitPlan[] {
  const latest = new Map<string, PaidPayment>();
  for (const payment of payments) {
    const current = latest.get(payment.cashfree_subscription_id);
    if (!current || Date.parse(paidTime(payment)) > Date.parse(paidTime(current))) {
      latest.set(payment.cashfree_subscription_id, payment);
    }
  }

  const plans: DebitPlan[] = [];
  for (const [subscriptionId, payment] of latest) {
    const mine = debits.filter((debit) => debit.cashfree_subscription_id === subscriptionId);
    if (mine.some((debit) => debit.source_payment_id === payment.payment_id)) continue;
    if (mine.some((debit) => (OPEN_STATUSES as readonly string[]).includes(debit.status))) continue;
    const amount = Number(payment.mandate_amount);
    if (!Number.isFinite(amount) || amount <= 0) continue;
    const dueAt = noticeDueAt(payment, payment.cadence);
    if (dueAt > now || now.getTime() - dueAt.getTime() > LATE_NOTICE_MS) continue;
    const cycle = mine.reduce((max, debit) => Math.max(max, debit.cycle), 0) + 1;
    plans.push({
      user_id: payment.user_id,
      cashfree_subscription_id: subscriptionId,
      cycle,
      payment_id: debitPaymentId(subscriptionId, cycle),
      source_payment_id: payment.payment_id,
      amount,
      next_at: dueAt.toISOString(),
    });
  }
  return plans;
}

/** An on-demand mandate as on_demand_mandates keeps it: fixed at approval. */
export interface OnDemandMandate {
  cashfree_subscription_id: string;
  cadence: Cadence;
  period: Period;
  amount: number;
}

// The table is not there: Postgres' own code, or PostgREST's when its schema cache lacks it.
const MISSING_TABLE_CODES = new Set(["42P01", "PGRST205"]);

/**
 * The on-demand mandate [subscriptionId] is, or null for a PERIODIC one. Null while the table does
 * not exist yet, so the functions that ask can be deployed before the migration. Any other
 * database error throws: guessing "PERIODIC" would give an on-demand subscriber a month instead of
 * a week, or end their access without its buffer.
 */
export async function findOnDemandMandate(
  client: SupabaseClient,
  subscriptionId: string,
): Promise<OnDemandMandate | null> {
  const { data, error } = await client
    .from("on_demand_mandates")
    .select("cashfree_subscription_id, cadence, period, amount")
    .eq("cashfree_subscription_id", subscriptionId)
    .maybeSingle();
  if (error && MISSING_TABLE_CODES.has(error.code ?? "")) return null;
  if (error) throw new Error(`on_demand_mandates: ${error.message}`);
  if (!data) return null;
  const row = data as Record<string, unknown>;
  return {
    cashfree_subscription_id: String(row.cashfree_subscription_id),
    cadence: row.cadence === "test_daily" ? "test_daily" : "regular",
    period: row.period === "week" ? "week" : "month",
    amount: Number(row.amount),
  };
}
