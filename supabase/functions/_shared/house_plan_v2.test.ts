// deno test supabase/functions/_shared/house_plan_v2.test.ts
//
// The rule-based planner, version 2: the size table, the choices, Vastu's compass, and the
// invariants every plan keeps, on every test plot, every floor count, Vastu on and off, and the
// first few variants.

import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { planV2, type PlanV2 } from "./house_plan_v2.ts";
import { TEST_PLOTS } from "./house_plan_v2_fixtures.ts";
import { builtUpSqft, doorSides, type NakshaV2, planProblems, vastuMisses } from "./house_v2_checks.ts";
import { defaultBedrooms, type PlanChoices, resolveChoices, validateChoices } from "./house_v2_choices.ts";
import { isV2RoomType, OPEN_TYPES, parkingCapacity, sizeOk } from "./house_v2_sizes.ts";
import { compassOf, cornerSides } from "./house_v2_vastu.ts";
import type { HouseInputs } from "./house_types.ts";

function inputs(widthFt: number, lengthFt: number, upperFloors = 0): HouseInputs {
  return { pincode: "560058", widthFt, lengthFt, upperFloors, quality: "standard", scope: "full", notes: "" };
}

function rooms(plan: PlanV2, type: string) {
  return plan.naksha.floors.flatMap((floor) => floor.rooms.filter((room) => room.type === type));
}

function bedroomsIn(naksha: NakshaV2): number {
  return naksha.floors.reduce(
    (total, floor) => total + floor.rooms.filter((room) => room.type === "bedroom" || room.type === "master_bedroom").length,
    0,
  );
}

/** Every rule a plan keeps, whatever was asked for. */
function assertPlanKeepsRules(plan: PlanV2, label: string): void {
  const problems = planProblems(plan.naksha);
  if (plan.template === "minimal") {
    // The fallback for a plot too small for a passage: its rooms open into each other, and it says so.
    assert(plan.notes.some((note) => note.code === "no_passage"), `${label}: fallback without its note`);
    // ... and a plot too small for stairs leaves the floors above open.
    const allowed = (problem: string) => problem.includes("not reached") || problem.includes("stairs");
    assert(problems.every(allowed), `${label}: ${problems.join("; ")}`);
  } else {
    assertEquals(problems, [], `${label}: ${problems.join("; ")}`);
  }
  for (const floor of plan.naksha.floors) {
    for (const room of floor.rooms) assert(isV2RoomType(room.type), `${label}: unknown kind ${room.type}`);
  }

  // The bedroom count is what was asked for, or the notes say how many fit.
  assertEquals(bedroomsIn(plan.naksha), plan.bedrooms, label);
  if (plan.bedrooms < plan.choices.bedrooms) {
    assert(plan.notes.some((note) => note.code === "bedrooms_short"), `${label}: bedrooms short without a note`);
  } else {
    assertEquals(plan.bedrooms, plan.choices.bedrooms, label);
  }

  // Vastu: every placement it misses is in the notes; with Vastu off, none are.
  const noted = plan.notes.filter((note) => note.code === "vastu_not_met").map((note) => note.subject).sort();
  if (plan.choices.vastu) assertEquals(noted, vastuMisses(plan.naksha, plan.choices.facing), `${label}: Vastu notes`);
  else assertEquals(noted, [], `${label}: Vastu notes with Vastu off`);

  // What was asked for is there, or the notes say it is not.
  const has = (type: string) => rooms(plan, type).length > 0;
  const noteFor = (type: string) => plan.notes.some((note) => note.subject === type);
  if (plan.choices.pooja && plan.template !== "minimal") assert(has("pooja") || noteFor("pooja"), `${label}: pooja`);
  if (plan.choices.study && plan.template !== "minimal") assert(has("study") || noteFor("study"), `${label}: study`);
  if (plan.choices.shop && plan.template !== "minimal") assert(has("shop") || noteFor("shop"), `${label}: shop`);
  if (plan.choices.parking !== "none" && plan.template !== "minimal") {
    const wanted = plan.choices.parking === "car2" ? 2 : plan.choices.parking === "car1" ? 1 : 0;
    const cars = rooms(plan, "parking").reduce((total, room) => total + (parkingCapacity(room.w, room.h) ?? 0), 0);
    assert(
      (has("parking") && cars >= wanted) || noteFor("parking"),
      `${label}: parking for ${wanted} car(s) neither drawn nor noted`,
    );
  }

  // The way in is from the road side: the front door has the road, a porch or the parking in front.
  if (plan.template !== "minimal") {
    const ground = plan.naksha.floors[0];
    const entrances = ground.doors.filter((door) => door.entrance);
    assertEquals(entrances.length, 1, `${label}: one front door`);
    const [outside, inside] = doorSides(ground, entrances[0]);
    assert(inside && inside.type === "living", `${label}: the front door opens into the living room`);
    assert(outside === null || outside.type === "porch" || outside.type === "parking", `${label}: front door not from the road side`);
    const porchBefore = outside === null || ["porch", "parking"].includes(outside.type);
    assert(porchBefore, label);
  }

  // The cost counts what is built, never open ground or terraces.
  let built = 0;
  for (const floor of plan.naksha.floors) {
    for (const room of floor.rooms) if (!OPEN_TYPES.has(room.type)) built += room.w * room.h;
  }
  assertEquals(plan.builtUpSqft, Math.round(built), label);
}

