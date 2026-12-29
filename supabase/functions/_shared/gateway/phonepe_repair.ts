// The one-time repair of PhonePe state events lost while the webhook was blocked. Ported from
// CashAlert.
// Pure rules for phonepe-webhook-retry's {"repair": ...} mode; see that function's header.

export interface RepairRequest {
  dryRun: boolean;
  limit: number;
  /** Subscription ids after this one (exclusive); "" for the start. */
  after: string;
}

const MAX_LIMIT = 200;
const MANDATE_ID = /^pp_[0-9a-f]+_\d{13}$/;

/** The repair body, or null when it is not valid. A missing dry_run is a dry run. */
export function parseRepairRequest(value: unknown): RepairRequest | null {
  if (!value || typeof value !== "object" || Array.isArray(value)) return null;
  const body = value as Record<string, unknown>;
  const limit = body.limit === undefined ? 100 : body.limit;
  if (typeof limit !== "number" || !Number.isInteger(limit) || limit < 1 || limit > MAX_LIMIT) return null;
  const after = body.after === undefined || body.after === null ? "" : body.after;
  if (typeof after !== "string" || (after !== "" && !MANDATE_ID.test(after))) return null;
  if (body.dry_run !== undefined && typeof body.dry_run !== "boolean") return null;
  return { dryRun: body.dry_run !== false, limit, after };
}

/**
 * What PhonePe's answer means for a user we hold in trial or active:
 *   changed     cancelled or revoked: an event we missed, applied as the webhook would (access ends
 *               at subscription_ends_at, as for any cancel)
 *   review      paused or expired: listed for the owner, never applied by the repair. A pause changes
 *               no access, and an expiry would end access at once, so each is checked by hand
 *   unchanged   still active
 *   pending     PhonePe is still changing it: the webhook or a later page will see the end
 *   other       any other state or a refusal about this mandate: nothing to apply
 *   unreadable  no answer, a time limit, rate limit or server error: stop and try this one again
 */
export type RepairVerdict =
  | { kind: "changed" | "review"; state: string }
  | { kind: "unchanged" | "pending" | "other" | "unreadable" };

const CHANGED = new Set(["CANCELLED", "REVOKED"]);
const REVIEW = new Set(["PAUSED", "EXPIRED"]);

export function repairVerdict(ok: boolean, status: number, state: string | null | undefined): RepairVerdict {
  if (!ok) {
    const retryable = status === 0 || status === 429 || status >= 500;
    return { kind: retryable ? "unreadable" : "other" };
  }
  const upper = (state ?? "").trim().toUpperCase();
  if (!upper) return { kind: "unreadable" };
  if (upper === "ACTIVE") return { kind: "unchanged" };
  if (upper.endsWith("_IN_PROGRESS")) return { kind: "pending" };
  if (CHANGED.has(upper)) return { kind: "changed", state: upper };
  if (REVIEW.has(upper)) return { kind: "review", state: upper };
  return { kind: "other" };
}
