// Tests for _shared/gateway/phonepe_webhook.ts: PhonePe's webhook answers at once, saves
// the event, and does the same work afterwards; failed work is retried.
// Run: deno test -A supabase/functions/_shared/gateway/phonepe_webhook.test.ts

import { assert, assertEquals, assertRejects } from "jsr:@std/assert@1";
import type { PhonePeConfig } from "./phonepe.ts";
import type { MandateOwner, StateOutcome } from "./phonepe_flow.ts";
import {
  cachedConfigMap,
  type EventResult,
  handlePhonePeWebhook,
  type NewWebhookEvent,
  type ProcessDeps,
  processWebhookEvent,
  resultFields,
  retryDelaySeconds,
  sha256Hex,
  storeEvent,
  type StoreResult,
  type WebhookDeps,
  type WebhookEvent,
} from "./phonepe_webhook.ts";

const MANDATE = "pp_0123abcd_1765432100000";
const CONFIG: PhonePeConfig = {
  clientId: "client",
  clientSecret: "secret",
  clientVersion: "1",
  environment: "production",
  webhookUsername: "hook-user",
  webhookPassword: "hook-pass",
  defaultUpiApp: "com.phonepe.app",
};

async function authHeader(user = "hook-user", pass = "hook-pass"): Promise<string> {
  return await sha256Hex(`${user}:${pass}`);
}

async function post(body: unknown, auth?: string, method = "POST"): Promise<Request> {
  return new Request("https://example.test/phonepe-webhook", {
    method,
    headers: { Authorization: auth ?? await authHeader(), "Content-Type": "application/json" },
    body: method === "GET" ? undefined : typeof body === "string" ? body : JSON.stringify(body),
  });
}

function stateBody(event = "subscription.cancelled", mandate: string = MANDATE) {
  return { event, payload: { merchantSubscriptionId: mandate, state: "CANCELLED" } };
}

interface Harness {
  deps: WebhookDeps;
  stored: NewWebhookEvent[];
  processed: WebhookEvent[];
  backgrounded: number;
  logs: string[];
}

function harness(overrides: Partial<WebhookDeps> = {}, storeResult?: (e: NewWebhookEvent) => StoreResult): Harness {
  const h: Harness = { stored: [], processed: [], backgrounded: 0, logs: [], deps: undefined as unknown as WebhookDeps };
  h.deps = {
    phonepeConfig: () => Promise.resolve(CONFIG),
    store: (event) => {
      h.stored.push(event);
      return Promise.resolve(
        storeResult?.(event) ??
          {
            kind: "inserted",
            event: {
              id: h.stored.length,
              event: event.event,
              route: event.route,
              merchantOrderId: event.merchantOrderId,
              merchantSubscriptionId: event.merchantSubscriptionId,
              attempts: 1,
            },
          },
      );
    },
    process: (event) => {
      h.processed.push(event);
      return Promise.resolve();
    },
    background: () => {
      h.backgrounded += 1;
    },
    log: (step) => h.logs.push(step),
    logError: (step) => h.logs.push(`error:${step}`),
    ...overrides,
  };
  return h;
}

// ---------------------------------------------------------------------------------------------
// The answer
// ---------------------------------------------------------------------------------------------

Deno.test("a state event is saved, answered 200 and worked on after the answer", async () => {
  const h = harness();
  const res = await handlePhonePeWebhook(await post(stateBody()), h.deps);
  assertEquals(res.status, 200);
  assertEquals(await res.json(), { ok: true, queued: 1 });
  assertEquals(h.stored.length, 1);
  assertEquals(h.stored[0].route, "state");
  assertEquals(h.stored[0].merchantSubscriptionId, MANDATE);
  assertEquals(h.stored[0].bodySha256, await sha256Hex(JSON.stringify(stateBody())));
  assertEquals(h.processed.map((e) => e.id), [1]);
  assertEquals(h.backgrounded, 1);
});

Deno.test("the answer does not wait for the work", async () => {
  const h = harness({ process: () => new Promise(() => {}) }); // never ends
  const started = Date.now();
  const res = await handlePhonePeWebhook(await post(stateBody()), h.deps);
  assertEquals(res.status, 200);
  assert(Date.now() - started < 1_000);
});

