// PhonePe Autopay (PG Subscriptions v2), docs/PHONEPE_PLAN.md. Ported from CashAlert
// (../cash_alert, _shared/gateway/phonepe.ts), live there since 2026-12: carry its fixes across.
//
// API reference: developer.phonepe.com/payment-gateway/autopay/api-integration/api-reference/*.
// A mandate is ON_DEMAND with a VARIABLE amount up to its period's price: we decide every debit.
// Each debit is a notice (POST /subscriptions/v2/notify) with autoDebit, after which PhonePe takes
// the money by itself about 24 h later and retries inside 48 h in NPCI's off-peak hours. Its
// merchantOrderId is our notice id, so one notice can never become two debits.
//
// Config: app_config rows phonepe_client_id, phonepe_client_secret, phonepe_client_version,
// phonepe_environment, phonepe_webhook_username, phonepe_webhook_password (else an edge-function
// secret of the same name in capitals). phonepe_environment must be the exact word "production"
// to take real money, as cashfree_environment must (unlike CashAlert, where production is the default). Nothing here logs a secret, a phone number or an amount.

import { type AppConfigMap, getConfigValue } from "../app_config.ts";
import type { AttemptOutcome, AttemptStatus, DebitGateway, GatewayResult, MandateVerdict } from "./types.ts";

export type PhonePeEnvironment = "sandbox" | "production";

export interface PhonePeConfig {
  clientId: string;
  clientSecret: string;
  clientVersion: string;
  environment: PhonePeEnvironment;
  webhookUsername: string;
  webhookPassword: string;
  /** targetApp when the app names no UPI app. */
  defaultUpiApp: string;
}

const HOSTS: Record<PhonePeEnvironment, { token: string; api: string }> = {
  sandbox: {
    token: "https://api-preprod.phonepe.com/apis/pg-sandbox/v1/oauth/token",
    api: "https://api-preprod.phonepe.com/apis/pg-sandbox",
  },
  // The production token host is not the PG host (a known trap).
  production: {
    token: "https://api.phonepe.com/apis/identity-manager/v1/oauth/token",
    api: "https://api.phonepe.com/apis/pg",
  },
};

export const DEFAULT_UPI_APP = "com.phonepe.app";

/** PhonePe's config, or null when its client id or secret is not set (PhonePe is then off). */
export function loadPhonePeConfig(
  map: AppConfigMap,
  env: (key: string) => string | undefined = (key) => Deno.env.get(key),
): PhonePeConfig | null {
  // Trimmed: a pasted secret once carried a trailing space (BhaktiLok).
  const read = (key: string) => getConfigValue(map, key) || (env(key.toUpperCase()) ?? "").trim();
  const clientId = read("phonepe_client_id");
  const clientSecret = read("phonepe_client_secret");
  if (!clientId || !clientSecret) return null;
  const upiApp = read("phonepe_default_upi_app");
  return {
    clientId,
    clientSecret,
    clientVersion: read("phonepe_client_version") || "1",
    environment: read("phonepe_environment").toLowerCase() === "production" ? "production" : "sandbox",
    webhookUsername: read("phonepe_webhook_username"),
    webhookPassword: read("phonepe_webhook_password"),
    defaultUpiApp: isUpiAppPackage(upiApp) ? upiApp : DEFAULT_UPI_APP,
  };
}

// ---------------------------------------------------------------------------------------------
// Ids and amounts
// ---------------------------------------------------------------------------------------------

/** pp_<12 hex of the user id>_<epoch ms>: the same shape as Cashfree's ev_ ids, no phone in it. */
export function phonepeMandateId(userId: string, nowMs: number): string {
  return `pp_${userId.replace(/-/g, "").slice(0, 12)}_${nowMs}`;
}

/** When a pp_ mandate was opened, from its id, or null for any other id. */
export function phonepeMandateCreatedAt(mandateId: string): Date | null {
  const match = /^pp_[0-9a-f]+_(\d{13})$/.exec(mandateId);
  return match ? new Date(Number(match[1])) : null;
}

/** The mandate's setup order: one per mandate, so a webhook and verify find the same one. */
export function setupOrderId(mandateId: string): string {
  return `${mandateId}_s`;
}

/** The mandate a setup order belongs to, or null. */
export function mandateOfSetupOrder(orderId: string | null | undefined): string | null {
  const match = /^(pp_[0-9a-f]+_\d{13})_s$/.exec(orderId ?? "");
  return match ? match[1] : null;
}

