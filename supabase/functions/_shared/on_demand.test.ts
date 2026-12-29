// Tests for the on-demand debit rules: which checkouts get an ON_DEMAND mandate and on which
// cadence, the ids each notice and debit is sent with, when each step is due, and which debit is
// planned next, and how long an on-demand subscriber's access runs. Ported from Clean Wire's
// (../Clenio), made period-aware: a mandate is debited at its own price, monthly or weekly.
// Run with: deno test supabase/functions/_shared/on_demand.test.ts

import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  ACCESS_GRACE_MS,
  boundedSetting,
  failedDebitHandling,
  isDebitStuck,
  isGatewaySkippedDebit,
  PENDING_HOLD_MAX_MS,
  PENDING_HOLD_STEP_MS,
  pendingDebitAccessEnd,
  SELF_DEBIT_STUCK_MS,
  selfDebitNoticeId,
  STUCK_AFTER_MS,
  accessEndsAt,
  attemptOutcome,
  checkoutCadence,
  debitPaymentId,
  debitSchedule,
  executionId,
  findOnDemandMandate,
  isDebitPaymentId,
  isNoticeStale,
  isOnDemandPhone,
  istDate,
  mandateVerdict,
  MAX_TRIES,
  noticeDueAt,
  nextAllowedAt,
  noticeId,
  onDemandPlanDetails,
  parseTestPhones,
  paymentsToPlan,
  RETRY_AFTER_MS,
  retryPlan,
} from "./on_demand.ts";

const MANDATE = "ev_0123456789ab_1793000000000";


Deno.test("parseTestPhones keeps the last ten digits of each number and drops the rest", () => {
  assertEquals(parseTestPhones("9818599939, +91 98185 99930,,abc, 12345"), ["9818599939", "9818599930"]);
  assertEquals(parseTestPhones(""), []);
  assertEquals(parseTestPhones("  "), []);
  assertEquals(parseTestPhones(undefined), []);
});

Deno.test("isOnDemandPhone matches a profile phone written with a country code", () => {
  const list = parseTestPhones("9818599939");
  assertEquals(isOnDemandPhone("+919818599939", list), true);
  assertEquals(isOnDemandPhone("919818599939", list), true);
  assertEquals(isOnDemandPhone("9818599939", list), true);
  // The access-exempt number never reaches the paywall, so it is never a test phone.
  assertEquals(isOnDemandPhone("919931133385", list), false);
  assertEquals(isOnDemandPhone(null, list), false);
  assertEquals(isOnDemandPhone("9818599939", []), false);
});

Deno.test("checkoutCadence: a test phone gets the daily test cycle, everyone else the regular one", () => {
  const list = parseTestPhones("9818599939");
  assertEquals(checkoutCadence("919818599939", list), "test_daily");
  assertEquals(checkoutCadence("+91 98185 99939", list), "test_daily");
  assertEquals(checkoutCadence("919931133385", list), "regular");
  assertEquals(checkoutCadence(null, list), "regular");
  assertEquals(checkoutCadence("919818599939", []), "regular");
});

Deno.test("onDemandPlanDetails caps each debit at the period's price and has no schedule", () => {
  assertEquals(onDemandPlanDetails({ planName: "Ghar AI Monthly", amount: 299, period: "month" }), {
    plan_name: "Ghar AI Monthly",
    plan_type: "ON_DEMAND",
    plan_max_amount: 299,
    plan_currency: "INR",
    plan_note: "₹299/month after 24-hour trial",
  });
  assertEquals(onDemandPlanDetails({ planName: "Ghar AI Weekly", amount: 499, period: "week" }), {
    plan_name: "Ghar AI Weekly",
    plan_type: "ON_DEMAND",
    plan_max_amount: 499,
    plan_currency: "INR",
    plan_note: "₹499/week after 24-hour trial",
  });
});

