// Blocks: the small arrangements the v2 planner stacks down a column of the house, such as a
// bedroom with its attached toilet and wardrobe behind it, or a kitchen with a utility beside it.
//
// A block has one or more shapes (alternatives). A shape is a tree of rows (side by side) and
// stacks (front to back) of rooms. Fitting a shape into a column of a given width and depth tries
// every split on the half-foot grid and keeps the one whose rooms are nearest the sizes the table
// aims for; a split that puts any room outside the table is never taken. Sizes here are in
// half-feet (whole numbers), so walls always sit on half-foot lines.
//
// Rows are written with the passage side first: the first room of a row is the one against the
// passage (or the living room), and the planner mirrors the row when the passage is on the other
// side. A room marked with an owner is a satellite: it opens only into that room (an attached
// toilet into its bedroom, a utility into its kitchen); every other room opens onto the passage.
// A satellite's owner always spans the whole side the satellite stands on (a bedroom the full
// width of the toilet row behind it, a kitchen the full depth of the utility beside it), so
// whatever split is chosen, the two share a wall long enough for a door.

import { parkingCapacity, sizeCost, type V2RoomType } from "./house_v2_sizes.ts";

/** Half-feet per foot. */
export const HALF = 2;

export interface Leaf {
  leaf: V2RoomType;
  /** Names the room inside its block, for satellites to point at. */
  id?: string;
  /** The id of the room in the same block this one opens into; none for a room on the passage. */
  owner?: string;
  /** For parking: the cars it must hold (1 or 2), or 0 for a bike. */
  cars?: 0 | 1 | 2;
}
export type Shape = Leaf | { row: Shape[] } | { stack: Shape[] };

export interface Block {
  /** Same key, same shapes: fits are remembered by it. */
  key: string;
  /** The room the block is for, as notes name it. */
  main: V2RoomType;
  shapes: Shape[];
  /** Added to a shape's cost, by index: a shape used only when the plainer ones do not fit. */
  penalties?: number[];
  /**
   * By index: a shape whose rooms open into the living room in front of it, so it may only stand
   * directly behind the living room.
   */
  behindLivingOnly?: boolean[];
}

/** A room of a fitted block, in half-feet, relative to the block (x from the passage side). */
export interface RelCell {
  type: V2RoomType;
  x: number;
  y: number;
  w: number;
  h: number;
  id?: string;
  owner?: string;
}

export interface Fit {
  cost: number;
  cells: RelCell[];
}

/** The deepest block fitted, in half-feet. Nothing the planner stacks is deeper than 40 ft. */
const MAX_BLOCK_DEPTH = 80;

/** Preferred parking depth and width per car, in feet. */
const PARKING_PREF_DEPTH = 16;
const PARKING_PREF_TANDEM_DEPTH = 32;
const PARKING_PREF_WIDTH = 11;
/** Preferred depth of a balcony or porch, and width of a passage, in feet. */
const BALCONY_PREF = 4.5;
const PORCH_PREF = 5;
const PASSAGE_PREF = 3.5;

function leafCost(leaf: Leaf, w: number, d: number): number {
  const wf = w / HALF;
  const df = d / HALF;
  switch (leaf.leaf) {
    case "parking": {
      const holds = parkingCapacity(wf, df);
      const need = leaf.cars ?? 1;
      if (holds !== need) return Number.POSITIVE_INFINITY;
      const prefDepth = df >= 30 ? PARKING_PREF_TANDEM_DEPTH : PARKING_PREF_DEPTH;
      const perCar = need === 2 && df < 30 ? wf / 2 : wf;
      return Math.abs(df - prefDepth) + 0.5 * Math.abs(perCar - PARKING_PREF_WIDTH);
    }
    case "balcony":
      return sizeCost("balcony", wf, df) + Math.abs(Math.min(wf, df) - BALCONY_PREF);
    case "porch":
      return sizeCost("porch", wf, df) + 0.5 * Math.abs(Math.min(wf, df) - PORCH_PREF);
    case "passage":
      return sizeCost("passage", wf, df) + Math.abs(Math.min(wf, df) - PASSAGE_PREF);
    default:
      return sizeCost(leaf.leaf, wf, df);
  }
}

