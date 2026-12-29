// PhonePe's checkout, setup recording and mandate states (docs/PHONEPE_PLAN.md). Used by
// create-subscription, verify-subscription, phonepe-webhook, phonepe-webhook-retry and
// sync-phonepe-mandates. Ported from CashAlert (../cash_alert, _shared/gateway/phonepe_flow.ts):
// carry its fixes across.
//
// Every rule is the one the Cashfree path already applies, so a user gets the same trial, price,
// access and analytics on either gateway:
//   checkout  create-cashfree-subscription: 409 if access is active, the plan and price the user was
//             shown, the mandate written to on_demand_mandates before the gateway is asked
//   setup     verify-cashfree-subscription and cashfree-webhook: the trial recorded once
//             (<mandate>:trial), a declined one as a failed trial
//   states    cashfree-webhook SUBSCRIPTION_STATUS_CHANGED: the same cancel and expiry rules and
//             Mixpanel events, plus a subscription_status_events row in Cashfree's words
// PhonePe's answers are always read from its API: a webhook body is never trusted.

import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import type { ResolvedAppConfig } from "../app_config.ts";
import { logPayment, logPaymentError } from "../logger.ts";
import { trackUserEvent } from "../mixpanel.ts";
import { checkoutCadence } from "../on_demand.ts";
import type { Period } from "../plan_scheme.ts";
import {
  isCancellationStatus,
  isExpiredStatus,
  isProfileAccessActive,
  markProfilePendingMandate,
  markSubscriptionCancelled,
  markSubscriptionExpired,
  recordSubscriptionPayment,
} from "../subscription.ts";
import {
  cashfreeEquivalent,
  completedAt,
  isUpiAppPackage,
  orderStatusPath,
  type PhonePeConfig,
  phonepeCall,
  phonepeMandateCreatedAt,
  phonepeMandateId,
  type PhonePeOrder,
  setupFailureCode,
  setupOrderId,
  setupRefusedCode,
  setupRequest,
} from "./phonepe.ts";

const FN = "phonepe";

/** A pending mandate younger than this is checked before a new one is opened. */
export const RECENT_MANDATE_MS = 48 * 60 * 60 * 1000;
/** While the user waits on the paywall, a slow PhonePe must not hold the answer up. */
export const WAITING_TIMEOUT_MS = 6_000;

// ---------------------------------------------------------------------------------------------
// Setup: the mandate and its first charge
// ---------------------------------------------------------------------------------------------

export interface SetupOutcome {
  /** paid: recorded (now or before). failed: the user declined or the bank refused. */
  state: "paid" | "pending" | "failed";
  /** PhonePe's state of the setup order, or null when it could not be read. */
  phonepeState: string | null;
  /** This call wrote the payment (false when another path already had). */
  recorded: boolean;
}

export interface SetupInput {
  userId: string;
  phone: string | null;
  mandateId: string;
  timeoutMs?: number;
}

/**
 * Reads the mandate's setup order from PhonePe and records its outcome once, under the payment id
 * every path uses, so verify, the webhook and checkout can all call it.
 */
