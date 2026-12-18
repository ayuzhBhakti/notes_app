// The rule-based house planner, version 2: a plot and a few choices in, a floor plan out. No AI.
//
// How: for the plot's width it tries the frames (templates) that suit it (house_v2_frames.ts),
// each mirrored, with each possible place for the stairs and each front (a porch, nothing, or
// parking with a walkway), and fills every floor with the rooms asked for, sized from the table
// (house_v2_sizes.ts) and never past it (house_v2_floor.ts). Every candidate is checked
// (house_v2_checks.ts) and any that fails is thrown away; the rest are ranked by what they leave
// out (bedrooms first, then rooms asked for), then by the Vastu placements they miss, then by how
// near their rooms are to the preferred sizes. Variant 0 is the best; "another design" is the
// next one, round and round. The same plot and choices always give the same list.
//
// The result is a plan in today's Naksha shape (feet, road at y = 0) with v2's extra room kinds,
// and notes in plain words for anything asked for that could not be done.
//
// Not used by house-generate yet: see "As built (step 1)" in docs/HOUSE_PLAN_V2_PLAN.md.

import { type Block, fitBlock, HALF, minDepth, parkingBlock, shopBlock, stairsBlock } from "./house_v2_blocks.ts";
import { builtUpSqft, type FloorV2, type NakshaV2, planProblems, type RoomV2, vastuMisses, type VastuRule } from "./house_v2_checks.ts";
import { type PlanChoices, resolveChoices, type ResolvedChoices } from "./house_v2_choices.ts";
import { type DoorH, doorsFor } from "./house_v2_doors.ts";
import {
  type Cell,
  type FloorResult,
  type Front,
  layoutFloor,
  mergeCells,
  nameGardens,
  splitTerraces,
  trace,
} from "./house_v2_floor.ts";
import { type Frame, framesFor } from "./house_v2_frames.ts";
import { type Candidate, program, WET_HOSTS, wantsFor } from "./house_v2_program.ts";
import { OPEN_TYPES, parkingCapacity, sizeCost, sizeOk, type V2RoomType } from "./house_v2_sizes.ts";
import type { HouseInputs } from "./house_types.ts";

export type { NakshaV2 } from "./house_v2_checks.ts";

export type NoteCode =
  | "bedrooms_short"
  | "room_dropped"
  | "parking_reduced"
  | "vastu_not_met"
  | "no_passage"
  | "upper_floor_unplanned";

export interface PlanNote {
  code: NoteCode;
  /** In English; the app shows its own words for the code. */
  text: string;
  /** The room kind or Vastu rule the note is about, where there is one. */
  subject?: string;
}

export interface PlanV2 {
  naksha: NakshaV2;
  notes: PlanNote[];
  choices: ResolvedChoices;
  /** The variant shown, after going round: 0 to variants - 1. */
  variant: number;
  /** How many different plans the choices have. */
  variants: number;
  /** Which template made it, for logs: frame, mirror, front, stairs. */
  template: string;
  /** For the cost: rooms, passages, stairs, balconies, porch and parking on all floors; no open ground. */
  builtUpSqft: number;
  bedrooms: number;
}

/** Plot area, sq ft, from which a house is planned as a villa: two ground-floor bedrooms. */
const VILLA_SQFT = 3000;

/** A porch in front of the living room (a balcony over it upstairs), in feet. */
const PORCH_DEPTH_FT = 5;
/** Plots shorter than this get no porch in front: the depth is needed for rooms. */
const PORCH_MIN_LENGTH_FT = 34;

