import { createServiceClient, loadAppConfig } from "../_shared/app_config.ts";
import { authenticatedUser } from "../_shared/user_auth.ts";
import {
  buildPlanDetails,
  cashfreeRequest,
  fallbackCustomerEmail,
  normalizeIndianPhone,
} from "../_shared/cashfree.ts";
import {
  isProfileAccessActive,
  markProfilePendingMandate,
} from "../_shared/subscription.ts";
import { logPayment, logPaymentError } from "../_shared/logger.ts";

const FN = "create-cashfree-subscription";

interface CreateSubscriptionResponse {
  subscription_id: string;
  subscription_session_id: string;
  subscription_status?: string;
}

interface ProfileRow {
  phone: string | null;
  subscription_status: string | null;
  subscription_ends_at: string | null;
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function firstRecurringChargeTime(): string {
  return new Date(Date.now() + 24 * 60 * 60 * 1000).toISOString();
}

Deno.serve(async (req) => {
  logPayment(FN, "request_received", { method: req.method });

  if (req.method !== "POST") {
    logPayment(FN, "method_not_allowed", { method: req.method }, "warn");
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      logPayment(FN, "missing_auth_header", {}, "warn");
      return jsonResponse({ error: "Missing authorization header" }, 401);
    }

    // Checked here, not by Supabase Auth: a session from our own login (phone-login) is one
    // Supabase Auth has never heard of. A lookup that fails throws, and the catch answers 500,
    // because the app reads a 401 as "signed out".
    const user = await authenticatedUser(req);
    if (!user) {
      logPayment(FN, "unauthorized", {}, "warn");
      return jsonResponse({ error: "Unauthorized" }, 401);
    }

    logPayment(FN, "user_authenticated", { userId: user.id });

    // The install source selects a per-source plan/price (Phase B). It is only
    // a selector: the amount charged is still read from the table server-side,
    // never from the client. A missing/unknown source uses the global price.
    const requestBody = await req.json().catch(() => ({}));
    const installSource = typeof requestBody?.install_source === "string"
      ? requestBody.install_source
      : null;

    const serviceClient = createServiceClient();
    const config = await loadAppConfig(serviceClient, installSource);

    logPayment(FN, "config_loaded", {
      installSource: installSource?.trim().toLowerCase() || "(none)",
      environment: config.cashfreeEnvironment,
      trialAmount: config.cashfreeTrialAmount,
      recurringAmount: config.cashfreeRecurringAmount,
      planId: config.cashfreePlanId || "(inline)",
      hasAppId: !!config.cashfreeAppId,
    });

    // The store-review number signs in with a fixed code that is no secret. The app never shows
    // it the paywall; this stops anyone else who signs in as it from starting a mandate.
    if (config.isLoginTestPhone(user.phone)) {
      logPayment(FN, "test_account_refused", { userId: user.id }, "warn");
      return jsonResponse({ error: "Not available for this account", code: "test_account" }, 403);
    }

    const { data: profile } = await serviceClient
      .from("profiles")
      .select("phone, subscription_status, subscription_ends_at")
      .eq("id", user.id)
      .maybeSingle<ProfileRow>();

    logPayment(FN, "profile_loaded", {
      userId: user.id,
      subscriptionStatus: profile?.subscription_status ?? "none",
      hasPhone: !!(profile?.phone ?? user.phone),
    });

    if (isProfileAccessActive(profile?.subscription_status, profile?.subscription_ends_at)) {
      logPayment(FN, "subscription_already_active", {
        userId: user.id,
        status: profile?.subscription_status,
      }, "warn");
      return jsonResponse({ error: "Subscription already active" }, 409);
    }

    const phone = normalizeIndianPhone(profile?.phone ?? user.phone);
    const customerName = `${config.appName} User`;
    const customerEmail = user.email?.trim() || fallbackCustomerEmail(config, phone);

    const subscriptionId = `ev_${user.id.replace(/-/g, "").slice(0, 12)}_${Date.now()}`;
    const planDetails = buildPlanDetails(config);

    logPayment(FN, "creating_cashfree_subscription", {
      userId: user.id,
      subscriptionId,
      phoneLast4: phone.slice(-4),
      planDetails,
      authorizationAmount: config.cashfreeTrialAmount,
      firstChargeTime: firstRecurringChargeTime(),
    });

    const cashfree = await cashfreeRequest<CreateSubscriptionResponse>(
      config,
      "POST",
      "/subscriptions",
      {
        subscription_id: subscriptionId,
        customer_details: {
          customer_name: customerName,
          customer_email: customerEmail,
          customer_phone: phone,
        },
        plan_details: planDetails,
        authorization_details: {
          authorization_amount: config.cashfreeTrialAmount,
          authorization_amount_refund: false,
          payment_methods: ["upi"],
        },
        subscription_first_charge_time: firstRecurringChargeTime(),
        subscription_tags: {
          user_id: user.id,
          app: "evos",
          plan: "premium",
        },
      },
      crypto.randomUUID(),
    );

    logPayment(FN, "cashfree_subscription_created", {
      userId: user.id,
      subscriptionId: cashfree.subscription_id,
      cashfreeStatus: cashfree.subscription_status ?? "unknown",
      hasSessionId: !!cashfree.subscription_session_id,
    });

    await markProfilePendingMandate(
      serviceClient,
      user.id,
      cashfree.subscription_id,
      profile?.phone ?? user.phone ?? null,
    );

    logPayment(FN, "profile_marked_pending", {
      userId: user.id,
      subscriptionId: cashfree.subscription_id,
    });

    return jsonResponse({
      subscription_id: cashfree.subscription_id,
      subscription_session_id: cashfree.subscription_session_id,
      environment: config.cashfreeEnvironment,
      authorization_amount: config.cashfreeTrialAmount,
      recurring_amount: config.cashfreeRecurringAmount,
    });
  } catch (error) {
    logPaymentError(FN, "failed", error);
    const message = (error as Error).message ?? "";
    return jsonResponse({ error: message, code: failureCode(message) }, 500);
  }
});

/**
 * A short, stable name for why the subscription could not be created. The app shows it under
 * its error message and sends it to analytics, so a failure can be told apart without the logs.
 * Never contains the phone number or a key.
 */
function failureCode(message: string): string {
  if (message.includes("Cashfree credentials missing")) return "cashfree_keys_missing";
  if (message.includes("customer_email_domain")) return "email_domain_missing";
  if (message.includes("valid Indian phone")) return "phone_not_indian";
  const status = /failed \((\d{3})\)/.exec(message)?.[1];
  // 401 and 403 from Cashfree: wrong id or secret, or keys from the other environment.
  if (status === "401" || status === "403") return "cashfree_auth_failed";
  if (status?.startsWith("4")) return `cashfree_rejected_${status}`;
  if (status) return `cashfree_error_${status}`;
  if (message.includes("app_config")) return "config_unreadable";
  return "server_error";
}
