// Vastu for the v2 planner: which way is north on the plot, and where rooms should be.
//
// The road is on the side the house faces ("facing"). The plan has the road at y = 0 and x along
// it, and the app draws it with the road at the bottom, x to the right. So for a house facing:
//   S   east is +x, north is +y (an ordinary map)
//   N   east is -x, north is -y
//   E   north is +x, east is -y
//   W   north is -x, east is +y
//
// Placements when Vastu is on: kitchen in the south-east, master bedroom in the south-west, pooja
// in the north-east, no toilet in the north-east, stairs in the south or west, and the entrance on
// the road side (always true of these plans). Corners are quarters of the plot; "no toilet in the
// north-east" is the north-east ninth (the corner itself), as Vastu reads it.

import type { Facing } from "./house_v2_choices.ts";

/** A compass direction as a unit step on the plot: [dx, dy]. */
type Axis = readonly [number, number];

const AXES: Record<Facing, { east: Axis; north: Axis }> = {
  S: { east: [1, 0], north: [0, 1] },
  N: { east: [-1, 0], north: [0, -1] },
  E: { east: [0, -1], north: [1, 0] },
  W: { east: [0, 1], north: [-1, 0] },
};

/** Where a point is, from -1 (far west / south) to 1 (far east / north) of the plot's middle. */
export function compassOf(
  facing: Facing,
  x: number,
  y: number,
  widthFt: number,
  lengthFt: number,
): { east: number; north: number } {
  const u = (2 * x) / widthFt - 1;
  const v = (2 * y) / lengthFt - 1;
  const { east, north } = AXES[facing];
  return { east: u * east[0] + v * east[1], north: u * north[0] + v * north[1] };
}

export type Corner = "NE" | "NW" | "SE" | "SW";

/** The side of the plot (left or right of the middle, front or back) a compass corner is on. */
export function cornerSides(facing: Facing, corner: Corner): { right: boolean; back: boolean } {
  const e = corner.endsWith("E") ? 1 : -1;
  const n = corner.startsWith("N") ? 1 : -1;
  const { east, north } = AXES[facing];
  const dx = e * east[0] + n * north[0];
  const dy = e * east[1] + n * north[1];
  return { right: dx > 0, back: dy > 0 };
}

const EPSILON = 1e-6;

/** Whether a room's middle is in [corner]'s quarter of the plot. */
export function inCorner(
  facing: Facing,
  corner: Corner,
  room: { x: number; y: number; w: number; h: number },
  widthFt: number,
  lengthFt: number,
): boolean {
  const { east, north } = compassOf(facing, room.x + room.w / 2, room.y + room.h / 2, widthFt, lengthFt);
  const e = corner.endsWith("E") ? 1 : -1;
  const n = corner.startsWith("N") ? 1 : -1;
  return east * e > EPSILON && north * n > EPSILON;
}

/** Whether a room's middle is in the north-east ninth of the plot. */
export function inNorthEastNinth(
  facing: Facing,
  room: { x: number; y: number; w: number; h: number },
  widthFt: number,
  lengthFt: number,
): boolean {
  const { east, north } = compassOf(facing, room.x + room.w / 2, room.y + room.h / 2, widthFt, lengthFt);
  return east > 1 / 3 + EPSILON && north > 1 / 3 + EPSILON;
}

/** Whether stairs are in the south or the west half: anywhere but the north-east quarter. */
export function stairsOk(
  facing: Facing,
  room: { x: number; y: number; w: number; h: number },
  widthFt: number,
  lengthFt: number,
): boolean {
  return !inCorner(facing, "NE", room, widthFt, lengthFt);
}
