// Run with: deno test --allow-env supabase/functions/_shared/gateway/
//
// What a PhonePe setup writes, with PhonePe and the database both replaced: the payment id, plan,
// amount and status must be the ones the Cashfree path writes for the same event, so access,
// on-demand-debits, reports and Meta treat both gateways alike.

import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import type { ResolvedAppConfig } from "../app_config.ts";
import { type PhonePeConfig, resetPhonePeToken } from "./phonepe.ts";
import {
  claimMandateCheck,
  mandateUserId,
  nudgeDebit,
  pendingPhonePeMandatePaid,
  phonepeCheckout,
  processPhonePeSetup,
  recordedSetupOutcome,
  verifyWords,
} from "./phonepe_flow.ts";

function assertEquals(actual: unknown, expected: unknown, message = ""): void {
  const a = JSON.stringify(actual);
  const e = JSON.stringify(expected);
  if (a !== e) throw new Error(`${message} expected ${e}, got ${a}`);
}

const CONFIG = { cashfreeTrialAmount: 1, cashfreeRecurringAmount: 499, mixpanelToken: "" } as ResolvedAppConfig;
const PHONEPE: PhonePeConfig = {
  clientId: "C",
  clientSecret: "S",
  clientVersion: "1",
  environment: "production",
  webhookUsername: "u",
  webhookPassword: "p",
  defaultUpiApp: "com.phonepe.app",
};
const MANDATE = "pp_0f1e2d3c4b5a_1764567890123";
const USER = "0f1e2d3c-4b5a-6978-8796-a5b4c3d2e1f0";

interface Op {
  table: string;
  op: string;
  values?: Record<string, unknown>;
  filters: string[];
}

/**
 * A stand-in for supabase-js: records every write, answers single reads from [rows] and list
 * reads from [lists] by table, and rpc calls from [rpc].
 */
function fakeClient(
  rows: Record<string, unknown>,
  lists: Record<string, unknown[]> = {},
  rpc: (name: string, args: Record<string, unknown>) => { data: unknown; error: unknown } = () => ({ data: null, error: null }),
): { client: SupabaseClient; ops: Op[] } {
  const ops: Op[] = [];
  const client = {
    rpc: (name: string, args: Record<string, unknown>) => {
      ops.push({ table: name, op: "rpc", values: args, filters: [] });
      return Promise.resolve(rpc(name, args));
    },
    from(table: string) {
      const op: Op = { table, op: "select", filters: [] };
      ops.push(op);
      const builder: Record<string, unknown> = {
        select: () => builder,
        insert: (values: Record<string, unknown>) => {
          op.op = "insert";
          op.values = values;
          return builder;
        },
        update: (values: Record<string, unknown>) => {
          op.op = "update";
          op.values = values;
          return builder;
        },
        eq: (column: string, value: unknown) => (op.filters.push(`${column}=${value}`), builder),
        in: (column: string, values: unknown[]) => (op.filters.push(`${column} in ${values.join(",")}`), builder),
        like: (column: string, value: unknown) => (op.filters.push(`${column} like ${value}`), builder),
        maybeSingle: () => Promise.resolve({ data: rows[table] ?? null, error: null }),
        then: (resolve: (value: unknown) => unknown) =>
          resolve({ data: op.op === "update" ? [{ id: 1 }] : op.op === "select" ? lists[table] ?? null : null, error: null }),
      };
      return builder;
    },
  } as unknown as SupabaseClient;
  return { client, ops };
}

async function withPhonePe(order: { status: number; body?: unknown } | "network", run: () => Promise<void>) {
  const original = globalThis.fetch;
  resetPhonePeToken();
  globalThis.fetch = ((input: string | URL | Request) => {
    if (String(input).includes("/oauth/token")) {
      return Promise.resolve(new Response(JSON.stringify({ access_token: "t", expires_at: Date.now() / 1000 + 3600 })));
    }
    if (order === "network") return Promise.reject(new TypeError("down"));
    return Promise.resolve(new Response(JSON.stringify(order.body ?? {}), { status: order.status }));
  }) as typeof fetch;
  try {
    await run();
  } finally {
    globalThis.fetch = original;
    resetPhonePeToken();
  }
}