Deno.test("setup and debit events are saved with their route", async () => {
  const h = harness();
  const setup = { event: "subscription.setup.order.completed", payload: { merchantSubscriptionId: MANDATE, merchantOrderId: "o1" } };
  const debit = { event: "subscription.redemption.order.failed", payload: { merchantOrderId: "notice-7" } };
  assertEquals((await handlePhonePeWebhook(await post(setup), h.deps)).status, 200);
  assertEquals((await handlePhonePeWebhook(await post(debit), h.deps)).status, 200);
  assertEquals(h.stored.map((e) => [e.route, e.merchantOrderId]), [["setup", "o1"], ["debit", "notice-7"]]);
});

Deno.test("the same body again while the first copy still waits is answered 200 and not worked on twice", async () => {
  const h = harness({}, () => ({ kind: "duplicate" }));
  const res = await handlePhonePeWebhook(await post(stateBody()), h.deps);
  assertEquals(res.status, 200);
  assertEquals(await res.json(), { ok: true, duplicate: true });
  assertEquals(h.processed.length, 0);
});

Deno.test("an id longer than the table keeps is ignored with 200, not a 500 PhonePe would resend for ever", async () => {
  const h = harness();
  const longOrder = { event: "subscription.redemption.order.failed", payload: { merchantOrderId: "o".repeat(121) } };
  const res = await handlePhonePeWebhook(await post(longOrder), h.deps);
  assertEquals(res.status, 200);
  assertEquals(await res.json(), { ok: true, ignored: "id_too_long" });
  assertEquals(h.stored.length, 0);
  const atLimit = { event: "subscription.redemption.order.failed", payload: { merchantOrderId: "o".repeat(120) } };
  assertEquals((await handlePhonePeWebhook(await post(atLimit), h.deps)).status, 200);
  assertEquals(h.stored.length, 1);
});

Deno.test("an event that could not be saved is answered 500, so PhonePe sends it again", async () => {
  const h = harness({ store: () => Promise.reject(new Error("phonepe_webhook_events: timeout")) });
  const res = await handlePhonePeWebhook(await post(stateBody()), h.deps);
  assertEquals(res.status, 500);
  assertEquals(h.processed.length, 0);
  assert(h.logs.includes("error:failed"));
});

Deno.test("settings that cannot be read are answered 500 (sent again), never 200", async () => {
  const h = harness({ phonepeConfig: () => Promise.reject(new Error("app_config: down")) });
  assertEquals((await handlePhonePeWebhook(await post(stateBody()), h.deps)).status, 500);
  assertEquals(h.stored.length, 0);
});

Deno.test("a wrong password is 401 and nothing is saved", async () => {
  const h = harness();
  const res = await handlePhonePeWebhook(await post(stateBody(), await authHeader("hook-user", "wrong")), h.deps);
  assertEquals(res.status, 401);
  assertEquals(h.stored.length, 0);
});

Deno.test("no webhook password set up is 503", async () => {
  const h = harness({ phonepeConfig: () => Promise.resolve({ ...CONFIG, webhookPassword: "" }) });
  assertEquals((await handlePhonePeWebhook(await post(stateBody()), h.deps)).status, 503);
});

Deno.test("only POST", async () => {
  const h = harness();
  assertEquals((await handlePhonePeWebhook(await post(null, undefined, "GET"), h.deps)).status, 405);
});

// An answer sent with the body unread was sometimes never delivered (2026-12-24: 7 of 110 calls hung,
// 0 of 220 without a body), and PhonePe blocks a URL that answers late.
Deno.test("the body is read before every answer to a POST, refusals and failures too", async () => {
  const cases: { name: string; status: number; overrides?: Partial<WebhookDeps>; auth?: string; body?: string }[] = [
    { name: "wrong password", status: 401, auth: await authHeader("hook-user", "wrong") },
    { name: "not set up", status: 503, overrides: { phonepeConfig: () => Promise.resolve(null) } },
    { name: "settings not read", status: 500, overrides: { phonepeConfig: () => Promise.reject(new Error("slow")) } },
    { name: "too large", status: 200, body: "x".repeat(70_000) },
    { name: "too large and wrong password", status: 401, auth: "no", body: "x".repeat(70_000) },
  ];
  for (const c of cases) {
    const h = harness(c.overrides);
    const req = await post(c.body ?? stateBody(), c.auth);
    const res = await handlePhonePeWebhook(req, h.deps);
    assertEquals(res.status, c.status, c.name);
    assert(req.bodyUsed, `${c.name}: body left unread`);
    assertEquals(h.stored.length, 0, c.name);
  }
});

