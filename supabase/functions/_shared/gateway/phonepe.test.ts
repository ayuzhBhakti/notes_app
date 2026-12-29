// Run with: deno test --allow-env supabase/functions/_shared/gateway/
//
// PhonePe Autopay requests and answers, against PhonePe's API reference
// (developer.phonepe.com/payment-gateway/autopay/api-integration/api-reference/*). No network:
// fetch is replaced in every test that calls PhonePe.

import {
  cashfreeEquivalent,
  completedAt,
  debitOutcome,
  failureText,
  setupFailureCode,
  setupRefusedCode,
  isPhonePeMerchantId,
  isPhonePeWebhookAuthorised,
  isUpiAppPackage,
  loadPhonePeConfig,
  mandateOfSetupOrder,
  noticeOutcome,
  type PhonePeConfig,
  phonepeDebitGateway,
  phonepeMandateCreatedAt,
  phonepeMandateId,
  phonepeWebhookRoute,
  readPhonePeWebhook,
  resetPhonePeToken,
  setupRequest,
  subscriptionVerdict,
} from "./phonepe.ts";
import { debitPaymentId, noticeId } from "../on_demand.ts";
import { failureType, retryPaymentId } from "../debit_retry.ts";

function assertEquals(actual: unknown, expected: unknown, message = ""): void {
  const a = JSON.stringify(actual);
  const e = JSON.stringify(expected);
  if (a !== e) throw new Error(`${message} expected ${e}, got ${a}`);
}

const CONFIG: PhonePeConfig = {
  clientId: "CLIENT",
  clientSecret: "SECRET",
  clientVersion: "1",
  environment: "production",
  webhookUsername: "cashalert",
  webhookPassword: "webhook-pass",
  defaultUpiApp: "com.phonepe.app",
};

const API = "https://api.phonepe.com/apis/pg";
const TOKEN_URL = "https://api.phonepe.com/apis/identity-manager/v1/oauth/token";
const USER = "0f1e2d3c-4b5a-6978-8796-a5b4c3d2e1f0";

interface Sent {
  method: string;
  url: string;
  auth: string | null;
  body: unknown;
}

type Reply = { status: number; body?: unknown } | "network";

/** Replaces fetch: the token endpoint always answers (unless told otherwise); API calls get [replies] in order. */
async function withFetch(
  replies: Reply[],
  run: (sent: Sent[]) => Promise<void>,
  token: Reply = { status: 200, body: { access_token: "tok-1", expires_at: Math.floor(Date.now() / 1000) + 3600 } },
): Promise<void> {
  const original = globalThis.fetch;
  const sent: Sent[] = [];
  resetPhonePeToken();
  globalThis.fetch = ((input: string | URL | Request, init?: RequestInit) => {
    const url = String(input);
    const headers = new Headers(init?.headers);
    const raw = init?.body ? String(init.body) : null;
    sent.push({
      method: init?.method ?? "GET",
      url,
      auth: headers.get("Authorization"),
      body: raw === null ? null : url === TOKEN_URL ? Object.fromEntries(new URLSearchParams(raw)) : JSON.parse(raw),
    });
    const reply = url === TOKEN_URL ? token : replies.shift();
    if (!reply || reply === "network") return Promise.reject(new TypeError("network down"));
    return Promise.resolve(
      new Response(reply.body === undefined ? null : JSON.stringify(reply.body), { status: reply.status }),
    );
  }) as typeof fetch;
  try {
    await run(sent);
  } finally {
    globalThis.fetch = original;
    resetPhonePeToken();
  }
}

const apiCalls = (sent: Sent[]) => sent.filter((s) => s.url !== TOKEN_URL);

// --- config -----------------------------------------------------------------------------------

Deno.test("config: app_config first, then the edge secret; off without an id and a secret", () => {
  const env = (key: string) => ({ PHONEPE_CLIENT_SECRET: " from-env " } as Record<string, string>)[key];
  const config = loadPhonePeConfig({ phonepe_client_id: "ID", phonepe_environment: "PRODUCTION" }, env);
  assertEquals(
    [config?.clientId, config?.clientSecret, config?.clientVersion, config?.environment],
    ["ID", "from-env", "1", "production"],
  );
  assertEquals(config?.defaultUpiApp, "com.phonepe.app");
  assertEquals(loadPhonePeConfig({ phonepe_client_id: "ID" }, () => undefined), null);
  assertEquals(loadPhonePeConfig({}, () => undefined), null);
  assertEquals(
    loadPhonePeConfig({ phonepe_client_id: "a", phonepe_client_secret: "b", phonepe_environment: "anything" }, () => undefined)
      ?.environment,
    "sandbox",
  );
});

