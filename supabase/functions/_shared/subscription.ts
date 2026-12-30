import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import type { ResolvedAppConfig } from "./app_config.ts";
import {
  accessEndsAt,
  findOnDemandMandate,
  isDebitPaymentId,
  type OnDemandMandate,
  type Period,
} from "./on_demand.ts";

export type PlanType = "trial" | "monthly";
export type PaymentStatus = "pending" | "success" | "failed";
export type ProfileSubscriptionStatus =
  | "none"
  | "pending"
  | "trial"
  | "active"
  | "cancelled"
  | "expired";

export interface ProfileRow {
  id: string;
  phone: string | null;
  subscription_status: ProfileSubscriptionStatus;
  subscription_ends_at: string | null;
  cashfree_subscription_id: string | null;
}

export interface RecordPaymentInput {
  userId: string;
  phone: string | null;
  paymentId: string;
  cashfreeSubscriptionId: string;
  amount: number;
  planType: PlanType;
  status: PaymentStatus;
  paidAt?: string | null;
  /**
   * False for a failed debit on a mandate that is not the one on the profile: the row is kept,
   * but the user may be paying on another mandate and must not be set to expired.
   * Otherwise a failed debit expires the profile, but never before the time already paid for on a
   * PERIODIC mandate has run out.
   */
  expireProfileOnFailure?: boolean;
  /**
   * False for a payment recorded late, after the user has paid on another mandate: the row is
   * kept, but the profile stays on the mandate that gives the access. Default true.
   */
  moveProfileOnSuccess?: boolean;
  /**
   * The on-demand mandate the payment is on (null: PERIODIC), when the caller has read it already.
   * Left out, a successful payment looks it up. Decides what a paid period is (a month or a week)
   * and whether access gets the on-demand buffer.
   */
  mandate?: OnDemandMandate | null;
}

const TRIAL_MS = 24 * 60 * 60 * 1000;

export function trialEndsAt(from = Date.now()): string {
  return new Date(from + TRIAL_MS).toISOString();
}

export function monthlyEndsAt(from = Date.now()): string {
  const date = new Date(from);
  date.setMonth(date.getMonth() + 1);
  return date.toISOString();
}

const WEEK_MS = 7 * 24 * 60 * 60 * 1000;

export function weeklyEndsAt(from = Date.now()): string {
  return new Date(from + WEEK_MS).toISOString();
}

/**
 * The end of what a payment buys: 24 h for the trial, else one period of its mandate. PERIODIC
 * mandates are always monthly. plan_type stays 'monthly' for a paid week too (CashAlert's D-65):
 * it means "a paid period", and reports split weeks from months through on_demand_mandates.
 */
export function planEndsAt(planType: PlanType, from = Date.now(), period: Period = "month"): string {
  if (planType === "trial") return trialEndsAt(from);
  return period === "week" ? weeklyEndsAt(from) : monthlyEndsAt(from);
}

export function profileStatusForPlan(
  planType: PlanType,
  paymentStatus: PaymentStatus,
): ProfileSubscriptionStatus {
  if (paymentStatus !== "success") {
    return "expired";
  }
  return planType === "trial" ? "trial" : "active";
}

export function isProfileAccessActive(
  status: string | null | undefined,
  endsAt: string | null | undefined,
): boolean {
  if (
    status !== "trial" &&
    status !== "active" &&
    status !== "cancelled"
  ) {
    return false;
  }
  if (!endsAt) {
    return status === "trial" || status === "active";
  }
  return new Date(endsAt) > new Date();
}

const CANCELLATION_STATUSES = new Set([
  "CANCELLED",
  "CUSTOMER_CANCELLED",
  "CUSTOMER_PAUSED",
]);

const EXPIRED_STATUSES = new Set([
  "EXPIRED",
  "COMPLETED",
  "LINK_EXPIRED",
]);

export function isCancellationStatus(status: string | undefined): boolean {
  return CANCELLATION_STATUSES.has(status?.toUpperCase() ?? "");
}

export function isExpiredStatus(status: string | undefined): boolean {
  return EXPIRED_STATUSES.has(status?.toUpperCase() ?? "");
}

