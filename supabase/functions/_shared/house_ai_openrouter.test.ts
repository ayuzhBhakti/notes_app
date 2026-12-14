import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { UnusableAnswer } from "./house_ai.ts";
import { DEFAULT_HOUSE_AI_MODEL, openRouterAsk } from "./house_ai_openrouter.ts";

const PROMPT = { system: "SYSTEM", user: "USER" };
const ROOMS = { floors: [{ level: 0, rooms: [{ type: "living", name: "", zone: "front", weight: 190 }] }] };

function reply(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status });
}

const answer = (content: unknown, finish_reason = "stop") => reply({ choices: [{ message: { content }, finish_reason }] });

/** An ask whose network is [respond]; the codes it logged are in [codes]. */
function fake(respond: (url: string, init: RequestInit) => Response | Promise<Response>) {
  const codes: string[] = [];
  const fetcher = (async (url: string, init: RequestInit) => await respond(url, init)) as typeof fetch;
  return { ask: openRouterAsk("key-1", "model-1", (code) => codes.push(code), fetcher), codes };
}

Deno.test("sends the key, the model, the prompt and the answer's shape, and returns the parsed rooms", async () => {
  const sent: { url: string; init: RequestInit }[] = [];
  const { ask, codes } = fake((url, init) => {
    sent.push({ url, init });
    return answer(JSON.stringify(ROOMS));
  });
  assertEquals(await ask(PROMPT), ROOMS);
  assertEquals(codes, []);
  assertEquals(sent.length, 1);
  const { url, init } = sent[0];
  assertEquals(url, "https://openrouter.ai/api/v1/chat/completions");
  assertEquals(new Headers(init.headers).get("Authorization"), "Bearer key-1");
  const body = JSON.parse(String(init.body));
  assertEquals(body.model, "model-1");
  assertEquals(body.messages, [{ role: "system", content: "SYSTEM" }, { role: "user", content: "USER" }]);
  assertEquals(body.response_format.type, "json_schema");
  assertEquals(body.response_format.json_schema.strict, true);
});

Deno.test("the default model is CashAlert's", () => {
  assertEquals(DEFAULT_HOUSE_AI_MODEL, "google/gemini-2.5-flash");
});

// An answer that was made and charged: house_service.ts does not give the plan back.
const UNUSABLE: [string, () => Response, string][] = [
  ["text that is not JSON", () => answer("Sorry, no"), "bad_json"],
  ["no content", () => answer(null), "empty"],
  ["an answer cut short", () => answer('{"floors":[', "length"), "cut_off"],
  ["a filtered answer", () => answer("", "content_filter"), "refusal"],
];
for (const [name, respond, code] of UNUSABLE) {
  Deno.test(`${name} is an unusable answer`, async () => {
    const { ask, codes } = fake(respond);
    await assertRejects(() => ask(PROMPT), UnusableAnswer);
    assertEquals(codes, [code]);
  });
}

// No answer at all: not the user's doing, so the plan is given back.
const NO_ANSWER: [string, () => Response | Promise<Response>, string][] = [
  ["a wrong key", () => reply({ error: { message: "secret text" } }, 401), "http_401"],
  ["no credit", () => reply({}, 402), "http_402"],
  ["an error inside a 200", () => reply({ error: { code: 502, message: "secret text" } }), "provider_error"],
  ["an error inside the choice", () => answer("", "error"), "provider_error"],
  ["a reply that is not JSON", () => new Response("<html>"), "bad_reply"],
  ["a lost connection", () => Promise.reject(new TypeError("secret text")), "connection"],
  ["a timeout", () => Promise.reject(new DOMException("secret text", "TimeoutError")), "timeout"],
];
for (const [name, respond, code] of NO_ANSWER) {
  Deno.test(`${name} is no answer, logged by a code only`, async () => {
    const { ask, codes } = fake(respond);
    const error = await assertRejects(() => ask(PROMPT), Error);
    assertEquals(error instanceof UnusableAnswer, false);
    assertEquals(codes, [code]);
  });
}
