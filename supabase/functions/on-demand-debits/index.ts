// Sends the pre-debit notice and takes each period's amount on on-demand mandates (the rules and
// the reasons are in _shared/on_demand.ts and _shared/debit_retry.ts). Ported from Clean Wire's
// on-demand-debits (../Clenio, live since 2026-11-13), made period-aware: every mandate is debited
// at its own price, for its own period (a month or a week), both fixed at approval in
// on_demand_mandates and never re-read from settings.
//
// Every minute, from the database job (public.run_on_demand_debits). Each run:
//   1. plan     a debit for each on-demand mandate whose next notice is due (on_demand_payments_due:
//               5 min after the trial or a test-cycle payment, else a day before the period ends)
//   2. notify   send the notice for planned debits
//   3. execute  take the money once the notice is 24 h old and Cashfree says it reached the bank
//   4. resolve  read the result; a paid debit is recorded like any other payment and opens a period,
//               a failed one is recorded as failed and ends access
//   5. retry    a regular debit the bank declined for no funds or a bank-side problem is tried again
//               on its period's ladder (app_config debit_retry_*; off unless set)
//
// Events, server side, on the same Mixpanel person as the app's (the Supabase user id): Payment
// Succeeded / Payment Failed as the webhook sends them (via "on_demand_debits", with plan_period),
// and Debit Retry Scheduled / Succeeded / Failed / Ended. A user's first paid period also sends
// Meta Subscribe (as the webhook, once per user); the daily test cycle never does.
//
// Test-cycle mandates (cadence test_daily) are noticed or debited only while their phone is in
// app_config.on_demand_test_phones: taking it off the list stops the cycle. Regular mandates are
// debited until the user cancels or moves to another mandate. Deployed with verify_jwt = false: the
// caller is the database job, not a user, and is trusted only when it sends debit_cron_secret from
// app_config in x-cron-secret.
//
// Example:
//   curl -X POST "$SUPABASE_URL/functions/v1/on-demand-debits" \
//     -H "x-cron-secret: $DEBIT_CRON_SECRET" -H "Content-Type: application/json" -d '{}'

import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import {
  createServiceClient,
  getConfigValue,
  loadAppConfigWithMap,
  type ResolvedAppConfig,
} from "../_shared/app_config.ts";
import { cashfreeCall, type CashfreeCallResult, timingSafeEqual } from "../_shared/cashfree.ts";
import { logPayment, logPaymentError } from "../_shared/logger.ts";
import {
  attemptOutcome,
  type Cadence,
  CONTROLLED_API_VERSION,
  type DebitStatus,
  type DebitSummary,
  debitSchedule,
  executionId,
  isNoticeStale,
  isOnDemandPhone,
  mandateVerdict,
  noticeId,
  type OnDemandMandate,
  OPEN_STATUSES,
  type PaidPayment,
  parseTestPhones,
  paymentsToPlan,
  type Period,
  retryPlan,
} from "../_shared/on_demand.ts";
import {
  type DeclinedDebit,
  failureType,
  nextRetry,
  parseRetrySettings,
  RETRY_EVENT,
  retryEventProperties,
  retryRow,
  type RetrySettings,
} from "../_shared/debit_retry.ts";
import { recordSubscriptionPayment } from "../_shared/subscription.ts";
import { paymentTypeFor, previousPaymentStatus, trackUserEvent } from "../_shared/mixpanel.ts";
import { isFirstMonthlyPayment, trackMetaSubscribe } from "../_shared/meta_capi.ts";

const FN = "on-demand-debits";

// The database job gives up after 55 s; stop taking new debits well before that.
const STOP_AFTER_MS = 45_000;
const ROWS_PER_RUN = 20;
/** Page size for the payments a run plans from, and chunk size for lookups by mandate id. */
const PAGE_SIZE = 1000;
const IDS_PER_QUERY = 100;
/** A debit still open this long after it was planned is stuck: someone has to look in Cashfree. */
const GIVE_UP_AFTER_MS = 3 * 24 * 60 * 60 * 1000;
/** How soon a notice or execution still under way, or a call with no clear answer, is tried again. */
const CHECK_AGAIN_MS = 5 * 60 * 1000;
const PERIODS: readonly Period[] = ["month", "week"];

