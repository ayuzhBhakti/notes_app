// deno test supabase/functions/_shared/house_layout.test.ts
//
// The house plan ("naksha"): what the user may ask for, the rooms a plot gets by rule, and the
// packer that turns a list of rooms into a drawing that always fits. The AI only ever chooses the
// rooms; the geometry is ours, so these invariants hold for every plan a user can be shown.

import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { validateInputs } from "./house_inputs.ts";
import { defaultProgram } from "./house_program.ts";
import { layoutHouse } from "./house_layout.ts";
import type { FloorPlan, HouseInputs, RoomRect } from "./house_types.ts";

function inputs(overrides: Partial<HouseInputs> = {}): HouseInputs {
  return {
    pincode: "560058",
    widthFt: 30,
    lengthFt: 40,
    upperFloors: 0,
    quality: "standard",
    scope: "full",
    notes: "",
    ...overrides,
  };
}

const EPSILON = 1e-6;

function overlapArea(a: RoomRect, b: RoomRect): number {
  const w = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x);
  const h = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
  return w > EPSILON && h > EPSILON ? w * h : 0;
}

/**
 * Every plan, whatever the plot: rooms inside it, none overlapping, together covering all of it.
 * A boxed-in room is not one of those: it lies wholly inside one of them, in a corner, and no two
 * boxed-in rooms overlap.
 */
function assertTiles(floor: FloorPlan, widthFt: number, lengthFt: number): void {
  const rooms = floor.rooms.filter((room) => !room.inset);
  const insets = floor.rooms.filter((room) => room.inset);
  for (const inset of insets) {
    assert(inset.w > 0 && inset.h > 0, `${inset.type} has no size`);
    const parents = rooms.filter((room) =>
      inset.x >= room.x - EPSILON && inset.y >= room.y - EPSILON &&
      inset.x + inset.w <= room.x + room.w + EPSILON && inset.y + inset.h <= room.y + room.h + EPSILON
    );
    assertEquals(parents.length, 1, `${inset.type} is not inside one room`);
    const [parent] = parents;
    assert(inset.w <= parent.w / 2 + EPSILON && inset.h <= parent.h / 2 + EPSILON, `${inset.type} takes over its ${parent.type}`);
    const atSide = Math.abs(inset.x - parent.x) < EPSILON || Math.abs(inset.x + inset.w - parent.x - parent.w) < EPSILON;
    const atBack = Math.abs(inset.y + inset.h - parent.y - parent.h) < EPSILON;
    assert(atSide && atBack, `${inset.type} is not in a back corner of its ${parent.type}`);
  }
  for (let i = 0; i < insets.length; i++) {
    for (let j = i + 1; j < insets.length; j++) {
      assertEquals(overlapArea(insets[i], insets[j]), 0, `boxed-in ${insets[i].type} overlaps ${insets[j].type}`);
    }
  }
  floor = { ...floor, rooms };
  let area = 0;
  for (const room of floor.rooms) {
    assert(room.w > 0 && room.h > 0, `${room.type} has no size`);
    assert(room.x >= -EPSILON && room.y >= -EPSILON, `${room.type} starts outside the plot`);
    assert(room.x + room.w <= widthFt + EPSILON, `${room.type} is wider than the plot`);
    assert(room.y + room.h <= lengthFt + EPSILON, `${room.type} is deeper than the plot`);
    area += room.w * room.h;
  }
  for (let i = 0; i < floor.rooms.length; i++) {
    for (let j = i + 1; j < floor.rooms.length; j++) {
      assertEquals(overlapArea(floor.rooms[i], floor.rooms[j]), 0, `${floor.rooms[i].type} overlaps ${floor.rooms[j].type}`);
    }
  }
  assert(Math.abs(area - widthFt * lengthFt) < 0.01, `rooms cover ${area} of ${widthFt * lengthFt} sq ft`);
}

// ---------------------------------------------------------------- inputs

