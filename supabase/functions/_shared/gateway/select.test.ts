// Run with: deno test supabase/functions/_shared/gateway/

import { chooseGateway, type GatewayChoiceInput, isNewAccount, parsePhonePePercent, userBucket } from "./select.ts";

function assertEquals(actual: unknown, expected: unknown, message = ""): void {
  const a = JSON.stringify(actual);
  const e = JSON.stringify(expected);
  if (a !== e) throw new Error(`${message} expected ${e}, got ${a}`);
}

const BASE: GatewayChoiceInput = {
  appGateways: ["cashfree", "phonepe"],
  phonepeConfigured: true,
  phonepeTakesRealMoney: true,
  phone: "+91 98765 43210",
  userId: "0f1e2d3c-4b5a-6978-8796-a5b4c3d2e1f0",
  testPhones: [],
  percent: 0,
  // A new account: made after the cut-off.
  accountCreatedAt: "2026-12-10T08:00:00Z",
  newUsersSince: "2026-12-05T00:00:00Z",
};

Deno.test("an app that cannot open a PhonePe mandate always gets Cashfree, test phone or not", () => {
  for (const appGateways of [undefined, null, ["cashfree"], "phonepe", {}]) {
    assertEquals(
      chooseGateway({ ...BASE, appGateways, testPhones: ["9876543210"], percent: 100 }),
      { gateway: "cashfree", reason: "app_without_phonepe" },
      JSON.stringify(appGateways),
    );
  }
});

Deno.test("PhonePe without keys is never chosen", () => {
  assertEquals(
    chooseGateway({ ...BASE, phonepeConfigured: false, testPhones: ["9876543210"], percent: 100 }),
    { gateway: "cashfree", reason: "phonepe_not_configured" },
  );
});

Deno.test("PhonePe's sandbox is for test phones only: nobody else gets access for no money", () => {
  const sandbox = { ...BASE, phonepeTakesRealMoney: false, percent: 100 };
  assertEquals(chooseGateway(sandbox), { gateway: "cashfree", reason: "phonepe_sandbox" });
  assertEquals(chooseGateway({ ...sandbox, testPhones: ["9876543210"] }), { gateway: "phonepe", reason: "test_phone" });
});

Deno.test("percent 0 and no test phones: everyone on Cashfree (today's setting)", () => {
  for (let i = 0; i < 500; i++) {
    const choice = chooseGateway({ ...BASE, userId: crypto.randomUUID() });
    assertEquals(choice, { gateway: "cashfree", reason: "default" });
  }
});

Deno.test("a test phone gets PhonePe at 0 percent, matched on its last 10 digits", () => {
  assertEquals(chooseGateway({ ...BASE, testPhones: ["9876543210"] }), { gateway: "phonepe", reason: "test_phone" });
  assertEquals(chooseGateway({ ...BASE, phone: null, testPhones: ["9876543210"] }).gateway, "cashfree");
});

Deno.test("100 percent: everyone on PhonePe; a user keeps the same gateway every time", () => {
  assertEquals(chooseGateway({ ...BASE, percent: 100 }), { gateway: "phonepe", reason: "percent" });
  const id = crypto.randomUUID();
  const first = chooseGateway({ ...BASE, userId: id, percent: 37 }).gateway;
  for (let i = 0; i < 20; i++) assertEquals(chooseGateway({ ...BASE, userId: id, percent: 37 }).gateway, first);
});

Deno.test("about the given share of users lands on PhonePe", () => {
  let phonepe = 0;
  const users = 20_000;
  for (let i = 0; i < users; i++) {
    if (chooseGateway({ ...BASE, userId: crypto.randomUUID(), percent: 10 }).gateway === "phonepe") phonepe++;
  }
  const share = phonepe / users;
  if (share < 0.08 || share > 0.12) throw new Error(`expected about 10%, got ${(share * 100).toFixed(1)}%`);
});

Deno.test("buckets are 0..99", () => {
  for (let i = 0; i < 1000; i++) {
    const bucket = userBucket(crypto.randomUUID());
    if (bucket < 0 || bucket > 99 || !Number.isInteger(bucket)) throw new Error(`bad bucket ${bucket}`);
  }
});

Deno.test("percent: whole numbers 0..100, anything else off", () => {
  assertEquals(["0", "10", " 100 ", "101", "-1", "5.5", "", "abc", null].map(parsePhonePePercent), [0, 10, 100, 0, 0, 0, 0, 0, 0]);
});

// --- new accounts only ------------------------------------------------

Deno.test("an existing account always gets Cashfree, even at 100 percent", () => {
  assertEquals(
    chooseGateway({ ...BASE, percent: 100, accountCreatedAt: "2026-11-01T00:00:00Z" }),
    { gateway: "cashfree", reason: "existing_account" },
  );
});

Deno.test("with no cut-off set, nobody is new: everyone gets Cashfree", () => {
  for (const newUsersSince of [null, "", "  ", "not a date"]) {
    assertEquals(chooseGateway({ ...BASE, percent: 100, newUsersSince }).gateway, "cashfree", String(newUsersSince));
  }
});

Deno.test("an unknown account time counts as existing", () => {
  assertEquals(chooseGateway({ ...BASE, percent: 100, accountCreatedAt: null }).reason, "existing_account");
});

Deno.test("a test phone gets PhonePe whatever the cut-off (the owner's own account)", () => {
  assertEquals(
    chooseGateway({ ...BASE, testPhones: ["9876543210"], accountCreatedAt: "2025-01-01T00:00:00Z", newUsersSince: null }),
    { gateway: "phonepe", reason: "test_phone" },
  );
});

Deno.test("the cut-off itself counts as new; a second before does not", () => {
  assertEquals(isNewAccount("2026-12-05T00:00:00Z", "2026-12-05T00:00:00Z"), true);
  assertEquals(isNewAccount("2026-12-04T23:59:59Z", "2026-12-05T00:00:00Z"), false);
  assertEquals(isNewAccount("2026-12-05T05:30:00+05:30", "2026-12-05T00:00:00Z"), true);
});