const shapeKeys = new WeakMap<object, string>();
function keyOf(shape: Shape | Shape[]): string {
  let key = shapeKeys.get(shape);
  if (key === undefined) {
    key = JSON.stringify(shape);
    shapeKeys.set(shape, key);
  }
  return key;
}

const fitMemo = new Map<string, Fit | null>();

/** [shape] fitted into [w] x [d] half-feet, or null when no split keeps every room in the table. */
export function fitShape(shape: Shape, w: number, d: number): Fit | null {
  if (w <= 0 || d <= 0) return null;
  const memoKey = `${keyOf(shape)}|${w}|${d}`;
  const known = fitMemo.get(memoKey);
  if (known !== undefined) return known;
  let result: Fit | null;
  if ("leaf" in shape) {
    const cost = leafCost(shape, w, d);
    result = Number.isFinite(cost)
      ? {
        cost,
        cells: [{
          type: shape.leaf,
          x: 0,
          y: 0,
          w,
          h: d,
          ...(shape.id ? { id: shape.id } : {}),
          ...(shape.owner ? { owner: shape.owner } : {}),
        }],
      }
      : null;
  } else if ("row" in shape) {
    result = fitList(shape.row, 0, w, d, true);
  } else {
    result = fitList(shape.stack, 0, w, d, false);
  }
  fitMemo.set(memoKey, result);
  return result;
}

/** [list] from [start] on, side by side ([across]) or front to back, filling [w] x [d] exactly. */
function fitList(list: Shape[], start: number, w: number, d: number, across: boolean): Fit | null {
  const memoKey = `${keyOf(list)}#${start}|${across}|${w}|${d}`;
  const known = fitMemo.get(memoKey);
  if (known !== undefined) return known;
  const length = across ? w : d;
  let best: Fit | null = null;
  if (start === list.length - 1) {
    best = fitShape(list[start], w, d);
  } else {
    for (let part = 1; part < length; part++) {
      const first = across ? fitShape(list[start], part, d) : fitShape(list[start], w, part);
      if (!first) continue;
      const rest = across ? fitList(list, start + 1, w - part, d, true) : fitList(list, start + 1, w, d - part, false);
      if (!rest) continue;
      const cost = first.cost + rest.cost;
      if (best && cost >= best.cost - 1e-9) continue;
      best = {
        cost,
        cells: [
          ...first.cells,
          ...rest.cells.map((cell) => across ? { ...cell, x: cell.x + part } : { ...cell, y: cell.y + part }),
        ],
      };
    }
  }
  fitMemo.set(memoKey, best);
  return best;
}

/**
 * Small side rooms (store, utility, dress). Each one a shape adds costs this much, so they appear
 * only where they help the main room fit, not as clutter (owner's review, 2026-12-17: "too many
 * tiny rooms").
 */
const EXTRA_ROOMS: ReadonlySet<V2RoomType> = new Set<V2RoomType>(["store", "utility", "dress"]);
const EXTRA_ROOM_PENALTY = 5;

/** The best of a block's shapes at [w] x [d]; [behindLiving] allows the shapes that need it. */
export function fitBlock(block: Block, w: number, d: number, behindLiving = false): Fit | null {
  let best: Fit | null = null;
  block.shapes.forEach((shape, i) => {
    if (block.behindLivingOnly?.[i] && !behindLiving) return;
    const fit = fitShape(shape, w, d);
    if (!fit) return;
    const extras = fit.cells.filter((cell) => EXTRA_ROOMS.has(cell.type)).length;
    const cost = fit.cost + (block.penalties?.[i] ?? 0) + extras * EXTRA_ROOM_PENALTY;
    if (!best || cost < best.cost - 1e-9) best = { cost, cells: fit.cells };
  });
  return best;
}

