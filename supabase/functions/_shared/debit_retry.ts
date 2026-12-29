// The retry ladder of a declined on-demand debit. Ported from Clean Wire (../Clenio, its D24, live
// since 2026-11-20, itself from Reelo and CashAlert's D-60), made period-aware with CashAlert's
// weekly rules (T-159, W-6). Owner's D-4: amounts, gaps and on/off are all app_config rows.
//
// A debit declined for no funds or a bank-side problem is tried again, step by step, at the amounts
// of the mandate's period's row, each never more than the mandate's own price. A paid try of any
// amount buys a full period; the next period is debited at the mandate's own price again.
//
// Timing:
// - month: each try is noticed at 22:00 IST and debited about 22:05 IST the next night (after
//   NPCI's evening peak), on the first night at least [gap] hours after the try before it.
// - week: noticed [gap] − 24 h 5 min after the decline (at once for a 24 h gap) and debited a day
//   later; a peak-hour block is retried at the time Cashfree names (on_demand.ts retryPlan). Every
//   try is debited within RETRY_WINDOW_MS.week of the cycle's first decline: a week's retries never
//   run into the next week.
// Bounds: a decline settled over a day ago is never retried (STALE_DECLINE_MS), so switching the
// ladder on later does not reach back; and no try is debited past the window after the cycle's
// first decline: 7 days for a week, the ladder's own span (steps × gap + 2 days) for a month.
//
// A retry is a new mandate_debits row for the same cycle (attempt + 1, retry_step + 1) with its own
// payment id, so it goes through on-demand-debits' usual steps: notice, debit, result. The ladder
// stops by itself when a try is paid, the user cancels or moves to another mandate (the row ends
// skipped), the bank refuses for a reason a retry cannot fix, the last step fails, or (weekly) the
// next try would fall after the week.
//
// Settings (app_config, private, read every run, no release needed):
//   debit_retry_enabled             'true' to retry; anything else stops every retry
//   debit_retry_amounts_<period>    e.g. '299,299,199,99,11,1'  one amount per step, at most ten, each ≥ 1
//   debit_retry_gap_hours_<period>  whole hours, 24 to 168
// There is no built-in ladder: a missing or unusable row turns that period's retries off (fails
// closed) and on-demand-debits logs a warning.
//
// The rules are here, without network or database, and covered by debit_retry.test.ts.

import { debitPaymentId, EXECUTE_WAIT_MS, istDate, type Period } from "./on_demand.ts";

const MAX_RETRY_STEPS = 10;
const MIN_RETRY_AMOUNT = 1;
const MIN_GAP_HOURS = 24;
const MAX_GAP_HOURS = 168;
const HOUR_MS = 60 * 60 * 1000;
const DAY_MS = 24 * HOUR_MS;
/**
 * The job sends the night's notices over a few minutes, so a monthly try may be debited a little
 * after 22:05; up to this much is still "on time" and keeps the next try on its own night.
 */
const TRY_SLACK_MS = 15 * 60 * 1000;
/** Monthly retry notices go out at 22:00 IST, so the debit lands about 22:05 IST, after NPCI's evening peak. */
export const RETRY_NOTICE_TIME_IST = "22:00:00";
/**
 * How long after the cycle's first decline a try may still be debited. A week: inside the week.
 * A month has no fixed window: its bound is the ladder's own span (monthlyLadderSpanMs).
 */
export const RETRY_WINDOW_MS: Record<Period, number | null> = { month: null, week: 7 * DAY_MS };
/** Slack on a monthly ladder's span, for nights a try waited past its gap (peak hours, job lag). */
const MONTHLY_SPAN_SLACK_MS = 2 * DAY_MS;
/**
 * A decline settled longer ago than this is never retried. The planner runs every minute, so a
 * decline it should act on is minutes old; an older one was declined while retries were off (or a
 * ladder row was unusable), and switching them on later must not reach back to it.
 */
export const STALE_DECLINE_MS = DAY_MS;

/**
 * How long a monthly ladder may run after the cycle's first decline: every step at its gap, plus
 * two days. Past it a try is not planned (after_cycle_end), so an old cycle never gets a late try
 * when the settings change.
 */
export function monthlyLadderSpanMs(settings: RetrySettings): number {
  return settings.amounts.length * settings.gapHours * HOUR_MS + MONTHLY_SPAN_SLACK_MS;
}

export interface RetrySettings {
  period: Period;
  /** debit_retry_enabled is 'true' and both of the period's rows are usable. */
  enabled: boolean;
  /** What step 1, 2, ... charges, before the cap at the mandate's own price; empty when unusable. */
  amounts: number[];
  /** The least time between one try's debit and the next; 0 when unusable. */
  gapHours: number;
  /** The rows that turned retries off although the switch is on: logged as a warning. */
  invalid: string[];
}

export function retryAmountsKey(period: Period): string {
  return `debit_retry_amounts_${period}`;
}

export function retryGapKey(period: Period): string {
  return `debit_retry_gap_hours_${period}`;
}