Deno.test("validateInputs: a filled form is accepted and tidied", () => {
  const result = validateInputs({
    pincode: " 560058 ",
    plot_width_ft: 30,
    plot_length_ft: "40",
    upper_floors: 1,
    quality: "premium",
    scope: "structure",
    notes: "  3 bedrooms,\u0000 parking in front  ",
  });
  assert(result.ok);
  assertEquals(result.inputs, {
    pincode: "560058",
    widthFt: 30,
    lengthFt: 40,
    upperFloors: 1,
    quality: "premium",
    scope: "structure",
    notes: "3 bedrooms, parking in front",
  });
});

Deno.test("validateInputs: each wrong field is named", () => {
  const good = { pincode: "560058", plot_width_ft: 30, plot_length_ft: 40, upper_floors: 0, quality: "basic", scope: "full" };
  const field = (override: Record<string, unknown>) => {
    const result = validateInputs({ ...good, ...override });
    return result.ok ? null : result.field;
  };
  assertEquals(field({}), null);
  assertEquals(field({ pincode: "56005" }), "pincode");
  assertEquals(field({ pincode: "060058" }), "pincode");
  assertEquals(field({ plot_width_ft: 9 }), "plot_width_ft");
  assertEquals(field({ plot_width_ft: 20.5 }), "plot_width_ft");
  assertEquals(field({ plot_length_ft: 201 }), "plot_length_ft");
  assertEquals(field({ plot_length_ft: "forty" }), "plot_length_ft");
  assertEquals(field({ upper_floors: 4 }), "upper_floors");
  assertEquals(field({ upper_floors: -1 }), "upper_floors");
  assertEquals(field({ quality: "luxury" }), "quality");
  assertEquals(field({ scope: "everything" }), "scope");
  assertEquals(field({ notes: "x".repeat(501) }), "notes");
  assertEquals(validateInputs(null).ok, false);
  assertEquals(validateInputs("560058").ok, false);
});

Deno.test("validateInputs: characters that hide or reorder text are taken out of the notes", () => {
  const result = validateInputs({
    pincode: "110001",
    plot_width_ft: 20,
    plot_length_ft: 60,
    upper_floors: 0,
    quality: "basic",
    scope: "full",
    // A right-to-left override, a zero-width space and a byte-order mark.
    notes: "3 bed\u202erooms\u200b and\ufeff parking",
  });
  assert(result.ok);
  assertEquals(result.inputs.notes, "3 bedrooms and parking");
});

Deno.test("validateInputs: notes are optional and default to empty", () => {
  const result = validateInputs({ pincode: "110001", plot_width_ft: 20, plot_length_ft: 60, upper_floors: 0, quality: "basic", scope: "full" });
  assert(result.ok);
  assertEquals(result.inputs.notes, "");
});

// ---------------------------------------------------------------- the rooms a plot gets by rule

Deno.test("defaultProgram: one floor per storey, each with at least two rooms", () => {
  for (const upperFloors of [0, 1, 2, 3]) {
    const program = defaultProgram(inputs({ upperFloors }));
    assertEquals(program.map((floor) => floor.level), Array.from({ length: upperFloors + 1 }, (_, i) => i));
    for (const floor of program) assert(floor.rooms.length >= 2, `floor ${floor.level} has ${floor.rooms.length} rooms`);
  }
});

Deno.test("defaultProgram: every home has a living room, a kitchen and a toilet", () => {
  for (const [widthFt, lengthFt] of [[12, 25], [20, 30], [30, 40], [40, 60], [60, 20]]) {
    for (const upperFloors of [0, 2]) {
      const types = defaultProgram(inputs({ widthFt, lengthFt, upperFloors })).flatMap((floor) => floor.rooms.map((room) => room.type));
      for (const needed of ["living", "kitchen", "toilet"]) {
        assert(types.includes(needed as never), `${widthFt}x${lengthFt} G+${upperFloors} has no ${needed}`);
      }
    }
  }
});

Deno.test("defaultProgram: a bigger plot gets more bedrooms", () => {
  const bedrooms = (widthFt: number, lengthFt: number) =>
    defaultProgram(inputs({ widthFt, lengthFt }))[0].rooms.filter((room) => room.type === "bedroom" || room.type === "master_bedroom").length;
  assertEquals(bedrooms(12, 25), 1);
  assertEquals(bedrooms(20, 30), 2);
  assert(bedrooms(40, 60) >= 3);
});

