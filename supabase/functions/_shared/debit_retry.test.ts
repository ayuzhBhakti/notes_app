// Tests for the debit-retry ladder (ported from Clean Wire's D24, made period-aware): the settings (from app_config only,
// failing closed), which declines are worth retrying, what each try charges, when it is noticed and
// debited, and when the ladder stops.
// Run with: deno test supabase/functions/_shared/debit_retry.test.ts

import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  type DeclinedDebit,
  failureType,
  isSoftDecline,
  monthlyLadderSpanMs,
  RETRY_WINDOW_MS,
  STALE_DECLINE_MS,
  nextRetry,
  parseRetryAmounts,
  parseRetryGapHours,
  parseRetrySettings,
  type RetrySettings,
  retryEventProperties,
  retryNoticeAt,
  retryPaymentId,
  retryRow,
  weeklyRetryNoticeAt,
} from "./debit_retry.ts";

const MANDATE = "ev_0123456789ab_1793000000000";
const USER = "0b6f1c8e-4a7d-4c2b-9f00-1a2b3c4d5e6f";
const INSUFFICIENT = "DEBIT HAS BEEN FAILED|INSUFFICIENT FUNDS IN CUSTOMER (REMITTER) ACCOUNT";
/** Clean Wire's ladder, as it would be written in app_config.debit_retry_amounts_month. */
const LADDER_ROW = "499,499,299,199,99,11,1";
const ROWS: Record<string, string | undefined> = {
  debit_retry_enabled: "true",
  debit_retry_amounts_month: LADDER_ROW,
  debit_retry_gap_hours_month: "72",
};
const SETTINGS: RetrySettings = {
  period: "month",
  enabled: true,
  amounts: [499, 499, 299, 199, 99, 11, 1],
  gapHours: 72,
  invalid: [],
};
// 20 Nov 2026, 15:00 IST.
const NOW = new Date("2026-11-20T09:30:00Z");

function declined(overrides: Partial<DeclinedDebit> = {}): DeclinedDebit {
  return {
    user_id: USER,
    cashfree_subscription_id: MANDATE,
    period: "month",
    cycle: 1,
    attempt: 0,
    retry_step: 0,
    payment_id: `${MANDATE}_d1`,
    amount: "499.00",
    full_amount: "499.00",
    error: INSUFFICIENT,
    // 20 Nov, 14:00 IST.
    executed_at: "2026-11-20T08:30:00Z",
    first_executed_at: "2026-11-20T08:30:00Z",
    updated_at: "2026-11-20T08:35:00Z",
    ...overrides,
  };
}

// ---------------------------------------------------------------------------------------------
// Settings: app_config only, never a built-in ladder
// ---------------------------------------------------------------------------------------------

Deno.test("parseRetryAmounts reads the ladder from app_config", () => {
  assertEquals(parseRetryAmounts(LADDER_ROW), [499, 499, 299, 199, 99, 11, 1]);
  assertEquals(parseRetryAmounts("499, 299,1"), [499, 299, 1]);
  assertEquals(parseRetryAmounts("99.5"), [99.5]);
});

Deno.test("parseRetryAmounts gives no ladder (null) for a missing or unusable row, never a built-in one", () => {
  for (const bad of [undefined, null, "", " ", "499,,1", "499,abc", "0", "-5", "0.5", "1,2,3,4,5,6,7,8,9,10,11"]) {
    assertEquals(parseRetryAmounts(bad), null, String(bad));
  }
});

Deno.test("parseRetryGapHours takes whole hours from 24 to 168, else null", () => {
  assertEquals(parseRetryGapHours("72"), 72);
  assertEquals(parseRetryGapHours(" 48 "), 48);
  assertEquals(parseRetryGapHours("24"), 24);
  assertEquals(parseRetryGapHours("168"), 168);
  for (const bad of [undefined, null, "", "23", "169", "36.5", "x"]) {
    assertEquals(parseRetryGapHours(bad), null, String(bad));
  }
});

Deno.test("parseRetrySettings: the three rows as the owner set them turn the ladder on", () => {
  assertEquals(parseRetrySettings(ROWS, "month"), SETTINGS);
  assertEquals(parseRetrySettings({ ...ROWS, debit_retry_enabled: " TRUE " }, "month").enabled, true);
  assertEquals(
    parseRetrySettings({ ...ROWS, debit_retry_amounts_month: "299,99", debit_retry_gap_hours_month: "48" }, "month"),
    { period: "month", enabled: true, amounts: [299, 99], gapHours: 48, invalid: [] },
  );
});

