// Tests for what recordSubscriptionPayment writes: a PERIODIC mandate exactly as before (a month,
// access ends with it); an on-demand mandate by its own period (a month or a week), with access six
// hours past it while the ledger keeps the period itself. And how an on-demand payment is recorded.
// Run with: deno test --allow-net supabase/functions/_shared/subscription.test.ts

import { assertEquals, assertRejects } from "https://deno.land/std@0.224.0/assert/mod.ts";
import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import type { ResolvedAppConfig } from "./app_config.ts";
import type { OnDemandMandate } from "./on_demand.ts";
import { isCallersMandate, onDemandCharge, planEndsAt, recordSubscriptionPayment } from "./subscription.ts";

type Row = Record<string, unknown>;

/** Just enough of the Supabase client for recordSubscriptionPayment: inserts, updates, one lookup. */
function fakeClient(
  mandates: Row[],
  lookupError: { code: string; message: string } | null = null,
  insertError: { code: string; message: string } | null = null,
  paidUntil: string | null = null,
) {
  const inserted: Row[] = [];
  const updated: Row[] = [];
  let lookups = 0;
  const client = {
    from(table: string) {
      return {
        insert(row: Row) {
          if (!insertError) inserted.push({ table, ...row });
          return Promise.resolve({ error: insertError });
        },
        update(fields: Row) {
          const write = () => (updated.push({ table, ...fields }), Promise.resolve({ error: null }));
          return {
            eq: () => ({
              then: (...done: Parameters<Promise<unknown>["then"]>) => write().then(...done),
              // The one filter used: no paid-until date, or one that has passed.
              or: (filter: string) => {
                const limit = filter.match(/^subscription_ends_at\.is\.null,subscription_ends_at\.lte\."(.+)"$/)?.[1];
                if (!limit) throw new Error(`unexpected filter ${filter}`);
                const matches = paidUntil === null || Date.parse(paidUntil) <= Date.parse(limit);
                return matches ? write() : Promise.resolve({ error: null });
              },
            }),
          };
        },
        select() {
          return {
            eq: (_column: string, value: string) => ({
              maybeSingle: () => {
                lookups++;
                return Promise.resolve(
                  lookupError ? { data: null, error: lookupError } : {
                    data: mandates.find((m) => m.cashfree_subscription_id === value) ?? null,
                    error: null,
                  },
                );
              },
            }),
          };
        },
      };
    },
  };
  return { client: client as unknown as SupabaseClient, inserted, updated, lookups: () => lookups };
}

const MANDATE = "ev_0123456789ab_1793000000000";
const MONTHLY = { cashfree_subscription_id: MANDATE, cadence: "regular", period: "month", amount: "299.00" };
const WEEKLY = { ...MONTHLY, period: "week", amount: "499.00" };

const trial = {
  userId: "user-1",
  phone: null,
  paymentId: `${MANDATE}:trial`,
  cashfreeSubscriptionId: MANDATE,
  amount: 3,
  planType: "trial" as const,
  status: "success" as const,
  paidAt: "2026-11-06T13:49:07.428Z",
};
const debit = { ...trial, paymentId: `${MANDATE}_d1`, amount: 499, planType: "monthly" as const };

Deno.test("planEndsAt: a day for the trial, a month or a week for a paid period", () => {
  const from = Date.parse("2026-11-06T13:49:07.428Z");
  assertEquals(planEndsAt("trial", from), "2026-11-07T13:49:07.428Z");
  assertEquals(planEndsAt("monthly", from), "2026-12-06T13:49:07.428Z");
  assertEquals(planEndsAt("monthly", from, "week"), "2026-11-13T13:49:07.428Z");
  assertEquals(planEndsAt("trial", from, "week"), "2026-11-07T13:49:07.428Z");
});

Deno.test("a PERIODIC mandate is recorded as before: a month, access ends with it", async () => {
  const { client, inserted, updated } = fakeClient([]);
  await recordSubscriptionPayment(client, { ...debit, paymentId: "cf-123", amount: 299 });
  assertEquals(inserted[0].plan_ends_at, "2026-12-06T13:49:07.428Z");
  assertEquals(updated[0].subscription_ends_at, "2026-12-06T13:49:07.428Z");
  assertEquals(updated[0].subscription_status, "active");
});