const ROW_FIELDS =
  "id, user_id, cashfree_subscription_id, cycle, attempt, retry_step, payment_id, amount, status, tries, notification_id, schedule_date, execution_id, executed_at, created_at, on_demand_mandates(cadence, period, amount)";

interface MandateEmbed {
  cadence: string;
  period: string;
  amount: number | string;
}

interface DebitRow {
  id: number;
  user_id: string;
  cashfree_subscription_id: string;
  cycle: number;
  /** 0 for the debit itself, then one more for each retry. */
  attempt: number;
  /** Step on the retry ladder; 0 for the debit itself. */
  retry_step: number;
  payment_id: string;
  amount: number | string;
  status: DebitStatus;
  tries: number;
  notification_id: string | null;
  /** IST "YYYY-MM-DD" the notice named. */
  schedule_date: string | null;
  execution_id: string | null;
  executed_at: string | null;
  created_at: string;
  /** The mandate's row, embedded; PostgREST sends an object for this many-to-one link. */
  on_demand_mandates: MandateEmbed | MandateEmbed[] | null;
}

interface ProfileRow {
  phone: string | null;
  cashfree_subscription_id: string | null;
  meta_anon_id: string | null;
}

/** A controlled notice or execution, as Cashfree answers for either. */
interface ControlledAttempt {
  notification_status?: string;
  execution_status?: string;
  execution_completed_time?: string | null;
  notification_failure_details?: { failure_reason?: string | null } | null;
  failure_details?: { failure_reason?: string | null } | null;
}

interface RunContext {
  client: SupabaseClient;
  config: ResolvedAppConfig;
  testPhones: string[];
  /** app_config debit_retry_*: each period's ladder. */
  retry: Record<Period, RetrySettings>;
  now: Date;
  summary: Record<string, number>;
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function count(ctx: RunContext, key: string): void {
  ctx.summary[key] = (ctx.summary[key] ?? 0) + 1;
}

function controlled<T>(ctx: RunContext, method: string, path: string, body?: unknown, idempotencyKey?: string) {
  return cashfreeCall<T>(ctx.config, method, path, { body, idempotencyKey, apiVersion: CONTROLLED_API_VERSION });
}

/**
 * The mandate a row belongs to. A missing embed reads as the stricter test cycle (gated on the
 * test list) at the row's own amount, so a broken join can never debit an unlisted phone.
 */
function mandateOf(row: DebitRow): OnDemandMandate {
  const embed = Array.isArray(row.on_demand_mandates) ? row.on_demand_mandates[0] : row.on_demand_mandates;
  const amount = Number(embed?.amount ?? row.amount);
  return {
    cashfree_subscription_id: row.cashfree_subscription_id,
    cadence: embed?.cadence === "regular" ? "regular" : "test_daily",
    period: embed?.period === "week" ? "week" : "month",
    amount: Number.isFinite(amount) ? amount : Number(row.amount),
  };
}

function cadenceOf(row: DebitRow): Cadence {
  return mandateOf(row).cadence;
}

// ---------------------------------------------------------------------------------------------
// Row updates
// ---------------------------------------------------------------------------------------------

/**
 * Only from the state this run read, so a slower overlapping run cannot write over a newer one.
 * False when that run got there first: the caller then neither logs nor counts the step.
 */
async function update(ctx: RunContext, row: DebitRow, fields: Record<string, unknown>): Promise<boolean> {
  const { data, error } = await ctx.client
    .from("mandate_debits")
    .update({ ...fields, updated_at: new Date().toISOString() })
    .eq("id", row.id)
    .eq("status", row.status)
    .select("id");
  if (error) throw new Error(`mandate_debits update failed: ${error.message}`);
  if ((data ?? []).length > 0) return true;
  count(ctx, "lost_race");
  logPayment(FN, "debit_changed_by_another_run", { debitId: row.id, status: row.status }, "warn");
  return false;
}

/** Settles the row; false when an overlapping run got there first (nothing logged or reported). */
async function finish(
  ctx: RunContext,
  row: DebitRow,
  status: DebitStatus,
  reason: string,
  error: string | null = null,
): Promise<boolean> {
  if (!(await update(ctx, row, { status, result_reason: reason, error }))) return false;
  count(ctx, `${status}_${reason}`);
  logPayment(FN, `debit_${status}`, {
    debitId: row.id,
    subscriptionId: row.cashfree_subscription_id,
    paymentId: row.payment_id,
    reason,
    error,
  }, status === "paid" ? "info" : "warn");
  // A retry that ends without the bank's answer (mandate cancelled or replaced, notice refused,
  // stuck): the ladder stops here. A declined retry reports itself in resolve.
  if (row.attempt > 0 && status !== "paid" && reason !== "debit_failed") await retryEnded(ctx, row, reason);
  return true;
}

// ---------------------------------------------------------------------------------------------
// Events (Mixpanel and Meta, server side): best effort, never in the way of the payment work
// ---------------------------------------------------------------------------------------------

/**
 * Mixpanel keeps 36 characters of $insert_id, and a payment id is about that long already, so a
 * per-event id is a hash: one event per name and payment, however often it is sent.
 */
async function eventInsertId(event: string, paymentId: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(`${event}:${paymentId}`));
  return Array.from(new Uint8Array(digest).slice(0, 16)).map((b) => b.toString(16).padStart(2, "0")).join("");
}

