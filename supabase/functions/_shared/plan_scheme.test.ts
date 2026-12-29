// Tests for the plan a user is offered (scheme, period, prices). The SQL twin, public.my_plan, is
// checked against the same cases by supabase/tests/my_plan.sql.
// Run with: deno test supabase/functions/_shared/plan_scheme.test.ts

import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  asPeriod,
  matchesShownPlan,
  parseAmount,
  parseCutoff,
  parsePercent,
  planBucket,
  planNameFor,
  resolveUserPlan,
} from "./plan_scheme.ts";

function reader(rows: Record<string, string>): (key: string) => string {
  return (key) => (rows[key] ?? "").trim();
}

const BASE = {
  cashfree_trial_amount: "3",
  cashfree_recurring_amount: "299",
  monthly_amount: "299",
  weekly_amount: "499",
  plan_period: "month",
  new_plan_users_since: "",
  new_plan_percent: "100",
  on_demand_test_phones: "",
};

const NEW_USER = "2026-12-20T10:00:00.000Z";
const OLD_USER = "2026-12-01T10:00:00.000Z";

/** An account id in the given bucket (0 to 99). */
function userInBucket(bucket: number): string {
  return `11111111-2222-4333-8444-5555${bucket.toString(16).padStart(8, "0")}`;
}
/** In the last bucket: on the new plan only at 100 percent. */
const USER = userInBucket(99);

Deno.test("parseAmount: positive plain numbers only", () => {
  assertEquals(parseAmount("299"), 299);
  assertEquals(parseAmount(" 299.50 "), 299.5);
  // Rounded to paise, as numeric(10,2) stores it, so the mandate cap equals the stored amount.
  assertEquals(parseAmount("299.999"), 300);
  assertEquals(parseAmount("12.345"), 12.35);
  assertEquals(parseAmount("0.004"), null);
  assertEquals(parseAmount("0"), null);
  assertEquals(parseAmount("-5"), null);
  assertEquals(parseAmount("1e3"), null);
  assertEquals(parseAmount("abc"), null);
  assertEquals(parseAmount(""), null);
  assertEquals(parseAmount(null), null);
});

Deno.test("asPeriod: month or week, anything else null", () => {
  assertEquals(asPeriod("month"), "month");
  assertEquals(asPeriod(" Week "), "week");
  assertEquals(asPeriod("year"), null);
  assertEquals(asPeriod(null), null);
  assertEquals(asPeriod(7), null);
});

Deno.test("parseCutoff: ISO dates and times; no zone is UTC", () => {
  assertEquals(parseCutoff("2026-12-20"), Date.parse("2026-12-20T00:00:00Z"));
  assertEquals(parseCutoff("2026-12-20 10:00"), Date.parse("2026-12-20T10:00:00Z"));
  assertEquals(parseCutoff("2026-12-20T10:00:00+05:30"), Date.parse("2026-12-20T04:30:00Z"));
  assertEquals(parseCutoff("2026-12-20T10:00:00+0530"), Date.parse("2026-12-20T04:30:00Z"));
  assertEquals(parseCutoff("2026-12-20T10:00:00.123Z"), Date.parse("2026-12-20T10:00:00.123Z"));
  assertEquals(parseCutoff(""), null);
  assertEquals(parseCutoff("tomorrow"), null);
  assertEquals(parseCutoff("2026-13-01"), null);
  assertEquals(parseCutoff("20/12/2026"), null);
});

Deno.test("a blank cut-off keeps everyone on the legacy plan at today's price", () => {
  const plan = resolveUserPlan({ config: reader(BASE), sourcePeriod: null, createdAt: NEW_USER, phone: null, userId: USER });
  assertEquals(plan, { scheme: "legacy", period: "month", trial_amount: 3, recurring_amount: 299 });
});

Deno.test("an account made before the cut-off stays legacy, even if plan_period is week", () => {
  const config = reader({ ...BASE, new_plan_users_since: "2026-12-15T00:00:00Z", plan_period: "week" });
  const plan = resolveUserPlan({ config, sourcePeriod: "week", createdAt: OLD_USER, phone: null, userId: USER });
  assertEquals(plan.scheme, "legacy");
  assertEquals(plan.period, "month");
});

