// What house-generate does with a request, once it knows who is asking.
//
// The database is behind [HouseStore] and the AI behind [AskAi], so the rules that matter are
// tested without either (house_service.test.ts): a plan costs one of the day's allowance and a
// cost sheet nothing, an allowance is given back when no plan came of it, a user only ever sees
// their own plots, and a failure leaves the plan there was before.

import { type AskAi, chooseProgram, type ProgramChoice } from "./house_ai.ts";
import { costOf, type Kharcha, type RateCard } from "./house_cost.ts";
import { tidyText, validateInputs } from "./house_inputs.ts";
import { layoutHouse } from "./house_layout.ts";
import type { FloorProgram, HouseInputs, Naksha } from "./house_types.ts";

export type NakshaStatus = "PROCESSING" | "READY" | "FAILED";

/** A row of house_sessions. */
export interface StoredSession {
  id: string;
  /** The form as it was sent, tidied (the request's own field names). */
  inputs: Record<string, unknown>;
  naksha_status: NakshaStatus | null;
  naksha: Naksha | null;
  /** The rooms behind the drawing. Kept for change requests; not sent to the app. */
  program: FloorProgram[] | null;
  naksha_source: "ai" | "rules" | null;
  kharcha: Kharcha | null;
  created_at: string;
  updated_at: string;
}

export interface HouseStore {
  /** Plans the user has made today. */
  quotaUsed(userId: string): Promise<number>;
  /** Takes one plan from today's allowance; the number used after it, or -1 when it is spent. */
  takeQuota(userId: string, limit: number): Promise<number>;
  returnQuota(userId: string): Promise<void>;
  /** Plots the user has made in the last day, with or without a plan. */
  sessionsToday(userId: string): Promise<number>;
  createSession(userId: string, fields: Partial<StoredSession>): Promise<StoredSession>;
  /** The user's own plot; null for one that is not there or is someone else's. */
  findSession(userId: string, sessionId: string): Promise<StoredSession | null>;
  /** Only the user's own plot: updating one that is not theirs throws. */
  updateSession(userId: string, sessionId: string, fields: Partial<StoredSession>): Promise<StoredSession>;
  /** Throws when the rate card is incomplete. */
  loadRates(): Promise<RateCard>;
}

export interface HouseDeps {
  store: HouseStore;
  /** Null when no AI key is set. */
  ask: AskAi | null;
  /** Plans (new or changed) a user may make a day. */
  dailyLimit: number;
  /**
   * Whether the user may have plans and costs made: a live subscription, or a login test number
   * (the store-review account). Throws when it cannot be looked up.
   */
  hasAccess: () => Promise<boolean>;
  log: (step: string, data?: Record<string, unknown>, level?: "info" | "warn" | "error") => void;
}

export interface HouseReply {
  status: number;
  body: Record<string, unknown>;
}

/** A cost sheet is free, but a row is still a row: nobody needs more plots a day than this. */
const MAX_SESSIONS_PER_DAY = 40;
const MAX_CHANGES_LENGTH = 500;
/** Everything that makes something. "quota" only reads a number. */
const PAID_ACTIONS: ReadonlySet<unknown> = new Set(["naksha", "regenerate", "kharcha"]);
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function fail(status: number, error: string, extra: Record<string, unknown> = {}): HouseReply {
  return { status, body: { error, ...extra } };
}

/** The session as the app gets it: no room list, and nothing the store may have added. */
function publicSession(session: StoredSession): Record<string, unknown> {
  return {
    id: session.id,
    inputs: session.inputs,
    naksha_status: session.naksha_status,
    naksha: session.naksha,
    naksha_source: session.naksha_source,
    kharcha: session.kharcha,
    created_at: session.created_at,
    updated_at: session.updated_at,
  };
}

/** The form back in the request's own names, as it is stored and shown again. */
function toForm(inputs: HouseInputs): Record<string, unknown> {
  return {
    pincode: inputs.pincode,
    plot_width_ft: inputs.widthFt,
    plot_length_ft: inputs.lengthFt,
    upper_floors: inputs.upperFloors,
    quality: inputs.quality,
    scope: inputs.scope,
    notes: inputs.notes,
  };
}

function quotaOf(limit: number, used: number): Record<string, number> {
  return { limit, used, remaining: Math.max(0, limit - used) };
}

async function currentQuota(deps: HouseDeps, userId: string): Promise<Record<string, number>> {
  return quotaOf(deps.dailyLimit, await deps.store.quotaUsed(userId));
}

