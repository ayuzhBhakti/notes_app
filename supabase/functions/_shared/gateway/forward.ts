// Hands a Cashfree checkout or verify on to the existing function, unchanged. Ported from CashAlert.
//
// create-subscription and verify-subscription serve apps that know both gateways. For a Cashfree
// user they pass the request, with the user's own token, to create-cashfree-subscription or
// verify-cashfree-subscription, so the Cashfree path stays exactly the one live today. The answer
// comes back as it was, plus gateway: "cashfree".

export const FORWARD_TIMEOUT_MS = 25_000;

export async function forwardToFunction(
  functionName: string,
  authHeader: string,
  body: unknown,
  timeoutMs = FORWARD_TIMEOUT_MS,
): Promise<{ status: number; body: Record<string, unknown> }> {
  try {
    const response = await fetch(`${Deno.env.get("SUPABASE_URL") ?? ""}/functions/v1/${functionName}`, {
      method: "POST",
      headers: {
        Authorization: authHeader,
        apikey: Deno.env.get("SUPABASE_ANON_KEY") ?? "",
        "Content-Type": "application/json",
      },
      body: JSON.stringify(body ?? {}),
      signal: AbortSignal.timeout(timeoutMs),
    });
    const text = await response.text();
    let parsed: unknown = null;
    try {
      parsed = JSON.parse(text);
    } catch {
      parsed = null;
    }
    const answer = parsed && typeof parsed === "object" && !Array.isArray(parsed)
      ? parsed as Record<string, unknown>
      : { error: text.slice(0, 300) };
    return { status: response.status, body: { ...answer, gateway: "cashfree" } };
  } catch (error) {
    return {
      status: 502,
      body: { error: `${functionName} did not answer: ${(error as Error).message}`.slice(0, 300), gateway: "cashfree" },
    };
  }
}
