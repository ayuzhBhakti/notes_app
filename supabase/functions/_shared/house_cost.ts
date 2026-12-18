// The building cost ("kharcha") of a house: area x floors x the rate for the quality and the kind
// of work, split into heads by fixed shares. No AI: the same form always gives the same figure,
// and the figure can be explained.
//
// The rates are the owner's, in the table house_rates (rupees per square foot). The shares below
// are typical proportions for Indian house construction; they describe where the money goes, not
// a quotation, and the app says so wherever a figure is shown.

import { type HouseInputs, QUALITIES, type Quality, type Scope, SCOPES } from "./house_types.ts";

export type RateCard = Record<Quality, Record<Scope, number>>;

export type CostHead =
  | "cement"
  | "steel"
  | "sand"
  | "bricks"
  | "labour"
  | "flooring"
  | "doors_windows"
  | "electrical"
  | "plumbing"
  | "paint";

export interface CostItem {
  key: CostHead;
  /** Rupees. */
  amount: number;
  /** Whole percent of the total; the items' percents add up to 100. */
  percent: number;
}

export interface Kharcha {
  /** Rupees, to the nearest thousand. */
  total: number;
  /** The range a real job can land in, either side of the total. */
  low: number;
  high: number;
  builtUpSqft: number;
  storeys: number;
  ratePerSqft: number;
  items: CostItem[];
}

/** Percent of the cost under each head, by kind of work. Each list adds up to 100. */
const SHARES: Record<Scope, ReadonlyArray<readonly [CostHead, number]>> = {
  full: [
    ["cement", 16],
    ["steel", 18],
    ["sand", 11],
    ["bricks", 9],
    ["labour", 25],
    ["flooring", 7],
    ["doors_windows", 5],
    ["electrical", 3],
    ["plumbing", 3],
    ["paint", 3],
  ],
  structure: [
    ["cement", 22],
    ["steel", 26],
    ["sand", 15],
    ["bricks", 12],
    ["labour", 25],
  ],
  finishing: [
    ["flooring", 24],
    ["doors_windows", 16],
    ["electrical", 14],
    ["plumbing", 13],
    ["paint", 13],
    ["labour", 20],
  ],
};

/** A total is quoted to this, and a real job can differ by this much either way. */
const ROUND_TO_RUPEES = 1000;
const RANGE_SHARE = 0.1;

function roundTo(value: number, step: number): number {
  return Math.round(value / step) * step;
}

/**
 * The cost of building [inputs] at [rates]. [plannedSqft] is the plan's built-up area on all floors
 * (rooms, passages, stairs, balconies, porch, parking; no open ground) when the plot has a plan;
 * without one the whole plot is counted on every floor.
 */
export function costOf(inputs: HouseInputs, rates: RateCard, plannedSqft?: number): Kharcha {
  const storeys = inputs.upperFloors + 1;
  const builtUpSqft = plannedSqft !== undefined && plannedSqft > 0
    ? Math.round(plannedSqft)
    : inputs.widthFt * inputs.lengthFt * storeys;
  const ratePerSqft = rates[inputs.quality][inputs.scope];
  const total = roundTo(builtUpSqft * ratePerSqft, ROUND_TO_RUPEES);

  const shares = SHARES[inputs.scope];
  const items: CostItem[] = shares.map(([key, percent]) => ({
    key,
    amount: Math.round((total * percent) / 100),
    percent,
  }));
  // Rounding each head can leave a rupee or two over: the largest head takes it, so the list
  // adds up to the total exactly.
  const largest = items.reduce((best, item) => (item.amount > best.amount ? item : best), items[0]);
  largest.amount += total - items.reduce((sum, item) => sum + item.amount, 0);

  return {
    total,
    low: roundTo(total * (1 - RANGE_SHARE), ROUND_TO_RUPEES),
    high: roundTo(total * (1 + RANGE_SHARE), ROUND_TO_RUPEES),
    builtUpSqft,
    storeys,
    ratePerSqft,
    items,
  };
}

/**
 * The rate card from the rows of house_rates. Throws unless every quality has a rate above zero
 * for every kind of work: a cost worked out from a half-filled card would be a wrong figure that
 * looks like a right one.
 */
export function parseRates(rows: unknown): RateCard {
  const card: Partial<Record<Quality, Partial<Record<Scope, number>>>> = {};
  for (const row of Array.isArray(rows) ? rows : []) {
    const { quality, scope, rate_per_sqft: rate } = (row ?? {}) as Record<string, unknown>;
    if (!QUALITIES.includes(quality as Quality) || !SCOPES.includes(scope as Scope)) continue;
    const value = typeof rate === "string" ? Number(rate) : rate;
    if (typeof value !== "number" || !Number.isFinite(value) || value <= 0) continue;
    (card[quality as Quality] ??= {})[scope as Scope] = value;
  }
  for (const quality of QUALITIES) {
    for (const scope of SCOPES) {
      if (card[quality]?.[scope] === undefined) {
        throw new Error(`The rate card has no usable rate for ${quality} / ${scope}`);
      }
    }
  }
  return card as RateCard;
}
