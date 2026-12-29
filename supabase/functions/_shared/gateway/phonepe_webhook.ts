// PhonePe's webhook answers at once and does its work afterwards (docs/PHONEPE_PLAN.md). Ported from
// CashAlert (../cash_alert, _shared/gateway/phonepe_webhook.ts): carry its fixes across.
//
// PhonePe blocks a webhook URL that answers slower than 5 s. The webhook used to read PhonePe's API
// and write the database before answering, so CashAlert's slow database (December 2026) got the URL
// blocked and lost cancels and pauses.
//
// Now, in the request:   password check (settings cached in memory), one small row in
//                        phonepe_webhook_events, then 200 (500 if the row could not be saved, so
//                        PhonePe sends it again, as before).
// After the answer:      the same work as before (processWebhookEvent), and the row marked done
//                        or due again later.
// phonepe-webhook-retry: every 2 minutes, every row not done whose time has come (claimed with
//                        claim_phonepe_webhook_events), so nothing is lost if the background work
//                        fails, PhonePe is slow or the mandate is still changing.
// Nothing else is trusted from the body: what happened is always read from PhonePe's API.

import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { type AppConfigMap, type ResolvedAppConfig, resolveAppConfig } from "../app_config.ts";
import {
  isPhonePeWebhookAuthorised,
  loadPhonePeConfig,
  type PhonePeConfig,
  phonepeWebhookRoute,
  type PhonePeWebhookRoute,
  readPhonePeWebhook,
} from "./phonepe.ts";
import {
  applyPhonePeState,
  loadMandateOwner,
  type MandateOwner,
  nudgeDebit,
  processPhonePeSetup,
  type StateOutcome,
} from "./phonepe_flow.ts";

// PhonePe blocks a URL that answers slower than 5 s. The two waits on the database before the answer
// are bounded so that even a cold worker on a slow database answers (or fails, so PhonePe resends)
// in about 4 s: the settings read (only when the worker has none) and the saving of the event.
/** The saving of the event. */
export const STORE_TIMEOUT_MS = 2_500;
/** The settings read when a worker has no copy yet; an older copy is used while a new one loads. */
export const CONFIG_LOAD_TIMEOUT_MS = 1_500;
/** Settings (and the webhook password) are read again after this long. */
export const CONFIG_TTL_MS = 5 * 60 * 1000;
/**
 * The retry job leaves a new event to the webhook's own background work for this long, and a claimed
 * event to the run that claimed it (CLAIM_SECONDS in phonepe-webhook-retry), so one event is not
 * worked on twice at once.
 */
export const FIRST_RETRY_SECONDS = 300;
/** Tries end at this many or 3 days after the event, whichever is first (then "abandoned"). */
export const MAX_ATTEMPTS = 80;
/** No body is that large; a bigger one is refused before it is read. */
export const MAX_BODY_BYTES = 64 * 1024;
/** The longest id the table keeps (its check constraints). */
export const MAX_ID_LENGTH = 120;

export type EventRoute = Exclude<PhonePeWebhookRoute, "ignore">;

export interface WebhookEvent {
  id: number;
  event: string;
  route: EventRoute;
  merchantOrderId: string | null;
  merchantSubscriptionId: string | null;
  /** Tries made so far, counting the one under way (the webhook's own, or the job's claim). */
  attempts: number;
}

export interface NewWebhookEvent {
  bodySha256: string;
  event: string;
  route: EventRoute;
  merchantOrderId: string | null;
  merchantSubscriptionId: string | null;
}

/** inserted: a new row to work on now. duplicate: the same body is already waiting to be worked on. */
export type StoreResult = { kind: "inserted"; event: WebhookEvent } | { kind: "duplicate" };

export type EventResult =
  | { kind: "done"; outcome: string }
  | { kind: "retry"; reason: string };

type Log = (step: string, data?: Record<string, unknown>, level?: "info" | "warn") => void;

// ---------------------------------------------------------------------------------------------
// The request
// ---------------------------------------------------------------------------------------------

