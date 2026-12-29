// PhonePe's webhook for Autopay (docs/PHONEPE_PLAN.md). Ported from CashAlert. Set in PhonePe's dashboard (Developer
// Settings > Webhook) with the username and password in app_config phonepe_webhook_username and
// phonepe_webhook_password; PhonePe sends Authorization = SHA-256 of "username:password".
//
// It answers at once: the event is saved in phonepe_webhook_events and the work is done
// after the answer; phonepe-webhook-retry picks up anything not finished. PhonePe blocks a URL that
// answers slower than 5 s. See _shared/gateway/phonepe_webhook.ts.
//
// The body is only used to find which of our mandates or debits it is about; what happened is always
// read from PhonePe's API, so a forged or replayed call can never grant access or record money.
//   subscription.setup.order.*              the mandate's first charge: recorded as verify does
//   subscription.redemption.order.*,
//   subscription.notification.failed        the debit row is read by on-demand-debits' next run
//   subscription.paused|unpaused|cancelled|revoked   as cashfree-webhook's status changes
// Anything else gets 200 and is ignored. 500 only when the event could not be saved, so PhonePe
// sends it again.

import { createServiceClient, loadConfigMap } from "../_shared/app_config.ts";
import { loadPhonePeConfig } from "../_shared/gateway/phonepe.ts";
import {
  cachedConfigMap,
  handlePhonePeWebhook,
  liveProcessDeps,
  processWebhookEvent,
  recordResult,
  storeEvent,
  type WebhookEvent,
  workConfig,
} from "../_shared/gateway/phonepe_webhook.ts";
import { logPayment, logPaymentError } from "../_shared/logger.ts";

const FN = "phonepe-webhook";

// One per worker: a warm worker answers without reading app_config.
const client = createServiceClient();
const configMap = cachedConfigMap(() => loadConfigMap(client));
const processDeps = liveProcessDeps(client, workConfig(configMap));

function background(work: Promise<unknown>): void {
  const runtime = (globalThis as { EdgeRuntime?: { waitUntil(promise: Promise<unknown>): void } }).EdgeRuntime;
  if (runtime) {
    runtime.waitUntil(work);
  } else {
    // The work still runs while the worker lives; the saved row is retried if it does not finish.
    logPayment(FN, "no_wait_until", {}, "warn");
  }
}

async function processAfterAnswer(event: WebhookEvent): Promise<void> {
  try {
    const result = await processWebhookEvent(event, processDeps);
    await recordResult(client, event, result);
    const done = result.kind === "done";
    logPayment(FN, done ? "processed" : "will_retry", {
      id: event.id,
      event: event.event,
      subscriptionId: event.merchantSubscriptionId,
      ...(done ? { outcome: result.outcome } : { reason: result.reason }),
    }, done ? "info" : "warn");
  } catch (error) {
    // The row stays due: phonepe-webhook-retry takes it.
    logPaymentError(FN, "process_failed", error, { id: event.id });
  }
}

Deno.serve((req) =>
  handlePhonePeWebhook(req, {
    phonepeConfig: async () => loadPhonePeConfig(await configMap()),
    store: (event) => storeEvent(client, event),
    process: processAfterAnswer,
    background,
    log: (step, data = {}, level = "info") => logPayment(FN, step, data, level),
    logError: (step, error) => logPaymentError(FN, step, error),
  })
);