/**
 * One amount per step. Null (no ladder) when it is missing, has an empty or unreadable step, a
 * step under ₹1, or more than ten steps.
 */
export function parseRetryAmounts(value: string | null | undefined): number[] | null {
  const parts = (value ?? "").split(",").map((part) => part.trim());
  if (parts.length > MAX_RETRY_STEPS || parts.some((part) => part === "")) return null;
  const amounts = parts.map(Number);
  const valid = amounts.every((amount) => Number.isFinite(amount) && amount >= MIN_RETRY_AMOUNT);
  return valid ? amounts.map((amount) => Math.round(amount * 100) / 100) : null;
}

/** Whole hours, 24 (a notice needs a day) to 168, else null. */
export function parseRetryGapHours(value: string | null | undefined): number | null {
  const trimmed = (value ?? "").trim();
  const hours = Number(trimmed);
  const usable = trimmed !== "" && Number.isInteger(hours) && hours >= MIN_GAP_HOURS && hours <= MAX_GAP_HOURS;
  return usable ? hours : null;
}

export function parseRetrySettings(map: Record<string, string | undefined>, period: Period): RetrySettings {
  const switchedOn = (map.debit_retry_enabled ?? "").trim().toLowerCase() === "true";
  const amounts = parseRetryAmounts(map[retryAmountsKey(period)]);
  const gapHours = parseRetryGapHours(map[retryGapKey(period)]);
  const invalid = switchedOn
    ? [
      ...(amounts === null ? [retryAmountsKey(period)] : []),
      ...(gapHours === null ? [retryGapKey(period)] : []),
    ]
    : [];
  return {
    period,
    enabled: switchedOn && amounts !== null && gapHours !== null,
    amounts: amounts ?? [],
    gapHours: gapHours ?? 0,
    invalid,
  };
}

export type FailureType = "insufficient_funds" | "bank_issue" | "other";

/** Cashfree says "insufficient funds"; PhonePe INSUFFICIENT_BALANCE or INSUFFICIENT_FUNDS, or NPCI's Z9. */
const INSUFFICIENT_FUNDS = /insufficient[\s_]+(funds|balance)|\bz9\b/i;
/** The user's bank briefly unable to debit: may clear by itself. */
const BANK_ISSUE = /cut-?off\s+is\s+in\s+process|cbs\s+offline/i;

/** The kind of decline, from the bank's reason; also an event property (failure_type). */
export function failureType(error: string | null | undefined): FailureType {
  if (INSUFFICIENT_FUNDS.test(error ?? "")) return "insufficient_funds";
  if (BANK_ISSUE.test(error ?? "")) return "bank_issue";
  return "other";
}

/** Only these move up the ladder; anything else (mandate revoked, account closed...) ends it. */
export function isSoftDecline(error: string | null | undefined): boolean {
  return failureType(error) !== "other";
}

/** Cashfree's payment id for try [attempt] of a cycle: <subscription id>_d<cycle>_r<attempt>. */
export function retryPaymentId(subscriptionId: string, cycle: number, attempt: number): string {
  return `${debitPaymentId(subscriptionId, cycle)}_r${attempt}`;
}

function addDays(day: string, days: number): string {
  return new Date(Date.parse(`${day}T00:00:00Z`) + days * DAY_MS).toISOString().slice(0, 10);
}

/** [day]'s 22:00 IST, when that night's monthly retry notices go out, in epoch ms. */
function noticeNightMs(day: string): number {
  return Date.parse(`${day}T${RETRY_NOTICE_TIME_IST}+05:30`);
}

/**
 * When the next monthly try's notice goes out: the first 22:00 IST at or after
 * max(lastTryAt + gapHours − 15 min − EXECUTE_WAIT_MS, now). So the debit, 24 h 5 min after the
 * notice, is the first 22:05 IST at least [gapHours] after [lastTryAt] (the declined debit), and an
 * old decline is noticed at the next 22:00 IST, never in the past.
 */
export function retryNoticeAt(lastTryAt: Date, gapHours: number, now: Date): Date {
  const earliestDebit = lastTryAt.getTime() + gapHours * HOUR_MS - TRY_SLACK_MS;
  const from = Math.max(earliestDebit - EXECUTE_WAIT_MS, now.getTime());
  const day = istDate(new Date(from));
  return new Date(noticeNightMs(noticeNightMs(day) >= from ? day : addDays(day, 1)));
}

/**
 * When the next weekly try's notice goes out (CashAlert's W-6): so that the debit, 24 h 5 min
 * after it, is [gapHours] after [lastTryAt]; at once for a 24 h gap, never in the past.
 */
export function weeklyRetryNoticeAt(lastTryAt: Date, gapHours: number, now: Date): Date {
  return new Date(Math.max(lastTryAt.getTime() + gapHours * HOUR_MS - EXECUTE_WAIT_MS, now.getTime()));
}