async function track(
  ctx: RunContext,
  row: Pick<DebitRow, "user_id" | "payment_id">,
  event: string,
  properties: Record<string, unknown>,
  insertId?: string,
): Promise<void> {
  await trackUserEvent(ctx.client, ctx.config.mixpanelToken, {
    fn: FN,
    event,
    userId: row.user_id,
    insertId: insertId ?? await eventInsertId(event, row.payment_id),
    properties,
  });
}

/** Logged, never thrown: an event must not fail a debit that has already settled. */
async function reporting(row: DebitRow, send: () => Promise<void>): Promise<void> {
  try {
    await send();
  } catch (eventError) {
    logPaymentError(FN, "event_failed", eventError, { debitId: row.id });
  }
}

function ladderProperties(ctx: RunContext, row: DebitRow, error?: string | null) {
  const mandate = mandateOf(row);
  return retryEventProperties({
    step: row.retry_step,
    amount: Number(row.amount),
    fullAmount: mandate.amount,
    maxRetries: ctx.retry[mandate.period].amounts.length,
    period: mandate.period,
    failureType: error === undefined ? undefined : failureType(error),
  });
}

function declinedFrom(ctx: RunContext, row: DebitRow, error: string | null): DeclinedDebit {
  const mandate = mandateOf(row);
  return {
    user_id: row.user_id,
    cashfree_subscription_id: row.cashfree_subscription_id,
    period: mandate.period,
    cycle: row.cycle,
    attempt: row.attempt,
    retry_step: row.retry_step,
    payment_id: row.payment_id,
    amount: row.amount,
    full_amount: mandate.amount,
    error,
    executed_at: row.executed_at,
    // Only needed for the event's will_retry; the planner reads the real one from the view.
    first_executed_at: null,
    updated_at: ctx.now.toISOString(),
  };
}

/** The bank declined a debit: Payment Failed (once), and on the ladder Debit Retry Failed / Ended. */
function declineEvents(ctx: RunContext, row: DebitRow, inserted: boolean, previous: string | null, error: string | null) {
  return reporting(row, async () => {
    const mandate = mandateOf(row);
    const regular = mandate.cadence === "regular";
    const decision = regular ? nextRetry(declinedFrom(ctx, row, error), ctx.retry[mandate.period], ctx.now) : null;
    const willRetry = decision?.kind === "retry";
    if (inserted) {
      await track(ctx, row, "Payment Failed", {
        payment_type: paymentTypeFor("monthly", previous === "failed" ? "failed" : null),
        plan_type: "monthly",
        plan_period: mandate.period,
        amount: Number(row.amount),
        currency: "INR",
        via: "on_demand_debits",
        cadence: mandate.cadence,
        failure_type: failureType(error),
        will_retry: willRetry,
      }, row.payment_id);
    }
    if (!regular || row.attempt === 0) return;
    await track(ctx, row, RETRY_EVENT.failed, { ...ladderProperties(ctx, row, error), will_retry: willRetry });
    if (decision?.kind === "stop") {
      await track(ctx, row, RETRY_EVENT.ended, { ...ladderProperties(ctx, row), reason: decision.reason });
    }
  });
}