/** Ranking weights: a missing bedroom outweighs everything, then rooms asked for, then Vastu. */
const SCORE_BEDROOM = 1000;
const SCORE_ASKED = 400;
const SCORE_DINING = 150;
const SCORE_OTHER = 30;
const SCORE_VASTU = 120;
const SCORE_FRAME_RANK = 60;
const SCORE_SIZE = 0.2;
// Owner's review of the first pictures (2026-12-17):
/** Stairs at the back of the plot: Indian houses keep them at the front or side, for separate access. */
const SCORE_STAIRS_BACK = 45;
/** A kitchen that does not share a wall with the dining room. */
const SCORE_KITCHEN_APART = 70;
/** Two cars one behind the other: the first must move for the second; side by side is preferred. */
const SCORE_TANDEM = 60;
/** Parking this deep, in feet, holds its cars one behind the other. */
const TANDEM_DEPTH_FT = 30;
/** Each piece of open ground, garden or terrace on a floor beyond the first: one tidy garden, not strips. */
const SCORE_OPEN_PIECE = 25;
/** Each small side room (store, utility, dress): only where it helps. */
const SCORE_SMALL_ROOM = 8;
/** A pooja room sharing a wall with a toilet or the stairs (Vastu, and plain respect). */
const SCORE_POOJA_NEIGHBOUR = 90;
/** A toilet sharing a wall with the kitchen, the dining room or the pooja room. */
const SCORE_TOILET_NEIGHBOUR = 35;
/** A floor with a bedroom but no toilet: as bad as a missing bedroom. */
const SCORE_FLOOR_NO_TOILET = 1000;
/** A second pooja room (a dining-room corner and one of its own). */
const SCORE_POOJA_EXTRA = 300;
/** Shortest wall, in feet, two rooms must share to count as next to each other. */
const SHARED_WALL_FT = 3;

interface Built {
  naksha: NakshaV2;
  dropped: Array<{ main: V2RoomType; asked: boolean }>;
  bedrooms: number;
  parkingCars: number;
  sizeCost: number;
}

// ---------------------------------------------------------------- candidates

function columnsWhere(frame: Frame, test: (index: number) => boolean): number[] {
  return frame.columns.map((_, index) => index).filter(test);
}

function candidatesFor(inputs: HouseInputs, choices: ResolvedChoices): Candidate[] {
  const result: Candidate[] = [];
  const floors = inputs.upperFloors + 1;
  const cars: 0 | 1 | 2 | null = choices.parking === "none" ? null : choices.parking === "bike" ? 0 : choices.parking === "car1" ? 1 : 2;
  for (const frame of framesFor(inputs.widthFt)) {
    const isSpan = (index: number) => index >= frame.spanFrom && index <= frame.spanTo;
    const spanBays = columnsWhere(frame, (i) => isSpan(i) && frame.columns[i].role === "bay");
    const otherBays = columnsWhere(frame, (i) => !isSpan(i) && frame.columns[i].role === "bay");

    // What stands at the front of the ground floor: [parking blocks], shop column, front kind.
    type FrontPlan = { parking: Candidate["parking"]; shop: number | null; columnsFront: boolean };
    const plans: FrontPlan[] = [];
    const parkingSets: Array<Candidate["parking"]> = [];
    if (cars === null) parkingSets.push([]);
    else {
      parkingSets.push([{ column: -1, cars }]);
      if (cars === 2) parkingSets.push([{ column: -1, cars: 1 }, { column: -2, cars: 1 }]);
    }
    for (const set of parkingSets) {
      const fronts = [...otherBays, ...spanBays];
      const needed = set.length + (choices.shop ? 1 : 0);
      if (needed > fronts.length) continue;
      // Parking first on the bays outside the living room's span, then the shop.
      const order = [...otherBays, ...spanBays];
      const parking = set.map((entry, i) => ({ column: order[i], cars: entry.cars }));
      const shop = choices.shop ? order[set.length] : null;
      const used = [...parking.map((p) => p.column), ...(shop === null ? [] : [shop])];
      plans.push({ parking, shop, columnsFront: used.some((column) => spanBays.includes(column)) });
    }
    // Always also without parking and shop: the notes then say so, but the rooms may fit.
    if (cars !== null || choices.shop) plans.push({ parking: [], shop: null, columnsFront: false });

    for (const plan of plans) {
      const fronts: Front[] = [];
      if (plan.columnsFront) {
        const column = plan.shop !== null && spanBays.includes(plan.shop) ? plan.shop : plan.parking.find((p) => spanBays.includes(p.column))!.column;
        const block = plan.shop === column ? shopBlock() : parkingBlock(plan.parking.find((p) => p.column === column)!.cars);
        const depth = minPreferredDepth(block, frame.columns[column].w);
        if (depth === null) continue;
        fronts.push({ kind: "columns", depth });
      } else {
        fronts.push({ kind: "none" });
        if (inputs.lengthFt >= PORCH_MIN_LENGTH_FT) fronts.push({ kind: "porch", depth: PORCH_DEPTH_FT * HALF });
      }
      const stairsOptions: Array<Candidate["stairs"]> = [];
      if (floors === 1) stairsOptions.push(null);
      else {
        for (let index = 0; index < frame.columns.length; index++) {
          const role = frame.columns[index].role;
          if (role === "passage" || role === "open") continue;
          if (minDepth(stairsBlock(), frame.columns[index].w) === null) continue;
          stairsOptions.push({ column: index, last: false }, { column: index, last: true });
        }
      }
      const spanWidthFt = frame.columns.slice(frame.spanFrom, frame.spanTo + 1).reduce((t, c) => t + c.w, 0) / HALF;
      const depths = livingDepths(spanWidthFt * HALF);
      const spanOptions = floors > 1 && spanWidthFt <= 16 ? [false, true] : [false];
      for (const front of fronts) {
        for (const stairs of stairsOptions) {
          for (const spanBedroom of spanOptions) {
           for (const livingDepth of depths) {
            result.push({
              frame,
              front,
              livingDepth,
              stairs,
              parking: plan.parking,
              shopColumn: plan.shop,
              spanBedroom,
              key: [
                frame.kind,
                frame.mirrored ? "mirrored" : "plain",
                front.kind,
                stairs ? `stairs-c${stairs.column}-${stairs.last ? "back" : "front"}` : "no-stairs",
                plan.parking.map((p) => `car${p.cars}@c${p.column}`).join("+") || "no-parking",
                plan.shop === null ? "" : `shop@c${plan.shop}`,
                spanBedroom ? "front-bedroom" : "",
                `living${livingDepth / HALF}`,
              ].filter(Boolean).join("/"),
            });
           }
          }
        }
      }
    }
  }
  return result;
}

