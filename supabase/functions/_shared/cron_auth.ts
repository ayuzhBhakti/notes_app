// The database jobs' secret (app_config.debit_cron_secret in the x-cron-secret header), checked
// before anything else is read: no other setting is loaded for a caller who does not hold it.

import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { timingSafeEqual } from "./cashfree.ts";

export type CronAuth = "ok" | "not_configured" | "refused";

export async function checkCronSecret(client: SupabaseClient, req: Request): Promise<CronAuth> {
  const { data, error } = await client
    .from("app_config")
    .select("value")
    .eq("key", "debit_cron_secret")
    .maybeSingle<{ value: string | null }>();
  if (error) throw new Error(`app_config read failed: ${error.message}`);
  const secret = (data?.value ?? "").trim();
  if (!secret) return "not_configured";
  return timingSafeEqual(req.headers.get("x-cron-secret") ?? "", secret) ? "ok" : "refused";
}