/** The quota for a reply that is already an error: a second failure must not replace the first. */
async function safeQuota(deps: HouseDeps, userId: string): Promise<Record<string, number> | null> {
  try {
    return await currentQuota(deps, userId);
  } catch {
    return null;
  }
}

/** Gives the allowance back after a failure. Never throws: the failure itself is what is reported. */
async function refund(deps: HouseDeps, userId: string): Promise<void> {
  try {
    await deps.store.returnQuota(userId);
  } catch {
    deps.log("refund_failed", {}, "error");
  }
}

async function makeNaksha(deps: HouseDeps, userId: string, body: Record<string, unknown>): Promise<HouseReply> {
  // For a plot there already is (one that only had its cost worked out), or from the form.
  let existing: StoredSession | null = null;
  if (body.session_id !== undefined) {
    const id = typeof body.session_id === "string" ? body.session_id : "";
    if (!UUID.test(id)) return fail(400, "invalid_input", { field: "session_id" });
    existing = await deps.store.findSession(userId, id);
    if (!existing) return fail(404, "not_found");
    // A second plan for a plot is a change request, with its own rules.
    if (existing.naksha) return fail(409, "has_plan");
  }
  const checked = validateInputs(existing ? existing.inputs : body.inputs);
  if (!checked.ok) return existing ? fail(500, "generate_failed") : fail(400, "invalid_input", { field: checked.field });
  const inputs = checked.inputs;

  const used = await deps.store.takeQuota(userId, deps.dailyLimit);
  if (used < 0) return fail(429, "daily_limit", { quota: await currentQuota(deps, userId) });

  let sessionId: string | null = null;
  let ready: StoredSession;
  let choice: ProgramChoice;
  try {
    // Saved before it is made, so a plan the reply never reaches the phone for is still in History.
    const session = existing
      ? await deps.store.updateSession(userId, existing.id, { naksha_status: "PROCESSING" })
      : await deps.store.createSession(userId, { inputs: toForm(inputs), naksha_status: "PROCESSING" });
    sessionId = session.id;
    // An AI answer that cannot be used is no failure here: the rules make the plan, and it counts.
    choice = await chooseProgram(deps.ask, { inputs });
    ready = await deps.store.updateSession(userId, session.id, {
      naksha_status: "READY",
      naksha: layoutHouse(inputs, choice.program),
      program: choice.program,
      naksha_source: choice.source,
    });
  } catch {
    // Nothing was saved as made, so the allowance goes back. Once, and only from here: after the
    // plan is saved nothing below can take it back.
    deps.log("naksha_failed", {}, "error");
    await refund(deps, userId);
    if (sessionId) {
      await deps.store.updateSession(userId, sessionId, { naksha_status: "FAILED" }).catch(() => {});
    }
    return fail(500, "generate_failed", { quota: await safeQuota(deps, userId) });
  }
  deps.log("naksha_made", { source: choice.source, ai: choice.ai });
  return {
    status: 200,
    body: {
      session: publicSession(ready),
      quota: quotaOf(deps.dailyLimit, used),
      // Whether what the user wrote was acted on: null when they wrote nothing.
      notes_applied: inputs.notes === "" ? null : choice.source === "ai",
    },
  };
}

async function changeNaksha(deps: HouseDeps, userId: string, body: Record<string, unknown>): Promise<HouseReply> {
  const changes = typeof body.changes === "string" ? tidyText(body.changes) : "";
  if (!changes || changes.length > MAX_CHANGES_LENGTH) return fail(400, "invalid_input", { field: "changes" });
  const sessionId = typeof body.session_id === "string" ? body.session_id : "";
  if (!UUID.test(sessionId)) return fail(400, "invalid_input", { field: "session_id" });

  const stored = await deps.store.findSession(userId, sessionId);
  if (!stored) return fail(404, "not_found");
  if (!stored.program || !stored.naksha) return fail(409, "no_plan");
  // Only the AI can read "make the kitchen bigger": without it there is nothing to change with.
  if (!deps.ask) return fail(503, "changes_unavailable");
  const checked = validateInputs(stored.inputs);
  if (!checked.ok) return fail(500, "generate_failed");

  const used = await deps.store.takeQuota(userId, deps.dailyLimit);
  if (used < 0) return fail(429, "daily_limit", { quota: await currentQuota(deps, userId) });

  // The plan itself is only replaced by the last write below, so until then "putting it back" is
  // putting its status back.
  const keepOldPlan = () => deps.store.updateSession(userId, sessionId, { naksha_status: "READY" });
  let ready: StoredSession;
  try {
    await deps.store.updateSession(userId, sessionId, { naksha_status: "PROCESSING" });
    const choice = await chooseProgram(deps.ask, { inputs: checked.inputs, previous: stored.program, changes });
    if (choice.ai === "unusable") {
      // The model was asked, and paid for, and gave nothing that can be drawn. The plan is NOT given
      // back: whoever words a change so that it always ends here would otherwise run up the AI
      // bill without ever using their day's allowance.
      deps.log("changes_not_applied", {}, "warn");
      const kept = await keepOldPlan();
      return fail(422, "changes_not_applied", { session: publicSession(kept), quota: quotaOf(deps.dailyLimit, used) });
    }
    if (choice.ai !== "used") throw new Error("no answer");
    ready = await deps.store.updateSession(userId, sessionId, {
      naksha_status: "READY",
      naksha: layoutHouse(checked.inputs, choice.program),
      program: choice.program,
      naksha_source: "ai",
    });
  } catch {
    // No answer came (an outage, a timeout), or the database failed: nothing the user did, so the
    // allowance goes back, once, and the old plan stays.
    deps.log("changes_failed", {}, "warn");
    await refund(deps, userId);
    const kept = await keepOldPlan().catch(() => null);
    return fail(kept ? 502 : 500, kept ? "changes_failed" : "generate_failed", {
      ...(kept ? { session: publicSession(kept) } : {}),
      quota: await safeQuota(deps, userId),
    });
  }
  deps.log("naksha_changed");
  return { status: 200, body: { session: publicSession(ready), quota: quotaOf(deps.dailyLimit, used) } };
}