/** PhonePe's merchant ids: letters, digits, _ and -, at most 63 characters. */
export function isPhonePeMerchantId(id: string): boolean {
  return /^[A-Za-z0-9_-]{1,63}$/.test(id);
}

export function isUpiAppPackage(value: unknown): value is string {
  return typeof value === "string" && value.length <= 100 &&
    /^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+$/.test(value);
}

export function paise(rupees: number): number {
  return Math.round(rupees * 100);
}

// ---------------------------------------------------------------------------------------------
// Calls
// ---------------------------------------------------------------------------------------------

export interface PhonePeCallResult<T> {
  ok: boolean;
  /** 0: no answer (network, time limit, no token). */
  status: number;
  payload: T | null;
  error: string | null;
}

const TOKEN_TIMEOUT_MS = 10_000;
const CALL_TIMEOUT_MS = 15_000;
const TOKEN_REFRESH_EARLY_MS = 5 * 60 * 1000;
const TOKEN_FALLBACK_LIFE_MS = 10 * 60 * 1000;

let cachedToken: { key: string; token: string; refreshAtMs: number } | null = null;

/** For tests: forget the cached token. */
export function resetPhonePeToken(): void {
  cachedToken = null;
}

async function accessToken(config: PhonePeConfig): Promise<string | null> {
  const key = `${config.environment}:${config.clientId}:${config.clientVersion}`;
  if (cachedToken && cachedToken.key === key && Date.now() < cachedToken.refreshAtMs) return cachedToken.token;
  try {
    const response = await fetch(HOSTS[config.environment].token, {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: new URLSearchParams({
        client_id: config.clientId,
        client_version: config.clientVersion,
        client_secret: config.clientSecret,
        grant_type: "client_credentials",
      }).toString(),
      signal: AbortSignal.timeout(TOKEN_TIMEOUT_MS),
    });
    const data = await response.json().catch(() => null) as { access_token?: string; expires_at?: number } | null;
    if (!response.ok || !data?.access_token) {
      cachedToken = null;
      return null;
    }
    const expiresAtMs = typeof data.expires_at === "number"
      ? data.expires_at * 1000
      : Date.now() + TOKEN_FALLBACK_LIFE_MS;
    cachedToken = {
      key,
      token: data.access_token,
      refreshAtMs: Math.max(Date.now() + 60_000, expiresAtMs - TOKEN_REFRESH_EARLY_MS),
    };
    return cachedToken.token;
  } catch {
    return null;
  }
}

/**
 * One PhonePe API call that never throws. A 401 drops the cached token and asks once more with a
 * new one (a revoked token would otherwise fail until it expires): a 401 means nothing was done.
 */
export async function phonepeCall<T>(
  config: PhonePeConfig,
  method: string,
  path: string,
  body?: unknown,
  timeoutMs = CALL_TIMEOUT_MS,
): Promise<PhonePeCallResult<T>> {
  for (let attempt = 0;; attempt++) {
    const token = await accessToken(config);
    if (!token) return { ok: false, status: 0, payload: null, error: "no PhonePe access token" };
    try {
      const response = await fetch(`${HOSTS[config.environment].api}${path}`, {
        method,
        headers: { "Content-Type": "application/json", Authorization: `O-Bearer ${token}` },
        body: body === undefined ? undefined : JSON.stringify(body),
        signal: AbortSignal.timeout(timeoutMs),
      });
      const payload = await response.json().catch(() => null) as Record<string, unknown> | null;
      if (response.status === 401 && attempt === 0) {
        cachedToken = null;
        continue;
      }
      if (response.ok) return { ok: true, status: response.status, payload: payload as T | null, error: null };
      const message = payload?.message ?? payload?.code ?? response.statusText;
      return {
        ok: false,
        status: response.status,
        payload: payload as T | null,
        error: String(message ?? "").slice(0, 300),
      };
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      return { ok: false, status: 0, payload: null, error: message.slice(0, 300) };
    }
  }
}

/**
 * PhonePe does not know this order (it never reached it): 400 ORDER_NOT_FOUND, as production
 * answered for an unknown id on 2026-12-01, or a 404. Any other 400 is not taken as "unknown".
 */
export function isUnknownOrder(call: PhonePeCallResult<unknown>): boolean {
  if (call.status === 404) return true;
  const code = (call.payload as { code?: unknown } | null)?.code;
  return call.status === 400 && typeof code === "string" && /NOT_FOUND/i.test(code);
}

// ---------------------------------------------------------------------------------------------
// Requests (pure)
// ---------------------------------------------------------------------------------------------

