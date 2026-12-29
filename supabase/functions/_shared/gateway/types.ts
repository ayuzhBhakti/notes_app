// The calls a payment gateway makes for an on-demand debit (docs/PHONEPE_PLAN.md). Ported from
// CashAlert (../cash_alert, _shared/gateway/types.ts): carry its fixes across.
//
// on-demand-debits plans each debit, keeps its row, runs the retry ladder and records the result
// for every gateway alike. Only these calls differ per gateway, and each gateway answers in the
// words below, so that job never needs a gateway's own vocabulary.

export type GatewayName = "cashfree" | "phonepe";

/**
 * A gateway call that never throws. `ok` false with status 0: no answer (network or time limit);
 * 429 or 5xx: ask again later; any other status: the gateway refused.
 */
export interface GatewayResult<T> {
  ok: boolean;
  status: number;
  /** The gateway's own words for a refusal, cut to one line (a peak-hour block names its time). */
  error: string | null;
  value: T | null;
}

/** go: debit it. wait: not yet (at the bank, paused, on hold). end: it will never be debited. */
export type MandateVerdict = "go" | "wait" | "end";

export interface MandateStatus {
  /** The gateway's status, upper case; "UNKNOWN" when it sent none. */
  status: string;
  verdict: MandateVerdict;
}

/** missing: the gateway has no such notice (only PhonePe says so; the debit job notices again). */
export type AttemptOutcome = "done" | "failed" | "wait" | "missing";

/** A pre-debit notice or a debit, as the gateway last reported it. */
export interface AttemptStatus {
  outcome: AttemptOutcome;
  /** The gateway's status, as sent. */
  status: string | null;
  failureReason: string | null;
  /** When the money was taken, for a debit that is done. */
  completedAt: string | null;
}

/** Our ids for one debit attempt, as mandate_debits keeps them. */
export interface DebitRef {
  mandateId: string;
  paymentId: string;
  noticeId: string | null;
  executionId: string | null;
}

export interface NoticeRequest {
  mandateId: string;
  paymentId: string;
  /** Unique per notice; a gateway uses it as its idempotency key. */
  noticeId: string;
  /** Rupees, never above the mandate's price. */
  amount: number;
  /** The IST day the debit will be taken, as debitSchedule names it. */
  scheduleDate: string;
  /** What the user's bank shows for the debit (Cashfree only; PhonePe takes none). */
  remarks: string;
  /**
   * PhonePe only: CUSTOM makes one debit attempt so our weekly ladder can retry 24 h later
   * (app_config phonepe_weekly_retry_strategy); else PhonePe's STANDARD 48 h retries.
   */
  retryStrategy?: "STANDARD" | "CUSTOM";
}

export interface DebitGateway {
  readonly name: GatewayName;
  /**
   * True when the gateway takes the money by itself once the notice is out (PhonePe autoDebit).
   * on-demand-debits then never skips or re-notices a noticed debit: it only follows it to its
   * result, since the money may move whatever it decides.
   */
  readonly debitsByItself?: boolean;
  /** How soon an unclear answer or a debit under way is read again; on-demand-debits' default if unset. */
  readonly recheckMs?: number;
  /** Whether the mandate may be noticed or debited now. */
  mandateStatus(mandateId: string): Promise<GatewayResult<MandateStatus>>;
  sendNotice(request: NoticeRequest): Promise<GatewayResult<{ status: string | null }>>;
  noticeStatus(ref: DebitRef): Promise<GatewayResult<AttemptStatus>>;
  /** Takes the money. A gateway that debits by itself after the notice answers ok at once. */
  executeDebit(ref: DebitRef & { executionId: string }): Promise<GatewayResult<null>>;
  debitStatus(ref: DebitRef): Promise<GatewayResult<AttemptStatus>>;
}

/**
 * Which gateway owns a mandate, from its id: PhonePe ids start with pp_, every other one
 * (ev_…) is Cashfree's. subscription_mandates.gateway is set by the same
 * rule (subscription_mandate_gateway), so the two always agree, and no lookup can fail here.
 */
export function gatewayOf(mandateId: string): GatewayName {
  return mandateId.startsWith("pp_") ? "phonepe" : "cashfree";
}

export type DebitGateways = Partial<Record<GatewayName, DebitGateway>>;

/** The gateway for this mandate; throws when it is not set up, so the row is retried later. */
export function debitGatewayFor(mandateId: string, gateways: DebitGateways): DebitGateway {
  const name = gatewayOf(mandateId);
  const gateway = gateways[name];
  if (!gateway) throw new Error(`the ${name} gateway is not set up`);
  return gateway;
}