Deno.test("parseRetrySettings is off unless debit_retry_enabled is exactly 'true'", () => {
  for (const flag of [undefined, "", "false", "yes", "1"]) {
    const settings = parseRetrySettings({ ...ROWS, debit_retry_enabled: flag }, "month");
    assertEquals(settings.enabled, false, String(flag));
    assertEquals(settings.invalid, [], String(flag));
  }
});

Deno.test("parseRetrySettings fails closed on a missing or bad ladder or gap, and names the bad rows", () => {
  const noAmounts = parseRetrySettings({ ...ROWS, debit_retry_amounts_month: undefined }, "month");
  assertEquals([noAmounts.enabled, noAmounts.amounts, noAmounts.invalid], [false, [], ["debit_retry_amounts_month"]]);
  const badGap = parseRetrySettings({ ...ROWS, debit_retry_gap_hours_month: "12" }, "month");
  assertEquals([badGap.enabled, badGap.invalid], [false, ["debit_retry_gap_hours_month"]]);
  assertEquals(parseRetrySettings({ debit_retry_enabled: "true" }, "month").invalid, [
    "debit_retry_amounts_month",
    "debit_retry_gap_hours_month",
  ]);
  // Each period has its own rows: a monthly ladder does not switch the weekly one on.
  assertEquals(parseRetrySettings(ROWS, "week").invalid, ["debit_retry_amounts_week", "debit_retry_gap_hours_week"]);
  assertEquals(parseRetrySettings(ROWS, "week").enabled, false);
});

// ---------------------------------------------------------------------------------------------
// Declines
// ---------------------------------------------------------------------------------------------

Deno.test("failureType sorts a decline into no funds, a bank-side problem or anything else", () => {
  assertEquals(failureType(INSUFFICIENT), "insufficient_funds");
  assertEquals(failureType("DEBIT FAILED | Insufficient Funds In Customer (Remitter) Account"), "insufficient_funds");
  assertEquals(failureType("DEBIT HAS BEEN FAILED|CUT-OFF IS IN PROCESS (REMITTER)"), "bank_issue");
  assertEquals(failureType("DEBIT FAILED | Remitter Cbs Offline"), "bank_issue");
  assertEquals(failureType("DEBIT FAILED | Mandate Revoked By Customer"), "other");
  assertEquals(failureType(null), "other");
});

Deno.test("isSoftDecline is true only for no funds or a bank-side problem", () => {
  assertEquals(isSoftDecline(INSUFFICIENT), true);
  assertEquals(isSoftDecline("DEBIT FAILED | Remitter Cbs Offline"), true);
  assertEquals(isSoftDecline("DEBIT HAS BEEN FAILED|CUTOFF IS IN PROCESS"), true);
  assertEquals(isSoftDecline("DEBIT FAILED | Account Closed"), false);
  assertEquals(isSoftDecline(""), false);
  assertEquals(isSoftDecline(null), false);
});

Deno.test("retryPaymentId numbers each try of a cycle", () => {
  assertEquals(retryPaymentId(MANDATE, 1, 1), `${MANDATE}_d1_r1`);
  assertEquals(retryPaymentId(MANDATE, 2, 8), `${MANDATE}_d2_r8`);
});

// ---------------------------------------------------------------------------------------------
// Timing
// ---------------------------------------------------------------------------------------------

Deno.test("retryNoticeAt: the notice goes at 22:00 IST the night before the first 22:05 at least 72 h on", () => {
  // A debit taken at 14:00 IST on the 20th -> noticed 22:00 IST on the 22nd, debited 22:05 on the 23rd.
  assertEquals(
    retryNoticeAt(new Date("2026-11-20T08:30:00Z"), 72, NOW).toISOString(),
    "2026-11-22T16:30:00.000Z",
  );
});