Deno.test("defaultProgram: the stairs are the packer's business, never a room in the list", () => {
  const types = defaultProgram(inputs({ upperFloors: 2 })).flatMap((floor) => floor.rooms.map((room) => room.type));
  assertEquals(types.includes("stairs"), false);
});

// ---------------------------------------------------------------- the packer

const PLOTS: Array<[number, number]> = [
  [10, 20], [12, 25], [15, 40], [20, 30], [20, 60], [25, 50], [30, 40], [30, 60], [40, 60], [60, 20], [60, 40], [80, 120], [200, 200],
];

Deno.test("layoutHouse: every plot is covered exactly, with no overlap, on every floor", () => {
  for (const [widthFt, lengthFt] of PLOTS) {
    for (const upperFloors of [0, 1, 3]) {
      const house = inputs({ widthFt, lengthFt, upperFloors });
      const naksha = layoutHouse(house, defaultProgram(house));
      assertEquals(naksha.plot, { widthFt, lengthFt });
      assertEquals(naksha.floors.length, upperFloors + 1);
      for (const floor of naksha.floors) assertTiles(floor, widthFt, lengthFt);
    }
  }
});

Deno.test("layoutHouse: every room in the list is drawn once", () => {
  const house = inputs({ widthFt: 30, lengthFt: 40 });
  const program = defaultProgram(house);
  const naksha = layoutHouse(house, program);
  assertEquals(
    naksha.floors[0].rooms.map((room) => room.type).sort(),
    program[0].rooms.map((room) => room.type).sort(),
  );
});

Deno.test("layoutHouse: a room's own name is kept", () => {
  const house = inputs();
  const naksha = layoutHouse(house, [{
    level: 0,
    rooms: [
      { type: "living", zone: "front", weight: 200 },
      { type: "other", name: "Dukaan", zone: "front", weight: 120 },
      { type: "kitchen", zone: "back", weight: 100 },
    ],
  }]);
  assertEquals(naksha.floors[0].rooms.find((room) => room.type === "other")?.name, "Dukaan");
});

Deno.test("layoutHouse: front rooms face the road, back rooms the rear wall", () => {
  const house = inputs({ widthFt: 30, lengthFt: 60 });
  const floor = layoutHouse(house, defaultProgram(house)).floors[0];
  const living = floor.rooms.find((room) => room.type === "living")!;
  const lastBedroom = floor.rooms.filter((room) => room.type.includes("bedroom")).at(-1)!;
  assertEquals(living.y, 0);
  assert(Math.abs(lastBedroom.y + lastBedroom.h - 60) < EPSILON);
});

Deno.test("layoutHouse: rooms on an ordinary plot are usable sizes", () => {
  for (const [widthFt, lengthFt] of [[20, 30], [20, 60], [30, 40], [40, 60], [60, 20]]) {
    const house = inputs({ widthFt, lengthFt });
    for (const room of layoutHouse(house, defaultProgram(house)).floors[0].rooms) {
      const shortSide = Math.min(room.w, room.h);
      const small = ["toilet", "pooja", "store", "utility"].includes(room.type);
      assert(shortSide >= (small ? 3 : 6), `${widthFt}x${lengthFt}: ${room.type} is ${room.w} x ${room.h}`);
    }
  }
});

Deno.test("layoutHouse: a lone toilet in a deep band is boxed into a room, not stretched down it", () => {
  const house = inputs({ widthFt: 20, lengthFt: 60 });
  const rooms = layoutHouse(house, defaultProgram(house)).floors[0].rooms;
  const toilets = rooms.filter((room) => room.type === "toilet");
  assert(toilets.some((toilet) => toilet.inset), "no toilet was boxed in");
  for (const small of rooms.filter((room) => ["toilet", "pooja", "store"].includes(room.type))) {
    const longSide = Math.max(small.w, small.h);
    assert(longSide <= 8 + EPSILON, `${small.type} is ${small.w} x ${small.h}`);
  }
});

