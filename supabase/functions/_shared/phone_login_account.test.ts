// Run with: deno test supabase/functions/_shared/phone_login_account.test.ts
//
// The account a phone-login sign-in reaches, shared by "verify" (a right code) and "number" (the
// number alone): the account is the number, so both paths reach the same one.

import { assertEquals, assertRejects } from "https://deno.land/std@0.224.0/assert/mod.ts";

import { type Account, type AccountStore, findOrCreateAccount } from "./phone_login_account.ts";

const USER = "11111111-1111-1111-1111-111111111111";
const RACED = "44444444-4444-4444-4444-444444444444";

function store(initial: Account | null, create: () => { userId: string } | { error: string }) {
  const calls = { lookups: 0, created: 0, secured: [] as string[] };
  let row = initial;
  const s: AccountStore = {
    lookup: () => {
      calls.lookups += 1;
      return Promise.resolve(row);
    },
    create: () => {
      calls.created += 1;
      const answer = create();
      // Another request made it at the same moment.
      if ("error" in answer) row = { user_id: RACED, blocked: false, confirmed: true };
      return Promise.resolve(answer);
    },
    secure: (id) => {
      calls.secured.push(id);
      return Promise.resolve();
    },
  };
  return { s, calls };
}

Deno.test("findOrCreateAccount: an existing confirmed account is returned as is", async () => {
  const { s, calls } = store({ user_id: USER, blocked: false, confirmed: true }, () => ({ error: "never" }));
  assertEquals(await findOrCreateAccount(s, "919876543210"), { userId: USER, isNew: false });
  assertEquals(calls.created, 0);
  assertEquals(calls.secured, []);
});

Deno.test("findOrCreateAccount: an account made but never signed into is secured and counted new", async () => {
  const { s, calls } = store({ user_id: USER, blocked: false, confirmed: false }, () => ({ error: "never" }));
  assertEquals(await findOrCreateAccount(s, "919876543210"), { userId: USER, isNew: true });
  assertEquals(calls.secured, [USER]);
});

Deno.test("findOrCreateAccount: a blocked account is blocked", async () => {
  const { s } = store({ user_id: USER, blocked: true, confirmed: true }, () => ({ error: "never" }));
  assertEquals(await findOrCreateAccount(s, "919876543210"), "blocked");
});

Deno.test("findOrCreateAccount: a new number gets a new account", async () => {
  const { s, calls } = store(null, () => ({ userId: USER }));
  assertEquals(await findOrCreateAccount(s, "919876543210"), { userId: USER, isNew: true });
  assertEquals(calls.created, 1);
});

Deno.test("findOrCreateAccount: created by a racing request, the existing account is read back", async () => {
  const { s } = store(null, () => ({ error: "email_exists" }));
  assertEquals(await findOrCreateAccount(s, "919876543210"), { userId: RACED, isNew: false });
});

Deno.test("findOrCreateAccount: creation failing with no account behind it throws our own message", async () => {
  const s: AccountStore = {
    lookup: () => Promise.resolve(null),
    create: () => Promise.resolve({ error: "unexpected_failure" }),
    secure: () => Promise.resolve(),
  };
  await assertRejects(() => findOrCreateAccount(s, "919876543210"), Error, "create_user unexpected_failure");
});
