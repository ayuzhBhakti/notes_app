// The checks every v2 plan passes before anyone sees it (house_plan_v2.ts runs them on each
// candidate and throws away any that fails), and that the tests run on every test plot.
//
// In feet, on the plan as the app gets it.

import type { Door } from "./house_types.ts";
import type { Facing } from "./house_v2_choices.ts";
import { HABITABLE_TYPES, OPEN_TYPES, sizeOk, type V2RoomType } from "./house_v2_sizes.ts";
import { inCorner, inNorthEastNinth, stairsOk } from "./house_v2_vastu.ts";

export interface RoomV2 {
  type: V2RoomType;
  x: number;
  y: number;
  w: number;
  h: number;
}

export interface FloorV2 {
  level: number;
  rooms: RoomV2[];
  doors: Door[];
}

/** A v2 plan: today's Naksha shape, with the v2 room kinds and no boxed-in rooms. */
export interface NakshaV2 {
  plot: { widthFt: number; lengthFt: number };
  floors: FloorV2[];
}

const EPSILON = 1e-6;
const DOOR_FT = 3;
const GRID_FT = 0.5;

/** Rooms nobody walks through to reach another: you go in and come back out. */
const PASSABLE: ReadonlySet<V2RoomType> = new Set<V2RoomType>([
  "living",
  "lounge",
  "dining",
  "passage",
  "porch",
  "stairs",
  "parking",
  "balcony",
  "open_space",
  "garden",
  "terrace",
]);
/** Rooms that may be entered through the one room they belong to (an attached toilet, a dress). */
const ATTACHABLE: ReadonlySet<V2RoomType> = new Set<V2RoomType>(["toilet", "dress", "store", "utility", "balcony"]);

export function needsDoor(type: V2RoomType): boolean {
  return !(OPEN_TYPES.has(type) || type === "porch" || type === "parking" || type === "shop");
}

function onGrid(value: number): boolean {
  return Math.abs(value / GRID_FT - Math.round(value / GRID_FT)) < EPSILON;
}

function overlap(a: RoomV2, b: RoomV2): number {
  const w = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x);
  const h = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
  return w > EPSILON && h > EPSILON ? w * h : 0;
}

/** The rooms on either side of a door's opening; null for the road side of the plot. */
export function doorSides(floor: FloorV2, door: Door): [RoomV2 | null, RoomV2 | null] {
  const half = DOOR_FT / 2;
  const covers = (from: number, to: number) => from <= (door.vertical ? door.y : door.x) - half + EPSILON &&
    to >= (door.vertical ? door.y : door.x) + half - EPSILON;
  let before: RoomV2 | null = null;
  let after: RoomV2 | null = null;
  for (const room of floor.rooms) {
    if (door.vertical) {
      if (!covers(room.y, room.y + room.h)) continue;
      if (Math.abs(room.x + room.w - door.x) < EPSILON) before = room;
      if (Math.abs(room.x - door.x) < EPSILON) after = room;
    } else {
      if (!covers(room.x, room.x + room.w)) continue;
      if (Math.abs(room.y + room.h - door.y) < EPSILON) before = room;
      if (Math.abs(room.y - door.y) < EPSILON) after = room;
    }
  }
  return [before, after];
}

function label(room: RoomV2): string {
  return `${room.type} ${room.w}x${room.h} at ${room.x},${room.y}`;
}