Deno.test("an account made at or after the cut-off is on-demand at the period's price", () => {
  const config = reader({ ...BASE, new_plan_users_since: "2026-12-20T10:00:00Z" });
  assertEquals(resolveUserPlan({ config, sourcePeriod: null, createdAt: NEW_USER, phone: null, userId: USER }), {
    scheme: "on_demand",
    period: "month",
    trial_amount: 3,
    recurring_amount: 299,
  });
  const weekly = reader({ ...BASE, new_plan_users_since: "2026-12-20T10:00:00Z", plan_period: "week" });
  assertEquals(resolveUserPlan({ config: weekly, sourcePeriod: null, createdAt: NEW_USER, phone: null, userId: USER }), {
    scheme: "on_demand",
    period: "week",
    trial_amount: 3,
    recurring_amount: 499,
  });
});

Deno.test("legacy uses cashfree_recurring_amount (with the source's override already in the map)", () => {
  const config = reader({ ...BASE, cashfree_recurring_amount: "199", monthly_amount: "399" });
  const plan = resolveUserPlan({ config, sourcePeriod: null, createdAt: NEW_USER, phone: null, userId: USER });
  assertEquals(plan.recurring_amount, 199);
});

Deno.test("a source's plan_period wins over the global one for new users", () => {
  const config = reader({ ...BASE, new_plan_users_since: "2026-12-01", plan_period: "month" });
  assertEquals(resolveUserPlan({ config, sourcePeriod: "week", createdAt: NEW_USER, phone: null, userId: USER }).period, "week");
  const weekly = reader({ ...BASE, new_plan_users_since: "2026-12-01", plan_period: "week" });
  assertEquals(resolveUserPlan({ config: weekly, sourcePeriod: "month", createdAt: NEW_USER, phone: null, userId: USER }).period, "month");
  assertEquals(resolveUserPlan({ config: weekly, sourcePeriod: "junk", createdAt: NEW_USER, phone: null, userId: USER }).period, "week");
});

Deno.test("week without a usable weekly_amount falls back to month, never an unpriced week", () => {
  const config = reader({ ...BASE, new_plan_users_since: "2026-12-01", plan_period: "week", weekly_amount: "" });
  assertEquals(resolveUserPlan({ config, sourcePeriod: null, createdAt: NEW_USER, phone: null, userId: USER }), {
    scheme: "on_demand",
    period: "month",
    trial_amount: 3,
    recurring_amount: 299,
  });
});

Deno.test("month without a usable monthly_amount uses cashfree_recurring_amount", () => {
  const config = reader({ ...BASE, new_plan_users_since: "2026-12-01", monthly_amount: "x", cashfree_recurring_amount: "249" });
  assertEquals(resolveUserPlan({ config, sourcePeriod: null, createdAt: NEW_USER, phone: null, userId: USER }).recurring_amount, 249);
});

Deno.test("a bad global plan_period means month", () => {
  const config = reader({ ...BASE, new_plan_users_since: "2026-12-01", plan_period: "daily" });
  assertEquals(resolveUserPlan({ config, sourcePeriod: null, createdAt: NEW_USER, phone: null, userId: USER }).period, "month");
});

Deno.test("a test phone is on-demand whatever the cut-off or account age", () => {
  const config = reader({ ...BASE, on_demand_test_phones: "9818599939, +91 98185 99930" });
  const plan = resolveUserPlan({ config, sourcePeriod: null, createdAt: OLD_USER, phone: "919818599930", userId: USER });
  assertEquals(plan.scheme, "on_demand");
  const other = resolveUserPlan({ config, sourcePeriod: null, createdAt: OLD_USER, phone: "919999999999", userId: USER });
  assertEquals(other.scheme, "legacy");
});

Deno.test("no sign-up time: legacy, unless a test phone", () => {
  const config = reader({ ...BASE, new_plan_users_since: "2026-12-01" });
  assertEquals(resolveUserPlan({ config, sourcePeriod: null, createdAt: null, phone: null, userId: USER }).scheme, "legacy");
  assertEquals(resolveUserPlan({ config, sourcePeriod: null, createdAt: "garbage", phone: null, userId: USER }).scheme, "legacy");
});

Deno.test("trial falls back to 3 and the legacy price to 299 when the rows are unusable", () => {
  const config = reader({ cashfree_trial_amount: "", cashfree_recurring_amount: "0" });
  assertEquals(resolveUserPlan({ config, sourcePeriod: null, createdAt: null, phone: null, userId: USER }), {
    scheme: "legacy",
    period: "month",
    trial_amount: 3,
    recurring_amount: 299,
  });
});

