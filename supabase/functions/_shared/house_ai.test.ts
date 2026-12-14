// deno test supabase/functions/_shared/house_ai.test.ts
//
// Choosing the rooms of a house. The AI is asked only when the owner wrote something, its answer
// is tidied and checked before it is used, and whatever goes wrong the owner still gets a plan,
// from the rules.

import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { type AskAi, buildPrompt, chooseProgram, normalizeProgram, UnusableAnswer } from "./house_ai.ts";
import { defaultProgram } from "./house_program.ts";
import { layoutHouse } from "./house_layout.ts";
import type { HouseInputs } from "./house_types.ts";

function inputs(overrides: Partial<HouseInputs> = {}): HouseInputs {
  return {
    pincode: "560058",
    widthFt: 30,
    lengthFt: 40,
    upperFloors: 0,
    quality: "standard",
    scope: "full",
    notes: "",
    ...overrides,
  };
}

const room = (type: string, zone = "middle", weight = 120, name = "") => ({ type, zone, weight, name });

/** What a well-behaved model sends back for a single-storey house. */
const goodAnswer = {
  floors: [{
    level: 0,
    rooms: [room("parking", "front", 130), room("living", "front", 190), room("kitchen"), room("bedroom", "back", 140), room("toilet", "back", 34)],
  }],
};

// ---------------------------------------------------------------- tidying the answer

Deno.test("normalizeProgram: a good answer is taken as it is", () => {
  const program = normalizeProgram(goodAnswer, inputs());
  assertEquals(program?.length, 1);
  assertEquals(program?.[0].rooms.map((r) => r.type), ["parking", "living", "kitchen", "bedroom", "toilet"]);
  assertEquals(program?.[0].rooms[0], { type: "parking", zone: "front", weight: 130 });
});

Deno.test("normalizeProgram: rooms the packer cannot use are dropped, the rest kept", () => {
  const program = normalizeProgram({
    floors: [{
      level: 0,
      rooms: [
        room("living", "front", 190),
        room("swimming_pool"), // not a type
        room("kitchen", "upstairs"), // not a zone
        room("stairs"), // the packer's own
        { type: "bedroom", zone: "back", weight: "big" }, // not a number
        room("other"), // "other" with no name says nothing
        room("bedroom", "back", 140),
      ],
    }],
  }, inputs());
  assertEquals(program?.[0].rooms.map((r) => r.type), ["living", "bedroom"]);
});

Deno.test("normalizeProgram: weights are kept within bounds, names short and clean", () => {
  const program = normalizeProgram({
    floors: [{
      level: 0,
      rooms: [
        room("living", "front", 99999),
        room("toilet", "back", -4),
        room("other", "front", 120, "  Kirana\n dukaan with a very long name indeed  "),
        room("bedroom", "back", 140, "Guest room"),
      ],
    }],
  }, inputs());
  const rooms = program![0].rooms;
  assertEquals(rooms[0].weight, 400);
  assertEquals(rooms[1].weight, 10);
  assertEquals(rooms[2].name, "Kirana dukaan with a ver");
  // Nothing that hides or reorders the text of a label.
  const hidden = normalizeProgram({
    floors: [{ level: 0, rooms: [room("other", "front", 120, "Du\u202ekaan\u200b"), room("living")] }],
  }, inputs());
  assertEquals(hidden![0].rooms[0].name, "Dukaan");
  assertEquals(rooms[2].name!.length, 24);
  // A name is for a room the types do not cover; a bedroom is a bedroom.
  assertEquals(rooms[3].name, undefined);
});

Deno.test("normalizeProgram: an answer that cannot be drawn is refused whole", () => {
  const house = inputs({ upperFloors: 1 });
  const floor = (level: number, count: number) => ({ level, rooms: Array.from({ length: count }, () => room("bedroom")) });
  assertEquals(normalizeProgram(null, house), null);
  assertEquals(normalizeProgram({}, house), null);
  assertEquals(normalizeProgram({ floors: "two" }, house), null);
  // A floor is missing.
  assertEquals(normalizeProgram({ floors: [floor(0, 3)] }, house), null);
  // A floor has too few rooms left to draw.
  assertEquals(normalizeProgram({ floors: [floor(0, 3), floor(1, 1)] }, house), null);
  assert(normalizeProgram({ floors: [floor(0, 3), floor(1, 2)] }, house) !== null);
});

Deno.test("normalizeProgram: only the floors of this house, in order, and never too many rooms", () => {
  const house = inputs({ upperFloors: 1 });
  const floor = (level: number, count: number) => ({ level, rooms: Array.from({ length: count }, () => room("bedroom")) });
  const program = normalizeProgram({ floors: [floor(3, 4), floor(1, 30), floor(0, 3), floor(0, 9)] }, house);
  assertEquals(program?.map((f) => f.level), [0, 1]);
  // The first answer for a floor counts; a floor is capped at twelve rooms.
  assertEquals(program?.[0].rooms.length, 3);
  assertEquals(program?.[1].rooms.length, 12);
});

