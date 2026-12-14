// The packer: a list of rooms in, a drawing out.
//
// Whoever chose the rooms (the rules in house_program.ts, or the AI), the geometry is made here,
// and it is always valid: the rooms cover the plot exactly, none overlap, walls sit on half-foot
// lines, and every room has a door. An AI asked for wall positions gets these wrong often enough
// that a plan could not be shown without being checked; a packer cannot get them wrong.
//
// How: the floor is cut into bands across the plot, front to back, and each band into rooms side
// by side. Small rooms (toilet, pooja, store) do not get a sliver of a band: they are stacked in a
// narrow column at its end when that gives them sensible sizes, and otherwise boxed into a back
// corner of a main room, the way an attached toilet is built. With floors above, the stairs take
// the same front corner on every floor.

import type {
  Door,
  FloorPlan,
  FloorProgram,
  HouseInputs,
  Naksha,
  ProgramRoom,
  RoomRect,
  RoomType,
  Zone,
} from "./house_types.ts";

/** Walls are placed on this grid, so a room reads 12' or 12'6", never 12.37'. */
const GRID_FT = 0.5;
const EPSILON = 1e-6;

/** A band holds as many main rooms as fit at this width, and is at least this deep. */
const MIN_MAIN_WIDTH_FT = 8;
const MIN_BAND_DEPTH_FT = 6;
/** The least a main room keeps when a column of small rooms is put beside it. */
const MIN_MAIN_BESIDE_COLUMN_FT = 6;

const SMALL_ROOM_TYPES: ReadonlySet<RoomType> = new Set<RoomType>(["toilet", "pooja", "store", "utility"]);
const SMALL_ROOM_MIN_FT = 3;
const COLUMN_MIN_FT = 4.5;
const COLUMN_MAX_FT = 7;
const STRIP_MIN_FT = 4;
/** A small room in a column deeper than this is a corridor, not a room: it is boxed in instead. */
const MAX_COLUMN_ROOM_DEPTH_FT = 8;
/** Back corners of a main room that can each take one boxed-in small room. */
const INSETS_PER_ROOM = 2;
/** A boxed-in room's short and long side, in feet; never more than half the room it is in. */
const INSET_SIZE_FT: Partial<Record<RoomType, readonly [number, number]>> = {
  toilet: [5, 7],
  pooja: [4, 4],
  store: [5, 6],
  utility: [5, 6],
};
const DEFAULT_INSET_SIZE_FT: readonly [number, number] = [5, 6];

const STAIR_WIDTH_SHARE = 0.3;
const STAIR_MIN_WIDTH_FT = 4;
const STAIR_MAX_WIDTH_FT = 7;
const STAIR_DEPTH_SHARE = 0.25;
const STAIR_MIN_DEPTH_FT = 8;
const STAIR_MAX_DEPTH_FT = 12;

/** A door wants at least this much shared wall; less is used only when nothing else joins a room. */
const DOOR_WALL_FT = 2.5;

/** Rooms nobody walks through to reach another, unless there is no other way. */
const DEAD_END_TYPES: ReadonlySet<RoomType> = new Set<RoomType>([
  "toilet",
  "pooja",
  "store",
  "utility",
  "stairs",
  "balcony",
  "parking",
]);

/** Which room the front door opens into, best first. */
const ENTRANCE_ORDER: readonly RoomType[] = ["living", "lounge", "shop", "dining", "other", "parking"];

const ZONE_ORDER: Record<Zone, number> = { front: 0, middle: 1, back: 2 };

interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}

function clamp(value: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, value));
}

function snap(value: number): number {
  return Math.round(value / GRID_FT) * GRID_FT;
}

/** Down to the grid: a boxed-in room must never come out bigger than the half it is allowed. */
function snapDown(value: number): number {
  return Math.max(GRID_FT, Math.floor(value / GRID_FT + EPSILON) * GRID_FT);
}

function sum(values: number[]): number {
  return values.reduce((total, value) => total + value, 0);
}

function weightOf(rooms: ProgramRoom[]): number {
  return sum(rooms.map((room) => room.weight));
}

/**
 * [total] divided by [weights], nothing smaller than [min] (or than an equal share, when even
 * that does not fit).
 */
