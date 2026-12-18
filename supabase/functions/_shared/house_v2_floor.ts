// One floor of a v2 plan: a frame's columns filled with blocks, sized, and the rest left open.
//
// The floor is laid out in half-feet. The living room (lounge upstairs) spans its columns at the
// front, after an optional porch (balcony upstairs) or a row of parking and walkway. Every other
// column is a stack of blocks from the front (or from behind the living room) to the back; a
// block's depth is chosen from those at which all its rooms keep the size table, as near their
// preferred sizes as the column allows. What a stack does not use is left at its back as open
// space (or terrace upstairs), never given to a room past its maximum. The passage runs from the
// living room to the back of the rooms beside it.

import { type Block, depthOptions, fitBlock, HALF, minDepth } from "./house_v2_blocks.ts";
import { type Column, type ColumnRole, type Frame, passageSide, type PassageSide } from "./house_v2_frames.ts";
import { GARDEN_MIN_SIDE, OPEN_TYPES, type V2RoomType } from "./house_v2_sizes.ts";

/** A room on a floor, in half-feet. [owner] is the id of the room a satellite opens into. */
export interface Cell {
  type: V2RoomType;
  x: number;
  y: number;
  w: number;
  h: number;
  id?: string;
  owner?: string;
}

/** A block the floor asks for. Lower [prio] is placed first and dropped last. */
export interface Want {
  block: Block;
  /** Front to back order within a column. */
  rank: number;
  prio: number;
  required: boolean;
  /** The side of the plot it should be on, for Vastu; null for either. */
  right: boolean | null;
  /** Column roles it goes in, best first. */
  roles: readonly ColumnRole[];
  /** A column it must go in (parking, shop, the stairs on the ground floor). */
  column?: number;
}

export type Front =
  | { kind: "none" }
  /** A porch (balcony or terrace upstairs) across the living room's front, this deep. */
  | { kind: "porch"; depth: number }
  /** Parking or a shop at the front of the living room's bay, a walkway beside it, this deep. */
  | { kind: "columns"; depth: number };

export interface FloorSpec {
  frame: Frame;
  /** Plot, half-feet. */
  width: number;
  length: number;
  level: number;
  front: Front;
  livingDepth: number;
  /** The room across the front: the living room downstairs; upstairs a lounge, or a bedroom. */
  spanType: V2RoomType;
  wants: Want[];
  /** Upper floors: the stairs block exactly as on the ground floor. */
  stairsPin: Cell[] | null;
  /** Upper floors: how far back each column is built on the floor below. */
  limits: number[] | null;
  /**
   * Columns outside the living room's span that begin at the road (they hold parking or a shop on
   * the ground floor). The others begin where the living room does, behind a porch-deep front.
   */
  roadColumns: ReadonlySet<number>;
  balcony: boolean;
}

export interface FloorResult {
  cells: Cell[];
  placed: Want[];
  dropped: Want[];
  /** The stairs block's rooms, to pin on the floors above. */
  stairs: Cell[];
}

/** When set, why a floor could not be laid out (for the preview tool and debugging). */
export const trace: { reasons: string[] | null } = { reasons: null };
function fail(reason: string): null {
  trace.reasons?.push(reason);
  return null;
}

/** Open ground is none or at least 3 ft, never a sliver. */
const MIN_OPEN = 3 * HALF;
/** Cost of each half-foot left open at the back of a column, against a foot off a room's size. */
const OPEN_COST = 0.1;
/** Cost of each half-foot of open roof put in front of an upper floor's rooms to make them fit. */
const FILLER_COST = 1.5;
/** A balcony's depth across the front of a walkway or passage upstairs, in half-feet. */
const FRONT_BALCONY = 4 * HALF;

interface Segment {
  y0: number;
  y1: number;
  /** Must be filled exactly (it ends at the stairs or the living room). */
  exact: boolean;
  /** The ground floor's front, beside the walkway: only parking or a shop, or a porch. */
  frontOnly?: boolean;
  /** Starts at the back of the living room (lounge), across the whole column. */
  behindLiving?: boolean;
}