// --- ids --------------------------------------------------------------------------------------

Deno.test("ids: pp_ + 12 hex of the user id + epoch ms; every PhonePe order id is valid", () => {
  const id = phonepeMandateId(USER, 1764567890123);
  assertEquals(id, "pp_0f1e2d3c4b5a_1764567890123");
  assertEquals(phonepeMandateCreatedAt(id)?.toISOString(), "2025-12-01T05:44:50.123Z");
  assertEquals(phonepeMandateCreatedAt("ev_0f1e2d3c4b5a_1764567890123"), null);
  assertEquals(mandateOfSetupOrder(`${id}_s`), id);
  assertEquals(mandateOfSetupOrder(`${id}_d1_n1_20261202`), null);
  // The longest ids the debit job makes: retry 6 of cycle 999, notice try 6.
  const longest = noticeId(retryPaymentId(id, 999, 6), 5, "2026-12-31T00:00:00+05:30");
  for (const orderId of [`${id}_s`, noticeId(debitPaymentId(id, 1), 0, "2026-12-02"), longest]) {
    assertEquals(isPhonePeMerchantId(orderId), true, orderId);
  }
  assertEquals(longest.length <= 63, true);
});

Deno.test("UPI app: only an Android package name", () => {
  assertEquals(isUpiAppPackage("com.phonepe.app"), true);
  assertEquals(isUpiAppPackage("com.google.android.apps.nbu.paisa.user"), true);
  for (const bad of ["", "phonepe", "com..x", "1com.x", "com.x/evil", null, 42, "a.".repeat(60)]) {
    assertEquals(isUpiAppPackage(bad), false, String(bad));
  }
});

// --- setup ------------------------------------------------------------------------------------

Deno.test("setup: ₹3 now, a VARIABLE ON_DEMAND mandate capped at the monthly price, UPI intent", () => {
  const body = setupRequest({
    mandateId: "pp_0f1e2d3c4b5a_1764567890123",
    firstAmount: 3,
    periodAmount: 499,
    upiApp: "com.phonepe.app",
    nowMs: 1_000_000,
  });
  assertEquals(body, {
    merchantOrderId: "pp_0f1e2d3c4b5a_1764567890123_s",
    amount: 300,
    expireAt: 1_000_000 + 14 * 60 * 1000,
    paymentFlow: {
      type: "SUBSCRIPTION_SETUP",
      merchantSubscriptionId: "pp_0f1e2d3c4b5a_1764567890123",
      authWorkflowType: "TRANSACTION",
      amountType: "VARIABLE",
      maxAmount: 49900,
      frequency: "ON_DEMAND",
      paymentMode: { type: "UPI_INTENT", targetApp: "com.phonepe.app" },
    },
    deviceContext: { deviceOS: "ANDROID" },
  });
});

Deno.test("setup: the most a debit may take is exactly the price shown, never more (BhaktiLok's ₹799 bug)", () => {
  for (const price of [299, 499, 1]) {
    const body = setupRequest({ mandateId: "pp_a_1764567890123", firstAmount: price, periodAmount: price, upiApp: "x.y", nowMs: 0 });
    assertEquals([body.amount, body.paymentFlow.maxAmount], [price * 100, price * 100]);
  }
});

// --- reading PhonePe's answers ------------------------------------------------------------------

Deno.test("subscription state: ACTIVE goes; ended states end; anything else waits", () => {
  assertEquals(subscriptionVerdict("ACTIVE"), "go");
  for (const ended of ["CANCELLED", "REVOKED", "EXPIRED", "FAILED"]) assertEquals(subscriptionVerdict(ended), "end");
  for (const wait of ["ACTIVATION_IN_PROGRESS", "PAUSED", "PAUSE_IN_PROGRESS", "CANCEL_IN_PROGRESS", "", null]) {
    assertEquals(subscriptionVerdict(wait), "wait", String(wait));
  }
});