function shares(total: number, weights: number[], min: number): number[] {
  const count = weights.length;
  const floor = Math.min(min, total / count);
  const sizes = new Array<number>(count).fill(0);
  const fixed = new Array<boolean>(count).fill(false);
  for (let pass = 0; pass <= count; pass++) {
    const freeWeight = sum(weights.filter((_, i) => !fixed[i]));
    const freeCount = fixed.filter((isFixed) => !isFixed).length;
    const left = total - sum(sizes.filter((_, i) => fixed[i]));
    let raised = false;
    for (let i = 0; i < count; i++) {
      if (fixed[i]) continue;
      sizes[i] = freeWeight > 0 ? (left * weights[i]) / freeWeight : left / freeCount;
      if (sizes[i] < floor - EPSILON) {
        sizes[i] = floor;
        fixed[i] = true;
        raised = true;
      }
    }
    if (!raised) break;
  }
  return sizes;
}

/**
 * The edges of [sizes] laid end to end from [start]: count + 1 values, each on the grid, the first
 * and last exactly the ends, and no part squeezed to nothing by the rounding.
 */
function edges(start: number, sizes: number[]): number[] {
  const end = start + sum(sizes);
  const result: number[] = [start];
  let running = start;
  for (let i = 0; i < sizes.length - 1; i++) {
    running += sizes[i];
    const partsAfter = sizes.length - 1 - i;
    const lowest = result[i] + GRID_FT;
    const highest = end - partsAfter * GRID_FT;
    result.push(highest < lowest ? running : clamp(snap(running), lowest, highest));
  }
  result.push(end);
  return result;
}

function placed(room: ProgramRoom, rect: Rect): RoomRect {
  return {
    type: room.type,
    ...(room.name ? { name: room.name } : {}),
    x: rect.x,
    y: rect.y,
    w: rect.w,
    h: rect.h,
  };
}

/** [rooms] side by side across [rect]. */
function row(rect: Rect, rooms: ProgramRoom[], min: number): RoomRect[] {
  const xs = edges(rect.x, shares(rect.w, rooms.map((room) => room.weight), min));
  return rooms.map((room, i) => placed(room, { x: xs[i], y: rect.y, w: xs[i + 1] - xs[i], h: rect.h }));
}

/** [rooms] one behind another down [rect]. */
function stack(rect: Rect, rooms: ProgramRoom[], min: number): RoomRect[] {
  const ys = edges(rect.y, shares(rect.h, rooms.map((room) => room.weight), min));
  return rooms.map((room, i) => placed(room, { x: rect.x, y: ys[i], w: rect.w, h: ys[i + 1] - ys[i] }));
}

/** The width of a column of small rooms that still leaves the main rooms usable; null when none does. */
function columnWidth(band: Rect, mains: ProgramRoom[], smalls: ProgramRoom[]): number | null {
  const share = (band.w * weightOf(smalls)) / (weightOf(mains) + weightOf(smalls));
  for (const width of [snap(clamp(share, COLUMN_MIN_FT, COLUMN_MAX_FT)), COLUMN_MIN_FT]) {
    if ((band.w - width) / mains.length >= MIN_MAIN_BESIDE_COLUMN_FT) return width;
  }
  return null;
}

/** The main rooms in a row, the small ones stacked in a column at the band's end. */
function columnBand(band: Rect, mains: ProgramRoom[], smalls: ProgramRoom[], column: number): RoomRect[] {
  return [
    ...row({ ...band, w: band.w - column }, mains, MIN_MAIN_BESIDE_COLUMN_FT),
    ...stack({ ...band, x: band.x + band.w - column, w: column }, smalls, SMALL_ROOM_MIN_FT),
  ];
}

/**
 * The main rooms in a row across the whole band, each small room boxed into a back corner of one
 * of them, starting from the last (the right corners first, then the left).
 */
function insetBand(band: Rect, mains: ProgramRoom[], smalls: ProgramRoom[]): RoomRect[] {
  const cells = row(band, mains, MIN_MAIN_BESIDE_COLUMN_FT);
  const insets = smalls.map((small, i): RoomRect => {
    const cell = cells[cells.length - 1 - (i % cells.length)];
    const onRight = Math.floor(i / cells.length) % 2 === 0;
    const [short, long] = INSET_SIZE_FT[small.type] ?? DEFAULT_INSET_SIZE_FT;
    // Its long side along the room's long side.
    const deep = cell.h >= cell.w;
    const w = snapDown(Math.min(deep ? short : long, cell.w / 2));
    const h = snapDown(Math.min(deep ? long : short, cell.h / 2));
    const x = onRight ? cell.x + cell.w - w : cell.x;
    return { ...placed(small, { x, y: cell.y + cell.h - h, w, h }), inset: true };
  });
  return [...cells, ...insets];
}