/** The depth, in half-feet, at which [block] is nearest its preferred size in a column [w] wide. */
function minPreferredDepth(block: Block, w: number): number | null {
  let best: { d: number; cost: number } | null = null;
  for (let d = HALF; d <= 40 * HALF; d += HALF) {
    const fit = minDepth(block, w) !== null ? fitCost(block, w, d) : null;
    if (fit !== null && (!best || fit < best.cost)) best = { d, cost: fit };
  }
  return best ? best.d : null;
}

function fitCost(block: Block, w: number, d: number): number | null {
  const fit = fitBlock(block, w, d);
  return fit ? fit.cost : null;
}

/** How many living-room depths are tried, nearest the preferred size first. */
const LIVING_DEPTH_OPTIONS = 3;

/** The living room's depths, whole feet, for a span [w] half-feet wide: nearest its preferred size first. */
function livingDepths(w: number): number[] {
  const options: Array<{ d: number; cost: number }> = [];
  for (let d = 12 * HALF; d <= 16 * HALF; d += HALF) {
    const cost = sizeCost("living", w / HALF, d / HALF);
    if (Number.isFinite(cost)) options.push({ d, cost });
  }
  return options.sort((a, b) => a.cost - b.cost || a.d - b.d).slice(0, LIVING_DEPTH_OPTIONS).map((o) => o.d);
}

// ---------------------------------------------------------------- building a candidate

function toFeet(cells: Cell[], doors: DoorH[], level: number): FloorV2 {
  const rooms: RoomV2[] = cells.map((cell) => ({
    type: cell.type,
    x: cell.x / HALF,
    y: cell.y / HALF,
    w: cell.w / HALF,
    h: cell.h / HALF,
  }));
  return {
    level,
    rooms,
    doors: doors.map((door) => ({ x: door.x / HALF, y: door.y / HALF, vertical: door.vertical, entrance: door.entrance })),
  };
}

