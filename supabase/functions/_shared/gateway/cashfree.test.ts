// Run with: deno test supabase/functions/_shared/gateway/
//
// The Cashfree debit gateway must send exactly what on-demand-debits sent before the gateways
// (on-demand-debits v2): same URL, method, API version, idempotency key and body. Each expected
// request below is copied from that code, not from the new one.

import type { ResolvedAppConfig } from "../app_config.ts";
import { cashfreeDebitGateway } from "./cashfree.ts";

function assertEquals(actual: unknown, expected: unknown, message = ""): void {
  const a = JSON.stringify(actual);
  const e = JSON.stringify(expected);
  if (a !== e) throw new Error(`${message} expected ${e}, got ${a}`);
}

const CONFIG = {
  cashfreeAppId: "app-id",
  cashfreeSecretKey: "secret",
  cashfreeEnvironment: "production",
  cashfreeTrialAmount: 3,
  cashfreeRecurringAmount: 499,
} as ResolvedAppConfig;

interface SentRequest {
  method: string;
  url: string;
  version: string | null;
  idempotencyKey: string | null;
  clientId: string | null;
  body: unknown;
}

/** Replaces fetch for one test: records each request and answers with the next canned reply. */
async function withFetch(
  replies: Array<{ status: number; body: unknown } | "network">,
  run: (sent: SentRequest[]) => Promise<void>,
): Promise<void> {
  const original = globalThis.fetch;
  const sent: SentRequest[] = [];
  globalThis.fetch = ((input: string | URL | Request, init?: RequestInit) => {
    const headers = new Headers(init?.headers);
    sent.push({
      method: init?.method ?? "GET",
      url: String(input),
      version: headers.get("x-api-version"),
      idempotencyKey: headers.get("x-idempotency-key"),
      clientId: headers.get("x-client-id"),
      body: init?.body ? JSON.parse(String(init.body)) : null,
    });
    const reply = replies.shift();
    if (!reply || reply === "network") return Promise.reject(new TypeError("network down"));
    return Promise.resolve(new Response(JSON.stringify(reply.body), { status: reply.status }));
  }) as typeof fetch;
  try {
    await run(sent);
  } finally {
    globalThis.fetch = original;
  }
}

const gateway = cashfreeDebitGateway(CONFIG);
const BASE = "https://api.cashfree.com/pg";

Deno.test("mandate status: GET /subscriptions/{id} on the default API version, verdict from the status", async () => {
  await withFetch([{ status: 200, body: { subscription_status: "active" } }], async (sent) => {
    const result = await gateway.mandateStatus("ev_abc_1764567890123");
    assertEquals(sent, [{
      method: "GET",
      url: `${BASE}/subscriptions/ev_abc_1764567890123`,
      version: "2025-01-01",
      idempotencyKey: null,
      clientId: "app-id",
      body: null,
    }]);
    assertEquals(result, { ok: true, status: 200, error: null, value: { status: "ACTIVE", verdict: "go" } });
  });
});

Deno.test("mandate status: missing status is UNKNOWN (wait); closed is end; a refusal keeps Cashfree's words", async () => {
  await withFetch([
    { status: 200, body: {} },
    { status: 200, body: { subscription_status: "CUSTOMER_CANCELLED" } },
    { status: 404, body: { message: "Subscription does not exist" } },
  ], async () => {
    assertEquals((await gateway.mandateStatus("ev_1")).value, { status: "UNKNOWN", verdict: "wait" });
    assertEquals((await gateway.mandateStatus("ev_1")).value, { status: "CUSTOMER_CANCELLED", verdict: "end" });
    assertEquals(await gateway.mandateStatus("ev_1"), {
      ok: false,
      status: 404,
      error: "Subscription does not exist",
      value: null,
    });
  });
});

Deno.test("notice: the same controlled notify-mandate request as before, keyed by the notice id", async () => {
  await withFetch([{ status: 200, body: { notification_status: "INITIALIZED" } }], async (sent) => {
    const result = await gateway.sendNotice({
      mandateId: "ev_abc_1764567890123",
      paymentId: "ev_abc_1764567890123_d2",
      noticeId: "ev_abc_1764567890123_d2_n1_20261202",
      amount: 499,
      scheduleDate: "2026-12-02",
      remarks: "Ghar AI weekly",
    });
    assertEquals(sent, [{
      method: "POST",
      url: `${BASE}/subscriptions/pay/controlled/notify-mandate`,
      version: "2026-01-01",
      idempotencyKey: "ev_abc_1764567890123_d2_n1_20261202",
      clientId: "app-id",
      body: {
        subscription_id: "ev_abc_1764567890123",
        payment_id: "ev_abc_1764567890123_d2",
        notification_id: "ev_abc_1764567890123_d2_n1_20261202",
        payment_amount: 499,
        payment_schedule_date: "2026-12-02",
        payment_remarks: "Ghar AI weekly",
      },
    }]);
    assertEquals(result, { ok: true, status: 200, error: null, value: { status: "INITIALIZED" } });
  });
});

