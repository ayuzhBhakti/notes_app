// deno test supabase/functions/_shared/house_cost.test.ts
//
// The building cost ("kharcha"): plain arithmetic from the rate card, no AI. People will read
// these figures as money, so the sums must add up and a broken rate card must refuse, not guess.

import { assert, assertEquals, assertThrows } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { costOf, parseRates, type RateCard } from "./house_cost.ts";
import type { HouseInputs } from "./house_types.ts";

const RATES: RateCard = {
  basic: { full: 1500, structure: 850, finishing: 650 },
  standard: { full: 1900, structure: 1050, finishing: 850 },
  premium: { full: 2600, structure: 1350, finishing: 1250 },
};

function inputs(overrides: Partial<HouseInputs> = {}): HouseInputs {
  return {
    pincode: "560058",
    widthFt: 20,
    lengthFt: 60,
    upperFloors: 0,
    quality: "standard",
    scope: "full",
    notes: "",
    ...overrides,
  };
}

Deno.test("costOf: area times floors times the rate for the quality and the work", () => {
  const cost = costOf(inputs(), RATES);
  assertEquals(cost.builtUpSqft, 1200);
  assertEquals(cost.storeys, 1);
  assertEquals(cost.ratePerSqft, 1900);
  assertEquals(cost.total, 2_280_000);

  const twoFloorsPremium = costOf(inputs({ upperFloors: 1, quality: "premium", scope: "structure" }), RATES);
  assertEquals(twoFloorsPremium.builtUpSqft, 2400);
  assertEquals(twoFloorsPremium.storeys, 2);
  assertEquals(twoFloorsPremium.ratePerSqft, 1350);
  assertEquals(twoFloorsPremium.total, 3_240_000);
});

Deno.test("costOf: the total is a round figure, with a range either side", () => {
  const cost = costOf(inputs({ widthFt: 23, lengthFt: 37 }), RATES);
  // 851 sq ft x 1900 = 1,616,900: nobody quotes that to the rupee.
  assertEquals(cost.total, 1_617_000);
  assertEquals(cost.total % 1000, 0);
  assertEquals(cost.low, 1_455_000);
  assertEquals(cost.high, 1_779_000);
  assert(cost.low < cost.total && cost.total < cost.high);
});

Deno.test("costOf: the breakdown adds up to the total, to the rupee, and to 100 percent", () => {
  for (const scope of ["full", "structure", "finishing"] as const) {
    for (const [widthFt, lengthFt] of [[20, 60], [23, 37], [10, 10], [200, 200]]) {
      const cost = costOf(inputs({ widthFt, lengthFt, scope, upperFloors: 2 }), RATES);
      assertEquals(cost.items.reduce((sum, item) => sum + item.amount, 0), cost.total, `${scope} ${widthFt}x${lengthFt}`);
      assertEquals(cost.items.reduce((sum, item) => sum + item.percent, 0), 100, scope);
      for (const item of cost.items) assert(item.amount > 0 && item.percent > 0, `${scope}: ${item.key}`);
    }
  }
});

Deno.test("costOf: each kind of work is broken down into its own heads", () => {
  const keys = (scope: "full" | "structure" | "finishing") => costOf(inputs({ scope }), RATES).items.map((item) => item.key);
  // Structure is what holds the house up; finishing is what goes on afterwards.
  assert(keys("structure").includes("steel") && !keys("structure").includes("paint"));
  assert(keys("finishing").includes("paint") && !keys("finishing").includes("steel"));
  assert(keys("full").includes("steel") && keys("full").includes("paint"));
  assert(keys("full").includes("labour") && keys("structure").includes("labour") && keys("finishing").includes("labour"));
});

Deno.test("parseRates: nine rows make a rate card", () => {
  const rows = Object.entries(RATES).flatMap(([quality, byScope]) =>
    Object.entries(byScope).map(([scope, rate_per_sqft]) => ({ quality, scope, rate_per_sqft }))
  );
  assertEquals(parseRates(rows), RATES);
  // Postgres hands numerics over as text.
  assertEquals(parseRates(rows.map((row) => ({ ...row, rate_per_sqft: String(row.rate_per_sqft) }))), RATES);
});

Deno.test("parseRates: a missing, unknown or nonsense rate refuses the whole card", () => {
  const rows = Object.entries(RATES).flatMap(([quality, byScope]) =>
    Object.entries(byScope).map(([scope, rate_per_sqft]) => ({ quality, scope, rate_per_sqft: rate_per_sqft as unknown }))
  );
  assertThrows(() => parseRates(rows.slice(1)), Error, "rate card");
  assertThrows(() => parseRates(rows.map((row, i) => (i === 0 ? { ...row, rate_per_sqft: 0 } : row))), Error, "rate card");
  assertThrows(() => parseRates(rows.map((row, i) => (i === 0 ? { ...row, rate_per_sqft: -5 } : row))), Error, "rate card");
  assertThrows(() => parseRates(rows.map((row, i) => (i === 0 ? { ...row, rate_per_sqft: "lots" } : row))), Error, "rate card");
  assertThrows(() => parseRates(null), Error, "rate card");
});