const writes = (ops: Op[]) => ops.filter((op) => op.op !== "select");
const COMPLETED = {
  state: "COMPLETED",
  amount: 300,
  paymentFlow: { subscriptionId: "OMS123" },
  paymentDetails: [{ state: "COMPLETED", timestamp: 1764567890123 }],
};

Deno.test("a paid setup is the trial at what PhonePe charged, under <mandate>:trial, like Cashfree's authorisation", async () => {
  await withPhonePe({ status: 200, body: COMPLETED }, async () => {
    const { client, ops } = fakeClient({ on_demand_mandates: { cashfree_subscription_id: MANDATE } });
    const outcome = await processPhonePeSetup(client, CONFIG, PHONEPE, { userId: USER, phone: null, mandateId: MANDATE });
    assertEquals(outcome, { state: "paid", phonepeState: "COMPLETED", recorded: true });
    const [payment, profile, registry] = writes(ops);
    assertEquals(payment.table, "subscription_payments");
    assertEquals(
      [payment.values?.payment_id, payment.values?.plan_type, payment.values?.amount, payment.values?.status],
      [`${MANDATE}:trial`, "trial", 3, "success"],
    );
    assertEquals(payment.values?.cashfree_subscription_id, MANDATE);
    assertEquals(payment.values?.paid_at, "2025-12-01T05:44:50.123Z");
    assertEquals([profile.table, profile.values?.subscription_status], ["profiles", "trial"]);
    assertEquals([registry.table, registry.values?.gateway_ref], ["subscription_mandates", "OMS123"]);
  });
});

Deno.test("a setup PhonePe reports with no amount is recorded at the mandate's own trial, not today's setting", async () => {
  await withPhonePe({ status: 200, body: { ...COMPLETED, amount: undefined } }, async () => {
    const { client, ops } = fakeClient({ on_demand_mandates: { cashfree_subscription_id: MANDATE, trial_amount: "3.00" } });
    await processPhonePeSetup(client, CONFIG, PHONEPE, { userId: USER, phone: null, mandateId: MANDATE });
    assertEquals(writes(ops)[0].values?.amount, 3);
  });
});

Deno.test("a declined setup is a failed trial, never a failed month; the registry row only leaves 'created'", async () => {
  await withPhonePe({ status: 200, body: { state: "FAILED", errorCode: "INVALID_MPIN" } }, async () => {
    const { client, ops } = fakeClient({});
    const outcome = await processPhonePeSetup(client, CONFIG, PHONEPE, { userId: USER, phone: null, mandateId: MANDATE });
    assertEquals(outcome.state, "failed");
    const [payment, registry] = writes(ops);
    assertEquals(
      [payment.values?.payment_id, payment.values?.plan_type, payment.values?.status],
      [`${MANDATE}:setup_failed`, "trial", "failed"],
    );
    assertEquals([registry.values?.state, registry.filters], ["failed", [`subscription_id=${MANDATE}`, "state in created"]]);
  });
});

Deno.test("a declined setup keeps PhonePe's reason on the registry row, in its own write", async () => {
  const body = { state: "FAILED", errorCode: "TXN_AUTO_FAILED", paymentDetails: [{ errorCode: "INVALID_MPIN", detailedErrorCode: "ZM" }] };
  await withPhonePe({ status: 200, body }, async () => {
    const { client, ops } = fakeClient({});
    await processPhonePeSetup(client, CONFIG, PHONEPE, { userId: USER, phone: null, mandateId: MANDATE });
    const [, state, reason] = writes(ops);
    // The state is written alone first, so a missing column can never stop a mandate being failed.
    assertEquals(Object.keys(state.values ?? {}).sort(), ["state", "updated_at"]);
    assertEquals(
      [reason.table, reason.values?.failure_reason, reason.filters],
      ["subscription_mandates", "INVALID_MPIN (ZM)", [`subscription_id=${MANDATE}`, "state in failed"]],
    );
  });
});

const PLAN = { period: "week", amount: 499, trialAmount: 1 } as const;

