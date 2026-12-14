// The call to the model behind house_ai.ts: a prompt in, a room list out, in a fixed JSON shape.
//
// Through OpenRouter, like CashAlert's parse-udhaar-command (owner's decision, 2026-12-15). The key
// is the private app_config row openrouter_api_key, read by the caller with the service role; it
// never reaches the app, a log or git. A failure here is never the user's problem: house_ai.ts
// falls back to the rules.

import { AI_ROOM_TYPES, type AskAi, UnusableAnswer } from "./house_ai.ts";
import { ZONES } from "./house_types.ts";

const OPENROUTER_URL = "https://openrouter.ai/api/v1/chat/completions";

/** Used when the row openrouter_model is empty. Any OpenRouter model with structured outputs works. */
export const DEFAULT_HOUSE_AI_MODEL = "google/gemini-2.5-flash";

/** The whole request must fit inside the edge function's own time, with room to store the plan. */
const TIMEOUT_MS = 45_000;
/** Above what the longest room list takes: a ceiling, so an answer is not cut short. */
const MAX_TOKENS = 8_000;

// The shape the model is held to. Bounds (2 to 12 rooms, weights 10 to 400) are not here:
// house_ai.ts applies them, because it has to for any answer anyway.
const ROOM_LIST_SCHEMA = {
  type: "object",
  properties: {
    floors: {
      type: "array",
      items: {
        type: "object",
        properties: {
          level: { type: "integer" },
          rooms: {
            type: "array",
            items: {
              type: "object",
              properties: {
                type: { type: "string", enum: AI_ROOM_TYPES },
                name: { type: "string" },
                zone: { type: "string", enum: ZONES },
                weight: { type: "number" },
              },
              required: ["type", "name", "zone", "weight"],
              additionalProperties: false,
            },
          },
        },
        required: ["level", "rooms"],
        additionalProperties: false,
      },
    },
  },
  required: ["floors"],
  additionalProperties: false,
};

/** No answer came. Its message is a short code of ours, never the provider's text, which can quote the prompt. */
class NoAnswer extends Error {}

interface Completion {
  error?: unknown;
  choices?: { error?: unknown; finish_reason?: unknown; message?: { content?: unknown } }[];
}

/** The JSON inside a completion. Throws [UnusableAnswer] for an answer that was made but is no use. */
function readAnswer(completion: Completion | null): unknown {
  const choice = completion?.choices?.[0];
  // OpenRouter can report a provider's failure inside a 200.
  if (!choice || completion?.error || choice.error || choice.finish_reason === "error") {
    throw new NoAnswer("provider_error");
  }
  if (choice.finish_reason === "content_filter") throw new UnusableAnswer("refusal");
  if (choice.finish_reason === "length") throw new UnusableAnswer("cut_off");
  const content = choice.message?.content;
  if (typeof content !== "string" || !content.trim()) throw new UnusableAnswer("empty");
  try {
    return JSON.parse(content);
  } catch {
    throw new UnusableAnswer("bad_json");
  }
}

function parseCompletion(text: string): Completion | null {
  try {
    return JSON.parse(text);
  } catch {
    throw new NoAnswer("bad_reply");
  }
}

function failureCode(error: unknown): string {
  if (error instanceof UnusableAnswer || error instanceof NoAnswer) return error.message;
  return (error as { name?: unknown } | null)?.name === "TimeoutError" ? "timeout" : "connection";
}

/**
 * An [AskAi] that asks [model] through OpenRouter. [onFailure] is told why a call failed, as a
 * short code; the call then throws, and house_ai.ts uses the rules.
 */
export function openRouterAsk(
  apiKey: string,
  model: string,
  onFailure: (code: string) => void,
  fetcher: typeof fetch = fetch,
): AskAi {
  return async ({ system, user }) => {
    try {
      const response = await fetcher(OPENROUTER_URL, {
        method: "POST",
        signal: AbortSignal.timeout(TIMEOUT_MS),
        headers: {
          "Authorization": `Bearer ${apiKey}`,
          "Content-Type": "application/json",
          "X-Title": "Ghar AI",
        },
        body: JSON.stringify({
          model,
          temperature: 0,
          max_tokens: MAX_TOKENS,
          messages: [{ role: "system", content: system }, { role: "user", content: user }],
          response_format: {
            type: "json_schema",
            json_schema: { name: "house_rooms", strict: true, schema: ROOM_LIST_SCHEMA },
          },
        }),
      });
      if (!response.ok) {
        await response.body?.cancel();
        throw new NoAnswer(`http_${response.status}`);
      }
      return readAnswer(parseCompletion(await response.text()));
    } catch (error) {
      onFailure(failureCode(error));
      throw error;
    }
  };
}