export async function processPhonePeSetup(
  client: SupabaseClient,
  config: ResolvedAppConfig,
  phonepe: PhonePeConfig,
  input: SetupInput,
): Promise<SetupOutcome> {
  const call = await phonepeCall<PhonePeOrder>(
    phonepe,
    "GET",
    orderStatusPath(setupOrderId(input.mandateId), true),
    undefined,
    input.timeoutMs,
  );
  if (!call.ok || !call.payload) {
    logPayment(FN, "setup_not_read", { subscriptionId: input.mandateId, status: call.status, error: call.error }, "warn");
    return { state: "pending", phonepeState: null, recorded: false };
  }
  const order = call.payload;
  const state = (order.state ?? "").toUpperCase();

  if (state === "COMPLETED") {
    const paid = typeof order.amount === "number" && order.amount > 0 ? order.amount / 100 : null;
    const amount = paid ?? await trialAmountOf(client, input.mandateId) ?? config.cashfreeTrialAmount;
    const paymentId = `${input.mandateId}:trial`;
    const overtaken = await hasAccessOnAnotherMandate(client, input.userId, input.mandateId);
    const { inserted } = await recordSubscriptionPayment(client, {
      userId: input.userId,
      phone: input.phone,
      paymentId,
      cashfreeSubscriptionId: input.mandateId,
      amount,
      planType: "trial",
      status: "success",
      paidAt: completedAt(order),
      moveProfileOnSuccess: !overtaken,
    });
    if (inserted) await trackTrial(client, config, input.userId, "Payment Succeeded", paymentId, amount);
    await noteMandate(client, input.mandateId, { gateway_ref: order.paymentFlow?.subscriptionId ?? null });
    logPayment(FN, "setup_paid", { subscriptionId: input.mandateId, inserted, overtaken }, overtaken ? "warn" : "info");
    return { state: "paid", phonepeState: state, recorded: inserted };
  }

  if (state === "FAILED") {
    // As cashfree-webhook records a declined authorisation: a failed trial, never a failed month.
    const amount = await trialAmountOf(client, input.mandateId) ?? config.cashfreeTrialAmount;
    const paymentId = `${input.mandateId}:setup_failed`;
    const { inserted } = await recordSubscriptionPayment(client, {
      userId: input.userId,
      phone: input.phone,
      paymentId,
      cashfreeSubscriptionId: input.mandateId,
      amount,
      planType: "trial",
      status: "failed",
    });
    if (inserted) await trackTrial(client, config, input.userId, "Payment Failed", paymentId, amount);
    await noteMandate(client, input.mandateId, { state: "failed" }, ["created"]);
    const reason = setupFailureCode(order);
    await noteFailureReason(client, input.mandateId, reason);
    logPayment(FN, "setup_failed", { subscriptionId: input.mandateId, inserted, reason });
    return { state: "failed", phonepeState: state, recorded: inserted };
  }

  return { state: "pending", phonepeState: state || null, recorded: false };
}

/**
 * Whether the user has live access on a mandate other than [mandateId]. A checkout is refused while
 * access is live, so that mandate was opened later, and a setup recorded only now (a webhook tried
 * again) must not take the profile back: the user would lose a period they have paid for.
 */
async function hasAccessOnAnotherMandate(client: SupabaseClient, userId: string, mandateId: string): Promise<boolean> {
  const { data, error } = await client
    .from("profiles")
    .select("cashfree_subscription_id, subscription_status, subscription_ends_at")
    .eq("id", userId)
    .maybeSingle<{
      cashfree_subscription_id: string | null;
      subscription_status: string | null;
      subscription_ends_at: string | null;
    }>();
  if (error) throw new Error(`profiles: ${error.message}`);
  return !!data?.cashfree_subscription_id && data.cashfree_subscription_id !== mandateId &&
    isProfileAccessActive(data.subscription_status, data.subscription_ends_at);
}

/** The trial amount the mandate was opened with, or null when its row cannot be read. */
async function trialAmountOf(client: SupabaseClient, mandateId: string): Promise<number | null> {
  const { data, error } = await client
    .from("on_demand_mandates")
    .select("trial_amount")
    .eq("cashfree_subscription_id", mandateId)
    .maybeSingle<{ trial_amount: number | string }>();
  if (error) logPaymentError(FN, "trial_amount_not_read", error, { subscriptionId: mandateId });
  const amount = Number(data?.trial_amount);
  return Number.isFinite(amount) && amount > 0 ? amount : null;
}

/** The trial's event, as cashfree-webhook sends it, with the gateway on it. Never throws. */
function trackTrial(
  client: SupabaseClient,
  config: ResolvedAppConfig,
  userId: string,
  event: "Payment Succeeded" | "Payment Failed",
  paymentId: string,
  amount: number,
): Promise<void> {
  return trackUserEvent(client, config.mixpanelToken, {
    fn: FN,
    event,
    userId,
    insertId: paymentId,
    properties: {
      payment_type: "trial",
      plan_type: "trial",
      amount,
      currency: "INR",
      via: "phonepe",
      gateway: "phonepe",
    },
  });
}

/**
 * The setup's outcome when a path already recorded it (the webhook usually does, seconds after the
 * user approves): paid or failed, without asking PhonePe. Null when nothing is recorded yet.
 */
export async function recordedSetupOutcome(client: SupabaseClient, mandateId: string): Promise<"paid" | "failed" | null> {
  const paidId = `${mandateId}:trial`;
  const failedId = `${mandateId}:setup_failed`;
  const { data, error } = await client
    .from("subscription_payments")
    .select("payment_id, status")
    .in("payment_id", [paidId, failedId]);
  if (error) throw new Error(`subscription_payments: ${error.message}`);
  const rows = (data ?? []) as Array<{ payment_id: string; status: string }>;
  if (rows.some((row) => row.payment_id === paidId && row.status === "success")) return "paid";
  return rows.some((row) => row.payment_id === failedId) ? "failed" : null;
}