Deno.test("notice: a peak-hour refusal keeps Cashfree's message for retryPlan", async () => {
  const message = "Payment execution is blocked during peak hours. Next allowed timestamp: 2026-11-07 21:31:00";
  await withFetch([{ status: 400, body: { message } }], async () => {
    const result = await gateway.sendNotice({
      mandateId: "ev_1",
      paymentId: "ev_1_d1",
      noticeId: "n",
      amount: 299,
      scheduleDate: "2026-12-02",
      remarks: "Ghar AI weekly",
    });
    assertEquals(result, { ok: false, status: 400, error: message, value: null });
  });
});

Deno.test("notice status: GET the controlled notification, outcome and failure reason", async () => {
  await withFetch([
    { status: 200, body: { notification_status: "SUCCESS" } },
    { status: 200, body: { notification_status: "FAILED", notification_failure_details: { failure_reason: "mandate revoked" } } },
    { status: 200, body: { notification_status: "PENDING" } },
  ], async (sent) => {
    const ref = { mandateId: "ev_1", paymentId: "ev_1_d1", noticeId: "ev_1_d1_n1_20261202", executionId: null };
    assertEquals((await gateway.noticeStatus(ref)).value, {
      outcome: "done",
      status: "SUCCESS",
      failureReason: null,
      completedAt: null,
    });
    assertEquals((await gateway.noticeStatus(ref)).value?.failureReason, "mandate revoked");
    assertEquals((await gateway.noticeStatus(ref)).value?.outcome, "wait");
    assertEquals(sent[0], {
      method: "GET",
      url: `${BASE}/subscriptions/payments/ev_1_d1/controlled/notifications/ev_1_d1_n1_20261202`,
      version: "2026-01-01",
      idempotencyKey: null,
      clientId: "app-id",
      body: null,
    });
  });
});

Deno.test("execute: the same controlled execute-mandate request as before, keyed by the execution id", async () => {
  await withFetch([{ status: 200, body: { execution_status: "PENDING" } }], async (sent) => {
    const result = await gateway.executeDebit({
      mandateId: "ev_1",
      paymentId: "ev_1_d1",
      noticeId: "ev_1_d1_n1_20261202",
      executionId: "ev_1_d1_e1",
    });
    assertEquals(sent, [{
      method: "POST",
      url: `${BASE}/subscriptions/pay/controlled/execute-mandate`,
      version: "2026-01-01",
      idempotencyKey: "ev_1_d1_e1",
      clientId: "app-id",
      body: { payment_id: "ev_1_d1", execution_id: "ev_1_d1_e1" },
    }]);
    assertEquals(result, { ok: true, status: 200, error: null, value: null });
  });
});

Deno.test("debit status: GET the controlled execution, with the completion time and failure reason", async () => {
  await withFetch([
    { status: 200, body: { execution_status: "SUCCESS", execution_completed_time: "2026-12-03T01:02:03+05:30" } },
    { status: 200, body: { execution_status: "FAILED", failure_details: { failure_reason: "insufficient funds" } } },
  ], async (sent) => {
    const ref = { mandateId: "ev_1", paymentId: "ev_1_d1", noticeId: null, executionId: "ev_1_d1_e1" };
    assertEquals((await gateway.debitStatus(ref)).value, {
      outcome: "done",
      status: "SUCCESS",
      failureReason: null,
      completedAt: "2026-12-03T01:02:03+05:30",
    });
    assertEquals((await gateway.debitStatus(ref)).value, {
      outcome: "failed",
      status: "FAILED",
      failureReason: "insufficient funds",
      completedAt: null,
    });
    assertEquals(sent[0].url, `${BASE}/subscriptions/payments/ev_1_d1/controlled/executions/ev_1_d1_e1`);
    assertEquals(sent[0].version, "2026-01-01");
  });
});

Deno.test("no answer comes back as status 0, never as a thrown error", async () => {
  await withFetch(["network"], async () => {
    const result = await gateway.mandateStatus("ev_1");
    assertEquals([result.ok, result.status, result.value], [false, 0, null]);
  });
});

Deno.test("ids are URL-encoded in paths, missing ones as empty, as before", async () => {
  await withFetch([{ status: 200, body: {} }, { status: 200, body: {} }], async (sent) => {
    await gateway.noticeStatus({ mandateId: "ev_1", paymentId: "a/b", noticeId: null, executionId: null });
    await gateway.debitStatus({ mandateId: "ev_1", paymentId: "a b", noticeId: null, executionId: null });
    assertEquals(sent.map((s) => s.url), [
      `${BASE}/subscriptions/payments/a%2Fb/controlled/notifications/`,
      `${BASE}/subscriptions/payments/a%20b/controlled/executions/`,
    ]);
  });
});