/** Everything wrong with one floor; empty when nothing is. */
export function floorProblems(naksha: NakshaV2, floor: FloorV2): string[] {
  const problems: string[] = [];
  const { widthFt, lengthFt } = naksha.plot;
  let area = 0;
  for (const room of floor.rooms) {
    if (![room.x, room.y, room.w, room.h].every(onGrid)) problems.push(`off the half-foot grid: ${label(room)}`);
    if (room.x < -EPSILON || room.y < -EPSILON || room.x + room.w > widthFt + EPSILON || room.y + room.h > lengthFt + EPSILON) {
      problems.push(`outside the plot: ${label(room)}`);
    }
    if (!sizeOk(room.type, room.w, room.h)) problems.push(`size outside the table: ${label(room)}`);
    area += room.w * room.h;
  }
  for (let i = 0; i < floor.rooms.length; i++) {
    for (let j = i + 1; j < floor.rooms.length; j++) {
      if (overlap(floor.rooms[i], floor.rooms[j]) > 0) problems.push(`overlap: ${label(floor.rooms[i])} / ${label(floor.rooms[j])}`);
    }
  }
  if (Math.abs(area - widthFt * lengthFt) > 0.01) problems.push(`rooms cover ${area} of ${widthFt * lengthFt} sq ft`);

  // Doors: on a wall two rooms share (or the road edge, for the way in), never on top of another.
  const graph = new Map<RoomV2, RoomV2[]>();
  const link = (a: RoomV2, b: RoomV2) => {
    graph.set(a, [...(graph.get(a) ?? []), b]);
    graph.set(b, [...(graph.get(b) ?? []), a]);
  };
  let entranceRoom: RoomV2 | null = null;
  const lines = new Map<string, Array<[number, number]>>();
  for (const door of floor.doors) {
    const [before, after] = doorSides(floor, door);
    const atRoad = !door.vertical && Math.abs(door.y) < EPSILON;
    if (before && after) link(before, after);
    else if (!(atRoad && after && (door.entrance || after.type === "shop"))) {
      problems.push(`door not on a shared wall at ${door.x},${door.y}`);
    }
    if (door.entrance) entranceRoom = after && (before === null || before.type === "porch" || before.type === "parking") ? after : before;
    const key = `${door.vertical ? "v" : "h"}${door.vertical ? door.x : door.y}`;
    const at = door.vertical ? door.y : door.x;
    const taken = lines.get(key) ?? [];
    if (taken.some(([from, to]) => at - DOOR_FT / 2 < to - EPSILON && at + DOOR_FT / 2 > from + EPSILON)) {
      problems.push(`doors clash at ${door.x},${door.y}`);
    }
    lines.set(key, [...taken, [at - DOOR_FT / 2, at + DOOR_FT / 2]]);
  }

  // Every room reached from the way in, never through a bedroom, toilet or kitchen.
  const roots = floor.level === 0
    ? (entranceRoom ? [entranceRoom] : [])
    : floor.rooms.filter((room) => room.type === "stairs");
  if (roots.length === 0) problems.push(floor.level === 0 ? "no front door" : "no stairs");
  const seen = new Set<RoomV2>(roots);
  const queue = [...roots];
  while (queue.length > 0) {
    const room = queue.shift()!;
    for (const next of graph.get(room) ?? []) {
      if (seen.has(next)) continue;
      if (!PASSABLE.has(room.type) && !ATTACHABLE.has(next.type)) continue;
      seen.add(next);
      if (PASSABLE.has(room.type)) queue.push(next);
      else if (PASSABLE.has(next.type)) queue.push(next);
    }
  }
  for (const room of floor.rooms) {
    if (needsDoor(room.type) && !seen.has(room)) problems.push(`not reached from the way in: ${label(room)}`);
  }
  return problems;
}

/** Everything wrong with a plan; empty when nothing is. */
export function planProblems(naksha: NakshaV2): string[] {
  const problems: string[] = [];
  for (const floor of naksha.floors) {
    for (const problem of floorProblems(naksha, floor)) problems.push(`floor ${floor.level}: ${problem}`);
  }
  const stairsOf = (floor: FloorV2) =>
    floor.rooms.filter((room) => room.type === "stairs").map((room) => `${room.x},${room.y},${room.w},${room.h}`).sort().join(";");
  if (naksha.floors.length > 1) {
    const first = stairsOf(naksha.floors[0]);
    if (!first) problems.push("no stairs on the ground floor");
    for (const floor of naksha.floors) {
      if (stairsOf(floor) !== first) problems.push(`floor ${floor.level}: stairs not where the ground floor has them`);
    }
  }
  return problems;
}

export type VastuRule = "kitchen_se" | "master_sw" | "pooja_ne" | "no_toilet_ne" | "stairs_sw";

/** The Vastu placements a plan does not keep, each once. */
export function vastuMisses(naksha: NakshaV2, facing: Facing): VastuRule[] {
  const misses = new Set<VastuRule>();
  const { widthFt, lengthFt } = naksha.plot;
  for (const floor of naksha.floors) {
    for (const room of floor.rooms) {
      if (room.type === "kitchen" && !inCorner(facing, "SE", room, widthFt, lengthFt)) misses.add("kitchen_se");
      if (room.type === "master_bedroom" && !inCorner(facing, "SW", room, widthFt, lengthFt)) misses.add("master_sw");
      if (room.type === "pooja" && !inCorner(facing, "NE", room, widthFt, lengthFt)) misses.add("pooja_ne");
      if (room.type === "toilet" && inNorthEastNinth(facing, room, widthFt, lengthFt)) misses.add("no_toilet_ne");
      if (room.type === "stairs" && !stairsOk(facing, room, widthFt, lengthFt)) misses.add("stairs_sw");
    }
  }
  return [...misses].sort();
}

/** Square feet built on all floors: every room, passage, stair, balcony, porch and parking; not open ground or terraces. */
export function builtUpSqft(naksha: NakshaV2): number {
  let total = 0;
  for (const floor of naksha.floors) {
    for (const room of floor.rooms) if (!OPEN_TYPES.has(room.type)) total += room.w * room.h;
  }
  return Math.round(total);
}

export { HABITABLE_TYPES };