Deno.test("reading stops at 64 KB, before the password check too, however much is sent", async () => {
  for (const [auth, status] of [[await authHeader(), 200], ["no", 401]] as const) {
    let sent = 0;
    let cancelled = false;
    const endless = new ReadableStream<Uint8Array>({
      pull: (controller) => {
        sent += 16_384;
        controller.enqueue(new Uint8Array(16_384));
      },
      cancel: () => void (cancelled = true),
    });
    const req = new Request("https://example.test/phonepe-webhook", {
      method: "POST",
      headers: { Authorization: auth },
      body: endless,
    });
    const res = await handlePhonePeWebhook(req, harness().deps);
    assertEquals(res.status, status);
    assert(cancelled);
    assert(sent <= 65_536 + 3 * 16_384, `read ${sent} bytes`);
  }
});

Deno.test("a body sent in pieces is read whole, letters split across pieces too", async () => {
  const h = harness();
  const raw = JSON.stringify({ ...stateBody(), note: "₹ दुकान" });
  const bytes = new TextEncoder().encode(raw);
  const pieces = new ReadableStream<Uint8Array>({
    start: (controller) => {
      for (let i = 0; i < bytes.length; i += 5) controller.enqueue(bytes.slice(i, i + 5));
      controller.close();
    },
  });
  const req = new Request("https://example.test/phonepe-webhook", {
    method: "POST",
    headers: { Authorization: await authHeader() },
    body: pieces,
  });
  assertEquals((await handlePhonePeWebhook(req, h.deps)).status, 200);
  assertEquals(h.stored[0].bodySha256, await sha256Hex(raw));
});

Deno.test("events we ignore are answered 200 without saving", async () => {
  const cases: Array<[unknown, string]> = [
    [{ event: "pg.order.completed", payload: {} }, "event"],
    [stateBody("subscription.cancelled", "sub_someone_else"), "not_our_mandate"],
    [{ event: "subscription.redemption.order.completed", payload: {} }, "no_order"],
    ["not json", "invalid_json"],
  ];
  for (const [body, ignored] of cases) {
    const h = harness();
    const res = await handlePhonePeWebhook(await post(body), h.deps);
    assertEquals(res.status, 200, ignored);
    assertEquals((await res.json()).ignored, ignored);
    assertEquals(h.stored.length, 0, ignored);
  }
});

Deno.test("a body over 64 KB is not read", async () => {
  const h = harness();
  const res = await handlePhonePeWebhook(await post("x".repeat(70_000)), h.deps);
  assertEquals((await res.json()).ignored, "too_large");
  assertEquals(h.stored.length, 0);
});

// ---------------------------------------------------------------------------------------------
// The work
// ---------------------------------------------------------------------------------------------

const OWNER: MandateOwner = { userId: "u1", phone: "9999999999", onProfile: true, profileStatus: "trial" };

function processDeps(state: StateOutcome | Error = "applied", owner: MandateOwner | null = OWNER) {
  const calls: string[] = [];
  const deps: ProcessDeps = {
    nudgeDebit: (orderId) => {
      calls.push(`nudge:${orderId}`);
      return Promise.resolve(1);
    },
    loadMandateOwner: (id) => {
      calls.push(`owner:${id}`);
      return Promise.resolve(owner);
    },
    processSetup: (_o, id) => {
      calls.push(`setup:${id}`);
      return Promise.resolve({ state: "paid" });
    },
    applyState: (_o, id) => {
      calls.push(`state:${id}`);
      return state instanceof Error ? Promise.reject(state) : Promise.resolve(state);
    },
  };
  return { deps, calls };
}

function event(route: WebhookEvent["route"], overrides: Partial<WebhookEvent> = {}): WebhookEvent {
  return { id: 9, event: "e", route, merchantOrderId: "o9", merchantSubscriptionId: MANDATE, attempts: 0, ...overrides };
}

Deno.test("work: the same steps as the webhook did before answering", async () => {
  const debit = processDeps();
  assertEquals(await processWebhookEvent(event("debit"), debit.deps), { kind: "done", outcome: "debit_nudged:1" });
  assertEquals(debit.calls, ["nudge:o9"]);

  const setup = processDeps();
  assertEquals(await processWebhookEvent(event("setup"), setup.deps), { kind: "done", outcome: "setup:paid" });
  assertEquals(setup.calls, [`owner:${MANDATE}`, `setup:${MANDATE}`]);

  const state = processDeps("applied");
  assertEquals(await processWebhookEvent(event("state"), state.deps), { kind: "done", outcome: "state:applied" });
  assertEquals(state.calls, [`owner:${MANDATE}`, `state:${MANDATE}`]);
});