Deno.test("notice: delivered once PhonePe has it noticed or debiting; failed only if never noticed", () => {
  assertEquals(noticeOutcome({ state: "NOTIFICATION_IN_PROGRESS" }), "wait");
  for (const state of ["NOTIFIED", "PENDING", "COMPLETED"]) assertEquals(noticeOutcome({ state }), "done");
  assertEquals(noticeOutcome({ state: "FAILED" }), "failed");
  assertEquals(noticeOutcome({ state: "FAILED", paymentFlow: { notifiedAt: 1 } }), "done");
  assertEquals(noticeOutcome({ state: "FAILED", paymentDetails: [{ state: "FAILED" }] }), "done");
  assertEquals(noticeOutcome(null), "wait");
});

Deno.test("debit: COMPLETED is paid, FAILED declined, anything else still under way", () => {
  assertEquals(debitOutcome({ state: "COMPLETED" }), "done");
  assertEquals(debitOutcome({ state: "FAILED" }), "failed");
  for (const state of ["PENDING", "NOTIFIED", "NOTIFICATION_IN_PROGRESS", undefined]) {
    assertEquals(debitOutcome({ state }), "wait");
  }
});

Deno.test("decline reason: in words the retry ladder reads (low balance is retried)", () => {
  assertEquals(
    failureText({ paymentDetails: [{ errorCode: "INVALID_MPIN" }, { errorCode: "INSUFFICIENT_BALANCE", detailedErrorCode: "Z9" }] }),
    "INSUFFICIENT BALANCE (Z9)",
  );
  assertEquals(failureText({ errorCode: "INVALID_MPIN", detailedErrorCode: "ZM" }), "INVALID MPIN (ZM)");
  assertEquals(failureText({ detailedErrorCode: "U30" }), "U30");
  assertEquals(failureText({}), "PhonePe declined the debit");
});

Deno.test("paid time: the latest COMPLETED attempt", () => {
  assertEquals(
    completedAt({
      paymentDetails: [
        { state: "FAILED", timestamp: 1764567000000 },
        { state: "COMPLETED", timestamp: 1764567890123 },
      ],
    }),
    "2025-12-01T05:44:50.123Z",
  );
  assertEquals(completedAt({ paymentDetails: [{ state: "FAILED", timestamp: 1 }] }), null);
});

Deno.test("status events get Cashfree's words, so the trigger, reports and push-engine read them as today", () => {
  assertEquals(cashfreeEquivalent("ACTIVE"), "ACTIVE");
  assertEquals(cashfreeEquivalent("PAUSED"), "CUSTOMER_PAUSED");
  assertEquals(cashfreeEquivalent("CANCELLED"), "CUSTOMER_CANCELLED");
  assertEquals(cashfreeEquivalent("REVOKED"), "CUSTOMER_CANCELLED");
  assertEquals(cashfreeEquivalent("EXPIRED"), "EXPIRED");
  for (const none of ["FAILED", "PAUSE_IN_PROGRESS", "ACTIVATION_IN_PROGRESS", null]) {
    assertEquals(cashfreeEquivalent(none), null);
  }
});

// --- the debit gateway --------------------------------------------------------------------------

const gateway = phonepeDebitGateway(CONFIG);
const MANDATE = "pp_0f1e2d3c4b5a_1764567890123";
const NOTICE = `${MANDATE}_d1_n1_20261202`;

Deno.test("mandate status: GET /subscriptions/v2/{id}/status with an O-Bearer token", async () => {
  await withFetch([{ status: 200, body: { state: "ACTIVE" } }], async (sent) => {
    const result = await gateway.mandateStatus(MANDATE);
    assertEquals(result, { ok: true, status: 200, error: null, value: { status: "ACTIVE", verdict: "go" } });
    assertEquals(sent[0], {
      method: "POST",
      url: TOKEN_URL,
      auth: null,
      body: { client_id: "CLIENT", client_version: "1", client_secret: "SECRET", grant_type: "client_credentials" },
    });
    assertEquals(apiCalls(sent), [{
      method: "GET",
      url: `${API}/subscriptions/v2/${MANDATE}/status`,
      auth: "O-Bearer tok-1",
      body: null,
    }]);
  });
});