Deno.test("a checkout writes the approved plan before PhonePe is asked, then hands the app its link", async () => {
  await withPhonePe({ status: 200, body: { orderId: "OMO1", state: "PENDING", intentUrl: "upi://mandate?x=1" } }, async () => {
    const { client, ops } = fakeClient({});
    const result = await phonepeCheckout(client, PHONEPE, { id: USER, phone: "919999999999" }, PLAN, { upiApp: "upi://not a package", testPhones: [] });
    assertEquals(result.status, 200);
    const [mandate, registry, profile] = writes(ops);
    assertEquals([mandate.table, mandate.op], ["on_demand_mandates", "insert"]);
    assertEquals(
      [mandate.values?.user_id, mandate.values?.cadence, mandate.values?.period, mandate.values?.amount, mandate.values?.trial_amount],
      [USER, "regular", "week", 499, 1],
    );
    assertEquals([registry.table, registry.values?.opened_via], ["subscription_mandates", "create-subscription"]);
    assertEquals(
      [profile.table, profile.values?.subscription_status, profile.values?.cashfree_subscription_id],
      ["profiles", "pending", mandate.values?.cashfree_subscription_id],
    );
    // Anything not shaped like an Android package is replaced by the default app.
    assertEquals([result.body.gateway, result.body.intent_url, result.body.upi_app], ["phonepe", "upi://mandate?x=1", "com.phonepe.app"]);
    assertEquals([result.body.recurring_amount, result.body.authorization_amount, result.body.period], [499, 1, "week"]);
  });
});

Deno.test("a debit test phone gets the daily cycle on PhonePe too", async () => {
  await withPhonePe({ status: 200, body: { intentUrl: "upi://mandate" } }, async () => {
    const { client, ops } = fakeClient({});
    await phonepeCheckout(client, PHONEPE, { id: USER, phone: "919999999999" }, PLAN, { testPhones: ["9999999999"] });
    assertEquals(writes(ops)[0].values?.cadence, "test_daily");
  });
});

Deno.test("a checkout PhonePe refuses to start is failed with the refusal as its reason, and the profile is left alone", async () => {
  await withPhonePe({ status: 400, body: { message: "Bad Request" } }, async () => {
    const { client, ops } = fakeClient({});
    const result = await phonepeCheckout(client, PHONEPE, { id: USER, phone: null }, PLAN, { testPhones: [] });
    assertEquals([result.status, result.body.code], [502, "phonepe_error_400"]);
    assertEquals(writes(ops).some((op) => op.table === "profiles"), false);
    const registry = writes(ops).filter((op) => op.table === "subscription_mandates");
    assertEquals(registry.map((op) => op.values?.state ?? null), ["failed", null]);
    const reason = String(registry[1].values?.failure_reason);
    if (!reason.startsWith("SETUP_REFUSED (400)")) throw new Error(`unexpected reason ${reason}`);
    assertEquals(registry[1].filters.slice(-1), ["state in failed"]);
  });
});

Deno.test("the last pending mandate is asked about only while it is recent and PhonePe's", async () => {
  await withPhonePe({ status: 200, body: COMPLETED }, async () => {
    const ask = (id: string) => pendingPhonePeMandatePaid(fakeClient({}).client, CONFIG, PHONEPE, { id: USER, phone: null }, id);
    const now = Date.now();
    assertEquals(await ask(`pp_0f1e2d3c4b5a_${now - 60_000}`), true);
    assertEquals(await ask(`pp_0f1e2d3c4b5a_${now - 49 * 3600_000}`), false);
    assertEquals(await ask(`ev_0f1e2d3c4b5a_${now - 60_000}`), false);
  });
});

Deno.test("a setup still waiting, unknown, or unreadable writes nothing", async () => {
  for (const reply of [{ status: 200, body: { state: "PENDING" } }, { status: 404, body: {} }, "network"] as const) {
    await withPhonePe(reply, async () => {
      const { client, ops } = fakeClient({});
      const outcome = await processPhonePeSetup(client, CONFIG, PHONEPE, { userId: USER, phone: null, mandateId: MANDATE });
      assertEquals([outcome.state, outcome.recorded], ["pending", false]);
      assertEquals(writes(ops), []);
    });
  }
});

Deno.test("the webhook's nudge touches only open PhonePe debits with that notice", async () => {
  const { client, ops } = fakeClient({});
  const rows = await nudgeDebit(client, `${MANDATE}_d1_n1`);
  assertEquals(rows, 1);
  assertEquals(Object.keys(ops[0].values ?? {}), ["next_at"]);
  assertEquals(ops[0].filters, [
    `notification_id=${MANDATE}_d1_n1`,
    "cashfree_subscription_id like pp\\_%",
    "status in notified,executing",
  ]);
});