Deno.test("work: a mandate PhonePe is still changing is tried again (it used to be a 500)", async () => {
  const { deps } = processDeps("in_progress");
  assertEquals(await processWebhookEvent(event("state"), deps), { kind: "retry", reason: "in_progress" });
});

Deno.test("work: a failed step is tried again, with its reason", async () => {
  const { deps } = processDeps(new Error("PhonePe subscription status failed (503): busy"));
  const result = await processWebhookEvent(event("state"), deps);
  assertEquals(result, { kind: "retry", reason: "PhonePe subscription status failed (503): busy" });
});

Deno.test("work: unknown or foreign mandates are done, not retried", async () => {
  assertEquals(await processWebhookEvent(event("state"), processDeps("applied", null).deps), { kind: "done", outcome: "unknown_mandate" });
  assertEquals(
    await processWebhookEvent(event("state", { merchantSubscriptionId: "sub_x" }), processDeps().deps),
    { kind: "done", outcome: "not_our_mandate" },
  );
  assertEquals(await processWebhookEvent(event("debit", { merchantOrderId: null }), processDeps().deps), { kind: "done", outcome: "no_order" });
});

Deno.test("retries wait 2, 5, 10, 20, 30 minutes, then an hour", () => {
  assertEquals([0, 1, 2, 3, 4, 5, 6, 19].map(retryDelaySeconds), [120, 120, 300, 600, 1200, 1800, 3600, 3600]);
});

Deno.test("the row after a try: done, or due again; the try was counted when it began", () => {
  const now = Date.parse("2026-12-24T00:00:00Z");
  const done: EventResult = { kind: "done", outcome: "state:applied" };
  assertEquals(resultFields(event("state", { attempts: 3 }), done, now), {
    processed_at: "2026-12-24T00:00:00.000Z",
    outcome: "state:applied",
    last_error: null,
  });
  // The webhook's own try (1) failing: due again in 2 minutes; the third try failing: in 10.
  assertEquals(resultFields(event("state", { attempts: 1 }), { kind: "retry", reason: "in_progress" }, now), {
    next_attempt_at: "2026-12-24T00:02:00.000Z",
    last_error: "in_progress",
  });
  assertEquals(resultFields(event("state", { attempts: 3 }), { kind: "retry", reason: "x" }, now).next_attempt_at, "2026-12-24T00:10:00.000Z");
});

// ---------------------------------------------------------------------------------------------
// Saving the event
// ---------------------------------------------------------------------------------------------

/** A stand-in for client.from(t).insert(row).select(cols).abortSignal(s).maybeSingle(). */
function insertClient(answer: { data: unknown; error: { code?: string; message: string } | null }) {
  const seen: { table?: string; row?: Record<string, unknown>; signal?: AbortSignal } = {};
  const chain = {
    insert(row: Record<string, unknown>) {
      seen.row = row;
      return chain;
    },
    select: () => chain,
    abortSignal(signal: AbortSignal) {
      seen.signal = signal;
      return chain;
    },
    maybeSingle: () => Promise.resolve(answer),
  };
  const client = {
    from(table: string) {
      seen.table = table;
      return chain;
    },
  };
  // deno-lint-ignore no-explicit-any
  return { client: client as any, seen };
}

const NEW_EVENT: NewWebhookEvent = {
  bodySha256: "abc",
  event: "subscription.cancelled",
  route: "state",
  merchantOrderId: null,
  merchantSubscriptionId: MANDATE,
};

Deno.test("a saved event counts as the webhook's first try, due for the job only after 5 minutes", async () => {
  const row = { id: 4, event: "subscription.cancelled", route: "state", merchant_order_id: null, merchant_subscription_id: MANDATE, attempts: 1 };
  const { client, seen } = insertClient({ data: row, error: null });
  const before = Date.now();
  const result = await storeEvent(client, NEW_EVENT);
  assertEquals(result, {
    kind: "inserted",
    event: { id: 4, event: "subscription.cancelled", route: "state", merchantOrderId: null, merchantSubscriptionId: MANDATE, attempts: 1 },
  });
  assertEquals(seen.table, "phonepe_webhook_events");
  assertEquals(seen.row?.attempts, 1);
  assertEquals(seen.row?.body_sha256, "abc");
  const due = Date.parse(seen.row?.next_attempt_at as string) - before;
  assert(due >= 300_000 && due < 302_000, `due in ${due} ms`);
  assert(seen.signal instanceof AbortSignal);
});