/** The front door: into the living room, from the porch or walkway in front of it (or the road). */
function entranceDoor(living: Cell, cells: Cell[]): DoorH | null {
  if (living.y === 0) return { x: living.x + Math.round(living.w / 2), y: 0, vertical: false, entrance: true };
  let best: { from: number; to: number; rank: number } | null = null;
  for (const cell of cells) {
    if (cell.y + cell.h !== living.y) continue;
    const rank = cell.type === "porch" ? 0 : cell.type === "parking" ? 1 : -1;
    if (rank < 0) continue;
    const from = Math.max(cell.x, living.x);
    const to = Math.min(cell.x + cell.w, living.x + living.w);
    if (to - from < 3 * HALF) continue;
    if (!best || rank < best.rank || (rank === best.rank && to - from > best.to - best.from)) best = { from, to, rank };
  }
  return best ? { x: Math.round((best.from + best.to) / 2), y: living.y, vertical: false, entrance: true } : null;
}

/** How far back each column is built on a floor: what the floor above may stand on. */
function builtEnds(frame: Frame, cells: Cell[]): number[] {
  return frame.columns.map((column) => {
    let end = 0;
    for (const cell of cells) {
      if (OPEN_TYPES.has(cell.type)) continue;
      if (cell.x < column.x + column.w && cell.x + cell.w > column.x) end = Math.max(end, cell.y + cell.h);
    }
    return end;
  });
}

function buildCandidate(inputs: HouseInputs, choices: ResolvedChoices, candidate: Candidate, groundExtra: number): Built | null {
  const { frame, front } = candidate;
  const width = inputs.widthFt * HALF;
  const length = inputs.lengthFt * HALF;
  const floors = inputs.upperFloors + 1;
  const spanW = frame.columns.slice(frame.spanFrom, frame.spanTo + 1).reduce((total, column) => total + column.w, 0);
  const living = candidate.livingDepth;
  const spanStart = front.kind === "none" ? 0 : front.depth;
  if (spanStart + living > length) return null;

  const plan = program(choices, floors, groundExtra);
  const floorsOut: FloorV2[] = [];
  const dropped: Built["dropped"] = [];
  let bedrooms = 0;
  let parkingCars = 0;
  let totalSizeCost = 0;
  let carry = 0;
  let below: Cell[] | null = null;
  let limits: number[] | null = null;
  let stairsPin: Cell[] | null = null;
  // Columns beside the living room that hold parking or a shop begin at the road, on every floor.
  const roadColumns = new Set<number>([
    ...candidate.parking.map((p) => p.column),
    ...(candidate.shopColumn === null ? [] : [candidate.shopColumn]),
  ]);

  for (let level = 0; level < floors; level++) {
    const target = plan.levels[level].bedrooms + carry;
    let result: FloorResult | null = null;
    // Upstairs, the front room may be a bedroom (the master where it fits) instead of a lounge.
    let spanType: V2RoomType = level === 0 ? "living" : "lounge";
    let master = plan.levels[level].master;
    let blockBedrooms = target;
    if (level > 0 && candidate.spanBedroom && target > 0) {
      const wFt = spanW / HALF;
      const dFt = living / HALF;
      if (master && sizeOk("master_bedroom", wFt, dFt)) {
        spanType = "master_bedroom";
        master = false;
      } else if (sizeOk("bedroom", wFt, dFt)) spanType = "bedroom";
      else if (sizeOk("master_bedroom", wFt, dFt)) spanType = "master_bedroom";
      if (spanType !== "lounge") blockBedrooms = target - 1;
    }
    const stairsToilet = level > 0 && (stairsPin ?? []).some((cell) => cell.type === "toilet");
    for (const wetHost of level === 0 ? WET_HOSTS : WET_HOSTS.slice(0, 1)) {
      if (wetHost === "bedroom" && target === 0) continue;
      if (wetHost === "stairs" && !candidate.stairs) continue;
      const wants = wantsFor(level, blockBedrooms, master, choices, frame, candidate, floors, wetHost, stairsToilet);
      result = layoutFloor({
        frame,
        width,
        length,
        level,
        front,
        livingDepth: living,
        spanType,
        wants,
        stairsPin,
        limits,
        roadColumns,
        balcony: choices.balcony,
      });
      if (result) break;
    }
    if (!result) return null;
    const placedBedrooms = result.placed.filter((want) => want.block.main === "bedroom" || want.block.main === "master_bedroom").length +
      (spanType === "bedroom" || spanType === "master_bedroom" ? 1 : 0);
    bedrooms += placedBedrooms;
    carry = target - placedBedrooms;
    for (const want of result.dropped) {
      if (want.block.main === "bedroom" || want.block.main === "master_bedroom") continue;
      const asked = ["pooja", "study", "shop", "parking", "balcony"].includes(want.block.main);
      dropped.push({ main: want.block.main, asked });
    }

    let cells = mergeCells(result.cells);
    if (level === 0) cells = nameGardens(cells);
    else cells = splitTerraces(cells, below!);
    if (level === 0) {
      stairsPin = result.stairs.length > 0 ? result.stairs : null;
      if (floors > 1 && !stairsPin) return null;
      parkingCars = cells
        .filter((cell) => cell.type === "parking")
        .reduce((total, cell) => total + (parkingCapacity(cell.w / HALF, cell.h / HALF) ?? 0), 0);
    }
    const root = level === 0
      ? cells.find((cell) => cell.type === "living")!
      : cells.find((cell) => cell.type === "stairs")!;
    if (!root) return null;
    const entrance = level === 0 ? entranceDoor(root, cells) : null;
    if (level === 0 && !entrance) return null;
    const { doors, unreached } = doorsFor(cells, root, entrance, false);
    if (unreached.length > 0) {
      trace.reasons?.push(`level ${level}: unreached ${unreached.map((c) => `${c.type}@${c.x / HALF},${c.y / HALF}`).join(" ")}`);
      return null;
    }
    for (const cell of cells) totalSizeCost += sizeCost(cell.type, cell.w / HALF, cell.h / HALF) || 0;
    floorsOut.push(toFeet(cells, doors, level));
    if (level === 0) limits = builtEnds(frame, cells);
    else limits = builtEnds(frame, cells).map((end, i) => Math.min(end, limits![i]));
    below = cells;
    // Upstairs never builds past the floor below.
  }
  return {
    naksha: { plot: { widthFt: inputs.widthFt, lengthFt: inputs.lengthFt }, floors: floorsOut },
    dropped,
    bedrooms,
    parkingCars,
    sizeCost: Number.isFinite(totalSizeCost) ? totalSizeCost : 0,
  };
}