Deno.test("retryNoticeAt: a try declined at 22:13 IST is tried again three nights later", () => {
  // The job sends a night's notices over a few minutes, so 22:13 still counts as that night's try.
  assertEquals(
    retryNoticeAt(new Date("2026-11-20T16:43:00Z"), 72, new Date("2026-11-20T16:50:00Z")).toISOString(),
    "2026-11-22T16:30:00.000Z",
  );
});

Deno.test("retryNoticeAt: a try declined at 23:00 IST waits a night more, so the gap is never cut short", () => {
  assertEquals(
    retryNoticeAt(new Date("2026-11-20T17:30:00Z"), 72, new Date("2026-11-20T17:40:00Z")).toISOString(),
    "2026-11-23T16:30:00.000Z",
  );
});

Deno.test("retryNoticeAt: an old decline is noticed at the next 22:00 IST, never in the past", () => {
  const eightNov = new Date("2026-11-08T08:30:00Z");
  // 15:00 IST on the 20th -> 22:00 IST that day.
  assertEquals(retryNoticeAt(eightNov, 72, NOW).toISOString(), "2026-11-20T16:30:00.000Z");
  // 22:30 IST on the 20th -> 22:00 IST on the 21st.
  assertEquals(retryNoticeAt(eightNov, 72, new Date("2026-11-20T17:00:00Z")).toISOString(), "2026-11-21T16:30:00.000Z");
});

// ---------------------------------------------------------------------------------------------
// The ladder
// ---------------------------------------------------------------------------------------------

Deno.test("nextRetry: retry 1 of a ₹499 debit charges ₹499, debited three nights later at 22:05 IST", () => {
  assertEquals(nextRetry(declined(), SETTINGS, NOW), {
    kind: "retry",
    step: 1,
    amount: 499,
    fullAmount: 499,
    noticeAt: "2026-11-22T16:30:00.000Z",
    debitDate: "2026-11-23",
  });
});

Deno.test("nextRetry walks a ₹499 mandate down the whole ladder", () => {
  const amounts = [0, 1, 2, 3, 4, 5, 6].map((step) => {
    const decision = nextRetry(declined({ attempt: step, retry_step: step }), SETTINGS, NOW);
    return decision.kind === "retry" ? [decision.step, decision.amount] : null;
  });
  assertEquals(amounts, [[1, 499], [2, 499], [3, 299], [4, 199], [5, 99], [6, 11], [7, 1]]);
});

Deno.test("nextRetry never charges more than the mandate's own price (an older ₹299 mandate)", () => {
  const amounts = [0, 1, 2, 3, 4, 5, 6].map((step) => {
    const decision = nextRetry(
      declined({ attempt: step, retry_step: step, amount: "299.00", full_amount: "299.00" }),
      SETTINGS,
      NOW,
    );
    return decision.kind === "retry" ? decision.amount : null;
  });
  assertEquals(amounts, [299, 299, 299, 199, 99, 11, 1]);
});

Deno.test("nextRetry takes the price from the debit itself when the cycle's full amount is unknown", () => {
  const decision = nextRetry(declined({ full_amount: null, amount: "299.00" }), SETTINGS, NOW);
  assertEquals(decision.kind === "retry" && [decision.amount, decision.fullAmount], [299, 299]);
});

Deno.test("nextRetry stops after the last step, for a hard decline, or when retries are off", () => {
  assertEquals(nextRetry(declined({ attempt: 7, retry_step: 7 }), SETTINGS, NOW), {
    kind: "stop",
    reason: "no_more_attempts",
  });
  assertEquals(nextRetry(declined({ error: "DEBIT FAILED | Account Closed" }), SETTINGS, NOW), {
    kind: "stop",
    reason: "not_retryable",
  });
  assertEquals(nextRetry(declined({ error: null }), SETTINGS, NOW), { kind: "stop", reason: "not_retryable" });
  assertEquals(nextRetry(declined(), { ...SETTINGS, enabled: false }, NOW), { kind: "stop", reason: "retry_disabled" });
});

Deno.test("nextRetry stops when the settings are unusable, even with the switch on", () => {
  const broken = parseRetrySettings({ ...ROWS, debit_retry_amounts_month: "" }, "month");
  assertEquals(nextRetry(declined(), broken, NOW), { kind: "stop", reason: "retry_disabled" });
});