export interface DepthOption {
  d: number;
  cost: number;
}

const depthMemo = new Map<string, DepthOption[]>();

/** Every depth, in half-feet, at which [block] fits a column [w] wide, with its cost. */
export function depthOptions(block: Block, w: number, behindLiving = false): DepthOption[] {
  const memoKey = `${block.key}|${w}|${behindLiving}`;
  const known = depthMemo.get(memoKey);
  if (known) return known;
  const options: DepthOption[] = [];
  for (let d = 1; d <= MAX_BLOCK_DEPTH; d++) {
    const fit = fitBlock(block, w, d, behindLiving);
    if (fit) options.push({ d, cost: fit.cost });
  }
  depthMemo.set(memoKey, options);
  return options;
}

export function minDepth(block: Block, w: number): number | null {
  const options = depthOptions(block, w, true);
  return options.length > 0 ? options[0].d : null;
}

// ---------------------------------------------------------------- the catalogue

const L = (leaf: V2RoomType, extra: Omit<Leaf, "leaf"> = {}): Leaf => ({ leaf, ...extra });
const row = (...items: Shape[]): Shape => ({ row: items });
const stack = (...items: Shape[]): Shape => ({ stack: items });

export type BedroomKind = "bedroom" | "master_bedroom";

/**
 * A bedroom, on its own or with what goes with it: an attached toilet and a dress (wardrobe)
 * behind it, and/or the floor's common toilet behind it, opening onto the passage.
 */
export function bedroomBlock(kind: BedroomKind, attached: boolean, commonToilet: boolean): Block {
  const shapesFor = (type: BedroomKind): Shape[] => {
    const bed = L(type, { id: "bed" });
    const own = L("toilet", { owner: "bed" });
    const dress = L("dress", { owner: "bed" });
    const common = L("toilet");
    if (attached && commonToilet) return [stack(bed, row(common, own)), stack(bed, row(common, own, dress))];
    if (attached) {
      return [stack(bed, row(dress, own)), stack(bed, row(own, dress)), stack(bed, row(own, L("store", { owner: "bed" })))];
    }
    if (commonToilet) return [stack(bed, row(common, dress)), stack(bed, row(common, L("store", { owner: "bed" })))];
    return [bed];
  };
  // A master bedroom needs 12 ft; where the column is narrower it becomes a bedroom.
  const own = shapesFor(kind);
  const fallback = kind === "master_bedroom" ? shapesFor("bedroom") : [];
  return {
    key: `bed:${kind}:${attached}:${commonToilet}`,
    main: kind,
    shapes: [...own, ...fallback],
    penalties: [...own.map(() => 0), ...fallback.map(() => MASTER_FALLBACK_PENALTY)],
  };
}

/** Cost of drawing the master bedroom as an ordinary bedroom. */
const MASTER_FALLBACK_PENALTY = 6;

/** The kitchen, with a utility (wash area) and store off it where the width allows, and the
 * common toilet behind it when [commonToilet]. */
export function kitchenBlock(commonToilet: boolean): Block {
  const kitchen = L("kitchen", { id: "k" });
  const utility = L("utility", { owner: "k" });
  const store = L("store", { owner: "k" });
  const shapes: Shape[] = commonToilet
    ? [
      stack(kitchen, row(L("toilet"), utility)),
      stack(kitchen, row(L("toilet"), utility, store)),
      // Side by side, both opening into the living room in front: wide bays, behind the living room.
      row(L("toilet"), kitchen),
    ]
    : [
      kitchen,
      row(kitchen, utility),
      row(kitchen, stack(utility, store)),
      stack(kitchen, row(utility, store)),
    ];
  return {
    key: `kitchen:${commonToilet}`,
    main: "kitchen",
    shapes,
    behindLivingOnly: shapes.map((_, i) => commonToilet && i === 2),
  };
}