/** How long the user has to approve in the UPI app (PhonePe allows at most 15 minutes). */
export const SETUP_EXPIRES_MS = 14 * 60 * 1000;

export interface SetupInput {
  mandateId: string;
  /** Charged when the user approves: the trial. */
  firstAmount: number;
  /** The most one debit may take: the price of the mandate's period (month or week), never more. */
  periodAmount: number;
  upiApp: string;
  nowMs: number;
}

export function setupRequest(input: SetupInput) {
  return {
    merchantOrderId: setupOrderId(input.mandateId),
    amount: paise(input.firstAmount),
    expireAt: input.nowMs + SETUP_EXPIRES_MS,
    paymentFlow: {
      type: "SUBSCRIPTION_SETUP",
      merchantSubscriptionId: input.mandateId,
      authWorkflowType: "TRANSACTION",
      amountType: "VARIABLE",
      maxAmount: paise(input.periodAmount),
      frequency: "ON_DEMAND",
      paymentMode: { type: "UPI_INTENT", targetApp: input.upiApp },
    },
    deviceContext: { deviceOS: "ANDROID" },
  };
}

export function noticeRequest(
  input: { mandateId: string; noticeId: string; amount: number; retryStrategy?: "STANDARD" | "CUSTOM" },
) {
  return {
    merchantOrderId: input.noticeId,
    amount: paise(input.amount),
    paymentFlow: {
      type: "SUBSCRIPTION_REDEMPTION",
      merchantSubscriptionId: input.mandateId,
      // STANDARD: PhonePe retries a declined debit itself for up to 48 h, our ladder starts after
      // that. CUSTOM (weekly, once confirmed): one attempt, so our 24 h ladder does the retrying.
      redemptionRetryStrategy: input.retryStrategy === "CUSTOM" ? "CUSTOM" : "STANDARD",
      autoDebit: true,
    },
  };
}

// ---------------------------------------------------------------------------------------------
// Answers (pure)
// ---------------------------------------------------------------------------------------------

export interface PhonePePaymentDetail {
  transactionId?: string;
  state?: string;
  timestamp?: number;
  errorCode?: string;
  detailedErrorCode?: string;
}

export interface PhonePeOrder {
  orderId?: string;
  state?: string;
  amount?: number;
  errorCode?: string;
  detailedErrorCode?: string;
  paymentFlow?: {
    subscriptionId?: string;
    merchantSubscriptionId?: string;
    notifiedAt?: number;
  };
  paymentDetails?: PhonePePaymentDetail[];
}

const ENDED_SUBSCRIPTION = new Set(["CANCELLED", "REVOKED", "EXPIRED", "FAILED"]);

function upper(value: string | null | undefined): string {
  return (value ?? "").toUpperCase();
}

/** ACTIVE: debit it. Ended for good: never. Anything else (being set up, paused, …_IN_PROGRESS): wait. */
export function subscriptionVerdict(state: string | null | undefined): MandateVerdict {
  const normalized = upper(state);
  if (normalized === "ACTIVE") return "go";
  return ENDED_SUBSCRIPTION.has(normalized) ? "end" : "wait";
}

/**
 * Whether a redemption order's notice reached the user. With autoDebit the order moves on to
 * the debit by itself, so PENDING, COMPLETED and a FAILED debit all mean the notice went out; only
 * a FAILED order that was never noticed is a failed notice.
 */
export function noticeOutcome(order: PhonePeOrder | null): AttemptOutcome {
  const state = upper(order?.state);
  if (state === "NOTIFIED" || state === "PENDING" || state === "COMPLETED") return "done";
  if (state === "FAILED") {
    const noticed = !!order?.paymentFlow?.notifiedAt || (order?.paymentDetails?.length ?? 0) > 0;
    return noticed ? "done" : "failed";
  }
  return "wait";
}

export function debitOutcome(order: PhonePeOrder | null): AttemptOutcome {
  const state = upper(order?.state);
  if (state === "COMPLETED") return "done";
  if (state === "FAILED") return "failed";
  return "wait";
}

/** The latest attempt's error codes, else the order's; empty strings when PhonePe gave none. */
function errorCodes(order: PhonePeOrder | null): { code: string; detailed: string } {
  const details = order?.paymentDetails ?? [];
  const last = details.length > 0 ? details[details.length - 1] : null;
  return {
    code: last?.errorCode || order?.errorCode || "",
    detailed: last?.detailedErrorCode || order?.detailedErrorCode || "",
  };
}