Deno.test("an on-demand trial gives access six hours past the day; the ledger keeps the day", async () => {
  const { client, inserted, updated } = fakeClient([MONTHLY]);
  const { planEndsAt: ends } = await recordSubscriptionPayment(client, trial);
  assertEquals(inserted[0].plan_ends_at, "2026-11-07T13:49:07.428Z");
  assertEquals(ends, "2026-11-07T13:49:07.428Z");
  assertEquals(updated[0].subscription_ends_at, "2026-11-07T19:49:07.428Z");
  assertEquals(updated[0].subscription_status, "trial");
});

Deno.test("a paid monthly on-demand debit buys a month, plus six hours of access", async () => {
  const { client, inserted, updated } = fakeClient([MONTHLY]);
  await recordSubscriptionPayment(client, debit);
  assertEquals(inserted[0].plan_ends_at, "2026-12-06T13:49:07.428Z");
  assertEquals(updated[0].subscription_ends_at, "2026-12-06T19:49:07.428Z");
  assertEquals(updated[0].subscription_status, "active");
});

Deno.test("a paid weekly on-demand debit buys a week, plus six hours of access", async () => {
  const { client, inserted, updated } = fakeClient([WEEKLY]);
  await recordSubscriptionPayment(client, debit);
  assertEquals(inserted[0].plan_ends_at, "2026-11-13T13:49:07.428Z");
  assertEquals(inserted[0].plan_type, "monthly");
  assertEquals(updated[0].subscription_ends_at, "2026-11-13T19:49:07.428Z");
});

Deno.test("a mandate the caller passes is used without a second lookup", async () => {
  const { client, inserted, lookups } = fakeClient([]);
  await recordSubscriptionPayment(client, {
    ...debit,
    mandate: { cashfree_subscription_id: MANDATE, cadence: "regular", period: "week", amount: 499 },
  });
  assertEquals(lookups(), 0);
  assertEquals(inserted[0].plan_ends_at, "2026-11-13T13:49:07.428Z");
});

Deno.test("before the migration (no table) every mandate is PERIODIC", async () => {
  const { client, updated } = fakeClient([], { code: "42P01", message: "relation does not exist" });
  await recordSubscriptionPayment(client, debit);
  assertEquals(updated[0].subscription_ends_at, "2026-12-06T13:49:07.428Z");
});

Deno.test("any other lookup error throws before anything is written, so the caller retries", async () => {
  const { client, inserted, updated } = fakeClient([], { code: "57014", message: "statement timeout" });
  await assertRejects(() => recordSubscriptionPayment(client, debit));
  assertEquals(inserted.length, 0);
  assertEquals(updated.length, 0);
});

Deno.test("a failed debit reads no mandate and expires a profile with no paid-until date", async () => {
  const { client, inserted, updated, lookups } = fakeClient([], { code: "57014", message: "would throw" });
  await recordSubscriptionPayment(client, { ...debit, status: "failed" });
  assertEquals(lookups(), 0);
  assertEquals(inserted[0].plan_ends_at, null);
  assertEquals(updated[0].subscription_status, "expired");
});

const HOUR_MS = 60 * 60 * 1000;
const fromNow = (hours: number) => new Date(Date.now() + hours * HOUR_MS).toISOString();
const failedMonth = { ...debit, paymentId: "cf-failed", status: "failed" as const };

Deno.test("a failed PERIODIC debit inside the paid day is logged and does not end the access", async () => {
  const { client, inserted, updated } = fakeClient([], null, null, fromNow(23));
  const result = await recordSubscriptionPayment(client, { ...failedMonth, mandate: null });
  assertEquals(result.inserted, true);
  assertEquals(inserted[0].status, "failed");
  assertEquals(updated, []);
});

Deno.test("a failed PERIODIC renewal tried before the paid month ends does not end the access", async () => {
  const { client, updated } = fakeClient([], null, null, fromNow(5));
  await recordSubscriptionPayment(client, failedMonth);
  assertEquals(updated, []);
});

Deno.test("a failed PERIODIC debit after the paid time has ended expires the profile", async () => {
  const { client, updated } = fakeClient([], null, null, fromNow(-0.1));
  await recordSubscriptionPayment(client, { ...failedMonth, mandate: null });
  assertEquals(updated, [{ table: "profiles", subscription_status: "expired" }]);
});

Deno.test("a failed debit on a mandate that is not the profile's changes no profile", async () => {
  const { client, updated } = fakeClient([], null, null, fromNow(-1));
  await recordSubscriptionPayment(client, { ...failedMonth, mandate: null, expireProfileOnFailure: false });
  assertEquals(updated, []);
});

