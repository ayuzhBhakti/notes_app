// The size table of the rule-based house planner, version 2 (house_plan_v2.ts).
//
// Every room the planner draws is checked against this table: a room is never smaller than its
// minimum or larger than its maximum, and a room people live in is never more than
// MAX_ASPECT times as long as it is wide. Sizes are from Indian practice (NBC 2016 minimums and
// common builder sizes), in feet, as "short side" and "long side" ranges. A room that does not fit
// is dropped (and the plan says so), never squeezed or stretched past these limits.

import { ROOM_TYPES, type RoomType } from "./house_types.ts";

/**
 * The kinds of space a v2 plan has: today's room kinds, and five that only v2 draws.
 *   passage     a corridor, 3.5 to 4 ft wide, from the living room to the bedrooms
 *   porch       the covered way in: a sit-out in front of the living room, or a walkway beside
 *               the parking to the front door
 *   dress       a walk-in wardrobe ("dress"), beside a bedroom's attached toilet
 *   open_space  ground left open: a front, side or back setback, a yard
 *   garden      open ground big enough to be a garden (at least 8 ft each way)
 *   terrace     an open roof on an upper floor, over rooms on the floor below
 */
export const V2_EXTRA_TYPES = ["passage", "porch", "dress", "open_space", "garden", "terrace"] as const;
export type V2ExtraType = (typeof V2_EXTRA_TYPES)[number];
export type V2RoomType = RoomType | V2ExtraType;

/** Open to the sky: not built, not counted in the built-up area, no door needed. */
export const OPEN_TYPES: ReadonlySet<V2RoomType> = new Set<V2RoomType>(["open_space", "garden", "terrace"]);

/** Rooms people live in: these keep the shape rule. */
export const HABITABLE_TYPES: ReadonlySet<V2RoomType> = new Set<V2RoomType>([
  "living",
  "lounge",
  "dining",
  "kitchen",
  "bedroom",
  "master_bedroom",
  "study",
]);

/** No room people live in is more than this many times as long as it is wide. */
export const MAX_ASPECT = 1.7;

/** Short side and long side, each [min, max], in feet; and the size the planner aims for. */
export interface SizeRule {
  short: readonly [number, number];
  long: readonly [number, number];
  /** The preferred short and long side. */
  pref: readonly [number, number];
}

/** The rooms of the table in the plan (§2.1), plus study, lounge, dress and shop. */
export const SIZE_TABLE: Readonly<Partial<Record<V2RoomType, SizeRule>>> = {
  // Up to 20 ft across: the drawing room of a house on a wide plot.
  living: { short: [12, 16], long: [12, 20], pref: [13, 15] },
  // As wide as the living room it stands over.
  lounge: { short: [10, 16], long: [10, 20], pref: [12, 14] },
  dining: { short: [9, 12], long: [9, 14], pref: [10, 11] },
  // Preferred 9 x 10.5: owner's review found 8 x 10 kitchens small (2026-12-17).
  kitchen: { short: [8, 10], long: [8, 12], pref: [9, 10.5] },
  master_bedroom: { short: [12, 14], long: [12, 16], pref: [12.5, 14] },
  bedroom: { short: [10, 13], long: [10, 14], pref: [11, 12] },
  study: { short: [8, 12], long: [9, 12], pref: [9, 10] },
  toilet: { short: [5, 7], long: [7, 9], pref: [5, 8] },
  pooja: { short: [4, 6], long: [4, 7], pref: [5, 5.5] },
  store: { short: [4, 8], long: [6, 8], pref: [5, 7] },
  utility: { short: [4, 8], long: [6, 8], pref: [5, 7] },
  dress: { short: [4, 7], long: [5, 9], pref: [5, 7] },
  shop: { short: [8, 16], long: [10, 24], pref: [11, 16] },
  // Dog-leg stairs: 7 to 8 ft wide, 12 to 14 ft long, the same on every floor.
  // Up to 10 ft wide: a stair hall with a landing, so a 10 ft column of a 20 ft plot can take the
  // stairs (without it a 20 x 40 G+1, the commonest plot, never got its proper layout; 2026-12-17).
  stairs: { short: [7, 10], long: [12, 14], pref: [7.5, 12.5] },
};