/** A retry ended without a decline: reason is the row's result_reason (mandate_cancelled...). */
function retryEnded(ctx: RunContext, row: DebitRow, reason: string) {
  if (cadenceOf(row) !== "regular") return Promise.resolve();
  return reporting(row, () => track(ctx, row, RETRY_EVENT.ended, { ...ladderProperties(ctx, row), reason }));
}

/** A debit paid and recorded by this run: Payment Succeeded, Meta Subscribe on a first period, Debit Retry Succeeded. */
function paidEvents(ctx: RunContext, row: DebitRow, profile: ProfileRow | null, inserted: boolean, previous: string | null) {
  return reporting(row, async () => {
    const mandate = mandateOf(row);
    const amount = Number(row.amount);
    if (inserted) {
      const metaSubscribe = async () => {
        // As the webhook: once per user, for their first paid period; never the test cycle.
        if (mandate.cadence !== "regular") return;
        if (await isFirstMonthlyPayment(ctx.client, row.user_id, row.payment_id) !== true) return;
        await trackMetaSubscribe(FN, {
          accessToken: ctx.config.metaCapiAccessToken,
          datasetId: ctx.config.metaCapiDatasetId,
          anonId: profile?.meta_anon_id ?? null,
          amount,
          currency: "INR",
          eventId: row.payment_id,
          minAmount: ctx.config.metaSubscribeMinAmount,
        });
      };
      // In parallel so a run waits at most one 3 s timeout; neither call ever throws.
      await Promise.all([
        track(ctx, row, "Payment Succeeded", {
          payment_type: paymentTypeFor("monthly", previous === "failed" ? "failed" : null),
          plan_type: "monthly",
          plan_period: mandate.period,
          amount,
          currency: "INR",
          via: "on_demand_debits",
          cadence: mandate.cadence,
          ...(row.attempt > 0 ? { retry_count: row.retry_step } : {}),
        }, row.payment_id),
        metaSubscribe(),
      ]);
    }
    if (row.attempt > 0 && mandate.cadence === "regular") {
      await track(ctx, row, RETRY_EVENT.succeeded, ladderProperties(ctx, row));
    }
  });
}

/** No clear answer (network, 429, 5xx, or still under way): the same step again in a few minutes. */
async function checkAgain(ctx: RunContext, row: DebitRow, why: string): Promise<void> {
  const next = { next_at: new Date(ctx.now.getTime() + CHECK_AGAIN_MS).toISOString(), error: why };
  if (await update(ctx, row, next)) count(ctx, `${row.status}_check_again`);
}

/** Cashfree answered and refused: a new try (new id) half an hour later, until the tries run out. */
async function afterRefusal(ctx: RunContext, row: DebitRow, step: string, result: CashfreeCallResult<unknown>) {
  const error = `${step} refused (${result.status}): ${result.error}`;
  if (result.status === 0 || result.status === 429 || result.status >= 500) {
    return await checkAgain(ctx, row, error);
  }
  // Cashfree's own words, so a peak-hour block is retried at the time it names.
  const plan = retryPlan(row.tries, ctx.now, result.error);
  if (plan.kind === "give_up") {
    await finish(ctx, row, "failed", `${step}_refused`, error);
    return;
  }
  if (await update(ctx, row, { tries: plan.tries, next_at: plan.at, error })) count(ctx, `${step}_refused`);
}

// ---------------------------------------------------------------------------------------------
// Steps
// ---------------------------------------------------------------------------------------------

/** Every payment on-demand-debits may plan from now (on_demand_payments_due), page by page. */
async function duePayments(ctx: RunContext): Promise<PaidPayment[]> {
  const payments: PaidPayment[] = [];
  for (let from = 0;; from += PAGE_SIZE) {
    const { data, error } = await ctx.client
      .from("on_demand_payments_due")
      .select("cashfree_subscription_id, user_id, payment_id, paid_at, created_at, plan_ends_at, cadence, mandate_amount")
      .order("payment_id", { ascending: true })
      .range(from, from + PAGE_SIZE - 1);
    if (error) throw new Error(`on_demand_payments_due read failed: ${error.message}`);
    payments.push(...((data ?? []) as PaidPayment[]));
    if ((data ?? []).length < PAGE_SIZE) return payments;
  }
}