/**
 * Whether this caller may ask the gateway about [mandateId] now: nobody did in the last
 * [minSeconds] (claim_mandate_check, one winner). A failed claim lets the caller ask anyway:
 * a correct answer matters more than one extra call.
 */
export async function claimMandateCheck(client: SupabaseClient, mandateId: string, minSeconds: number): Promise<boolean> {
  const { data, error } = await client.rpc("claim_mandate_check", {
    p_subscription_id: mandateId,
    p_min_seconds: minSeconds,
  });
  if (error) {
    logPaymentError(FN, "claim_check_failed", error, { subscriptionId: mandateId });
    return true;
  }
  return data === true;
}

/** PhonePe's setup outcome in the words the app already reads for Cashfree. */
export function verifyWords(outcome: Pick<SetupOutcome, "state">): { cashfreeStatus: string; authorizationStatus: string } {
  if (outcome.state === "paid") return { cashfreeStatus: "ACTIVE", authorizationStatus: "SUCCESS" };
  if (outcome.state === "failed") return { cashfreeStatus: "CANCELLED", authorizationStatus: "FAILED" };
  return { cashfreeStatus: "INITIALIZED", authorizationStatus: "PENDING" };
}

/**
 * Keeps why a failed mandate failed. Its own write, after the state's, so a failure here
 * never stops the mandate being marked failed.
 */
async function noteFailureReason(client: SupabaseClient, mandateId: string, reason: string): Promise<void> {
  await noteMandate(client, mandateId, { failure_reason: reason }, ["failed"]);
}

/** A best-effort note on the mandate's registry row; never fails the caller. */
async function noteMandate(
  client: SupabaseClient,
  mandateId: string,
  fields: Record<string, unknown>,
  onlyFromStates?: string[],
): Promise<void> {
  const values = Object.fromEntries(Object.entries(fields).filter(([, value]) => value !== null && value !== undefined));
  if (Object.keys(values).length === 0) return;
  let query = client.from("subscription_mandates").update({ ...values, updated_at: new Date().toISOString() })
    .eq("subscription_id", mandateId);
  if (onlyFromStates) query = query.in("state", onlyFromStates);
  const { error } = await query;
  if (error) logPaymentError(FN, "mandate_note_failed", error, { subscriptionId: mandateId });
}

// ---------------------------------------------------------------------------------------------
// Mandate states: paused, unpaused, cancelled, revoked
// ---------------------------------------------------------------------------------------------

export interface MandateOwner {
  userId: string;
  phone: string | null;
  /** The profile still points at this mandate (or at none). */
  onProfile: boolean;
  profileStatus: string | null;
}

/**
 * The user who opened a PhonePe mandate, or null for an unknown one. Its registry row first; a
 * trigger writes that one and never fails the checkout, so when it is missing, the mandate row the
 * checkout itself wrote before PhonePe was called.
 */
export async function mandateUserId(client: SupabaseClient, mandateId: string): Promise<string | null> {
  const { data: row, error } = await client
    .from("subscription_mandates")
    .select("user_id")
    .eq("subscription_id", mandateId)
    .maybeSingle<{ user_id: string }>();
  if (error) throw new Error(`subscription_mandates: ${error.message}`);
  if (row) return row.user_id;
  const { data: opened, error: openedError } = await client
    .from("on_demand_mandates")
    .select("user_id")
    .eq("cashfree_subscription_id", mandateId)
    .maybeSingle<{ user_id: string }>();
  if (openedError) throw new Error(`on_demand_mandates: ${openedError.message}`);
  return opened?.user_id ?? null;
}

/** Whose mandate this is, and where that user stands. */
export async function loadMandateOwner(client: SupabaseClient, mandateId: string): Promise<MandateOwner | null> {
  const userId = await mandateUserId(client, mandateId);
  if (!userId) return null;
  const { data: profile, error: profileError } = await client
    .from("profiles")
    .select("phone, cashfree_subscription_id, subscription_status")
    .eq("id", userId)
    .maybeSingle<{ phone: string | null; cashfree_subscription_id: string | null; subscription_status: string | null }>();
  if (profileError) throw new Error(`profiles: ${profileError.message}`);
  return {
    userId,
    phone: profile?.phone ?? null,
    onProfile: !profile?.cashfree_subscription_id || profile.cashfree_subscription_id === mandateId,
    profileStatus: profile?.subscription_status ?? null,
  };
}

