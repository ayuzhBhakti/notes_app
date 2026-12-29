// The PhonePe sweep: records PhonePe trials paid while both the app and the webhook missed them.
// Ported from CashAlert. Every five minutes from the database job
// (run_phonepe_sync). Each run reads up to 50 PhonePe setups still 'created' 5 to 35 minutes after
// checkout (phonepe_setups_to_check), at most once every 10 minutes each, and records what PhonePe
// says (paid: the trial; failed: a declined trial).
//
// For the database job and the owner, not for the app: send debit_cron_secret from app_config in
// the x-cron-secret header. {"dry_run": true} lists what would be read and reads nothing.

import { createServiceClient, loadConfigMap, resolveAppConfig } from "../_shared/app_config.ts";
import { checkCronSecret } from "../_shared/cron_auth.ts";
import { loadPhonePeConfig } from "../_shared/gateway/phonepe.ts";
import { claimMandateCheck, processPhonePeSetup } from "../_shared/gateway/phonepe_flow.ts";
import { logPayment, logPaymentError } from "../_shared/logger.ts";

const FN = "sync-phonepe-mandates";
const BATCH = 50;
const STOP_AFTER_MS = 40_000;
const PHONEPE_TIMEOUT_MS = 8_000;
/** The same 10 minutes as phonepe_setups_to_check, so a slow run and the next never both ask. */
const MIN_SECONDS_BETWEEN_CHECKS = 9 * 60;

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

    const configMap = await loadConfigMap(client);
    const phonepe = loadPhonePeConfig(configMap);
    if (!phonepe) return jsonResponse({ ok: true, skipped: "phonepe_not_configured" });
    const body = await req.json().catch(() => ({})) as { dry_run?: unknown };

    const { data, error } = await client.rpc("phonepe_setups_to_check", { p_limit: BATCH });
    if (error) throw new Error(`phonepe_setups_to_check: ${error.message}`);
    const due = (data ?? []) as Array<{ subscription_id: string; user_id: string; phone: string | null }>;
    if (body.dry_run === true) return jsonResponse({ ok: true, dry_run: true, due: due.map((row) => row.subscription_id) });
    if (due.length === 0) return jsonResponse({ ok: true, due: 0 });

    const config = resolveAppConfig(configMap);
    const summary: Record<string, number> = { due: due.length };
    for (const row of due) {
      if (Date.now() - startedAt > STOP_AFTER_MS) break;
      try {
        if (!(await claimMandateCheck(client, row.subscription_id, MIN_SECONDS_BETWEEN_CHECKS))) {
          summary.skipped = (summary.skipped ?? 0) + 1;
          continue;
        }
        const outcome = await processPhonePeSetup(client, config, phonepe, {
          userId: row.user_id,
          phone: row.phone,
          mandateId: row.subscription_id,
          timeoutMs: PHONEPE_TIMEOUT_MS,
        });
        summary[outcome.state] = (summary[outcome.state] ?? 0) + 1;
        if (outcome.recorded) {
          summary.recorded = (summary.recorded ?? 0) + 1;
          logPayment(FN, "setup_recorded_by_sweep", { userId: row.user_id, subscriptionId: row.subscription_id, state: outcome.state }, "warn");
        }
      } catch (rowError) {
        summary.errors = (summary.errors ?? 0) + 1;
        logPaymentError(FN, "setup_check_failed", rowError, { subscriptionId: row.subscription_id });
      }
    }
    const result = { ok: true, ...summary, ms: Date.now() - startedAt };
    logPayment(FN, "completed", result);
    return jsonResponse(result);
  } catch (error) {
    logPaymentError(FN, "failed", error);
    return jsonResponse({ error: (error as Error).message }, 500);
  }
});
