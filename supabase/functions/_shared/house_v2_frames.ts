// Frames: how a v2 house is divided across the plot's width into columns that run from the road
// to the back. A frame is the template of a plan; the planner fills its columns with rooms.
//
//   F1   15-18 ft   [bay | passage]                     one row of rooms, the passage beside them
//   F2   18-26 ft   [bay | passage | service]           a narrow column for stairs, toilets, pooja
//   F3   23-32 ft   [bay | passage | bay]               two bays, the passage in the middle
//   F5   37-47 ft   [bay | passage | hall | passage | bay]
//                                                       three bays: living, dining and kitchen in the
//                                                       middle, bedrooms on both sides
//   + a side strip of open space or garden where the plot is wider than the frame (the 46+ band is
//     F5 or F3 with a garden beside it).
//   F0   under 13.5 ft  [one column], no room for a passage.
//
// The living room spans the first bay and the passage (F1-F3), or the hall and both passages
// (F5), at the front; the passage starts behind it. Every frame also comes mirrored.

import { HALF } from "./house_v2_blocks.ts";

export type FrameKind = "F0" | "F1" | "F2" | "F3" | "F5";
export type ColumnRole = "bay" | "passage" | "service" | "hall" | "open";

export interface Column {
  role: ColumnRole;
  /** Half-feet. */
  x: number;
  w: number;
}

export interface Frame {
  kind: FrameKind;
  columns: Column[];
  /** The columns the living room spans, first and last index. */
  spanFrom: number;
  spanTo: number;
  mirrored: boolean;
  /** 0 for the width band's own template, higher for a fallback. */
  rank: number;
}

/** A column's width range and preferred width, in feet. */
const RANGES: Record<Exclude<ColumnRole, "open">, readonly [number, number, number]> = {
  bay: [10, 14, 12],
  // 3 ft is allowed, 3.5 preferred: a 20 ft plot then fits a 10 ft bay, a passage and a 7 ft
  // service column for the stairs.
  passage: [3, 4, 3.5],
  service: [5, 8, 7.5],
  hall: [10, 11, 10.5],
};
/** From this plot width, columns and the living room may be wider, so a big plot gets a bigger
 * house rather than a small house beside a big garden (owner's review, 2026-12-17). */
const WIDE_PLOT_FT = 48;
const WIDE_RANGES: Record<Exclude<ColumnRole, "open">, readonly [number, number, number]> = {
  // A bay holds a bedroom across it: no wider than a bedroom may be (14 ft).
  bay: [10, 14, 13],
  passage: [3.5, 4, 4],
  service: [5, 8, 7.5],
  hall: [10, 12, 12],
};
const WIDE_SPAN_RANGE: readonly [number, number] = [12, 20];

/** Open ground at the side is none or at least this wide, in feet. */
const MIN_SIDE_STRIP = 2;
/** Each foot of side strip costs this much against a foot of column off its preferred width. */
const STRIP_COST_PER_FT = 1.1;
/** The living room's width limits, in feet (the size table's long side). */
const SPAN_RANGE: readonly [number, number] = [12, 18];

interface Recipe {
  kind: FrameKind;
  roles: Array<Exclude<ColumnRole, "open">>;
  spanFrom: number;
  spanTo: number;
}

const RECIPES: Record<Exclude<FrameKind, "F0">, Recipe> = {
  F1: { kind: "F1", roles: ["bay", "passage"], spanFrom: 0, spanTo: 1 },
  F2: { kind: "F2", roles: ["bay", "passage", "service"], spanFrom: 0, spanTo: 1 },
  F3: { kind: "F3", roles: ["bay", "passage", "bay"], spanFrom: 0, spanTo: 1 },
  F5: { kind: "F5", roles: ["bay", "passage", "hall", "passage", "bay"], spanFrom: 1, spanTo: 3 },
};

/** The frames tried for a plot [widthFt] wide, the band's own first. */
function recipesFor(widthFt: number): Array<[Recipe, number]> {
  if (widthFt < 18.5) return [[RECIPES.F1, 0]];
  if (widthFt < 23) return [[RECIPES.F2, 0], [RECIPES.F1, 1]];
  if (widthFt < 33) return [[RECIPES.F3, 0], [RECIPES.F2, 1]];
  return [[RECIPES.F5, 0], [RECIPES.F3, 1]];
}