interface Slot {
  column: number;
  x: number;
  w: number;
  side: PassageSide;
  segments: Segment[];
  wants: Want[];
}

function evenOptions(block: Block, w: number, behindLiving: boolean): Array<{ d: number; cost: number }> {
  return depthOptions(block, w, behindLiving).filter((option) => option.d % HALF === 0);
}

interface Solution {
  /** Per segment: the blocks in it with their depths, and open space put in front of them. */
  segments: Array<{ items: Array<{ want: Want; d: number }>; filler: number; first?: boolean }>;
  cost: number;
}

/**
 * Depths for [slot]'s blocks, in order, split over its segments in order: an exact segment filled
 * exactly (upstairs, open roof may make up the rest), the last one leaving open space or nothing.
 */
function solveSlot(slot: Slot, upper: boolean): Solution | null {
  const wants = slot.wants;
  const options = wants.map((want) => evenOptions(want.block, slot.w, false));
  const frontOptions = wants.map((want) => evenOptions(want.block, slot.w, true));
  type Step = { cost: number; next: string | null; take: number | null; close: number | null };
  const memo = new Map<string, Step | null>();

  const go = (i: number, j: number, t: number): number => {
    const key = `${i}|${j}|${t}`;
    const known = memo.get(key);
    if (known !== undefined) return known ? known.cost : Number.POSITIVE_INFINITY;
    const segment = slot.segments[j];
    const length = segment.y1 - segment.y0;
    let best = Number.POSITIVE_INFINITY;
    let choice: { take: number | null; close: number | null; next: string | null } = { take: null, close: null, next: null };
    if (i < wants.length && !(segment.frontOnly && wants[i].rank >= 0)) {
      for (const option of (t === 0 && segment.behindLiving ? frontOptions : options)[i]) {
        if (t + option.d > length) break;
        const cost = option.cost + go(i + 1, j, t + option.d);
        if (cost < best) {
          best = cost;
          choice = { take: option.d, close: null, next: `${i + 1}|${j}|${t + option.d}` };
        }
      }
    }
    const rest = length - t;
    let closeCost: number | null = null;
    if (rest === 0) closeCost = 0;
    else if (rest >= MIN_OPEN) {
      if (!segment.exact) closeCost = rest * OPEN_COST;
      else if (upper || segment.frontOnly) closeCost = rest * FILLER_COST;
    }
    if (closeCost !== null) {
      const after = j + 1 < slot.segments.length
        ? go(i, j + 1, 0)
        : (i === wants.length ? 0 : Number.POSITIVE_INFINITY);
      if (closeCost + after < best) {
        best = closeCost + after;
        choice = { take: null, close: rest, next: j + 1 < slot.segments.length ? `${i}|${j + 1}|0` : null };
      }
    }
    memo.set(key, Number.isFinite(best) ? { cost: best, ...choice } : null);
    return best;
  };

  const cost = go(0, 0, 0);
  if (!Number.isFinite(cost)) return null;
  const segments: Solution["segments"] = slot.segments.map(() => ({ items: [], filler: 0 }));
  let key: string | null = "0|0|0";
  let i = 0;
  while (key) {
    const jText: string = key.split("|")[1];
    const j = Number(jText);
    const step: Step = memo.get(key)!;
    if (step.take !== null) {
      if (segments[j].items.length === 0 && slot.segments[j].behindLiving) segments[j].first = true;
      segments[j].items.push({ want: wants[i], d: step.take });
      i++;
    } else if (step.close !== null && slot.segments[j].exact) {
      segments[j].filler = step.close;
    }
    key = step.next;
  }
  return { segments, cost };
}

/**
 * When the blocks do not fit in their front-to-back order, the same blocks with one of them moved
 * to the front (where, behind the living room, a shape opening into it may be used). Keeps the
 * order that worked; null when none does. Ground-floor parking and shops stay first.
 */