Deno.test("matchesShownPlan: the period and amount the app showed must be the server's", () => {
  const plan = { scheme: "on_demand" as const, period: "week" as const, trial_amount: 3, recurring_amount: 499 };
  assertEquals(matchesShownPlan(plan, "week", 499), true);
  assertEquals(matchesShownPlan(plan, "week", "499"), true);
  assertEquals(matchesShownPlan(plan, "week", 499.0001), true);
  assertEquals(matchesShownPlan(plan, "month", 499), false);
  assertEquals(matchesShownPlan(plan, "week", 299), false);
  assertEquals(matchesShownPlan(plan, "week", null), false);
  assertEquals(matchesShownPlan(plan, "", 499), false);
});

Deno.test("planNameFor: the period's row, else '<app> Monthly' / '<app> Weekly'", () => {
  assertEquals(planNameFor(reader({ plan_name_week: "Ghar AI Weekly" }), "week", "Ghar AI"), "Ghar AI Weekly");
  assertEquals(planNameFor(reader({}), "week", "Ghar AI"), "Ghar AI Weekly");
  assertEquals(planNameFor(reader({}), "month", "Ghar AI"), "Ghar AI Monthly");
});

Deno.test("monthly_amount blank (the seeded value): on-demand month uses cashfree_recurring_amount, source override included", () => {
  // The map already carries the source's cashfree_recurring_amount (applySourcePricing).
  const config = reader({ ...BASE, monthly_amount: "", new_plan_users_since: "2026-12-01", cashfree_recurring_amount: "149" });
  assertEquals(resolveUserPlan({ config, sourcePeriod: null, createdAt: NEW_USER, phone: null, userId: USER }), {
    scheme: "on_demand",
    period: "month",
    trial_amount: 3,
    recurring_amount: 149,
  });
});

Deno.test("matchesShownPlan on a legacy plan: only month at the legacy price", () => {
  const legacy = { scheme: "legacy" as const, period: "month" as const, trial_amount: 3, recurring_amount: 299 };
  assertEquals(matchesShownPlan(legacy, "month", 299), true);
  assertEquals(matchesShownPlan(legacy, "week", 499), false);
  assertEquals(matchesShownPlan(legacy, "month", 199), false);
});

Deno.test("parsePercent: whole numbers 0 to 100; anything else is 0, so a typo offers the new plan to nobody", () => {
  assertEquals(parsePercent("0"), 0);
  assertEquals(parsePercent(" 20 "), 20);
  assertEquals(parsePercent("100"), 100);
  for (const bad of ["", "101", "999", "1000", "-5", "20%", "20.5", "all", null, undefined]) {
    assertEquals(parsePercent(bad), 0);
  }
});

Deno.test("planBucket: the account id's last 8 hex digits, modulo 100", () => {
  // The same ids and answers as supabase/tests/my_plan.sql.
  assertEquals(planBucket("11111111-2222-4333-8444-555500000000"), 0);
  assertEquals(planBucket("11111111-2222-4333-8444-555500000013"), 19);
  assertEquals(planBucket("11111111-2222-4333-8444-555500000014"), 20);
  assertEquals(planBucket("11111111-2222-4333-8444-5555FFFFFFFF"), 95);
  assertEquals(planBucket("11111111-2222-4333-8444-5555deadbeef"), 59);
  assertEquals(planBucket("not-an-id"), null);
  assertEquals(planBucket(""), null);
  assertEquals(planBucket(null), null);
});

Deno.test("planBucket spreads random account ids evenly", () => {
  const total = 50_000;
  let inside = 0;
  for (let i = 0; i < total; i++) {
    if ((planBucket(crypto.randomUUID()) ?? 100) < 20) inside++;
  }
  // 20% give or take 1 point: more than five standard deviations.
  assertEquals(Math.abs(inside / total - 0.2) < 0.01, true);
});