export async function markSubscriptionCancelled(
  client: SupabaseClient,
  userId: string,
): Promise<void> {
  const { data: profile } = await client
    .from("profiles")
    .select("subscription_ends_at")
    .eq("id", userId)
    .maybeSingle();

  const endsAt = profile?.subscription_ends_at;
  const stillValid = endsAt ? new Date(endsAt) > new Date() : false;

  const { error } = await client
    .from("profiles")
    .update({
      subscription_status: stillValid ? "cancelled" : "expired",
    })
    .eq("id", userId);
  if (error) throw error;
}

export async function markSubscriptionExpired(
  client: SupabaseClient,
  userId: string,
): Promise<void> {
  const { error } = await client
    .from("profiles")
    .update({ subscription_status: "expired" })
    .eq("id", userId);
  if (error) throw error;
}

export function resolvePlanType(
  paymentType: string | undefined,
  amount: number,
  config: ResolvedAppConfig,
): PlanType {
  const normalized = paymentType?.toUpperCase() ?? "";
  if (normalized === "AUTH" || amount <= config.cashfreeTrialAmount) {
    return "trial";
  }
  return "monthly";
}

/**
 * What a payment on an on-demand mandate is recorded as, by whichever path sees it first (the
 * webhook, verify or on-demand-debits). One of our debits or retries (<mandate>_d<n>[_r<n>]) is a
 * paid period at what Cashfree took, else the mandate's own price; a ladder try of ₹1 is still a
 * period, never a trial. Anything else on the mandate is its authorisation, the trial, at what was
 * taken, else the trial amount.
 */
export function onDemandCharge(
  mandate: OnDemandMandate,
  paymentId: string | null | undefined,
  paymentType: string | undefined,
  charged: number | null,
  config: ResolvedAppConfig,
): { planType: PlanType; amount: number } {
  const taken = charged !== null && Number.isFinite(charged) && charged > 0 ? charged : null;
  if (isDebitPaymentId(paymentId)) {
    return { planType: "monthly", amount: taken ?? mandate.amount };
  }
  const planType = resolvePlanType(paymentType, taken ?? mandate.amount, config);
  return {
    planType,
    amount: taken ?? (planType === "trial" ? config.cashfreeTrialAmount : mandate.amount),
  };
}

export function resolvePaymentId(
  payload: Record<string, unknown>,
  cashfreeSubscriptionId: string,
  eventType: string,
): string {
  const candidates = [
    payload.payment_id,
    payload.cf_payment_id,
    payload.cf_paymentId,
    payload.paymentId,
  ];
  for (const candidate of candidates) {
    if (typeof candidate === "string" && candidate.trim()) {
      return candidate.trim();
    }
  }
  return `${cashfreeSubscriptionId}:${eventType}:${Date.now()}`;
}

export async function findProfileByCashfreeSubscription(
  client: SupabaseClient,
  cashfreeSubscriptionId: string,
): Promise<ProfileRow | null> {
  const { data } = await client
    .from("profiles")
    .select("id, phone, subscription_status, subscription_ends_at, cashfree_subscription_id")
    .eq("cashfree_subscription_id", cashfreeSubscriptionId)
    .maybeSingle();
  return data as ProfileRow | null;
}

/**
 * The user a mandate belongs to, from the payment log. Used when the profile no longer points at
 * the mandate: a user who taps Try Now again gets a new id on the profile, while the old mandate
 * can still be debited.
 */
export async function findUserByLedgerSubscription(
  client: SupabaseClient,
  cashfreeSubscriptionId: string,
): Promise<string | null> {
  const { data } = await client
    .from("subscription_payments")
    .select("user_id")
    .eq("cashfree_subscription_id", cashfreeSubscriptionId)
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  return (data?.user_id as string | undefined) ?? null;
}

/**
 * Whether [subscriptionId] belongs to [userId], before anything is recorded under them (verify
 * takes the id from the request body). Yes when it is the mandate on their profile, Cashfree's tag
 * (subscription_tags.user_id, set at checkout) names them, it is their on-demand mandate, or it is
 * already in their payment log. Anything else is someone else's, or unknown: refused.
 */