/** The last resort, for a band too narrow for a column and with too many small rooms to box in. */
function stripBand(band: Rect, mains: ProgramRoom[], smalls: ProgramRoom[]): RoomRect[] {
  const share = (band.h * weightOf(smalls)) / (weightOf(mains) + weightOf(smalls));
  const strip = snap(clamp(share, Math.min(STRIP_MIN_FT, band.h / 2), band.h / 2));
  return [
    ...row({ ...band, h: band.h - strip }, mains, SMALL_ROOM_MIN_FT),
    ...row({ ...band, y: band.y + band.h - strip, h: strip }, smalls, SMALL_ROOM_MIN_FT),
  ];
}

/** One band: its main rooms, and its small rooms wherever they come out as rooms. */
function packBand(band: Rect, mains: ProgramRoom[], smalls: ProgramRoom[]): RoomRect[] {
  if (smalls.length === 0) return row(band, mains, MIN_MAIN_BESIDE_COLUMN_FT);

  const column = columnWidth(band, mains, smalls);
  const depthEach = band.h / smalls.length;
  const columnFits = column !== null && depthEach >= SMALL_ROOM_MIN_FT;
  if (columnFits && depthEach <= MAX_COLUMN_ROOM_DEPTH_FT) return columnBand(band, mains, smalls, column);
  if (smalls.length <= mains.length * INSETS_PER_ROOM) return insetBand(band, mains, smalls);
  if (columnFits) return columnBand(band, mains, smalls, column);
  return stripBand(band, mains, smalls);
}

/**
 * [rooms], in order, dealt into [bands] consecutive groups of about equal weight, so the bands
 * come out about equally deep. No group is empty or holds more than [perBand].
 */
function groupByWeight(rooms: ProgramRoom[], bands: number, perBand: number): ProgramRoom[][] {
  const groups: ProgramRoom[][] = [];
  let next = 0;
  for (let band = 0; band < bands; band++) {
    const bandsAfter = bands - band - 1;
    if (bandsAfter === 0) {
      groups.push(rooms.slice(next));
      break;
    }
    const target = weightOf(rooms.slice(next)) / (bandsAfter + 1);
    const group: ProgramRoom[] = [rooms[next++]];
    while (rooms.length - next > bandsAfter) {
      // More left than the bands after this one can hold: this one has to take it.
      const mustTake = rooms.length - next > bandsAfter * perBand;
      const weight = weightOf(group);
      const closerWithIt = weight + rooms[next].weight - target <= target - weight;
      if (!mustTake && (group.length >= perBand || !closerWithIt)) break;
      group.push(rooms[next++]);
    }
    groups.push(group);
  }
  return groups;
}

/** [rooms], in front-to-back order, filling [rect] exactly. */
function packRect(rect: Rect, rooms: ProgramRoom[]): RoomRect[] {
  let mains = rooms.filter((room) => !SMALL_ROOM_TYPES.has(room.type));
  let smalls = rooms.filter((room) => SMALL_ROOM_TYPES.has(room.type));
  // A floor of small rooms only: they are the main rooms.
  if (mains.length === 0) {
    mains = smalls;
    smalls = [];
  }

  // As many bands as make the rooms nearest to square: n rooms in b bands on a w x h floor are
  // each about (w * b / n) wide and (h / b) deep, equal when b is the square root of n * h / w.
  // Never fewer than the width allows, never more than one band a room.
  const perBand = Math.max(1, Math.floor(rect.w / MIN_MAIN_WIDTH_FT));
  const neededForWidth = Math.ceil(mains.length / perBand);
  const squarest = Math.round(Math.sqrt((mains.length * rect.h) / rect.w));
  const bandCount = clamp(squarest, neededForWidth, mains.length);
  const bandMains = groupByWeight(mains, bandCount, perBand);
  const bandOfZone: Record<Zone, number> = {
    front: 0,
    middle: Math.floor((bandCount - 1) / 2),
    back: bandCount - 1,
  };
  const bandSmalls: ProgramRoom[][] = bandMains.map(() => []);
  for (const small of smalls) bandSmalls[bandOfZone[small.zone]].push(small);

  const weights = bandMains.map((group, i) => weightOf(group) + weightOf(bandSmalls[i]));
  const ys = edges(rect.y, shares(rect.h, weights, MIN_BAND_DEPTH_FT));
  return bandMains.flatMap((group, i) =>
    packBand({ x: rect.x, y: ys[i], w: rect.w, h: ys[i + 1] - ys[i] }, group, bandSmalls[i])
  );
}

