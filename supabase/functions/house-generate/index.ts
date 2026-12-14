// House plans for the app's home screen (owner's decision, 2026-12-14): a floor plan ("naksha")
// and a building cost ("kharcha") for a plot. The rules are in _shared/house_service.ts; this
// file only finds out who is asking and connects the database and the AI.
//
// POST, JSON body, with the user's token (checked here, by authenticatedUser, like the payment
// functions: verify_jwt is off in config.toml because a token from our own login is one the
// platform's check has no need to see twice):
//   { action: "quota" }
//   { action: "naksha", inputs: { pincode, plot_width_ft, plot_length_ft, upper_floors, quality, scope, notes? } }
//   { action: "naksha", session_id }    (the plan of a plot that so far only had a cost)
//   { action: "regenerate", session_id, changes }
//   { action: "kharcha", session_id }   or   { action: "kharcha", inputs }
// Replies: 200 { session?, quota: { limit, used, remaining }, notes_applied? }
//          4xx/5xx { error: <code>, field?, quota?, session? }
// A change the AI answered but could not apply (changes_not_applied, 422) is NOT refunded: it was
// a paid call that the wording of the request can provoke. Only "no answer" (502) is.
//
// Everything but quota needs a live subscription, or a login test number (the review account):
// 403 subscription_required.
//
// Settings, all private app_config rows: house_daily_limit (plans a user may make a day),
// anthropic_api_key (blank: plans come from the built-in rules and change requests are refused),
// house_ai_model (blank: the default). The rate card is the table house_rates.
//
// Never logged: the pincode, what the user wrote, or the key.

import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { createServiceClient, getConfigValue, loadConfigMap } from "../_shared/app_config.ts";
import type { AskAi } from "../_shared/house_ai.ts";
import { parseRates, type RateCard } from "../_shared/house_cost.ts";
import { handleHouseRequest, type HouseStore, type StoredSession } from "../_shared/house_service.ts";
import { isTestPhone } from "../_shared/phone_login.ts";
import { isProfileAccessActive } from "../_shared/subscription.ts";
import { authenticatedUser } from "../_shared/user_auth.ts";

const FN = "house-generate";
/** Used when house_daily_limit is missing or is not a whole number. */
const DEFAULT_DAILY_LIMIT = 3;
const SESSION_COLUMNS = "id, inputs, naksha_status, naksha, program, naksha_source, kharcha, created_at, updated_at";
const DAY_MS = 24 * 60 * 60 * 1000;

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}

function log(step: string, data: Record<string, unknown> = {}, level: "info" | "warn" | "error" = "info") {
  const line = JSON.stringify({ level, function: FN, step, ts: new Date().toISOString(), ...data });
  if (level === "error") console.error(line);
  else if (level === "warn") console.warn(line);
  else console.log(line);
}

/** A Postgres or API error as a short code for logs, never its text (which can echo values). */
function errorCode(error: unknown): string {
  const e = error as { code?: unknown; name?: unknown } | null;
  return String(e?.code ?? e?.name ?? "error").replace(/[^A-Za-z0-9_]/g, "").slice(0, 40) || "error";
}

/** The data of a query, or a thrown error naming the step and the database's code. */
function must<T>(step: string, result: { data: T | null; error: unknown }): T {
  if (result.error || result.data === null) throw new Error(`${step} ${result.error ? errorCode(result.error) : "no_row"}`);
  return result.data;
}