Deno.test("verify answers PhonePe in the words the app already reads for Cashfree", () => {
  assertEquals(verifyWords({ state: "paid" }), { cashfreeStatus: "ACTIVE", authorizationStatus: "SUCCESS" });
  assertEquals(verifyWords({ state: "failed" }), { cashfreeStatus: "CANCELLED", authorizationStatus: "FAILED" });
  assertEquals(verifyWords({ state: "pending" }), { cashfreeStatus: "INITIALIZED", authorizationStatus: "PENDING" });
});

// --- verify answers from the database first, and asks PhonePe at most once per interval ------------

Deno.test("a setup the webhook already recorded is answered without PhonePe", async () => {
  const paid = fakeClient({}, { subscription_payments: [{ payment_id: `${MANDATE}:trial`, status: "success" }] });
  assertEquals(await recordedSetupOutcome(paid.client, MANDATE), "paid");
  assertEquals(paid.ops[0].filters, [`payment_id in ${MANDATE}:trial,${MANDATE}:setup_failed`]);
  const failed = fakeClient({}, { subscription_payments: [{ payment_id: `${MANDATE}:setup_failed`, status: "failed" }] });
  assertEquals(await recordedSetupOutcome(failed.client, MANDATE), "failed");
  assertEquals(await recordedSetupOutcome(fakeClient({}, { subscription_payments: [] }).client, MANDATE), null);
});

Deno.test("a paid setup wins over an earlier declined one", async () => {
  const both = fakeClient({}, {
    subscription_payments: [
      { payment_id: `${MANDATE}:setup_failed`, status: "failed" },
      { payment_id: `${MANDATE}:trial`, status: "success" },
    ],
  });
  assertEquals(await recordedSetupOutcome(both.client, MANDATE), "paid");
});

Deno.test("the check claim asks claim_mandate_check, and a failed claim still lets the caller ask", async () => {
  const won = fakeClient({}, {}, () => ({ data: true, error: null }));
  assertEquals(await claimMandateCheck(won.client, MANDATE, 10), true);
  assertEquals(won.ops[0], { table: "claim_mandate_check", op: "rpc", values: { p_subscription_id: MANDATE, p_min_seconds: 10 }, filters: [] });
  assertEquals(await claimMandateCheck(fakeClient({}, {}, () => ({ data: false, error: null })).client, MANDATE, 10), false);
  assertEquals(await claimMandateCheck(fakeClient({}, {}, () => ({ data: null, error: { message: "down" } })).client, MANDATE, 10), true);
});

Deno.test("a setup recorded after the user paid on another mandate is kept, and their access is left alone", async () => {
  const later = new Date(Date.now() + 5 * 86_400_000).toISOString();
  const profile = { cashfree_subscription_id: "ev_newer", subscription_status: "active", subscription_ends_at: later };
  await withPhonePe({ status: 200, body: COMPLETED }, async () => {
    const input = { userId: USER, phone: null, mandateId: MANDATE };
    const { client, ops } = fakeClient({ profiles: profile });
    const outcome = await processPhonePeSetup(client, CONFIG, PHONEPE, input);
    assertEquals([outcome.state, outcome.recorded], ["paid", true]);
    assertEquals(writes(ops).map((op) => op.table), ["subscription_payments", "subscription_mandates"]);

    // The other mandate's access is over, or never started: this one gives access, as always.
    for (const over of [{ subscription_ends_at: "2026-01-01T00:00:00Z" }, { subscription_status: "pending", subscription_ends_at: null }]) {
      const second = fakeClient({ profiles: { ...profile, ...over } });
      await processPhonePeSetup(second.client, CONFIG, PHONEPE, input);
      assertEquals(writes(second.ops).map((op) => op.table), ["subscription_payments", "profiles", "subscription_mandates"]);
    }
  });
});

Deno.test("a mandate's owner is found even when its registry row is missing", async () => {
  assertEquals(await mandateUserId(fakeClient({ subscription_mandates: { user_id: "a" } }).client, MANDATE), "a");
  assertEquals(await mandateUserId(fakeClient({ on_demand_mandates: { user_id: "b" } }).client, MANDATE), "b");
  assertEquals(await mandateUserId(fakeClient({}).client, MANDATE), null);
});
