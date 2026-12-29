// PhonePe webhook events not finished after the answer. Ported from CashAlert. Called every 2 minutes
// by run_phonepe_webhook_retry (only when something is waiting) with debit_cron_secret in
// x-cron-secret. Takes up to 25 due events from phonepe_webhook_events and does exactly what the
// webhook does after answering; each is done, or due again later (2, 5, 10, 20, 30 minutes, then
// hourly; until 3 days after the event or 80 tries, then marked "abandoned" and logged as a warning).
// Rows done or abandoned are removed after 30 days.
//
// Owner only, by hand: {"repair": {"dry_run": true, "limit": 100, "after": "<subscription id>"}}
// reads PhonePe's state of the current mandate of users in trial or active on PhonePe, in
// subscription-id order from [after]: state events lost while the webhook was blocked
// (it happened to CashAlert on 20 and 23 Dec 2026). Cancelled or revoked ones are "changes"; paused or expired ones are listed in "review" and
// never applied (checked by hand). Dry run is the default. "dry_run": false applies the changes as
// the webhook would (applyPhonePeState: status event, access, Mixpanel) and also needs
// x-repair-secret equal to the edge-function secret PHONEPE_REPAIR_SECRET, set only for the repair
// and removed after. Answers "next_after" for the next page; "stuck_at" names a mandate PhonePe did
// not answer for (send it as "after" to skip it).

import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { createServiceClient, loadConfigMap, type ResolvedAppConfig, resolveAppConfig } from "../_shared/app_config.ts";
import { timingSafeEqual } from "../_shared/cashfree.ts";
import { checkCronSecret } from "../_shared/cron_auth.ts";
import { loadPhonePeConfig, type PhonePeConfig, phonepeCall } from "../_shared/gateway/phonepe.ts";
import { applyPhonePeState, loadMandateOwner } from "../_shared/gateway/phonepe_flow.ts";
import { parseRepairRequest, type RepairRequest, repairVerdict } from "../_shared/gateway/phonepe_repair.ts";
import {
  eventFromRow,
  type EventRow,
  liveProcessDeps,
  processWebhookEvent,
  recordResult,
  workConfig,
} from "../_shared/gateway/phonepe_webhook.ts";
import { logPayment, logPaymentError } from "../_shared/logger.ts";

const FN = "phonepe-webhook-retry";
const BATCH = 25;
const STOP_AFTER_MS = 40_000;
/** A claimed event is not taken again by an overlapping run for this long. */
const CLAIM_SECONDS = 300;
const KEEP_DONE_DAYS = 30;
const PHONEPE_TIMEOUT_MS = 8_000;

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return jsonResponse({ error: "Method not allowed" }, 405);
  const startedAt = Date.now();
  try {
    const client = createServiceClient();
    const auth = await checkCronSecret(client, req);
    if (auth === "not_configured") return jsonResponse({ error: "debit_cron_secret is not set" }, 503);
    if (auth === "refused") return jsonResponse({ error: "Unauthorised" }, 401);
    const map = await loadConfigMap(client);
    const phonepe = loadPhonePeConfig(map);
    if (!phonepe) return jsonResponse({ ok: true, skipped: "phonepe_not_configured" });

    const parsed: unknown = await req.json().catch(() => null);
    const body = parsed && typeof parsed === "object" ? parsed as Record<string, unknown> : {};
    if (body.repair !== undefined) {
      const request = parseRepairRequest(body.repair);
      if (!request) return jsonResponse({ error: "repair: limit 1-200, after a subscription id or empty" }, 400);
      if (!request.dryRun) {
        const repairSecret = Deno.env.get("PHONEPE_REPAIR_SECRET") ?? "";
        if (!repairSecret || !timingSafeEqual(req.headers.get("x-repair-secret") ?? "", repairSecret)) {
          return jsonResponse({ error: "A live repair needs x-repair-secret (PHONEPE_REPAIR_SECRET)" }, 403);
        }
      }
      return jsonResponse(await repair(client, resolveAppConfig(map), phonepe, request, startedAt));
    }

    // 1. Events out of time or tries: marked abandoned, each logged.
    const { data: abandoned, error: abandonError } = await client.rpc("abandon_phonepe_webhook_events");
    if (abandonError) logPaymentError(FN, "abandon_failed", abandonError);
    for (const row of (abandoned ?? []) as Array<Record<string, unknown>>) {
      logPayment(FN, "abandoned", {
        id: row.id,
        event: row.event,
        subscriptionId: row.merchant_subscription_id,
        attempts: row.attempts,
        lastError: row.last_error,
      }, "warn");
    }

    // 2. Events whose time has come.
    const { data, error } = await client.rpc("claim_phonepe_webhook_events", { p_limit: BATCH, p_retry_seconds: CLAIM_SECONDS });
    if (error) throw new Error(`claim_phonepe_webhook_events: ${error.message}`);
    const due = ((data ?? []) as EventRow[]).map(eventFromRow);
    const deps = liveProcessDeps(client, workConfig(() => Promise.resolve(map)));
    const summary: Record<string, number> = { due: due.length, abandoned: (abandoned ?? []).length };
    for (const event of due) {
      if (Date.now() - startedAt > STOP_AFTER_MS) break;
      try {
        const result = await processWebhookEvent(event, deps);
        await recordResult(client, event, result);
        summary[result.kind] = (summary[result.kind] ?? 0) + 1;
        const done = result.kind === "done";
        logPayment(FN, done ? "processed" : "will_retry", {
          id: event.id,
          event: event.event,
          subscriptionId: event.merchantSubscriptionId,
          attempts: event.attempts,
          ...(done ? { outcome: result.outcome } : { reason: result.reason }),
        }, done ? "info" : "warn");
      } catch (eventError) {
        summary.errors = (summary.errors ?? 0) + 1;
        logPaymentError(FN, "event_failed", eventError, { id: event.id });
      }
    }

    // 3. Rows done or abandoned long ago.
    const { error: cleanError } = await client
      .from("phonepe_webhook_events")
      .delete()
      .lt("processed_at", new Date(Date.now() - KEEP_DONE_DAYS * 86_400_000).toISOString());
    if (cleanError) logPaymentError(FN, "cleanup_failed", cleanError);

    const result = { ok: true, ...summary, ms: Date.now() - startedAt };
    logPayment(FN, "completed", result);
    return jsonResponse(result);
  } catch (error) {
    logPaymentError(FN, "failed", error);
    return jsonResponse({ error: (error as Error).message }, 500);
  }
});