/** Where the stairs go on every floor of a house with floors above: the front right corner. */
function stairRect(widthFt: number, lengthFt: number): Rect {
  const w = snap(clamp(widthFt * STAIR_WIDTH_SHARE, STAIR_MIN_WIDTH_FT, STAIR_MAX_WIDTH_FT));
  const h = Math.min(
    snap(clamp(lengthFt * STAIR_DEPTH_SHARE, STAIR_MIN_DEPTH_FT, STAIR_MAX_DEPTH_FT)),
    snap(lengthFt / 2),
  );
  return { x: widthFt - w, y: 0, w, h };
}

/** A floor around the stairs: the front rooms beside them, the rest behind. */
function packAroundStairs(widthFt: number, lengthFt: number, rooms: ProgramRoom[]): RoomRect[] {
  const stairs = stairRect(widthFt, lengthFt);
  const beside: Rect = { x: 0, y: 0, w: widthFt - stairs.w, h: stairs.h };
  const behind: Rect = { x: 0, y: stairs.h, w: widthFt, h: lengthFt - stairs.h };

  // No more beside the stairs than fit there; at least one room in each part.
  const fits = Math.max(1, Math.floor(beside.w / MIN_MAIN_WIDTH_FT));
  const front = rooms.filter((room) => room.zone === "front");
  const besideRooms = front.slice(0, fits);
  const behindRooms = rooms.filter((room) => !besideRooms.includes(room));
  if (besideRooms.length === 0) besideRooms.push(behindRooms.shift()!);
  if (behindRooms.length === 0) behindRooms.push(besideRooms.pop()!);

  return [
    ...packRect(beside, besideRooms),
    { type: "stairs", x: stairs.x, y: stairs.y, w: stairs.w, h: stairs.h },
    ...packRect(behind, behindRooms),
  ];
}

// ---------------------------------------------------------------- doors

interface Wall {
  x: number;
  y: number;
  vertical: boolean;
  length: number;
}

/** The longest part of [from, to] that none of [blocked] covers, or null when nothing is left. */
function longestFree(from: number, to: number, blocked: Array<[number, number]>): [number, number] | null {
  let best: [number, number] | null = null;
  let start = from;
  const consider = (end: number) => {
    if (end - start > EPSILON && (!best || end - start > best[1] - best[0] + EPSILON)) best = [start, end];
  };
  for (const [blockFrom, blockTo] of [...blocked].sort((a, b) => a[0] - b[0])) {
    if (blockTo <= start || blockFrom >= to) continue;
    consider(Math.min(blockFrom, to));
    start = Math.max(start, blockTo);
  }
  consider(to);
  return best;
}

/**
 * The stretch of wall two rooms share where a door can go, or null when they do not touch along
 * one. A boxed-in room standing against the wall takes its stretch out: a door there would open
 * into it, not into the room.
 */
function sharedWall(a: RoomRect, b: RoomRect, insets: RoomRect[]): Wall | null {
  const sideBySide = Math.abs(a.x + a.w - b.x) < EPSILON || Math.abs(b.x + b.w - a.x) < EPSILON;
  if (sideBySide) {
    const x = Math.max(a.x, b.x);
    const against = insets
      .filter((inset) => Math.abs(inset.x - x) < EPSILON || Math.abs(inset.x + inset.w - x) < EPSILON)
      .map((inset): [number, number] => [inset.y, inset.y + inset.h]);
    const free = longestFree(Math.max(a.y, b.y), Math.min(a.y + a.h, b.y + b.h), against);
    if (free) return { x, y: (free[0] + free[1]) / 2, vertical: true, length: free[1] - free[0] };
  }
  const stacked = Math.abs(a.y + a.h - b.y) < EPSILON || Math.abs(b.y + b.h - a.y) < EPSILON;
  if (stacked) {
    const y = Math.max(a.y, b.y);
    const against = insets
      .filter((inset) => Math.abs(inset.y - y) < EPSILON || Math.abs(inset.y + inset.h - y) < EPSILON)
      .map((inset): [number, number] => [inset.x, inset.x + inset.w]);
    const free = longestFree(Math.max(a.x, b.x), Math.min(a.x + a.w, b.x + b.w), against);
    if (free) return { x: (free[0] + free[1]) / 2, y, vertical: false, length: free[1] - free[0] };
  }
  return null;
}

