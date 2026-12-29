// Opens a subscription mandate on the gateway the backend picks (docs/PHONEPE_PLAN.md). Ported from
// CashAlert (../cash_alert, create-subscription): carry its fixes across.
//
// For apps that can open both a Cashfree and a PhonePe mandate (they send gateways: ["cashfree",
// "phonepe"], and call this only while app_config.gateway_checkout_enabled is true). The gateway
// comes from app_config (_shared/gateway/select.ts): phonepe_test_phones always get PhonePe;
// phonepe_percent of the accounts made after new_scheme_users_since get it too; everyone else gets
// Cashfree. An app that sends no gateways list always gets Cashfree.
//
//   Cashfree: the request goes on to create-cashfree-subscription, unchanged; its answer comes back
//             as it is, plus gateway: "cashfree" (the app opens the Cashfree SDK as today).
//   PhonePe:  the same checks, price and trial here, then PhonePe's setup
//             (_shared/gateway/phonepe_flow.ts); the answer carries gateway: "phonepe" and
//             intent_url, which the app opens in the chosen UPI app (upi_app, an Android package).
//
// The plan is the one the user was shown, on either gateway: shown_period and shown_amount must be
// the server's plan (else 409 plan_changed and the app redraws the paywall from my_plan). An app
// that sends none showed the monthly price of cashfree_recurring_amount, so that is what is opened.
//
// Body: { gateways?, upi_app?, install_source?, shown_period?, shown_amount?, language? }. Needs the
// user's login.

import {
  createServiceClient,
  getConfigValue,
  loadAppConfigWithMap,
  loadSourcePeriod,
} from "../_shared/app_config.ts";
import { forwardToFunction } from "../_shared/gateway/forward.ts";
import { loadPhonePeConfig } from "../_shared/gateway/phonepe.ts";
import {
  type CheckoutPlan,
  hasLiveAccess,
  pendingPhonePeMandatePaid,
  phonepeCheckout,
  RECENT_MANDATE_MS,
  WAITING_TIMEOUT_MS,
} from "../_shared/gateway/phonepe_flow.ts";
import { chooseGateway, parsePhonePePercent } from "../_shared/gateway/select.ts";
import { gatewayOf } from "../_shared/gateway/types.ts";
import { logPayment, logPaymentError } from "../_shared/logger.ts";
import { parseTestPhones } from "../_shared/on_demand.ts";
import { matchesShownPlan, resolveUserPlan } from "../_shared/plan_scheme.ts";
import { isProfileAccessActive } from "../_shared/subscription.ts";
import { authenticatedUser } from "../_shared/user_auth.ts";

const FN = "create-subscription";

type Client = ReturnType<typeof createServiceClient>;

interface ProfileRow {
  phone: string | null;
  subscription_status: string | null;
  subscription_ends_at: string | null;
  cashfree_subscription_id: string | null;
  created_at: string | null;
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}

function alreadyActive(userId: string): Response {
  logPayment(FN, "subscription_already_active", { userId }, "warn");
  return jsonResponse({ error: "Subscription already active" }, 409);
}

/** Whether a mandate of ours was opened in the last 48 h, from the time at the end of its id. */
function isRecentMandate(mandateId: string): boolean {
  const openedAt = Number(/_(\d{13})$/.exec(mandateId)?.[1] ?? NaN);
  return Number.isFinite(openedAt) && Date.now() - openedAt <= RECENT_MANDATE_MS;
}

/**
 * Counts a forwarded Cashfree checkout in the registry, so both gateways' rates are measured from
 * the same step. Never fails the checkout.
 */
