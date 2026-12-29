import {
  createServiceClient,
  getConfigValue,
  loadAppConfigWithMap,
  loadSourcePeriod,
  type ResolvedAppConfig,
} from "../_shared/app_config.ts";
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
import { checkoutCadence, onDemandPlanDetails, parseTestPhones } from "../_shared/on_demand.ts";
import { matchesShownPlan, planNameFor, resolveUserPlan, type UserPlan } from "../_shared/plan_scheme.ts";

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
  created_at: string | null;
}

/** The app's language, only for logs and the mandate's tags: short letters, digits, - and _. */
function cleanLanguage(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const trimmed = value.trim().toLowerCase();
  return /^[a-z0-9_-]{1,16}$/.test(trimmed) ? trimmed : null;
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
    const { config, map } = await loadAppConfigWithMap(serviceClient, installSource);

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
      .select("phone, subscription_status, subscription_ends_at, created_at")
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

    // An app version older than the plan switch sends no shown_period: it showed today's monthly
    // price, so it gets today's PERIODIC mandate, whoever the user is (the guard in the plan, §3).
    // A newer app must have shown exactly the server's plan (period and price), legacy or
    // on-demand: otherwise nothing is created and the app redraws the paywall from my_plan.
    const shownPeriod = requestBody?.shown_period;
    if (shownPeriod !== undefined && shownPeriod !== null) {
      const plan = resolveUserPlan({
        config: (key) => getConfigValue(map, key),
        sourcePeriod: await loadSourcePeriod(serviceClient, installSource),
        createdAt: profile?.created_at ?? user.created_at ?? null,
        phone: profile?.phone ?? user.phone ?? null,
        userId: user.id,
      });
      logPayment(FN, "plan_resolved", {
        userId: user.id,
        scheme: plan.scheme,
        period: plan.period,
        recurringAmount: plan.recurring_amount,
      });
      if (!matchesShownPlan(plan, shownPeriod, requestBody?.shown_amount)) {
        logPayment(FN, "plan_changed", {
          userId: user.id,
          scheme: plan.scheme,
          shownPeriod: typeof shownPeriod === "string" ? shownPeriod.slice(0, 8) : typeof shownPeriod,
          serverPeriod: plan.period,
        }, "warn");
        return jsonResponse({ error: "plan_changed" }, 409);
      }
      if (plan.scheme === "on_demand") {
        return await createOnDemandMandate({
          serviceClient,
          config,
          plan,
          planName: planNameFor((key) => getConfigValue(map, key), plan.period, config.appName),
          testPhones: parseTestPhones(getConfigValue(map, "on_demand_test_phones")),
          userId: user.id,
          email: user.email,
          profilePhone: profile?.phone ?? null,
          authPhone: user.phone ?? null,
          language: cleanLanguage(requestBody?.language),
        });
      }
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

interface OnDemandCheckout {
  serviceClient: ReturnType<typeof createServiceClient>;
  config: ResolvedAppConfig;
  plan: UserPlan;
  planName: string;
  testPhones: string[];
  userId: string;
  email: string | undefined;
  profilePhone: string | null;
  authPhone: string | null;
  language: string | null;
}

/**
 * An ON_DEMAND mandate (Clean Wire's checkout, made period-aware): the inline plan is capped at
 * the period's price, which every debit asks for; there is no first charge time, since
 * on-demand-debits sends each notice and debit itself. The mandate's period and price are written
 * to on_demand_mandates before Cashfree is asked, so a mandate the job does not know can never
 * exist, and they are never re-read from settings afterwards. Never cashfree_plan_id: that
 * dashboard plan is PERIODIC.
 */
async function createOnDemandMandate(input: OnDemandCheckout): Promise<Response> {
  const { serviceClient, config, plan, userId } = input;
  const phone = normalizeIndianPhone(input.profilePhone ?? input.authPhone);
  const customerEmail = input.email?.trim() || fallbackCustomerEmail(config, phone);
  const subscriptionId = `ev_${userId.replace(/-/g, "").slice(0, 12)}_${Date.now()}`;
  // The phone checkout writes to a profile it has to create is this same one, so the job, which
  // reads the profile, sees the same test phone.
  const cadence = checkoutCadence(input.profilePhone ?? input.authPhone, input.testPhones);
  const planDetails = onDemandPlanDetails({
    planName: input.planName,
    amount: plan.recurring_amount,
    period: plan.period,
  });

  const { error: markError } = await serviceClient
    .from("on_demand_mandates")
    .insert({
      cashfree_subscription_id: subscriptionId,
      user_id: userId,
      cadence,
      period: plan.period,
      amount: plan.recurring_amount,
      trial_amount: plan.trial_amount,
    });
  if (markError) throw new Error(`on_demand_mandates: ${markError.message}`);

  logPayment(FN, "creating_cashfree_subscription", {
    userId,
    subscriptionId,
    plan: "ON_DEMAND",
    onDemand: true,
    cadence,
    period: plan.period,
    recurringAmount: plan.recurring_amount,
    authorizationAmount: plan.trial_amount,
    language: input.language ?? "(none)",
  });

  const cashfree = await cashfreeRequest<CreateSubscriptionResponse>(
    config,
    "POST",
    "/subscriptions",
    {
      subscription_id: subscriptionId,
      customer_details: {
        customer_name: `${config.appName} User`,
        customer_email: customerEmail,
        customer_phone: phone,
      },
      plan_details: planDetails,
      authorization_details: {
        authorization_amount: plan.trial_amount,
        authorization_amount_refund: false,
        payment_methods: ["upi"],
      },
      subscription_tags: {
        user_id: userId,
        app: "evos",
        plan: "premium",
        plan_period: plan.period,
        ...(input.language ? { language: input.language } : {}),
      },
    },
    crypto.randomUUID(),
  );

  logPayment(FN, "cashfree_subscription_created", {
    userId,
    subscriptionId: cashfree.subscription_id,
    cashfreeStatus: cashfree.subscription_status ?? "unknown",
    hasSessionId: !!cashfree.subscription_session_id,
    onDemand: true,
  });

  await markProfilePendingMandate(
    serviceClient,
    userId,
    cashfree.subscription_id,
    input.profilePhone ?? input.authPhone ?? null,
  );

  logPayment(FN, "profile_marked_pending", { userId, subscriptionId: cashfree.subscription_id });

  return jsonResponse({
    subscription_id: cashfree.subscription_id,
    subscription_session_id: cashfree.subscription_session_id,
    environment: config.cashfreeEnvironment,
    authorization_amount: plan.trial_amount,
    recurring_amount: plan.recurring_amount,
    period: plan.period,
    scheme: plan.scheme,
  });
}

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