Deno.test("isDebitPaymentId: our debits and retries, not Cashfree's own payment ids", () => {
  assertEquals(isDebitPaymentId(`${MANDATE}_d1`), true);
  assertEquals(isDebitPaymentId(`${MANDATE}_d12_r3`), true);
  assertEquals(isDebitPaymentId(`${MANDATE}:trial`), false);
  assertEquals(isDebitPaymentId("5114919329523"), false);
  assertEquals(isDebitPaymentId(null), false);
});

Deno.test("ids are fixed by mandate, cycle, try and debit day, so a repeated call is the same call", () => {
  const paymentId = debitPaymentId(MANDATE, 2);
  assertEquals(paymentId, `${MANDATE}_d2`);
  assertEquals(noticeId(paymentId, 0, "2026-11-07T00:00:00+05:30"), `${MANDATE}_d2_n1_20261107`);
  assertEquals(noticeId(paymentId, 1, "2026-11-07T00:00:00+05:30"), `${MANDATE}_d2_n2_20261107`);
  // A fresh notice for a later day is a different request, not a replay of the old one.
  assertEquals(noticeId(paymentId, 0, "2026-11-08T00:00:00+05:30"), `${MANDATE}_d2_n1_20261108`);
  assertEquals(executionId(paymentId, 0), `${MANDATE}_d2_e1`);
});

Deno.test("mandateVerdict waits on a mandate that may still become ACTIVE and ends on a closed one", () => {
  assertEquals(mandateVerdict("ACTIVE"), "go");
  assertEquals(mandateVerdict("active"), "go");
  assertEquals(mandateVerdict("BANK_APPROVAL_PENDING"), "wait");
  assertEquals(mandateVerdict("INITIALIZED"), "wait");
  assertEquals(mandateVerdict("ON_HOLD"), "wait");
  assertEquals(mandateVerdict("CUSTOMER_PAUSED"), "wait");
  assertEquals(mandateVerdict(undefined), "wait");
  assertEquals(mandateVerdict("CANCELLED"), "end");
  assertEquals(mandateVerdict("CUSTOMER_CANCELLED"), "end");
  assertEquals(mandateVerdict("EXPIRED"), "end");
  assertEquals(mandateVerdict("LINK_EXPIRED"), "end");
  assertEquals(mandateVerdict("CARD_EXPIRED"), "end");
  assertEquals(mandateVerdict("COMPLETED"), "end");
});

Deno.test("istDate is the calendar day in India", () => {
  assertEquals(istDate(new Date("2026-11-07T18:20:00Z")), "2026-11-07");
  assertEquals(istDate(new Date("2026-11-07T18:30:00Z")), "2026-11-08");
});

Deno.test("isNoticeStale: a debit not taken on the day its notice named needs a new notice", () => {
  // Notice for 7 Nov; 7 Nov 23:50 IST is still that day.
  assertEquals(isNoticeStale("2026-11-07", new Date("2026-11-07T18:20:00Z")), false);
  // 8 Nov 00:10 IST is the next day.
  assertEquals(isNoticeStale("2026-11-07", new Date("2026-11-07T18:40:00Z")), true);
  assertEquals(isNoticeStale(null, new Date("2026-11-07T18:40:00Z")), false);
});

const trialPaid = { paid_at: "2026-11-06T10:00:00Z", created_at: "2026-11-06T10:00:02Z", plan_ends_at: "2026-11-07T10:00:00Z" };
const monthPaid = { paid_at: "2026-11-07T10:06:00Z", created_at: "2026-11-07T10:06:03Z", plan_ends_at: "2026-12-07T10:06:00Z" };

Deno.test("noticeDueAt: the trial's notice goes out five minutes after it, on either cadence", () => {
  assertEquals(noticeDueAt(trialPaid, "test_daily").toISOString(), "2026-11-06T10:05:00.000Z");
  // A day before the trial ends is already past, so five minutes after the payment.
  assertEquals(noticeDueAt(trialPaid, "regular").toISOString(), "2026-11-06T10:05:00.000Z");
});

