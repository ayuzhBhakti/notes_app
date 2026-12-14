// The call to Claude behind house_ai.ts: a prompt in, a room list out, in a fixed JSON shape.
//
// The only file that imports the Anthropic SDK. The key is the private app_config row
// anthropic_api_key, read by the caller with the service role; it never reaches the app, a log or
// git. A failure here is never the user's problem: house_ai.ts falls back to the rules.

import Anthropic from "npm:@anthropic-ai/sdk@1.20.0";
import { zodOutputFormat } from "npm:@anthropic-ai/sdk@1.20.0/helpers/zod";
import { z } from "npm:zod@4.6.7";
import { AI_ROOM_TYPES, type AskAi, UnusableAnswer } from "./house_ai.ts";
import { type RoomType, ZONES } from "./house_types.ts";

/** Used when the row house_ai_model is empty. The owner can name another model there. */
export const DEFAULT_HOUSE_AI_MODEL = "claude-opus-5-5";

/** The whole request must fit inside the edge function's own time, with room to store the plan. */
const TIMEOUT_MS = 45_000;
/** One retry, by the SDK, for an overloaded or dropped call; more would outlast the user's patience. */
const MAX_RETRIES = 1;
/** Far above the few hundred tokens a room list takes: a ceiling, so an answer is never cut short. */
const MAX_TOKENS = 16_000;

// The shape the API holds the answer to. Bounds (2 to 12 rooms, weights 10 to 400) are not here:
// house_ai.ts applies them, because it has to for any answer anyway.
const RoomListSchema = z.object({
  floors: z.array(z.object({
    level: z.number(),
    rooms: z.array(z.object({
      type: z.enum(AI_ROOM_TYPES as [RoomType, ...RoomType[]]),
      name: z.string(),
      zone: z.enum(ZONES),
      weight: z.number(),
    })),
  })),
});

/** A short name for what went wrong, for the log. Never the error's text, which can quote the prompt. */
function failureCode(error: unknown): string {
  if (error instanceof Anthropic.AuthenticationError) return "auth";
  if (error instanceof Anthropic.PermissionDeniedError) return "permission";
  if (error instanceof Anthropic.NotFoundError) return "model_not_found";
  if (error instanceof Anthropic.RateLimitError) return "rate_limit";
  if (error instanceof Anthropic.BadRequestError) return "bad_request";
  if (error instanceof Anthropic.APIConnectionError) return "connection";
  if (error instanceof Anthropic.APIError) {
    const status = (error as { status?: unknown }).status;
    return typeof status === "number" ? `api_${status}` : "api_error";
  }
  return "error";
}

/**
 * An [AskAi] that asks Claude. [onFailure] is told why a call failed, as a short code; the call
 * then throws, and house_ai.ts uses the rules.
 *
 * No server-side refusal fallback is asked for: a refused or failed call already falls back to
 * the rule-based plan, which is a better answer here than a second model's.
 */
export function claudeAsk(apiKey: string, model: string, onFailure: (code: string) => void): AskAi {
  const client = new Anthropic({ apiKey, timeout: TIMEOUT_MS, maxRetries: MAX_RETRIES });
  return async ({ system, user }) => {
    try {
      const response = await client.messages.parse({
        model,
        max_tokens: MAX_TOKENS,
        system,
        messages: [{ role: "user", content: user }],
        output_config: {
          // Turning a sentence into a room list needs little thinking; low keeps it quick and cheap.
          effort: "low",
          format: zodOutputFormat(RoomListSchema),
        },
      });
      // A refusal or a cut-off answer comes back as a normal reply with nothing parsed: the call
      // was made and charged, so it is an answer that cannot be used, not an outage.
      if (response.stop_reason === "refusal") throw new UnusableAnswer("refusal");
      if (response.parsed_output === null || response.parsed_output === undefined) {
        throw new UnusableAnswer(`unparsed_${response.stop_reason ?? "unknown"}`);
      }
      return response.parsed_output;
    } catch (error) {
      onFailure(error instanceof UnusableAnswer ? error.message : failureCode(error));
      throw error;
    }
  };
}