/** The debits already on [ids], in chunks short enough for a query string. */
async function debitsOn(ctx: RunContext, ids: string[]): Promise<DebitSummary[]> {
  const debits: DebitSummary[] = [];
  for (let i = 0; i < ids.length; i += IDS_PER_QUERY) {
    const { data, error } = await ctx.client
      .from("mandate_debits")
      .select("cashfree_subscription_id, cycle, source_payment_id, status")
      .in("cashfree_subscription_id", ids.slice(i, i + IDS_PER_QUERY));
    if (error) throw new Error(`mandate_debits read failed: ${error.message}`);
    debits.push(...((data ?? []) as DebitSummary[]));
  }
  return debits;
}

async function planStep(ctx: RunContext): Promise<void> {
  const payments = await duePayments(ctx);
  if (payments.length === 0) return;
  const ids = [...new Set(payments.map((payment) => payment.cashfree_subscription_id))];
  const debits = await debitsOn(ctx, ids);

  for (const plan of paymentsToPlan(payments, debits, ctx.now)) {
    const { error: insertError } = await ctx.client
      .from("mandate_debits")
      .insert({ ...plan, status: "planned" });
    // Planned by an overlapping run a moment ago.
    if (insertError?.code === "23505") continue;
    if (insertError) throw new Error(`mandate_debits insert failed: ${insertError.message}`);
    count(ctx, "planned");
    logPayment(FN, "debit_planned", {
      subscriptionId: plan.cashfree_subscription_id,
      paymentId: plan.payment_id,
      cycle: plan.cycle,
      notifyAt: plan.next_at,
    });
  }
}

/** Regular mandates whose latest debit the bank declined lately (view on_demand_declined_debits). */
async function declinedDebits(ctx: RunContext): Promise<DeclinedDebit[]> {
  const debits: DeclinedDebit[] = [];
  for (let from = 0;; from += PAGE_SIZE) {
    const { data, error } = await ctx.client
      .from("on_demand_declined_debits")
      .select(
        "user_id, cashfree_subscription_id, period, cycle, attempt, retry_step, payment_id, amount, full_amount, error, executed_at, first_executed_at, updated_at",
      )
      .order("cashfree_subscription_id", { ascending: true })
      .range(from, from + PAGE_SIZE - 1);
    if (error) throw new Error(`on_demand_declined_debits read failed: ${error.message}`);
    debits.push(...((data ?? []) as DeclinedDebit[]));
    if ((data ?? []).length < PAGE_SIZE) return debits;
  }
}

/**
 * Step 5: the next try on its period's ladder for each declined debit that may have one. A declined
 * debit with none (hard decline, last step done, past the week) stays as it is; resolve reported why.
 */
async function retryStep(ctx: RunContext): Promise<void> {
  if (!PERIODS.some((period) => ctx.retry[period].enabled)) return;
  for (const declined of await declinedDebits(ctx)) {
    const period: Period = declined.period === "week" ? "week" : "month";
    const settings = ctx.retry[period];
    const decision = nextRetry({ ...declined, period }, settings, ctx.now);
    if (decision.kind !== "retry") continue;
    const row = retryRow(declined, decision);
    const { error: insertError } = await ctx.client.from("mandate_debits").insert({ ...row, status: "planned" });
    // Planned by an overlapping run a moment ago.
    if (insertError?.code === "23505") continue;
    if (insertError) throw new Error(`mandate_debits insert failed: ${insertError.message}`);
    count(ctx, "retry_planned");
    logPayment(FN, "debit_retry_planned", {
      subscriptionId: row.cashfree_subscription_id,
      paymentId: row.payment_id,
      period,
      step: row.retry_step,
      amount: row.amount,
      noticeAt: row.next_at,
    });
    // The row is in: an event failure must not stop the planning of the others.
    try {
      await track(ctx, row, RETRY_EVENT.scheduled, {
        ...retryEventProperties({
          step: decision.step,
          amount: decision.amount,
          fullAmount: decision.fullAmount,
          maxRetries: settings.amounts.length,
          period,
          failureType: failureType(declined.error),
        }),
        scheduled_for: decision.debitDate,
      });
    } catch (eventError) {
      logPaymentError(FN, "event_failed", eventError, { paymentId: row.payment_id });
    }
  }
}