// ---------------------------------------------------------------- the fallback

/**
 * For a plot no frame fits (under 13.5 ft wide, or too short): one room, the kitchen and a toilet
 * where they fit, opening into each other, and open space for the rest. Upper floors are terrace.
 */
function minimalPlan(inputs: HouseInputs): NakshaV2 {
  const w = inputs.widthFt;
  const l = inputs.lengthFt;
  const rooms: RoomV2[] = [];
  const doors: FloorV2["doors"] = [];
  let y = 0;
  /** A room of the first kind that fits, as wide as allowed, at the current depth; open ground beside it. */
  const place = (types: V2RoomType[], depths: number[]): RoomV2 | null => {
    for (const type of types) {
      for (const d of depths) {
        if (y + d > l) continue;
        for (let rw = w; rw >= 4; rw -= 0.5) {
          if (!sizeOk(type, rw, d)) continue;
          const room: RoomV2 = { type, x: 0, y, w: rw, h: d };
          rooms.push(room);
          if (rw < w) rooms.push({ type: "open_space", x: rw, y, w: w - rw, h: d });
          y += d;
          return room;
        }
      }
    }
    return null;
  };
  const main = place(["living", "bedroom"], [12, 13, 14, 11, 10, 15, 16]);
  if (main) {
    doors.push({ x: main.w / 2, y: 0, vertical: false, entrance: true });
    const kitchen = place(["kitchen"], [8, 9, 10]);
    if (kitchen) doors.push({ x: Math.min(main.w, kitchen.w) / 2, y: kitchen.y, vertical: false, entrance: false });
  }
  if (y < l) rooms.push({ type: "open_space", x: 0, y, w, h: l - y });
  const floors: FloorV2[] = [{ level: 0, rooms, doors }];
  for (let level = 1; level <= inputs.upperFloors; level++) {
    const upper: RoomV2[] = rooms.map((room) => ({ ...room, type: OPEN_TYPES.has(room.type) ? "open_space" : "terrace" }));
    floors.push({ level, rooms: upper, doors: [] });
  }
  return { plot: { widthFt: w, lengthFt: l }, floors };
}

