// Tests for the server-side Meta (Facebook) Conversions API Subscribe event.
// Run with: deno test --allow-net supabase/functions/_shared/meta_capi.test.ts

import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  isFirstMonthlyPayment,
  sendMetaSubscribeEvent,
  trackMetaSubscribe,
} from "./meta_capi.ts";

const baseInput = {
  accessToken: "tok",
  datasetId: "dataset_1",
  anonId: "anon-guid-1",
  amount: 149,
  currency: "INR",
  eventId: "pay_123",
  eventTime: 1761900000,
};

Deno.test("sendMetaSubscribeEvent posts the Subscribe event and reports success", async () => {
  const calls: Array<{ url: string; body: string }> = [];
  const fakeFetch = (url: string | URL | Request, init?: RequestInit) => {
    calls.push({ url: String(url), body: String(init?.body) });
    return Promise.resolve(
      new Response(JSON.stringify({ events_received: 1 }), { status: 200 }),
    );
  };

  const sent = await sendMetaSubscribeEvent(baseInput, fakeFetch);

  assertEquals(sent, true);
  assertEquals(calls.length, 1);
  assertEquals(
    calls[0].url,
    "https://graph.facebook.com/v21.0/dataset_1/events?access_token=tok",
  );
  const body = JSON.parse(calls[0].body);
  assertEquals(body.data[0].event_name, "Subscribe");
  assertEquals(body.data[0].event_id, "pay_123");
  assertEquals(body.data[0].action_source, "app");
  assertEquals(body.data[0].user_data, { anon_id: "anon-guid-1" });
  assertEquals(body.data[0].custom_data, { currency: "INR", value: "149.00" });
  assertEquals(body.data[0].app_data.advertiser_tracking_enabled, 0);
  assertEquals(body.data[0].app_data.application_tracking_enabled, 1);
  assertEquals(body.data[0].app_data.extinfo.length, 16);
  assertEquals(body.data[0].app_data.extinfo[0], "a2");
  // OS version (slot 4): Meta's validator refuses a blank one (error_subcode 2804043,
  // confirmed live 2026-11-02 against a real test event).
  assertEquals(body.data[0].app_data.extinfo[4], "13");
});

Deno.test("sendMetaSubscribeEvent never sends without an access token, dataset id or anon id", async () => {
  let calls = 0;
  const fakeFetch = () => {
    calls += 1;
    return Promise.resolve(new Response("{}", { status: 200 }));
  };

  assertEquals(
    await sendMetaSubscribeEvent({ ...baseInput, accessToken: "" }, fakeFetch),
    false,
  );
  assertEquals(
    await sendMetaSubscribeEvent({ ...baseInput, datasetId: "" }, fakeFetch),
    false,
  );
  assertEquals(
    await sendMetaSubscribeEvent({ ...baseInput, anonId: null }, fakeFetch),
    false,
  );
  assertEquals(calls, 0);
});

Deno.test("sendMetaSubscribeEvent never throws: a network error or a refusal is false", async () => {
  const throwing = () => Promise.reject(new Error("offline"));
  assertEquals(await sendMetaSubscribeEvent(baseInput, throwing), false);

  const refusing = () =>
    Promise.resolve(new Response(JSON.stringify({ error: "bad token" }), { status: 401 }));
  assertEquals(await sendMetaSubscribeEvent(baseInput, refusing), false);

  const emptyAck = () =>
    Promise.resolve(new Response(JSON.stringify({ events_received: 0 }), { status: 200 }));
  assertEquals(await sendMetaSubscribeEvent(baseInput, emptyAck), false);
});

Deno.test("trackMetaSubscribe does nothing, and never throws, without config", async () => {
  let calls = 0;
  const fakeFetch = () => {
    calls += 1;
    return Promise.resolve(new Response("{}", { status: 200 }));
  };
  await trackMetaSubscribe("fn", { ...baseInput, accessToken: "" }, fakeFetch);
  await trackMetaSubscribe("fn", { ...baseInput, datasetId: "" }, fakeFetch);
  assertEquals(calls, 0);
});

Deno.test("trackMetaSubscribe sends the event when configured", async () => {
  const calls: string[] = [];
  const fakeFetch = (url: string | URL | Request) => {
    calls.push(String(url));
    return Promise.resolve(
      new Response(JSON.stringify({ events_received: 1 }), { status: 200 }),
    );
  };
  await trackMetaSubscribe("fn", baseInput, fakeFetch);
  assertEquals(calls.length, 1);
});

// A stand-in for the Supabase query chain isFirstMonthlyPayment uses; records the filters.
function fakePayments(
  result: { data: unknown[] | null; error: unknown } | Error,
): { client: never; filters: Array<[string, string, unknown]> } {
  const filters: Array<[string, string, unknown]> = [];
  const chain = {
    select: () => chain,
    eq: (column: string, value: unknown) => {
      filters.push(["eq", column, value]);
      return chain;
    },
    neq: (column: string, value: unknown) => {
      filters.push(["neq", column, value]);
      return chain;
    },
    limit: () => result instanceof Error ? Promise.reject(result) : Promise.resolve(result),
  };
  return { client: { from: () => chain } as never, filters };
}

Deno.test("isFirstMonthlyPayment is true when the user has no other successful monthly debit", async () => {
  const { client, filters } = fakePayments({ data: [], error: null });
  assertEquals(await isFirstMonthlyPayment(client, "user-1", "pay_1"), true);
  assertEquals(filters, [
    ["eq", "user_id", "user-1"],
    ["eq", "plan_type", "monthly"],
    ["eq", "status", "success"],
    ["neq", "payment_id", "pay_1"],
  ]);
});

Deno.test("isFirstMonthlyPayment is false for a renewal", async () => {
  const { client } = fakePayments({ data: [{ payment_id: "pay_0" }], error: null });
  assertEquals(await isFirstMonthlyPayment(client, "user-1", "pay_1"), false);
});

Deno.test("isFirstMonthlyPayment is null, so nothing is sent, when the read fails", async () => {
  assertEquals(
    await isFirstMonthlyPayment(fakePayments({ data: null, error: { code: "x" } }).client, "u", "p"),
    null,
  );
  assertEquals(
    await isFirstMonthlyPayment(fakePayments(new Error("offline")).client, "u", "p"),
    null,
  );
});