export type StateOutcome = "applied" | "in_progress" | "ignored";

/**
 * Applies the mandate's state as PhonePe reports it now. "in_progress" while PhonePe is still
 * pausing, cancelling or revoking it: the saved event is then tried again later.
 */
export async function applyPhonePeState(
  client: SupabaseClient,
  config: ResolvedAppConfig,
  phonepe: PhonePeConfig,
  mandateId: string,
  owner: MandateOwner,
): Promise<StateOutcome> {
  const call = await phonepeCall<{ state?: string }>(phonepe, "GET", `/subscriptions/v2/${encodeURIComponent(mandateId)}/status`);
  if (!call.ok) throw new Error(`PhonePe subscription status failed (${call.status}): ${call.error}`);
  const state = (call.payload?.state ?? "").toUpperCase();
  if (state.endsWith("_IN_PROGRESS")) return "in_progress";

  const status = cashfreeEquivalent(state);
  logPayment(FN, "mandate_state", { userId: owner.userId, subscriptionId: mandateId, phonepeState: state, status });
  if (!status) return "ignored";

  // In Cashfree's words (the registry and keep-cancel triggers read those), then PhonePe's own word
  // on the registry row.
  const { error: eventError } = await client
    .from("subscription_status_events")
    .insert({ user_id: owner.userId, cashfree_subscription_id: mandateId, cashfree_status: status });
  if (eventError) logPaymentError(FN, "status_event_not_saved", eventError);
  await noteMandate(client, mandateId, { gateway_status: state });

  if (!owner.onProfile) {
    logPayment(FN, "status_change_for_old_mandate", { userId: owner.userId, subscriptionId: mandateId, status });
  } else if (status === "ACTIVE") {
    await processPhonePeSetup(client, config, phonepe, { userId: owner.userId, phone: owner.phone, mandateId });
  } else if (owner.profileStatus === "pending" || owner.profileStatus === "none" || owner.profileStatus === null) {
    logPayment(FN, "status_change_without_access", { userId: owner.userId, subscriptionId: mandateId, status });
  } else if (isCancellationStatus(status)) {
    await markSubscriptionCancelled(client, owner.userId);
    // Sent only on the change itself: PhonePe may repeat the event.
    if (owner.profileStatus !== "cancelled" && owner.profileStatus !== "expired") {
      await trackState(client, config, owner.userId, mandateId, "Subscription Cancelled", status);
    }
  } else if (isExpiredStatus(status)) {
    await markSubscriptionExpired(client, owner.userId);
    if (owner.profileStatus !== "expired") {
      await trackState(client, config, owner.userId, mandateId, "Subscription Expired", status);
    }
  }
  return "applied";
}

function trackState(
  client: SupabaseClient,
  config: ResolvedAppConfig,
  userId: string,
  mandateId: string,
  event: "Subscription Cancelled" | "Subscription Expired",
  status: string,
): Promise<void> {
  return trackUserEvent(client, config.mixpanelToken, {
    fn: FN,
    event,
    userId,
    insertId: `${mandateId}:${status}`,
    properties: { cashfree_status: status, gateway: "phonepe" },
  });
}

// ---------------------------------------------------------------------------------------------
// Debits: the webhook only tells on-demand-debits to look now
// ---------------------------------------------------------------------------------------------

/**
 * A notice failed or a debit ended: the open debit row with this notice is read by the next run of
 * on-demand-debits (every minute) instead of at its next check. The job reads PhonePe itself and
 * does the recording, retry ladder and Mixpanel, as for every other result.
 */
export async function nudgeDebit(client: SupabaseClient, merchantOrderId: string): Promise<number> {
  const { data, error } = await client
    .from("mandate_debits")
    .update({ next_at: new Date().toISOString() })
    .eq("notification_id", merchantOrderId)
    .like("cashfree_subscription_id", "pp\\_%")
    .in("status", ["notified", "executing"])
    .select("id");
  if (error) throw new Error(`mandate_debits: ${error.message}`);
  return (data ?? []).length;
}

// ---------------------------------------------------------------------------------------------
// Checkout
// ---------------------------------------------------------------------------------------------

export interface CheckoutUser {
  id: string;
  /** The profile's phone, else the login's. */
  phone: string | null;
}

/** What the user was shown and approved: fixed on the mandate for life. */
export interface CheckoutPlan {
  period: Period;
  /** One period's price: each debit, and the mandate's cap. */
  amount: number;
  trialAmount: number;
}

