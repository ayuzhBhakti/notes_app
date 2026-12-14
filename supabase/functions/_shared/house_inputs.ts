// What the house form may send. Checked on the server whatever the app checked: the values go
// into a prompt, a drawing and a cost, and are stored.

import { type HouseInputs, QUALITIES, type Quality, type Scope, SCOPES } from "./house_types.ts";

/** A plot side, in feet. Below 10 there is no room to draw; above 200 is not a house. */
export const MIN_SIDE_FT = 10;
export const MAX_SIDE_FT = 200;
export const MAX_UPPER_FLOORS = 3;
export const MAX_NOTES_LENGTH = 500;

/** The request's own names for the fields, so the app can mark the one that is wrong. */
export type HouseField =
  | "pincode"
  | "plot_width_ft"
  | "plot_length_ft"
  | "upper_floors"
  | "quality"
  | "scope"
  | "notes";

export type InputsResult =
  | { ok: true; inputs: HouseInputs }
  | { ok: false; field: HouseField | null };

const PINCODE = /^[1-9]\d{5}$/;
// Control characters have no business in a prompt, a stored note or a label. Nor do the characters
// that hide text or reverse its direction (zero-width space, direction marks, overrides and
// isolates, the byte-order mark): they can make a label read as something it is not. The zero-width
// joiner and non-joiner (U+200C, U+200D) stay: Hindi and other Indian scripts are written with them.
// deno-lint-ignore no-control-regex
const UNSAFE_CHARACTERS = /[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f\u200b\u200e\u200f\u202a-\u202e\u2066-\u2069\ufeff]/g;

/** What a user wrote, without the characters above and without space at the ends. */
export function tidyText(value: string): string {
  return value.replace(UNSAFE_CHARACTERS, "").trim();
}

/** A whole number from a number or a string of digits; null for anything else. */
function wholeNumber(value: unknown): number | null {
  if (typeof value === "number") return Number.isInteger(value) ? value : null;
  if (typeof value === "string" && /^\d{1,4}$/.test(value.trim())) return Number(value.trim());
  return null;
}

function side(value: unknown): number | null {
  const feet = wholeNumber(value);
  return feet !== null && feet >= MIN_SIDE_FT && feet <= MAX_SIDE_FT ? feet : null;
}

export function validateInputs(raw: unknown): InputsResult {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return { ok: false, field: null };
  const body = raw as Record<string, unknown>;

  const pincode = typeof body.pincode === "string" ? body.pincode.trim() : "";
  if (!PINCODE.test(pincode)) return { ok: false, field: "pincode" };

  const widthFt = side(body.plot_width_ft);
  if (widthFt === null) return { ok: false, field: "plot_width_ft" };
  const lengthFt = side(body.plot_length_ft);
  if (lengthFt === null) return { ok: false, field: "plot_length_ft" };

  const upperFloors = wholeNumber(body.upper_floors);
  if (upperFloors === null || upperFloors < 0 || upperFloors > MAX_UPPER_FLOORS) {
    return { ok: false, field: "upper_floors" };
  }

  if (!QUALITIES.includes(body.quality as Quality)) return { ok: false, field: "quality" };
  if (!SCOPES.includes(body.scope as Scope)) return { ok: false, field: "scope" };

  if (body.notes !== undefined && body.notes !== null && typeof body.notes !== "string") {
    return { ok: false, field: "notes" };
  }
  const notes = tidyText(typeof body.notes === "string" ? body.notes : "");
  if (notes.length > MAX_NOTES_LENGTH) return { ok: false, field: "notes" };

  return {
    ok: true,
    inputs: {
      pincode,
      widthFt,
      lengthFt,
      upperFloors,
      quality: body.quality as Quality,
      scope: body.scope as Scope,
      notes,
    },
  };
}
