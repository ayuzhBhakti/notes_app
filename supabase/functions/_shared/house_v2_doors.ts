// Doors of a v2 floor: every room gets one, from a room already reached, so the whole floor is
// reached from the front door (the stairs, upstairs).
//
// Who may open into whom is the rule that keeps the plan livable: bedrooms open only off the
// passage, the living room or the upstairs lounge; nobody walks through a bedroom, toilet or
// kitchen to reach another room. A satellite (an attached toilet, a dress, a utility off the
// kitchen) opens only into the room it belongs to; a balcony may open off a bedroom.

import { HALF } from "./house_v2_blocks.ts";
import type { Cell } from "./house_v2_floor.ts";
import { OPEN_TYPES, type V2RoomType } from "./house_v2_sizes.ts";

/** A door by the middle of its opening, in half-feet; as house_types.ts's Door. */
export interface DoorH {
  x: number;
  y: number;
  vertical: boolean;
  entrance: boolean;
}

/** The app draws a door 3 ft wide. */
export const DOOR_WIDTH = 3 * HALF;
/** No door closer than this to the end of its wall, so the leaf clears the corner. */
const DOOR_END_CLEARANCE = 0;

const PUBLIC: ReadonlySet<V2RoomType> = new Set<V2RoomType>(["living", "lounge", "passage", "dining"]);

/** The rooms each kind may be entered from, best first. */
const HOSTS: Partial<Record<V2RoomType, readonly V2RoomType[]>> = {
  bedroom: ["passage", "living", "lounge"],
  master_bedroom: ["passage", "living", "lounge"],
  kitchen: ["dining", "passage", "living", "lounge"],
  dining: ["living", "passage", "lounge"],
  toilet: ["passage", "dining", "lounge", "living"],
  pooja: ["living", "dining", "passage", "lounge"],
  store: ["passage", "dining", "lounge", "living"],
  utility: ["passage", "dining", "lounge", "living"],
  study: ["passage", "living", "lounge", "dining"],
  stairs: ["passage", "living", "lounge", "dining", "porch"],
  passage: ["living", "lounge", "passage", "stairs"],
  lounge: ["stairs", "passage"],
  balcony: ["lounge", "passage", "living", "master_bedroom", "bedroom", "study"],
  dress: [],
};

/** Kinds that need no door: open ground, a road-side porch, parking, a shop (it opens to the road). */
export function needsNoDoor(type: V2RoomType): boolean {
  return OPEN_TYPES.has(type) || type === "porch" || type === "parking" || type === "shop";
}

interface Wall {
  vertical: boolean;
  /** The line the wall is on (x for a vertical wall, y otherwise) and its extent along it. */
  line: number;
  from: number;
  to: number;
}

/** The wall two rooms share, or null when they meet along less than a door's width. */
export function sharedWall(a: Cell, b: Cell): Wall | null {
  if (a.x + a.w === b.x || b.x + b.w === a.x) {
    const line = a.x + a.w === b.x ? b.x : a.x;
    const from = Math.max(a.y, b.y);
    const to = Math.min(a.y + a.h, b.y + b.h);
    if (to - from >= DOOR_WIDTH) return { vertical: true, line, from, to };
  }
  if (a.y + a.h === b.y || b.y + b.h === a.y) {
    const line = a.y + a.h === b.y ? b.y : a.y;
    const from = Math.max(a.x, b.x);
    const to = Math.min(a.x + a.w, b.x + b.w);
    if (to - from >= DOOR_WIDTH) return { vertical: false, line, from, to };
  }
  return null;
}

/** Doors already on a line, as [from, to] openings. */
type Openings = Map<string, Array<[number, number]>>;

/** A door in [wall] that does not overlap one already there: the middle first. */
function placeDoor(wall: Wall, openings: Openings): DoorH | null {
  const key = `${wall.vertical ? "v" : "h"}${wall.line}`;
  const taken = openings.get(key) ?? [];
  const half = DOOR_WIDTH / 2;
  const low = wall.from + half + DOOR_END_CLEARANCE;
  const high = wall.to - half - DOOR_END_CLEARANCE;
  if (high < low) return null;
  const middle = Math.round((wall.from + wall.to) / 2);
  const tries = [Math.min(high, Math.max(low, middle))];
  for (let step = 1; step <= wall.to - wall.from; step++) {
    if (middle - step >= low) tries.push(middle - step);
    if (middle + step <= high) tries.push(middle + step);
  }
  for (const at of tries) {
    if (taken.some(([from, to]) => at - half < to && at + half > from)) continue;
    openings.set(key, [...taken, [at - half, at + half]]);
    return wall.vertical
      ? { x: wall.line, y: at, vertical: true, entrance: false }
      : { x: at, y: wall.line, vertical: false, entrance: false };
  }
  return null;
}

export interface DoorResult {
  doors: DoorH[];
  /** Rooms that needed a door and got none. */
  unreached: Cell[];
}

/**
 * Doors for [cells]. [root] is the room the floor is entered at: the living room (with the front
 * door, [entrance]) or the stairs. [relaxed] lets any room open into any other, for a plot too
 * narrow for a passage.
 */
export function doorsFor(cells: Cell[], root: Cell, entrance: DoorH | null, relaxed: boolean): DoorResult {
  const openings: Openings = new Map();
  const doors: DoorH[] = [];
  if (entrance) {
    const key = `${entrance.vertical ? "v" : "h"}${entrance.vertical ? entrance.x : entrance.y}`;
    const at = entrance.vertical ? entrance.y : entrance.x;
    openings.set(key, [[at - DOOR_WIDTH / 2, at + DOOR_WIDTH / 2]]);
    doors.push(entrance);
  }
  const byId = new Map(cells.filter((cell) => cell.id).map((cell) => [cell.id!, cell]));
  const reached = new Set<Cell>([root]);
  for (const cell of cells) if (cell.type === "porch") reached.add(cell);

  const hostsOf = (cell: Cell): Cell[] => {
    if (cell.owner) {
      const owner = byId.get(cell.owner);
      return owner && reached.has(owner) ? [owner] : [];
    }
    const reachedCells = [...reached];
    if (relaxed) return reachedCells.filter((host) => !needsNoDoor(host.type) || host.type === "porch");
    const kinds = HOSTS[cell.type] ?? [...PUBLIC];
    const ordered: Cell[] = [];
    for (const kind of kinds) {
      for (const host of reachedCells) if (host.type === kind) ordered.push(host);
    }
    return ordered;
  };

  let progressed = true;
  while (progressed) {
    progressed = false;
    for (const cell of cells) {
      if (reached.has(cell) || needsNoDoor(cell.type)) continue;
      for (const host of hostsOf(cell)) {
        const wall = sharedWall(host, cell);
        if (!wall) continue;
        const door = placeDoor(wall, openings);
        if (!door) continue;
        doors.push(door);
        reached.add(cell);
        progressed = true;
        break;
      }
    }
  }

  // Courtesy doors: open ground and terraces off the passage or lounge, where they meet.
  for (const cell of cells) {
    if (!OPEN_TYPES.has(cell.type)) continue;
    const host = cells.find((other) => (other.type === "passage" || other.type === "lounge") && sharedWall(other, cell));
    if (!host) continue;
    const door = placeDoor(sharedWall(host, cell)!, openings);
    if (door) doors.push(door);
  }

  const unreached = cells.filter((cell) => !needsNoDoor(cell.type) && !reached.has(cell));
  return { doors, unreached };
}