function reorderToFit(slot: Slot, upper: boolean): Solution | null {
  const original = slot.wants;
  const leading = original.filter((want) => want.rank < 0 && want.column !== undefined);
  const rest = original.filter((want) => !leading.includes(want));
  for (let k = 1; k < rest.length; k++) {
    slot.wants = [...leading, rest[k], ...rest.filter((_, i) => i !== k)];
    const solution = solveSlot(slot, upper);
    if (solution) return solution;
  }
  slot.wants = original;
  return null;
}

function capacity(slot: Slot): number {
  return slot.segments.reduce((total, segment) => total + segment.y1 - segment.y0, 0);
}

function minTotal(slot: Slot, extra: Want | null): number | null {
  let total = 0;
  for (const want of extra ? [...slot.wants, extra] : slot.wants) {
    const min = minDepth(want.block, slot.w);
    if (min === null) return null;
    total += min;
  }
  return total;
}

function sortByRank(wants: Want[]): Want[] {
  return wants.map((want, i) => ({ want, i })).sort((a, b) => a.want.rank - b.want.rank || a.i - b.i).map((e) => e.want);
}

/** The cells of a solved slot. */
function cellsOf(slot: Slot, solution: Solution, level: number, counter: { n: number }, stairs: Cell[]): Cell[] {
  const cells: Cell[] = [];
  slot.segments.forEach((segment, j) => {
    const { items, filler, first } = solution.segments[j];
    let y = segment.y0;
    if (filler > 0) {
      cells.push({ type: level === 0 ? "porch" : "terrace", x: slot.x, y, w: slot.w, h: filler, id: `${level}:fill${counter.n++}` });
      y += filler;
    }
    for (const [index, { want, d }] of items.entries()) {
      const fit = fitBlock(want.block, slot.w, d, index === 0 && first === true && filler === 0)!;
      const prefix = `${level}:${counter.n++}`;
      const into = want.block.main === "stairs" ? stairs : null;
      for (const rel of fit.cells) {
        const x = slot.side === "right" ? slot.x + slot.w - rel.x - rel.w : slot.x + rel.x;
        const cell: Cell = {
          type: rel.type,
          x,
          y: y + rel.y,
          w: rel.w,
          h: rel.h,
          id: `${prefix}.${rel.id ?? "main"}`,
          ...(rel.owner ? { owner: `${prefix}.${rel.owner}` } : {}),
        };
        cells.push(cell);
        into?.push(cell);
      }
      y += d;
    }
    if (y < segment.y1) cells.push({ type: "open_space", x: slot.x, y, w: slot.w, h: segment.y1 - y });
  });
  return cells;
}

/** The front of a column beside the porch or walkway: porch downstairs, balcony or terrace up. */
function frontOfService(column: Column, depth: number, upper: boolean, balcony: boolean, level: number): Cell {
  const type: V2RoomType = !upper ? "porch" : balcony && depth <= 6 * HALF ? "balcony" : "terrace";
  return { type, x: column.x, y: 0, w: column.w, h: depth, id: `${level}:sf` };
}

function inSpan(frame: Frame, index: number): boolean {
  return index >= frame.spanFrom && index <= frame.spanTo;
}

/** Splits [slot]'s segment around the stairs; false when the stairs do not lie in one. */
function pinStairs(slot: Slot, pin: Cell[]): boolean {
  const top = Math.min(...pin.map((cell) => cell.y));
  const bottom = Math.max(...pin.map((cell) => cell.y + cell.h));
  const index = slot.segments.findIndex((segment) => segment.y0 <= top && segment.y1 >= bottom);
  if (index < 0) return false;
  const segment = slot.segments[index];
  const parts: Segment[] = [];
  if (top > segment.y0) parts.push({ y0: segment.y0, y1: top, exact: true, behindLiving: segment.behindLiving });
  if (bottom < segment.y1) parts.push({ y0: bottom, y1: segment.y1, exact: segment.exact });
  slot.segments.splice(index, 1, ...parts);
  return true;
}

function columnOf(frame: Frame, cells: Cell[]): number {
  const x = cells[0].x;
  return frame.columns.findIndex((column) => column.x <= x && x < column.x + column.w);
}