export interface CheckoutResult {
  status: number;
  body: Record<string, unknown>;
}

/**
 * Opens a PhonePe mandate for the signed-in user on [plan] (create-subscription has already checked
 * access, the last pending mandate and what the user was shown). The app opens intent_url in the
 * UPI app.
 */
export async function phonepeCheckout(
  client: SupabaseClient,
  phonepe: PhonePeConfig,
  user: CheckoutUser,
  plan: CheckoutPlan,
  options: { upiApp?: unknown; testPhones: string[] },
): Promise<CheckoutResult> {
  const mandateId = phonepeMandateId(user.id, Date.now());
  // Every PhonePe mandate is ON_DEMAND: on-demand-debits notices and debits it. A test phone gets
  // the daily test cycle, as on Cashfree.
  const cadence = checkoutCadence(user.phone, options.testPhones);
  const upiApp = isUpiAppPackage(options.upiApp) ? options.upiApp : phonepe.defaultUpiApp;

  // Written before PhonePe is asked, as on Cashfree: a mandate the debit job does not know would
  // never be debited, and the registry trigger records its owner and gateway now.
  const { error: mandateError } = await client.from("on_demand_mandates").insert({
    cashfree_subscription_id: mandateId,
    user_id: user.id,
    cadence,
    period: plan.period,
    amount: plan.amount,
    trial_amount: plan.trialAmount,
  });
  if (mandateError) throw new Error(`on_demand_mandates: ${mandateError.message}`);

  logPayment(FN, "creating_mandate", { userId: user.id, subscriptionId: mandateId, cadence, period: plan.period });
  const setup = await phonepeCall<{ orderId?: string; state?: string; intentUrl?: string }>(
    phonepe,
    "POST",
    "/subscriptions/v2/setup",
    setupRequest({
      mandateId,
      firstAmount: plan.trialAmount,
      periodAmount: plan.amount,
      upiApp,
      nowMs: Date.now(),
    }),
  );
  if (!setup.ok || !setup.payload?.intentUrl) {
    logPayment(FN, "setup_refused", {
      userId: user.id,
      subscriptionId: mandateId,
      status: setup.status,
      error: setup.error,
    }, "warn");
    await noteMandate(client, mandateId, { state: "failed" }, ["created"]);
    await noteFailureReason(client, mandateId, setupRefusedCode(setup.status, setup.error));
    return {
      status: 502,
      body: { error: "PhonePe could not start the checkout", code: `phonepe_error_${setup.status}`, gateway: "phonepe" },
    };
  }

  await noteMandate(client, mandateId, { opened_via: "create-subscription" });
  await markProfilePendingMandate(client, user.id, mandateId, user.phone);
  logPayment(FN, "mandate_created", { userId: user.id, subscriptionId: mandateId, state: setup.payload.state ?? null });
  return {
    status: 200,
    body: {
      gateway: "phonepe",
      subscription_id: mandateId,
      intent_url: setup.payload.intentUrl,
      upi_app: upiApp,
      environment: phonepe.environment,
      authorization_amount: plan.trialAmount,
      recurring_amount: plan.amount,
      period: plan.period,
      scheme: "on_demand",
    },
  };
}

/**
 * Whether the user's last pending PhonePe mandate was paid while they were away: reads PhonePe and
 * records it. False for any other mandate, or one too old to matter.
 */
export async function pendingPhonePeMandatePaid(
  client: SupabaseClient,
  config: ResolvedAppConfig,
  phonepe: PhonePeConfig,
  user: CheckoutUser,
  lastMandate: string,
): Promise<boolean> {
  const created = phonepeMandateCreatedAt(lastMandate);
  if (!created || Date.now() - created.getTime() > RECENT_MANDATE_MS) return false;
  const outcome = await processPhonePeSetup(client, config, phonepe, {
    userId: user.id,
    phone: user.phone,
    mandateId: lastMandate,
    timeoutMs: WAITING_TIMEOUT_MS,
  });
  return outcome.state === "paid";
}

/** Whether the profile gives access now (read again after a payment may have been recorded). */
export async function hasLiveAccess(client: SupabaseClient, userId: string): Promise<boolean> {
  const { data, error } = await client
    .from("profiles")
    .select("subscription_status, subscription_ends_at")
    .eq("id", userId)
    .maybeSingle<{ subscription_status: string | null; subscription_ends_at: string | null }>();
  if (error) throw new Error(`profiles: ${error.message}`);
  return isProfileAccessActive(data?.subscription_status, data?.subscription_ends_at);
}
