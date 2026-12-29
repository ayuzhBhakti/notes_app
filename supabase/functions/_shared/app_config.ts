import { createClient, SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import type { CashfreeEnvironment } from "./cashfree.ts";
import { isTestPhone } from "./phone_login.ts";

export interface AppConfigEntry {
  key: string;
  value: string;
}

export type AppConfigMap = Record<string, string>;

/**
 * What the payment functions need from the `app_config` table. Read with the service role, so it
 * includes the rows the app itself can never see (the Cashfree id and secret).
 */
export interface ResolvedAppConfig {
  appName: string;
  cashfreeAppId: string;
  cashfreeSecretKey: string;
  cashfreeEnvironment: CashfreeEnvironment;
  cashfreeTrialAmount: number;
  cashfreeRecurringAmount: number;
  cashfreePlanId: string;
  planName: string;
  customerEmailDomain: string;
  /** Mixpanel project token for server events (private row mixpanel_token). Empty: none sent. */
  mixpanelToken: string;
  /** Meta Conversions API access token for the linked dataset (private row meta_capi_access_token). Empty: no server-side Meta Subscribe event sent. */
  metaCapiAccessToken: string;
  /** The Meta dataset id the app is linked to in Events Manager (private row meta_capi_dataset_id). */
  metaCapiDatasetId: string;
  /**
   * The least a user's first paid period must have charged to be a Meta Subscribe (private row
   * meta_subscribe_min_amount; CashAlert's rule, D-78). Null, when blank or unreadable: no minimum.
   * It must follow the price: a plan priced below it sends no Subscribe at all.
   */
  metaSubscribeMinAmount: number | null;
  /**
   * Whether a phone is a login test number (private row phone_login_test_phones: the store-review
   * account). Such a number has a real session and a code that is no secret, so it is never
   * allowed to start a payment.
   */
  isLoginTestPhone: (phone: unknown) => boolean;
}

export function createServiceClient(): SupabaseClient {
  return createClient(
    Deno.env.get("SUPABASE_URL") ?? "",
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
  );
}

function parseEnvironment(value: string | null | undefined): CashfreeEnvironment {
  return value?.toLowerCase() === "production" ? "production" : "sandbox";
}

function pickString(...values: Array<string | null | undefined>): string {
  for (const value of values) {
    const trimmed = value?.trim();
    if (trimmed) return trimmed;
  }
  return "";
}

function pickNumber(value: string, fallback: number): number {
  if (!value) return fallback;
  const parsed = Number(value);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : fallback;
}

function pickAmountOrNull(value: string): number | null {
  const parsed = Number(value);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : null;
}

export async function loadConfigMap(
  client: SupabaseClient = createServiceClient(),
): Promise<AppConfigMap> {
  const { data, error } = await client.from("app_config").select("key, value");
  if (error) {
    throw new Error(`Failed to read app_config: ${error.message}`);
  }

  const map: AppConfigMap = {};
  for (const row of (data ?? []) as AppConfigEntry[]) {
    map[row.key] = row.value ?? "";
  }
  return map;
}

/** The trimmed value of one row, or "" when the row is missing or blank. */
export function getConfigValue(map: AppConfigMap, key: string): string {
  return pickString(map[key]);
}

/**
 * The only webview_sources columns a source may override server-side when
 * charging. Visual identity (name, logo, paywall text) is irrelevant to
 * Cashfree and stays global here; only the plan and amounts can differ.
 */
export const SOURCE_PRICING_KEYS = [
  "cashfree_trial_amount",
  "cashfree_recurring_amount",
  "cashfree_plan_id",
  "plan_name",
] as const;

/**
 * Overlays the active webview_sources row for [installSource] onto [map], for
 * the pricing keys only. Best-effort: a missing table/row or any error leaves
 * the global values untouched, so a failed lookup charges the known global
 * price rather than failing the payment. The amount a customer pays is decided
 * here, from the table — never from anything the client sent.
 */
export async function applySourcePricing(
  client: SupabaseClient,
  map: AppConfigMap,
  installSource: string | null | undefined,
): Promise<void> {
  const source = installSource?.trim().toLowerCase();
  if (!source || source === "unknown") return;
  try {
    const { data } = await client
      .from("webview_sources")
      .select(SOURCE_PRICING_KEYS.join(","))
      .eq("source", source)
      .eq("is_active", true)
      .limit(1)
      .maybeSingle();
    if (!data) return;
    // maybeSingle() with a string select is typed loosely; narrow via unknown.
    const row = data as unknown as Record<string, unknown>;
    for (const key of SOURCE_PRICING_KEYS) {
      const value = row[key];
      // NULL inherits the global value; a real value overrides it.
      if (typeof value === "string" && value.trim() !== "") {
        map[key] = value.trim();
      } else if (typeof value === "number") {
        map[key] = String(value);
      }
    }
  } catch (_) {
    // Keep the global pricing.
  }
}

/** The table row wins; the function secret of the same name is the fallback. */
function resolve(map: AppConfigMap, key: string): string {
  return pickString(map[key], Deno.env.get(key.toUpperCase()));
}

/**
 * The install source's webview_sources.plan_period (month or week for that source's new users), or
 * null. Best-effort, like applySourcePricing: no row, no column yet (before migration
 * 20261216120000) or any error means the global app_config.plan_period applies.
 */
export async function loadSourcePeriod(
  client: SupabaseClient,
  installSource: string | null | undefined,
): Promise<string | null> {
  const source = installSource?.trim().toLowerCase();
  if (!source || source === "unknown") return null;
  try {
    const { data, error } = await client
      .from("webview_sources")
      .select("plan_period")
      .eq("source", source)
      .eq("is_active", true)
      .limit(1)
      .maybeSingle();
    if (error || !data) return null;
    const value = (data as unknown as Record<string, unknown>).plan_period;
    return typeof value === "string" && value.trim() !== "" ? value.trim() : null;
  } catch (_) {
    return null;
  }
}

export async function loadAppConfig(
  client: SupabaseClient = createServiceClient(),
  installSource?: string | null,
): Promise<ResolvedAppConfig> {
  return (await loadAppConfigWithMap(client, installSource)).config;
}

/**
 * The resolved config and the rows it came from, with the install source's pricing overlaid on
 * both: the rows feed the plan rule (plan_scheme.ts) and the retry ladder.
 */
export async function loadAppConfigWithMap(
  client: SupabaseClient = createServiceClient(),
  installSource?: string | null,
): Promise<{ config: ResolvedAppConfig; map: AppConfigMap }> {
  const map = await loadConfigMap(client);
  // Per-source plan/prices override the global ones (Phase B). Best-effort.
  await applySourcePricing(client, map, installSource);
  return { config: resolveAppConfig(map), map };
}

/** The config the payment functions use, from the rows (secrets fall back to function secrets). */
export function resolveAppConfig(map: AppConfigMap): ResolvedAppConfig {
  const cashfreeAppId = resolve(map, "cashfree_app_id");
  const cashfreeSecretKey = resolve(map, "cashfree_secret_key");
  if (!cashfreeAppId || !cashfreeSecretKey) {
    throw new Error(
      "Cashfree credentials missing. Set cashfree_app_id and cashfree_secret_key in app_config, or CASHFREE_APP_ID and CASHFREE_SECRET_KEY as Edge Function secrets.",
    );
  }

  const appName = resolve(map, "app_name") || "Evos";
  return {
    appName,
    cashfreeAppId,
    cashfreeSecretKey,
    // Anything other than the exact word "production" is sandbox, so a typo can never take
    // real money.
    cashfreeEnvironment: parseEnvironment(resolve(map, "cashfree_environment")),
    cashfreeTrialAmount: pickNumber(resolve(map, "cashfree_trial_amount"), 3),
    cashfreeRecurringAmount: pickNumber(resolve(map, "cashfree_recurring_amount"), 299),
    cashfreePlanId: resolve(map, "cashfree_plan_id"),
    planName: resolve(map, "plan_name") || `${appName} Premium Monthly`,
    customerEmailDomain: resolve(map, "customer_email_domain"),
    mixpanelToken: resolve(map, "mixpanel_token"),
    metaCapiAccessToken: resolve(map, "meta_capi_access_token"),
    metaCapiDatasetId: resolve(map, "meta_capi_dataset_id"),
    metaSubscribeMinAmount: pickAmountOrNull(resolve(map, "meta_subscribe_min_amount")),
    isLoginTestPhone: (phone) => isTestPhone((key) => getConfigValue(map, key), phone),
  };
}