/** Places [want] in the best slot it fits by size; false when none has room. */
function assign(slots: Slot[], want: Want, frame: Frame, width: number): boolean {
  const ranked = slots
    .map((slot) => {
      const roleRank = want.roles.indexOf(frame.columns[slot.column].role);
      const right = slot.x + slot.w / 2 > width / 2;
      const sideMiss = want.right === null ? 0 : (right === want.right ? 0 : 1);
      const used = minTotal(slot, null) ?? 0;
      return { slot, roleRank, sideMiss, free: capacity(slot) - used };
    })
    .filter((entry) => entry.roleRank >= 0)
    .sort((a, b) => a.sideMiss - b.sideMiss || a.roleRank - b.roleRank || b.free - a.free || a.slot.column - b.slot.column);
  for (const { slot } of ranked) {
    const total = minTotal(slot, want);
    if (total === null || total > capacity(slot)) continue;
    slot.wants = sortByRank([...slot.wants, want]);
    return true;
  }
  return false;
}

/** Lays out one floor; null when a required room cannot be placed. */
export function layoutFloor(spec: FloorSpec): FloorResult | null {
  const { frame, width, length, level, front, livingDepth } = spec;
  const columns = frame.columns;
  const spanX = columns[frame.spanFrom].x;
  const spanEndX = columns[frame.spanTo].x + columns[frame.spanTo].w;
  const spanStart = front.kind === "none" ? 0 : front.depth;
  const spanEnd = spanStart + livingDepth;
  const limitOf = (index: number) => spec.limits ? spec.limits[index] : length;
  const upper = level > 0;
  const cells: Cell[] = [];

  // The living room (lounge upstairs), and what is in front of it.
  cells.push({ type: spec.spanType, x: spanX, y: spanStart, w: spanEndX - spanX, h: livingDepth, id: `${level}:span` });
  if (front.kind === "porch") {
    const type: V2RoomType = !upper ? "porch" : (spec.balcony && front.depth <= 6 * HALF ? "balcony" : "terrace");
    cells.push({ type, x: spanX, y: 0, w: spanEndX - spanX, h: front.depth, id: `${level}:front` });
  }

  // The columns that take blocks.
  const slots: Slot[] = [];
  columns.forEach((column, index) => {
    if (column.role === "passage" || column.role === "open") return;
    const limit = limitOf(index);
    const segments: Segment[] = [];
    if (inSpan(frame, index)) {
      if (front.kind === "columns") segments.push({ y0: 0, y1: spanStart, exact: true, frontOnly: !upper });
      if (limit > spanEnd) segments.push({ y0: spanEnd, y1: limit, exact: false, behindLiving: true });
    } else if (!spec.roadColumns.has(index)) {
      // Beside the living room, not beside the porch or walkway in front of it, where nothing
      // could open onto the passage.
      if (spanStart > 0) cells.push(frontOfService(column, spanStart, upper, spec.balcony, level));
      if (limit > spanStart) segments.push({ y0: spanStart, y1: limit, exact: false });
    } else if (limit > 0) {
      segments.push({ y0: 0, y1: limit, exact: false });
    }
    slots.push({ column: index, x: column.x, w: column.w, side: passageSide(frame, index), segments, wants: [] });
  });

  // The stairs upstairs stand where they stand downstairs.
  let stairs: Cell[] = [];
  if (spec.stairsPin) {
    const column = columnOf(frame, spec.stairsPin);
    const slot = slots.find((candidate) => candidate.column === column);
    if (!slot || !pinStairs(slot, spec.stairsPin)) return fail(`level ${level}: stairs cannot be pinned`);
    stairs = spec.stairsPin.map((cell) => ({ ...cell, id: cell.id?.replace(/^\d+:/, `${level}:`), owner: cell.owner?.replace(/^\d+:/, `${level}:`) }));
    cells.push(...stairs);
  }

  // Blocks into columns: fixed ones first, then by priority.
  const dropped: Want[] = [];
  const order = spec.wants.map((want, i) => ({ want, i })).sort((a, b) => a.want.prio - b.want.prio || a.i - b.i);
  for (const { want } of order) {
    if (want.column !== undefined) {
      const slot = slots.find((candidate) => candidate.column === want.column);
      if (!slot || minDepth(want.block, slot.w) === null) {
        if (want.required) return fail(`level ${level}: fixed ${want.block.key} does not fit column ${want.column}`);
        dropped.push(want);
        continue;
      }
      slot.wants = sortByRank([...slot.wants, want]);
      continue;
    }
    if (!assign(slots, want, frame, width)) {
      if (want.required) return fail(`level ${level}: no column for ${want.block.key}`);
      dropped.push(want);
    }
  }

  // Size each column; where it cannot be done, move or drop its least needed block and try again.
  const counter = { n: 0 };
  const solved = new Map<Slot, Solution>();
  const pending = [...slots];
  let guard = 0;
  while (pending.length > 0 && guard++ < 200) {
    const slot = pending.shift()!;
    if (slot.segments.length === 0) {
      if (slot.wants.some((want) => want.required)) return fail(`level ${level}: column ${slot.column} has no depth`);
      dropped.push(...slot.wants);
      slot.wants = [];
      solved.set(slot, { segments: [], cost: 0 });
      continue;
    }
    const solution = solveSlot(slot, upper) ?? reorderToFit(slot, upper);
    if (solution) {
      solved.set(slot, solution);
      continue;
    }
    const movable = slot.wants
      .filter((want) => !want.required && want.column === undefined)
      .sort((a, b) => b.prio - a.prio);
    const fixedOptional = slot.wants.filter((want) => !want.required && want.column !== undefined).sort((a, b) => b.prio - a.prio);
    const victim = movable[0] ?? fixedOptional[0];
    if (!victim) return fail(`level ${level}: column ${slot.column} cannot fit ${slot.wants.map((w) => w.block.key).join(",")} in ${JSON.stringify(slot.segments)} w=${slot.w}`);
    slot.wants = slot.wants.filter((want) => want !== victim);
    pending.push(slot);
    let moved = false;
    if (victim.column === undefined) {
      for (const other of slots) {
        if (other === slot || !solved.has(other)) continue;
        const total = minTotal(other, victim);
        if (total === null || total > capacity(other) || !victim.roles.includes(columns[other.column].role)) continue;
        const before = other.wants;
        other.wants = sortByRank([...other.wants, victim]);
        const retry = solveSlot(other, upper) ?? reorderToFit(other, upper);
        if (retry) {
          solved.set(other, retry);
          moved = true;
          break;
        }
        other.wants = before;
      }
    }
    if (!moved) dropped.push(victim);
  }
  if (pending.length > 0) return fail(`level ${level}: sizing did not settle`);

  const placed: Want[] = [];
  const madeStairs: Cell[] = [];
  for (const slot of slots) {
    placed.push(...slot.wants);
    cells.push(...cellsOf(slot, solved.get(slot)!, level, counter, madeStairs));
  }
  if (!spec.stairsPin) stairs = madeStairs;

  // Passages, walkways and the open strip.
  columns.forEach((column, index) => {
    if (column.role === "open") {
      cells.push({ type: "open_space", x: column.x, y: 0, w: column.w, h: length });
      return;
    }
    if (column.role !== "passage") return;
    const limit = limitOf(index);
    if (front.kind === "columns" && inSpan(frame, index)) {
      if (!upper) {
        cells.push({ type: "porch", x: column.x, y: 0, w: column.w, h: spanStart, id: `${level}:walk${index}` });
      } else {
        const beside = cells.find((cell) =>
          cell.type === "balcony" && cell.y === 0 && (cell.x + cell.w === column.x || cell.x === column.x + column.w)
        );
        const balcony = spec.balcony ? Math.min(beside ? beside.h : FRONT_BALCONY, spanStart - MIN_OPEN) : 0;
        if (balcony >= FRONT_BALCONY) cells.push({ type: "balcony", x: column.x, y: 0, w: column.w, h: balcony, id: `${level}:fb${index}` });
        const from = balcony >= FRONT_BALCONY ? balcony : 0;
        cells.push({ type: "passage", x: column.x, y: from, w: column.w, h: spanStart - from, id: `${level}:fp${index}` });
      }
    }
    const neighbours = cells.filter((cell) =>
      !OPEN_TYPES.has(cell.type) && cell.y >= spanEnd &&
      (cell.x + cell.w === column.x || cell.x === column.x + column.w)
    );
    let end = neighbours.reduce((far, cell) => Math.max(far, cell.y + cell.h), spanEnd);
    if (end > limit) return;
    if (limit - end > 0 && limit - end < MIN_OPEN) end = limit;
    if (end > spanEnd) cells.push({ type: "passage", x: column.x, y: spanEnd, w: column.w, h: end - spanEnd, id: `${level}:p${index}` });
    if (limit > end) cells.push({ type: "open_space", x: column.x, y: end, w: column.w, h: limit - end });
  });

  // Upstairs, what is not built over the floor below's rooms is not there at all.
  for (let index = 0; index < columns.length; index++) {
    const limit = limitOf(index);
    if (limit < length && columns[index].role !== "open") {
      cells.push({ type: "open_space", x: columns[index].x, y: limit, w: columns[index].w, h: length - limit });
    }
  }
  return { cells, placed, dropped, stairs };
}