/**
 * The dining room; with [commonToilet], the floor's common toilet behind it, on the passage. With
 * [pooja], also shapes with the pooja room as a corner of the dining room, opening off it (the usual
 * mandir corner): a pooja room is too narrow to fill a column on its own, and nothing may ever open
 * off a pooja room (owner's review, 2026-12-17: a store reached through the pooja room).
 */
export function diningBlock(commonToilet = false, pooja = false): Block {
  const dining = L("dining", { id: "d" });
  // The pooja corner, with the dining room's crockery store behind it: a pooja room is at most 7 ft
  // deep and a dining room at least 9, and both open off the dining room, never off each other.
  const corner = () => stack(L("pooja", { owner: "d" }), L("store", { owner: "d" }));
  const shapes: Shape[] = commonToilet
    ? [stack(dining, row(L("toilet"), L("store", { owner: "d" }))), stack(dining, row(L("toilet"), L("utility", { owner: "d" })))]
    : [dining, row(dining, L("store", { owner: "d" }))];
  if (pooja) {
    shapes.push(row(dining, corner()));
    if (commonToilet) shapes.push(stack(row(dining, corner()), row(L("toilet"), L("store", { owner: "d" }))));
  }
  return { key: `dining:${commonToilet}:${pooja}`, main: "dining", shapes };
}

/** A toilet on its own, for a narrow column (it opens onto the passage). */
export function toiletBlock(): Block {
  return { key: "toilet", main: "toilet", shapes: [L("toilet")] };
}

/** A pooja room on its own, opening onto the passage: only a narrow (service) column takes it.
 * Never with a room behind or beside it that opens off it. */
export function poojaBlock(): Block {
  return { key: "pooja", main: "pooja", shapes: [L("pooja")] };
}

export function studyBlock(): Block {
  return {
    key: "study",
    main: "study",
    shapes: [L("study"), row(L("study", { id: "s" }), L("store", { owner: "s" }))],
  };
}

export function storeBlock(): Block {
  return { key: "store", main: "store", shapes: [L("store")] };
}

/** Cost added to the stairs' narrow shape, so a flight across the column is preferred. */
const STAIRS_SIDE_PENALTY = 4;

/**
 * The stairs: across a column wide enough for a flight, or along a narrower one, on the passage
 * side, with a store beside it (opening off the stairs' landing).
 */
export function stairsBlock(withToilet = false): Block {
  const stairs = L("stairs", { id: "st" });
  const store = () => L("store", { owner: "st" });
  if (withToilet) {
    // The toilet beside or behind the stairs, off the stair hall: the same on every floor.
    const toilet = L("toilet", { owner: "st" });
    return {
      key: "stairs:toilet",
      main: "stairs",
      shapes: [
        stack(stairs, row(toilet, store())),
        row(stairs, stack(toilet, store())),
        stack(stairs, toilet),
      ],
    };
  }
  return {
    key: "stairs",
    main: "stairs",
    shapes: [L("stairs"), row(stairs, stack(store(), store())), row(stairs, store())],
    penalties: [0, STAIRS_SIDE_PENALTY, STAIRS_SIDE_PENALTY],
  };
}

export function parkingBlock(cars: 0 | 1 | 2): Block {
  return { key: `parking:${cars}`, main: "parking", shapes: [L("parking", { cars })] };
}

export function shopBlock(): Block {
  return { key: "shop", main: "shop", shapes: [L("shop")] };
}

export function balconyBlock(): Block {
  return { key: "balcony", main: "balcony", shapes: [L("balcony")] };
}

/** Open roof, for the front of an upper floor over a car porch or shop. */
export function terraceBlock(): Block {
  return { key: "terrace", main: "terrace", shapes: [L("terrace")] };
}

/** The way from the road to the front door, beside a parking or shop. */
export function walkwayBlock(): Block {
  return { key: "walkway", main: "porch", shapes: [L("porch")] };
}

export function passageBlock(): Block {
  return { key: "passage", main: "passage", shapes: [L("passage")] };
}