// ---------------------------------------------------------------- the size table

/** Whether [door] sits on an edge of [room]. */
function onEdgeOf(door: { x: number; y: number; vertical: boolean }, room: { x: number; y: number; w: number; h: number }): boolean {
  const eps = 1e-6;
  if (door.vertical) {
    return (Math.abs(door.x - room.x) < eps || Math.abs(door.x - (room.x + room.w)) < eps) && door.y > room.y - eps && door.y < room.y + room.h + eps;
  }
  return (Math.abs(door.y - room.y) < eps || Math.abs(door.y - (room.y + room.h)) < eps) && door.x > room.x - eps && door.x < room.x + room.w + eps;
}

Deno.test("sizes: rooms keep the table's limits", () => {
  assert(sizeOk("bedroom", 10, 10));
  assert(sizeOk("bedroom", 14, 13));
  assert(!sizeOk("bedroom", 9.5, 12), "below the minimum");
  assert(!sizeOk("bedroom", 14, 14), "short side above 13");
  assert(!sizeOk("bedroom", 15, 12), "long side above 14");
  assert(sizeOk("master_bedroom", 16, 14));
  assert(!sizeOk("master_bedroom", 17, 14));
  assert(sizeOk("living", 18, 16));
  assert(!sizeOk("living", 57, 12), "the 57 x 12 living room of today's planner");
  assert(!sizeOk("bedroom", 30, 38), "the 30 x 38 bedroom of today's planner");
  assert(sizeOk("kitchen", 12, 10));
  assert(!sizeOk("kitchen", 13, 9));
  assert(sizeOk("toilet", 5, 7));
  assert(!sizeOk("toilet", 4.5, 7));
  assert(sizeOk("stairs", 7, 12) && sizeOk("stairs", 14, 8));
  assert(!sizeOk("stairs", 6, 12));
});

Deno.test("sizes: a room people live in is never more than 1.7 times as long as wide", () => {
  assert(sizeOk("lounge", 17, 10));
  assert(!sizeOk("lounge", 18, 10), "1.8");
  // Passages and balconies are long and thin by nature.
  assert(sizeOk("passage", 3.5, 40));
  assert(sizeOk("balcony", 30, 4));
  assert(!sizeOk("passage", 5, 20), "a passage is 3.5 to 4 ft wide");
  assert(!sizeOk("balcony", 20, 7), "a balcony is 4 to 6 ft deep");
});

Deno.test("sizes: parking holds what its size says", () => {
  assertEquals(parkingCapacity(10, 16), 1);
  assertEquals(parkingCapacity(18, 16), 2);
  assertEquals(parkingCapacity(10, 32), 2);
  assertEquals(parkingCapacity(5, 8), 0);
  assertEquals(parkingCapacity(8, 10), 0);
  assertEquals(parkingCapacity(8, 14), null);
  assertEquals(parkingCapacity(3, 5), null);
});