Deno.test("the waiting-copy unique index (23505) is a duplicate; any other error throws for a 500", async () => {
  assertEquals(await storeEvent(insertClient({ data: null, error: { code: "23505", message: "dup" } }).client, NEW_EVENT), { kind: "duplicate" });
  await assertRejects(() => storeEvent(insertClient({ data: null, error: { code: "", message: "AbortError" } }).client, NEW_EVENT), Error, "AbortError");
  await assertRejects(() => storeEvent(insertClient({ data: null, error: null }).client, NEW_EVENT), Error, "no row");
});

// ---------------------------------------------------------------------------------------------
// Settings in memory
// ---------------------------------------------------------------------------------------------

Deno.test("settings are read once per 5 minutes; after that the old copy answers while a new one loads", async () => {
  let clock = 0;
  let loads = 0;
  let fail = false;
  const get = cachedConfigMap(() => {
    loads += 1;
    return fail ? Promise.reject(new Error("down")) : Promise.resolve({ phonepe_webhook_username: `v${loads}` });
  }, () => clock);
  assertEquals(await get(), { phonepe_webhook_username: "v1" });
  clock = 299_000;
  assertEquals(await get(), { phonepe_webhook_username: "v1" });
  assertEquals(loads, 1);
  clock = 300_000;
  assertEquals(await get(), { phonepe_webhook_username: "v1" }); // old copy at once, load started
  await Promise.resolve();
  assertEquals(loads, 2);
  assertEquals(await get(), { phonepe_webhook_username: "v2" });
  fail = true;
  clock = 700_000;
  assertEquals(await get(), { phonepe_webhook_username: "v2" });
  await new Promise((r) => setTimeout(r, 0));
  assertEquals(await get(), { phonepe_webhook_username: "v2" }); // a failed load keeps the copy
});

Deno.test("an old copy never waits for a slow database", async () => {
  let clock = 0;
  let slow = false;
  const get = cachedConfigMap(
    () => slow ? new Promise<Record<string, string>>(() => {}) : Promise.resolve({ k: "v1" }),
    () => clock,
  );
  assertEquals(await get(), { k: "v1" });
  slow = true;
  clock = 400_000;
  const started = Date.now();
  assertEquals(await get(), { k: "v1" });
  assertEquals(await get(), { k: "v1" });
  assert(Date.now() - started < 100);
});

Deno.test("a new worker waits for settings at most the load time limit", async () => {
  const get = cachedConfigMap(() => new Promise<Record<string, string>>(() => {}), Date.now, 300_000, 50);
  const started = Date.now();
  await assertRejects(() => get(), Error, "app_config: no answer in 50 ms");
  assert(Date.now() - started < 1_000);
});

Deno.test("requests at the same time share one settings read", async () => {
  let loads = 0;
  let release: (map: Record<string, string>) => void = () => {};
  const get = cachedConfigMap(() => {
    loads += 1;
    return new Promise((resolve) => (release = resolve));
  });
  const both = Promise.all([get(), get(), get()]);
  release({ k: "v" });
  assertEquals(await both, [{ k: "v" }, { k: "v" }, { k: "v" }]);
  assertEquals(loads, 1);
});

Deno.test("settings never read at all: the error is passed on", async () => {
  const get = cachedConfigMap(() => Promise.reject(new Error("down")));
  await assertRejects(() => get(), Error, "down");
});

Deno.test("work: a setup PhonePe could not confirm yet is tried again, a declined one is done", async () => {
  const pending = { ...processDeps().deps, processSetup: () => Promise.resolve({ state: "pending" }) };
  assertEquals(await processWebhookEvent(event("setup"), pending), { kind: "retry", reason: "setup_pending" });
  const failed = { ...processDeps().deps, processSetup: () => Promise.resolve({ state: "failed" }) };
  assertEquals(await processWebhookEvent(event("setup"), failed), { kind: "done", outcome: "setup:failed" });
});
