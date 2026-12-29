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
//               (PhonePe takes it by itself after its notice: the row is only followed)
//   4. resolve  read the result; a paid debit is recorded like any other payment and opens a period,
//               a failed one is recorded as failed and ends access
//   5. retry    a regular debit the bank declined for no funds or a bank-side problem is tried again
//               on its period's ladder (app_config debit_retry_*; off unless set)
//
// Each mandate is debited on the gateway it was opened on (its id says which: _shared/gateway/types.ts).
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
import { timingSafeEqual } from "../_shared/cashfree.ts";
import { cashfreeDebitGateway } from "../_shared/gateway/cashfree.ts";
import { loadPhonePeConfig, phonepeDebitGateway } from "../_shared/gateway/phonepe.ts";
import {
  type DebitGateway,
  debitGatewayFor,
  type DebitGateways,
  type DebitRef,
  gatewayOf as gatewayName,
  type GatewayResult,
} from "../_shared/gateway/types.ts";
import { logPayment, logPaymentError } from "../_shared/logger.ts";
import {
  boundedSetting,
  type Cadence,
  type DebitStatus,
  type DebitSummary,
  debitSchedule,
  executionId,
  failedDebitHandling,
  isDebitStuck,
  isGatewaySkippedDebit,
  isNoticeStale,
  isOnDemandPhone,
  noticeId,
  type OnDemandMandate,
  OPEN_STATUSES,
  type PaidPayment,
  parseTestPhones,
  paymentsToPlan,
  pendingDebitAccessEnd,
  type Period,
  retryPlan,
  selfDebitNoticeId,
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
/**
 * Rows taken per run and worked side by side: app_config on_demand_rows_per_run (1 to 100) and
 * on_demand_concurrency (1 to 8). The defaults are the job as it always ran.
 */
const DEFAULT_ROWS_PER_RUN = 20;
const MAX_ROWS_PER_RUN = 100;
const DEFAULT_CONCURRENCY = 1;
const MAX_CONCURRENCY = 8;
/** Page size for the payments a run plans from, and chunk size for lookups by mandate id. */
const PAGE_SIZE = 1000;
const IDS_PER_QUERY = 100;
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
  subscription_status: string | null;
  subscription_ends_at: string | null;
}

