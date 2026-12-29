// Checks a mandate the user just approved, on either gateway (docs/PHONEPE_PLAN.md). Ported from
// CashAlert (../cash_alert, verify-subscription): carry its fixes across.
//
// Cashfree mandates go on to verify-cashfree-subscription, unchanged. A PhonePe mandate must be the
// caller's own (its subscription_mandates row, written before PhonePe was ever asked): any other id
// gets 404. It is read here (_shared/gateway/phonepe_flow.ts) and answered in the same shape, so
// the app reads both alike:
//   { subscription_id, status, cashfree_status, authorization_status, mandate_success, is_active, gateway }
//
// Body: { subscription_id? } (else the profile's mandate). Needs the user's login.

import { createServiceClient, getConfigValue, loadConfigMap, resolveAppConfig } from "../_shared/app_config.ts";
import { forwardToFunction } from "../_shared/gateway/forward.ts";
import { loadPhonePeConfig } from "../_shared/gateway/phonepe.ts";
import {
  claimMandateCheck,
  mandateUserId,
  processPhonePeSetup,
  recordedSetupOutcome,
  type SetupOutcome,
  verifyWords,
  WAITING_TIMEOUT_MS,
} from "../_shared/gateway/phonepe_flow.ts";
import { gatewayOf } from "../_shared/gateway/types.ts";
import { logPayment, logPaymentError } from "../_shared/logger.ts";
import { isProfileAccessActive } from "../_shared/subscription.ts";
import { authenticatedUser } from "../_shared/user_auth.ts";

const FN = "verify-subscription";
/** PhonePe is asked about one mandate at most this often (app_config phonepe_verify_min_seconds). */
const DEFAULT_MIN_SECONDS = 10;
const MAX_MIN_SECONDS = 300;

interface ProfileRow {
  phone: string | null;
  subscription_status: string | null;
  subscription_ends_at: string | null;
  cashfree_subscription_id: string | null;
}

function minSeconds(value: string): number {
  const seconds = Number(value);
  return value !== "" && Number.isInteger(seconds) && seconds >= 0 && seconds <= MAX_MIN_SECONDS
    ? seconds
    : DEFAULT_MIN_SECONDS;
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return jsonResponse({ error: "Method not allowed" }, 405);

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) return jsonResponse({ error: "Missing authorization header" }, 401);
    const user = await authenticatedUser(req);
    if (!user) {
      logPayment(FN, "unauthorized", {}, "warn");
      return jsonResponse({ error: "Unauthorized" }, 401);
    }

    const parsed: unknown = await req.json().catch(() => null);
    const body = parsed && typeof parsed === "object" ? parsed as Record<string, unknown> : {};
    const client = createServiceClient();
    const { data: profile, error: profileError } = await client
      .from("profiles")
      .select("phone, subscription_status, subscription_ends_at, cashfree_subscription_id")
      .eq("id", user.id)
      .maybeSingle<ProfileRow>();
    if (profileError) throw new Error(`profiles: ${profileError.message}`);

    const asked = typeof body.subscription_id === "string" ? body.subscription_id.trim() : "";
    const subscriptionId = asked || profile?.cashfree_subscription_id || null;
    if (!subscriptionId) return jsonResponse({ error: "No subscription to verify" }, 404);

    if (gatewayOf(subscriptionId) === "cashfree") {
      const forwarded = await forwardToFunction("verify-cashfree-subscription", authHeader, {
        subscription_id: subscriptionId,
      });
      return jsonResponse(forwarded.body, forwarded.status);
    }

    if (await mandateUserId(client, subscriptionId) !== user.id) {
      logPayment(FN, "not_owner", { userId: user.id, subscriptionId }, "warn");
      return jsonResponse({ error: "No subscription to verify" }, 404);
    }

    const map = await loadConfigMap(client);
    const phonepe = loadPhonePeConfig(map);
    // Already recorded (the webhook usually is first): answer without asking PhonePe. Else ask
    // PhonePe at most once per interval per mandate, however often the app polls.
    const recorded = await recordedSetupOutcome(client, subscriptionId);
    let outcome: SetupOutcome = { state: recorded ?? "pending", phonepeState: null, recorded: false };
    let source: "recorded" | "phonepe" | "throttled" = recorded ? "recorded" : "throttled";
    if (!recorded) {
      if (!phonepe) return jsonResponse({ error: "PhonePe is not configured", gateway: "phonepe" }, 503);
      if (await claimMandateCheck(client, subscriptionId, minSeconds(getConfigValue(map, "phonepe_verify_min_seconds")))) {
        outcome = await processPhonePeSetup(client, resolveAppConfig(map), phonepe, {
          userId: user.id,
          phone: profile?.phone ?? user.phone ?? null,
          mandateId: subscriptionId,
          timeoutMs: WAITING_TIMEOUT_MS,
        });
        source = "phonepe";
      }
    }

    const { data: refreshed } = await client
      .from("profiles")
      .select("subscription_status, subscription_ends_at")
      .eq("id", user.id)
      .maybeSingle<Pick<ProfileRow, "subscription_status" | "subscription_ends_at">>();
    const mandateSuccess = outcome.state === "paid";
    const words = verifyWords(outcome);
    logPayment(FN, "verified", {
      userId: user.id,
      subscriptionId,
      state: outcome.state,
      source,
      phonepeState: outcome.phonepeState,
    });

    return jsonResponse({
      subscription_id: subscriptionId,
      status: refreshed?.subscription_status ?? (mandateSuccess ? "trial" : "pending"),
      cashfree_status: words.cashfreeStatus,
      authorization_status: words.authorizationStatus,
      mandate_success: mandateSuccess,
      is_active: isProfileAccessActive(refreshed?.subscription_status, refreshed?.subscription_ends_at) ||
        mandateSuccess,
      gateway: "phonepe",
    });
  } catch (error) {
    logPaymentError(FN, "failed", error);
    return jsonResponse({ error: "The subscription could not be checked", code: "server_error" }, 500);
  }
});