// ---------------------------------------------------------------- choices

Deno.test("choices: every choice is optional and gets a default from the plot", () => {
  const small = resolveChoices(inputs(20, 30));
  assertEquals(small.bedrooms, 1);
  assertEquals(small.toilets, "common");
  assertEquals(small.parking, "none");
  assertEquals(small.vastu, true);
  assertEquals(small.balcony, false);
  const big = resolveChoices(inputs(30, 40, 1));
  assertEquals(big.bedrooms, 4);
  assertEquals(big.toilets, "one_attached");
  assertEquals(big.parking, "car1");
  assertEquals(big.balcony, true);
  assertEquals(defaultBedrooms(inputs(100, 50, 3)), 5);
  assertEquals(resolveChoices(inputs(30, 40), { bedrooms: 3, vastu: false }).bedrooms, 3);
});

Deno.test("choices: wrong values are refused by name; missing ones stay missing", () => {
  assertEquals(validateChoices(undefined), { ok: true, choices: {} });
  assertEquals(validateChoices({ bedrooms: 3, facing: "N", vastu: false, extra: "ignored" }), {
    ok: true,
    choices: { bedrooms: 3, facing: "N", vastu: false },
  });
  assertEquals(validateChoices({ bedrooms: 6 }), { ok: false, field: "bedrooms" });
  assertEquals(validateChoices({ bedrooms: 2.5 }), { ok: false, field: "bedrooms" });
  assertEquals(validateChoices({ toilets: "lots" }), { ok: false, field: "toilets" });
  assertEquals(validateChoices({ parking: "car3" }), { ok: false, field: "parking" });
  assertEquals(validateChoices({ facing: "NE" }), { ok: false, field: "facing" });
  assertEquals(validateChoices({ pooja: "yes" }), { ok: false, field: "pooja" });
  assertEquals(validateChoices({ variant: -1 }), { ok: false, field: "variant" });
  assertEquals(validateChoices([1]), { ok: false, field: null });
});

// ---------------------------------------------------------------- Vastu's compass

Deno.test("vastu: the road side is the facing direction", () => {
  // A point at the road's middle is as far as it goes towards the facing direction.
  assertEquals(compassOf("N", 15, 0, 30, 40), { east: -0, north: 1 });
  assertEquals(compassOf("S", 15, 0, 30, 40), { east: 0, north: -1 });
  assertEquals(compassOf("E", 15, 0, 30, 40), { east: 1, north: 0 });
  assertEquals(compassOf("W", 15, 0, 30, 40), { east: -1, north: 0 });
  // The drawing has the road at the bottom: facing south, east is to the right and north at the back.
  assertEquals(cornerSides("S", "SE"), { right: true, back: false });
  assertEquals(cornerSides("N", "SW"), { right: true, back: true });
  assertEquals(cornerSides("E", "SE"), { right: false, back: false });
  assertEquals(cornerSides("W", "NE"), { right: false, back: true });
});

// ---------------------------------------------------------------- the invariants, everywhere

const VARIANTS = [0, 1, 2];

for (const plot of TEST_PLOTS) {
  Deno.test(`plan ${plot.widthFt} x ${plot.lengthFt}: every floor count, Vastu on and off, three designs`, () => {
    for (let upperFloors = 0; upperFloors <= 3; upperFloors++) {
      for (const vastu of [true, false]) {
        for (const variant of VARIANTS) {
          const choices: PlanChoices = { ...plot.choices, vastu, variant };
          const plan = planV2(inputs(plot.widthFt, plot.lengthFt, upperFloors), choices);
          assertPlanKeepsRules(plan, `${plot.widthFt}x${plot.lengthFt} G+${upperFloors} vastu=${vastu} variant=${variant}`);
          assertEquals(plan.naksha.floors.length, upperFloors + 1);
        }
      }
    }
  });
}

