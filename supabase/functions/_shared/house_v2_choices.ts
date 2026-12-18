// What a user may choose for a v2 house plan (house_plan_v2.ts), in place of typed wishes: every
// choice is optional, and a missing one gets a default from the plot. Checked on the server
// whatever the app checked (validateChoices), the same way house_inputs.ts checks the form.

import type { HouseInputs } from "./house_types.ts";

export const TOILET_CHOICES = ["common", "one_attached", "all_attached"] as const;
export type ToiletChoice = (typeof TOILET_CHOICES)[number];

export const PARKING_CHOICES = ["none", "bike", "car1", "car2"] as const;
export type ParkingChoice = (typeof PARKING_CHOICES)[number];

/** The side the road is on. */
export const FACINGS = ["N", "E", "S", "W"] as const;
export type Facing = (typeof FACINGS)[number];

export const MIN_BEDROOMS = 1;
export const MAX_BEDROOMS = 5;
/** "Another design" goes round; a bigger number is no different, but keep it a small one. */
export const MAX_VARIANT = 999;

export interface PlanChoices {
  /** In the whole house. */
  bedrooms?: number;
  toilets?: ToiletChoice;
  pooja?: boolean;
  /** On the floors above the ground. */
  balcony?: boolean;
  study?: boolean;
  /** A shop on the ground floor, at the front. */
  shop?: boolean;
  parking?: ParkingChoice;
  facing?: Facing;
  vastu?: boolean;
  /** 0 is the best plan for the choices; 1, 2, ... the next ones ("another design"). */
  variant?: number;
}

export type ResolvedChoices = Required<PlanChoices>;

/** Square feet of buildable floor, over all floors, a bedroom takes with its share of the rest. */
// 500, not 450: the default must be a count the plot can hold (20 x 40 G+1 is sold as 2 bedrooms).
const SQFT_PER_BEDROOM = 500;
/** Share of a plot a house usually covers, after setbacks. */
const BUILT_SHARE = 0.75;
/** From this plot area a car is assumed, below it no parking. */
const CAR_PARKING_SQFT = 800;
/** From this plot area two cars are assumed (a villa plot). */
const TWO_CAR_PARKING_SQFT = 3000;
/** From this plot area a bedroom of its own gets the attached toilet by default. */
const ATTACHED_DEFAULT_BEDROOMS = 2;

export function defaultBedrooms(inputs: HouseInputs): number {
  const floorArea = inputs.widthFt * inputs.lengthFt * BUILT_SHARE * (inputs.upperFloors + 1);
  return Math.min(MAX_BEDROOMS, Math.max(MIN_BEDROOMS, Math.round(floorArea / SQFT_PER_BEDROOM)));
}

/** [choices] with a default for each one left out. */
export function resolveChoices(inputs: HouseInputs, choices: PlanChoices = {}): ResolvedChoices {
  const bedrooms = choices.bedrooms ?? defaultBedrooms(inputs);
  const area = inputs.widthFt * inputs.lengthFt;
  return {
    bedrooms,
    toilets: choices.toilets ?? (bedrooms >= ATTACHED_DEFAULT_BEDROOMS ? "one_attached" : "common"),
    pooja: choices.pooja ?? true,
    balcony: choices.balcony ?? inputs.upperFloors > 0,
    // A villa plot gets a study by default: the bigger house has room for one.
    study: choices.study ?? area >= TWO_CAR_PARKING_SQFT,
    shop: choices.shop ?? false,
    parking: choices.parking ?? (area >= TWO_CAR_PARKING_SQFT ? "car2" : area >= CAR_PARKING_SQFT ? "car1" : "none"),
    // East is the facing most asked for; the app asks, so this is only for old requests.
    facing: choices.facing ?? "E",
    vastu: choices.vastu ?? true,
    variant: choices.variant ?? 0,
  };
}

/** The request's own names for the choices, so the app can mark the one that is wrong. */
export type ChoiceField = keyof PlanChoices;

export type ChoicesResult = { ok: true; choices: PlanChoices } | { ok: false; field: ChoiceField | null };

function wholeIn(value: unknown, min: number, max: number): number | null {
  return typeof value === "number" && Number.isInteger(value) && value >= min && value <= max ? value : null;
}

/**
 * The choices of a request, each checked: a missing one stays missing (it gets its default), a
 * wrong one is refused by name. Unknown keys are ignored.
 */
export function validateChoices(raw: unknown): ChoicesResult {
  if (raw === undefined || raw === null) return { ok: true, choices: {} };
  if (typeof raw !== "object" || Array.isArray(raw)) return { ok: false, field: null };
  const body = raw as Record<string, unknown>;
  const choices: PlanChoices = {};

  if (body.bedrooms !== undefined) {
    const bedrooms = wholeIn(body.bedrooms, MIN_BEDROOMS, MAX_BEDROOMS);
    if (bedrooms === null) return { ok: false, field: "bedrooms" };
    choices.bedrooms = bedrooms;
  }
  if (body.variant !== undefined) {
    const variant = wholeIn(body.variant, 0, MAX_VARIANT);
    if (variant === null) return { ok: false, field: "variant" };
    choices.variant = variant;
  }
  if (body.toilets !== undefined) {
    if (!TOILET_CHOICES.includes(body.toilets as ToiletChoice)) return { ok: false, field: "toilets" };
    choices.toilets = body.toilets as ToiletChoice;
  }
  if (body.parking !== undefined) {
    if (!PARKING_CHOICES.includes(body.parking as ParkingChoice)) return { ok: false, field: "parking" };
    choices.parking = body.parking as ParkingChoice;
  }
  if (body.facing !== undefined) {
    if (!FACINGS.includes(body.facing as Facing)) return { ok: false, field: "facing" };
    choices.facing = body.facing as Facing;
  }
  for (const flag of ["pooja", "balcony", "study", "shop", "vastu"] as const) {
    if (body[flag] === undefined) continue;
    if (typeof body[flag] !== "boolean") return { ok: false, field: flag };
    choices[flag] = body[flag] as boolean;
  }
  return { ok: true, choices };
}