Deno.test("nextRetry falls back to when the row last changed if the debit time is missing", () => {
  const decision = nextRetry(declined({ executed_at: null, updated_at: "2026-11-20T08:35:00Z" }), SETTINGS, NOW);
  assertEquals(decision.kind === "retry" && decision.debitDate, "2026-11-23");
});

Deno.test("retryRow is the next mandate_debits row: a new attempt and payment id at the step's amount", () => {
  const debit = declined({ attempt: 7, retry_step: 2, payment_id: `${MANDATE}_d1_r7` });
  const decision = nextRetry(debit, SETTINGS, NOW);
  if (decision.kind !== "retry") throw new Error("expected a retry");
  assertEquals(retryRow(debit, decision), {
    user_id: USER,
    cashfree_subscription_id: MANDATE,
    cycle: 1,
    attempt: 8,
    retry_step: 3,
    payment_id: `${MANDATE}_d1_r8`,
    source_payment_id: `${MANDATE}_d1_r7`,
    amount: 299,
    next_at: "2026-11-22T16:30:00.000Z",
    // The job's 3-day give-up clock starts at the notice, not two days earlier at planning.
    created_at: "2026-11-22T16:30:00.000Z",
  });
});

// ---------------------------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------------------------

Deno.test("retryEventProperties: the fields every Debit Retry event carries", () => {
  assertEquals(retryEventProperties({ step: 5, amount: 99, fullAmount: 499, maxRetries: 7, period: "month" }), {
    source: "on_demand_debits",
    retry_count: 5,
    amount: 99,
    full_amount: 499,
    discounted: true,
    max_retries: 7,
    plan_period: "month",
    currency: "INR",
  });
  assertEquals(
    retryEventProperties({
      step: 1,
      amount: 499,
      fullAmount: 499,
      maxRetries: 5,
      period: "week",
      failureType: "insufficient_funds",
    }),
    {
      source: "on_demand_debits",
      retry_count: 1,
      amount: 499,
      full_amount: 499,
      discounted: false,
      max_retries: 5,
      plan_period: "week",
      currency: "INR",
      failure_type: "insufficient_funds",
    },
  );
});

// ---------------------------------------------------------------------------------------------
// The weekly ladder (CashAlert's T-159 / W-6 timing)
// ---------------------------------------------------------------------------------------------

const WEEK_ROWS: Record<string, string | undefined> = {
  debit_retry_enabled: "true",
  debit_retry_amounts_week: "499,299,99,11,1",
  debit_retry_gap_hours_week: "24",
};
const WEEK = parseRetrySettings(WEEK_ROWS, "week");

function weeklyDeclined(overrides: Partial<DeclinedDebit> = {}): DeclinedDebit {
  return declined({ period: "week", amount: "499.00", full_amount: "499.00", ...overrides });
}

Deno.test("parseRetrySettings reads the weekly rows for a weekly mandate", () => {
  assertEquals(WEEK, { period: "week", enabled: true, amounts: [499, 299, 99, 11, 1], gapHours: 24, invalid: [] });
  assertEquals(RETRY_WINDOW_MS.week, 7 * 24 * 60 * 60 * 1000);
  assertEquals(RETRY_WINDOW_MS.month, null);
});

Deno.test("weeklyRetryNoticeAt: with a 24 h gap the notice goes at once, so the debit is a day after the decline", () => {
  assertEquals(
    weeklyRetryNoticeAt(new Date("2026-11-20T08:30:00Z"), 24, new Date("2026-11-20T08:40:00Z")).toISOString(),
    "2026-11-20T08:40:00.000Z",
  );
  // A 48 h gap: noticed 23 h 55 min after the decline.
  assertEquals(
    weeklyRetryNoticeAt(new Date("2026-11-20T08:30:00Z"), 48, new Date("2026-11-20T08:40:00Z")).toISOString(),
    "2026-11-21T08:25:00.000Z",
  );
});

Deno.test("nextRetry on a week: ₹499, ₹299, ₹99 ... a day apart, at once after each decline", () => {
  assertEquals(nextRetry(weeklyDeclined(), WEEK, new Date("2026-11-20T08:40:00Z")), {
    kind: "retry",
    step: 1,
    amount: 499,
    fullAmount: 499,
    noticeAt: "2026-11-20T08:40:00.000Z",
    debitDate: "2026-11-21",
  });
  const second = nextRetry(
    weeklyDeclined({ attempt: 1, retry_step: 1, executed_at: "2026-11-21T08:45:00Z", updated_at: "2026-11-21T08:45:00Z" }),
    WEEK,
    new Date("2026-11-21T08:50:00Z"),
  );
  assertEquals(second.kind === "retry" && [second.step, second.amount, second.debitDate], [2, 299, "2026-11-22"]);
});

