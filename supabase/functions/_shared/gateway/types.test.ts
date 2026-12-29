// Run with: deno test supabase/functions/_shared/gateway/

import { debitGatewayFor, type DebitGateway, gatewayOf } from "./types.ts";

function assertEquals(actual: unknown, expected: unknown, message = ""): void {
  if (actual !== expected) {
    throw new Error(`${message} expected ${JSON.stringify(expected)}, got ${JSON.stringify(actual)}`);
  }
}

Deno.test("the gateway comes from the mandate id: pp_ is PhonePe, anything else Cashfree", () => {
  assertEquals(gatewayOf("pp_111111111111_1764567890123"), "phonepe");
  assertEquals(gatewayOf("ev_111111111111_1764567890123"), "cashfree");
  assertEquals(gatewayOf("sub_old_format"), "cashfree");
  assertEquals(gatewayOf(""), "cashfree");
  assertEquals(gatewayOf("PP_upper"), "cashfree");
});

Deno.test("each mandate gets its own gateway; a gateway that is not set up throws", () => {
  const cashfree = { name: "cashfree" } as DebitGateway;
  assertEquals(debitGatewayFor("ev_1", { cashfree }), cashfree);
  let message = "";
  try {
    debitGatewayFor("pp_1", { cashfree });
  } catch (error) {
    message = (error as Error).message;
  }
  assertEquals(message, "the phonepe gateway is not set up");
});