interface RunContext {
  client: SupabaseClient;
  config: ResolvedAppConfig;
  /** Cashfree always; PhonePe once its keys are set. */
  gateways: DebitGateways;
  /** One app_config row, trimmed; "" when missing. */
  setting: (key: string) => string;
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

/** The gateway that owns the row's mandate; throws when it is not set up, so the row is tried later. */
function gatewayOf(ctx: RunContext, row: DebitRow): DebitGateway {
  return debitGatewayFor(row.cashfree_subscription_id, ctx.gateways);
}

/** By the mandate's id, so it holds even while PhonePe's keys are missing. */
function isSelfDebiting(row: DebitRow): boolean {
  return gatewayName(row.cashfree_subscription_id) === "phonepe";
}

function refOf(row: DebitRow): DebitRef {
  return {
    mandateId: row.cashfree_subscription_id,
    paymentId: row.payment_id,
    noticeId: row.notification_id,
    executionId: row.execution_id,
  };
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
        gateway: gatewayName(row.cashfree_subscription_id),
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
          gateway: gatewayName(row.cashfree_subscription_id),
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

/** When an unclear answer is read again: the gateway's own pace (PhonePe has a webhook), else 5 minutes. */
function recheckAt(ctx: RunContext, row: DebitRow): string {
  const wait = ctx.gateways[gatewayName(row.cashfree_subscription_id)]?.recheckMs ?? CHECK_AGAIN_MS;
  return new Date(ctx.now.getTime() + wait).toISOString();
}

/** No answer, a rate limit or a server error: the call may have gone through. */
function isUnclear(status: number): boolean {
  return status === 0 || status === 429 || status >= 500;
}

/** No clear answer (network, 429, 5xx, or still under way): the same step again in a few minutes. */
async function checkAgain(ctx: RunContext, row: DebitRow, why: string): Promise<void> {
  const next = { next_at: recheckAt(ctx, row), error: why };
  if (await update(ctx, row, next)) count(ctx, `${row.status}_check_again`);
}

/** The gateway answered and refused: a new try (new id) half an hour later, until the tries run out. */
async function afterRefusal(ctx: RunContext, row: DebitRow, step: string, result: GatewayResult<unknown>) {
  const error = `${step} refused (${result.status}): ${result.error}`;
  if (isUnclear(result.status)) {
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

/**
 * A self-debiting gateway's notice with no clear answer may exist and will then be debited, so the
 * row is followed as noticed (never skipped); execute asks the gateway and notices again, under the
 * same id, if it says the notice never arrived.
 */
async function noticeUnclear(ctx: RunContext, row: DebitRow, id: string, result: GatewayResult<unknown>) {
  const noted = await update(ctx, row, {
    status: "notified",
    notification_id: id,
    notified_at: ctx.now.toISOString(),
    next_at: recheckAt(ctx, row),
    error: `notice unclear (${result.status}): ${result.error}`,
  });
  if (noted) count(ctx, "notice_unclear");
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
    .select("phone, cashfree_subscription_id, meta_anon_id, subscription_status, subscription_ends_at")
    .eq("id", userId)
    .maybeSingle<ProfileRow>();
  if (error) throw new Error(`profiles read failed: ${error.message}`);
  return data;
}

/**
 * Whether a notice or a debit may still go ahead: on the test cycle the phone is still a test
 * phone; the user is still on this mandate; and its gateway still has it ACTIVE. Settles the row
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
  const mandate = await gatewayOf(ctx, row).mandateStatus(row.cashfree_subscription_id);
  if (!mandate.ok || !mandate.value) {
    await checkAgain(ctx, row, `mandate read failed (${mandate.status}): ${mandate.error}`);
    return false;
  }
  const { status, verdict } = mandate.value;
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
  const gateway = gatewayOf(ctx, row);
  const notificationId = gateway.debitsByItself
    ? selfDebitNoticeId(row.payment_id, row.tries)
    : noticeId(row.payment_id, row.tries, scheduleDate);
  const weekly = mandateOf(row).period === "week";
  const result = await gateway.sendNotice({
    mandateId: row.cashfree_subscription_id,
    paymentId: row.payment_id,
    noticeId: notificationId,
    amount: Number(row.amount),
    scheduleDate,
    remarks: `${ctx.config.appName} ${weekly ? "weekly" : "monthly"}`,
    // CUSTOM: PhonePe tries a weekly debit once, so our own ladder can run; else its STANDARD 48 h.
    retryStrategy: weekly && ctx.setting("phonepe_weekly_retry_strategy").toUpperCase() === "CUSTOM"
      ? "CUSTOM"
      : undefined,
  });
  if (!result.ok && gateway.debitsByItself && isUnclear(result.status)) {
    return await noticeUnclear(ctx, row, notificationId, result);
  }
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
    status: result.value?.status ?? null,
    executeAfter: executeAfter.toISOString(),
  });
}

/** Step 3: the debit, once the notice has reached the user's bank and is a day old. */
async function execute(ctx: RunContext, row: DebitRow): Promise<void> {
  const gateway = gatewayOf(ctx, row);
  // A gateway that debits by itself after the notice (PhonePe) takes the money whatever this step
  // decides: never skip it or notice it again (that could debit twice), only follow it to its result.
  if (!gateway.debitsByItself) {
    if (!(await mayGoAhead(ctx, row))) return;
    // Past the day the notice named: debiting now would not match it. Notice again for a new day.
    if (isNoticeStale(row.schedule_date, ctx.now)) {
      const replanned = { status: "planned", next_at: ctx.now.toISOString(), tries: 0, error: "notice day passed" };
      if (!(await update(ctx, row, replanned))) return;
      count(ctx, "notice_day_passed");
      logPayment(FN, "notice_day_passed", { debitId: row.id, scheduleDate: row.schedule_date }, "warn");
      return;
    }
  }
  const notice = await gateway.noticeStatus(refOf(row));
  if (!notice.ok || !notice.value) {
    return await checkAgain(ctx, row, `notice read failed (${notice.status}): ${notice.error}`);
  }
  // Only a self-debiting gateway says this: the notice never reached it, so it is sent again.
  if (notice.value.outcome === "missing") {
    const again = {
      status: "planned",
      next_at: ctx.now.toISOString(),
      notification_id: null,
      notified_at: null,
      error: "notice not at the gateway",
    };
    if (await update(ctx, row, again)) count(ctx, "notice_missing");
    return;
  }
  if (notice.value.outcome === "failed") {
    await finish(ctx, row, "failed", "notice_failed", notice.value.failureReason);
    return;
  }
  if (notice.value.outcome === "wait") return await checkAgain(ctx, row, "notice not delivered yet");

  const id = executionId(row.payment_id, row.tries);
  const result = await gateway.executeDebit({ ...refOf(row), executionId: id });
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
 * A self-debiting gateway (PhonePe) may report a debit hours after the money moved: while it has no
 * answer, keep the user's live access a step ahead (pendingDebitAccessEnd), at most a day past the
 * debit. Only for the mandate the user is on, and only from the access end this run read, so a
 * payment recorded meanwhile is never written over. A failure here never stops the debit being
 * followed: the row is checked again either way.
 */
async function holdAccessWhilePending(ctx: RunContext, row: DebitRow): Promise<void> {
  if (!isSelfDebiting(row)) return;
  try {
    const profile = await loadProfile(ctx, row.user_id);
    if (!profile || profile.cashfree_subscription_id !== row.cashfree_subscription_id) return;
    // Not a cancelled user's: they chose to stop, and a pending debit there is not theirs to wait on.
    if (profile.subscription_status !== "trial" && profile.subscription_status !== "active") return;
    const endsAt = pendingDebitAccessEnd(profile.subscription_ends_at, row.executed_at, ctx.now);
    if (!endsAt) return;
    const { data, error } = await ctx.client
      .from("profiles")
      .update({ subscription_ends_at: endsAt })
      .eq("id", row.user_id)
      .eq("cashfree_subscription_id", row.cashfree_subscription_id)
      .eq("subscription_ends_at", profile.subscription_ends_at)
      .select("id");
    if (error) throw new Error(`profiles update failed: ${error.message}`);
    if ((data ?? []).length === 0) return;
    count(ctx, "access_held");
    logPayment(FN, "access_held", { debitId: row.id, subscriptionId: row.cashfree_subscription_id, endsAt });
  } catch (holdError) {
    logPaymentError(FN, "access_hold_failed", holdError, { debitId: row.id });
  }
}

/**
 * A self-debiting gateway's failed debit whose mandate has since ended (cancelled or revoked after
 * the notice): settled as skipped (mandate_<status>, the gateway's words kept as the error), never
 * recorded as a decline (failedDebitHandling). True when the row is dealt with here, settled or left
 * to be read again; false for a decline to record as one.
 */
async function settledAsMandateEnded(
  ctx: RunContext,
  row: DebitRow,
  reason: string | null,
  readAgain: (why: string) => Promise<void>,
): Promise<boolean> {
  const gateway = gatewayOf(ctx, row);
  if (!gateway.debitsByItself) return false;
  const mandate = await gateway.mandateStatus(row.cashfree_subscription_id);
  const read = mandate.ok && mandate.value ? mandate.value : null;
  const handling = failedDebitHandling(true, read ? read.verdict : null, isGatewaySkippedDebit(reason));
  if (handling === "decline") return false;
  if (handling === "check_again" || !read) {
    await readAgain(read
      ? `debit skipped, mandate ${read.status}`
      : `mandate read failed (${mandate.status}): ${mandate.error}`);
    return true;
  }
  await finish(ctx, row, "skipped", `mandate_${read.status.toLowerCase()}`, reason);
  return true;
}

/**
 * Step 4: the result. A paid debit is recorded under its own payment id, the one Cashfree's
 * webhook and verify-cashfree-subscription use too, so it is recorded once whoever gets there first,
 * and the events go from whichever recorded it. Not gated on the test-phone list: the money may
 * already have moved, so it must be recorded.
 */
async function resolve(ctx: RunContext, row: DebitRow, lastCheck = false): Promise<void> {
  const result = await gatewayOf(ctx, row).debitStatus(refOf(row));
  // On the last check of a stuck row there is no "later": with no clear answer it times out (the
  // money may still move: someone has to look at the gateway, and a webhook may still record it).
  const unclear = (why: string) =>
    lastCheck
      ? finish(ctx, row, "failed", "timed_out", `still open long after it was planned; ${why}`).then(() => {})
      : checkAgain(ctx, row, why);
  if (!result.ok || !result.value) {
    if (!lastCheck) await holdAccessWhilePending(ctx, row);
    return await unclear(`execution read failed (${result.status}): ${result.error}`);
  }
  const { outcome, failureReason, completedAt } = result.value;
  if (outcome === "wait" || outcome === "missing") {
    // Missing: the gateway has no such debit, so no money is on its way to wait for.
    if (outcome === "wait" && !lastCheck) await holdAccessWhilePending(ctx, row);
    return await unclear("debit under way");
  }
  if (outcome === "failed" && await settledAsMandateEnded(ctx, row, failureReason, unclear)) return;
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
    if (await finish(ctx, row, "failed", "debit_failed", failureReason)) {
      await declineEvents(ctx, row, inserted, previous, failureReason);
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
    paidAt: completedAt ?? ctx.now.toISOString(),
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
    .limit(boundedSetting(ctx.setting("on_demand_rows_per_run"), DEFAULT_ROWS_PER_RUN, MAX_ROWS_PER_RUN));
  if (error) throw new Error(`mandate_debits read failed: ${error.message}`);

  // Side by side, but one user's rows always in one worker, in next_at order: two of their rows at
  // once could record payments out of order or read a stale profile. One worker (the default) takes
  // every row in next_at order, as the job always did.
  const rows = (data ?? []) as unknown as DebitRow[];
  const concurrency = boundedSetting(ctx.setting("on_demand_concurrency"), DEFAULT_CONCURRENCY, MAX_CONCURRENCY);
  const queues = concurrency === 1 ? [rows] : [...Map.groupBy(rows, (row) => row.user_id).values()];
  let next = 0;
  const worker = async () => {
    while (next < queues.length) {
      for (const row of queues[next++]) {
        if (Date.now() - startedAt > STOP_AFTER_MS) return;
        await workRow(ctx, row);
      }
    }
  };
  await Promise.all(Array.from({ length: Math.min(concurrency, queues.length) }, worker));
}

async function workRow(ctx: RunContext, row: DebitRow): Promise<void> {
  try {
    const stuck = isDebitStuck(row.created_at, row.status, isSelfDebiting(row), ctx.now);
    if (stuck && row.status !== "executing") {
      await finish(ctx, row, "failed", "timed_out", "still open long after it was planned");
    } else if (!ctx.gateways[gatewayName(row.cashfree_subscription_id)]) {
      // PhonePe's keys are missing: wait for them, without holding up the other rows every minute.
      await checkAgain(ctx, row, "its gateway is not set up");
      logPayment(FN, "gateway_not_set_up", { debitId: row.id, subscriptionId: row.cashfree_subscription_id }, "warn");
    } else if (stuck) {
      // A debit already asked for may have been paid: read it once more, and record it if so.
      await resolve(ctx, row, true);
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
    const phonepe = loadPhonePeConfig(map);
    const ctx: RunContext = {
      client,
      config,
      gateways: {
        cashfree: cashfreeDebitGateway(config),
        ...(phonepe ? { phonepe: phonepeDebitGateway(phonepe) } : {}),
      },
      setting: (key) => getConfigValue(map, key),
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
