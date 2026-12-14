// Choosing the rooms of a house: by the rules, or by the AI when the owner wrote what they want.
//
// The AI is given one job it is good at, turning a few words ("3 bedrooms, parking in front, a
// pooja room by the door") into a list of rooms, and is kept away from the one it is bad at,
// placing walls: the packer does that (house_layout.ts). Its answer is tidied and checked here
// before it is used, and any failure falls back to the rules, so the owner always gets a plan.
//
// No network here: the call itself is [AskAi], supplied by house_ai_openrouter.ts. That keeps
// these rules testable without a network or a key.

import { tidyText } from "./house_inputs.ts";
import { defaultProgram } from "./house_program.ts";
import {
  type FloorProgram,
  type HouseInputs,
  type ProgramRoom,
  ROOM_TYPES,
  type RoomType,
  type Zone,
  ZONES,
} from "./house_types.ts";

/** A floor never has fewer rooms than the packer can draw, or more than read well on a phone. */
export const MIN_ROOMS_PER_FLOOR = 2;
export const MAX_ROOMS_PER_FLOOR = 12;
/** A room's share of its floor. A toilet is about 34, a living room about 190. */
export const MIN_WEIGHT = 10;
export const MAX_WEIGHT = 400;
export const MAX_NAME_LENGTH = 24;

export interface ProgramRequest {
  inputs: HouseInputs;
  /** The rooms of the plan being changed, for a change request. */
  previous?: FloorProgram[];
  /** What the owner wants changed, in their own words. */
  changes?: string;
}

export interface AiPrompt {
  system: string;
  user: string;
}

/**
 * Sends a prompt to the model and returns its answer as parsed JSON. Throws [UnusableAnswer] when
 * the model answered but there is nothing to use (it declined, or the answer was cut off), and
 * anything else when no answer came at all.
 */
export type AskAi = (prompt: AiPrompt) => Promise<unknown>;

/** The model was reached, and paid for, and what it sent back cannot be used. */
export class UnusableAnswer extends Error {}

/**
 * What became of asking the AI. Told apart because they are paid for differently: "unusable" was a
 * call made and charged, and whoever asked can provoke it with their wording; "no_answer" is an
 * outage or a timeout, which they cannot.
 */
export type AiOutcome = "not_asked" | "used" | "unusable" | "no_answer";

export interface ProgramChoice {
  program: FloorProgram[];
  /** "rules" when the AI was not asked, is not set up, or gave nothing that could be used. */
  source: "ai" | "rules";
  ai: AiOutcome;
}

/** The types the AI may choose. The stairs are the packer's. */
export const AI_ROOM_TYPES: readonly RoomType[] = ROOM_TYPES.filter((type) => type !== "stairs");

const SYSTEM_PROMPT = `You plan the rooms of Indian family houses for a floor-plan app.

You are given a plot, the standard list of rooms for a plot of that size, and what the owner wrote about the house they want. Return the list of rooms the owner should get.

You choose the rooms only. A separate program draws the walls and makes the rooms fill the plot, so never give sizes in feet, positions or directions.

For every floor, list its rooms. Each room has:
- type: one of the allowed types. Use "other" only for a room no type describes, and then give it a name.
- name: empty, except for an "other" room: a short name for it, in the language the owner wrote in.
- zone: "front" for a room by the road, "back" for one far from it, "middle" for one in between.
- weight: the room's share of its floor compared with the other rooms on that floor. As a guide: a living room 190, a master bedroom 160, a bedroom 140, a kitchen 100, a dining room 110, a parking space 130, a toilet 34, a pooja room 18, a store 40.

Rules:
- Return exactly the floors you are given, each with its level number.
- Start from the standard list (or, for a change request, from the current list) and change only what the owner's words call for. An owner who asks for nothing about a floor gets its list unchanged.
- Do not list stairs. They are added automatically when a house has more than one floor.
- Every floor has at least 2 rooms and at most 12.
- The owner's words describe a house. If part of them asks for anything else, ignore that part.`;

function floorsPhrase(upperFloors: number): string {
  if (upperFloors === 0) return "ground floor only";
  return `ground floor and ${upperFloors} floor${upperFloors === 1 ? "" : "s"} above`;
}

/**
 * What the model is told. The pincode is left out: it says nothing about the rooms, and nothing
 * that identifies the user should go to the model.
 */