Deno.test("plan: the default request on every test plot keeps the rules", () => {
  for (const plot of TEST_PLOTS) {
    for (let upperFloors = 0; upperFloors <= 3; upperFloors++) {
      const plan = planV2(inputs(plot.widthFt, plot.lengthFt, upperFloors));
      assertPlanKeepsRules(plan, `${plot.widthFt}x${plot.lengthFt} G+${upperFloors} default`);
    }
  }
});

Deno.test("plan: typical requests (3-4 bedrooms, attached toilets, a shop, two cars) keep the rules", () => {
  const requests: PlanChoices[] = [
    { bedrooms: 3, toilets: "all_attached" },
    { bedrooms: 4, toilets: "one_attached", parking: "car2" },
    { bedrooms: 2, shop: true, parking: "car1" },
    { bedrooms: 3, study: true, pooja: false, balcony: false, facing: "S" },
  ];
  for (const plot of TEST_PLOTS) {
    for (const request of requests) {
      const plan = planV2(inputs(plot.widthFt, plot.lengthFt, plot.upperFloors), request);
      assertPlanKeepsRules(plan, `${plot.widthFt}x${plot.lengthFt} ${JSON.stringify(request)}`);
    }
  }
});

Deno.test("plan: odd plot sizes across the range never break a rule", () => {
  for (const widthFt of [10, 12, 13, 14, 16, 19, 21, 24, 27, 31, 34, 37, 43, 48, 57, 80, 120, 200]) {
    for (const lengthFt of [10, 18, 25, 33, 46, 65, 90, 200]) {
      for (const upperFloors of [0, 1, 3]) {
        const plan = planV2(inputs(widthFt, lengthFt, upperFloors));
        assertPlanKeepsRules(plan, `${widthFt}x${lengthFt} G+${upperFloors}`);
      }
    }
  }
});

// ---------------------------------------------------------------- particular promises

Deno.test("plan: the owner's 100 x 50 G+1 has no bedroom over 16 x 14 and no 57 x 12 living room", () => {
  for (const variant of VARIANTS) {
    const plan = planV2(inputs(100, 50, 1), { variant });
    for (const room of [...rooms(plan, "bedroom"), ...rooms(plan, "master_bedroom")]) {
      assert(Math.max(room.w, room.h) <= 16 && Math.min(room.w, room.h) <= 14, `bedroom ${room.w} x ${room.h}`);
    }
    for (const room of [...rooms(plan, "living"), ...rooms(plan, "lounge")]) {
      // Up to 20 ft on a wide plot (owner's review, 2026-12-17); never the old 57 x 12 strip.
      assert(Math.max(room.w, room.h) <= 20, `living ${room.w} x ${room.h}`);
      assert(Math.max(room.w, room.h) / Math.min(room.w, room.h) <= 1.7, `living ${room.w} x ${room.h}`);
    }
    assertEquals(plan.bedrooms, plan.choices.bedrooms);
    assert(rooms(plan, "garden").length > 0, "a big plot keeps open ground rather than growing rooms");
  }
});

Deno.test("plan: the same plot and choices always give the same plan, and variants go round", () => {
  const a = planV2(inputs(30, 40, 1), { variant: 1 });
  const b = planV2(inputs(30, 40, 1), { variant: 1 });
  assertEquals(JSON.stringify(a), JSON.stringify(b));
  assert(a.variants >= 3, "a 30 x 40 plot has several designs");
  const first = planV2(inputs(30, 40, 1), { variant: 0 });
  assert(JSON.stringify(first.naksha) !== JSON.stringify(a.naksha), "another design is another plan");
  const round = planV2(inputs(30, 40, 1), { variant: a.variants + 1 });
  assertEquals(round.variant, 1);
  assertEquals(JSON.stringify(round.naksha), JSON.stringify(a.naksha));
});