Deno.test("notice: a new order is sent with autoDebit, keyed by our notice id", async () => {
  await withFetch([{ status: 404, body: { code: "NOT_FOUND" } }, { status: 200, body: { state: "NOTIFICATION_IN_PROGRESS" } }], async (sent) => {
    const result = await gateway.sendNotice({ mandateId: MANDATE, paymentId: `${MANDATE}_d1`, noticeId: NOTICE, amount: 499, scheduleDate: "2026-12-02", remarks: "Ghar AI" });
    assertEquals(result, { ok: true, status: 200, error: null, value: { status: "NOTIFICATION_IN_PROGRESS" } });
    const calls = apiCalls(sent);
    assertEquals(calls[0].url, `${API}/subscriptions/v2/order/${NOTICE}/status`);
    assertEquals(calls[1], {
      method: "POST",
      url: `${API}/subscriptions/v2/notify`,
      auth: "O-Bearer tok-1",
      body: {
        merchantOrderId: NOTICE,
        amount: 49900,
        paymentFlow: {
          type: "SUBSCRIPTION_REDEMPTION",
          merchantSubscriptionId: MANDATE,
          redemptionRetryStrategy: "STANDARD",
          autoDebit: true,
        },
      },
    });
  });
});

Deno.test("notice: an order PhonePe already has is not sent again (a lost answer never becomes two debits)", async () => {
  await withFetch([{ status: 200, body: { state: "NOTIFIED" } }], async (sent) => {
    const result = await gateway.sendNotice({ mandateId: MANDATE, paymentId: `${MANDATE}_d1`, noticeId: NOTICE, amount: 499, scheduleDate: "2026-12-02", remarks: "Ghar AI" });
    assertEquals(result.ok, true);
    assertEquals(apiCalls(sent).map((c) => c.method), ["GET"]);
  });
});

Deno.test("notice: when PhonePe cannot say whether it has the order, nothing is sent and the job asks again (status 0)", async () => {
  for (const reply of ["network", { status: 500, body: {} }, { status: 429, body: {} }] as Reply[]) {
    await withFetch([reply], async (sent) => {
      const result = await gateway.sendNotice({ mandateId: MANDATE, paymentId: "p", noticeId: NOTICE, amount: 299, scheduleDate: "2026-12-02", remarks: "Ghar AI" });
      assertEquals([result.ok, result.status], [false, 0]);
      assertEquals(apiCalls(sent).map((c) => c.method), ["GET"]);
    });
  }
});

Deno.test("notice: PhonePe's refusal comes back with its status and words", async () => {
  await withFetch([{ status: 404, body: {} }, { status: 400, body: { message: "Subscription is not active" } }], async () => {
    const result = await gateway.sendNotice({ mandateId: MANDATE, paymentId: "p", noticeId: NOTICE, amount: 299, scheduleDate: "2026-12-02", remarks: "Ghar AI" });
    assertEquals(result, { ok: false, status: 400, error: "Subscription is not active", value: null });
  });
});

Deno.test("execute: nothing to send, PhonePe debits by itself", async () => {
  await withFetch([], async (sent) => {
    const result = await gateway.executeDebit({ mandateId: MANDATE, paymentId: "p", noticeId: NOTICE, executionId: "e" });
    assertEquals(result, { ok: true, status: 200, error: null, value: null });
    assertEquals(sent.length, 0);
  });
  assertEquals(gateway.debitsByItself, true);
});

Deno.test("debit status: reads the notice's order with details; paid time and decline reason", async () => {
  await withFetch([
    { status: 200, body: { state: "COMPLETED", paymentDetails: [{ state: "COMPLETED", timestamp: 1764567890123 }] } },
    { status: 200, body: { state: "FAILED", paymentFlow: { notifiedAt: 1 }, paymentDetails: [{ state: "FAILED", errorCode: "INSUFFICIENT_BALANCE", detailedErrorCode: "Z9" }] } },
  ], async (sent) => {
    const ref = { mandateId: MANDATE, paymentId: `${MANDATE}_d1`, noticeId: NOTICE, executionId: null };
    assertEquals((await gateway.debitStatus(ref)).value, {
      outcome: "done",
      status: "COMPLETED",
      failureReason: null,
      completedAt: "2025-12-01T05:44:50.123Z",
    });
    assertEquals((await gateway.debitStatus(ref)).value, {
      outcome: "failed",
      status: "FAILED",
      failureReason: "INSUFFICIENT BALANCE (Z9)",
      completedAt: null,
    });
    assertEquals(apiCalls(sent)[0].url, `${API}/subscriptions/v2/order/${NOTICE}/status?details=true`);
  });
});