const weekPaid = { paid_at: "2026-11-07T10:06:00Z", created_at: "2026-11-07T10:06:03Z", plan_ends_at: "2026-11-14T10:06:00Z" };

Deno.test("noticeDueAt: a paid week is noticed a day before it ends", () => {
  assertEquals(noticeDueAt(weekPaid, "regular").toISOString(), "2026-11-13T10:06:00.000Z");
  assertEquals(noticeDueAt(weekPaid, "test_daily").toISOString(), "2026-11-07T10:11:00.000Z");
});

Deno.test("noticeDueAt: a paid month is noticed a day before it ends, or at once on the test cycle", () => {
  assertEquals(noticeDueAt(monthPaid, "regular").toISOString(), "2026-12-06T10:06:00.000Z");
  assertEquals(noticeDueAt(monthPaid, "test_daily").toISOString(), "2026-11-07T10:11:00.000Z");
});

Deno.test("noticeDueAt uses the time recorded when Cashfree gave no payment time", () => {
  assertEquals(
    noticeDueAt({ ...trialPaid, paid_at: null, plan_ends_at: null }, "regular").toISOString(),
    "2026-11-06T10:05:02.000Z",
  );
});

Deno.test("debitSchedule waits a full day after the notice and names that day in IST", () => {
  // 10:00 IST: the debit is tomorrow, 10:05 IST.
  const morning = debitSchedule(new Date("2026-11-06T04:30:00Z"));
  assertEquals(morning.executeAfter.toISOString(), "2026-11-07T04:35:00.000Z");
  assertEquals(morning.scheduleDate, "2026-11-07T00:00:00+05:30");

  // 23:58 IST: 24 h and 5 min later is already the day after tomorrow in IST.
  const lateNight = debitSchedule(new Date("2026-11-06T18:28:00Z"));
  assertEquals(lateNight.executeAfter.toISOString(), "2026-11-07T18:33:00.000Z");
  assertEquals(lateNight.scheduleDate, "2026-11-08T00:00:00+05:30");
});

Deno.test("attemptOutcome reads Cashfree's status for a notice or an execution", () => {
  assertEquals(attemptOutcome("SUCCESS"), "done");
  assertEquals(attemptOutcome("success"), "done");
  assertEquals(attemptOutcome("FAILED"), "failed");
  assertEquals(attemptOutcome("CANCELLED"), "failed");
  assertEquals(attemptOutcome("INITIALIZED"), "wait");
  assertEquals(attemptOutcome("PENDING"), "wait");
  assertEquals(attemptOutcome(undefined), "wait");
});

const PEAK_REFUSAL =
  "Payment execution is blocked during peak hours. Next allowed timestamp: 2026-11-07 21:31:00";

Deno.test("nextAllowedAt reads the IST time Cashfree names for a peak-hour block", () => {
  assertEquals(nextAllowedAt(PEAK_REFUSAL)?.toISOString(), "2026-11-07T16:01:00.000Z");
  assertEquals(nextAllowedAt("Next allowed timestamp: 2026-11-08T10:00:00")?.toISOString(), "2026-11-08T04:30:00.000Z");
  assertEquals(nextAllowedAt("Prev_Execution_In_Progress"), null);
  assertEquals(nextAllowedAt(null), null);
});

Deno.test("retryPlan: a peak-hour block retries a minute after the named time, without using up the tries", () => {
  const now = new Date("2026-11-07T14:00:00Z");
  assertEquals(retryPlan(MAX_TRIES - 1, now, PEAK_REFUSAL), {
    kind: "retry",
    tries: MAX_TRIES,
    at: "2026-11-07T16:02:00.000Z",
  });
  // A named time already past is an ordinary refusal.
  assertEquals(retryPlan(0, new Date("2026-11-07T17:00:00Z"), PEAK_REFUSAL), {
    kind: "retry",
    tries: 1,
    at: "2026-11-07T17:30:00.000Z",
  });
});

