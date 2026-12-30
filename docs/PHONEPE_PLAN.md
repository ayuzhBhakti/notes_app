# PhonePe as a second payment gateway

Status, 2026-12-30: **on for all new accounts on app 1.0.11**, which is at 100 % on Play.
`gateway_checkout_enabled` = `true` since 10:00 IST, `phonepe_percent` = `100` (since 23:12 IST; it was `10` from 10:01 and `50` from 17:51) and
`new_scheme_users_since` = `2026-12-30T04:31:44Z` since 10:01 IST; test phone 8923210879 always gets PhonePe.
Migrations, the five new functions (v1) and `on-demand-debits` (v3) are deployed; keys, webhook login, job
addresses and `phonepe_environment` = `production` are set. First real ₹1 paid 2026-12-29 15:53 UTC:
webhook, access and the next debit's notice worked; its ₹2 debit is due 2026-12-30 about 16:04 UTC. First
78 minutes at 10 %: 7 users, 3 paid ₹1, 2 of those cancelled the autopay about a minute later (known here
within seconds, access kept to its end), 4 never approved (closed after about 15 minutes, no money taken).
The first debit (₹2, test phone) was taken 2026-12-30 22:14 IST and recorded; no ₹499 debit has been seen yet. PhonePe names the merchant account `BHAKTILOKAPPONLINE`
(section 9). Every further deploy, migration and `app_config` change needs the owner's go-ahead
(AGENT_CONTEXT rule 17b).

PhonePe (UPI AutoPay) sits next to Cashfree. The paywall, prices, trial and access stay the same.
The backend decides which gateway a new checkout uses.

## 1. In short

- **One app release is needed (1.0.11).** The live app can only open a payment through Cashfree's
  SDK. After that release everything is controlled from the backend.
- **The release changes nothing by itself.** With the switch off, the app sends exactly the requests
  it sends today.
- **Existing subscribers stay on Cashfree.** A mandate cannot move to another gateway. Older app
  versions stay on Cashfree too.
- **Same functions, setting names and rules as CashAlert.** The differences are in section 3.
- **What we wait for:** a PhonePe merchant account for Ghar AI with AutoPay enabled (section 9).

## 2. How a payment works

| Step | Cashfree today | PhonePe |
|---|---|---|
| Start | Server creates a subscription; the app opens Cashfree's SDK | Server sets up the mandate; the app opens the returned `upi://` link in the chosen UPI app. No new SDK |
| Trial | ₹1 when the user approves | The same |
| Confirm | The app asks our server, which asks Cashfree | The app asks our server as soon as it is back in front. The server looks in the database first, then asks PhonePe, at most every 10 s per mandate |
| Notice before a debit | Monthly: Cashfree. Weekly: our job | Always our job, `on-demand-debits` |
| Debit | Monthly: Cashfree. Weekly: our job, 24 h after the notice | PhonePe takes it by itself about 24 h after our notice, and retries for up to 48 h |
| Cancel | In the UPI app; the event does not reach us today | In the UPI app; PhonePe sends a webhook |

A PhonePe mandate is always on demand, monthly or weekly, with the shown price as its maximum. It
uses the job, tables and access rules of the weekly plan. **Once a notice is sent, PhonePe will try
the debit whatever we do afterwards**, so every check happens before the notice.

### Which gateway a checkout gets

Decided on the server, in this order (`_shared/gateway/select.ts`):

1. The app did not say it can open PhonePe → Cashfree.
2. PhonePe's keys are missing → Cashfree.
3. The phone is in `phonepe_test_phones` → PhonePe.
4. PhonePe is not on `production` → Cashfree.
5. The account is older than `new_scheme_users_since`, or that row is blank → Cashfree.
6. The account's gateway bucket is below `phonepe_percent` → PhonePe. Otherwise → Cashfree.

The bucket comes from the user id, so it never changes for a user. It does not follow the weekly
plan's bucket, so the two changes can be measured apart.

### Ids

`pp_<12 characters of the user id>_<time in ms>` is a PhonePe mandate; every other id is Cashfree's.
The prefix decides who is asked, on the server and in the app.

## 3. Settings

All are `app_config` rows added by the migrations, **off or blank**. Only the first is public.