/**
 * A door into every room but [root], each from a room already reached: through a room people walk
 * through and a wall long enough for a door where possible, through anything that touches when not.
 */
function innerDoors(rooms: RoomRect[], root: number, insets: RoomRect[]): Door[] {
  const reached = new Set<number>([root]);
  const doors: Door[] = [];
  for (const minWall of [DOOR_WALL_FT, EPSILON]) {
    for (const throughDeadEnds of [false, true]) {
      let progressed = true;
      while (progressed) {
        progressed = false;
        for (let room = 0; room < rooms.length; room++) {
          if (reached.has(room)) continue;
          let best: Wall | null = null;
          for (const host of reached) {
            if (!throughDeadEnds && host !== root && DEAD_END_TYPES.has(rooms[host].type)) continue;
            const wall = sharedWall(rooms[host], rooms[room], insets);
            if (wall && wall.length >= minWall && (!best || wall.length > best.length + EPSILON)) best = wall;
          }
          if (!best) continue;
          doors.push({ x: best.x, y: best.y, vertical: best.vertical, entrance: false });
          reached.add(room);
          progressed = true;
        }
      }
    }
  }
  return doors;
}

/** The room the front door opens into: the best kind that touches the road, the widest of those. */
function entranceRoom(rooms: RoomRect[]): number {
  let best = -1;
  let bestRank = Number.POSITIVE_INFINITY;
  rooms.forEach((room, i) => {
    if (Math.abs(room.y) > EPSILON) return;
    const order = ENTRANCE_ORDER.indexOf(room.type);
    const rank = order === -1 ? ENTRANCE_ORDER.length : order;
    if (rank < bestRank || (rank === bestRank && room.w > rooms[best].w + EPSILON)) {
      best = i;
      bestRank = rank;
    }
  });
  return best;
}

function doorsFor(level: number, all: RoomRect[]): Door[] {
  const rooms = all.filter((room) => !room.inset);
  const insets = all.filter((room) => room.inset);
  // A boxed-in room sits at the back of the room it is in, and opens into it at its front.
  const insetDoors = insets.map((inset): Door => ({
    x: inset.x + inset.w / 2,
    y: inset.y,
    vertical: false,
    entrance: false,
  }));
  if (level > 0) {
    // Reached by the stairs, not from the road.
    const stairs = rooms.findIndex((room) => room.type === "stairs");
    return [...innerDoors(rooms, stairs, insets), ...insetDoors];
  }
  const entrance = entranceRoom(rooms);
  const into = rooms[entrance];
  return [
    { x: into.x + into.w / 2, y: 0, vertical: false, entrance: true },
    ...innerDoors(rooms, entrance, insets),
    ...insetDoors,
  ];
}

// ---------------------------------------------------------------- the whole house

/** The drawing of [program] on the plot of [inputs]. Throws for a floor with fewer than two rooms. */
export function layoutHouse(inputs: HouseInputs, program: FloorProgram[]): Naksha {
  const { widthFt, lengthFt } = inputs;
  const hasStairs = inputs.upperFloors > 0;
  const floors: FloorPlan[] = program.map((floor) => {
    if (floor.rooms.length < 2) throw new Error("Each floor needs at least two rooms");
    // Stable: rooms of one zone keep the order they were asked for in.
    const rooms = [...floor.rooms].sort((a, b) => ZONE_ORDER[a.zone] - ZONE_ORDER[b.zone]);
    const rects = hasStairs
      ? packAroundStairs(widthFt, lengthFt, rooms)
      : packRect({ x: 0, y: 0, w: widthFt, h: lengthFt }, rooms);
    return { level: floor.level, rooms: rects, doors: doorsFor(floor.level, rects) };
  });
  return { plot: { widthFt, lengthFt }, floors };
}