Deno.test("retryPlan waits half an hour between tries and gives up after the last", () => {
  const now = new Date("2026-11-06T10:00:00Z");
  assertEquals(retryPlan(0, now), {
    kind: "retry",
    tries: 1,
    at: new Date(now.getTime() + RETRY_AFTER_MS).toISOString(),
  });
  assertEquals(retryPlan(MAX_TRIES - 2, now).kind, "retry");
  assertEquals(retryPlan(MAX_TRIES - 1, now), { kind: "give_up", tries: MAX_TRIES });
});

Deno.test("accessEndsAt adds six hours to an on-demand mandate's period and nothing to a PERIODIC one", () => {
  assertEquals(ACCESS_GRACE_MS, 6 * 60 * 60 * 1000);
  // Reelo's first debit: trial ended 19:19 IST, paid 21:32 IST after the evening peak block.
  assertEquals(accessEndsAt("2026-11-07T13:49:07.428Z", true), "2026-11-07T19:49:07.428Z");
  assertEquals(accessEndsAt("2026-11-07T13:49:07.428Z", false), "2026-11-07T13:49:07.428Z");
});

const trial = {
  cashfree_subscription_id: MANDATE,
  user_id: "user-1",
  payment_id: `${MANDATE}:trial`,
  cadence: "test_daily" as const,
  mandate_amount: "499.00",
  ...trialPaid,
};
const paid = { ...trial, payment_id: `${MANDATE}_d1`, ...monthPaid };
const afterTrial = new Date("2026-11-06T10:06:00Z");
const afterFirstDebit = new Date("2026-11-07T10:12:00Z");

Deno.test("paymentsToPlan plans the first debit from the trial once its notice is due", () => {
  assertEquals(paymentsToPlan([trial], [], afterTrial), [{
    user_id: "user-1",
    cashfree_subscription_id: MANDATE,
    cycle: 1,
    payment_id: `${MANDATE}_d1`,
    source_payment_id: `${MANDATE}:trial`,
    amount: 499,
    next_at: "2026-11-06T10:05:00.000Z",
  }]);
});

Deno.test("paymentsToPlan plans nothing before the notice is due", () => {
  assertEquals(paymentsToPlan([trial], [], new Date("2026-11-06T10:04:00Z")), []);
});

Deno.test("paymentsToPlan never sends a notice that fell due more than three days ago", () => {
  assertEquals(paymentsToPlan([trial], [], new Date("2026-11-09T10:06:00Z")), []);
});

Deno.test("paymentsToPlan never plans twice from the same payment", () => {
  const debits = [{ cashfree_subscription_id: MANDATE, cycle: 1, source_payment_id: trial.payment_id, status: "paid" }];
  assertEquals(paymentsToPlan([trial], debits, afterTrial), []);
});

Deno.test("paymentsToPlan waits while a debit on the mandate is still open", () => {
  const open = [{ cashfree_subscription_id: MANDATE, cycle: 1, source_payment_id: trial.payment_id, status: "executing" }];
  assertEquals(paymentsToPlan([trial, paid], open, afterFirstDebit), []);
});

Deno.test("paymentsToPlan plans the next test cycle five minutes after the debit just paid", () => {
  const done = [{ cashfree_subscription_id: MANDATE, cycle: 1, source_payment_id: trial.payment_id, status: "paid" }];
  assertEquals(paymentsToPlan([trial, paid], done, afterFirstDebit), [{
    user_id: "user-1",
    cashfree_subscription_id: MANDATE,
    cycle: 2,
    payment_id: `${MANDATE}_d2`,
    source_payment_id: `${MANDATE}_d1`,
    amount: 499,
    next_at: "2026-11-07T10:11:00.000Z",
  }]);
});