export interface WebhookDeps {
  /** PhonePe settings with the webhook username and password; null when not set up. */
  phonepeConfig(): Promise<PhonePeConfig | null>;
  store(event: NewWebhookEvent): Promise<StoreResult>;
  /** The work for one event, after the answer. Never throws. */
  process(event: WebhookEvent): Promise<void>;
  /** Keeps the worker alive for [work] after the answer (EdgeRuntime.waitUntil). */
  background(work: Promise<unknown>): void;
  log: Log;
  logError(step: string, error: unknown): void;
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}

export async function sha256Hex(text: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

export function isOurMandate(id: string | null): id is string {
  return !!id && /^pp_[0-9a-f]+_\d{13}$/.test(id);
}

/**
 * The body as text, or null when it is larger than [MAX_BODY_BYTES]. Reading stops there: this runs
 * before the password check, so a stranger must not be able to fill the worker's memory.
 */
async function readCapped(req: Request): Promise<string | null> {
  if (!req.body) return "";
  const reader = req.body.getReader();
  const decoder = new TextDecoder();
  let text = "";
  let size = 0;
  for (let part = await reader.read(); !part.done; part = await reader.read()) {
    size += part.value.length;
    if (size > MAX_BODY_BYTES) {
      await reader.cancel();
      return null;
    }
    text += decoder.decode(part.value, { stream: true });
  }
  return text + decoder.decode();
}

export async function handlePhonePeWebhook(req: Request, deps: WebhookDeps): Promise<Response> {
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);
  try {
    // Before any answer: a refusal sent with the body unread sometimes never reached the caller.
    const raw = await readCapped(req);
    const phonepe = await deps.phonepeConfig();
    if (!phonepe || !phonepe.webhookUsername || !phonepe.webhookPassword) {
      deps.log("not_configured", {}, "warn");
      return json({ error: "Not configured" }, 503);
    }
    const authorised = await isPhonePeWebhookAuthorised(
      req.headers.get("Authorization"),
      phonepe.webhookUsername,
      phonepe.webhookPassword,
    );
    if (!authorised) {
      deps.log("unauthorised", {}, "warn");
      return json({ error: "Unauthorised" }, 401);
    }

    if (raw === null) {
      deps.log("too_large", {}, "warn");
      return json({ ok: true, ignored: "too_large" });
    }
    let body: unknown;
    try {
      body = JSON.parse(raw);
    } catch {
      // PhonePe would only send it again.
      deps.log("invalid_json", { length: raw.length }, "warn");
      return json({ ok: true, ignored: "invalid_json" });
    }
    const facts = readPhonePeWebhook(body);
    const route = phonepeWebhookRoute(facts.event);
    deps.log("event", { event: facts.event, route, orderId: facts.merchantOrderId, subscriptionId: facts.merchantSubscriptionId });
    if (route === "ignore") return json({ ok: true, ignored: "event" });
    if (route === "debit" && !facts.merchantOrderId) return json({ ok: true, ignored: "no_order" });
    if (route !== "debit" && !isOurMandate(facts.merchantSubscriptionId)) {
      return json({ ok: true, ignored: "not_our_mandate" });
    }
    if ((facts.merchantOrderId?.length ?? 0) > MAX_ID_LENGTH || (facts.merchantSubscriptionId?.length ?? 0) > MAX_ID_LENGTH) {
      // Not one of ours; the table could not keep it, and a 500 would be sent again for ever.
      deps.log("id_too_long", { event: facts.event }, "warn");
      return json({ ok: true, ignored: "id_too_long" });
    }

    const stored = await deps.store({
      bodySha256: await sha256Hex(raw),
      event: facts.event,
      route,
      merchantOrderId: facts.merchantOrderId,
      merchantSubscriptionId: facts.merchantSubscriptionId,
    });
    if (stored.kind === "duplicate") {
      deps.log("duplicate", { event: facts.event, subscriptionId: facts.merchantSubscriptionId });
      return json({ ok: true, duplicate: true });
    }
    deps.background(deps.process(stored.event));
    return json({ ok: true, queued: stored.event.id });
  } catch (error) {
    // Nothing was saved: PhonePe sends it again.
    deps.logError("failed", error);
    return json({ error: "Could not take the event; send again" }, 500);
  }
}

// ---------------------------------------------------------------------------------------------
// The work for one event (after the answer, and in the retry job)
// ---------------------------------------------------------------------------------------------