// ---------------------------------------------------------------- the planner

const VASTU_TEXT: Record<VastuRule, string> = {
  kitchen_se: "Vastu: the kitchen could not be put in the south-east.",
  master_sw: "Vastu: the master bedroom could not be put in the south-west.",
  pooja_ne: "Vastu: the pooja room could not be put in the north-east.",
  no_toilet_ne: "Vastu: a toilet is in the north-east corner.",
  stairs_sw: "Vastu: the stairs could not be put in the south or west.",
};

const ROOM_WORDS: Partial<Record<V2RoomType, string>> = {
  dining: "dining room",
  pooja: "pooja room",
  study: "study",
  shop: "shop",
  parking: "parking",
  balcony: "balcony",
  store: "store",
  toilet: "extra toilet",
};

interface Scored {
  built: Built;
  candidate: Candidate;
  score: number;
  vastu: VastuRule[];
  /** Rooms asked for, or usually there, that the plan does not have. */
  missing: V2RoomType[];
  /** The score's parts, for tuning (debugScores). */
  parts: Record<string, number>;
}

/** The rooms a plan should have from the choices, beyond bedrooms and parking. */
function expectedRooms(choices: ResolvedChoices, floors: number): V2RoomType[] {
  const expected: V2RoomType[] = ["dining"];
  if (choices.pooja) expected.push("pooja");
  if (choices.study) expected.push("study");
  if (choices.shop) expected.push("shop");
  if (choices.balcony && floors > 1) expected.push("balcony");
  return expected;
}

const ASKED: ReadonlySet<V2RoomType> = new Set<V2RoomType>(["pooja", "study", "shop", "balcony"]);

function score(built: Built, candidate: Candidate, choices: ResolvedChoices, wantedCars: number): Scored {
  const vastu = choices.vastu ? vastuMisses(built.naksha, choices.facing) : [];
  const present = new Set(built.naksha.floors.flatMap((floor) => floor.rooms.map((room) => room.type)));
  const missing = expectedRooms(choices, built.naksha.floors.length).filter((type) => !present.has(type));
  const parts: Record<string, number> = {
    bedrooms: SCORE_BEDROOM * Math.max(0, choices.bedrooms - built.bedrooms),
    missing: missing.reduce((t, type) => t + (ASKED.has(type) ? SCORE_ASKED : SCORE_DINING), 0),
    dropped: built.dropped.filter((drop) => !drop.asked && drop.main !== "dining").length * SCORE_OTHER,
    parking: built.parkingCars < wantedCars ? SCORE_ASKED * (wantedCars - built.parkingCars) : 0,
    vastu: SCORE_VASTU * vastu.length,
    frame: SCORE_FRAME_RANK * candidate.frame.rank,
    layout: layoutPenalty(built.naksha, candidate),
    size: SCORE_SIZE * built.sizeCost,
  };
  const total = Object.values(parts).reduce((a, b) => a + b, 0);
  return { built, candidate, score: total, vastu, missing, parts };
}

/** Whether rooms [a] and [b] share at least [SHARED_WALL_FT] of wall. */
function shareWall(a: RoomV2, b: RoomV2): boolean {
  const overlapX = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x);
  const overlapY = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
  const touchX = a.x + a.w === b.x || b.x + b.w === a.x;
  const touchY = a.y + a.h === b.y || b.y + b.h === a.y;
  return (touchX && overlapY >= SHARED_WALL_FT) || (touchY && overlapX >= SHARED_WALL_FT);
}

/** What makes a valid plan look worse than another: stairs at the back, kitchen away from the
 * dining room, broken-up open ground, small side rooms. */