Deno.test("paymentsToPlan waits a month on the regular cadence, then plans a day before the month ends", () => {
  const monthly = [{ ...trial, cadence: "regular" as const }, { ...paid, cadence: "regular" as const }];
  const done = [{ cashfree_subscription_id: MANDATE, cycle: 1, source_payment_id: trial.payment_id, status: "paid" }];
  assertEquals(paymentsToPlan(monthly, done, afterFirstDebit), []);
  const plans = paymentsToPlan(monthly, done, new Date("2026-12-06T10:07:00Z"));
  assertEquals(plans.map((plan) => [plan.cycle, plan.source_payment_id, plan.next_at]), [
    [2, `${MANDATE}_d1`, "2026-12-06T10:06:00.000Z"],
  ]);
});

Deno.test("paymentsToPlan stops the cycle after a failed debit", () => {
  const failed = [{ cashfree_subscription_id: MANDATE, cycle: 1, source_payment_id: trial.payment_id, status: "failed" }];
  assertEquals(paymentsToPlan([trial], failed, afterTrial), []);
});

Deno.test("paymentsToPlan handles each mandate on its own", () => {
  const other = {
    ...trial,
    cashfree_subscription_id: "ev_ffffffffffff_1793000000000",
    payment_id: "other:trial",
    user_id: "user-2",
  };
  const plans = paymentsToPlan([trial, other], [], afterTrial);
  assertEquals(plans.map((plan) => plan.source_payment_id).sort(), [`${MANDATE}:trial`, "other:trial"]);
});

Deno.test("paymentsToPlan waits a week on a weekly mandate, then plans a day before the week ends", () => {
  const weekly = [
    { ...trial, cadence: "regular" as const },
    { ...paid, ...weekPaid, cadence: "regular" as const },
  ];
  const done = [{ cashfree_subscription_id: MANDATE, cycle: 1, source_payment_id: trial.payment_id, status: "paid" }];
  assertEquals(paymentsToPlan(weekly, done, afterFirstDebit), []);
  const plans = paymentsToPlan(weekly, done, new Date("2026-11-13T10:07:00Z"));
  assertEquals(plans.map((plan) => [plan.cycle, plan.amount, plan.next_at]), [[2, 499, "2026-11-13T10:06:00.000Z"]]);
});

Deno.test("paymentsToPlan debits the mandate's own price, and skips a mandate with no usable price", () => {
  const cheap = paymentsToPlan([{ ...trial, mandate_amount: 299 }], [], afterTrial);
  assertEquals(cheap[0].amount, 299);
  assertEquals(paymentsToPlan([{ ...trial, mandate_amount: "0" }], [], afterTrial), []);
});

function mandateClient(result: { data: unknown; error: { code?: string; message: string } | null }) {
  return {
    from: () => ({
      select: () => ({ eq: () => ({ maybeSingle: () => Promise.resolve(result) }) }),
    }),
  } as unknown as Parameters<typeof findOnDemandMandate>[0];
}

Deno.test("findOnDemandMandate reads period, cadence and amount; null for PERIODIC or no table yet", async () => {
  const row = { cashfree_subscription_id: MANDATE, cadence: "regular", period: "week", amount: "499.00" };
  assertEquals(await findOnDemandMandate(mandateClient({ data: row, error: null }), MANDATE), {
    cashfree_subscription_id: MANDATE,
    cadence: "regular",
    period: "week",
    amount: 499,
  });
  assertEquals(await findOnDemandMandate(mandateClient({ data: null, error: null }), MANDATE), null);
  assertEquals(
    await findOnDemandMandate(mandateClient({ data: null, error: { code: "42P01", message: "missing" } }), MANDATE),
    null,
  );
  let threw = false;
  try {
    await findOnDemandMandate(mandateClient({ data: null, error: { code: "57014", message: "timeout" } }), MANDATE);
  } catch (_) {
    threw = true;
  }
  assertEquals(threw, true);
});