Deno.test("normalizeProgram: whatever survives, the packer can draw it", () => {
  const program = normalizeProgram(goodAnswer, inputs());
  const naksha = layoutHouse(inputs(), program!);
  assertEquals(naksha.floors[0].rooms.length, 5);
});

// ---------------------------------------------------------------- when the AI is asked

Deno.test("chooseProgram: a plain form is never sent to the AI", async () => {
  let asked = 0;
  const ask: AskAi = () => {
    asked++;
    return Promise.resolve(goodAnswer);
  };
  const choice = await chooseProgram(ask, { inputs: inputs() });
  assertEquals(asked, 0);
  assertEquals(choice.source, "rules");
  assertEquals(choice.program, defaultProgram(inputs()));
});

Deno.test("chooseProgram: the owner's wishes go to the AI and its rooms are used", async () => {
  let asked = 0;
  const ask: AskAi = () => {
    asked++;
    return Promise.resolve(goodAnswer);
  };
  const choice = await chooseProgram(ask, { inputs: inputs({ notes: "One bedroom only, parking in front" }) });
  assertEquals(asked, 1);
  assertEquals(choice.source, "ai");
  assertEquals(choice.program[0].rooms.map((r) => r.type), ["parking", "living", "kitchen", "bedroom", "toilet"]);
});

Deno.test("chooseProgram: with no AI set up, the rules answer and say so", async () => {
  const choice = await chooseProgram(null, { inputs: inputs({ notes: "3 bedrooms" }) });
  assertEquals(choice.source, "rules");
  assertEquals(choice.program, defaultProgram(inputs()));
});

Deno.test("chooseProgram: an AI that fails or talks nonsense still leaves the owner with a plan", async () => {
  const house = inputs({ notes: "3 bedrooms" });
  const failing: AskAi = () => Promise.reject(new Error("overloaded"));
  const nonsense: AskAi = () => Promise.resolve({ floors: [] });
  for (const ask of [failing, nonsense]) {
    const choice = await chooseProgram(ask, { inputs: house });
    assertEquals(choice.source, "rules");
    assertEquals(choice.program, defaultProgram(house));
  }
});

// Told apart because they are paid for differently: an answer that arrived was a call made and
// charged, whether or not it could be used; no answer at all is an outage.
Deno.test("chooseProgram: says whether the AI answered, and whether the answer could be used", async () => {
  const house = inputs({ notes: "3 bedrooms" });
  const outcome = async (ask: AskAi | null, request = { inputs: house }) => (await chooseProgram(ask, request)).ai;
  assertEquals(await outcome(null), "not_asked");
  assertEquals(await outcome(() => Promise.resolve(goodAnswer), { inputs: inputs() }), "not_asked");
  assertEquals(await outcome(() => Promise.resolve(goodAnswer)), "used");
  assertEquals(await outcome(() => Promise.resolve({ floors: [] })), "unusable");
  assertEquals(await outcome(() => Promise.reject(new UnusableAnswer("refusal"))), "unusable");
  assertEquals(await outcome(() => Promise.reject(new Error("timeout"))), "no_answer");
});

Deno.test("chooseProgram: a change request is asked about even when the form had no notes", async () => {
  let prompt = { system: "", user: "" };
  const ask: AskAi = (sent) => {
    prompt = sent;
    return Promise.resolve(goodAnswer);
  };
  const previous = defaultProgram(inputs());
  const choice = await chooseProgram(ask, { inputs: inputs(), previous, changes: "Make the kitchen bigger" });
  assertEquals(choice.source, "ai");
  assert(prompt.user.includes("Make the kitchen bigger"));
});

// ---------------------------------------------------------------- what the AI is told

Deno.test("buildPrompt: the plot, the standard rooms and the owner's own words", () => {
  const house = inputs({ widthFt: 20, lengthFt: 60, upperFloors: 2, notes: "Pooja ghar darwaze ke paas" });
  const { system, user } = buildPrompt({ inputs: house });
  assert(user.includes("20 ft"));
  assert(user.includes("60 ft"));
  assert(user.includes("ground floor and 2 floors above"));
  assert(user.includes("Pooja ghar darwaze ke paas"));
  assert(user.includes('"master_bedroom"'), "the standard room list is shown");
  // The model picks rooms; it is told the walls are not its job.
  assert(system.includes("never give sizes"));
  assert(system.includes("stairs"));
  // Nothing that identifies the user goes to the model.
  assertEquals(user.includes("560058"), false);
});

Deno.test("buildPrompt: a change request shows the rooms being changed", () => {
  const previous = [{ level: 0, rooms: [{ type: "shop" as const, zone: "front" as const, weight: 150 }, { type: "living" as const, zone: "back" as const, weight: 200 }] }];
  const { user } = buildPrompt({ inputs: inputs(), previous, changes: "Dukaan hata do" });
  assert(user.includes('"shop"'));
  assert(user.includes("Dukaan hata do"));
});

Deno.test("buildPrompt: the same request is the same prompt, word for word", () => {
  const request = { inputs: inputs({ notes: "3 bedrooms" }) };
  assertEquals(buildPrompt(request), buildPrompt(request));
});