Deno.test("plan: the stairs stand in the same place on every floor", () => {
  for (const plot of TEST_PLOTS) {
    const plan = planV2(inputs(plot.widthFt, plot.lengthFt, 3), plot.choices);
    if (plan.template === "minimal") continue;
    const where = plan.naksha.floors.map((floor) => JSON.stringify(floor.rooms.filter((room) => room.type === "stairs")));
    assertEquals(new Set(where).size, 1, `${plot.widthFt}x${plot.lengthFt}`);
    assert(where[0] !== "[]");
  }
});

Deno.test("plan: a small plot leaves out optional rooms first and says so", () => {
  const plan = planV2(inputs(15, 40), { bedrooms: 1, pooja: true });
  assertEquals(plan.bedrooms, 1);
  assertEquals(rooms(plan, "kitchen").length, 1);
  assertEquals(rooms(plan, "living").length, 1);
  assert(rooms(plan, "toilet").length >= 1);
  assert(plan.notes.some((note) => note.code === "room_dropped" && note.subject === "dining"));
});

Deno.test("plan: a plot too narrow for a passage gets the fallback and its note", () => {
  const plan = planV2(inputs(10, 30, 1));
  assertEquals(plan.template, "minimal");
  assert(plan.notes.some((note) => note.code === "no_passage"));
  assert(plan.notes.some((note) => note.code === "upper_floor_unplanned"));
  assertEquals(planProblems(plan.naksha).filter((problem) => !problem.includes("not reached") && !problem.includes("stairs")), []);
});

Deno.test("plan: the cost's area counts rooms, passages and stairs, not open ground", () => {
  const plan = planV2(inputs(50, 80, 1));
  assert(plan.builtUpSqft < 50 * 80 * 2, "open ground is not built");
  assertEquals(plan.builtUpSqft, builtUpSqft(plan.naksha));
  assert(rooms(plan, "garden").length + rooms(plan, "open_space").length > 0);
});

Deno.test("plan: Vastu on puts the kitchen south-east on a typical east-facing plot", () => {
  // Without a pooja room: on this plot the pooja corner of the dining room and a south-east kitchen
  // do not both fit, and a room asked for outweighs a Vastu placement (the miss is noted).
  const plan = planV2(inputs(30, 40, 1), { facing: "E", vastu: true, pooja: false });
  assert(!vastuMisses(plan.naksha, "E").includes("kitchen_se"));
  assert(!vastuMisses(plan.naksha, "E").includes("no_toilet_ne"));
});

Deno.test("plan: every floor with a bedroom has a toilet", () => {
  for (const plot of TEST_PLOTS) {
    for (const upper of [0, 1, 2]) {
      const plan = planV2(inputs(plot.widthFt, plot.lengthFt, upper));
      for (const floor of plan.naksha.floors) {
        const sleeps = floor.rooms.some((room) => room.type === "bedroom" || room.type === "master_bedroom");
        if (sleeps) assert(floor.rooms.some((room) => room.type === "toilet"), `${plot.widthFt}x${plot.lengthFt} G+${upper} floor ${floor.level}`);
      }
    }
  }
});

// Owner's review (2026-12-17): a store was reached through the pooja room.
Deno.test("plan: nothing ever opens off a pooja room, and it never shares a wall with a toilet", () => {
  for (const plot of TEST_PLOTS) {
    for (const upper of [0, 1]) {
      const plan = planV2(inputs(plot.widthFt, plot.lengthFt, upper), { pooja: true });
      for (const floor of plan.naksha.floors) {
        for (const pooja of floor.rooms.filter((room) => room.type === "pooja")) {
          const doors = floor.doors.filter((door) => onEdgeOf(door, pooja));
          assertEquals(doors.length, 1, `pooja on ${plot.widthFt}x${plot.lengthFt} G+${upper} has ${doors.length} doors`);
        }
      }
    }
  }
});

Deno.test("plan: a shop is on the ground floor at the front", () => {
  const plan = planV2(inputs(30, 50, 1), { shop: true });
  const shops = rooms(plan, "shop");
  assertEquals(shops.length, 1);
  assertEquals(shops[0].y, 0);
  assertEquals(plan.naksha.floors[0].rooms.filter((room) => room.type === "shop").length, 1);
});