Deno.test("20 percent weekly: buckets 0-19 get the week, 20-99 today's monthly plan", () => {
  const config = reader({ ...BASE, new_plan_users_since: "2026-12-01", new_plan_percent: "20", plan_period: "week" });
  for (let bucket = 0; bucket < 100; bucket++) {
    const plan = resolveUserPlan({
      config,
      sourcePeriod: null,
      createdAt: NEW_USER,
      phone: null,
      userId: userInBucket(bucket),
    });
    assertEquals(
      plan,
      bucket < 20
        ? { scheme: "on_demand", period: "week", trial_amount: 3, recurring_amount: 499 }
        : { scheme: "legacy", period: "month", trial_amount: 3, recurring_amount: 299 },
    );
  }
});

Deno.test("percent 0, blank, missing or unreadable: every new user stays on today's plan", () => {
  for (const percent of ["0", "", "20%", "abc"]) {
    const config = reader({ ...BASE, new_plan_users_since: "2026-12-01", new_plan_percent: percent, plan_period: "week" });
    const plan = resolveUserPlan({ config, sourcePeriod: "week", createdAt: NEW_USER, phone: null, userId: userInBucket(0) });
    assertEquals(plan.scheme, "legacy");
  }
  const { new_plan_percent: _, ...rows } = { ...BASE, new_plan_users_since: "2026-12-01" };
  const plan = resolveUserPlan({ config: reader(rows), sourcePeriod: null, createdAt: NEW_USER, phone: null, userId: userInBucket(0) });
  assertEquals(plan.scheme, "legacy");
});

Deno.test("the split never reaches an account made before the cut-off", () => {
  const config = reader({ ...BASE, new_plan_users_since: "2026-12-15", new_plan_percent: "100", plan_period: "week" });
  const plan = resolveUserPlan({ config, sourcePeriod: null, createdAt: OLD_USER, phone: null, userId: userInBucket(0) });
  assertEquals(plan.scheme, "legacy");
});

Deno.test("a test phone gets the new plan whatever the percent", () => {
  const config = reader({ ...BASE, new_plan_percent: "0", plan_period: "week", on_demand_test_phones: "9818599930" });
  const plan = resolveUserPlan({ config, sourcePeriod: null, createdAt: OLD_USER, phone: "919818599930", userId: USER });
  assertEquals(plan, { scheme: "on_demand", period: "week", trial_amount: 3, recurring_amount: 499 });
});

Deno.test("raising the percent only adds users: nobody on the week goes back to the month", () => {
  const planAt = (percent: string, bucket: number) =>
    resolveUserPlan({
      config: reader({ ...BASE, new_plan_users_since: "2026-12-01", new_plan_percent: percent, plan_period: "week" }),
      sourcePeriod: null,
      createdAt: NEW_USER,
      phone: null,
      userId: userInBucket(bucket),
    }).period;
  for (let bucket = 0; bucket < 5; bucket++) {
    assertEquals(planAt("5", bucket), "week");
    assertEquals(planAt("20", bucket), "week");
  }
});

Deno.test("no readable account id: legacy, even at 100 percent", () => {
  const config = reader({ ...BASE, new_plan_users_since: "2026-12-01", plan_period: "week" });
  const plan = resolveUserPlan({ config, sourcePeriod: null, createdAt: NEW_USER, phone: null, userId: null });
  assertEquals(plan.scheme, "legacy");
});

Deno.test("a price test phone pays the test price, on the new plan only", () => {
  const TEST_PHONE = "919818599930";
  const plan = (rows: Record<string, string>, phone = TEST_PHONE, userId = USER) =>
    resolveUserPlan({ config: reader({ ...BASE, ...rows }), sourcePeriod: null, createdAt: OLD_USER, phone, userId });
  const testing = { on_demand_test_phones: "9818599930, 9000000001", price_test_phones: "9818599930", price_test_amount: "2" };

  assertEquals(plan(testing).recurring_amount, 2);
  assertEquals(plan({ ...testing, plan_period: "week" }), {
    scheme: "on_demand",
    period: "week",
    trial_amount: 3,
    recurring_amount: 2,
  });
  // Another test phone, a blank or bad amount, or today's plan: the normal price.
  assertEquals(plan({ ...testing, plan_period: "week" }, "919000000001").recurring_amount, 499);
  assertEquals(plan({ ...testing, price_test_amount: "" }).recurring_amount, 299);
  assertEquals(plan({ ...testing, price_test_amount: "free" }).recurring_amount, 299);
  assertEquals(plan({ ...testing, on_demand_test_phones: "" }), {
    scheme: "legacy",
    period: "month",
    trial_amount: 3,
    recurring_amount: 299,
  });
});