function layoutPenalty(naksha: NakshaV2, candidate: Candidate): number {
  let total = 0;
  if (candidate.stairs?.last) total += SCORE_STAIRS_BACK;
  const ground = naksha.floors[0]?.rooms ?? [];
  const kitchen = ground.find((room) => room.type === "kitchen");
  const dining = ground.find((room) => room.type === "dining");
  if (kitchen && dining && !shareWall(kitchen, dining)) total += SCORE_KITCHEN_APART;
  total += SCORE_TANDEM * ground.filter((room) => room.type === "parking" && room.h >= TANDEM_DEPTH_FT).length;
  for (const floor of naksha.floors) {
    const poojas = floor.rooms.filter((room) => room.type === "pooja");
    const toilets = floor.rooms.filter((room) => room.type === "toilet");
    total += SCORE_POOJA_EXTRA * Math.max(0, poojas.length - 1);
    const sleeps = floor.rooms.some((room) => room.type === "bedroom" || room.type === "master_bedroom");
    if (sleeps && toilets.length === 0) total += SCORE_FLOOR_NO_TOILET;
    for (const pooja of poojas) {
      for (const room of floor.rooms) {
        if ((room.type === "toilet" || room.type === "stairs") && shareWall(pooja, room)) total += SCORE_POOJA_NEIGHBOUR;
      }
    }
    for (const toilet of toilets) {
      for (const room of floor.rooms) {
        if (["kitchen", "dining", "pooja"].includes(room.type) && shareWall(toilet, room)) total += SCORE_TOILET_NEIGHBOUR;
      }
    }
    // A side lawn the full depth of the plot is part of the design (a centred villa), not a fragment.
    const open = floor.rooms.filter((room) => OPEN_TYPES.has(room.type) && room.h < naksha.plot.lengthFt).length;
    total += SCORE_OPEN_PIECE * Math.max(0, open - 1);
    total += SCORE_SMALL_ROOM * floor.rooms.filter((room) => SMALL_ROOMS.has(room.type)).length;
  }
  return total;
}

const SMALL_ROOMS: ReadonlySet<V2RoomType> = new Set<V2RoomType>(["store", "utility", "dress"]);

function notesFor(scored: Scored, choices: ResolvedChoices, wantedCars: number): PlanNote[] {
  const notes: PlanNote[] = [];
  const { built } = scored;
  if (built.bedrooms < choices.bedrooms) {
    notes.push({
      code: "bedrooms_short",
      text: `${choices.bedrooms} bedrooms were asked for; the plot has room for ${built.bedrooms}.`,
    });
  }
  const seen = new Set<V2RoomType>();
  for (const main of scored.missing) {
    if (seen.has(main)) continue;
    seen.add(main);
    notes.push({
      code: "room_dropped",
      subject: main,
      text: `There was no room for the ${ROOM_WORDS[main] ?? main.replace(/_/g, " ")}.`,
    });
  }
  if (built.parkingCars < wantedCars && !seen.has("parking")) {
    notes.push({
      code: "parking_reduced",
      subject: "parking",
      text: built.parkingCars > 0 ? "Parking for one car only." : "There was no room for car parking.",
    });
  }
  for (const rule of scored.vastu) notes.push({ code: "vastu_not_met", subject: rule, text: VASTU_TEXT[rule] });
  return notes;
}

function signature(naksha: NakshaV2): string {
  return JSON.stringify(naksha.floors.map((floor) => floor.rooms));
}