/** Longest failure reason kept on subscription_mandates.failure_reason. */
const MAX_FAILURE_REASON = 200;

/**
 * Why a mandate setup failed, in PhonePe's own codes so they can be counted:
 * "INVALID_MPIN (ZM)", "U30", or "NO_CODE" when PhonePe gave none.
 */
export function setupFailureCode(order: PhonePeOrder | null): string {
  const { code, detailed } = errorCodes(order);
  const text = code && detailed ? `${code} (${detailed})` : code || detailed || "NO_CODE";
  return text.slice(0, MAX_FAILURE_REASON);
}

/** Why PhonePe would not start a checkout: "SETUP_REFUSED (400): Bad Request". */
export function setupRefusedCode(status: number, error: string | null | undefined): string {
  const text = error ? `SETUP_REFUSED (${status}): ${error}` : `SETUP_REFUSED (${status})`;
  return text.slice(0, MAX_FAILURE_REASON);
}

/**
 * PhonePe's reason in words the retry rules read (failureType in debit_retry.ts): "INSUFFICIENT_BALANCE",
 * "Z9" -> "INSUFFICIENT BALANCE (Z9)". The latest attempt's codes first, else the order's.
 */
export function failureText(order: PhonePeOrder | null): string {
  const { code, detailed } = errorCodes(order);
  if (!code && !detailed) return "PhonePe declined the debit";
  const words = code.replace(/_/g, " ").trim();
  return words && detailed ? `${words} (${detailed})` : words || detailed;
}

/** When the money was taken: the latest COMPLETED attempt's time. */
export function completedAt(order: PhonePeOrder | null): string | null {
  const done = (order?.paymentDetails ?? []).filter((detail) => upper(detail.state) === "COMPLETED" && detail.timestamp);
  const last = done.length > 0 ? done[done.length - 1] : null;
  return last?.timestamp ? new Date(last.timestamp).toISOString() : null;
}

function attempt(order: PhonePeOrder | null, outcome: AttemptOutcome): AttemptStatus {
  return {
    outcome,
    status: order?.state ?? null,
    failureReason: outcome === "failed" ? failureText(order) : null,
    completedAt: outcome === "done" ? completedAt(order) : null,
  };
}

/**
 * The Cashfree status that means the same, for subscription_status_events (whose triggers read
 * Cashfree's words), or null for a state nothing acts on.
 */
export function cashfreeEquivalent(state: string | null | undefined): string | null {
  switch (upper(state)) {
    case "ACTIVE":
      return "ACTIVE";
    case "PAUSED":
      return "CUSTOMER_PAUSED";
    case "CANCELLED":
    case "REVOKED":
      return "CUSTOMER_CANCELLED";
    case "EXPIRED":
      return "EXPIRED";
    default:
      return null;
  }
}

// ---------------------------------------------------------------------------------------------
// The debit gateway
// ---------------------------------------------------------------------------------------------

export function orderStatusPath(orderId: string, details: boolean): string {
  return `/subscriptions/v2/order/${encodeURIComponent(orderId)}/status${details ? "?details=true" : ""}`;
}

function gatewayResult<T>(call: PhonePeCallResult<unknown>, value: T | null): GatewayResult<T> {
  return { ok: call.ok, status: call.status, error: call.error, value: call.ok ? value : null };
}