Deno.test("a failed on-demand debit still ends the access at once: the time left is only the buffer", async () => {
  const { client, updated } = fakeClient([], null, null, fromNow(5));
  await recordSubscriptionPayment(client, {
    ...failedMonth,
    mandate: { cashfree_subscription_id: MANDATE, cadence: "regular", period: "month", amount: 499 },
  });
  assertEquals(updated, [{ table: "profiles", subscription_status: "expired" }]);
});

Deno.test("a payment already recorded (23505) is not recorded twice and changes no profile", async () => {
  const { client, updated } = fakeClient([MONTHLY], null, { code: "23505", message: "duplicate" });
  const result = await recordSubscriptionPayment(client, debit);
  assertEquals(result.inserted, false);
  assertEquals(updated.length, 0);
});

const config = { cashfreeTrialAmount: 3, cashfreeRecurringAmount: 299 } as ResolvedAppConfig;
const weekly: OnDemandMandate = { cashfree_subscription_id: MANDATE, cadence: "regular", period: "week", amount: 499 };

Deno.test("onDemandCharge: our debit is a paid period at what was taken, else the mandate's price", () => {
  assertEquals(onDemandCharge(weekly, `${MANDATE}_d1`, "ON_DEMAND", 499, config), { planType: "monthly", amount: 499 });
  assertEquals(onDemandCharge(weekly, `${MANDATE}_d1`, undefined, null, config), { planType: "monthly", amount: 499 });
});

Deno.test("onDemandCharge: a ₹1 ladder try is a paid period, never the trial", () => {
  assertEquals(onDemandCharge(weekly, `${MANDATE}_d2_r5`, undefined, 1, config), { planType: "monthly", amount: 1 });
});

Deno.test("onDemandCharge: the authorisation is the trial, at what was taken or the trial amount", () => {
  assertEquals(onDemandCharge(weekly, "cf-998877", "AUTH", 3, config), { planType: "trial", amount: 3 });
  assertEquals(onDemandCharge(weekly, "cf-998877", "AUTH", null, config), { planType: "trial", amount: 3 });
});

/** A client whose every chain ends in maybeSingle() with the table's one row (or none). */
function ownerClient(rows: Record<string, Row | null>) {
  const reads: string[] = [];
  const client = {
    from(table: string) {
      reads.push(table);
      const chain: Record<string, unknown> = {};
      for (const method of ["select", "eq", "order", "limit"]) chain[method] = () => chain;
      chain.maybeSingle = () => Promise.resolve({ data: rows[table] ?? null, error: null });
      return chain;
    },
  };
  return { client: client as unknown as SupabaseClient, reads };
}

const CALLER = "user-1";

Deno.test("isCallersMandate: the caller's profile mandate, read nothing else", async () => {
  const { client, reads } = ownerClient({});
  assertEquals(await isCallersMandate(client, CALLER, MANDATE, { profileMandateId: MANDATE }), true);
  assertEquals(reads, []);
});

Deno.test("isCallersMandate: Cashfree's tag names the caller", async () => {
  const { client } = ownerClient({});
  assertEquals(await isCallersMandate(client, CALLER, MANDATE, { tagUserId: CALLER }), true);
});

Deno.test("isCallersMandate: the caller's on-demand mandate or a mandate already in their ledger", async () => {
  assertEquals(
    await isCallersMandate(ownerClient({ on_demand_mandates: { user_id: CALLER } }).client, CALLER, MANDATE, {}),
    true,
  );
  assertEquals(
    await isCallersMandate(ownerClient({ subscription_payments: { user_id: CALLER } }).client, CALLER, MANDATE, {}),
    true,
  );
});

Deno.test("isCallersMandate: someone else's mandate is refused, whatever the caller sends", async () => {
  const { client } = ownerClient({
    on_demand_mandates: { user_id: "user-2" },
    subscription_payments: { user_id: "user-2" },
  });
  assertEquals(
    await isCallersMandate(client, CALLER, MANDATE, { profileMandateId: "ev_other", tagUserId: "user-2" }),
    false,
  );
  assertEquals(await isCallersMandate(ownerClient({}).client, CALLER, MANDATE, {}), false);
  assertEquals(await isCallersMandate(ownerClient({}).client, CALLER, MANDATE, { tagUserId: "" }), false);
});