async function noteCashfreeCheckout(client: Client, userId: string, mandateId: unknown): Promise<void> {
  if (typeof mandateId !== "string" || !mandateId) return;
  const { error } = await client.from("subscription_mandates").upsert({
    subscription_id: mandateId,
    gateway: "cashfree",
    user_id: userId,
    opened_via: FN,
  }, { onConflict: "subscription_id" });
  if (error) logPaymentError(FN, "mandate_note_failed", error, { subscriptionId: mandateId });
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
    const installSource = typeof body.install_source === "string" ? body.install_source : null;

    const client = createServiceClient();
    const { config, map } = await loadAppConfigWithMap(client, installSource);
    // The store-review number's code is no secret (see create-cashfree-subscription).
    if (config.isLoginTestPhone(user.phone)) {
      logPayment(FN, "test_account_refused", { userId: user.id }, "warn");
      return jsonResponse({ error: "Not available for this account", code: "test_account" }, 403);
    }

    const { data: profile, error: profileError } = await client
      .from("profiles")
      .select("phone, subscription_status, subscription_ends_at, cashfree_subscription_id, created_at")
      .eq("id", user.id)
      .maybeSingle<ProfileRow>();
    if (profileError) throw new Error(`profiles: ${profileError.message}`);
    if (isProfileAccessActive(profile?.subscription_status, profile?.subscription_ends_at)) return alreadyActive(user.id);

    const phone = profile?.phone ?? user.phone ?? null;
    const createdAt = profile?.created_at ?? user.created_at ?? null;
    const phonepe = loadPhonePeConfig(map);
    const { gateway, reason } = chooseGateway({
      appGateways: body.gateways,
      phonepeConfigured: phonepe !== null,
      phonepeTakesRealMoney: phonepe?.environment === "production",
      phone,
      userId: user.id,
      testPhones: parseTestPhones(getConfigValue(map, "phonepe_test_phones")),
      percent: parsePhonePePercent(getConfigValue(map, "phonepe_percent")),
      accountCreatedAt: createdAt,
      newUsersSince: getConfigValue(map, "new_scheme_users_since"),
    });
    logPayment(FN, "gateway_chosen", { userId: user.id, gateway, reason });

    // The last checkout may have been paid while the user was away and nothing has recorded it yet.
    // Asked before another mandate is opened, whichever gateway this one goes to: otherwise the
    // user would approve, and pay, twice.
    const lastMandate = profile?.subscription_status === "pending" ? profile.cashfree_subscription_id : null;
    if (lastMandate && isRecentMandate(lastMandate)) {
      if (gatewayOf(lastMandate) === "phonepe") {
        if (phonepe && await pendingPhonePeMandatePaid(client, config, phonepe, { id: user.id, phone }, lastMandate)) {
          return alreadyActive(user.id);
        }
      } else if (gateway === "phonepe") {
        await forwardToFunction(
          "verify-cashfree-subscription",
          authHeader,
          { subscription_id: lastMandate },
          WAITING_TIMEOUT_MS,
        );
        if (await hasLiveAccess(client, user.id)) return alreadyActive(user.id);
      }
    }

    if (gateway === "cashfree" || !phonepe) {
      const forwarded = await forwardToFunction("create-cashfree-subscription", authHeader, body);
      if (forwarded.status === 200) await noteCashfreeCheckout(client, user.id, forwarded.body.subscription_id);
      return jsonResponse(forwarded.body, forwarded.status);
    }

    // As create-cashfree-subscription decides it: what was shown, or today's monthly price.
    let plan: CheckoutPlan = {
      period: "month",
      amount: config.cashfreeRecurringAmount,
      trialAmount: config.cashfreeTrialAmount,
    };
    if (body.shown_period !== undefined && body.shown_period !== null) {
      const offered = resolveUserPlan({
        config: (key) => getConfigValue(map, key),
        sourcePeriod: await loadSourcePeriod(client, installSource),
        createdAt,
        phone,
        userId: user.id,
      });
      if (!matchesShownPlan(offered, body.shown_period, body.shown_amount)) {
        logPayment(FN, "plan_changed", { userId: user.id, scheme: offered.scheme, serverPeriod: offered.period }, "warn");
        return jsonResponse({ error: "plan_changed", gateway }, 409);
      }
      plan = { period: offered.period, amount: offered.recurring_amount, trialAmount: offered.trial_amount };
    }

    const result = await phonepeCheckout(client, phonepe, { id: user.id, phone }, plan, {
      upiApp: body.upi_app,
      testPhones: parseTestPhones(getConfigValue(map, "on_demand_test_phones")),
    });
    return jsonResponse(result.body, result.status);
  } catch (error) {
    logPaymentError(FN, "failed", error);
    return jsonResponse({ error: "The checkout could not be started", code: "server_error" }, 500);
  }
});