/**
 * The widths of [roles] that fill [total] half-feet, with a side strip of open ground taking what
 * they cannot, nearest the preferred widths. Null when no widths fit.
 */
function widthsFor(roles: Recipe["roles"], recipe: Recipe, total: number): { widths: number[]; strip: number } | null {
  const wide = total >= WIDE_PLOT_FT * HALF;
  const table = wide ? WIDE_RANGES : RANGES;
  const spanRange = wide ? WIDE_SPAN_RANGE : SPAN_RANGE;
  const ranges = roles.map((role) => table[role]).map(([min, max, pref]) => [min * HALF, max * HALF, pref * HALF]);
  type Best = { widths: number[]; strip: number; cost: number };
  let best: Best | null = null as Best | null;
  const chosen: number[] = [];
  const walk = (index: number, used: number, cost: number) => {
    if (best && cost >= best.cost) return;
    if (index === roles.length) {
      const strip = total - used;
      if (strip < 0 || (strip > 0 && strip < MIN_SIDE_STRIP * HALF)) return;
      const span = chosen.slice(recipe.spanFrom, recipe.spanTo + 1).reduce((a, b) => a + b, 0);
      if (span < spanRange[0] * HALF || span > spanRange[1] * HALF) return;
      const withStrip = cost + (strip / HALF) * STRIP_COST_PER_FT;
      if (!best || withStrip < best.cost) best = { widths: [...chosen], strip, cost: withStrip };
      return;
    }
    const [min, max, pref] = ranges[index];
    for (let w = min; w <= max; w++) {
      chosen.push(w);
      walk(index + 1, used + w, cost + Math.abs(w - pref) / HALF);
      chosen.pop();
    }
  };
  walk(0, 0, 0);
  return best ? { widths: best.widths, strip: best.strip } : null;
}

function mirror(columns: Column[], total: number): Column[] {
  return columns.map((column) => ({ ...column, x: total - column.x - column.w })).reverse();
}

/** Every frame for a plot [widthFt] wide, each also mirrored. */
export function framesFor(widthFt: number): Frame[] {
  const total = widthFt * HALF;
  const frames: Frame[] = [];
  for (const [recipe, rank] of recipesFor(widthFt)) {
    const sized = widthsFor(recipe.roles, recipe, total);
    if (!sized) continue;
    const columns: Column[] = [];
    // On a wide plot the house stands in the middle, a lawn on each side, rather than in a corner
    // beside one big empty block (owner's review, 2026-12-17).
    const centred = total >= WIDE_PLOT_FT * HALF && sized.strip >= 2 * MIN_SIDE_STRIP * HALF;
    const leftStrip = centred ? Math.floor(sized.strip / 2) : 0;
    let x = 0;
    if (leftStrip > 0) {
      columns.push({ role: "open", x, w: leftStrip });
      x += leftStrip;
    }
    recipe.roles.forEach((role, i) => {
      columns.push({ role, x, w: sized.widths[i] });
      x += sized.widths[i];
    });
    if (sized.strip - leftStrip > 0) columns.push({ role: "open", x, w: sized.strip - leftStrip });
    const last = columns.length - 1;
    const shift = leftStrip > 0 ? 1 : 0;
    const spanFrom = recipe.spanFrom + shift;
    const spanTo = recipe.spanTo + shift;
    frames.push({ kind: recipe.kind, columns, spanFrom, spanTo, mirrored: false, rank });
    frames.push({
      kind: recipe.kind,
      columns: mirror(columns, total),
      spanFrom: last - spanTo,
      spanTo: last - spanFrom,
      mirrored: true,
      rank,
    });
  }
  return frames;
}

/** Which side of a column the passage (or a passage) is on. */
export type PassageSide = "left" | "right" | "both" | "none";

export function passageSide(frame: Frame, index: number): PassageSide {
  const left = index > 0 && frame.columns[index - 1].role === "passage";
  const right = index < frame.columns.length - 1 && frame.columns[index + 1].role === "passage";
  if (left && right) return "both";
  if (left) return "left";
  if (right) return "right";
  return "none";
}