async function loadProfile(ctx: RunContext, userId: string): Promise<ProfileRow | null> {
  const { data, error } = await ctx.client
    .from("profiles")
    .select("phone, cashfree_subscription_id, meta_anon_id")
    .eq("id", userId)
    .maybeSingle<ProfileRow>();
  if (error) throw new Error(`profiles read failed: ${error.message}`);
  return data;
}

/**
 * Whether a notice or a debit may still go ahead: on the test cycle the phone is still a test
 * phone; the user is still on this mandate; and Cashfree still has it ACTIVE. Settles the row
 * when not. A regular mandate is debited whatever the test list or the cut-off say.
 */
async function mayGoAhead(ctx: RunContext, row: DebitRow): Promise<boolean> {
  const profile = await loadProfile(ctx, row.user_id);
  if (cadenceOf(row) === "test_daily" && !isOnDemandPhone(profile?.phone, ctx.testPhones)) {
    await finish(ctx, row, "skipped", "not_test_phone");
    return false;
  }
  if (profile?.cashfree_subscription_id !== row.cashfree_subscription_id) {
    await finish(ctx, row, "skipped", "mandate_not_on_profile");
    return false;
  }
  const mandate = await cashfreeCall<{ subscription_status?: string }>(
    ctx.config,
    "GET",
    `/subscriptions/${encodeURIComponent(row.cashfree_subscription_id)}`,
  );
  if (!mandate.ok) {
    await checkAgain(ctx, row, `mandate read failed (${mandate.status}): ${mandate.error}`);
    return false;
  }
  const status = (mandate.payload?.subscription_status ?? "UNKNOWN").toUpperCase();
  const verdict = mandateVerdict(status);
  // Still at the bank, on hold or paused: it may become ACTIVE, and the row times out if not.
  if (verdict === "wait") {
    await checkAgain(ctx, row, `mandate ${status}`);
    return false;
  }
  if (verdict === "end") {
    await finish(ctx, row, "skipped", `mandate_${status.toLowerCase()}`);
    return false;
  }
  return true;
}

/** Step 2: the pre-debit notice, for the day the debit will be taken. */
async function notify(ctx: RunContext, row: DebitRow): Promise<void> {
  if (!(await mayGoAhead(ctx, row))) return;
  const { executeAfter, scheduleDate } = debitSchedule(ctx.now);
  const notificationId = noticeId(row.payment_id, row.tries, scheduleDate);
  const period = mandateOf(row).period;
  const result = await controlled<ControlledAttempt>(ctx, "POST", "/subscriptions/pay/controlled/notify-mandate", {
    subscription_id: row.cashfree_subscription_id,
    payment_id: row.payment_id,
    notification_id: notificationId,
    payment_amount: Number(row.amount),
    payment_schedule_date: scheduleDate,
    payment_remarks: `${ctx.config.appName} ${period === "week" ? "weekly" : "monthly"}`,
  }, notificationId);
  if (!result.ok) return await afterRefusal(ctx, row, "notice", result);

  const noticed = await update(ctx, row, {
    status: "notified",
    notification_id: notificationId,
    notified_at: ctx.now.toISOString(),
    schedule_date: scheduleDate.slice(0, 10),
    next_at: executeAfter.toISOString(),
    tries: 0,
    error: null,
  });
  if (!noticed) return;
  count(ctx, "notified");
  logPayment(FN, "notice_sent", {
    debitId: row.id,
    subscriptionId: row.cashfree_subscription_id,
    notificationId,
    status: result.payload?.notification_status ?? null,
    executeAfter: executeAfter.toISOString(),
  });
}