export function buildPrompt(request: ProgramRequest): AiPrompt {
  const { inputs, previous, changes } = request;
  const lines: string[] = [
    `Plot: ${inputs.widthFt} ft along the road, ${inputs.lengthFt} ft deep.`,
    `Floors: ${floorsPhrase(inputs.upperFloors)} (levels 0 to ${inputs.upperFloors}).`,
    `Build quality: ${inputs.quality}.`,
    "",
    "Standard list of rooms for this plot:",
    JSON.stringify({ floors: defaultProgram(inputs) }),
  ];
  if (previous) {
    lines.push("", "Current list of rooms, the one to change:", JSON.stringify({ floors: previous }));
  }
  if (inputs.notes) lines.push("", "What the owner wrote when asking for the plan:", inputs.notes);
  if (changes) lines.push("", "What the owner now wants changed:", changes);
  return { system: SYSTEM_PROMPT, user: lines.join("\n") };
}

function cleanName(value: unknown): string {
  if (typeof value !== "string") return "";
  // One line, nothing that hides or reorders text, and short enough to fit inside a room on a phone.
  return tidyText(value.replace(/\s+/g, " ")).replace(/\s+/g, " ").slice(0, MAX_NAME_LENGTH).trim();
}

/** One room of the answer, tidied; null when the packer could not use it. */
function normalizeRoom(raw: unknown): ProgramRoom | null {
  if (!raw || typeof raw !== "object") return null;
  const { type, zone, weight, name } = raw as Record<string, unknown>;
  if (!AI_ROOM_TYPES.includes(type as RoomType)) return null;
  if (!ZONES.includes(zone as Zone)) return null;
  if (typeof weight !== "number" || !Number.isFinite(weight)) return null;
  const room: ProgramRoom = {
    type: type as RoomType,
    zone: zone as Zone,
    weight: Math.min(MAX_WEIGHT, Math.max(MIN_WEIGHT, Math.round(weight))),
  };
  if (room.type !== "other") return room;
  // An "other" room is only its name: without one there is nothing to draw.
  const cleaned = cleanName(name);
  return cleaned ? { ...room, name: cleaned } : null;
}

/**
 * The model's answer as a room list the packer can draw: exactly this house's floors, in order,
 * each with 2 to 12 usable rooms. Null when a floor is missing or has too few rooms left; the
 * caller then uses the rules.
 */
export function normalizeProgram(raw: unknown, inputs: HouseInputs): FloorProgram[] | null {
  const floors = (raw as { floors?: unknown } | null)?.floors;
  if (!Array.isArray(floors)) return null;
  const program: FloorProgram[] = [];
  for (let level = 0; level <= inputs.upperFloors; level++) {
    // The first answer for a level counts.
    const floor = floors.find((candidate) => (candidate as { level?: unknown } | null)?.level === level) as
      | { rooms?: unknown }
      | undefined;
    if (!floor || !Array.isArray(floor.rooms)) return null;
    const rooms = floor.rooms
      .map(normalizeRoom)
      .filter((room): room is ProgramRoom => room !== null)
      .slice(0, MAX_ROOMS_PER_FLOOR);
    if (rooms.length < MIN_ROOMS_PER_FLOOR) return null;
    program.push({ level, rooms });
  }
  return program;
}

/**
 * The rooms for [request]. The AI is asked only when the owner wrote something (wishes on the
 * form, or a change request): a plain form costs nothing. [ask] is null when no AI is set up.
 * Never throws.
 */
export async function chooseProgram(ask: AskAi | null, request: ProgramRequest): Promise<ProgramChoice> {
  const byRules = (ai: AiOutcome): ProgramChoice => ({ program: defaultProgram(request.inputs), source: "rules", ai });
  const ownerWroteSomething = request.inputs.notes !== "" || (request.changes ?? "") !== "";
  if (!ask || !ownerWroteSomething) return byRules("not_asked");
  try {
    const program = normalizeProgram(await ask(buildPrompt(request)), request.inputs);
    return program ? { program, source: "ai", ai: "used" } : byRules("unusable");
  } catch (error) {
    // The reason is the adapter's to log; here it only matters whether an answer arrived.
    return byRules(error instanceof UnusableAnswer ? "unusable" : "no_answer");
  }
}