function houseStore(client: SupabaseClient): HouseStore {
  return {
    async quotaUsed(userId) {
      return Number(must("quota_used", await client.rpc("house_quota_used", { p_user: userId })));
    },
    async takeQuota(userId, limit) {
      return Number(must("take_quota", await client.rpc("house_take_quota", { p_user: userId, p_limit: limit })));
    },
    async returnQuota(userId) {
      const { error } = await client.rpc("house_return_quota", { p_user: userId });
      if (error) throw new Error(`return_quota ${errorCode(error)}`);
    },
    async sessionsToday(userId) {
      const { count, error } = await client
        .from("house_sessions")
        .select("id", { count: "exact", head: true })
        .eq("user_id", userId)
        .gt("created_at", new Date(Date.now() - DAY_MS).toISOString());
      if (error) throw new Error(`sessions_today ${errorCode(error)}`);
      return count ?? 0;
    },
    async createSession(userId, fields) {
      return must(
        "create_session",
        await client.from("house_sessions").insert({ ...fields, user_id: userId }).select(SESSION_COLUMNS).single<StoredSession>(),
      );
    },
    async findSession(userId, sessionId) {
      const { data, error } = await client
        .from("house_sessions")
        .select(SESSION_COLUMNS)
        .eq("id", sessionId)
        // The service role sees every row: whose it is has to be asked for.
        .eq("user_id", userId)
        .maybeSingle<StoredSession>();
      if (error) throw new Error(`find_session ${errorCode(error)}`);
      return data;
    },
    async updateSession(userId, sessionId, fields) {
      return must(
        "update_session",
        await client
          .from("house_sessions")
          .update({ ...fields, updated_at: new Date().toISOString() })
          .eq("id", sessionId)
          // Checked by the caller already; asked for again here, because the service role would
          // otherwise update anyone's row.
          .eq("user_id", userId)
          .select(SESSION_COLUMNS)
          .single<StoredSession>(),
      );
    },
    async loadRates(): Promise<RateCard> {
      const { data, error } = await client.from("house_rates").select("quality, scope, rate_per_sqft");
      if (error) throw new Error(`load_rates ${errorCode(error)}`);
      return parseRates(data);
    },
  };
}

/** The app's own rule for who has paid (has_active_subscription), read for this user. */
async function isSubscribed(client: SupabaseClient, userId: string): Promise<boolean> {
  const { data, error } = await client
    .from("profiles")
    .select("subscription_status, subscription_ends_at")
    .eq("id", userId)
    .maybeSingle<{ subscription_status: string | null; subscription_ends_at: string | null }>();
  if (error) throw new Error(`load_access ${errorCode(error)}`);
  return isProfileAccessActive(data?.subscription_status, data?.subscription_ends_at);
}

function dailyLimit(value: string): number {
  const limit = Number(value);
  return value !== "" && Number.isInteger(limit) && limit >= 0 ? limit : DEFAULT_DAILY_LIMIT;
}

/** The AI, when a key is set. Loaded only then: the SDK is not needed for a plan made by the rules. */
async function aiFor(key: string, model: string): Promise<AskAi | null> {
  if (!key) return null;
  const { claudeAsk, DEFAULT_HOUSE_AI_MODEL } = await import("../_shared/house_ai_claude.ts");
  return claudeAsk(key, model || DEFAULT_HOUSE_AI_MODEL, (code) => log("ai_failed", { code }, "warn"));
}

/** Our own thrown messages, "<step> <code>" for the steps above, and nothing else. */
const OWN_MESSAGE =
  /^(quota_used|take_quota|return_quota|sessions_today|create_session|find_session|update_session|load_rates|load_access) [A-Za-z0-9_]+$/;

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  try {
    // A lookup that fails throws, and the catch answers 500: the app reads a 401 as "signed out".
    const user = await authenticatedUser(req);
    if (!user) return json({ error: "unauthorized" }, 401);

    const body = await req.json().catch(() => null);
    const client = createServiceClient();
    const config = await loadConfigMap(client);
    const reply = await handleHouseRequest(
      {
        store: houseStore(client),
        ask: await aiFor(getConfigValue(config, "anthropic_api_key"), getConfigValue(config, "house_ai_model")),
        dailyLimit: dailyLimit(getConfigValue(config, "house_daily_limit")),
        // A login test number (the store-review account) is never asked to pay, and cannot.
        hasAccess: async () =>
          isTestPhone((key) => getConfigValue(config, key), user.phone) || await isSubscribed(client, user.id),
        log,
      },
      user.id,
      body,
    );
    return json(reply.body, reply.status);
  } catch (error) {
    const own = String((error as Error)?.message ?? "");
    log("failed", { message: OWN_MESSAGE.test(own) ? own : errorCode(error) }, "error");
    return json({ error: "server_error" }, 500);
  }
});