export function phonepeDebitGateway(config: PhonePeConfig): DebitGateway {
  const readOrder = (orderId: string | null) =>
    phonepeCall<PhonePeOrder>(config, "GET", orderStatusPath(orderId ?? "", true));

  return {
    name: "phonepe",
    debitsByItself: true,
    // The webhook calls the job back at once; this is only the backstop for a missed one.
    recheckMs: 20 * 60 * 1000,

    async mandateStatus(mandateId) {
      const call = await phonepeCall<{ state?: string }>(
        config,
        "GET",
        `/subscriptions/v2/${encodeURIComponent(mandateId)}/status`,
      );
      const status = upper(call.payload?.state) || "UNKNOWN";
      return gatewayResult(call, { status, verdict: subscriptionVerdict(status) });
    },

    async sendNotice(request) {
      // Ask first: a notice whose answer was lost must not be sent again under a new id, or
      // PhonePe would debit twice. An order PhonePe already has means the notice went out.
      const known = await phonepeCall<PhonePeOrder>(config, "GET", orderStatusPath(request.noticeId, false));
      if (known.ok && known.payload?.state) return gatewayResult(known, { status: known.payload.state });
      // Not sure whether it exists: the job asks again later, with the same id.
      if (!known.ok && !isUnknownOrder(known)) {
        return { ok: false, status: 0, error: `notice check failed (${known.status}): ${known.error}`, value: null };
      }
      const call = await phonepeCall<{ state?: string }>(
        config,
        "POST",
        "/subscriptions/v2/notify",
        noticeRequest({
          mandateId: request.mandateId,
          noticeId: request.noticeId,
          amount: request.amount,
          retryStrategy: request.retryStrategy,
        }),
      );
      return gatewayResult(call, { status: call.payload?.state ?? null });
    },

    async noticeStatus(ref) {
      const call = await readOrder(ref.noticeId);
      // A notice whose answer was lost may never have reached PhonePe: say so, so it is sent again.
      if (!call.ok && isUnknownOrder(call)) {
        return {
          ok: true,
          status: call.status,
          error: null,
          value: { outcome: "missing", status: "ORDER_NOT_FOUND", failureReason: null, completedAt: null },
        };
      }
      return gatewayResult(call, attempt(call.payload, noticeOutcome(call.payload)));
    },

    // PhonePe takes the money by itself after the notice (autoDebit): nothing to ask for.
    executeDebit() {
      return Promise.resolve({ ok: true, status: 200, error: null, value: null });
    },

    async debitStatus(ref) {
      const call = await readOrder(ref.noticeId);
      return gatewayResult(call, attempt(call.payload, debitOutcome(call.payload)));
    },
  };
}

// ---------------------------------------------------------------------------------------------
// Webhook (pure, apart from hashing)
// ---------------------------------------------------------------------------------------------

async function sha256Hex(value: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value));
  return [...new Uint8Array(digest)].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}

function sameText(given: string, expected: string): boolean {
  const a = new TextEncoder().encode(given);
  const b = new TextEncoder().encode(expected);
  let diff = a.length ^ b.length;
  for (let i = 0; i < b.length; i++) diff |= (a[i] ?? 0) ^ b[i];
  return diff === 0;
}

/**
 * PhonePe's webhook carries Authorization = SHA-256 (hex) of "<username>:<password>", the pair set in
 * its dashboard. A static token: the webhook never trusts the body, it re-reads PhonePe's API.
 */
export async function isPhonePeWebhookAuthorised(
  header: string | null,
  username: string,
  password: string,
): Promise<boolean> {
  if (!header || !username || !password) return false;
  const given = header.trim().replace(/^sha256\s+/i, "").toLowerCase();
  return sameText(given, await sha256Hex(`${username}:${password}`));
}

export interface PhonePeWebhookFacts {
  event: string;
  merchantOrderId: string | null;
  merchantSubscriptionId: string | null;
}

function text(value: unknown): string | null {
  return typeof value === "string" && value.trim() ? value.trim() : null;
}

function record(value: unknown): Record<string, unknown> {
  return value && typeof value === "object" && !Array.isArray(value) ? value as Record<string, unknown> : {};
}

/** The event name (event, else the older type field) and our ids in it. Nothing else is trusted. */
export function readPhonePeWebhook(body: unknown): PhonePeWebhookFacts {
  const root = record(body);
  const payload = record(root.payload);
  const flow = record(payload.paymentFlow);
  const event = (text(root.event) ?? (text(root.type) ?? "").replace(/_/g, ".")).toLowerCase();
  const merchantOrderId = text(payload.merchantOrderId);
  return {
    event,
    merchantOrderId,
    merchantSubscriptionId: text(payload.merchantSubscriptionId) ?? text(flow.merchantSubscriptionId) ??
      mandateOfSetupOrder(merchantOrderId),
  };
}

export type PhonePeWebhookRoute = "setup" | "debit" | "state" | "ignore";

const STATE_EVENTS = new Set([
  "subscription.paused",
  "subscription.unpaused",
  "subscription.cancelled",
  "subscription.revoked",
]);

/**
 * setup: the user approved (or not) the mandate and its first charge. debit: a notice failed or
 * a debit ended; the debit job reads it at once. state: paused, unpaused, cancelled or revoked.
 * A single debit attempt (redemption.transaction.*) is ignored: PhonePe may still be retrying.
 */
export function phonepeWebhookRoute(event: string): PhonePeWebhookRoute {
  if (event.startsWith("subscription.setup.order.")) return "setup";
  if (event.startsWith("subscription.redemption.order.") || event === "subscription.notification.failed") {
    return "debit";
  }
  return STATE_EVENTS.has(event) ? "state" : "ignore";
}