export interface ProcessDeps {
  nudgeDebit(merchantOrderId: string): Promise<number>;
  loadMandateOwner(mandateId: string): Promise<MandateOwner | null>;
  processSetup(owner: MandateOwner, mandateId: string): Promise<{ state: string }>;
  applyState(owner: MandateOwner, mandateId: string): Promise<StateOutcome>;
}

/**
 * What the webhook used to do before answering, for one saved event. "retry" when the mandate is
 * still changing at PhonePe (it used to answer 500 for PhonePe to send it again) or a step failed.
 */
export async function processWebhookEvent(event: WebhookEvent, deps: ProcessDeps): Promise<EventResult> {
  try {
    if (event.route === "debit") {
      if (!event.merchantOrderId) return { kind: "done", outcome: "no_order" };
      const rows = await deps.nudgeDebit(event.merchantOrderId);
      return { kind: "done", outcome: `debit_nudged:${rows}` };
    }
    const mandateId = event.merchantSubscriptionId;
    if (!isOurMandate(mandateId)) return { kind: "done", outcome: "not_our_mandate" };
    const owner = await deps.loadMandateOwner(mandateId);
    if (!owner) return { kind: "done", outcome: "unknown_mandate" };
    if (event.route === "setup") {
      const outcome = await deps.processSetup(owner, mandateId);
      // PhonePe says a setup ended, but could not be read (or has not caught up): ask again later.
      // Ours, not CashAlert's, which marks it done and leaves it to the sweep.
      if (outcome.state === "pending") return { kind: "retry", reason: "setup_pending" };
      return { kind: "done", outcome: `setup:${outcome.state}` };
    }
    const applied = await deps.applyState(owner, mandateId);
    if (applied === "in_progress") return { kind: "retry", reason: "in_progress" };
    return { kind: "done", outcome: `state:${applied}` };
  } catch (error) {
    return { kind: "retry", reason: (error instanceof Error ? error.message : String(error)).slice(0, 300) };
  }
}

/** Seconds until the next try after [attempts] tries: 2, 5, 10, 20, 30 minutes, then hourly. */
export function retryDelaySeconds(attempts: number): number {
  const ladder = [120, 300, 600, 1200, 1800];
  if (attempts < 1) return ladder[0];
  return attempts <= ladder.length ? ladder[attempts - 1] : 3600;
}

export interface WorkConfig {
  config: ResolvedAppConfig;
  phonepe: PhonePeConfig;
}

/** The process step wired to the database and PhonePe. */
export function liveProcessDeps(client: SupabaseClient, load: () => Promise<WorkConfig>): ProcessDeps {
  return {
    nudgeDebit: (orderId) => nudgeDebit(client, orderId),
    loadMandateOwner: (mandateId) => loadMandateOwner(client, mandateId),
    async processSetup(owner, mandateId) {
      const { config, phonepe } = await load();
      return processPhonePeSetup(client, config, phonepe, { userId: owner.userId, phone: owner.phone, mandateId });
    },
    async applyState(owner, mandateId) {
      const { config, phonepe } = await load();
      return applyPhonePeState(client, config, phonepe, mandateId, owner);
    },
  };
}

// ---------------------------------------------------------------------------------------------
// The table: phonepe_webhook_events (migration 20261229180000)
// ---------------------------------------------------------------------------------------------

export interface EventRow {
  id: number;
  event: string;
  route: EventRoute;
  merchant_order_id: string | null;
  merchant_subscription_id: string | null;
  attempts: number;
}

export function eventFromRow(row: EventRow): WebhookEvent {
  return {
    id: row.id,
    event: row.event,
    route: row.route,
    merchantOrderId: row.merchant_order_id,
    merchantSubscriptionId: row.merchant_subscription_id,
    attempts: row.attempts,
  };
}

/**
 * Saves a new event within [timeoutMs], counted as the webhook's first try. The same body while an
 * earlier copy still waits is a duplicate (that copy's work reads PhonePe's state then, which already
 * includes this one); once the copy is done, the same body is a new event. Throws otherwise.
 */