/** Step 3: the debit, once the notice has reached the user's bank and is a day old. */
async function execute(ctx: RunContext, row: DebitRow): Promise<void> {
  if (!(await mayGoAhead(ctx, row))) return;
  // Past the day the notice named: debiting now would not match it. Notice again for a new day.
  if (isNoticeStale(row.schedule_date, ctx.now)) {
    const replanned = { status: "planned", next_at: ctx.now.toISOString(), tries: 0, error: "notice day passed" };
    if (!(await update(ctx, row, replanned))) return;
    count(ctx, "notice_day_passed");
    logPayment(FN, "notice_day_passed", { debitId: row.id, scheduleDate: row.schedule_date }, "warn");
    return;
  }
  const notice = await controlled<ControlledAttempt>(
    ctx,
    "GET",
    `/subscriptions/payments/${encodeURIComponent(row.payment_id)}/controlled/notifications/${
      encodeURIComponent(row.notification_id ?? "")
    }`,
  );
  if (!notice.ok) return await checkAgain(ctx, row, `notice read failed (${notice.status}): ${notice.error}`);
  const noticeOutcome = attemptOutcome(notice.payload?.notification_status);
  if (noticeOutcome === "failed") {
    const reason = notice.payload?.notification_failure_details?.failure_reason ?? null;
    await finish(ctx, row, "failed", "notice_failed", reason);
    return;
  }
  if (noticeOutcome === "wait") return await checkAgain(ctx, row, "notice not delivered yet");

  const id = executionId(row.payment_id, row.tries);
  const result = await controlled<ControlledAttempt>(ctx, "POST", "/subscriptions/pay/controlled/execute-mandate", {
    payment_id: row.payment_id,
    execution_id: id,
  }, id);
  if (!result.ok) return await afterRefusal(ctx, row, "execution", result);

  const executing = await update(ctx, row, {
    status: "executing",
    execution_id: id,
    executed_at: ctx.now.toISOString(),
    next_at: new Date(ctx.now.getTime() + CHECK_AGAIN_MS).toISOString(),
    error: null,
  });
  if (!executing) return;
  count(ctx, "executing");
  logPayment(FN, "debit_executed", { debitId: row.id, subscriptionId: row.cashfree_subscription_id, executionId: id });
}

/**
 * Step 4: the result. A paid debit is recorded under its own payment id, the one Cashfree's
 * webhook and verify-cashfree-subscription use too, so it is recorded once whoever gets there first,
 * and the events go from whichever recorded it. Not gated on the test-phone list: the money may
 * already have moved, so it must be recorded.
 */
async function resolve(ctx: RunContext, row: DebitRow, lastCheck = false): Promise<void> {
  const result = await controlled<ControlledAttempt>(
    ctx,
    "GET",
    `/subscriptions/payments/${encodeURIComponent(row.payment_id)}/controlled/executions/${
      encodeURIComponent(row.execution_id ?? "")
    }`,
  );
  // On the last check of a stuck row there is no "later": with no clear answer it times out (the
  // money may still move: someone has to look in Cashfree, and the webhook may still record it).
  const unclear = (why: string) =>
    lastCheck
      ? finish(ctx, row, "failed", "timed_out", `still open three days after it was planned; ${why}`).then(() => {})
      : checkAgain(ctx, row, why);
  if (!result.ok) return await unclear(`execution read failed (${result.status}): ${result.error}`);
  const outcome = attemptOutcome(result.payload?.execution_status);
  if (outcome === "wait") return await unclear("debit under way");
  const profile = await loadProfile(ctx, row.user_id);
  const mandate = mandateOf(row);
  // Read before the payment is recorded, so it is the one before this.
  const previous = await previousPaymentStatus(ctx.client, row.cashfree_subscription_id, row.payment_id);
  if (outcome === "failed") {
    // As the webhook records a failed PERIODIC debit: logged, and access ends now if the user is
    // still on this mandate. A soft decline is tried again on the ladder (retryStep); the user may
    // also renew through the paywall meanwhile.
    const { inserted } = await recordSubscriptionPayment(ctx.client, {
      userId: row.user_id,
      phone: profile?.phone ?? null,
      paymentId: row.payment_id,
      cashfreeSubscriptionId: row.cashfree_subscription_id,
      amount: Number(row.amount),
      planType: "monthly",
      status: "failed",
      expireProfileOnFailure: profile?.cashfree_subscription_id === row.cashfree_subscription_id,
      mandate,
    });
    const reason = result.payload?.failure_details?.failure_reason ?? null;
    if (await finish(ctx, row, "failed", "debit_failed", reason)) {
      await declineEvents(ctx, row, inserted, previous, reason);
    }
    return;
  }

  const { inserted } = await recordSubscriptionPayment(ctx.client, {
    userId: row.user_id,
    phone: profile?.phone ?? null,
    paymentId: row.payment_id,
    cashfreeSubscriptionId: row.cashfree_subscription_id,
    amount: Number(row.amount),
    planType: "monthly",
    status: "success",
    paidAt: result.payload?.execution_completed_time ?? ctx.now.toISOString(),
    mandate,
  });
  if (await finish(ctx, row, "paid", "debit_success")) {
    await paidEvents(ctx, row, profile, inserted, previous);
  }
}