// ---------------------------------------------------------------- tidying

const MERGEABLE: ReadonlySet<V2RoomType> = new Set<V2RoomType>(["open_space", "garden", "terrace", "balcony", "porch"]);

/** Joins neighbouring open spaces (and balconies) that together make a rectangle. */
export function mergeCells(cells: Cell[]): Cell[] {
  const result = [...cells];
  let changed = true;
  while (changed) {
    changed = false;
    outer: for (let i = 0; i < result.length; i++) {
      for (let j = i + 1; j < result.length; j++) {
        const a = result[i];
        const b = result[j];
        if (a.type !== b.type || !MERGEABLE.has(a.type)) continue;
        let merged: Cell | null = null;
        if (a.y === b.y && a.h === b.h && (a.x + a.w === b.x || b.x + b.w === a.x)) {
          merged = { ...a, x: Math.min(a.x, b.x), w: a.w + b.w };
        } else if (a.x === b.x && a.w === b.w && (a.y + a.h === b.y || b.y + b.h === a.y)) {
          merged = { ...a, y: Math.min(a.y, b.y), h: a.h + b.h };
        }
        if (!merged) continue;
        result.splice(j, 1);
        result[i] = merged;
        changed = true;
        break outer;
      }
    }
  }
  return result;
}

/** Ground floor: open ground big enough each way is a garden. */
export function nameGardens(cells: Cell[]): Cell[] {
  return cells.map((cell) =>
    cell.type === "open_space" && Math.min(cell.w, cell.h) >= GARDEN_MIN_SIDE * HALF ? { ...cell, type: "garden" } : cell
  );
}

/**
 * Upstairs: open area over a room of the floor below is a terrace; over open ground it is open
 * space (nothing there). Each open cell is cut along the floor below's rooms.
 */
export function splitTerraces(cells: Cell[], below: Cell[]): Cell[] {
  const result: Cell[] = [];
  for (const cell of cells) {
    if (cell.type !== "open_space" && cell.type !== "terrace") {
      result.push(cell);
      continue;
    }
    for (const under of below) {
      const x0 = Math.max(cell.x, under.x);
      const y0 = Math.max(cell.y, under.y);
      const x1 = Math.min(cell.x + cell.w, under.x + under.w);
      const y1 = Math.min(cell.y + cell.h, under.y + under.h);
      if (x1 <= x0 || y1 <= y0) continue;
      result.push({ type: OPEN_TYPES.has(under.type) ? "open_space" : "terrace", x: x0, y: y0, w: x1 - x0, h: y1 - y0 });
    }
  }
  return mergeCells(result);
}

export type { Column };