export async function storeEvent(
  client: SupabaseClient,
  event: NewWebhookEvent,
  timeoutMs = STORE_TIMEOUT_MS,
): Promise<StoreResult> {
  const { data, error } = await client
    .from("phonepe_webhook_events")
    .insert({
      body_sha256: event.bodySha256,
      event: event.event,
      route: event.route,
      merchant_order_id: event.merchantOrderId,
      merchant_subscription_id: event.merchantSubscriptionId,
      attempts: 1,
      next_attempt_at: new Date(Date.now() + FIRST_RETRY_SECONDS * 1000).toISOString(),
    })
    .select("id, event, route, merchant_order_id, merchant_subscription_id, attempts")
    .abortSignal(AbortSignal.timeout(timeoutMs))
    .maybeSingle<EventRow>();
  if (error?.code === "23505") return { kind: "duplicate" };
  if (error) throw new Error(`phonepe_webhook_events: ${error.message}`);
  if (!data) throw new Error("phonepe_webhook_events: no row returned");
  return { kind: "inserted", event: eventFromRow(data) };
}

/**
 * The columns written after a try: done, or due again after the backoff. The try itself was already
 * counted when it began (the insert, or the claim), so a failed write here never gives a free try.
 */
export function resultFields(event: WebhookEvent, result: EventResult, nowMs: number): Record<string, unknown> {
  if (result.kind === "done") {
    return { processed_at: new Date(nowMs).toISOString(), outcome: result.outcome, last_error: null };
  }
  return {
    next_attempt_at: new Date(nowMs + retryDelaySeconds(event.attempts) * 1000).toISOString(),
    last_error: result.reason,
  };
}

export async function recordResult(client: SupabaseClient, event: WebhookEvent, result: EventResult): Promise<void> {
  const { error } = await client
    .from("phonepe_webhook_events")
    .update(resultFields(event, result, Date.now()))
    .eq("id", event.id)
    .is("processed_at", null);
  if (error) throw new Error(`phonepe_webhook_events update: ${error.message}`);
}

// ---------------------------------------------------------------------------------------------
// Settings, kept in memory
// ---------------------------------------------------------------------------------------------

/** [promise], or an error after [ms] (the work itself is not stopped, only no longer waited for). */
export function withTimeout<T>(promise: Promise<T>, ms: number, what: string): Promise<T> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  const timeout = new Promise<never>((_, reject) => {
    timer = setTimeout(() => reject(new Error(`${what}: no answer in ${ms} ms`)), ms);
  });
  return Promise.race([promise, timeout]).finally(() => clearTimeout(timer));
}

/**
 * app_config per worker, so a warm webhook checks the password without the database:
 *   fresh copy (under [ttlMs])  returned at once
 *   older copy                  returned at once; a new one loads behind it (a failed load keeps it)
 *   no copy (a new worker)      loaded, waiting at most [loadTimeoutMs]; throws if it fails
 * Requests at the same time share one load.
 */
export function cachedConfigMap(
  load: () => Promise<AppConfigMap>,
  now: () => number = Date.now,
  ttlMs = CONFIG_TTL_MS,
  loadTimeoutMs = CONFIG_LOAD_TIMEOUT_MS,
): () => Promise<AppConfigMap> {
  let cached: { map: AppConfigMap; at: number } | null = null;
  let loading: Promise<AppConfigMap> | null = null;
  const refresh = (): Promise<AppConfigMap> => {
    loading ??= load()
      .then((map) => {
        cached = { map, at: now() };
        return map;
      })
      .finally(() => {
        loading = null;
      });
    return loading;
  };
  return () => {
    if (cached && now() - cached.at < ttlMs) return Promise.resolve(cached.map);
    if (cached) {
      refresh().catch(() => {}); // the older copy stays until a load succeeds
      return Promise.resolve(cached.map);
    }
    return withTimeout(refresh(), loadTimeoutMs, "app_config");
  };
}

/** Settings the work needs: PhonePe's from the cached map, the rest resolved as every path does. */
export function workConfig(configMap: () => Promise<AppConfigMap>): () => Promise<WorkConfig> {
  return async () => {
    const map = await configMap();
    const phonepe = loadPhonePeConfig(map);
    if (!phonepe) throw new Error("PhonePe is not configured");
    return { config: resolveAppConfig(map), phonepe };
  };
}