Deno.test("nextRetry on a week stops once the next try would be debited after the week", () => {
  // First declined 20 Nov 14:00 IST; a try declined on 26 Nov would be debited on the 27th, 7 days on.
  const late = weeklyDeclined({ attempt: 4, retry_step: 4, executed_at: "2026-11-26T08:30:00Z", updated_at: "2026-11-26T08:30:00Z" });
  assertEquals(nextRetry(late, WEEK, new Date("2026-11-26T08:40:00Z")), { kind: "stop", reason: "after_cycle_end" });
  // The 25th's decline is still debited on the 26th, inside the week.
  const inside = weeklyDeclined({ attempt: 3, retry_step: 3, executed_at: "2026-11-25T08:30:00Z", updated_at: "2026-11-25T08:30:00Z" });
  assertEquals(nextRetry(inside, WEEK, new Date("2026-11-25T08:40:00Z")).kind, "retry");
});

Deno.test("nextRetry on a week never charges above a cheaper weekly mandate's own price", () => {
  const cheap = nextRetry(
    weeklyDeclined({ amount: "199.00", full_amount: "199.00" }),
    WEEK,
    new Date("2026-11-20T08:40:00Z"),
  );
  assertEquals(cheap.kind === "retry" && cheap.amount, 199);
});

Deno.test("RETRY_WINDOW_MS: a week is 7 days; a month has no fixed window (its span comes from the ladder)", () => {
  assertEquals(RETRY_WINDOW_MS.week, 7 * 24 * 60 * 60 * 1000);
  assertEquals(RETRY_WINDOW_MS.month, null);
});

Deno.test("a monthly ladder stops once the next try would fall past its own span (steps × gap + 2 days)", () => {
  // 7 steps × 72 h + 48 h = 23 days after the cycle's first decline (20 Nov 14:00 IST).
  assertEquals(monthlyLadderSpanMs(SETTINGS), (7 * 72 + 48) * 60 * 60 * 1000);
  const old = declined({
    attempt: 3,
    retry_step: 3,
    first_executed_at: "2026-10-20T08:30:00Z",
    executed_at: "2026-11-20T08:30:00Z",
  });
  assertEquals(nextRetry(old, SETTINGS, NOW), { kind: "stop", reason: "after_cycle_end" });
  const inside = declined({ attempt: 3, retry_step: 3, first_executed_at: "2026-11-05T08:30:00Z" });
  assertEquals(nextRetry(inside, SETTINGS, NOW).kind, "retry");
});

Deno.test("a decline settled more than a day ago is never retried: turning the ladder on later skips old declines", () => {
  // Declined on the 10th while retries were off; switched on the 20th.
  const stale = declined({
    executed_at: "2026-11-10T08:30:00Z",
    first_executed_at: "2026-11-10T08:30:00Z",
    updated_at: "2026-11-10T08:35:00Z",
  });
  assertEquals(nextRetry(stale, SETTINGS, NOW), { kind: "stop", reason: "stale_decline" });
  assertEquals(STALE_DECLINE_MS, 24 * 60 * 60 * 1000);
  // The same on a week.
  assertEquals(
    nextRetry(weeklyDeclined({ updated_at: "2026-11-18T08:35:00Z" }), WEEK, NOW),
    { kind: "stop", reason: "stale_decline" },
  );
});

Deno.test("a low balance in PhonePe's words is retried like Cashfree's; a real refusal is not", () => {
  for (const words of ["INSUFFICIENT_FUNDS", "INSUFFICIENT_BALANCE (Z9)", "TXN_AUTO_FAILED Z9", "Insufficient funds"]) {
    assertEquals(isSoftDecline(words), true, words);
  }
  for (const words of ["MANDATE_REVOKED", "INVALID_MPIN (ZM)", "Z91", "XZ9X"]) {
    assertEquals(isSoftDecline(words), false, words);
  }
});