/** The plan for [inputs] and [choices]; every choice may be left out. */
export function planV2(inputs: HouseInputs, given: PlanChoices = {}): PlanV2 {
  const choices = resolveChoices(inputs, given);
  const wantedCars = choices.parking === "car2" ? 2 : choices.parking === "car1" ? 1 : 0;
  const scored: Scored[] = [];
  for (const candidate of candidatesFor(inputs, choices)) {
    // A big plot keeps a second bedroom on the ground floor (a guest or parents' room), as villas do.
    const baseExtra = inputs.upperFloors > 0 && inputs.widthFt * inputs.lengthFt >= VILLA_SQFT ? 1 : 0;
    let built = buildCandidate(inputs, choices, candidate, baseExtra);
    // Bedrooms that found no room upstairs are tried on the ground floor once.
    if (built && built.bedrooms < choices.bedrooms && inputs.upperFloors > 0) {
      const retry = buildCandidate(inputs, choices, candidate, baseExtra + choices.bedrooms - built.bedrooms);
      if (retry && retry.bedrooms > built.bedrooms && planProblems(retry.naksha).length === 0) built = retry;
    }
    if (!built || planProblems(built.naksha).length > 0) continue;
    scored.push(score(built, candidate, choices, wantedCars));
  }
  scored.sort((a, b) => a.score - b.score || (a.candidate.key < b.candidate.key ? -1 : a.candidate.key > b.candidate.key ? 1 : 0));
  const distinct: Scored[] = [];
  const signatures = new Set<string>();
  for (const entry of scored) {
    const sig = signature(entry.built.naksha);
    if (signatures.has(sig)) continue;
    signatures.add(sig);
    distinct.push(entry);
  }

  if (distinct.length === 0) {
    const naksha = minimalPlan(inputs);
    const bedrooms = naksha.floors[0].rooms.filter((room) => room.type === "bedroom").length;
    const notes: PlanNote[] = [
      { code: "no_passage", text: "The plot is too small for a passage: the rooms open into each other." },
    ];
    if (choices.vastu) {
      for (const rule of vastuMisses(naksha, choices.facing)) notes.push({ code: "vastu_not_met", subject: rule, text: VASTU_TEXT[rule] });
    }
    if (bedrooms < choices.bedrooms) {
      notes.push({ code: "bedrooms_short", text: `${choices.bedrooms} bedrooms were asked for; the plot has room for ${bedrooms}.` });
    }
    if (inputs.upperFloors > 0) {
      notes.push({ code: "upper_floor_unplanned", text: "The plot is too small for stairs: the floors above are left open." });
    }
    return {
      naksha,
      notes,
      choices,
      variant: 0,
      variants: 1,
      template: "minimal",
      builtUpSqft: builtUpSqft(naksha),
      bedrooms,
    };
  }
  const variant = choices.variant % distinct.length;
  const chosen = distinct[variant];
  return {
    naksha: chosen.built.naksha,
    notes: notesFor(chosen, choices, wantedCars),
    choices,
    variant,
    variants: distinct.length,
    template: chosen.candidate.key,
    builtUpSqft: builtUpSqft(chosen.built.naksha),
    bedrooms: chosen.built.bedrooms,
  };
}

/** For tests and the preview tool: every candidate and whether it was built and valid. */
export function explainCandidates(inputs: HouseInputs, given: PlanChoices = {}): Array<{ key: string; problems: string[] | null }> {
  const choices = resolveChoices(inputs, given);
  return candidatesFor(inputs, choices).map((candidate) => {
    trace.reasons = [];
    const built = buildCandidate(inputs, choices, candidate, 0);
    const reasons = trace.reasons;
    trace.reasons = null;
    return { key: candidate.key, problems: built ? planProblems(built.naksha) : reasons };
  });
}

/** For tuning: the best [limit] candidates' keys, scores and score parts. */
export function debugScores(inputs: HouseInputs, given: PlanChoices = {}, limit = 10): Array<{ key: string; score: number; parts: Record<string, number> }> {
  const choices = resolveChoices(inputs, given);
  const wantedCars = choices.parking === "car2" ? 2 : choices.parking === "car1" ? 1 : 0;
  const out: Scored[] = [];
  for (const candidate of candidatesFor(inputs, choices)) {
    const baseExtra = inputs.upperFloors > 0 && inputs.widthFt * inputs.lengthFt >= VILLA_SQFT ? 1 : 0;
    const built = buildCandidate(inputs, choices, candidate, baseExtra);
    if (!built || planProblems(built.naksha).length > 0) continue;
    out.push(score(built, candidate, choices, wantedCars));
  }
  return out.sort((a, b) => a.score - b.score).slice(0, limit)
    .map((s) => ({ key: s.candidate.key, score: Math.round(s.score), parts: Object.fromEntries(Object.entries(s.parts).map(([k, v]) => [k, Math.round(v)])) }));
}
