// Cashfree's controlled on-demand debit calls (Subscriptions API 2026-01-01), behind the gateway
// interface. These are the calls on-demand-debits made itself up to v2 (2026-12-29), moved here
// unchanged: same paths, bodies, API versions and idempotency keys (cashfree.test.ts pins each).

import type { ResolvedAppConfig } from "../app_config.ts";
import { cashfreeCall, type CashfreeCallResult } from "../cashfree.ts";
import { attemptOutcome, CONTROLLED_API_VERSION, mandateVerdict } from "../on_demand.ts";
import type { AttemptStatus, DebitGateway, DebitRef, GatewayResult } from "./types.ts";

/** A controlled notice or execution, as Cashfree answers for either. */
interface ControlledAttempt {
  notification_status?: string;
  execution_status?: string;
  execution_completed_time?: string | null;
  notification_failure_details?: { failure_reason?: string | null } | null;
  failure_details?: { failure_reason?: string | null } | null;
}

function result<T>(call: CashfreeCallResult<unknown>, value: T | null): GatewayResult<T> {
  return { ok: call.ok, status: call.status, error: call.error, value: call.ok ? value : null };
}

function noticeAttempt(payload: ControlledAttempt | null): AttemptStatus {
  return {
    outcome: attemptOutcome(payload?.notification_status),
    status: payload?.notification_status ?? null,
    failureReason: payload?.notification_failure_details?.failure_reason ?? null,
    completedAt: null,
  };
}

function debitAttempt(payload: ControlledAttempt | null): AttemptStatus {
  const outcome = attemptOutcome(payload?.execution_status);
  return {
    outcome,
    status: payload?.execution_status ?? null,
    failureReason: payload?.failure_details?.failure_reason ?? null,
    completedAt: outcome === "done" ? payload?.execution_completed_time ?? null : null,
  };
}

function paymentPath(ref: DebitRef, kind: "notifications" | "executions", id: string | null): string {
  return `/subscriptions/payments/${encodeURIComponent(ref.paymentId)}/controlled/${kind}/${
    encodeURIComponent(id ?? "")
  }`;
}

export function cashfreeDebitGateway(config: ResolvedAppConfig): DebitGateway {
  const controlled = <T>(method: string, path: string, body?: unknown, idempotencyKey?: string) =>
    cashfreeCall<T>(config, method, path, { body, idempotencyKey, apiVersion: CONTROLLED_API_VERSION });

  return {
    name: "cashfree",

    async mandateStatus(mandateId) {
      // The default API version, as before: the subscription read is not a controlled call.
      const call = await cashfreeCall<{ subscription_status?: string }>(
        config,
        "GET",
        `/subscriptions/${encodeURIComponent(mandateId)}`,
      );
      const status = (call.payload?.subscription_status ?? "UNKNOWN").toUpperCase();
      return result(call, { status, verdict: mandateVerdict(status) });
    },

    async sendNotice(request) {
      const call = await controlled<ControlledAttempt>("POST", "/subscriptions/pay/controlled/notify-mandate", {
        subscription_id: request.mandateId,
        payment_id: request.paymentId,
        notification_id: request.noticeId,
        payment_amount: request.amount,
        payment_schedule_date: request.scheduleDate,
        payment_remarks: request.remarks,
      }, request.noticeId);
      return result(call, { status: call.payload?.notification_status ?? null });
    },

    async noticeStatus(ref) {
      const call = await controlled<ControlledAttempt>("GET", paymentPath(ref, "notifications", ref.noticeId));
      return result(call, noticeAttempt(call.payload));
    },

    async executeDebit(ref) {
      const call = await controlled<ControlledAttempt>("POST", "/subscriptions/pay/controlled/execute-mandate", {
        payment_id: ref.paymentId,
        execution_id: ref.executionId,
      }, ref.executionId);
      return result<null>(call, null);
    },

    async debitStatus(ref) {
      const call = await controlled<ControlledAttempt>("GET", paymentPath(ref, "executions", ref.executionId));
      return result(call, debitAttempt(call.payload));
    },
  };
}