| Row | Starts as | Meaning |
|---|---|---|
| `gateway_checkout_enabled` | `false` | Exactly `true`: the app lets the server pick the gateway. Anything else: today's Cashfree checkout |
| `phonepe_percent` | `0` | How many in 100 new accounts get PhonePe |
| `new_scheme_users_since` | blank | Only accounts made from this time on. Blank = nobody |
| `phonepe_test_phones` | blank | Phones that always get PhonePe |
| `phonepe_environment` | blank | Only the exact word `production` takes real money. Anything else is PhonePe's sandbox, which only `phonepe_test_phones` can get |
| `phonepe_client_id`, `phonepe_client_secret` | blank; **set 2026-12-29** | Production keys. Never in chat, code or logs |
| `phonepe_client_version` | `1` | From PhonePe's dashboard |
| `phonepe_webhook_username`, `phonepe_webhook_password` | blank; **set 2026-12-29** | The pair also set in PhonePe's dashboard |
| `phonepe_default_upi_app` | `com.phonepe.app` | Used when the app names none |
| `phonepe_verify_min_seconds` | `10` | PhonePe is asked about one mandate at most this often |
| `phonepe_weekly_retry_strategy` | `STANDARD` | PhonePe's own retry rule for a weekly debit |
| `phonepe_sync_function_url`, `phonepe_webhook_retry_url` | blank | Blank: the two jobs do nothing |
| `on_demand_rows_per_run`, `on_demand_concurrency` | `20`, `1` | Speed of the debit job; today's values |
| `price_test_phones`, `price_test_amount` | blank | A test price for test phones only, so `weekly_amount` can hold the real price |

### Where Ghar AI differs from CashAlert

| CashAlert | Ghar AI | Why |
|---|---|---|
| `retry_cron_secret`, header `x-retry-secret` | `debit_cron_secret`, `x-cron-secret` | The secret our debit job already uses |
| `plan_weekly_gateways`, `plan_weekly_percent`, `weekly_price` | `plan_period`, `new_plan_percent`, `weekly_amount` | The weekly plan's settings, already live |
| `checkout-offer` tells the app the plan | `my_plan` | Already live |
| Returning merchants pay the full month at once | Not ported | Ghar AI has no such rule |
| A setup webhook that cannot be checked is closed | It is tried again (`phonepe-webhook-retry`) | Found in our end-to-end test; CashAlert relies on its sweep only |
| A trial recorded late always moves the user to that mandate | Not if the user has access on a newer one | Found in review: the user could lose a paid period |
| `phonepe_environment` blank means production | Blank means sandbox | The same rule as `cashfree_environment` (17c) |

## 4. What was built

**Database** (three new migrations, applied 2026-12-29; never edit them, add new ones):
`20261229180000_phonepe_gateway.sql` (mandate registry `subscription_mandates` kept by triggers,
`subscription_status_events`, `phonepe_webhook_events`, the settings, two jobs),
`20261229181000_price_test.sql` (`my_plan` with the test price) and
`20261229182000_subscription_mandates_backfill.sql` (existing mandates into the registry).

**Functions** (all deployed 2026-12-29):

| Function | What it does |
|---|---|
| `create-subscription` | New. Picks the gateway. Cashfree: passes the request to `create-cashfree-subscription` unchanged. PhonePe: the same checks, then the setup. Before a second mandate, it checks whether the last one was already paid |
| `verify-subscription` | New. Answers only for the caller's own mandate |
| `phonepe-webhook` | New. Checks the password, saves the event, answers, then works on it. What happened is always read back from PhonePe |
| `phonepe-webhook-retry` | New, every 2 minutes. Events not finished |
| `sync-phonepe-mandates` | New, every 5 minutes. Trials the app and the webhook both missed |
| `on-demand-debits` | **Changed**, for both gateways. Its Cashfree requests are the same as the live version's |
| `create-cashfree-subscription`, `verify-cashfree-subscription`, `cashfree-webhook` | Not touched |

**App** (not released):

| Part | Change |
|---|---|
| `remote_config.dart` | Reads `gateway_checkout_enabled` |
| `evos_backend.dart` | Switch on: calls `create-subscription` with `gateways` and `upi_app`. A PhonePe mandate is asked about through `verify-subscription`. An answer without a `upi://` link is an error before any UPI app opens |
| `payment_gateway.dart` | A PhonePe attempt opens the link, ignores Cashfree's callbacks and confirms as soon as the app is back. Creating may take 10 s (6 s with the switch off) |
| `PaymentsChannel.kt` | `openMandateLink`: only a `upi://` link, only in the four listed UPI apps |
| `onboarding_store.dart` | Remembers an open PhonePe attempt. If Android closed the app, the paywall checks it for a minute on the next start (attempts up to 48 h old). Signing out forgets it. Such a purchase is still reported once to analytics and the ad platforms |
| Analytics | `gateway` on `Subscription Succeeded`, `Checkout Cancelled`, `Checkout Failed` |