/** A passage's width, and the shortest stretch of passage drawn. */
// 3 ft only where a narrow plot needs it (3.5 is preferred); above the NBC minimum for a house.
export const PASSAGE_WIDTH: readonly [number, number] = [3, 4];
/** A balcony's depth. */
export const BALCONY_DEPTH: readonly [number, number] = [4, 6];
/** A porch's narrow side: a walkway or a sit-out. */
export const PORCH_DEPTH: readonly [number, number] = [3.5, 10];
/** The least a strip of corridor, balcony or porch measures the other way. */
const STRIP_MIN_LENGTH = 3.5;
/** A garden is at least this wide each way; smaller open ground is "open space". */
export const GARDEN_MIN_SIDE = 8;

/**
 * Parking, by what it holds. Width is along the road (x), depth away from it (y): a car goes in
 * nose first. Two cars stand side by side or one behind the other (tandem).
 */
export const PARKING_SHAPES = {
  car1: { w: [9, 16], d: [15, 20] },
  car2Side: { w: [17, 24], d: [15, 20] },
  car2Tandem: { w: [9, 14], d: [30, 36] },
  bike: { w: [4, 14], d: [6, 12] },
} as const;

const EPSILON = 1e-6;

function within(value: number, range: readonly [number, number]): boolean {
  return value >= range[0] - EPSILON && value <= range[1] + EPSILON;
}

/** How many cars a parking of this size holds: 2, 1, or 0 (a bike's). Null for no parking at all. */
export function parkingCapacity(w: number, d: number): 0 | 1 | 2 | null {
  const fits = (shape: { w: readonly [number, number]; d: readonly [number, number] }) =>
    within(w, shape.w) && within(d, shape.d);
  if (fits(PARKING_SHAPES.car2Side) || fits(PARKING_SHAPES.car2Tandem)) return 2;
  if (fits(PARKING_SHAPES.car1)) return 1;
  if (fits(PARKING_SHAPES.bike)) return 0;
  return null;
}

/** Whether one side is within [range] and the other at least [minOther]. */
function strip(w: number, d: number, range: readonly [number, number], minOther: number): boolean {
  return (within(w, range) && d >= minOther - EPSILON) || (within(d, range) && w >= minOther - EPSILON);
}

/**
 * Whether a room of [type], [w] ft along the road and [d] ft away from it, keeps the table:
 * its size within the limits and, for a room people live in, its shape.
 */
export function sizeOk(type: V2RoomType, w: number, d: number): boolean {
  if (!(w > EPSILON && d > EPSILON)) return false;
  if (OPEN_TYPES.has(type)) return true;
  switch (type) {
    case "passage":
      return strip(w, d, PASSAGE_WIDTH, 3);
    case "balcony":
      return strip(w, d, BALCONY_DEPTH, STRIP_MIN_LENGTH);
    case "porch":
      return strip(w, d, PORCH_DEPTH, STRIP_MIN_LENGTH);
    case "parking":
      return parkingCapacity(w, d) !== null;
    default: {
      const rule = SIZE_TABLE[type];
      if (!rule) return false;
      const short = Math.min(w, d);
      const long = Math.max(w, d);
      if (!within(short, rule.short) || !within(long, rule.long)) return false;
      return !HABITABLE_TYPES.has(type) || long / short <= MAX_ASPECT + EPSILON;
    }
  }
}

/**
 * How far a room of [type] at [w] x [d] is from the size the planner aims for, in feet. Only
 * compares rooms of the same kind; infinite for a size the table refuses.
 */
export function sizeCost(type: V2RoomType, w: number, d: number): number {
  if (!sizeOk(type, w, d)) return Number.POSITIVE_INFINITY;
  const rule = SIZE_TABLE[type];
  if (!rule) return 0;
  const short = Math.min(w, d);
  const long = Math.max(w, d);
  return Math.abs(short - rule.pref[0]) + Math.abs(long - rule.pref[1]);
}

/** Every kind of space a v2 plan can hold, for checks. */
export function isV2RoomType(value: unknown): value is V2RoomType {
  return typeof value === "string" &&
    ((ROOM_TYPES as readonly string[]).includes(value) || (V2_EXTRA_TYPES as readonly string[]).includes(value));
}