Deno.test("layoutHouse: no door opens into a boxed-in room by mistake", () => {
  for (const [widthFt, lengthFt] of PLOTS) {
    for (const upperFloors of [0, 2]) {
      const house = inputs({ widthFt, lengthFt, upperFloors });
      for (const floor of layoutHouse(house, defaultProgram(house)).floors) {
        const insets = floor.rooms.filter((room) => room.inset);
        // Every door strictly inside a boxed-in room's edge belongs to that room: exactly one each.
        for (const inset of insets) {
          const onIt = floor.doors.filter((door) =>
            door.x > inset.x + EPSILON && door.x < inset.x + inset.w - EPSILON &&
            door.y >= inset.y - EPSILON && door.y <= inset.y + inset.h + EPSILON
          );
          assertEquals(onIt.length, 1, `${widthFt}x${lengthFt} floor ${floor.level}: ${inset.type}`);
        }
      }
    }
  }
});

Deno.test("layoutHouse: walls sit on half-foot lines, so sizes read cleanly", () => {
  const house = inputs({ widthFt: 33, lengthFt: 47 });
  for (const room of layoutHouse(house, defaultProgram(house)).floors[0].rooms) {
    for (const value of [room.x, room.y, room.w, room.h]) {
      assert(Math.abs(value * 2 - Math.round(value * 2)) < EPSILON, `${room.type}: ${value}`);
    }
  }
});

Deno.test("layoutHouse: with upper floors the stairs are in the same place on every floor", () => {
  const house = inputs({ widthFt: 30, lengthFt: 50, upperFloors: 2 });
  const stairs = layoutHouse(house, defaultProgram(house)).floors.map((floor) => floor.rooms.filter((room) => room.type === "stairs"));
  for (const perFloor of stairs) assertEquals(perFloor.length, 1);
  const [first] = stairs[0];
  for (const [other] of stairs) assertEquals([other.x, other.y, other.w, other.h], [first.x, first.y, first.w, first.h]);
});

Deno.test("layoutHouse: a single-storey house has no stairs", () => {
  const house = inputs();
  assertEquals(layoutHouse(house, defaultProgram(house)).floors[0].rooms.some((room) => room.type === "stairs"), false);
});

Deno.test("layoutHouse: one way in from the road, and a door into every other room", () => {
  for (const [widthFt, lengthFt] of PLOTS) {
    for (const upperFloors of [0, 2]) {
      const house = inputs({ widthFt, lengthFt, upperFloors });
      const naksha = layoutHouse(house, defaultProgram(house));
      naksha.floors.forEach((floor) => {
        const entrances = floor.doors.filter((door) => door.entrance);
        // Only the ground floor opens onto the road.
        assertEquals(entrances.length, floor.level === 0 ? 1 : 0, `${widthFt}x${lengthFt} floor ${floor.level}`);
        if (floor.level === 0) assertEquals(entrances[0].y, 0);
        // A spanning tree of the rooms: each one reached through exactly one door.
        const inner = floor.doors.filter((door) => !door.entrance);
        assertEquals(inner.length, floor.rooms.length - 1, `${widthFt}x${lengthFt} floor ${floor.level}`);
        for (const door of floor.doors) {
          assert(door.x >= 0 && door.x <= widthFt && door.y >= 0 && door.y <= lengthFt);
        }
      });
    }
  }
});

Deno.test("layoutHouse: the same request always gives the same plan", () => {
  const house = inputs({ widthFt: 25, lengthFt: 50, upperFloors: 1 });
  assertEquals(layoutHouse(house, defaultProgram(house)), layoutHouse(house, defaultProgram(house)));
});

Deno.test("layoutHouse: a floor with a single room is refused, not drawn wrongly", () => {
  let message = "";
  try {
    layoutHouse(inputs({ upperFloors: 1 }), [
      { level: 0, rooms: [{ type: "living", zone: "front", weight: 100 }] },
      { level: 1, rooms: [{ type: "bedroom", zone: "back", weight: 100 }, { type: "toilet", zone: "back", weight: 30 }] },
    ]);
  } catch (error) {
    message = (error as Error).message;
  }
  assert(message.includes("at least two rooms"), message);
});