// --- A gateway that debits by itself (PhonePe), ported from CashAlert ------------------------------

const HOUR = 60 * 60 * 1000;

Deno.test("selfDebitNoticeId: one id per notice, with no date, so a repeat run cannot send a second", () => {
  assertEquals(selfDebitNoticeId("pp_1_d1", 0), "pp_1_d1_n1");
  assertEquals(selfDebitNoticeId("pp_1_d1", 1), "pp_1_d1_n2");
});

Deno.test("access is held two hours at a time while a debit is under way, never past a day after it was asked for", () => {
  const executed = "2026-12-30T10:00:00.000Z";
  const now = new Date("2026-12-30T12:00:00Z");
  assertEquals(
    pendingDebitAccessEnd("2026-12-30T12:30:00Z", executed, now),
    new Date(now.getTime() + PENDING_HOLD_STEP_MS).toISOString(),
  );
  // Capped: at 23 h after the debit, only the last hour is left.
  const late = new Date(Date.parse(executed) + 23 * HOUR);
  assertEquals(
    pendingDebitAccessEnd(new Date(late.getTime() + 60_000).toISOString(), executed, late),
    new Date(Date.parse(executed) + PENDING_HOLD_MAX_MS).toISOString(),
  );
  // Never brings back an access that has ended, never shortens one, never guesses.
  assertEquals(pendingDebitAccessEnd("2026-12-30T11:59:00Z", executed, now), null);
  assertEquals(pendingDebitAccessEnd("2027-01-05T00:00:00Z", executed, now), null);
  assertEquals(pendingDebitAccessEnd(null, executed, now), null);
  assertEquals(pendingDebitAccessEnd("2026-12-30T12:30:00Z", null, now), null);
});

Deno.test("a failed debit: Cashfree's is a decline; PhonePe's depends on the mandate", () => {
  assertEquals(failedDebitHandling(false, null), "decline");
  assertEquals(failedDebitHandling(false, "end"), "decline");
  assertEquals(failedDebitHandling(true, null), "check_again");
  assertEquals(failedDebitHandling(true, "end"), "mandate_ended");
  assertEquals(failedDebitHandling(true, "go"), "decline");
  assertEquals(failedDebitHandling(true, "wait"), "decline");
  // PhonePe never tried it (the user paused the mandate): not a decline, look again later.
  assertEquals(failedDebitHandling(true, "wait", true), "check_again");
  assertEquals(isGatewaySkippedDebit("SUBSCRIPTION_DEBIT_SKIPPED"), true);
  assertEquals(isGatewaySkippedDebit("INSUFFICIENT_FUNDS"), false);
  assertEquals(isGatewaySkippedDebit(null), false);
});

Deno.test("a debit is stuck after three days; a noticed one that PhonePe takes by itself after ten", () => {
  const created = "2026-12-01T00:00:00Z";
  const after = (ms: number) => new Date(Date.parse(created) + ms);
  for (const status of ["planned", "notified", "executing"] as const) {
    assertEquals(isDebitStuck(created, status, false, after(STUCK_AFTER_MS)), false, status);
    assertEquals(isDebitStuck(created, status, false, after(STUCK_AFTER_MS + 1)), true, status);
  }
  assertEquals(isDebitStuck(created, "planned", true, after(STUCK_AFTER_MS + 1)), true);
  assertEquals(isDebitStuck(created, "notified", true, after(STUCK_AFTER_MS + 1)), false);
  assertEquals(isDebitStuck(created, "notified", true, after(SELF_DEBIT_STUCK_MS + 1)), true);
});

Deno.test("boundedSetting: whole numbers from 1 to the cap, else the default", () => {
  assertEquals(boundedSetting("50", 20, 100), 50);
  assertEquals(boundedSetting(" 8 ", 1, 8), 8);
  for (const bad of ["", "0", "-1", "9", "2.5", "many"]) assertEquals(boundedSetting(bad, 1, 8), 1, bad);
});