async function makeKharcha(deps: HouseDeps, userId: string, body: Record<string, unknown>): Promise<HouseReply> {
  let stored: StoredSession | null = null;
  if (body.session_id !== undefined) {
    const sessionId = typeof body.session_id === "string" ? body.session_id : "";
    if (!UUID.test(sessionId)) return fail(400, "invalid_input", { field: "session_id" });
    stored = await deps.store.findSession(userId, sessionId);
    if (!stored) return fail(404, "not_found");
  }
  const checked = validateInputs(stored ? stored.inputs : body.inputs);
  if (!checked.ok) return stored ? fail(500, "generate_failed") : fail(400, "invalid_input", { field: checked.field });
  if (!stored && (await deps.store.sessionsToday(userId)) >= MAX_SESSIONS_PER_DAY) return fail(429, "too_many");

  let rates: RateCard;
  try {
    rates = await deps.store.loadRates();
  } catch {
    // A cost from a half-filled rate card would be a wrong figure that looks like a right one.
    deps.log("rates_unavailable", {}, "error");
    return fail(500, "rates_unavailable");
  }
  const kharcha = costOf(checked.inputs, rates);
  let session: StoredSession;
  if (!stored) {
    session = await deps.store.createSession(userId, { inputs: toForm(checked.inputs), kharcha });
  } else if (JSON.stringify(stored.kharcha) === JSON.stringify(kharcha)) {
    // Asked again with the same rates: nothing to write.
    session = stored;
  } else {
    session = await deps.store.updateSession(userId, stored.id, { kharcha });
  }
  deps.log("kharcha_made", { newPlot: !stored });
  return { status: 200, body: { session: publicSession(session), quota: await currentQuota(deps, userId) } };
}

/**
 * One request of [userId], who is already known to be signed in.
 *   { action: "quota" }                                  how many plans are left today
 *   { action: "naksha", inputs }                         a new plot and its plan (one of the day's plans)
 *   { action: "naksha", session_id }                     the plan of a plot that only had a cost (one of the day's plans)
 *   { action: "regenerate", session_id, changes }        the plan of a plot, changed (one of the day's plans)
 *   { action: "kharcha", session_id } or { ..., inputs } the cost of a plot, or of a new one (free)
 * Replies: 200 { session?, quota, notes_applied? }; errors { error, field?, quota? }.
 */
export async function handleHouseRequest(deps: HouseDeps, userId: string, raw: unknown): Promise<HouseReply> {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return fail(400, "invalid_request");
  const body = raw as Record<string, unknown>;
  // The app shows the paywall, but anyone signed in can call this function directly.
  if (PAID_ACTIONS.has(body.action) && !(await deps.hasAccess())) {
    deps.log("subscription_required");
    return fail(403, "subscription_required");
  }
  switch (body.action) {
    case "quota":
      return { status: 200, body: { quota: await currentQuota(deps, userId) } };
    case "naksha":
      return await makeNaksha(deps, userId, body);
    case "regenerate":
      return await changeNaksha(deps, userId, body);
    case "kharcha":
      return await makeKharcha(deps, userId, body);
    default:
      return fail(400, "invalid_request");
  }
}