Deno.test("token: reused between calls; a 401 gets one new token and one more try", async () => {
  await withFetch([{ status: 200, body: { state: "ACTIVE" } }, { status: 401, body: {} }, { status: 200, body: { state: "ACTIVE" } }], async (sent) => {
    await gateway.mandateStatus(MANDATE);
    const result = await gateway.mandateStatus(MANDATE);
    assertEquals(result.ok, true);
    assertEquals(sent.filter((s) => s.url === TOKEN_URL).length, 2);
    assertEquals(apiCalls(sent).length, 3);
  });
});

Deno.test("token: refused credentials mean no call at all, status 0", async () => {
  await withFetch([], async (sent) => {
    const result = await gateway.mandateStatus(MANDATE);
    assertEquals([result.ok, result.status, result.value], [false, 0, null]);
    assertEquals(apiCalls(sent).length, 0);
  }, { status: 401, body: { code: "401" } });
});

// --- webhook ----------------------------------------------------------------------------------

async function sha256(value: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

Deno.test("webhook auth: SHA-256 of username:password, any case, optional sha256 prefix; else refused", async () => {
  const good = await sha256("cashalert:webhook-pass");
  assertEquals(await isPhonePeWebhookAuthorised(good, "cashalert", "webhook-pass"), true);
  assertEquals(await isPhonePeWebhookAuthorised(good.toUpperCase(), "cashalert", "webhook-pass"), true);
  assertEquals(await isPhonePeWebhookAuthorised(`SHA256 ${good}`, "cashalert", "webhook-pass"), true);
  assertEquals(await isPhonePeWebhookAuthorised(await sha256("cashalert:other"), "cashalert", "webhook-pass"), false);
  assertEquals(await isPhonePeWebhookAuthorised(null, "cashalert", "webhook-pass"), false);
  assertEquals(await isPhonePeWebhookAuthorised(good, "", ""), false);
});

Deno.test("webhook body: event (or the older type) and our ids, nothing else", () => {
  assertEquals(
    readPhonePeWebhook({
      event: "subscription.setup.order.completed",
      payload: { merchantOrderId: `${MANDATE}_s`, paymentFlow: { merchantSubscriptionId: MANDATE }, state: "COMPLETED" },
    }),
    { event: "subscription.setup.order.completed", merchantOrderId: `${MANDATE}_s`, merchantSubscriptionId: MANDATE },
  );
  assertEquals(
    readPhonePeWebhook({ type: "SUBSCRIPTION_SETUP_ORDER_FAILED", payload: { merchantOrderId: `${MANDATE}_s` } }),
    { event: "subscription.setup.order.failed", merchantOrderId: `${MANDATE}_s`, merchantSubscriptionId: MANDATE },
  );
  assertEquals(readPhonePeWebhook("junk"), { event: "", merchantOrderId: null, merchantSubscriptionId: null });
  assertEquals(readPhonePeWebhook({ event: "subscription.revoked", payload: { merchantSubscriptionId: MANDATE } }).merchantSubscriptionId, MANDATE);
});

Deno.test("webhook routes: setup, debit results, mandate states; single attempts and unknowns ignored", () => {
  assertEquals(phonepeWebhookRoute("subscription.setup.order.completed"), "setup");
  assertEquals(phonepeWebhookRoute("subscription.setup.order.failed"), "setup");
  assertEquals(phonepeWebhookRoute("subscription.redemption.order.completed"), "debit");
  assertEquals(phonepeWebhookRoute("subscription.redemption.order.failed"), "debit");
  assertEquals(phonepeWebhookRoute("subscription.notification.failed"), "debit");
  for (const state of ["subscription.paused", "subscription.unpaused", "subscription.cancelled", "subscription.revoked"]) {
    assertEquals(phonepeWebhookRoute(state), "state");
  }
  for (const ignored of ["subscription.notification.completed", "subscription.redemption.transaction.failed", "pg.refund.completed", ""]) {
    assertEquals(phonepeWebhookRoute(ignored), "ignore", ignored);
  }
});

// --- review fixes (2026-12-01) ------------------------------------------------------------------

Deno.test("notice: only PhonePe's ORDER_NOT_FOUND (or a 404) counts as unknown; any other 400 sends nothing", async () => {
  await withFetch([{ status: 400, body: { code: "ORDER_NOT_FOUND" } }, { status: 200, body: { state: "NOTIFICATION_IN_PROGRESS" } }], async (sent) => {
    const result = await gateway.sendNotice({ mandateId: MANDATE, paymentId: "p", noticeId: NOTICE, amount: 299, scheduleDate: "2026-12-02", remarks: "Ghar AI" });
    assertEquals(result.ok, true);
    assertEquals(apiCalls(sent).map((c) => c.method), ["GET", "POST"]);
  });
  await withFetch([{ status: 400, body: { code: "BAD_REQUEST" } }], async (sent) => {
    const result = await gateway.sendNotice({ mandateId: MANDATE, paymentId: "p", noticeId: NOTICE, amount: 299, scheduleDate: "2026-12-02", remarks: "Ghar AI" });
    assertEquals([result.ok, result.status], [false, 0]);
    assertEquals(apiCalls(sent).map((c) => c.method), ["GET"]);
  });
});

Deno.test("notice status: an order PhonePe never got is 'missing' (sent again), not failed or under way", async () => {
  await withFetch([{ status: 400, body: { code: "ORDER_NOT_FOUND", message: "No entry found" } }], async () => {
    const result = await gateway.noticeStatus({ mandateId: MANDATE, paymentId: "p", noticeId: NOTICE, executionId: null });
    assertEquals(result, {
      ok: true,
      status: 400,
      error: null,
      value: { outcome: "missing", status: "ORDER_NOT_FOUND", failureReason: null, completedAt: null },
    });
  });
  await withFetch([{ status: 500, body: {} }], async () => {
    const result = await gateway.noticeStatus({ mandateId: MANDATE, paymentId: "p", noticeId: NOTICE, executionId: null });
    assertEquals([result.ok, result.value], [false, null]);
  });
});

Deno.test("debit status never says 'missing' (a debit row is only read once its notice exists)", async () => {
  await withFetch([{ status: 400, body: { code: "ORDER_NOT_FOUND" } }], async () => {
    const result = await gateway.debitStatus({ mandateId: MANDATE, paymentId: "p", noticeId: NOTICE, executionId: null });
    assertEquals([result.ok, result.value], [false, null]);
  });
});

Deno.test("notice retry mode: CUSTOM only when asked (weekly, W-6); STANDARD otherwise", async () => {
  const { noticeRequest } = await import("./phonepe.ts");
  assertEquals(noticeRequest({ mandateId: MANDATE, noticeId: NOTICE, amount: 499 }).paymentFlow.redemptionRetryStrategy, "STANDARD");
  assertEquals(
    noticeRequest({ mandateId: MANDATE, noticeId: NOTICE, amount: 499, retryStrategy: "CUSTOM" }).paymentFlow.redemptionRetryStrategy,
    "CUSTOM",
  );
});

Deno.test("setup failure code: PhonePe's own codes, the latest attempt first, kept countable", () => {
  assertEquals(
    setupFailureCode({ errorCode: "TXN_AUTO_FAILED", paymentDetails: [{ errorCode: "INVALID_MPIN", detailedErrorCode: "ZM" }] }),
    "INVALID_MPIN (ZM)",
  );
  assertEquals(setupFailureCode({ errorCode: "TXN_AUTO_FAILED", detailedErrorCode: "ZA" }), "TXN_AUTO_FAILED (ZA)");
  assertEquals(setupFailureCode({ detailedErrorCode: "U30" }), "U30");
  assertEquals(setupFailureCode({ state: "FAILED" }), "NO_CODE");
  assertEquals(setupFailureCode(null), "NO_CODE");
  assertEquals(setupFailureCode({ errorCode: "X".repeat(500) }).length, 200);
});

Deno.test("setup refused code: the HTTP status and PhonePe's words, capped", () => {
  assertEquals(setupRefusedCode(400, "Bad Request"), "SETUP_REFUSED (400): Bad Request");
  assertEquals(setupRefusedCode(0, null), "SETUP_REFUSED (0)");
  assertEquals(setupRefusedCode(500, "e".repeat(500)).length, 200);
});