/** A declined debit, as the retry planner reads it (view on_demand_declined_debits). */
export interface DeclinedDebit {
  user_id: string;
  cashfree_subscription_id: string;
  /** The mandate's period: which ladder applies. */
  period: Period;
  cycle: number;
  /** 0 for the debit itself, then one more for every retry. */
  attempt: number;
  /** The ladder step this row was: 0 for the debit itself. */
  retry_step: number;
  payment_id: string;
  amount: number | string;
  /** The cycle's own price (its first debit's amount); null if unknown. */
  full_amount: number | string | null;
  error: string | null;
  executed_at: string | null;
  /** When the cycle's first debit (attempt 0) was taken: the weekly window starts there. */
  first_executed_at: string | null;
  updated_at: string;
}

export type StopReason =
  | "retry_disabled"
  | "not_retryable"
  | "no_more_attempts"
  | "after_cycle_end"
  | "stale_decline";

export type RetryDecision =
  | {
    kind: "retry";
    step: number;
    amount: number;
    /** The mandate's own price for this cycle; a try below it is discounted. */
    fullAmount: number;
    noticeAt: string;
    /** The IST day the try is debited. */
    debitDate: string;
  }
  | { kind: "stop"; reason: StopReason };

/** The next try of a declined debit on the ladder of [settings] (its own period's), or why there is none. */
export function nextRetry(declined: DeclinedDebit, settings: RetrySettings, now: Date): RetryDecision {
  if (!settings.enabled) return { kind: "stop", reason: "retry_disabled" };
  if (!isSoftDecline(declined.error)) return { kind: "stop", reason: "not_retryable" };
  const step = declined.retry_step + 1;
  if (step > settings.amounts.length) return { kind: "stop", reason: "no_more_attempts" };
  if (now.getTime() - Date.parse(declined.updated_at) > STALE_DECLINE_MS) {
    return { kind: "stop", reason: "stale_decline" };
  }

  const fullAmount = Number(declined.full_amount ?? declined.amount);
  const amount = Math.min(settings.amounts[step - 1], fullAmount);
  const lastTryAt = new Date(declined.executed_at ?? declined.updated_at);
  const noticeAt = settings.period === "week"
    ? weeklyRetryNoticeAt(lastTryAt, settings.gapHours, now)
    : retryNoticeAt(lastTryAt, settings.gapHours, now);
  const debitAt = noticeAt.getTime() + EXECUTE_WAIT_MS;
  const window = RETRY_WINDOW_MS[settings.period] ?? monthlyLadderSpanMs(settings);
  {
    const firstAt = Date.parse(declined.first_executed_at ?? declined.executed_at ?? declined.updated_at);
    if (debitAt >= firstAt + window) return { kind: "stop", reason: "after_cycle_end" };
  }
  const debitDate = istDate(new Date(debitAt));
  return { kind: "retry", step, amount, fullAmount, noticeAt: noticeAt.toISOString(), debitDate };
}

export interface RetryDebitRow {
  user_id: string;
  cashfree_subscription_id: string;
  cycle: number;
  attempt: number;
  retry_step: number;
  payment_id: string;
  /** The try it follows; unique in mandate_debits, so a retry is planned once. */
  source_payment_id: string;
  amount: number;
  next_at: string;
  /**
   * The notice time: on-demand-debits gives up on a row still open 3 days after created_at, and a
   * monthly retry is planned up to the gap (72 h) before its notice, so its clock starts when it is due.
   */
  created_at: string;
}

/** The mandate_debits row for a planned retry. */
export function retryRow(declined: DeclinedDebit, decision: Extract<RetryDecision, { kind: "retry" }>): RetryDebitRow {
  const attempt = declined.attempt + 1;
  return {
    user_id: declined.user_id,
    cashfree_subscription_id: declined.cashfree_subscription_id,
    cycle: declined.cycle,
    attempt,
    retry_step: decision.step,
    payment_id: retryPaymentId(declined.cashfree_subscription_id, declined.cycle, attempt),
    source_payment_id: declined.payment_id,
    amount: decision.amount,
    next_at: decision.noticeAt,
    created_at: decision.noticeAt,
  };
}

/** The Debit Retry events, all from on-demand-debits (docs/10-analytics.md). */
export const RETRY_EVENT = {
  scheduled: "Debit Retry Scheduled",
  succeeded: "Debit Retry Succeeded",
  failed: "Debit Retry Failed",
  ended: "Debit Retry Ended",
} as const;

/** The fields every Debit Retry event carries. */
export function retryEventProperties(input: {
  step: number;
  amount: number;
  fullAmount: number;
  maxRetries: number;
  period: Period;
  failureType?: FailureType;
}): Record<string, unknown> {
  return {
    source: "on_demand_debits",
    retry_count: input.step,
    amount: input.amount,
    full_amount: input.fullAmount,
    discounted: input.amount < input.fullAmount,
    max_retries: input.maxRetries,
    plan_period: input.period,
    currency: "INR",
    ...(input.failureType ? { failure_type: input.failureType } : {}),
  };
}