async function workStep(ctx: RunContext, startedAt: number): Promise<void> {
  const { data, error } = await ctx.client
    .from("mandate_debits")
    .select(ROW_FIELDS)
    .in("status", [...OPEN_STATUSES])
    .lte("next_at", ctx.now.toISOString())
    .order("next_at", { ascending: true })
    .limit(ROWS_PER_RUN);
  if (error) throw new Error(`mandate_debits read failed: ${error.message}`);

  for (const row of (data ?? []) as unknown as DebitRow[]) {
    if (Date.now() - startedAt > STOP_AFTER_MS) break;
    try {
      if (ctx.now.getTime() - Date.parse(row.created_at) > GIVE_UP_AFTER_MS) {
        // A debit already asked for may have been paid: read it once more, and record it if so.
        if (row.status === "executing") await resolve(ctx, row, true);
        else await finish(ctx, row, "failed", "timed_out", "still open three days after it was planned");
      } else if (row.status === "planned") {
        await notify(ctx, row);
      } else if (row.status === "notified") {
        await execute(ctx, row);
      } else {
        await resolve(ctx, row);
      }
    } catch (rowError) {
      count(ctx, "errors");
      logPaymentError(FN, "debit_step_failed", rowError, { debitId: row.id, status: row.status });
    }
  }
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return jsonResponse({ error: "Method not allowed" }, 405);
  const startedAt = Date.now();

  try {
    const client = createServiceClient();
    // Only the secret's row is read until the caller has proved it holds it: no other setting
    // (Cashfree's keys included) is loaded for an unauthenticated request.
    const { data: secretRow, error: secretError } = await client
      .from("app_config")
      .select("value")
      .eq("key", "debit_cron_secret")
      .maybeSingle<{ value: string | null }>();
    if (secretError) throw new Error(`app_config read failed: ${secretError.message}`);
    const cronSecret = (secretRow?.value ?? "").trim();
    if (!cronSecret) {
      logPayment(FN, "not_configured", { missing: "debit_cron_secret" }, "warn");
      return jsonResponse({ error: "debit_cron_secret is not set" }, 503);
    }
    if (!timingSafeEqual(req.headers.get("x-cron-secret") ?? "", cronSecret)) {
      logPayment(FN, "unauthorised", {}, "warn");
      return jsonResponse({ error: "Unauthorised" }, 401);
    }

    const { config, map } = await loadAppConfigWithMap(client);
    const ctx: RunContext = {
      client,
      config,
      testPhones: parseTestPhones(getConfigValue(map, "on_demand_test_phones")),
      retry: { month: parseRetrySettings(map, "month"), week: parseRetrySettings(map, "week") },
      now: new Date(),
      summary: {},
    };
    // Amounts come from app_config only: a missing or unusable ladder row turns that period's retries off.
    const invalid = PERIODS.flatMap((period) => ctx.retry[period].invalid);
    if (invalid.length > 0) logPayment(FN, "retry_settings_invalid", { rows: invalid }, "warn");

    // A planning failure must not hold up debits already under way: one already executing may have
    // taken the money, and would otherwise time out unrecorded.
    let planned = true;
    try {
      await planStep(ctx);
      await retryStep(ctx);
    } catch (planError) {
      planned = false;
      logPaymentError(FN, "plan_failed", planError);
    }
    await workStep(ctx, startedAt);

    const result = { ok: planned, ...ctx.summary, ms: Date.now() - startedAt };
    if (!planned || Object.keys(ctx.summary).length > 0) logPayment(FN, "completed", result, planned ? "info" : "warn");
    return jsonResponse(result, planned ? 200 : 500);
  } catch (error) {
    logPaymentError(FN, "failed", error);
    return jsonResponse({ error: (error as Error).message }, 500);
  }
});
