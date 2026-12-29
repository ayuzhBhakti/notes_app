// Tests for _shared/gateway/phonepe_repair.ts: the one-time repair's request and
// what each PhonePe answer means.
// Run: deno test -A supabase/functions/_shared/gateway/phonepe_repair.test.ts

import { assertEquals } from "jsr:@std/assert@1";
import { parseRepairRequest, repairVerdict } from "./phonepe_repair.ts";

Deno.test("a repair is a dry run unless dry_run is false", () => {
  assertEquals(parseRepairRequest({}), { dryRun: true, limit: 100, after: "" });
  assertEquals(parseRepairRequest({ dry_run: true, limit: 5 }), { dryRun: true, limit: 5, after: "" });
  assertEquals(parseRepairRequest({ dry_run: false, limit: 200, after: "pp_0a1b_1765432100000" }), {
    dryRun: false,
    limit: 200,
    after: "pp_0a1b_1765432100000",
  });
});

Deno.test("a repair request out of bounds is refused", () => {
  for (const bad of [null, [], "x", { limit: 0 }, { limit: 201 }, { limit: 2.5 }, { limit: "10" }, { after: "x' or 1=1" }, { dry_run: "no" }]) {
    assertEquals(parseRepairRequest(bad), null, JSON.stringify(bad));
  }
});

Deno.test("cancelled and revoked are the missed events to apply", () => {
  for (const state of ["cancelled", "REVOKED"]) {
    assertEquals(repairVerdict(true, 200, state), { kind: "changed", state: state.toUpperCase() });
  }
});

Deno.test("paused and expired are only listed for review, never applied", () => {
  for (const state of ["PAUSED", "expired"]) {
    assertEquals(repairVerdict(true, 200, state), { kind: "review", state: state.toUpperCase() });
  }
});

Deno.test("active, in progress and other states change nothing", () => {
  assertEquals(repairVerdict(true, 200, "ACTIVE"), { kind: "unchanged" });
  assertEquals(repairVerdict(true, 200, "CANCEL_IN_PROGRESS"), { kind: "pending" });
  assertEquals(repairVerdict(true, 200, "FAILED"), { kind: "other" });
});

Deno.test("no answer or a server/rate-limit error stops the page; a refusal about one mandate does not", () => {
  assertEquals(repairVerdict(false, 0, null), { kind: "unreadable" });
  assertEquals(repairVerdict(false, 429, null), { kind: "unreadable" });
  assertEquals(repairVerdict(false, 503, null), { kind: "unreadable" });
  assertEquals(repairVerdict(true, 200, ""), { kind: "unreadable" });
  assertEquals(repairVerdict(false, 404, null), { kind: "other" });
  assertEquals(repairVerdict(false, 400, null), { kind: "other" });
});