No new SDK, permission, screen or translated text. If PhonePe refuses to start a payment, the user
sees today's error and can tap again. The app does not jump to Cashfree by itself: after an unclear
answer that could leave two mandates.

## 5. Switch-on order

Each step needs the owner's go-ahead.

| # | Step | Who | Users affected |
|---|---|---|---|
| 1 | PhonePe account with AutoPay (section 9) | Owner | none |
| 2 | Finish the ₹2 weekly test on the owner's phone | Both | one phone |
| 3 | Apply the three migrations, alone and in order, and record them. **Done 2026-12-29** | Agent | none |
| 4 | Deploy `on-demand-debits` alone and watch the weekly debits. **Deployed 2026-12-29 (v3), before step 2, on the owner's go-ahead** | Agent | none intended; it runs live debits |
| 5 | Deploy the five new functions. **Done 2026-12-29, before step 4** | Agent | none, nothing calls them |
| 6 | Release 1.0.11 on Play as a staged rollout | Owner | none, switch off |
| 7 | Keys and webhook. The two job addresses, then `phonepe_environment` = `production`; never before step 4 (the old debit job would send PhonePe mandates to Cashfree). **Done 2026-12-29** | Agent | none |
| 8 | **Set 2026-12-29 for 8923210879 (also in `on_demand_test_phones`, so it pays ₹2, not ₹499); ₹1 paid the same day; the ₹2 debit and the cancel are still to check.** Owner's phone in `phonepe_test_phones`, then `gateway_checkout_enabled` = `true`; real-money test (section 6) | Both | app 1.0.11 users go through the new function, still on Cashfree |
| 9 | **On since 2026-12-30 10:01 IST at 10, raised to 50 at 17:51 and to 100 at 23:12 IST the same day (owner's choice; the cut-off is `2026-12-30T04:31:44Z`), before step 8's debit and cancel were seen.** `new_scheme_users_since` = now, `phonepe_percent` 5 for two days, then 20, then 50 | Agent | new accounts only |

Before step 9, name PhonePe beside Cashfree in `website/` (terms, refund, cancellation, privacy) and
check Play's Data safety form again.

**To stop:** `phonepe_percent` = `0`, and leave `gateway_checkout_enabled` on: with that switch off,
the Cashfree checkout does not know about a PhonePe payment still being confirmed, and a user could
pay a second trial. No new PhonePe mandates from that moment. Existing ones keep
being debited, so the keys and the debit job must stay on. Stop if one user is debited twice for a
period or above the price shown, if a paid debit is missing from our records after a day, or if more
than 5 % of PhonePe checkouts cannot start.

**What to expect:** not more sales by itself. CashAlert, 14 December: checkout to paid trial 12.3 %
on PhonePe and 14.6 % on Cashfree; trial to first payment 46.6 % and 39.2 %. The PhonePe group was
weekly and the Cashfree group monthly, so this does not isolate the gateway.

### The webhook in PhonePe's dashboard

Test Mode off → Developer Settings → Webhook → Create Webhook. Authentication type **SHA** (HMAC is
not supported here). Address: `https://sqvlgiqypqvjykczuhgz.supabase.co/functions/v1/phonepe-webhook`.
Events: `subscription.setup.order.completed` and `.failed`, `subscription.redemption.order.completed`
and `.failed`, `subscription.notification.failed`, `subscription.paused`, `.unpaused`, `.cancelled`,
`.revoked`. The username and password go into `phonepe_webhook_username` and
`phonepe_webhook_password`. The address answers 503 (`Not configured`) until those two **and** the client
id and secret are set, and a change takes up to 5 minutes to be read. The owner says the webhook was
added on 2026-12-29. Tested live the same day: a wrong password gets 401; the right one gets 200 for an
event we ignore, and nothing is saved. PhonePe's own first event arrived the same evening, 16 s after the payment.

## 6. Tests

**Done in code** (2026-12-29): see the task log for the counts. Every function was also run end to
end on a throwaway database with a fake PhonePe and a fake Cashfree. The new debit job and the live
one were compared request by request on Cashfree.

**Seen from the real PhonePe (2026-12-29):** the login; a mandate set up and paid (₹1); its
`setup.order.completed` webhook, worked on in about 2 s; a notice (`NOTIFIED`); and an attempt left with
Back, which took no money and was closed by a `setup.order.failed` webhook about 14 minutes later, with the
paid access untouched. A cancel by two real users on 2026-12-30 was recorded within seconds. **Not seen yet: a debit, a bank decline.** On the owner's phone:

1. Pay ₹1 and return: access within seconds.
2. Pay ₹1 but close the app while in the UPI app: access on the next start.
3. Press Back in the UPI app: no charge (**done 2026-12-29, twice**), and a clear message (not checked).
4. PhonePe, Google Pay, Paytm and BHIM each open the mandate, with Ghar AI's name and the right
   maximum amount.
5. The test debit comes about a day after the notice, extends access and is recorded once.
6. A debit with too little balance is recorded as failed, once.
7. Cancel in the UPI app: our server knows within minutes and no later debit is taken.

A checkout is refused while a user has access, so several of these need a second number.

## 7. Known risks, not solved

| Risk | Where it stands |
|---|---|
| **A user can pay twice on two autopays.** A renewal notice is out, access ends, the user buys again, then PhonePe takes the first debit after all. Both mandates stay alive | The same in CashAlert, where it happened 27 times in 2,650 retries. The fix is to cancel the older mandate when a newer one is paid. **Decide before going past 5 %** |
| A payment is saved but the profile update right after it fails: paid, no access, not repaired | Already so on Cashfree today; rare |
| The debit job dies between PhonePe accepting a notice and saving it, and the user has moved to another mandate: that debit is taken but not recorded | Rare; the same in CashAlert |
| A user who returns before PhonePe has the result may read "not confirmed" for a few seconds | They are let in by themselves within a minute. `phonepe_verify_min_seconds` = `3` shortens it, at the cost of more calls |

## 8. Rules when changing this

- The gateway comes from the id prefix, everywhere (`gatewayOf`, `MandateGateway.of`).
- Never send a notice before every check has passed.
- A webhook body is never trusted: read the state back from PhonePe.
- `on-demand-debits` must keep sending Cashfree the same requests (`_shared/gateway/cashfree.test.ts`).
- `my_plan` (SQL) and `_shared/plan_scheme.ts` are twins, the test price included.
- Carry CashAlert's fixes across, and ours back.

## 9. For the owner

**Use a separate PhonePe merchant account for Ghar AI.** CashAlert's notes say PhonePe keeps one
webhook per merchant, so sharing the account could cut off CashAlert's payment updates. Users could
also see another product's name on the UPI screen.

**Which account we use (read from PhonePe 2026-12-29): `BHAKTILOKAPPONLINE`.** CashAlert's is
`BHAKTILOKONLINE`, so it is a different one. Still for the owner to confirm: that no other live app
uses this account (our webhook may have replaced that app's), and what name users see when they pay.
`website/` names Spacewire as the operator; if users see Bhaktilok, the policy pages must say so.

Ask PhonePe:

1. Is AutoPay with `ON_DEMAND`, `VARIABLE` and UPI Intent enabled on this account?
2. What merchant name will users see on the UPI screen?
3. What are the fees for the ₹1 setup, a successful debit, a failed debit and a notice?
4. What are the API limits for setup, notice and order status?
5. How many webhook addresses can one merchant have?
6. Does the app's package name (`com.spacewire.evos`) need to be registered?
7. Are there sandbox keys for AutoPay?

## Sources

- CashAlert (`../cash_alert`): `docs/PHONEPE.md`, `docs/WEEKLY_PHONEPE_ROLLOUT.md`, `docs/RISKS.md`
  (R-54, R-58, R-60, R-61), `supabase/functions/_shared/gateway/`.
- [PhonePe AutoPay API](https://developer.phonepe.com/payment-gateway/autopay/api-integration/api-reference/subscription-setup),
  read 2026-12-29.
- [ON_DEMAND_AND_WEEKLY_PLAN.md](ON_DEMAND_AND_WEEKLY_PLAN.md).