export async function isCallersMandate(
  client: SupabaseClient,
  userId: string,
  subscriptionId: string,
  known: { profileMandateId?: string | null; tagUserId?: string | null },
): Promise<boolean> {
  if (known.profileMandateId && known.profileMandateId === subscriptionId) return true;
  if (known.tagUserId && known.tagUserId === userId) return true;
  const { data: onDemand } = await client
    .from("on_demand_mandates")
    .select("user_id")
    .eq("cashfree_subscription_id", subscriptionId)
    .maybeSingle();
  if ((onDemand as { user_id?: string } | null)?.user_id === userId) return true;
  return (await findUserByLedgerSubscription(client, subscriptionId)) === userId;
}

export async function recordSubscriptionPayment(
  client: SupabaseClient,
  input: RecordPaymentInput,
): Promise<{ inserted: boolean; planEndsAt: string }> {
  const paidAt = input.paidAt ?? new Date().toISOString();
  // On an on-demand mandate a paid period is the mandate's (a month or a week), and our debit comes
  // after the period ends (hours later in NPCI's peak hours), so access runs ACCESS_GRACE_MS past
  // it; the ledger keeps the period itself, which on-demand-debits times the next debit by. Asked
  // before anything is written: a failed read throws and the caller retries. PERIODIC mandates
  // (null) are recorded exactly as before.
  const mandate = input.mandate !== undefined
    ? input.mandate
    : input.status === "success"
    ? await findOnDemandMandate(client, input.cashfreeSubscriptionId)
    : null;
  const planEndsAtValue = planEndsAt(input.planType, Date.parse(paidAt), mandate?.period ?? "month");

  const { error: insertError } = await client
    .from("subscription_payments")
    .insert({
      user_id: input.userId,
      phone: input.phone,
      payment_id: input.paymentId,
      cashfree_subscription_id: input.cashfreeSubscriptionId,
      payment_method: "upi",
      amount: input.amount,
      plan_type: input.planType,
      status: input.status,
      paid_at: input.status === "success" ? paidAt : null,
      plan_ends_at: input.status === "success" ? planEndsAtValue : null,
    });

  if (insertError) {
    if (insertError.code === "23505") {
      return { inserted: false, planEndsAt: planEndsAtValue };
    }
    throw insertError;
  }

  if (input.status === "success" && input.moveProfileOnSuccess === false) {
    return { inserted: true, planEndsAt: planEndsAtValue };
  }
  if (input.status === "success") {
    await client
      .from("profiles")
      .update({
        subscription_status: profileStatusForPlan(input.planType, input.status),
        subscription_ends_at: accessEndsAt(planEndsAtValue, mandate !== null),
        cashfree_subscription_id: input.cashfreeSubscriptionId,
      })
      .eq("id", input.userId);
  } else if (input.planType === "monthly" && input.expireProfileOnFailure !== false) {
    const expire = client
      .from("profiles")
      .update({
        subscription_status: "expired",
      })
      .eq("id", input.userId);
    // Cashfree tries (and fails) a PERIODIC mandate's next charge while the time already paid for is
    // still running, often minutes after the trial. The user keeps that time; the date ends it. One
    // statement, so a payment recorded meanwhile is not overwritten. An on-demand debit comes after
    // the paid period: what is left then is only the ACCESS_GRACE_MS buffer, and it ends here.
    if (mandate === null) {
      const now = new Date().toISOString();
      await expire.or(`subscription_ends_at.is.null,subscription_ends_at.lte."${now}"`);
    } else {
      await expire;
    }
  }

  return { inserted: true, planEndsAt: planEndsAtValue };
}

/** The profile row is made by a database trigger at sign-up; the upsert covers a missing one. */
export async function markProfilePendingMandate(
  client: SupabaseClient,
  userId: string,
  cashfreeSubscriptionId: string,
  phone: string | null = null,
): Promise<void> {
  const { data: existing } = await client
    .from("profiles")
    .select("id")
    .eq("id", userId)
    .maybeSingle();

  if (existing?.id) {
    const { error } = await client
      .from("profiles")
      .update({
        subscription_status: "pending",
        cashfree_subscription_id: cashfreeSubscriptionId,
      })
      .eq("id", userId);
    if (error) throw error;
    return;
  }

  const { error } = await client
    .from("profiles")
    .insert({
      id: userId,
      phone,
      subscription_status: "pending",
      cashfree_subscription_id: cashfreeSubscriptionId,
    });
  if (error) throw error;
}