interface ProfileRow {
  cashfree_subscription_id: string;
  subscription_status: string;
}

/** One page of the one-time repair (see the header). */
async function repair(
  client: SupabaseClient,
  config: ResolvedAppConfig,
  phonepe: PhonePeConfig,
  request: RepairRequest,
  startedAt: number,
): Promise<Record<string, unknown>> {
  const { data, error } = await client
    .from("profiles")
    .select("cashfree_subscription_id, subscription_status")
    .like("cashfree_subscription_id", "pp\\_%")
    .in("subscription_status", ["trial", "active"])
    .gt("cashfree_subscription_id", request.after)
    .order("cashfree_subscription_id", { ascending: true })
    .limit(request.limit);
  if (error) throw new Error(`profiles: ${error.message}`);
  const rows = (data ?? []) as ProfileRow[];

  const counts: Record<string, number> = { read: 0 };
  const changes: Array<Record<string, unknown>> = [];
  const review: Array<Record<string, unknown>> = [];
  let nextAfter = request.after;
  let stoppedEarly = false;
  let stuck: { subscriptionId: string; status: number } | null = null;
  for (const row of rows) {
    if (Date.now() - startedAt > STOP_AFTER_MS) {
      stoppedEarly = true;
      break;
    }
    const mandateId = row.cashfree_subscription_id;
    const call = await phonepeCall<{ state?: string }>(
      phonepe,
      "GET",
      `/subscriptions/v2/${encodeURIComponent(mandateId)}/status`,
      undefined,
      PHONEPE_TIMEOUT_MS,
    );
    const verdict = repairVerdict(call.ok, call.status, call.payload?.state);
    counts.read += 1;
    counts[verdict.kind] = (counts[verdict.kind] ?? 0) + 1;
    if (verdict.kind === "unreadable") {
      // Stop here: the next page starts with this mandate again (or "after" it, to skip it).
      stoppedEarly = true;
      stuck = { subscriptionId: mandateId, status: call.status };
      break;
    }
    nextAfter = mandateId;
    if (verdict.kind === "review") {
      review.push({ subscriptionId: mandateId, status: row.subscription_status, phonepeState: verdict.state });
      continue;
    }
    if (verdict.kind !== "changed") continue;
    const change: Record<string, unknown> = {
      subscriptionId: mandateId,
      status: row.subscription_status,
      phonepeState: verdict.state,
    };
    if (!request.dryRun) {
      try {
        const owner = await loadMandateOwner(client, mandateId);
        change.applied = owner
          ? await applyPhonePeState(client, config, phonepe, mandateId, owner)
          : "unknown_mandate";
      } catch (applyError) {
        change.applied = "error";
        logPaymentError(FN, "repair_apply_failed", applyError, { subscriptionId: mandateId });
      }
    }
    changes.push(change);
  }
  const finished = !stoppedEarly && rows.length < request.limit;
  logPayment(FN, "repair", {
    dryRun: request.dryRun,
    ...counts,
    changes: changes.length,
    review: review.length,
    nextAfter,
    stuckAt: stuck?.subscriptionId ?? null,
    finished,
  });
  return {
    ok: true,
    dry_run: request.dryRun,
    ...counts,
    changes,
    review,
    next_after: nextAfter,
    stuck_at: stuck?.subscriptionId ?? null,
    stuck_status: stuck?.status ?? null,
    finished,
  };
}
