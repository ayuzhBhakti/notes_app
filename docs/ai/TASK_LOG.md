# Task log

One entry per completed task, newest first. Keep entries short: what changed, why, how it was verified, and which docs were updated.

## Entry template

```
## YYYY-MM-DD — Short title

**Request:** what was asked.
**Changes:** files changed and what changed in them.
**Why:** the reason for the approach, if it is not obvious.
**Verified:** commands run and their result. Say so if something was not verified.
**Docs updated:** list of docs.
**Follow-ups:** anything left open, or "none".
```

## 2026-12-30 — PhonePe raised to 100 % of new accounts

**Request:** "now can we rollout phonepe at 100%?", then, after the advice to wait for 1 January, "but we need to switch the pg to phonepe in all case".
**Changes:** one live row, no deploy: `phonepe_percent` `50` → `100` (23:12 IST).
**Why:** the owner's decision, against the agent's advice (no ₹499 PhonePe debit seen yet; no fallback if PhonePe has another gap like 10:28–13:37 IST; no Cashfree group left to compare with; some PhonePe trials may not reach Meta/Google until 1.0.12).
**Still on Cashfree:** app versions before 1.0.11 (41 users from 17:51 to 23:12 IST), accounts made before `new_scheme_users_since` (5 users), and every autopay already set up there.
**Verified:** in the hour before, PhonePe 9 of 29 paid, Cashfree 14 of 29; webhooks all processed; no other `app_config` row changed. By 23:14 IST both new accounts that started checkout got PhonePe and one had paid (23:13).
**Docs updated:** AGENT_CONTEXT, PHONEPE_PLAN, 09-deep-link-onboarding, TASK_LOG.
**Follow-ups:** watch for a gap in PhonePe payments (to go back: `phonepe_percent` = `50` or `0`); first ₹499 debits 2026-12-31 from about 13:48 IST; compare the share of ₹1 payers who pay ₹499 with Cashfree's 6 %, using the accounts of 30 Dec 17:51–23:12 IST, when both had 50 %.

## 2026-12-30 — A failed ₹499 charge no longer cuts off the paid day (LIVE)

**Request:** "yes build and test the access fix now", then "yes deploy it and restore access for the locked-out users but make sure nothing else will change in production".
**Problem:** Cashfree often reports a failed ₹499 charge minutes after the ₹1 trial; `recordSubscriptionPayment` then set the profile to `expired` at once, so users lost the day they had paid for. Live at 22:39 IST: 301 users cut off with paid time left; 351 users hit it that day, 135 to 292 a day from 24 to 29 Dec.
**Changes:** `supabase/functions/_shared/subscription.ts`: on a PERIODIC mandate a failed monthly charge now sets `expired` only when `subscription_ends_at` is null or has passed (one filtered update). On-demand mandates, all PhonePe ones included, are unchanged. Five tests added to `subscription.test.ts`.
**Verified:** two of the new tests failed before the fix; 411 Deno tests pass; `deno check` clean on `cashfree-webhook`, `on-demand-debits`, `verify-cashfree-subscription`; the live Data API parses the filter (read only); independent code review: no blocking finding. The live `cashfree-webhook` equals the committed code apart from an unused option and unused helpers in two shared files, so a deploy changes only this.
**Deployed 2026-12-30 22:41 IST:** `cashfree-webhook` v12 only. Function versions, `app_config`, SQL functions, cron jobs and policies compared before and after: nothing else changed. **Restored:** 299 profiles `expired` → `trial` (only the status; paid time left, last successful payment a trial, a failed monthly charge on the same PERIODIC mandate); none with paid time left stayed locked.
**Verified live:** by 22:50 IST the new version had recorded Cashfree trials, a paid ₹499 and 2 failed ₹499 charges; both failed ones were on users whose paid time was over, and they were expired, as they should be. The first failed charge inside the paid time came at 23:00:40 IST: it was logged and the user kept their access (paid until 2026-12-31 18:55 IST).
**Docs updated:** AGENT_CONTEXT, 07-known-issues, 09-deep-link-onboarding, TASK_LOG.
**Follow-ups:** expect more `Subscription Cancelled` events, and profiles left at `trial`/`active` past their date: reports must check `subscription_ends_at`, not the status alone.

## 2026-12-30 — First PhonePe autopay debit seen; cancellation figures corrected

**Request:** "phonepe subscription payment successfull on test number you can check".
**Changes:** docs only; everything was read, nothing live was changed.
**Verified (22:30 IST):** the ₹2 debit on 8923210879 (`pp_36822f3616a7_1798559607283_d1`) is `COMPLETED` at PhonePe, money debited 22:14:51 IST (due 21:34; PhonePe took about 45 minutes), webhook processed, `mandate_debits` id 2 `paid`, access extended to 2027-01-07 03:29 IST, mandate still active and the next ₹2 notice sent (due 2026-12-31 about 22:21 IST).
**Cancellations (corrected the same night after the owner questioned them):** PhonePe reports each cancel within seconds: 69 of the 89 who paid ₹1 on 2026-12-30 had cancelled by 22:33 IST. **Cashfree sends us no cancel for these mandates; do not compare the two.** Its `expired` users are failed ₹499 attempts (149 of 149, reason not stored), not a cancellation rate, so the "30 %", "50 %" and "118 of 234" figures for Cashfree given that day are not cancellation rates. The fair measure is who pays the ₹499: of 2,664 Cashfree trials of 20–28 Dec, 159 paid (6 %), 1,421 failed within 6 h (53 %), 432 failed later (16 %), 652 had no charge recorded (24 %). The latest five PhonePe cancels were confirmed as `REVOKED` at PhonePe. Of the first 30 paid, 12 cancelled before our debit notice and 9 within about 5 minutes after it (`NOTICE_DELAY_MS` is 5 minutes). Whether PhonePe users cancel more than Cashfree users is not known.
**Docs updated:** AGENT_CONTEXT, PHONEPE_PLAN, TASK_LOG.
**Follow-ups:** compare the share of ₹1 payers who pay ₹499 on each gateway (Cashfree: 6 %) once the PhonePe debits of 2026-12-31 and 2027-01-01 are in, before changing `phonepe_percent`; test a cancel on 8923210879; first ₹499 PhonePe debits 2026-12-31 from about 13:48 IST.

## 2026-12-30 — PhonePe raised to 50 % of new accounts

**Request:** "so now we can increase the phonepe rollout 10% to 50%", then, after the advice to wait, "set it 50%."
**Changes:** one live row, no deploy: `phonepe_percent` `10` → `50` (17:51 IST).
**Why:** the owner's decision, against the agent's advice to wait for the first debits (no PhonePe autopay debit had been seen yet), for more cancellation data and for 1.0.12.
**State just before (17:49 IST, new accounts since 10:01):** PhonePe 23 of 64 paid (36 %), Cashfree 234 of 564 (41 %); since 15:15 both 44 %. **Nobody paid through PhonePe from 10:28 to 13:37 IST (0 of about 20 users); cause not found**, it recovered with no change on our side. PhonePe's own answer for those orders is `TXN_NOT_COMPLETED` / `INTENT_EXPIRED`, nearly all in the PhonePe app. Autopay cancelled after paying: PhonePe 16 of 23, Cashfree 118 of 234. (The Cashfree figure is failed ₹499 attempts, not cancellations: see the entry above.) All webhooks processed.
**Also seen:** the ₹2 Cashfree weekly test debit (`mandate_debits` id 1) was taken 2026-12-30 about 13:02 IST, recorded, and access extended to 2027-01-06.
**Verified:** the row read back as `50`; the other switches unchanged (weekly plan off, ₹1 / ₹499).
**Docs updated:** AGENT_CONTEXT, PHONEPE_PLAN, 09-deep-link-onboarding, TASK_LOG.
**Follow-ups:** ₹2 PhonePe debit 2026-12-30 about 21:34 IST; first ₹499 PhonePe debits 2026-12-31 from about 10:39 IST; check nothing is taken from the 8 who cancelled after their notice was sent; watch the paid and cancelled shares; 1.0.12. To stop: `phonepe_percent` = `0`.

## 2026-12-30 — PhonePe on for 10 % of new accounts

**Request:** "now rollout the phonepe at 10%", then "do it now phonepe at 10%".
**Changes:** live rows only, no deploy: `gateway_checkout_enabled` `false` → `true` (10:00 IST), `phonepe_percent` `0` → `10` and `new_scheme_users_since` blank → `2026-12-30T04:31:44Z` (10:01 IST).
**Why:** the owner's decision, after being told that the ₹2 PhonePe debit, a cancel and a real Cashfree payment through `create-subscription` had not been seen, and that nobody had confirmed no other app uses the PhonePe merchant account.
**Verified before:** 406 Deno tests pass; keys, webhook login, job addresses and `phonepe_environment` set; the sync and webhook-retry jobs active; other rows unchanged (weekly plan off, ₹1 / ₹499).
**Verified after (11:18 IST):** 103 Cashfree checkouts opened through `create-subscription`, 27 with a live trial; of users who started checkout on 1.0.11 in the 10:00 hour, 31 of 67 paid (46 %; about 43 % earlier that day) and one saw a server error. PhonePe: 7 users, 3 paid, 2 of them cancelled the autopay within about a minute, 4 never approved; all webhooks processed on the first try.
**Docs updated:** AGENT_CONTEXT, PHONEPE_PLAN, 09-deep-link-onboarding, TASK_LOG.
**Follow-ups:** watch both gateways' paid share; the ₹2 PhonePe debit 2026-12-30 about 21:34 IST; the first ₹499 PhonePe debits from 2026-12-31; 1.0.12 before going above 10 %. To stop: `phonepe_percent` = `0`.

## 2026-12-30 — 1.0.11 rollout raised to 100 %

**Request:** "i have increased the rollout to 100% now".
**Changes:** docs only; the owner changed the rollout in Play Console at about 09:55 IST.
**Verified:** the 100 % is by the owner's word; Play Console's crash figures were not seen by the agent. Mixpanel at 09:54 IST, today so far, 1.0.11 against 1.0.10: paywall 497 / 756, checkout started 159 / 219, paid 68 (13.7 %) / 95 (12.6 %), checkout failed 32 / 33 (20 % / 15 % of those started, nearly all `pending`). Live rows read at the same time: `gateway_checkout_enabled` `false`, `phonepe_percent` `0`, `new_plan_percent` `0`, trial `1`, recurring `499`.
**Docs updated:** AGENT_CONTEXT, TASK_LOG, store/play/README.
**Follow-ups:** watch the checkout failure rate on 1.0.11; the two ₹2 test debits the same day (Cashfree about 12:52 IST, PhonePe about 21:34 IST); the Play Data safety form.

## 2026-12-29 — 1.0.11 rollout raised to 50 %

**Request:** "i have updated the google play rollout 10% to 50% now".
**Changes:** docs only; the owner changed the rollout in Play Console.
**Verified:** the 50 % is by the owner's word. Live rows read at 23:28 IST: `gateway_checkout_enabled` `false`, `phonepe_percent` `0`, `new_plan_percent` `0`, trial `1`, recurring `499`. Mixpanel, two hours after release: 33 users on 1.0.11, 18 saw the paywall, 5 started checkout, 2 paid (one is our PhonePe test, one a Cashfree payment); 1.0.10 the same day: 5,371 / 1,400 / 465. No new kind of error on 1.0.11.
**Docs updated:** AGENT_CONTEXT, TASK_LOG, store/play/README.
**Follow-ups:** 2026-12-30 after 14:00 IST, compare again: 100 % if at least 300 users saw the paywall on 1.0.11, about 8 to 9 % of them paid, and Play Console shows no rise in crashes. The live Play page's Data safety section says no data is collected or shared; the owner must correct it (draft in store/play/README, PhonePe and Firebase still to be added).

## 2026-12-29 — 1.0.11 (12) on Play at 10 %

**Request:** "commit all the changes i have uploaded the appbundle to playstore with 10% rollout".
**Changes:** docs only; everything since `f082fe7` committed.
**Verified:** by the owner's word; Play itself was not checked.
**Docs:** AGENT_CONTEXT, TASK_LOG, store/play/README.
**Follow-ups:** compare trials on 1.0.11 with 1.0.10 after a day, then widen the rollout; keep `gateway_checkout_enabled` `false` until the PhonePe follow-ups are done.

## 2026-12-29 — PhonePe app switch off for the 1.0.11 release

**Request:** "yes turn the phonepe switch off now".
**Changes:** live row `gateway_checkout_enabled` `true` → `false`. Nothing else. The bundle was rebuilt on request: byte-identical, no app code had changed.
**Why:** 1.0.11 then pays as 1.0.10; the `create-subscription` path has had no real Cashfree payment.
**Verified:** the row reads `false`; other settings unchanged; both ₹2 test debits still waiting; the debit job answers 200; trials go on.
**Docs:** AGENT_CONTEXT, PHONEPE_PLAN, TASK_LOG.
**Follow-ups:** to turn on again: the Back-message and ad-tracking fixes in the app, one real Cashfree payment through `create-subscription`.

## 2026-12-29 — QA of the 1.0.11 (12) Play bundle

**Request:** "before to upload this on playstore … do a full QA review"; stopped by the owner once it reached flows that had not changed.
**Changes:** none in code or settings.
**Verified:** the exact bundle (sha256 `43633db5…`): valid for bundletool, signed with the upload key, permissions and manifest equal to 1.0.10 but for the version, target SDK 36, 16 KB aligned, about 14 MB to download. Installed from the bundle (re-signed with the debug key): update from 1.0.10 keeps a subscriber signed in, also offline; fresh install, language, review number (no SMS), a plan and its 3D view work; no crash. A separate read-only review of the app diff: no blocker; with `gateway_checkout_enabled` = `false`, 1.0.11 pays as 1.0.10.
**To fix or decide before the switch is on for everyone:** Back out of PhonePe shows "still confirming" instead of a cancel; creating a mandate may take over the app's 10 s on a slow server; a real Cashfree payment through `create-subscription` was never made; a PhonePe trial confirmed over a minute after Android closed the app may never be reported to the ad platforms. Never turn the switch off once PhonePe mandates exist for real users (`phonepe_percent` = `0` instead).
**Found:** Play lists the developer as "Bhaktilok Apps"; `website/` names Spacewire.
**Not verified:** any payment, cost, PDF, history, settings and log-out in this bundle.
**Docs:** TASK_LOG.
**Follow-ups:** the owner's decision on the switch; the USB test phone holds a debug-signed 1.0.11 and needs an uninstall before a Play or upload-key build.

## 2026-12-29 — Website prices corrected, Play bundle 1.0.11 (12) built

**Request:** "yes correct the website pages and build the 1.0.11 file".
**Changes:** `website/`: ₹3 → ₹1 and ₹299 → ₹499 (index, terms, refund, cancellation, shipping), a line for people who approved an earlier price, PhonePe beside Cashfree (terms, refund, privacy), sign-in without a code (index, privacy). `store/play/`: trial ₹1 in both descriptions, new release notes (general wording, no mention of payments, on the owner's request), README version. `pubspec.yaml` 1.0.11+12. No CSS or JS changed, so `?v=` stays.
**Verified:** `flutter analyze` clean, 519 tests pass; bundle signed with the upload key, version 1.0.11 (12), no PhonePe secret inside; every page's HTML is well formed; no old price left. **Not verified:** the pages in a browser, the bundle itself on a phone (the APK of the same code was), a Cashfree payment through `create-subscription`.
**Docs:** AGENT_CONTEXT, TASK_LOG, store/play/README.
**Follow-ups:** the owner uploads `website/` and the bundle (Internal testing first); see AGENT_CONTEXT for the switch before the public release. The live privacy policy names OpenRouter until the upload.

## 2026-12-29 — First real PhonePe payment checked

**Request:** "i paid the 1 rupee, check it now"; then "update the docs".
**Changes:** docs only.
**Verified (our database and PhonePe's API, read-only):** ₹1 paid at 15:53:27 UTC on `pp_36822f3616a7_1798559607283`: PhonePe says COMPLETED, mandate ACTIVE, on demand, at most ₹2. The webhook came 16 s later and took about 2 s; one payment recorded; access on. The notice for ₹2 went out at 15:59 (`NOTIFIED`). The owner pressed Back on two earlier attempts (15:52:28, 15:53:04): no money taken; both were closed by PhonePe's failed webhooks about 14 minutes later and did not touch the paid access. The Cashfree test debit is untouched.
**Found:** the merchant account is `BHAKTILOKAPPONLINE`; CashAlert's is `BHAKTILOKONLINE`, so this is not CashAlert's. Whether another app uses it is for the owner to confirm. The website names Spacewire as Ghar AI's operator.
**Not verified:** a debit, a decline, a cancel, the name users see in the UPI app.
**Docs:** PHONEPE_PLAN, AGENT_CONTEXT, TASK_LOG.
**Follow-ups:** 2026-12-30: the Cashfree ₹2 after 07:22 UTC, the PhonePe ₹2 after about 16:04 UTC; then the cancel test.

## 2026-12-29 — PhonePe switched on for one test phone

**Request:** test PhonePe with the number 8923210879; "yes make all five changes now, phone is connected".
**Changes (live):** `on-demand-debits` v3 deployed; `phonepe_sync_function_url`, `phonepe_webhook_retry_url`; `phonepe_environment` = `production`; `phonepe_test_phones` = `8923210879`; `on_demand_test_phones` gains the same number (₹2 a week instead of ₹499 a month); `gateway_checkout_enabled` = `true`. A release build 1.0.11 (12) was installed on the USB test phone over 1.0.10 (same upload key); `pubspec.yaml` was not changed.
**Verified:** the new job's runs all answered 200 and the ₹2 debit due 2026-12-30 07:22 UTC is untouched; no other function changed version; both helper jobs answer 200; `my_plan` gives the test number ₹1 then ₹2 a week, and an ordinary user ₹1 then ₹499 a month; sign-ups and payments went on. On the phone: signed in with the number, the paywall shows ₹1, then ₹2 a week. 406 Deno tests pass. **Not verified:** any PhonePe payment. The phone's only UPI app, Paytm, offers no UPI handler, so the app correctly says no UPI app was found.
**Docs:** PHONEPE_PLAN, AGENT_CONTEXT, TASK_LOG.
**Follow-ups:** the owner sets up a UPI app and pays ₹1; check the mandate, webhook, notice and the ₹2 debit; then cancel in the UPI app.

## 2026-12-29 — PhonePe keys and webhook login set, still switched off

**Request:** "i have added all credentials into env file now you can move forward".
**Changes:** live `app_config` only, four private rows filled from `.env`: `phonepe_webhook_username`, `phonepe_webhook_password`, `phonepe_client_id`, `phonepe_client_secret`. No code, deploy or switch changed.
**Why the keys too:** the webhook answers `Not configured` until the client id and secret are set, not only its own login. The plan said keys must wait for the new debit job; the rule is really about the environment, percent and test phones, which decide who can get PhonePe, and those are still off.
**Verified:** PhonePe production accepts the keys (login only); the sandbox refuses them. Live webhook: wrong password 401, right password 200 on an ignored event, nothing saved. All switches off, no PhonePe mandate, no PhonePe row public, no failed job in the hour. **Not verified:** an event sent by PhonePe, a mandate, a debit, whose merchant account it is.
**Docs:** PHONEPE_PLAN, AGENT_CONTEXT, TASK_LOG.
**Follow-ups:** the owner confirms the merchant account; a longer webhook password; after the ₹2 debit on 2026-12-30, deploy `on-demand-debits`.

## 2026-12-29 — PhonePe backend deployed, switched off

**Request:** "yes deploy it switched off and make sure nothing else will change in production".
**Changes:** live: migrations `20261229180000`, `20261229181000`, `20261229182000`, each in one transaction and recorded; five new functions at v1. `on-demand-debits` left at v2 on purpose: a ₹2 test debit is due 2026-12-30 07:22 UTC.
**Verified:** before and after: settings, existing jobs, columns, policies and the nine existing functions unchanged. The new `my_plan` answers the same as the old one for 401 accounts, the test phone included. 13,356 old mandates copied into the registry. New functions refuse calls without a login, secret or webhook password. Sign-ups and payments went on. **Not verified:** a real PhonePe webhook (no username, password or keys set yet).
**Docs:** PHONEPE_PLAN, 09-deep-link-onboarding, 10-analytics, README, AGENT_CONTEXT, TASK_LOG.
**Follow-ups:** the owner sets the webhook username and password; after the ₹2 test, deploy `on-demand-debits`, then keys.

## 2026-12-29 — PhonePe built in code, the CashAlert way

**Request:** "we already implemented in cashalert so we need to implement in same way as cashalert with all config".
**Changes:** server: five new functions, `_shared/gateway/`, `_shared/cron_auth.ts`, `on-demand-debits` behind a gateway interface, three migrations, `supabase/tests/phonepe_gateway.sql`. App: `gateway_checkout_enabled`, `create-subscription`/`verify-subscription`, `openMandateLink`, a saved PhonePe attempt, `gateway` on three events. Admin preview mirrors the new setting. Everything is off by default.
**Why:** a port with CashAlert's ids, names and rules; the differences and their reasons are in PHONEPE_PLAN section 3.
**Verified:** `flutter analyze` clean, 519 Flutter, 406 Deno and 31 admin tests pass; every function type-checks; a debug APK builds. Migrations and SQL checks ran on a throwaway Postgres. Real functions run end to end with a fake PhonePe and Cashfree: 61 checks. The debit job, old against new on Cashfree: same requests, rows and access. Two agent reviews (server, app); fixed: unreported trials, access after a trial had ended, a late trial taking over a newer plan, sandbox for real users, a missing registry row. **Not verified:** a real PhonePe answer, a phone.
**Docs:** PHONEPE_PLAN (rewritten), 09-deep-link-onboarding, 10-analytics, README, AGENT_CONTEXT, TASK_LOG.
**Follow-ups:** PhonePe merchant account; the double-autopay risk (PHONEPE_PLAN section 7); switch-on steps, each with the owner's go-ahead.

## 2026-12-29 — Plan: PhonePe as a second payment gateway

**Request:** can PhonePe be added without an app release (no: the live app only opens Cashfree's SDK); then "write the full plan".
**Changes:** new `docs/PHONEPE_PLAN.md`. No code, deploy, migration or live setting changed.
**Why:** a port of CashAlert's live PhonePe code onto our on-demand debit job, with the gateway chosen on the server and kept separate from the weekly plan, so each can be measured alone.
**Verified:** read against our payment functions, the app's gateway code, CashAlert's code and rollout notes, PhonePe's current AutoPay pages, and a read-only count of accounts and payments per day in production. Not found in PhonePe's pages: fees, API limits, webhook retry rules.
**Docs:** PHONEPE_PLAN (new), README, AGENT_CONTEXT (also three "uncommitted" notes corrected), TASK_LOG.
**Follow-ups:** the owner's decisions P-1 to P-6 and the PhonePe merchant account.

## 2026-12-29 — Meta Subscribe only for a first payment of ₹499 or more

**Request:** bring CashAlert's rule (T-167, D-78) to Ghar AI, deploy it and set the minimum to 499.
**Changes:** private row `meta_subscribe_min_amount` = `499` (migration `20261229120000`, applied and recorded); `metaSubscribeMinAmount` in `_shared/app_config.ts`; the gate in `trackMetaSubscribe` (`_shared/meta_capi.ts`), used by `cashfree-webhook`, `verify-cashfree-subscription` and `on-demand-debits`, all redeployed.
**Why:** a first payment on an old ₹299 mandate, or a cheaper retry later, would teach Meta to look for low payers. A smaller first payment never becomes a Subscribe later. The value sent stays what was charged.
**Verified:** 294 Deno tests (4 new), `deno check`; the live code compared with the repository before the deploy differed only in this rule. After the deploy a real ₹1 trial was recorded at 08:08:06 UTC with 24 h of access. Not seen: a first ₹499 payment through the new code, or the event in Meta's Events Manager.
**Rollback:** blank the row (no deploy), or `../notes_app_live_functions_2026-12-29_before_meta_min.tar.gz`.
**Docs:** 10-analytics, AGENT_CONTEXT, TASK_LOG.

## 2026-12-29 — Weekly plan: real-money test switched on for one phone

**Request:** set up the test on the owner's test number (ends 0026).
**Changes (live settings only):** `on_demand_test_phones` = that number, `plan_period` = `week`, `weekly_amount` = `2` (test price), `on_demand_debits_url` set, `debit_cron_secret` made inside the database and never shown. `new_plan_percent` stays `0` and `new_plan_users_since` blank, so no other user is reachable.
**Verified:** `my_plan` gives the test number a week at ₹2 after ₹1, and 500 recent users today's monthly plan; the minute job gets 200 from `on-demand-debits`.
**Before any switch-on:** set `weekly_amount` back to `499` and blank `on_demand_test_phones`. Keep the URL and secret: without them no weekly mandate is ever debited.
**Seen 2026-12-29 (IST):** ₹1 trial paid 12:41 on the Play build with a week mandate at ₹2, access 24 h + 6 h; Cashfree accepted the pre-debit notice at 12:47:00, debit due 30 Dec 12:52.
**Still to see:** the ₹2 debit, a second one a day later, and that cancelling stops it.
**Docs:** TASK_LOG, AGENT_CONTEXT.

## 2026-12-29 — Weekly plan's server side deployed, switched off

**Request:** deploy it with the weekly plan switched off, and nothing else changing in production.
**Changes:** migration `20261216120000` applied in one transaction and recorded; `on-demand-debits` v1, `admin-source-config` v5, `cashfree-webhook` v10, `create-cashfree-subscription` v8, `verify-cashfree-subscription` v7 deployed. Before deploying, the live code was downloaded and compared with the repository, formatting removed: the only change that would reach monthly users was verify's new 403 `not_owner`, so for a PERIODIC mandate it now only logs `not_callers_mandate`.
**Verified:** 54 existing settings and all `webview_sources` rows have the same fingerprint before and after; `my_plan` gave 500 recent users today's plan (₹1, then ₹499 a month); functions keep their `verify_jwt`; unauthenticated calls are refused; the minute job sends nothing. Real payments after the deploy: a ₹1 trial recorded by the new webhook at 06:53:09 UTC, and at 07:02:45 one whose checkout was also created by the new code, both with trial status and 24 h of access; no weekly mandate. (No trial succeeded for 9.6 minutes in between; gaps of 8 to 12 minutes also happened on the days before.)
**Rollback:** redeploy from `../notes_app_live_functions_2026-12-29.tar.gz` (create and verify with JWT checking, webhook and admin with `--no-verify-jwt`); `select cron.unschedule('ghar-ai-on-demand-debits')`. The tables can stay.
**Docs:** ON_DEMAND_AND_WEEKLY_PLAN, AGENT_CONTEXT, TASK_LOG.

## 2026-12-29 — Percentage split for the weekly plan (code only)

**Request:** put 20 % of users on a ₹499 weekly plan without an app release; start with the split, in code only.
**Changes:** new private row `new_plan_percent` (seeded `0`), added to the unpushed migration `20261216120000` with `plan_percent` and `plan_bucket`, and used by `my_plan`; its twin `parsePercent`/`planBucket` in `_shared/plan_scheme.ts`; `create-cashfree-subscription` passes the user id. Tests in `plan_scheme.test.ts` and `supabase/tests/my_plan.sql`.
**Why:** a gate on "is this a new-plan user" keeps the cut-off, test phones, source overrides and prices as they were. Blank or a typo means 0, so a mistake never puts everyone on the week.
**Verified:** 290 Deno tests, `deno check` on every function, 30 admin preview tests, `flutter analyze`, 491 Flutter tests. All migrations applied in production's order to a throwaway local Supabase Postgres; `my_plan.sql` silent, and it fails when the bucket is broken on purpose. SQL and TypeScript gave the same bucket for 50,000 random ids (19.98 % under 20).
**Not done:** nothing pushed, deployed, switched on or committed. No real weekly payment made.
**Docs:** ON_DEMAND_AND_WEEKLY_PLAN, 09-deep-link-onboarding, AGENT_CONTEXT, TASK_LOG.

## 2026-12-29 — Trial price set to ₹1 for all users (backend only)

**Request:** change the trial from ₹3 to ₹1 for all users without an app release.
**Changes:** live `app_config.cashfree_trial_amount` `3` → `1` at 06:31 UTC (owner's go-ahead). No code, deploy, migration or release. That one row drives the amount Cashfree authorises (`create-cashfree-subscription`), the paywall price in every released app version, trial classification (Cashfree marks the authorisation `AUTH`, so a ₹3 checkout already open stays a trial) and Meta StartTrial's value. Source rows `reelo`/`cleanwire` inherit it; `buddhiai` was already `1`.
**Verified:** the first ₹1 trial on this Cashfree account succeeded at 06:33 UTC; four ₹1 trials succeeded in the first three minutes, each profile `trial` with 24 h access.
**Not done:** the Play listing (`store/play/en|hi/full_description.txt`) and `website/` refund, cancellation and shipping pages still say ₹3 (the cancellation page also still says ₹299). Rollback: set the row back to `3`.
**Docs:** TASK_LOG, AGENT_CONTEXT.

## 2026-12-21 — Tracker tab checked after relinkFormulas

**Request:** "done, ran relinkFormulas, check the tracker tab".
**Verified:** through the sheet's gviz CSV, `GA_Daily_Marketing_Tracker` lists 15–20 Dec newest first with the BE tab's numbers (sign-ups, trials, S1, percentages, revenue). Raw Data GA's Meta T2S / Google T2S compute. There are no error cells in the three GA tabs, and CA / CW / RL are identical to the first read. Not checkable yet: BE G (spend lookup) and CAC / CPL / ROAS, because no spend is typed.
**Docs updated:** MARKETING_TRACKER.md, TASK_LOG, AGENT_CONTEXT.
**Follow-ups:** after the first spend is typed in Raw Data GA, check BE G and the tracker's CAC / CPL / ROAS.

## 2026-12-21 — Marketing tracker connected; tracker-tab formula fix

**Request:** the owner gave the web app URL and secret: "set the secret and complete the remaining work".
**Changes:** live `app_config.marketing_tracker_url` and `marketing_tracker_secret` set (private; URL matches the Apps Script allowlist; written from a temporary SQL file, not echoed). History sent with `push_marketing_tracker(2026-12-15, yesterday)`. `ghar_tracker_receiver.gs`: `setupTabs` now inserts all three tabs before writing formulas; new `relinkFormulas` re-enters only the GA tabs' formula cells. Three new receiver tests (16 total).
**Verified:** reply `200 {"ok":true,"appended":6,...}`. The sheet export, compared day by day with `marketing_tracker_rows`, matches on BE A:F and N, both percentages, and Raw Data GA E:H; Revenue = 0.82 × N; no error cells. CA / CW / RL tabs identical to the first read (md5 of A1:Z1000). Found: `GA_Daily_Marketing_Tracker` empty (also via the gviz CSV), with a formula identical to RL's. Cause: written before `BE_data_GA_Daily` existed. 16 node tests pass; the old build order fails the new ordering test.
**Docs updated:** MARKETING_TRACKER.md (status, setup note, test count), TASK_LOG, AGENT_CONTEXT.
**Follow-ups:** owner: paste the updated script, run `relinkFormulas`, deploy a new version. Then re-check the tracker tab and, once a spend is typed, BE column G.

## 2026-12-21 — Ghar AI tabs for the daily marketing tracker

**Request:** create the same report as the existing tabs of "CashAlert: Daily Marketing Tracker" for Ghar AI, in new tabs, without changing the existing ones; analyse and plan first. Owner then: "yes go ahead, start from 15 Dec we'll do in same way as we already done in cashalert app" (also the go-ahead to switch on `pg_cron` and `pg_net`).
**Analysis:** the sheet (read through its public export) has three tabs per app (CA, CW, RL): a newest-first tracker of formulas, a backend tab whose A:F and N come from the app's database, and a raw tab with hand-typed spend. Reelo's port (`Video Editor-login/docs/marketing-tracker.md`) holds the definitions; CashAlert's raw-data receiver adds Meta / Google trials and subs. Ghar AI's `profiles` and `subscription_payments` have the same columns, and `profiles.install_source` already holds meta / google_ads.
**Changes:** migration `supabase/migrations/20261221120000_marketing_tracker.sql` (`marketing_tracker_rows` with the Meta / Google split and `phone_login_test_phones` excluded; `push_marketing_tracker`, floor 2026-12-15, Apps Script URL allowlist; private rows `marketing_tracker_url`/`_secret`; job `ghar-marketing-tracker` 09:10 IST); test `supabase/tests/marketing_tracker.sql`; receiver `supabase/reports/ghar_tracker_receiver.gs` (writes only `BE_data_GA_Daily` A:F,N and `Raw Data GA` A,E:H; `setupTabs` builds the three tabs from RL's / CA's layout because the Sheets connector was disconnected) and `ghar_tracker_receiver.test.mjs`.
**Verified:** migration + test in a rolled-back transaction on production: passed, and a deliberately wrong expectation failed; afterwards neither extension existed. Applied alone in one transaction; `migration repair` could not connect (direct DB connection times out), so the history row was inserted with `db query`. On production after applying: the test passes; pg_cron 1.6.4, pg_net 0.20.4; job active at `40 3 * * *`; both rows private and blank; `push_marketing_tracker()` returns null; anon/authenticated cannot execute either function. Receiver: 13 node tests pass; moving the raw columns by one fails 6. Rows for 15–20 Dec equal an independent dry-run query. The sheet was not written (no access).
**Docs updated:** new `docs/MARKETING_TRACKER.md`; `docs/README.md` (index and update table), `docs/09-deep-link-onboarding.md` (the two `app_config` rows), TASK_LOG, AGENT_CONTEXT.
**Follow-ups:** owner: create and deploy the Apps Script, run `setupTabs` and `setup`, fill both rows, send the history (MARKETING_TRACKER.md, Setup). Then check the sheet against `marketing_tracker_rows`. Type Meta / Google spend into `Raw Data GA`.

## 2026-12-18 — All work committed

**Request:** "commit all the changes".
**Changes:** one commit on `feat/ad-attribution` with every change since `094d82d` (177 files). Not pushed.
**Verified:** no secret files staged (`key.properties` and `*.jks` are gitignored); added lines scanned for API keys and private keys: none; no file over 1 MB.
**Docs updated:** TASK_LOG, AGENT_CONTEXT.
**Follow-ups:** push and open a pull request when the owner asks.

## 2026-12-18 — Number-only sign-in switched on (login_otp_required = false)

**Request:** "new release is live now turn off the login_with_otp".
**Changes:** live `app_config.login_otp_required` `true` → `false` (`supabase db query --linked`). No code change. Release 1.0.10+11 is live on Play (owner).
**Why:** owner's decision 2026-12-17; the app holds no confidential data. Accepted risk: anyone who types a number signs in as it (07-known-issues).
**Verified:** row reads `false`; `phone-login` `number` action for the review number 9931133385 answers 409 `otp_required` (no SMS, no session). Not tried with an ordinary number (that would sign in a real person's account).
**Docs updated:** TASK_LOG, AGENT_CONTEXT, 07-known-issues, 09-deep-link-onboarding.
**Follow-ups:** undo by setting the row to `true`; no release needed.

## 2026-12-17 — Release 1.0.10+11 prepared for Play

**Request:** "now bump the version and prepare release build to upload on playstore".
**Changes:** `pubspec.yaml` version first bumped to 1.0.11+12, then set back to **1.0.10+11** on the owner's word: Play's latest is versionCode 10 (1.0.9), and the earlier 1.0.10+11 bundle (commit `094d82d`) was never uploaded, so 11 is the next code. Play listing corrected in `store/play/en|hi/full_description.txt`: price ₹299 → ₹499 (the live `cashfree_recurring_amount`), all 8 languages, choices and Vastu, 3D model, house pack PDF, "another design"; "do not cover vastu" removed (there is a Vastu option now). New `release_notes.txt` (en 319, hi 298 characters; limit 500).
**Built:** `build/app/outputs/bundle/release/app-release.aab`, 68.2 MB, sha256 `3a7ad98715733af2244d83a2e9b8dde9b61280fc99271015c8cf511d05b43825`, signed with the upload key (SHA-256 `C3:40:52:4B…`); versionName 1.0.10, versionCode 11, target and compile SDK 36. Also a release APK of the same code.
**Verified:** `flutter analyze` clean; 491 Flutter tests, 281 Deno `_shared` tests, 30 admin preview tests pass; `deno check` clean on the five app-facing functions; every function the app calls is live; the live webhook matches the code except the on-demand parts. **Not verified:** this exact build on the phone (the test phone disconnected; the previous release build of the same code ran on it).
**Owner before upload:** upload `website/` (live privacy policy is the 2026-12-15 copy); paste the listing text and release notes; Data safety for Firebase Analytics and the advertising ID; new screenshots (the current ones show the 2026-12-14 design); commit the code. Weekly/on-demand stays off.
**Docs:** AGENT_CONTEXT, this log; `store/play/` listing text.

## 2026-12-17 — Settings screen redesigned

**Request:** design the Settings screen on the redesign artifact; then "i have make some changed at profile screen check once and then implement". The owner's edit removed the "Your plan" card; the rest of board 3b stayed.
**Changes:**
- [profile_screen.dart](../../lib/screens/profile_screen.dart) rewritten: title "Settings"; account card (masked number, "Signed in with your mobile number", Premium pill for stage `web` only); tiles for plans left today and plots saved; one card of rows (Language, Help: call or WhatsApp, Email us, Terms and policies) with two bottom sheets; Log out (`profile_logout_button`) and "Ghar AI · Version …" at the foot.
- The number: new [signed_in_phone.dart](../../lib/models/signed_in_phone.dart) reads the `phone` claim of the saved access token (no server change) and masks it; `signedInPhoneProvider`.
- The About sheet (`lib/widgets/about_bottom_sheet.dart`) deleted; its constants moved to [app_info.dart](../../lib/models/app_info.dart) (also used by the house pack), with the WhatsApp link `wa.me/917483533385`.
- 7 new ARB keys in 8 languages (two ICU plurals for the tile labels); TRANSLATIONS_REVIEW regenerated.
- Tests: `signed_in_phone_test.dart` (4); the About test replaced by two Settings tests (review number: no Premium, both sheets, links do not crash; subscriber: Premium).
**Verified:** `flutter analyze` clean; 491 tests pass; `review_account.yaml` check-syntax OK. Release build on the test phone, review number: "+91 99311 •••85", 0 plans left, 17 plots saved, the help sheet. **Not verified:** that +91 74835 33385 has WhatsApp.
**Docs:** 02-architecture, 03-app-flow, 08-e2e-testing, AGENT_CONTEXT, TRANSLATIONS_REVIEW, this log.

## 2026-12-17 — Live theme colour and login slides changed for the redesign

**Request:** "set theme_color to #4A2BC2 and clear the login slides".
**Changes (live `app_config`, one transaction):** `theme_color` `#6D28D9` → `#4A2BC2`; `login_slide_images` blanked (row kept, public). It was `https://pub-1e181b2f93f74a72b95dedf4e7fc86f3.r2.dev/conVid/evos/01_plan.jpg|…/02_form.jpg|…/03_cost.jpg|…/04_breakdown.jpg` (same folder); put that back to undo. `login_slide_titles` was already blank. No `webview_sources` row has slides; `reelo`, `cleanwire` keep their own `theme_color`.
**Effect:** a blank row splits to no slides, so the new app shows the violet sign-in header; released versions show their older no-carousel layout. Sign-in and paywall now use the home's violet.
**Verified:** rows read back; on the test phone (release build, cold start after log-out) the number screen shows the violet header in `#4A2BC2`. The test phone is now signed out.
**Docs:** 07-known-issues, AGENT_CONTEXT, this log.

## 2026-12-17 — Redesign built into the app, with automatic code fill from the SMS

**Request:** "yes build the redesign in the app with auto OTP fill" (the "Ghar AI redesign" artifact: sign-in, code screen 2b, home, plan, 3D, paywall 6D).
**Changes:**
- Theme: [theme.dart](../../lib/theme.dart) holds the design tokens (paper `#F7F5F1`, white cards, ink `#16131F`, muted `#6B6577`, line `#E7E2EA`, violet `#4A2BC2`, marigold) in `appColorScheme`/`buildAppTheme`; `BrandShell` uses the same theme with the backend's `theme_color`, now exactly that colour. Default `seedColor` `#4A2BC2` (app and `admin/preview/resolve.js`). Chip label style without a colour made chip text white: removed.
- Code screen ([otp_screen.dart](../../lib/screens/onboarding/otp_screen.dart)): SMS icon tile, "Sent by SMS to … · Change" (`otp_change_number`), white boxes, "We fill it in for you when the SMS arrives", "Didn't get it? Resend code in 0:24".
- Automatic code fill: Android SMS User Consent API. Kotlin [SmsCodeChannel.kt](../../android/app/src/main/kotlin/com/spacewire/evos/smscode/SmsCodeChannel.kt) (receiver for `SMS_RETRIEVED_ACTION`, starts only Play services' own consent sheet, takes the six digits), `MainActivity` wiring (`onActivityResult`, dispose), Gradle `play-services-auth-api-phone:18.1.0`; Dart [sms_code_service.dart](../../lib/services/sms_code_service.dart) and `smsCodeReaderProvider`. Starts when the code screen opens and after each resend, stops when it closes; a code arriving fills the boxes and verifies.
- Sign-in ([phone_screen.dart](../../lib/screens/onboarding/phone_screen.dart)): without backend slides, a violet header (welcome, "Your house plan, ready in a minute", pitch) and three tiles; the header shrinks while the keyboard is open. With slides, the carousel layout stays. White number field.
- Home ([house_home_screen.dart](../../lib/house/house_home_screen.dart), [house_choices_editor.dart](../../lib/house/house_choices_editor.dart)): "1 · Your plot" and "2 · Your home" cards, bedroom stepper, pills, extra tiles, Vastu switch, "More options" fold (quality, toilets, scope), buttons pinned at the bottom, marigold quota pill. Shared segment track in [house_widgets.dart](../../lib/house/house_widgets.dart).
- Plan screen ([house_result_screen.dart](../../lib/house/house_result_screen.dart)): plot-size title with a Share pill, tabs Plan / 3D / Cost on the track, ink floor pills, drawing in a white card, "Another design" and "Change choices" side by side; dark "House pack for your builder" card with a marigold Send on the 3D tab.
- Paywall ([paywall_screen.dart](../../lib/screens/onboarding/paywall_screen.dart)) as 6D: white, no brand header, square picture with a violet shadow, 26 px heading, ₹ 30 / 3 at 92 px with a marigold underline, three perk tiles (new ARB keys), framed "Paying with PhonePe" row, ink pill pay button, AutoPay line kept. Admin preview mirrored (`screens.js`, `preview.css`, `theme.js`, `resolve.js`, `app_texts.js` perks; test compares perks with the ARBs).
- 21 new ARB keys in all 8 languages (OTP words, sign-in header, home sections, pack card, perks). Translations need the native-speaker check with the rest.
- Privacy policy: a line on the one-message SMS consent (not uploaded).
- Tests: new [sms_autofill_test.dart](../../test/sms_autofill_test.dart) (6); harness `FakeSmsReader`; tests updated for the stepper, the "More options" fold, the moved paywall pieces and below-the-fold buttons.
**Verified:** `flutter analyze` clean; 486 Flutter tests pass; admin preview 30 Deno tests pass; Maestro `check-syntax` OK on both flows. Release APK on the test phone (live backend): home, sign-in (carousel, live slides), code screen with the review number (listener started, no errors in logcat), sign-in, History, plan tab and 3D tab seen. The paywall was checked in a widget-test render with real fonts (the review number skips it). **Not verified:** a real SMS and Android's consent sheet; the paywall on a phone.
**Owner:** set live `theme_color` to `#4A2BC2` so sign-in and paywall match the home (rule 17b); clear `login_slide_images` if the new sign-in header should show instead of the carousel.
**Docs:** 01-overview, 02-architecture, 03-app-flow, 07-known-issues, 08-e2e-testing, ADMIN_PANEL_GUIDE, AGENT_CONTEXT, TRANSLATIONS_REVIEW (regenerated), this log; `website/privacy-policy.html`.

## 2026-12-17 — "1 plans left today" fixed in all 8 languages

**Request:** "fix the 1 plans left today wording".
**Changes:** `housePlansLeft` is an ICU plural (`{n, plural, =1{...} other{...}}`, int `n`) in all 8 ARBs, so the singular is right in every language (e.g. "1 plan left today", "आज 1 नक्शा बाकी", "இன்று 1 வரைபடம் மீதம்"). `HouseStrings.plansLeft` is now a function `plansLeft(int)`; the home chip calls it rather than replacing `{n}`.
**Verified:** `flutter analyze` clean; 480 Flutter tests (new: one plan left reads as one; English 1 and 2). Release build installed on the owner's phone.
**Docs updated:** this entry, `AGENT_CONTEXT.md` (count).

## 2026-12-17 — Planner: pooja and toilet placement fixed (not deployed)

**Request:** "it's still doing very bad mistakes ... pooja space after there is store space ... use the architect skills" (the owner's 30×40 G+1 plan: a store reached through the pooja room, the pooja room beside the stairs and parking, and the toilet between the kitchen and the dining room).
**Changes (all in `_shared/`):**
- `house_v2_blocks.ts`:
  - `poojaBlock` is a pooja room alone (narrow column only); the pooja + store shape where the store opened off the pooja room is gone;
  - `diningBlock(commonToilet, pooja)` offers a pooja corner of the dining room, `stack(pooja, store)` beside it, both opening off the dining room.
- `house_v2_program.ts`: passes `choices.pooja` to the dining block.
- `house_plan_v2.ts` scoring:
  - pooja sharing a wall with a toilet or the stairs +90;
  - a toilet sharing a wall with the kitchen, dining or pooja room +35;
  - a second pooja room +300;
  - a floor with a bedroom but no toilet +1000.
- Tests:
  - new: nothing opens off a pooja room (exactly one door); every floor with a bedroom has a toilet (24 plots × G..G+2);
  - the Vastu kitchen test now runs without a pooja room (on 30×40 the pooja corner and a south-east kitchen do not both fit; the asked-for room wins and the miss is noted).
- `tool/plans_v2_preview/make.ts`: the before/after sheet is dropped (its old planner is deleted).

**Verified:** Deno `_shared` 281 pass; pictures regenerated (30×40 and 20×40 checked by eye).
**Trade-off:** 30×40 G+1 with 4 bedrooms and a car notes "no room for the pooja room".
**Deployed** (owner: "yes deploy it"): `house-generate` v10. The live v9 differed only in `house_plan_v2.ts`, `house_v2_blocks.ts` and `house_v2_program.ts`. GET → 405, no token → 401.
**Docs updated:** this entry, `AGENT_CONTEXT.md` (Deno count).

## 2026-12-17 — No-AI planner deployed; new build on the owner's phone

**Request:** "yes deploy it and install on my phone".
**Checked first:**
- `house_sessions.program` is jsonb, and `naksha_source` allows `rules`; `house_rates` has 9 rows.
- The live v8 differs from ours only by the removal of the AI caller (and comments in `house_types.ts`); sign-in, subscription, settings and inputs are identical.

**Done:**
- `house-generate` v9 deployed (GET → 405; no token → 401; other functions unchanged).
- Migration `20261217150000` applied alone, then `migration repair`: the OpenRouter rows are gone; `20261216120000` is still unapplied.
- Release build installed on the owner's phone (`-r`, review account).

**Verified live, end to end on the phone:** 30×40 G+1 with 3 bedrooms and 1 car. The plan came from v2 ("Design 1 of 168", living and parking at the front, a passage, the kitchen beside the dining room). Stored `program` has version 2, bedrooms 3, 168 variants, 0 notes, `naksha_source` `rules`.
**Live data:** the review account's plan count for today was reset to 0 for the owner's own test (owner's instruction).
**Seen, not fixed:** the English "1 plans left today" plural (an older string).
**Docs updated:** this entry, `AGENT_CONTEXT.md`.

## 2026-12-17 — No-AI planner connected to the server and the app; AI removed (not deployed)

**Request:** "polish further first, then connect to the app" (no subagents).
**Server:**
- `house_service.ts` calls `planV2(inputs, choices)` and stores a `PlanRecord` {version 2, choices, variant, variants, notes} in `house_sessions.program`; `publicSession` adds `plan`.
- `naksha` takes `choices`; `regenerate` takes `choices` (back to design 0) or `another: true` (the next design). A typed `changes` from older apps answers 503 `changes_unavailable`.
- A plan made on a costed plot re-costs it; `costOf(inputs, rates, plannedSqft)` uses the plan's built-up area.
- `house-generate` no longer builds an AI caller.
- Deleted: `house_ai.ts`, `house_ai_openrouter.ts`, `house_layout.ts`, `house_program.ts` and their tests.
- New migration `20261217150000_remove_house_ai.sql` (not pushed).

**App:**
- Models `PlanChoices`, `PlanNote`, `PlanInfo`; `HouseForm.choices`; `HouseSession.plan`.
- Backend `makeNaksha(..., choices)` and `changeNaksha(id, {choices})`; the test-mode fake and the harness are updated.
- New `house_choices_editor.dart` (Auto plus each option; ids `house_choice_<key>_<value>`) replaces the notes field on the home form and the typed change sheet.
- Result screen: `house_change_button` makes another design; the new `house_change_choices_button` opens the choices sheet; plan notes and "Design n of total" are shown.
- `HouseStrings.l`, `noteText`, `vastuRule` and the choice labels; 41 new ARB keys in 8 languages; 7 wishes-era keys removed.
- 3D: `kOpenGround` (no walls; no upper-floor slab; the roof is per built top-floor room with a parapet on the outer edges).
- House pack: the room table leaves out open ground and passages.

**Website:** the privacy policy's AI section is replaced (OpenRouter removed, dated December 17, 2026); the FAQ now describes choices. Not uploaded.
**Verified:**
- `flutter analyze` clean; 479 Flutter tests; Deno `_shared` 279 (the AI and packer tests went with their code); `deno check` on all functions; admin preview 30; Maestro `check-syntax` OK.

**Not verified:** on a phone or against a server (the live `house-generate` v8 is still the AI-era one; a new app build sending choices to it would have `another`/`choices` refused).
**Docs updated:** this entry, `AGENT_CONTEXT.md` (rules 29 and 30, current state), `10-analytics.md`, `MIXPANEL_EVENTS_GUIDE.md`.

## 2026-12-17 — No-AI planner v2, round 4: polish (not live)

**Request:** "polish further first, then connect to the app".
**Changes:**
- `house_plan_v2.ts`:
  - tandem 2-car parking (≥ 30 ft deep) costs +60, so two single spaces side by side win where two columns are free;
  - a kitchen not sharing a wall with the dining room costs +70 (was +40).
- `house_v2_choices.ts`: villa plots (≥ 3,000 sq ft) default to a study.

**Result:**
- 100×50 and 50×80 G+1 get side-by-side parking and a study upstairs;
- 100×50 has its kitchen next to the dining room;
- 45×70 G+2 gets side-by-side parking.

**Verified:** Deno `_shared` 328 pass; pictures regenerated.
**Docs updated:** this entry.

## 2026-12-17 — No-AI planner v2, round 3: wide plots (not live)

**Request:** "fix the weak points first, start with wide plots" (no subagents).
**Changes:**
- **`house_v2_frames.ts`:** on plots 48 ft and wider the house is centred, the leftover width split into a lawn on each side; spans and mirrors are adjusted.
- **`house_v2_choices.ts`:** plots of 3,000 sq ft and more default to 2-car parking.
- **`house_plan_v2.ts`:**
  - such plots with floors above keep a second bedroom on the ground (`VILLA_SQFT`);
  - full-depth side lawns are not counted as open-space fragments;
  - the score keeps its parts, and a new `debugScores()` export is for tuning.
- **`house_v2_sizes.ts`:** the lounge may be 20 ft long, like the living room it stands over. Without this, every wide G+1 candidate failed.

**Result (pictures regenerated in the scratchpad `plans_v2/`):**
- 60×40 and 70×35 G read as villas: F5, 20 ft living in the middle, bedroom wings, side lawns.
- 50×50 and 100×50 G+1 get a centred house with side lawns and all bedrooms.
- 40×60 has 2 garden pieces instead of 3.
- 20×40 G+1 with a car has no ground bedroom: the car takes the depth, which is a real trade-off the parking choice decides.

**Still weak:**
- 40×60 has 2-car tandem parking 14×32 and a small kitchen at the back;
- 100×50 is a 32 ft house on a 100 ft plot (F5 loses because 5 bedrooms leave its upper floor mostly terrace).

**Verified:** Deno `_shared` 328 pass; `deno lint` clean on the planner.
**Docs updated:** this entry.

## 2026-12-17 — No-AI planner v2: step 1 built, then a second round from the owner's review (not live)

**Request:** "start building"; then, after the first pictures, "go ahead with the next round and dont use subagents".
**Step 1:** a new planner, `_shared/house_plan_v2.ts` plus `house_v2_*.ts` (templates F1/F2/F3/F5 by width, a size table, a passage, open space, Vastu, variants, `planProblems` guarantees). Tests `house_plan_v2.test.ts` (24 test plots). Picture tool `tool/plans_v2_preview/`. Not wired into `house-generate`.
**Round 2 (by me, no subagents):**
- `house_v2_blocks.ts`: each store, utility or dress in a shape costs 5, so they appear only where needed.
- `house_plan_v2.ts` scoring:
  - stairs at the back +45;
  - kitchen not sharing a wall with the dining room +40;
  - each extra open piece +25;
  - each small room +8.
- `house_v2_sizes.ts`:
  - kitchen preferred 9 × 10.5;
  - living and lounge up to 20 ft long;
  - stairs up to 10 ft wide;
  - passages from 3 ft (3.5 preferred).
- `house_v2_frames.ts`: plots 48 ft and wider get wider halls and spans (the bays stay ≤ 14 ft; 16 ft bays lost bedrooms).
- `house_v2_choices.ts`: 500 sq ft per default bedroom.
- **Key fix:** for 20 ft G+1 plots the F2 template could never place its stairs (a 10 ft bay was too wide for 8 ft stairs; the 6.5 ft service column too narrow), so 20 × 40 G+1 always fell back to F1. It now gets F2 with car parking and the stairs at the front.

**Verified:** Deno `_shared` 328 pass; the pictures are regenerated in the scratchpad `plans_v2/`.
**Still weak:**
- wide plots (100 × 50, 50 × 80) get a house about 30 ft wide and a big garden; they need a wide or courtyard template;
- 40 × 60 has fragmented garden strips;
- 20 × 40 G+1 has no ground-floor bedroom.

**Docs updated:** this entry. The plan doc's "As built" covers round 1; round 2 is logged here.

## 2026-12-17 — Plan: better house plans with no AI (not built)

**Request:** "the results are not good and one more thing can be remove this costing completely just like 3D model".
**Found:**
- All 142 live plans came from the rules (`naksha_source = rules`); the AI was never used.
- The poor shapes come from `house_program.ts` weights (shares, not sizes) and the band packer (`house_layout.ts`), which stretches rooms to fill the plot: a 100×50 plot got 30×38 bedrooms and a 57×12 living room. There is no passage, no open space and no Vastu.

**Changes:** new `docs/HOUSE_PLAN_V2_PLAN.md`:
- real room size limits, templates by plot width, leftover space as open space, a passage, Vastu, free variations and a 25-plot test set;
- typed wishes replaced by choices (8 languages);
- the AI removed (code, the OpenRouter rows, the privacy lines);
- decisions D-1 to D-5.

No code was changed.
**Docs updated:** the plan, `docs/README.md` index, this entry.

## 2026-12-17 — Realistic-picture clean-up done in production

**Request:** "yes do the clean-up steps".
**Done, in this order:**
1. Removed the one test picture through the Storage API (`supabase storage rm ... --experimental --yes`).
2. Deployed `house-generate` v8 without render, first, so that the live v7 never ran against dropped columns. v8 equals v6 except for the equivalent `hasAccess`/`dailyLimit` refactor; all `_shared` files it uses equal v6's. Smoke tests: GET → 405, no token → 401.
3. Applied migration `20261217140000` ALONE in one transaction, then `migration repair`. The database may not remove rows from `storage.buckets` on hosted Supabase, so the empty bucket was removed with `supabase storage rm -r ss:///house-renders --yes`.

**Verified live:**
- No render rows, table, columns, functions or bucket remain (the only bucket is `evos`).
- The plan functions are intact; all 62 `plan` usage rows are kept; the only usage row removed was the 1 render row.
- History: `20261216120000` is still unapplied; `20261217120000`, `130000` and `140000` are applied.
- Today: 77 plans by 33 users.

**Not seen:** a real plan through v8 in the minutes after the deploy (no new plots in 15 minutes). v8 is v6's code.
**Docs updated:** this entry, `AGENT_CONTEXT.md`.

## 2026-12-17 — AI realistic picture removed; "House pack" PDF added

**Request:** "i dont like the picture ... export the 3d model and user can see or show to his builder and mystry ... remove the feature of realistic picture". The owner chose "PDF house pack".
**Done live:** `house_3d_enabled` set to `false` at once (kill switch). One picture was ever made (≈ ₹3.3).
**Code (uncommitted):**
- **Removed:** the render card, backend calls, models, errors, analytics and ARB keys; `RemoteConfig.house3dEnabled` and its admin mirror; the server `render`/`render_quota` (they now answer 400 `invalid_request`); `openRouterPicture`; `_shared/house_render*.ts` and their tests (backup in the scratchpad `render_backup/render_files.tgz`); the privacy policy line (the file equals HEAD again).
- **New migration `20261217140000_remove_house_render.sql`** (NOT pushed): drops the render functions, `house_render_days`, the `house_sessions` render columns and the 4 rows, and non-plan `house_usage` rows. It keeps `house_usage.kind` and the key, and drops the empty bucket only.
- **House pack:** `house_pack_button` on the Plan and 3D tabs makes `GharAI_<pincode>_<w>x<l>.pdf` and shares it as `application/pdf`.
  - Pages are drawn by Flutter (`house_pack_pages.dart`; Indic scripts shaped correctly), rasterised at 1240×1754 and written by our own PDF writer (`house_pdf.dart`, no new dependency).
  - Pages: a cover with the front 3D view, two more sides, one per floor (2D plan, 3D inside, room table) and the cost.
  - Event `House Pack Shared`.
- **Cost tab:** an overflow at 360 dp with text size 2 is fixed.

**Verified:**
- `flutter analyze` clean; 478 Flutter tests; 287 Deno tests; `deno check` on all 9 functions; admin preview 30.
- On the owner's phone (release, live): a G+1 100×50 plan gave a 5-page PDF named `GharAI_560058_100x50.pdf`; the share sheet opened; the print preview showed correct pages 4 and 5.

**Not done yet (needs the owner's go-ahead):**
1. empty the `house-renders` bucket (1 object);
2. apply `20261217140000` alone;
3. deploy `house-generate` without render.

Until then the live v7 still has the render branch, but it answers 403 `render_disabled` because the switch is off.
**Docs updated:** this entry, `AGENT_CONTEXT.md`; the agent updated `HOUSE_3D_PLAN`, 02, 03, 07, 08, 09, 10, `MIXPANEL_EVENTS_GUIDE`, `TRANSLATIONS_REVIEW` and `README`.

## 2026-12-17 — AI realistic picture deployed; switch ON for the owner's test

**Request:** "yes deploy it, and i want to test myself".
**Checked first:**
- Live `house_usage` key was (user_id, day); none of the new objects existed; the OpenRouter key is set; 32 users had made 76 plans today.
- The downloaded live `house-generate` differs only by the render code and equivalent refactors (`hasAccess` hoisted, `dailyLimit` gains a fallback). `house_service.ts`, layout and cost are unchanged; `isProfileAccessActive` and `isTestPhone` are identical.

**Done:**
- Migration `20261217130000` applied ALONE in one transaction, then `migration repair`. `20261216120000` is still unapplied.
- `supabase/tests/house_render.sql` ran on live inside its own rollback: passed, nothing left.
- `house-generate` deployed as v7.
- `house_3d_enabled` set to `true`; released app versions never read it (`git grep` on HEAD: 0 files).
- The release build is on the owner's phone (`-r`, the review account still signed in).

**Verified live:**
- The key is (user_id, day, kind); today's 76 plans are all `plan`, unchanged.
- The rows are as seeded; the bucket is private (10 MB); the 6 quota functions are not executable by anon or authenticated; 0 storage policies.
- GET → 405; `render` without a token → 401; the other functions' versions are unchanged.

**Undo:** set `house_3d_enabled` back to `false` (the kill switch).
**Not yet seen:** a real picture (the owner is testing).
**Docs updated:** this entry, `AGENT_CONTEXT.md`.

## 2026-12-17 — AI realistic picture built (step 2 of HOUSE_3D_PLAN.md), reviewed; not pushed or deployed

**Request:** "now build the AI realistic picture step 2".
**Built:**
- **Server:**
  - `house-generate` actions `render` and `render_quota`.
  - `_shared/house_render*.ts`: a port of the outside 3D view, kept in parity with the Dart model by a fixture both test suites read; a pure-TS rasteriser and PNG encoder; a prompt built by code; the rules.
  - `openRouterPicture` in `house_ai_openrouter.ts`: OpenRouter Images API `POST /api/v1/images`, `google/gemini-2.5-flash-image`, ≈ $0.039 a picture.
- **Migration `20261217130000_house_render.sql`** (not pushed):
  - `house_usage.kind` with key (user_id, day, kind); the plan functions are unchanged in behaviour;
  - `house_render_days` (the global count);
  - `house_take_render_quota` (returns `left_today` and `charged_day`), `house_return_render_quota(user, day)`, `house_render_quota_used`;
  - `house_sessions.render_path`, `render_hash`, `render_started_at`;
  - a private bucket `house-renders`;
  - rows `house_3d_enabled` = false, limit 2, cap 300, the model.
- **App:** a render card on the 3D tab, 12 new words in 8 languages, analytics `House Render *`, and a privacy policy line (not uploaded).

**Security review:** no critical or high findings. Fixed:
- MEDIUM: a double tap paid twice; now one render per plot at a time, 409 `render_in_progress`;
- LOW: the refund goes to the day that was charged;
- LOW: the provider's image is size-capped and its host allow-listed;
- LOW: `render_quota` checks the flag and access, and answers a clean 503 before the migration.

Owner decisions (listed in the plan and in 07): about 150 trial accounts could drain the 300 cap; files are not deleted with an account. Live storage has 0 policies on `storage.objects` (checked read-only), so the new bucket is reachable only by the server.
**Verified:**
- `flutter analyze` clean; 475 Flutter tests; 342 Deno tests; `deno check` on all 9 functions.
- The migration ran twice and its SQL test passed on a local Postgres.

**Not verified:** a real Gemini call (shape fidelity, cost, time), the function on Supabase Edge, anything on a phone.
**Docs updated:** this entry, `AGENT_CONTEXT.md`; the agent updated `HOUSE_3D_PLAN`, 02, 03, 07, 08, 09, 10, `MIXPANEL_EVENTS_GUIDE`, `TRANSLATIONS_REVIEW` and `website/privacy-policy.html`.

## 2026-12-17 — Free 3D house model built (step 1 of HOUSE_3D_PLAN.md), tested on the owner's phone

**Request:** "yes go with your suggestions, start building the free 3D model first"; then "run the review test and send screenshots" and "reset the limit for test number and continue".
**Built (app only, no server, no AI, no new package; uncommitted, not released):**
- `house_3d_model.dart`: the plan → boxes (walls with door and window gaps, slabs, stairs, parapet, roof; 10 ft floors).
- `house_3d_view.dart`: our own painter, back-to-front faces, a light, orbit, pinch and double-tap.
- A 3D tab beside Plan and Cost: Inside (dollhouse, names) or Outside; floors G / G+1 / All; sharing as a PNG.
- New ARB keys `house3d*` in 8 languages.
- Event `House 3D Viewed`.
- Details in the plan's "As built (step 1)".

**Fixed after the phone test (tests first):**
1. Outside now starts at a lower angle (`House3dCamera.outsidePitch` 0.5; `startFor(mode)` sets each mode's start and double-tap reset), so the front shows instead of mostly the roof.
2. Room names in 3D never break inside a word: new `roomLabelWordsFit` in `naksha_view.dart` (shared with `roomLabelFontSize`), and a name that cannot fit even at the smallest size is left out.

A drag in Outside seemed to switch back to Inside. That was my blind fixed-position taps: tapping by element, 5 of 5 rounds kept Outside. A widget test now guards it.
**Live change (owner's instruction):** `house_usage` for the review account (`855b9ba3…`), day 2026-12-17, `used` 3 → 0, so the test could make plans. Undo: set it back to 3.
**Verified:**
- `flutter analyze` clean; 456 Flutter tests.
- On the owner's phone (release build, live backend, review number): a G+1 plan. Seen: Inside per floor and All, turning, Outside before and after the fix.

**Docs updated:** this entry, `AGENT_CONTEXT.md`; the agent updated 03, 07, 08, 10, `MIXPANEL_EVENTS_GUIDE`, `TRANSLATIONS_REVIEW`, `README` and the plan.

## 2026-12-17 — Plan for a 3D house model with a daily limit (not built)

**Request:** "implement 3d model design feature with backend limit how many user can create 3d model in a day before to implement anything first plan this feature implementation with minimum ai costing and with best results".
**Found:** every plan is already exact 3D-ready geometry (`Naksha`: rooms in feet per floor, plus doors), so the model needs no AI.
**Changes:** new `docs/HOUSE_3D_PLAN.md`:
- a free 3D "dollhouse" model drawn on the phone by our own painter (no AI, no WebView, no new library);
- an optional AI realistic picture: one Gemini 2.5 Flash Image call via the existing OpenRouter key (≈ ₹3.3), guided by a render the server makes itself, cached per design;
- backend rows `house_3d_enabled`, `house_render_daily_limit` (2), `house_render_global_daily_cap` (300 ≈ ₹1,000/day max) and `house_render_model`;
- decisions D-1 to D-5.

No code was changed.
**Docs updated:** the plan, `docs/README.md` index, this entry.

## 2026-12-17 — "Paying with" row with real UPI app icons (like AutoPay Alert)

**Request:** "all payment options will show just same like other apps like autopay alert with app icons". The owner chose the "Paying with" row layout.
**Changes:**
- `UpiAppIcons.kt` (new, ported from AutoPay Alert): each UPI app's launcher icon as a 192 px PNG, or null.
- `PaymentsChannel.kt`: the list carries `icon` and is built off the main thread; a failure gives an empty list.
- `UpiApp.icon` (optional).
- Paywall: the row `paywall_upi_selector` above Pay Now shows the icon (else a letter, else a ₹ mark), "Paying with" (new ARB `payingWith`, 8 languages) and the app's name, with a chevron.
  - Tapping it opens the sheet: real icons, the selected app first and ticked.
  - Pay Now pays directly with the selected app (the last pick, else the first installed). The sheet opens on Pay Now only when there is no app.
- Processing screen: shows the UPI app's icon.
- Admin preview: mirrored.
- Maestro `onboarding.yaml`: checks the row.
- Docs: 08, 09, 10, `TRANSLATIONS_REVIEW` (Hinglish and Malayalam "Paying with" need a native check).

**Verified:**
- `flutter analyze` clean; 410 Flutter tests; admin preview 30.
- Release build installed on the owner's phone (`-r`).

**Found on the phone:** Paytm (10.84.11) is installed, but it disables its own `UPIDeeplinkActivity` and `UpiMandateDeepLinkActivity` until UPI is set up inside Paytm. Nothing on the phone answers `upi://pay` or `upi://mandate`, so the row rightly shows "Select UPI app". This is not an app bug; the release app before today showed the same. The real icons have not been seen on a device yet.
**Docs updated:** this entry, `AGENT_CONTEXT.md` (test count).

## 2026-12-17 — Paywall price larger and the offer centred

**Request:** "3 rupee can be more bigger and centerlized its looking odd".
**Changes:**
- `paywall_screen.dart`: the scrolling part is now a `CustomScrollView` with `SliverFillRemaining(hasScrollBody: false)`. The title and price block (`paywall_offer`) sits between two `Spacer`s, so it is centred in the room between the picture and the pay button, and the page still scrolls when it doesn't fit.
- `_Price`: the amount is 96 px, weight 800 (`paywall_price_amount`; it was `displayLarge`, 57), with a smaller raised ₹ (0.46×); `FittedBox` keeps a longer amount on one line.
- The admin preview is mirrored (`.pw-offer` with `margin: auto`, `.pw-amount` 96 px, `.pw-rupee`); not viewed in a browser.
- Tests: new centring test (360 dp); two tests read the amount by key, because "₹" and "3" are separate texts now.

**Verified:**
- `flutter analyze` clean; 402 Flutter tests; admin preview 30.
- The release build is on the owner's phone (installed with `-r`, so their data is kept) and a screenshot was checked.

**Docs updated:** this entry, `AGENT_CONTEXT.md` (test count).

## 2026-12-17 — Paywall simplified to one offer (Makaan AI's structure); live title rows deleted

**Request:** "we need to keep our paywall very simple as makaan Ai app"; then "yes blank the title rows too".
**Makaan AI's paywall** (read through the accessibility tree; it blocks screenshots): name, picture, "Unlock …", a big price, one "Pay Now ₹1" button, "then ₹999/month · Cancel anytime", Terms · Privacy. Only the structure was taken: none of its words, assets or colours.
**Changes (app, uncommitted, not released):**
- `paywall_screen.dart`:
  - scrolling part: brand header, a larger picture, the title, the big trial price, the test-mode notice;
  - pinned foot: one full-width `paywall_try_now_button` "Pay Now {trial}", the one-line AutoPay statement "then {recurring}/month (or /week) by UPI AutoPay · Cancel anytime", then Terms · Privacy.
- **Removed from the screen:** `_Features` (rows still parsed) and the UPI selector bar `_PayBar`/`paywall_upi_selector`. One UPI app pays directly; two or more open the sheet (the last pick first and ticked); none shows what to install.
- **New ARB keys:** `paywallUnlock` "Unlock {app}" and `paywallPayNow`. `autoPayMonth`/`autoPayWeek` were shortened (they keep "UPI AutoPay" and the period, rule 16).
- **Title rule:** with no `paywall_title_prefix`/`suffix`, the title is "Unlock <app>".
- **`paywall_cta_text`** accepts `{trial}`/`{recurring}`.
- **Admin preview and form:** mirrored.
- **Maestro:** `onboarding.yaml` asserts "Pay Now", "/month by UPI AutoPay" and no selector.
- **Docs:** 08, 09, 10, `ADMIN_PANEL_GUIDE`, `MIXPANEL_EVENTS_GUIDE`, `TRANSLATIONS_REVIEW`.

**Live change (owner's go-ahead):** deleted `app_config` rows `paywall_title_prefix`='1-Day' and `paywall_title_suffix`='Trial' (both public). They were DELETED, not blanked: every released app version falls back to its built-in '1-Day'/'Trial' when a row is missing (checked in commits 03e91a3, bb2ef68, 5cc6768, 094d82d), while a blank row would hide its title. Restore: `insert into public.app_config (key,value,is_public) values ('paywall_title_prefix','1-Day',true),('paywall_title_suffix','Trial',true);`. No `webview_sources` row sets a title or CTA.
**Found, not changed:** live `cashfree_recurring_amount` is now **499** (it was 299 on 2026-12-16). Payment records switch from 299 to 499 at about 06:00 UTC on 2026-12-17. Checkout builds its plan from the same row, so the price shown and the price charged agree. Asked the owner whether this was intended.
**Verified:**
- `flutter analyze` clean; 401 Flutter tests; admin preview 30.
- On the test phone (test-mode build seeded with the live public rows): the paywall in all 8 languages, and Maestro `onboarding`.
- Release build back on the phone; Maestro `review_account` passed against live.

**Docs updated:** this entry, `AGENT_CONTEXT.md`.

## 2026-12-17 — Number-only sign-in switch deployed (switch still ON = codes as before)

**Request:** "deploy the function and database migration but before that make sure nothing else change in production".
**Checked first:**
- `db push` would also have pushed the unrelated on-demand migration `20261216120000`.
- The live `phone-login` (downloaded) differs from ours only by the `number` action and the moved account lookup. `app_config.ts` gains only on-demand helpers it doesn't call.
- Live state matched the migration's assumptions: the constraint name; sessions only `otp`/`test`/`exchange` (1,178); `phone_login_cleanup()` the same apart from the added line; none of the new objects or rows existed.

**Done:**
- Migration `20261217120000` applied ALONE, in one transaction (`supabase db query --linked -f`, wrapped in begin/commit), then recorded with `supabase migration repair --status applied 20261217120000`.
- `phone-login` deployed as v6 (`deno check` first).

**Verified live:**
- Rows: `login_otp_required` = `true` (public), the limits 30 / 5000 (private).
- `login_attempts` has RLS on; anon and authenticated have no access; the check allows `number`.
- Smoke tests:
  - GET → 405;
  - `number` with any number → 409 `otp_required` (switch on), the review number → 409, a bad number → 400 `invalid_phone`, an unknown action → 400;
  - 0 attempts recorded.
- Maestro `review_account` on the test phone passed against live, through `send`/`verify` and the moved account lookup.
- Real users kept signing in with codes (12 `otp` sessions in 10 minutes).
- No other function changed version; `20261216120000` is still NOT applied.

**Next for the owner:** set `login_otp_required` to `false` to turn on number-only sign-in. Only the app built from this code shows "Continue"; app versions already out keep asking for a code.
**Note:** remote history now has `20261217` before `20261216`, so pushing the on-demand migration later needs `supabase db push --include-all` (it applies only that one).
**Docs updated:** this entry, `AGENT_CONTEXT.md`.

## 2026-12-17 — Backend switch: sign in with the mobile number alone (no OTP), like PDF AI

**Request:** "add the backend config to on or off otp verification ... user can be login without otp verification just entering mobile number i already done this in PDF AI app"; then "keep it same as PDF AI, no middle option".
**Changes:** ported from SpacePdf (`login_otp_required`, DESIGN §2.3).
- **Migration `20261217120000_login_by_number.sql`** (not pushed):
  - rows `login_otp_required` (public, seeded `true`, i.e. today's behaviour), `phone_login_number_ip_per_hour` (30) and `phone_login_number_new_per_hour` (5000);
  - table `login_attempts` (no phone, no user; service role only);
  - function `phone_login_number_attempt` (one lock over the counts and the insert);
  - `login_sessions.method` allows `number`;
  - cleanup extended.
- **New `phone-login` action `number`** (`_shared/phone_login_number.ts`), with account lookup shared with `verify` (`_shared/phone_login_account.ts`):
  - the review number and the test phones always get 409 `otp_required`;
  - any value but the word `false` means a code is required.
- **App:**
  - `RemoteConfig.loginOtpRequired`;
  - the phone screen's button says Continue (`continueLabel`) when the switch is off;
  - `PhoneLogin.signInWithNumber` falls back to the code screen on `otp_required`, `invalid_request` (an older server), `network_limit` or `busy`;
  - the review number is always routed to its code.
- **Analytics:** `OTP Verified`/`OTP Verify Failed` gain `method` (`otp`/`number`); Firebase uses `phone_number` for a number sign-in.
- **Admin preview:** mirrors the switch.
- **Maestro:** `review_account.yaml` taps the button by id.
- **Docs:** 03, 07 (accepted risk), 08, 09, 10, Mixpanel guide.

**Review:** a security review found no critical or high issues; the review number cannot get in without its code in any format, and the switch fails safe. MEDIUM fixed: a limit refusal now falls back to the code screen instead of locking out users who share a carrier address. LOW, left as is: a missing network address shares one bucket (Supabase always sets it); a failed account creation still counts toward the limits; one lock serialises number sign-ins.
**Verified:**
- `flutter analyze` clean; 396 Flutter tests; 287 Deno tests; `deno check` on all functions; admin preview 28 pass.
- The migration ran twice and a SQL test passed on a local Postgres (rolled back).
- Maestro `review_account` passed on the test phone (release build, live backend, switch absent, so the code path).

**Not verified:** a number sign-in against a server (not deployed).
**Owner, to switch it on:**
1. Push the migration.
2. `deno check`, then deploy `phone-login`.
3. Set `login_otp_required` to `false`.

To switch it off: set it to `true` (no release needed).
**Docs updated:** listed above, plus this entry and `AGENT_CONTEXT.md`.

## 2026-12-16 — Phone test of the 8-language app; three layout fixes

**Request:** "first test everything on connected phone" (test phone SM-M127G, 720×1600, 360 dp).
**Tested on the phone:**
- **Release build installed as an update** over a release 1.0.9 that was signed in on the live paywall.
  - No language screen; Hindi by default.
  - While loading: spinner, Try Now disabled.
  - Then `my_plan` (not deployed) failed over to today's ₹3 / ₹299 monthly display with the Hindi AutoPay sentence.
  - The live English rows `paywall_features` (and the title) override the translations, as designed.
- **Fresh install (data cleared), release build, live backend:**
  - Language screen first.
  - Mobile-number screen in all 8 languages.
  - Review number in Tamil: code screen, home, a real plan from live `house-generate` with Tamil room names and the engineer note, then the cost.
  - Settings → Language → Malayalam switches the whole app at once (Settings, home, History, the saved plan).
  - The plan drawn in all 8 languages.
- **Test-mode debug build (after uninstalling the release; owner agreed):**
  - Paywall in all 8 languages, with the test-mode notice.
  - Simulated payment in Malayalam: the processing screen, then home.
  - Maestro `review_account` and `onboarding` both pass.

**Found and fixed (tests first):**
1. **Plan drawing broke long words mid-word** (Tamil, Malayalam). New `roomLabelFontSize` in `naksha_view.dart` shrinks the room-name font until the longest word fits (min 5.5); test `test/naksha_label_test.dart`. Re-checked on the phone in all 8 languages.
2. **Try Now was cut with "…"** in Telugu, Tamil and Malayalam. The label now shrinks to fit (`FittedBox` scaleDown, padding 20) in `paywall_screen.dart`. The admin preview is mirrored: `.fit` plus `fitText()` in `preview.js`, `.cta` padding 20 and max 50 % (not viewed in a browser). Tests in `language_paywall_flow_test.dart` (te/ta/ml/kn at 360 dp). Re-checked on the phone.
3. **Malayalam "Standard" broke inside its build-quality segment.** The label now shrinks to one line (`house_home_screen.dart`); test in `house_flow_test.dart`.

**Flow fix:** `onboarding.yaml` asserted the make-plan button visible without scrolling; it is below the fold at 360 dp, so the flow now scrolls to it. This was a flow mistake, not an app one.
**Not tested on the phone:**
- The weekly/on-demand paywall: the server is not deployed and test mode always shows legacy; covered by widget tests.
- A real SMS or a real payment.

**Left on the phone:** a release build of this uncommitted code (1.0.10, versionCode 11), signed out. The earlier signed-in account must sign in again by SMS.
**Verified:** `flutter analyze` clean; 380 Flutter tests; admin preview 27 pass; Maestro 2/2 on the phone.
**Docs updated:** this entry, `AGENT_CONTEXT.md`.
**Follow-ups:**
- Bump the version before any release. This code shares 1.0.10+11 with the QA-checked bundle (sha256 `a0e49424…`, still intact) that is ready for Play.
- Optional: the language screen's title and button could follow the tapped card (Kisan Bhai's do not).

## 2026-12-16 — On-demand weekly/monthly mandates and an 8-language app built (not deployed, not released)

**Request:** "yes start building both parts" of `docs/ON_DEMAND_AND_WEEKLY_PLAN.md`.
**Changes:**
- **Server (Part A):** on-demand engine ported from Clean Wire, period-aware.
  - Code: `_shared/plan_scheme.ts`, `on_demand.ts`, `debit_retry.ts`, `on-demand-debits`.
  - Migration `20261216120000_on_demand_weekly.sql`: tables, views, the `my_plan` RPC, `webview_sources.plan_period`, a cron job and settings rows, all off. `monthly_amount` is blank, so it follows `cashfree_recurring_amount`; `weekly_amount` is 499.
  - Checkout guard: `shown_period`/`shown_amount` must match the server's plan, else 409 `plan_changed`. With no `shown_period`, today's PERIODIC path runs unchanged.
  - Webhook and verify record on-demand payments by period, once.
  - `verify-cashfree-subscription` refuses another user's mandate (403 `not_owner`; this hole predated the work).
  - The webhook signature is now compared in constant time.
- **App (Part B):**
  - Kisan Bhai-style language screen first on a fresh install. 8 languages, ARB `gen-l10n` (`lib/l10n`, 208 keys), `app_language_v1`, the old `house_language_v1` migrated, Settings uses the same screen.
  - Per-language paywall rows `<key>_<code>`; weekly/monthly AutoPay sentences by period.
  - `fetchMyPlan` (2 tries, then the legacy display); the paywall sends `shown_period`/`shown_amount`/`language` only for an on-demand plan; 409 `plan_changed` shows a message and refetches.
  - New event `Language Selected`; `House Language Changed` removed; `plan_period`/`language` on paywall and checkout events.
  - Admin preview and form mirrored (`plan_period`, language and plan pickers).
  - Maestro flows tap `language_card_en`, then `language_continue`.
  - `docs/TRANSLATIONS_REVIEW.md` for native-speaker review.

**Why:** owner's decisions D-1 to D-7 (see the plan).
**Verified:**
- `flutter analyze`: clean.
- `flutter test`: 372 pass.
- Deno `_shared`: 266 pass.
- `deno check`: all 9 functions clean.
- Admin preview: 27 pass (`deno test --allow-read admin/preview/resolve.test.js`).
- Maestro `check-syntax`: OK on both flows.
- Debug test-mode APK builds.
- The migration ran twice cleanly, and `supabase/tests/my_plan.sql` passed, on a local Postgres container.

Two reviews (security on the server, Flutter on the app) found nothing critical. All HIGH and MEDIUM findings are fixed:
- the mandate-owner check;
- the legacy `shown_*` guard;
- blank `monthly_amount`;
- the ladder ignores stale declines and has a month span;
- amounts rounded to 2 decimals;
- `search_path` includes `pg_temp`;
- the cron secret is checked first;
- a final Cashfree read before `timed_out`;
- the price is hidden while the plan reloads;
- `my_plan` is retried once;
- `intl` pinned.

**Not verified:** anything on a phone, live, or with real money. Not deployed or pushed; the app is not released; nothing committed.
**Docs updated:** the plan (status and "As built"), `10-analytics.md`, `MIXPANEL_EVENTS_GUIDE.md`, `03-app-flow.md`, `06-conventions.md`, `08-e2e-testing.md`, `09-deep-link-onboarding.md`, new `TRANSLATIONS_REVIEW.md`, `AGENT_CONTEXT.md`, this entry.
**Follow-ups:**
- Native-speaker check of the translations.
- The owner's switch-on steps (plan section 8).
- Version bump and release 1.0.11.
- Owner's calls: a ₹1 ladder try buys a full period; mandate rows are deleted with the user; a plain English paywall row beats the translations.
- The overdue-debit alert is not built.

## 2026-12-16 — Plan updated with the owner's decisions, 8 languages added (not built)

**Request:** the owner answered D-1 to D-7: weekly ₹3 trial and then ₹499 a week, set from the backend; the same Cashfree account as Clean Wire, with controlled payments on; new users only; the retry ladder set from the backend; a language screen like Kisan Bhai's, with the paywall in the chosen language (all 8 of Kisan Bhai's languages); one plan on the paywall at a time; no server-side Firebase purchase.
**Changes:** `docs/ON_DEMAND_AND_WEEKLY_PLAN.md` rewritten in two parts:
- **A, server:** a new-user cut-off `new_plan_users_since` against `profiles.created_at`, as CashAlert does; the AutoPay sentence per period and per language; the guard now checks the period the app says it showed (`shown_period`), so old app versions always get monthly.
- **B, app release 1.0.11:** a language screen before sign-in; every screen in ARB files (`gen-l10n`) in 8 languages; paywall rows per language with fallback; the admin preview mirrored.

No code was changed.
**Docs:** the plan, `AGENT_CONTEXT.md` current state, this entry.

## 2026-12-16 — On-demand and weekly plan revalidated (not built)

**Request:** recheck the plan against the requirements and make it the best way to do it.
**Found:** 91 % of first monthly debits fail (59 of 65; trial to paid 8 %), so the retry ladder and a weekly price are the levers, and on-demand is what makes them possible (Clean Wire measured no gain from on-demand alone). Clean Wire (`../Clenio`) runs the same engine live, Cashfree only, in our code family, probably on the same Cashfree account; AutoPay Alert (the owner's reference) has the settings design but no proven debit; the paywall's price and AutoPay sentence already come from the backend, per source, in every app version out.
**Changes:** `docs/ON_DEMAND_AND_WEEKLY_PLAN.md` rewritten: engine from Clean Wire, settings from AutoPay Alert (one `plan_period` switch plus presets copied by a trigger), weekly timing from CashAlert; no app release needed; a server guard against weekly charges shown as monthly; decisions D-1 to D-7; estimate 2–3 days.
**Docs:** the plan, this entry.

## 2026-12-16 — Plan for on-demand mandates and a weekly plan (not built)

**Request:** confirm whether the plan period (monthly/weekly) is set from the backend and whether mandates are on-demand, like CashAlert; then write the plan.
**Found:** neither. Mandates are `PERIODIC` (Cashfree debits by its dashboard plan `cashfree_plan_id`); one month per paid debit is hard-coded (`monthlyEndsAt`, `resolvePlanType`, inline plan `MONTH`).
**Changes:** new `docs/ON_DEMAND_AND_WEEKLY_PLAN.md` (decisions D-1 to D-7, design ported from CashAlert's T-143/T-152/T-153/T-159, order of work with every switch off until tested, risks, estimate). No code.
**Docs:** `docs/README.md` index, `AGENT_CONTEXT.md` current state, this entry.

## 2026-12-16 — Final QA for release 1.0.10+11 (not uploaded)

**Request:** a full QA review before uploading to Play, with nothing changing in production.
**Checked:** `flutter analyze` clean; 326 Flutter, 168 Deno and 20 admin-preview tests pass; `deno check` clean on all 8 functions. Production: `supabase migration list` shows all 15 local migrations applied; every live function downloaded one by one and diffed with the repository: only comment lines differ (older `meta-install-referrer`, `sms-hook`, `admin-source-config` deployments use an older `app_config.ts` they do not need changed), so the release needs no deploy, push or setting change. Live settings read (secrets masked): `phone_login_enabled` true, `cashfree_environment` production, trial 3 / recurring 299, `house_daily_limit` 3, OpenRouter key set, `update_min_version_code` 0. Production busy and working on 2026-12-16: 465 own-login sessions, 12 successful trials, 23 plots. Paywall screenshot on the test phone with live settings: correct (AutoPay sentence, ₹3 then ₹299, four features, old UPI bar). Version moved to `1.0.10+11` (valid whether or not 1.0.9+10 was uploaded). Bundle built: upload key `C3:40:52…`, versionCode 11, targetSdk 36, new Firebase app id inside and old one not, no RECORD_AUDIO; sha256 `a0e49424f9df0e80e7ed3e3468b680c523bf404ceb9e73fa171e99ab044c2f56`.
**Found:** the live website's privacy policy lacks the Google Analytics for Firebase lines (upload `website/privacy-policy.html`). Owner's live choices unchanged: `house_rates` still the migration's placeholder rates; `plan_name` still `Evos Premium Monthly`. Known small bugs unchanged (sign-in number row at 320 dp and text size 2, "1 plans left", offline shown as a server error).
**Docs:** `AGENT_CONTEXT.md`, `store/play/README.md`, this entry.

## 2026-12-16 — Google Analytics for Firebase in the app (not released, seen on the test phone)

**Request:** send the app's events to Firebase too, in project `notes-f36b3`; the trial as a start-trial event, not a purchase, like Meta.
**Changes:** `firebase_analytics` 12.6.0 pinned with the other FlutterFire packages (same release, iOS SDK 12.19.0). New `lib/services/firebase_events.dart` (Firebase names and limits). `analytics.dart`: every `_track` also sends `firebaseEvent`; `sign_up`/`login`, `begin_checkout`, `start_trial` (real trials only); `firebaseUser` set on a verified code, cleared on sign-out; `MethodChannelAnalyticsClient` sends `firebase*` methods to the plugin, skipped before `Firebase.initializeApp`. New `android/app/src/main/res/values/firebase_config.xml` (google_app_id etc., read by Analytics at process start) with `test/firebase_config_test.dart` keeping it equal to `DefaultFirebaseOptions.android`. Test `Recorder` gained `firebaseEvents`, `firebaseParameters`, `firebaseUserIds`; `otherMethods` leaves Firebase out.
**Why:** the Firebase Android SDK records nothing, not even `first_open`, without `google_app_id` in the resources; the google-services plugin stays out (rule 9).
**Verified:** `flutter analyze` clean, 326 tests pass (13 new). The owner registered `com.spacewire.evos` in `notes-f36b3` (`1:686456708333:android:d9dbcdaaba8921efe700e4`, set in `firebase_options.dart` and `firebase_config.xml`); Google's measurement config answers 200 for it (analytics linked). Release APK installed over 1.0.8 on the test phone with `debug.firebase.analytics.app` set: logcat shows measurement enabled for that app id, `first_open`, `session_start`, `screen_view`, `paywall_viewed`, `ga_campaign` (google-play / organic), upload HTTP 204. Not yet seen: `sign_up`/`login`, `begin_checkout`, `start_trial` on a device. **Open:** no server-side Firebase event (monthly debit).
**Docs:** `10-analytics.md` (new Firebase section), `AGENT_CONTEXT.md` (rules 8, 9, test count, file table, current state), `website/privacy-policy.html` (Google Analytics for Firebase; not uploaded).

## 2026-12-16 — Meta server event: Subscribe on the first monthly debit (deployed, v9)

**Request:** replace the server-side Meta `Purchase` with `Subscribe`, sent only when the first subscription payment is done; the amount is whatever the backend charges.
**Changes:** `_shared/meta_capi.ts`: event name `Subscribe`, functions renamed `sendMetaSubscribeEvent`/`trackMetaSubscribe`, new `isFirstMonthlyPayment` (any other successful monthly row for the user, on any mandate; a failed read returns null and sends nothing). `cashfree-webhook`: sends it only for the user's first monthly debit, with the amount Cashfree charged (configured recurring amount as fallback) instead of the fixed config amount. Comments in `analytics.dart`, `attribution_service.dart`, `AnalyticsChannel.kt`, `app_config.ts`. App-side Meta events unchanged (`StartTrial` for the trial).
**Why:** owner's decision. "First subscription payment" read as the first monthly debit, since the trial already goes to Meta as `StartTrial`.
**Verified:** `deno test` `_shared/` 168 pass (3 new), `deno check` on `cashfree-webhook` clean, `flutter analyze` clean. **Deployed 2026-12-16 on the owner's go-ahead: `cashfree-webhook` v9** (verify_jwt false). Before deploying, the live v8 was downloaded and diffed: the only differences were this change and the phone-login lines in `app_config.ts` (already live in the payment functions); `subscription_payments` columns checked (7 successful monthly debits by 6 users so far, so their renewals send nothing). After: GET 405, unsigned POST 401. Not yet seen: a real first monthly debit sending `Subscribe`.
**Docs:** `10-analytics.md`, `09-deep-link-onboarding.md`, `MIXPANEL_EVENTS_GUIDE.md`, `AGENT_CONTEXT.md` (rule 20, file table, Deno count).

## 2026-12-15 — Website rewritten for Ghar AI (not uploaded)

**Request:** update the website for Ghar AI.
**Changes:** `website/`: home page (features, three steps, FAQ, two real app screenshots), privacy policy (form contents, wishes to OpenRouter and the model's provider, every processor), terms (plans are first sketches, costs estimates, 3 plans a day), delete-data, contact (phone added), refund, cancellation, shipping and 404 for what the app sells now; new icons from the Ghar AI artwork; `css/styles.css` (screenshot phone in place of the drawn notes list); `?v=20261215` on every page; `.htaccess` comment.
**Verified:** every internal link and image exists; no "Evos" or notes wording left; home page rendered at 1280 and 375 px wide and looked at.
**Docs updated:** 07, AGENT_CONTEXT, `store/play/README.md`, this log.
**Follow-ups:** the owner uploads `website/` (including `.htaccess`). The cost screenshot was left out because its amount comes from placeholder rates.

## 2026-12-15 — Release bundle 1.0.9+10 (not uploaded)

**Request:** the release app bundle for the Play Store.
**Changes:** none in code; the owner had already set `1.0.9+10` in `pubspec.yaml`. Version line in `store/play/README.md`.
**Verified:** `flutter analyze` clean, 313 tests pass, `flutter build appbundle` succeeded (63.8 MB); signature valid, upload key `C3:40:52…`, package `com.spacewire.evos`, label Ghar AI. This exact bundle was not installed on a phone; the release APK of the same code was (as 1.0.8+9).
**Docs updated:** AGENT_CONTEXT, `store/play/README.md`, this log.
**Follow-ups:** upload; the blockers in `store/play/README.md`; the OpenRouter key is still blank.

## 2026-12-15 — House plans' AI through OpenRouter

**Request:** use an OpenRouter key for the AI, the same as CashAlert's udhaar parsing, managed from the backend.
**Changes:** `_shared/house_ai_openrouter.ts` (and its test) replaces `house_ai_claude.ts`; `house-generate` reads the private rows `openrouter_api_key` and `openrouter_model` (default `google/gemini-2.5-flash`, strict JSON schema); migration `20261215120000_house_openrouter.sql` adds them and removes the two unused Anthropic rows while blank.
**Why:** CashAlert's row names and request shape, without its function-secret fallback. The refund rule (rule 30) is kept: an unusable answer is a paid call, an outage is not.
**Verified:** `deno check` on `house-generate`; 165 Deno tests (13 new). Not verified: a real OpenRouter call.
**Docs updated:** 05, 07, 09, AGENT_CONTEXT, this log.
**Live (2026-12-15, owner's instruction):** migration pushed, `house-generate` v6 deployed; seen: both rows private, key blank, model set, the two old rows gone, 401 without a token.
**Follow-ups:** the owner's key, then one real plan with wishes and one change.

## 2026-12-15 — Paywall features with icons, old bottom bar back

**Request:** 3 or 4 features with matching icons; UPI app and CTA as before.
**Changes:** `_PayBar` is the old row again (UPI app left, "Try Now" right, no price in it); the AutoPay sentence is under the price, the links under the badges, a payment error just above the bar. New default features and icons in `remote_config.dart`; new icon names `home`, `floor_plan`, `calculator`, `share`. Default icons apply only while the backend sends neither row. Admin preview, icon picker and form mirrored.
**Why:** the features name only what the app does today; changing a plan by text is left out because it needs the AI key.
**Verified:** see the commands in AGENT_CONTEXT; release APK on the test phone; admin preview rendered with the new features. The new features were not seen on the phone: the live rows still send the old three.
**Docs updated:** 08, 09, AGENT_CONTEXT, this log.
**Follow-ups:** live rows `paywall_features` and `paywall_feature_icons`, waiting for the owner.

## 2026-12-15 — Paywall layout like Makaan AI's

**Request:** make the paywall look the same as Makaan AI's. Their layout was followed; the words, colours and picture are Ghar AI's.
**Changes:** `paywall_screen.dart`: centred name, large picture card in the backend's shape (was a cropped 180 dp strip), title, large price, badges; pinned foot with the UPI app, one full-width button carrying the price, the payment error, the AutoPay sentence and legal links. A blank `paywall_title_badge` no longer draws a pill. `LegalLinkRow` takes its identifiers. `admin/preview/` (screens, resolve, CSS) and `admin/form.js` mirrored. Maestro flows select the button by identifier.
**Why:** kept from our own screen: the UPI app selector (our payment needs an app chosen) and the full AutoPay sentence, now always in sight by the button.
**Verified:** `flutter analyze` clean; 313 Flutter tests (6 new: order and sizes on a phone, 320x568 at text sizes 1, 1.5 and 2 with an error showing, badge, price in the button); 20 admin preview tests; both flows pass `check-syntax` only; release APK installed on the test phone and the paywall seen with live settings; the admin preview's paywall rendered and looked at. No payment was made.
**Docs updated:** 08, 09, AGENT_CONTEXT, this log.
**Follow-ups:** the sign-in number row overflows at 320 dp wide with text size 2 (found by a test, not fixed).

## 2026-12-14 — Paywall picture

**Request:** a paywall placeholder image like Makaan AI's. Their paywall blocks screen capture, so only its layout was seen (a square picture under the app name); the picture is our own.
**Changes:** `store/paywall/` (`paywall_hi.jpg`, `paywall_en.jpg`, 1080 x 1080, and `make.py`). Not uploaded, no live row changed.
**Follow-ups:** with a video set, `paywall_preview_image_url` shows only until it loads or if it fails; with no video the app crops the picture to a 180 dp strip. The live `paywall_video_url` is a "heybuddy" video.
**Docs updated:** this entry.

## 2026-12-14 — Play Store listing (text, feature graphic, screenshots)

**Request:** "generate playstore listing full content feature image, creative screenshots and descriptions"; "reset the limit for test number".
**Changes:** new `store/play/`: text, 7 screenshots and a feature graphic each in English and Hindi, Play Console answers (`README.md`), raw captures and the generator `src/make.py`. Live: the review account's `house_usage` for the day set to 0 (twice); two plots made on it.
**How:** real captures from the test phone, through a temporary side-by-side build (`com.spacewire.evos.shots`, since uninstalled; `build.gradle.kts` restored).
**Verified:** text within Play's limits; images 1080x1920 and 1024x500 without alpha. Nothing uploaded.
**Docs updated:** `docs/README.md`, `ai/AGENT_CONTEXT.md`, `store/play/README.md`.
**Follow-ups:** blockers listed in `store/play/README.md`: live privacy and delete-data pages still describe the notes app; placeholder rates show in the cost screenshots; alternative billing enrolment. "1 plans left today" is wrong English in the app.

## 2026-12-14 — house-generate requires a subscription

**Request:** "add the subscription check to house-generate but with test number user can generate".
**Changes:** `house_service.ts` (`hasAccess`, checked before anything is validated, spent or sent to the AI), `house-generate/index.ts` (login test phone, or `isProfileAccessActive` on the user's `profiles` row; a failed lookup is a 500, never a free pass). App: `HouseError.subscriptionRequired` (Hindi and English text) refreshes the stage, which shows the paywall. Deployed.
**Verified:** 152 Deno and 307 Flutter tests pass; `deno check` and analyze clean. Live: the review number made a plan and a cost; no token is 401. **Not seen live:** the 403 for a real unpaid user, or a paying user making a plan (no such account to sign in as). Release APK installed on the test phone.
**Docs updated:** 02, 05, 07, 09, `ai/AGENT_CONTEXT.md`.
**Follow-ups:** the check used the review account's last plan of the day (3 of 3).

## 2026-12-14 — Only the review number skips the paywall

**Request:** "paywall will skip only with test number 9931133385" (another number saw no paywall on the test phone).
**Cause:** the 2026-11-03 rule let any number skip it on an install with no tracked link; the test phone resolves as `google-play`.
**Changes:** `isDirectPlayInstall`, `directInstall`, `directInstallSignedIn` and `Direct Install Signed In` removed; a saved `notes` stage without `review` decodes to `web`, so phones let in earlier are checked with the server at the next start.
**Verified:** analyze clean; 306 Flutter tests pass (new: every install source gets the paywall; an old free phone gets it unless it has paid). Release APK installed on the test phone.
**Docs updated:** 01, 02, 03, 05, 07, 09, 10, `ai/AGENT_CONTEXT.md`.
**Follow-ups:** `house-generate` does not check for a subscription (07).

## 2026-12-14 — Ghar AI logo and all icons

**Request:** "generate a creative logo", then "use the G house logo and update all icons".
**Changes:** three concepts in `tool/app_icon/ghar_ai/`; the chosen one is `c_letter.svg`. `make_icons.sh` rewritten: one SVG source, drawn by headless Chrome, resized by `sips`. Adaptive icon is now two layers (gradient `drawable/ic_launcher_background.xml`, transparent foreground) plus a monochrome layer for themed icons; `values/colors.xml` no longer needed. All Android and iOS icons, the About logo (`assets/brand/ghar_ai_logo.png`), the Play 512 and backend 1024 copies regenerated. Old artwork kept in `tool/app_icon/buddhi_ai/`.
**Verified:** analyze clean, 309 tests pass; release APK installed on the test phone, icon and name "Ghar AI" seen in the app drawer; iOS 1024 has no alpha. Not seen: the themed icon (needs a launcher set to it), iOS, the About sheet on a phone.
**Docs updated:** 01, 03, 07, 09, `ai/AGENT_CONTEXT.md`.
**Follow-ups (owner):** live `app_logo_url` still shows the Buddhi AI logo on sign-in and paywall: host `ghar_ai_logo_1024.png` and set the row. Trademark check. Play listing icon.

## 2026-12-14 — App renamed Ghar AI

**Request:** "app name is now Ghar AI", "update it" (it was Buddhi AI).
**Changes:** launcher label (Android, iOS), the `MaterialApp` title and start-up error, the default `app_name` (`remote_config.dart`, mirrored in `admin/preview/resolve.js` and `admin/app.js`), the About row and sheet, the tests that assert the name. Docs: stale "login is off / phone run pending" statements corrected too.
**Why:** the package id `com.spacewire.evos` and the names in code stay: a Play package id cannot change.
**Verified:** `flutter analyze` clean; 309 Flutter tests and 20 admin preview tests pass; a release APK builds and `aapt2` shows the label `Ghar AI`. Not installed on the phone.
**Docs updated:** 01, 03, 07, 08, 09, README, `ai/AGENT_CONTEXT.md`.
**Follow-ups (owner):** the live `app_config.app_name` was then set to `Ghar AI` on the owner's instruction (was `Buddhi AI`; read back with the public key). Other live rows not changed (rule 17b): `app_logo_url` the Buddhi AI image, `plan_name` `Evos Premium Monthly`, the `buddhiai` source row `BuddhiAi`. Logo and launcher icon are still Buddhi AI's artwork: new artwork needed. Play listing and `website/` not renamed.

## 2026-12-14 — Phone run passes; test numbers get their own code limit; login switched on

**Request:** "fix this issue" (the review number locked out by the 5-codes-an-hour limit), after "go ahead to next steps".
**Changes:** `phone-login/index.ts`: a test number (no SMS is sent to it) may ask for 60 codes an hour and 200 a day instead of 5 and 10; ordinary numbers are unchanged, and a test number's requests still count towards the per-network limit and the hourly cap. Deployed (`phone-login` v2). Then, the phone run having passed, the live row `phone_login_enabled` was set to `true`.
**Verified:** `deno check` clean. `.maestro/flows/review_account.yaml` passed in full on the test phone (SM-M127G) with a release build against the live backend: sign-in with the review number, the home screen, a plan made by the server, its cost, a restart, log out. Screenshots: `build/e2e_plan.png`, `build/e2e_cost.png` (not looked at in this session: check the Hindi text and the drawing by eye). **Not verified:** a real SMS to an ordinary number through `phone-login` (now possible, the switch being on); no Deno test was added for the new limit.
**Docs updated:** this entry only. `ai/AGENT_CONTEXT.md` and docs 07 and 09 still say the login is off and the phone run is pending: correct them next session.
**Follow-ups:** sign in once with an ordinary number the owner owns, to see the SMS arrive; the open item below about a no-internet failure worded as a server fault; real rates; the Anthropic key; nothing is committed.

## 2026-12-14 — First run on the phone: review-number sign-in fails at "Send code" (OPEN)

**Request:** "go ahead to next steps" (run the app on the phone with the review number, then switch the login on).
**Changes:** a release APK of this code (1.0.8+9, real backend) was built and installed over the release build on the test phone (same key, no uninstall). `.maestro/flows/review_account.yaml` gained two `takeScreenshot` steps. **`phone_login_enabled` was NOT changed: it is still `false`**, because the phone test did not pass.
**Findings:** `review_account.yaml` on the phone: mobile-number screen, 9931133385, "Send code", then "Something went wrong on our side. Try again." instead of the code screen. No `login_otps` row was created for that attempt, so the server never accepted it. The same request made from the Mac with the app's own `FunctionsClient` (same URL, same publishable key, `apikey` header only) answers 200 with a challenge, and the 18-check run from the Mac passed. A second tap on the phone cleared the error and again made no row. So the fault is on the device's side of the call, in the release build or its network path (the phone is on Wi-Fi with IPv6 addresses; the Mac's calls were not checked for IPv4 or IPv6). **Not found yet.**
**Update, 22:43 IST:** the owner connected the phone to the internet (the first failure was the phone having no working connection, though the app worded it as a server fault rather than a network one: worth checking how a failed call is classified in a release build). The phone now reaches the server: the flow's "Send code" is answered with "Too many attempts", because today's testing used the review number's 5 codes an hour (5 of 10 a day; the first slot frees at 23:29 IST). IPv4 and IPv6 both reach the function from the Mac. So no fault is known in the login; the phone run is still to be completed after the limit clears. Note for the owner: the review number is under the same 5-an-hour, 10-a-day limit as any number, which a store reviewer or a tester can hit.
**Where to look next:** run a debug build against the real backend on the phone (`flutter run`, which prints `[evos] Backend call failed: ...`; it needs the release build uninstalled first) to see the status and body the phone gets; check whether `phone-login` fails for an IPv6 caller (`networkKey`, `hashIp`, the `ip_hash` passed to `phone_login_create_otp`) by calling it over IPv6 (`curl -6`); read the function's logs in the dashboard for the 22:36 and 22:39 IST calls on 2026-12-14.
**Docs updated:** this entry only.
**Follow-ups:** fix the above, re-run `review_account.yaml`, and only then set `phone_login_enabled` to `true`.

## 2026-12-14 — Login secret set (the right one); own login verified end to end on the live project

**Request:** a second value pasted by the owner.
**Changes:** the function secret `PHONE_LOGIN_JWT_SECRET` is set on the live project. Before setting, the value was checked locally: it verifies the HS256 signature of the project's own legacy `anon` and `service_role` keys, so it is this project's legacy JWT secret. Nothing else changed; `phone_login_enabled` is still `false`.
**Verified (live, with the review number, 18 checks, all as wanted):** an ordinary number is refused while the login is off (`disabled`); the review number signs in with no SMS; **the Data API accepts the token** (reads its own plot from `house_sessions`, `has_active_subscription` answers false, its own `profiles` row only); `login_sessions` and `house_rates` are refused (42501) and the private `app_config` rows are not returned; `house-generate` gives the quota and the cost; **the gateway accepts the token**: `create-cashfree-subscription` is reached and refuses the review number (`test_account`, 403), `verify-cashfree-subscription` is reached (404, nothing to verify); renewal works and the renewed token reads the database; after sign-out the renewal is refused (`session_revoked`) and the old token is refused by `house-generate`.
**Not verified:** a real SMS to an ordinary number (the login is off for them); the app itself on a phone; a real user's payment through the redeployed functions; a Claude call.
**Docs updated:** this entry, `ai/AGENT_CONTEXT.md`, `07-known-issues.md`, `09-deep-link-onboarding.md` (status lines).
**Follow-ups:** owner: both secret values were pasted into the chat, so they are in its transcript; the second is this project's live signing secret (never revoke it while this login is live). Next: run the app on a phone with the review number, then set `phone_login_enabled` to `true`; real rates; the Anthropic key.

## 2026-12-14 — Login secret: the value given was not this project's; set, tested, removed

**Request:** "you can set the secret", then a value pasted into the chat.
**Changes:** none left in place. `PHONE_LOGIN_JWT_SECRET` was set to the pasted value, an end-to-end check was run with the review number, and the secret was unset again when the check showed the value is wrong. `phone-login` answers `not_configured` again. Left on the live project by the check, all on the review account: one plot in `house_sessions` (a plan and a cost), today's `house_usage` at 1, one signed-out `login_sessions` row, one used `login_otps` row.
**Findings:** with the secret set, everything inside our functions worked on the live project for the first time: an ordinary number is refused while the login is off (`disabled`, no SMS); the review number gets a code with no SMS; a wrong code is `wrong_code`; the right code gives a session (`is_new_user` false: the review number already had an account); `house-generate` gave the quota, made a two-floor plan by the rules (`READY`, source `rules`), worked out its cost (2,400 sq ft x 1,900 = 45,60,000, ten heads), refused a change request with `changes_unavailable` (no AI key); renewal worked; sign-out worked, and after it both the renewal and the old token were refused. **But the platform rejected the token:** the Data API answered 401 `PGRST301` "No suitable key or wrong key type" and the gateway 401 `UNAUTHORIZED_LEGACY_JWT`. Checked locally: the pasted value does not verify the HS256 signature of this project's own legacy `anon` and `service_role` keys, so it is not this project's legacy JWT secret. It was removed at once: a login that signs with another key issues tokens nothing else here accepts, and if the value is another project's secret, tokens that project might.
**How to check a candidate before setting it:** the project's legacy `anon` key (`supabase projects api-keys`) is an HS256 JWT signed with the legacy secret; a candidate that verifies it is the right one.
**Docs updated:** this entry, `ai/AGENT_CONTEXT.md` (current state).
**Follow-ups:** owner: the real value is in the dashboard, Project Settings, JWT Keys, the legacy secret. If the project shows it as revoked, or has none, our own login cannot work as built (the Data API must trust the key that signs the session) and needs a decision. The pasted value is in this chat's transcript: if it is a live secret of another project, treat it as seen.

## 2026-12-14 — Backend of the house-plan change pushed and deployed

**Request:** "deploy the database and backend changes".
**Changes:** on the live project `sqvlgiqypqvjykczuhgz`: `supabase db push` applied `20261214120000_phone_login.sql` and `20261214130000_house_plans.sql` (the only two pending; dry run first); `supabase functions deploy` for `phone-login` (v1), `house-generate` (v1), `create-cashfree-subscription` (v4), `verify-cashfree-subscription` (v3). Migrations first: the functions' caller check uses `phone_login_session_alive`. No `app_config` value was edited beyond the rows the migrations add; `phone_login_enabled` is `false`.
**Why this is safe for the app versions already installed:** both migrations are additive; the two payment functions accept the tokens Supabase Auth issues exactly as before (checked in the function now, against the project's published ES256 key, then the session and the account), and with the login secret unset an HS256 token is still handed to Supabase Auth.
**Verified (live):** `migration list` shows all fourteen applied; five new tables with RLS on, one policy (`house_sessions` select own), `SELECT` on `house_sessions` the only grant to an app role, all twelve new functions closed to `anon` and `authenticated`, seven new rows all private, nine rates; `house_take_quota` 1, 2, -1 for a limit of 2, 1 after a refund, -1 for a limit of 0, in a block rolled back on purpose (no rows left: `house_usage`, `house_sessions`, `login_sessions` all empty); `phone-login`: 503 `not_configured` to a send, 405 to a GET; `house-generate`: 401 with no token and with the public key as bearer, 405 to a GET; both payment functions: 401 with no token, 401 `UNAUTHORIZED_LEGACY_JWT` from the gateway for a forged HS256 token; the JWKS has one ES256 key; `phone_login_session_alive` true for all 751 live Supabase sessions. **Not verified:** a real user's payment call through the redeployed functions; any sign-in through `phone-login` (the secret `PHONE_LOGIN_JWT_SECRET` is not set, and `supabase secrets set` is not the agent's to run); a plan through `house-generate`.
**Docs updated:** this entry, `ai/AGENT_CONTEXT.md` (current state), `02-architecture.md`, `07-known-issues.md`, `09-deep-link-onboarding.md` (status lines and the rollout list).
**Follow-ups:** owner: confirm the project still trusts a legacy JWT secret and set it as `PHONE_LOGIN_JWT_SECRET`; then the review-number test, `phone_login_enabled`, the rates, the Anthropic key. Worth one real check soon: on a phone with an installed, signed-in app version, tap Try Now as far as the UPI app list (and cancel), to see `create-cashfree-subscription` v4 accept a real user. The project has no `pg_cron`, so `phone_login_cleanup` is not scheduled. Rollback of the functions, if ever needed: redeploy the previous commit's two payment functions; the migrations' rollback SQL is in their headers.

## 2026-12-14 — House-plan home for everyone; notes, web page and voice bridge removed (Phases C to E; not released)

**Request:** the approved plan's app side: one home screen for everyone, a daily limit, Hindi-speaking users; remove the Buddhi AI web page and its voice bridge ("remove it").
**Changes:** *New, `lib/house/`:* `house_models.dart` (form, plan, cost, quota, `HouseFailure`; everything from the server read defensively), `house_providers.dart` (plots, quota, language, `HouseActions`), `house_home_screen.dart` (form and History tabs), `house_result_screen.dart` (the "being made" screen, Plan and Cost tabs, the change sheet, sharing through `houseShareProvider`), `naksha_view.dart` (the plan drawn by a `CustomPainter`, road at the bottom; `nakshaPng`), `house_strings.dart` (Hindi default, English), `house_sample.dart` (test-mode samples). *Changed:* `EvosBackend` gains `houseQuota`, `houseSessions`, `makeNaksha`, `changeNaksha`, `makeKharcha` (both implementations, both test fakes); `app_gate.dart` renders `HouseHomeScreen` for the stages `web` and `notes`; `profile_screen.dart` gets the language chooser in place of the "Notes" row and new log-out wording; `OnboardingStore` saves `house_language_v1`; `Analytics` gains eight `House *` events and loses `Web Page Viewed`, `Web Page Failed`, `Notes List Viewed`, `Note Editor Opened`; `pubspec.yaml` adds `share_plus`, drops `webview_flutter` and `webview_flutter_android`. *Server, found while building the screens:* `naksha` also takes `session_id`, to add a plan to a plot that only had a cost. *Removed:* the notes screens, `note_tile.dart`, `local_notes_store.dart` and its providers, `utils/format.dart`, `web_screen.dart`, `web_speech_bridge.dart`, the Kotlin `webspeech/` folder with its JUnit tests and dependency, `proguard-rules.pro`, `RECORD_AUDIO`, the microphone feature and the two speech `<queries>`; `MainActivity.kt` is back to the three channels. *Flows:* `.maestro/flows/onboarding.yaml` and `review_account.yaml` rewritten for the home.
**Why:** the stage names `web` and `notes` are kept because signed-in phones have them saved; renaming would sign those users out. The voice bridge had never been committed, so before deleting it a copy of every removed file was saved to `../notes_app_removed_2026-12-14.tar.gz` (25 entries, outside the repository). The plan is shared as a picture and the cost as text: the `pdf` package cannot shape Devanagari, so a PDF would have shown Hindi room names wrongly.
**Verified:** `flutter analyze` clean; `flutter test` 309 pass (12 model tests against a reply made by the server's own code, 22 widget tests of the house screens; 8 tests of removed screens and 12 of removed code deleted); `deno test` 150 pass; `deno check` clean on all eight functions; both Maestro flows pass `check-syntax`; a test-mode debug APK builds and `aapt2 dump permissions` no longer lists `RECORD_AUDIO`. The drawing was rendered to PNG from two server-made plans and looked at (door swings corrected to stay inside the plot). A widget test caught a real bug: when the sign-in ended mid-request the progress screen popped twice and removed the root; fixed. A Flutter reviewer agent then found, and these are fixed with tests: after a log-out the next person on the phone was shown the first person's plots and allowance (the two providers now start again whenever the home screen is left); a plan made while History had not loaded hid the older plots; a double tap could send two requests. Also fixed from that review: the shared picture's words were a quarter of the size they are read at (it is now drawn at phone size and enlarged four times); the drawing swallowed the page's scroll until pinched; form errors could be off screen; the result title could overflow at large text; the drawing is now read out room by room to a screen reader. **Not verified: any of it on a phone** (the test phone holds a release build; a debug build cannot replace it without uninstalling), the Maestro flows on a device, Hindi text as drawn by a real font, the share sheet.
**Docs updated:** `ai/AGENT_CONTEXT.md` (what the app is, the file table, rules 5, 6, 18, new 29 to 33, commands, current state), this log; the human docs (01, 02, 03, 05, 07, 08, 09, 10, the two guides) by the documentation agent.
**Follow-ups:** the owner's seven steps in AGENT_CONTEXT "Current state". No PDF export yet. The Play listing, `website/` and the privacy policy still describe a notes app and a web page with a microphone. The screens were written before their widget tests, not after. Left from the Flutter review: the quality selector may clip at 320 dp with very large text; a 401 on reading the plots does not send the user to sign-in (the next request that makes something does).

## 2026-12-14 — House-plan backend (Phase B; not pushed, not deployed)

**Request:** the approved plan's backend: a floor plan ("naksha") and a building cost ("kharcha") for a plot, a daily limit of 3, the AI key to come later.
**Changes:** all new. Shared modules in `supabase/functions/_shared/`: `house_types.ts`, `house_inputs.ts` (form rules), `house_program.ts` (the rooms a plot gets by rule), `house_layout.ts` (the packer: bands of rooms front to back, small rooms in a column or boxed into a corner, stairs in the same corner on every floor, a door into every room), `house_cost.ts` (area x floors x rate, split by fixed shares), `house_ai.ts` (prompt, tidying the model's answer, fallback to the rules), `house_ai_claude.ts` (the only importer of the Anthropic SDK: `npm:@anthropic-ai/sdk@1.20.0`, `messages.parse` with a zod schema, model from the row `house_ai_model`, default `claude-opus-5-5`, effort low), `house_service.ts` (the request rules behind a `HouseStore` interface). Function `house-generate` (actions `quota`, `naksha`, `regenerate`, `kharcha`; `verify_jwt = false`, token checked by `authenticatedUser`). Migration `20261214130000_house_plans.sql`: `house_sessions` (a user reads their own rows, nothing else), `house_usage`, `house_rates` (**nine placeholder rates for the owner to replace**), three quota functions, private rows `house_daily_limit` = 3, `anthropic_api_key` (blank), `house_ai_model` (blank).
**Why:** the AI chooses the rooms and our code draws them, so a plan is always geometrically valid and the feature works with no key (rules only; a change request then answers `changes_unavailable`). The AI is called only when the user wrote wishes or asked for a change: a plain form costs nothing. The cost uses no AI.
**Verified:** `deno test` 147 pass (64 new: 21 layout/inputs/program, 6 cost, 15 AI, 22 service); `deno check` clean on all eight functions, including against the real SDK types. Reviews by the security and database reviewer agents. Database: no changes needed. Security, fixed: a change whose AI answer cannot be used is no longer refunded (it was a way to make paid AI calls without spending the day's allowance; only "no answer" is refunded); a refund can no longer happen twice or after the plan was saved; `updateSession` also filters on the user; text that hides or reorders characters is stripped (zero-width joiners kept, Hindi needs them); the log allowlist is exact. **Not verified: a real Claude call (no key yet), the SQL against a database, anything deployed.**
**Docs updated:** this entry. `ai/AGENT_CONTEXT.md` and the human docs follow with the screens.
**Follow-ups:** owner: real rates in `house_rates`; the Anthropic key in `anthropic_api_key`; go-ahead to push the migration and deploy `house-generate`. Known and left: a refund made just after Indian midnight lands on the new day (at most one plan); the 40-plots-a-day cap on free cost sheets is checked, not locked (a burst can pass it by a few); a function killed mid-request leaves a row `PROCESSING` and the plan spent (the app shows such a row as failed after a few minutes); no per-user request rate limit beyond those.

## 2026-12-14 — Own phone login in place of Supabase Auth (Phase A of the house-plan change; not pushed, not deployed)

**Request:** owner approved the plan below with: one house-plan home for everyone, reviewer included; daily limit 3; AI key later; remove the Buddhi AI web page and voice bridge; paywall rules unchanged; keep the one-time move of signed-in users; "use our own-login just same like cashalert app not supabase login".
**Changes:** *Server (ported from `../cash_alert`, Truecaller left out):* `supabase/functions/_shared/phone_login.ts`, `user_auth.ts`, `otp_sms.ts` and their tests (`*.test.ts`); `supabase/functions/phone-login/index.ts` (send, verify, refresh, logout, exchange); migration `20261214120000_phone_login.sql` (CashAlert's two login migrations folded into their final state: `login_otps`, `login_sessions`, nine `phone_login_*` functions, daily cleanup job `evos-phone-login-cleanup`, four private rows: `phone_login_enabled` = `false`, test phone and code = the review number, hourly cap 500); `config.toml` (`phone-login`, `verify_jwt = false`); `_shared/app_config.ts` (`getConfigValue`, `isLoginTestPhone`); `create-cashfree-subscription` and `verify-cashfree-subscription` identify the caller with `authenticatedUser(req)` instead of `auth.getUser()`. *Ours, not CashAlert's:* `is_new_user` in the verify reply; `isTestPhone`, and `create-cashfree-subscription` refuses a test phone (`test_account`, 403). *App:* new `lib/services/phone_login.dart` (`PhoneLogin`, `LoginSession`: code request and check, session kept in `OnboardingStore`, renewal one at a time, sign-out guard, one-time exchange of a Supabase session), new `lib/services/backend_failure.dart` (error types moved out, re-exported by `evos_backend.dart`); `SupabaseEvosBackend` uses a plain `FunctionsClient` for `phone-login` and a `SupabaseClient` with `accessToken:`; `PhoneAuthController` sends the review number through the server; `OnboardingController` no longer exempts the review account from having a session and always signs out on the server; `kReviewCode` removed.
**Why:** the review number needs a real session to use the house generator like everyone else, and our own login gives it one (a server-side fixed code); the token is signed with the legacy JWT secret so every RLS policy keeps working. The AI will pick the rooms and our own code will draw the geometry (decided for Phase B): plans are always valid, and the feature works before the key arrives.
**Verified:** `flutter analyze` clean; `flutter test` 295 pass (32 new in `test/phone_login_test.dart`, review-account tests rewritten, 1 added); `deno test` 83 pass (49 new); `deno check` clean on all seven functions. Reviews by the security and Flutter reviewer agents: no critical or high findings; fixed: publishable key no longer sent as a bearer, public reads no longer fail when a renewal cannot be made, a sign-out during a code check or a renewal wins, the review number cannot start a payment. **Not verified: anything against the live project or on a phone** (needs the steps below).
**Docs updated:** this entry, `ai/AGENT_CONTEXT.md` (rules 6, 17, new 17-login; file table; commands; current state). The human docs (02, 03, 05, 09) are updated at the end of the whole change, when the home screen has changed too.
**Follow-ups:** *Owner, in this order:* (1) confirm the Evos Supabase project still has its legacy JWT secret and set it as the function secret `PHONE_LOGIN_JWT_SECRET`; (2) go-ahead to push the migration; (3) go-ahead to deploy `phone-login`, `create-cashfree-subscription`, `verify-cashfree-subscription`; (4) test the review number on a phone; (5) set `phone_login_enabled` to `true`. Not done from the reviews, by choice: the review number's code stays in the migration and docs (it was already in the repository; payments are closed to it instead); tokens stay in `shared_preferences` as the Supabase session did (`flutter_secure_storage` would be a hardening step); no back-off after a failed renewal (it would delay recovery when the connection returns); the two payment functions still put the error text in their 500 replies (as before; the new texts hold no user data). Phases B to E are still to build.

## 2026-12-14 — Makaan AI studied; plan to replace the notes screen (plan only, no code)

**Request:** "replicate" the installed app Makaan AI in place of the notes feature; login, OTP and paywall stay; use REA and start planning.
**Findings:** the app is `ai.kharcha.naksha.makaan` 1.1.1 (11), installed from Play on the test phone; native Kotlin, R8-obfuscated; another company's product (backend host under `primetrace.app`, support address at `crafto.app`), so nothing of theirs (servers, keys, artwork, name) is to be reused. Features, from the decompiled models/API interface and from walking the screens: (1) Home tab = a server-defined form (pincode, plot length and width in ft, floors G…G+3, quality basic/standard/premium, scope whole house/structure only/finishing only, optional free-text wishes) with two buttons, make the floor plan ("naksha") and get the building cost ("kharcha"); (2) generation is asynchronous: a session is created, then polled (`pollAfterMs`, status PROCESSING/READY/FAILED) behind a stepped "being made" screen; (3) result screen with Naksha and Kharcha tabs: plan preview image, full plan as PDF, Regenerate with a free-text change request, download, share (WhatsApp), cost headline + stats + itemised breakdown with percentages + PDF; (4) History tab of saved sessions; (5) coins wallet (naksha 10 coins, regenerate 20, 50 coins for ₹999), ledger, daily limit; (6) Settings: membership, name, language Hindi/English, legal links, logout; (7) a 3D house viewer (Filament, glTF) exists in the code but was not shown on this account. Their sign-in, OTP and payment screens were not studied: ours stay.
**Changes:** none in the project. The pulled APK, decompiled sources and screenshots are in the session scratchpad only (not kept).
**Owner's decisions (2026-12-14):** everyone lands on the same house screen (subscribers too, in place of the web page); the review number sees the same screen; a daily limit, no coins; the AI key comes later; and sign-in moves off Supabase Auth to our own login, the same as CashAlert's (`../cash_alert`, `phone-login` edge function, decision D-69 there: our server sends and checks the OTP and issues the session, signed with the project's legacy JWT secret, so RLS keeps working).
**Verified:** n/a (no code). Read for the plan: CashAlert's `phone-login/index.ts`, `_shared/phone_login.ts`, `_shared/user_auth.ts`, its two phone-login migrations; here, `create-cashfree-subscription` and `verify-cashfree-subscription` identify the user with `auth.getUser()`, which our own tokens will not pass, and `supabase` 2.16.6 has the `accessToken` option the app needs.
**Docs updated:** this entry only.
**Follow-ups:** owner to confirm: the Buddhi AI web page and voice bridge are dropped; paywall rules stay as they are; the daily limit number; the Evos project's legacy JWT secret exists and can be set as a function secret. Then implementation, tests first, own login before the house feature.

## 2026-11-27 — App renamed Buddhi AI, new logo and launcher icons

**Request:** "update the app name and logo app name is Buddhi AI", with the Buddhi AI logo image.
**Changes:** launcher name `Buddhi AI` (`AndroidManifest.xml` `android:label`; iOS `CFBundleDisplayName`/`CFBundleName`). `tool/app_icon/make_icons.sh` rewritten: from the artwork `tool/app_icon/buddhi_ai_source.png` it crops the logo off its white card (`sips`, no SVG step) and writes Android 8+ adaptive foreground PNGs (`mipmap-*/ic_launcher_foreground.png`, logo sized so its corners stay inside the 66 dp safe circle), a white `@color/ic_launcher_background` (`res/values/colors.xml`), Android 7- `ic_launcher`/`ic_launcher_round`, the 15 iOS icons, `assets/brand/buddhi_ai_logo.png` (About sheet), `buddhi_ai_icon_512.png` (Play listing) and `buddhi_ai_logo_1024.png` (for the backend's `app_logo_url`). The adaptive icon lost its monochrome layer (an opaque bitmap would show as a solid blob on themed launchers). Removed: the vector `drawable/ic_launcher_foreground.xml`/`ic_launcher_background.xml`, the Evos SVGs/PNGs, and `lib/widgets/evos_mark.dart` (its last user was the About sheet). In-app: `RemoteConfig.appName` default, `MaterialApp.title`, the start-up error text, the Profile row and About sheet ("About Buddhi AI", the bundled logo) say Buddhi AI; `admin/preview/resolve.js` and `admin/app.js` defaults mirror it (rule 27). Tests updated for the new default; Maestro flows match `Welcome to .*` because a normal build shows the backend's name.
**Why:** package id `com.spacewire.evos`, the Dart package and class names stay as they are: a Play package id cannot change.
**Verified:** `flutter analyze` clean; 262 Flutter tests pass; `deno test admin/preview/resolve.test.js` 20 pass; both Maestro flows pass `check-syntax`. Test-mode debug APK built; `aapt2 dump badging` shows label `Buddhi AI` and the adaptive icon with the new foreground; the logo asset is bundled. Circle and squircle mask previews show the logo and wordmark uncut. **On the test phone (SM-M127G, 2026-11-27):** a release APK (upload key, real backend) installed over the sideloaded release 1.0.7 already there (the debug build could not replace it: different signing key); the app drawer shows the new icon labelled "Buddhi AI" (Samsung squircle, logo and wordmark uncut); the sign-in screen still says "Welcome to Evos" with the old logo and slides, from the live backend rows.
**Follow-ups (owner's go-ahead needed, rule 17b):** the live `app_config.app_name` is still `Evos` and `app_logo_url` the old netlify `logo-96.png`, so the sign-in/paywall screens of untracked installs still say Evos; set them to `Buddhi AI` and a hosted copy of `buddhi_ai_logo_1024.png`. The `buddhiai` `webview_sources` row says `BuddhiAi`. `app_config.ts` server fallback name is still `Evos` (needs a deploy). `plan_name` (`Evos Premium Monthly`, shown by Cashfree/UPI apps) unchanged. Play listing name and icon, `website/` and `web_links/` still say Evos.
**Docs updated:** 01-overview.md, 02-architecture.md, 03-app-flow.md, 08-e2e-testing.md, 09-deep-link-onboarding.md, ai/AGENT_CONTEXT.md.

## 2026-11-26 — Play review risk of the web page voice

**Request:** check the Google Play rejection risk of the voice/microphone change and say what needs handling in the app or the Play Console.
**Findings:** checked the Buddhi bundle: listening starts only from the page's mic button; no network calls besides its own audio files, so transcripts stay on the phone today; content is a scripted children's tutor, not generative AI. App side needs no further change. The Play Console items (Data safety audio entry, live privacy policy, store listing, reviewer access to the web page, Families/target audience, Play Billing vs Cashfree, site ownership) are listed in 07-known-issues; most predate this change.
**Changes:** docs only.
**Docs updated:** 07-known-issues.md.

## 2026-11-26 — Web page voice and microphone (Buddhi AI)

**Request:** the web page `https://buddhi-ai-two.vercel.app/` loads in the app but its audio and microphone do not work; find the cause, plan and implement the fix.
**Cause:** Android System WebView has no Web Speech API: `'speechSynthesis' in window` is false (test phone, WebView 157) and `webkitSpeechRecognition` does not work. The app also had no `RECORD_AUDIO`. The page never calls `getUserMedia`, so a WebView permission handler alone would not have helped. The page ships a native mode: it looks for `window.AndroidBridge` (`speak`, `stopSpeaking`, `startListening`, `stopListening`, `getCapabilities`) at start-up and takes events through `window.BuddhiNative.onEvent`.
**Changes:** new Kotlin package `android/app/src/main/kotlin/com/spacewire/evos/webspeech/` (`WebSpeechChannel`, `WebSpeechBridge` @JavascriptInterface, `SpeechOutput` TextToSpeech, `SpeechInput` SpeechRecognizer, `MicPermission`, pure `WebSpeechRules`); `MainActivity.kt` registers it, forwards permission answers, stops speech in `onStop`; `AndroidManifest.xml` adds `RECORD_AUDIO`, `android.hardware.microphone` not required, `TTS_SERVICE`/`RecognitionService` queries; new `lib/services/web_speech_bridge.dart`; `web_screen.dart` attaches the bridge before the first load (2 s cap, fail-open) and detaches on dispose; `build.gradle.kts` adds JUnit for tests; `website/privacy-policy.html` mentions voice/speech services. After an independent code review: long text is split for the engine (`WebSpeechRules.speechChunks`), a stop during the mic prompt cancels the listen, `cleanUpFlutterEngine` frees bridges, `removeJavascriptInterface` is guarded, and new `android/app/proguard-rules.pro` keeps `@JavascriptInterface` methods.
**Why:** the bridge implements the contract the page already expects, with the phone's own engines; calls and events only work while the WebView is on the configured page's host, so a site reached by a link cannot use the microphone.
**Verified:** `flutter analyze` clean; `flutter test` 262 pass (9 new); JUnit 16 pass; on the test phone (SM-M127G, test-mode debug build, web stage + Buddhi URL seeded): bridge detected with `{"tts":true,"stt":true,"pauseResume":false}`, Hindi speech with `tts_start` → word `tts_range` → `tts_done`, mic prompt shown on the page's mic button, recognizer streamed 92 mic-level events and ended `no_match` in silence, and on `example.com` the same calls produced nothing. After the review fixes, re-checked on the phone: the page's own question and an English probe both ran start → ranges → done; a release APK built and its dex keeps `speak`/`stopSpeaking`/`startListening`/`stopListening`/`getCapabilities`. Not verified: a spoken answer recognised end to end, a release build running on a phone. Known limit left open: iframes inside the allowed page can reach the bridge (07-known-issues). No Maestro flow selects on the WebView's contents, so none changed.
**Docs updated:** 09-deep-link-onboarding.md (screen row, new "Voice and microphone on the web page", tests), 07-known-issues.md, 03-app-flow.md, 02-architecture.md, 01-overview.md, 05-setup-and-build.md (commands, R8 rule), ai/AGENT_CONTEXT.md, website/privacy-policy.html.

---

## 2026-11-05 — Terms and Privacy links, video-editor style

**Request:** Make the Terms and Privacy Policy links look like a video editor app's (CapCut/InShot): on the sign-in screen and in the About sheet.
**Changes:**
- New `lib/widgets/legal_links.dart`: the four legal page URLs (moved out of `about_bottom_sheet.dart`), `openLegalPage`, `legalLinkStyle`, `LegalConsentText` (rich text, two tappable underlined names in the brand colour) and `LegalLinkRow` (two underlined links with a dot between).
- `phone_screen.dart`: "By continuing, you agree to our Terms of Service and Privacy Policy." under "We'll send a 6-digit code by SMS." (Identifier `legal_consent_text`.)
- `about_bottom_sheet.dart`: Terms and Privacy are no longer icon rows; they are the `LegalLinkRow` at the foot, same identifiers (`about_terms_row`, `about_privacy_row`). Refund and Cancellation stay rows.
**Why:** Owner asked for both places (answered 2026-11-05). The sign-in screen had no consent line before.
**Verified:** `flutter analyze` clean; 253 Flutter tests pass (1 new: the consent line). Not run on a phone, and not tapped on a device.
**Docs updated:** `docs/ai/TASK_LOG.md`, `docs/ai/AGENT_CONTEXT.md`, `docs/08-e2e-testing.md`.
**Follow-ups:** Maestro `onboarding` was not re-run; the new line sits below the Send code button and should not affect its selectors.

---

## 2026-11-04 — Google Play in-app updates, switched from the backend

**Request:** Add Play's forced (IMMEDIATE) and optional (FLEXIBLE) in-app updates, decided by two backend values so changing them needs no release; Play's screens only; fail open; analytics; tests first. Plan first, then "go ahead". The request was written for native Android; the owner then said to use Flutter methods.
**Changes:**
- Plugin `in_app_update` 5.0.0 (no Kotlin/Gradle change). `pubspec.yaml` version `1.0.6+7` → `1.0.7+8`.
- New `lib/models/update_policy.dart` (defensive parsing), `lib/models/update_decision.dart` (pure `decide()`, the 7 rules in order, plus `shouldReopenForced`), `lib/services/app_update_gateway.dart` (the only `in_app_update` importer), `app_update_controller.dart` (one check at a time, 2.5 s launch cap, 3 s Play timeout, forced reopen/1 s rule, 30 s background install, download listener, analytics), `update_policy_service.dart` (3 s timeout, 1 h cache, null on any failure), `update_state_store.dart` (last flow, last offer time), `lib/widgets/update_lifecycle.dart` (launch check before `AppGate` routes; resume/background observer), provider `appUpdateControllerProvider`, `EvosBackend.fetchUpdateConfig`, three `Analytics` methods.
- Migration `supabase/migrations/20261104120000_app_update_config.sql`: two public `app_config` rows. **Pushed 2026-11-04** after the owner's go-ahead: `db push --dry-run` showed only this migration pending, `key` is the primary key, no `update_%` rows existed, insert-only with inert defaults (`0`/`false`); verified live afterwards, including an anon read.
**Review:** an independent reviewer found no path that traps a user. Fixed from it: foreground check now only rejects `paused`/`hidden` (a cold start can report `inactive`/`detached`); the policy gets its own cap, so a slow backend cannot hide a downloaded update; the optional offer runs on resume only (the launch holds the app blank, so it handles forced updates and installs only); `dispose()` stops the forced loop. Not changed: a downloaded update installs when forced without comparing its version to the minimum (your rule 3; self-heals on the next open).
**Why:** `app_config` is already anon-readable through `is_public`, so no view was added and the defaults live in code. The launch check and the resume check are one controller in a widget above `AppGate`, because the app has a single `FlutterActivity` and no separate splash activity. `catch (error)` rather than `on Exception` in the controller and policy service: any failure, even an `Error`, must mean "let the user in".
**Verified:** tests written first and seen failing. `flutter analyze` clean; `flutter test` 252 pass (56 new in `test/update_decision_test.dart`, `update_policy_test.dart`, `app_update_controller_test.dart`). `flutter build apk --debug` OK. On the test phone (RZ8T606RJ0N, installed over the existing build with `-r`) the debug build started normally to the notes screen, and logcat showed the check failing open with `ERROR_APP_NOT_OWNED`. **Not verified:** the real forced and optional Play screens (need a Play-installed build), the 30 s background install on a device, and any real backend read (migration not pushed, so no rows exist).
**Docs updated:** 01-overview, 02-architecture, 03-app-flow, 07-known-issues, 09-deep-link-onboarding (settings, migration, new "App updates" section with the roll-out steps), 10-analytics, MIXPANEL_EVENTS_GUIDE, ai/AGENT_CONTEXT (where-things-are row, rule 28, current state, test count, date).
**Follow-ups:** upload N and N+1 to internal testing and try both flows; decide whether forced checks should skip a payment in progress (a forced update currently always wins, even on return from a UPI app).

---

## 2026-11-03 — Added an About bottom sheet to the Profile screen, matching `cash_alert`'s

**Request:** "now add the about section at notepad app profile section when user will tap on about notes he'll se same bottom sheet just like cashalert app."
**Changes:**
- Read `cash_alert`'s real implementation (`AboutBottomSheet.kt`, `bottom_sheet_about.xml`, `item_about_row.xml`, `ProfileFragment.kt`, `strings.xml`) to copy its actual shape rather than guess: a rounded-top sheet with a drag handle, close button, an app-identity card (logo, name, version, company), then tappable rows for Call us / Email us / Terms of Service / Privacy Policy / Refund & Cancellation, each opening a `tel:`/`mailto:`/`https:` intent.
- New `lib/widgets/about_bottom_sheet.dart`: `showAboutBottomSheet(context)` plus the row list. Reuses `EvosMark` (previously unused) for the app icon, and `package_info_plus` (new dependency, `flutter pub add package_info_plus`) for the version line via `PackageInfo.fromPlatform()`.
- `lib/screens/profile_screen.dart`: merged the existing standalone "Notes" card and the new "About Evos" row into one grouped card with a `Divider` between them (mirroring `cash_alert`'s single grouped settings list — my first draft gave "About" its own section label like "Account" does, which collided in text-based widget-test finders with the sheet's own header once I noticed both read simply "About"; dropped that in favor of the single-card layout, which also doesn't exist in `cash_alert`'s actual design in the first place). Extracted a small `_SettingRow` helper to avoid duplicating the icon-chip-plus-title-subtitle layout.
- Two pieces of content couldn't be inferred from this repo and needed the user's call (`AskUserQuestion`): Evos has no published phone number (unlike `cash_alert`) — the user chose to reuse `cash_alert`'s own support number; and Evos's `website/` policy pages were believed undeployed per this file's own prior notes — the user supplied the actual live URL, `https://subtle-sopapillas-a755d8.netlify.app`, which I verified actually serves all four policy pages (`WebFetch`) before wiring them in.
- Tests: `test/onboarding_flow_test.dart`, new case in the "review account" group — opens the sheet, checks all six rows and the identity card render, taps a row (no crash when no app can handle the intent in a widget test), closes it.
**Why:** Matched `cash_alert`'s real shape and content categories as closely as Evos's own actual assets allow (email yes, phone no; the same four legal pages, split into two rows since Evos has separate refund and cancellation pages rather than one combined page).
**Verified:** `flutter analyze` clean. `flutter test` — 196 passed (195 before + 1 new). On the real test phone (Samsung SM-M127G, fresh test-mode debug build): the About row and sheet render correctly (identity card, version `1.0.5 (6)`, all six rows); Terms of Service opened the live page in Chrome; Call us opened the Android "Open with" dialer chooser (Phone / Truecaller); closing and reopening the app resumed the sheet correctly. `deno test` unaffected (no backend code touched).
**Docs updated:** `docs/ai/AGENT_CONTEXT.md` ("Where things are", "Last verified", new "Current state" entry), `docs/01-overview.md` (new `package_info_plus` dependency row), `docs/03-app-flow.md` (Profile/About section, plus two stale "review account only" mentions left over from the earlier direct-install change, corrected in the same pass), `docs/09-deep-link-onboarding.md` (Screens table, Tests list), `docs/08-e2e-testing.md` (new semantics identifiers).
**Follow-ups:** None planned. If Evos ever gets its own published support number, swap the hardcoded one in `about_bottom_sheet.dart`.

---

## 2026-11-03 — Verified the direct-install routing end to end on the real test phone; found and fixed a doc mistake

**Request:** "first test it with all aspect direct from google play, with deeplink and directly with debug key every aspect is working correct or not."
**Changes:** No code changes. Built a test-mode debug APK (`flutter build apk --debug --dart-define=SUPABASE_URL=`) and installed it on the connected test phone (Samsung SM-M127G, Android 13, `RZ8T606RJ0N`). Drove the UI via `adb shell input`, read/edited on-device state via `adb shell run-as com.spacewire.evos` on `shared_prefs/FlutterSharedPreferences.xml`, and captured screenshots at each step.
**Scenarios run, all passed:**
1. **A plain sideloaded install (`adb install`, simulating "direct from Google Play / debug key").** Play's Install Referrer naturally answered `utm_source=google-play&utm_medium=organic` on this phone (see the important finding below). An ordinary number (`9876543210`) landed on `{"stage":"notes","direct":true}` with a real Supabase session (`evos_session_v1` set), `New note`/no `Try Now`/no web screen. Created a note, confirmed it persisted in `local_notes_v1`. Opened Profile → Log out → confirmed the dialog, confirmed afterwards that `evos_session_v1` was actually removed (a real sign-out, unlike the review account) and the stage reset to `signIn`.
2. **A tracked/ad-driven source ("with deeplink"), simulated by seeding `install_source_v1 = 'facebook'`.** A different ordinary number (`9123456780`) correctly still reached the paywall (`{"stage":"paywall"}`, ₹3 trial screen, Test UPI app picker) — confirming ad-driven traffic is unaffected.
3. **A source that never resolves at all**, simulated by deleting `install_source_v1` while keeping `install_referrer_checked: true`. A third ordinary number (`9000011122`) correctly still reached the paywall — confirming the conservative choice (null ≠ direct) holds on a real device, not just in tests.
4. **The review number on the same `google-play`-resolved device.** `9931133385` / `123456` still correctly took priority over the new direct-install check (`{"stage":"notes","review":true}`, no `evos_session_v1` at all, no SMS) — zero regression, and it shared the same on-device note ("DirectInstallTest") created in scenario 1, confirming the documented shared `LocalNotesStore`.
5. **The deep-link intent itself** (`adb shell am start -a android.intent.action.VIEW -d "notes://onboarding"`) — confirmed it still changes nothing on screen (stays on the mobile-number screen), as designed since 2026-10-22; this is a separate mechanism from install-referrer attribution.
Cleaned up afterwards: `pm clear com.spacewire.evos`, removed test artifacts from `/sdcard`.
**Important finding, a correction to the previous entry's docs:** Google Play's Install Referrer Service answers from a cache keyed by **package name**, retained for up to ~90 days, independent of how the *currently running* APK got onto the device. This test phone had `com.spacewire.evos` installed via real Play Store in October, so a brand-new sideloaded debug build on it **today** still gets Play's organic answer and routes every ordinary number to the free notes screen. The earlier doc claim "sideloaded and debug builds are unaffected" was wrong wherever the package has prior real Play install history on that device — which is true of the team's own test phone right now. Corrected in both docs (see below).
**Why:** The user asked for the three routing buckets (direct/organic, tracked/deeplink, debug) to be checked "every aspect... working correct or not" on a real device, not just in the test suite — widget tests use a fake backend and a seeded `installSource` directly, so they can't catch a real-world surprise like Play's referrer caching behavior, which this run did catch.
**Verified:** All five scenarios above, by screenshot and by reading the actual on-device `SharedPreferences` file after each step. No code changed, so `flutter analyze`/`flutter test` were not re-run (unchanged from the previous entry: clean / 195 passing).
**Docs updated:** `docs/09-deep-link-onboarding.md` (corrected the sideload/debug claim in "Direct installs", updated "What is not verified"), `docs/ai/AGENT_CONTEXT.md` (corrected the same claim in "What this is" and the "Current state" entry, updated "Last verified").
**Follow-ups:** The empty-referrer retry window (Play answering slowly over up to 5 launches) was not exercised — this phone always answered immediately. A true "never installed via Play at all" device was only approximated by deleting the saved key by hand, not observed from a genuinely referrer-less real install. Neither blocks shipping; both are edge cases already handled conservatively in code.

---

## 2026-11-03 — Direct Play Store installs (no tracked link) now land on the notes screen too

**Request:** "currently app is working like if user logged in with this mobile number 9931133385 so he get's the notepad app and if he logged in with other number he gets webview screen that also decide according to deeplink so thats working correct but i want to add one more change if user click directly from playstore mean without any link so in that case also user will see notes app." Asked for a senior-dev analysis and plan first; approved after two clarifying questions (AskUserQuestion): (1) confirmed this should apply broadly, to any ordinary number on a direct install, not just reviewers — accepting that most real organic installs will never see the paywall; (2) confirmed a source Play never resolves at all (no referrer data) should stay conservative, on the paywall/web path, not be treated as "direct."
**Changes:**
- `lib/models/install_source.dart`: added `isDirectPlayInstall(String? installSource)` — true only for Play's own organic marker (`'google-play'`); `null` (unresolved, including every sideloaded/debug build) and any tracked source return `false`.
- `lib/models/onboarding.dart`: `OnboardingState` gained `directInstall` (persisted as `"direct": true`), alongside the existing `reviewAccount`. Updated the class doc comment: `notes` is now reached by either flag, never both.
- `lib/providers.dart`: `OnboardingController.directInstallSignedIn()` (sets `stage: notes, directInstall: true`); `PhoneAuthController.verify()` now checks `isDirectPlayInstall` on the non-review path, right after a real `verifyOtp` succeeds, and routes there instead of calling `hasActiveSubscription()` at all.
- `lib/services/analytics.dart`: new `directInstallSignedIn()` → `Direct Install Signed In`.
- `test/support/harness.dart`: `FakeBackend.subscriptionChecks` counter, to assert the subscription check is skipped for this path.
- Tests: `test/onboarding_logic_test.dart` (`isDirectPlayInstall` truth table; `directInstall` encode/decode round-trip); `test/onboarding_flow_test.dart` (new "direct install" group: lands on notes with a real session and zero subscription checks; a tracked-source or never-resolved install still sees the paywall; Log out really signs out of Supabase, unlike the review account; survives a restart; notes share the same on-device store as the review account).
**Why:** Reused `install_source_v1`, already captured once per install in `main()` before the first frame and already used to pick per-source branding/pricing, rather than the newer `Attribution` model — it's synchronously available at sign-in time with no backfill race. Kept `reviewAccount` and `directInstall` as separate flags (not one bigger "is this notes" flag) because they mean structurally different things: the review account has no server session and everything that checks it skips server calls; a direct-install account has a completely real session and should behave like any other signed-in user except for the stage it lands on. No backend/Supabase/Cashfree changes — purely client-side routing.
**Verified:** `flutter analyze` — no issues. `flutter test` — 195 passed (185 before + 10 new), including the full new "direct install" group. `deno test --allow-net supabase/functions/_shared/` — 34 passed, unaffected (expected: no backend code touched). Not run on a phone; not built. In particular, whether a real organic Play install reliably resolves to `install_source_v1 == 'google-play'` before the user reaches the code screen has not been observed on a device.
**Docs updated:** `docs/ai/AGENT_CONTEXT.md` ("What this is", rule 5, "Where things are", "Last verified", new "Current state" entry), `docs/09-deep-link-onboarding.md` (intro, new "Direct installs" section, decisions table, flow notes and diagram, storage table, tests list, "What is not verified"), `docs/10-analytics.md` (new event row, funnel-filter note, "what has been checked").
**Follow-ups:** none planned; this is a deliberate, confirmed trade-off. If real-world testing later shows the empty-referrer retry window (see `isReferrerFinal`) causes too many organic users to narrowly miss the direct-install bucket on their very first sign-in, that would be a reason to revisit, but nothing is scheduled.

---

## 2026-11-02 — Deployed and live-verified the Meta CAPI Purchase event; caught and fixed a real bug

**Request:** "now we need to verify that these events are working or not i also updated the capi_access_token and dataset_id in database", then, after I asked whether to deploy `cashfree-webhook` and how to test (AskUserQuestion: deploy now vs. wait; test with a Meta Test Event Code vs. a live synthetic call vs. skip), the user chose to deploy and said they'd get a test event code, then sent it: "TEST46592 this is the test event code."
**Changes:**
- Confirmed via `supabase db query --linked` that the owner had filled `meta_capi_access_token` (194 chars) and `meta_capi_dataset_id` (16 chars) — read-only, values not printed to chat.
- `supabase functions deploy cashfree-webhook` (v3 → v4): the function was still running its pre-Meta-CAPI code from 2026-10-31; this shipped the `_shared/meta_capi.ts` call added in the previous entry.
- Sent a manual POST to `https://graph.facebook.com/v21.0/{dataset}/events` (scratchpad script, reading the two config values from the DB and never echoing them) with a synthetic `Purchase` event and `test_event_code: TEST46592`. **First attempt: HTTP 400**, `error_subcode 2804043` — Meta's validator refuses `app_data.extinfo` when its OS-version slot (index 4) is blank. This is a real bug in the code shipped in the previous entry: every real monthly-debit Purchase event would have silently failed (logged as a warning, payment unaffected, but no event would ever have reached Meta).
- Fixed `supabase/functions/_shared/meta_capi.ts`: `extinfo[4]` now carries a placeholder `"13"` instead of `""` (the backend has no real device data for a closed app, so a placeholder is the best available; every other slot stays blank). Updated `_shared/meta_capi.test.ts` to assert `extinfo[4]`. Redeployed (v4 → v5).
- Re-sent the same test POST: **HTTP 200, `events_received: 1`.** The test event code did not attach to an active Test Events session in Events Manager (Meta's message: it only isolates events when that tab is open with a matching action source at the moment of sending), so this one event landed as ordinary data — a single synthetic ₹299 `Purchase` with a fake `anon_id`, matching no real install.
**Why:** The user asked to verify the feature actually works now that credentials are configured, which meant the deployed code had to be current and the payload had to be checked against Meta's real validator, not just unit-tested with a fake `fetch`. Doing that surfaced a bug the unit tests couldn't catch (they stub `fetch` and never see Meta's actual format rules).
**Verified:** `deno test --allow-net supabase/functions/_shared/` — 34 passed; `deno check` clean on `cashfree-webhook`/`_shared/meta_capi.ts`; `flutter analyze` clean (no Dart touched this round, re-checked anyway). Live: `cashfree-webhook` is v5 ACTIVE; a real POST to Meta's Conversions API for App Events, using the live configured credentials, is accepted (`200`, `events_received: 1`). **Not verified:** a real Cashfree monthly debit flowing through the webhook end to end (no monthly debit has occurred); whether Meta's anon-id-only matching (no device advertising id) actually attributes revenue to an ad in reporting — that depends on Meta's own matching, not on anything checked here.
**Docs updated:** `docs/10-analytics.md` ("what has been checked"/"known gaps"), `docs/ai/AGENT_CONTEXT.md` (current-state bullet rewritten with the deploy/bug/fix/verify result).
**Follow-ups:** the app side (`metaStartTrial`, Meta anon id sync) is still uncommitted/unbuilt/unreleased — the backend is ready for it, but no real device has sent an anon id yet, and no real trial has been reported as `StartTrial` yet. Consider whether the `extinfo` placeholder (OS version `"13"`) should be revisited if Meta's documented required fields change, or if real device data becomes available server-side some other way.

---

## 2026-11-02 — Meta ad tracking: StartTrial for the ₹3 trial, server-side Purchase for the ₹299 debit

**Request:** "add the meta event for start trial for 3 rupees and purchase event for 299 to track the meta ads resutls."
**Changes:** Asked the user to confirm scope first (AskUserQuestion): replace the trial's Meta event with `StartTrial` rather than sending it alongside `Subscribe`, and build full server-side Meta Conversions API (CAPI) tracking for the real monthly debit rather than skipping it — both confirmed.
- **Client (₹3 trial):** `android/.../analytics/AnalyticsChannel.kt` — the `metaSubscribe` case (which logged both `logPurchase` and `EVENT_NAME_SUBSCRIBE`) renamed to `metaStartTrial`, now logging only `AppEventsConstants.EVENT_NAME_START_TRIAL`. `lib/services/analytics.dart` — `subscriptionSucceeded` sends `metaStartTrial` instead of `metaSubscribe`; doc comment updated. `test/analytics_test.dart` updated to match (5 assertions).
- **Meta anon id, for matching the server-side event to the install:** `AnalyticsChannel.kt` gained a `metaAnonId` method returning `AppEventsLogger.getAnonymousAppDeviceGUID(application)` (guarded on `MetaSdk.isReady`); `lib/services/analytics.dart` gained top-level `fetchMetaAnonId()`; `lib/services/evos_backend.dart` gained `EvosBackend.saveMetaAnonId` (implemented in `SupabaseEvosBackend` via a new RPC, and in `UnconfiguredEvosBackend`); `lib/services/attribution_service.dart`'s `syncToServer` now calls a new `_syncMetaAnonId()` on `newSignIn`, independent of whether an attribution is known yet. `test/support/harness.dart`'s `FakeBackend` and `test/payment_source_test.dart`'s `_RecordingBackend` gained the new override. Two new tests in `test/attribution_test.dart` mock the `com.spacewire.evos/analytics` channel to check the anon id is sent on a new sign-in and not on a plain refresh.
- **Server (₹299 real monthly debit):** new migration `supabase/migrations/20261102120000_meta_anon_id_and_capi.sql` — `profiles.meta_anon_id`, RPC `save_meta_anon_id` (own row only, same shape as `save_user_attribution`), and two private `app_config` rows `meta_capi_access_token`/`meta_capi_dataset_id`. New `supabase/functions/_shared/meta_capi.ts` (`sendMetaPurchaseEvent`, `trackMetaPurchase`) posts to Meta's Conversions API for App Events dataset endpoint (`graph.facebook.com/v21.0/{dataset}/events`) with a `Purchase` event, `user_data.anon_id`, `custom_data.{currency,value}`, and `event_id` = the Cashfree payment id for de-duplication. `supabase/functions/_shared/app_config.ts` resolves the two new keys. `supabase/functions/cashfree-webhook/index.ts` selects `meta_anon_id` alongside the existing profile columns and calls `trackMetaPurchase` only when `planType === "monthly"` (never for `"trial"`, which stays client-side-only), inside the existing `if (inserted)` de-dup guard. New `supabase/functions/_shared/meta_capi.test.ts` (5 tests).
**Why:** Meta's dedicated `StartTrial` event is meant for exactly this moment and keeps `Purchase` reserved for real revenue; sending both for the trial would make a ₹3 authorisation look like a second sale once the real ₹299 Purchase event starts flowing from the backend. The monthly debit happens via Cashfree's webhook while the app is closed, so only the backend can ever report it; Meta's app-events CAPI needs some identifier to match a server event to an install, and the Facebook SDK's own per-app-install GUID gives it one with no new permission, no device advertising id, and no consent-flow change — a deliberate simplification over collecting the Android advertising ID (GAID), which would have needed a new Gradle dependency, the `AD_ID` manifest permission, and a privacy-policy update.
**Verified:** `flutter analyze` clean; `flutter test` — 185 passed (2 new). `deno check` clean on `cashfree-webhook/index.ts`, `_shared/meta_capi.ts`, `_shared/app_config.ts`; `deno test --allow-net supabase/functions/_shared/` — 34 passed (5 new). **Migration `20261102120000` PUSHED 2026-11-02 (the user asked for this explicitly after reviewing the plan) and verified live** via `supabase db query --linked`: `profiles.meta_anon_id` exists (nullable text), `save_meta_anon_id` exists, both `meta_capi_access_token`/`meta_capi_dataset_id` rows exist and are private and blank. **Not verified / not done:** the code is still uncommitted and `cashfree-webhook` has not been deployed (`supabase functions deploy` was not run), so the webhook is still running its pre-this-task code; no Meta Purchase event can send until both the function is deployed and the two config rows are filled (the owner must link the app to a dataset and generate an access token in Meta Events Manager). `app_data.extinfo` (the Android device descriptor Meta's docs list as required) is sent with only the package name filled in — the backend has no other device details for a closed app — which may reduce match quality; not benchmarked.
**Docs updated:** `docs/10-analytics.md` (Facebook events table rewritten, "what has been checked"/"known gaps" updated), `docs/MIXPANEL_EVENTS_GUIDE.md` (Facebook events table, status table), `docs/09-deep-link-onboarding.md` (new `app_config` rows, new migration row, Ad attribution section), `docs/ai/AGENT_CONTEXT.md` (rule 20, "Where things are" table, new "Current state" bullet, "Last verified" date).
**Follow-ups:** migration pushed; still needed: (1) link the app to a dataset in Meta Events Manager and generate an access token, (2) fill `meta_capi_access_token`/`meta_capi_dataset_id`, (3) deploy the updated `cashfree-webhook`, (4) commit/build/release the app side (`metaStartTrial`, anon id sync) so a real device actually sends `StartTrial` and the anon id.

---

## 2026-11-02 — Refund, Cancellation and Shipping policy pages for Cashfree review

**Request:** add a Refund Policy, Cancellation Policy and Shipping and Delivery Policy to `website/`, modelled on CashAlert's three pages (`../cash_alert/website/{refund,cancellation,shipping}-policy.html`, its T-139), with Evos's own facts, and link them across the site. The owner directed that the site describe what a subscriber gets as "a notepad."
**Changes:** three new pages, each copying the `<head>`/nav/footer from `terms-of-service.html` exactly: `website/refund-policy.html`, `website/cancellation-policy.html`, `website/shipping-policy.html`. Facts used: ₹3 trial for 24 hours then ₹299/month by UPI AutoPay through Cashfree (`lib/models/remote_config.dart`, `supabase/functions/_shared/app_config.ts`); operator "Spacewire" and support email `contact@spacewiretech.com` (already used site-wide; "Spacewire" is flagged unreviewed as a full legal name in `docs/07-known-issues.md`); access on cancel lasts until `subscription_ends_at` (migration `20261013120000_evos_init.sql`, `has_active_subscription`); Android-only payment, minSdk 24 → "Android 7.0 or later" (`android/app/build.gradle.kts`). Promise set and timelines (full refund for a double charge/wrong amount/post-cancel debit/paid-but-locked; trial and a started month not refunded; refund requests within 7 days with the UTR; refund started within 2 working days, bank shows it in 5–7; emailed cancellation done within 1 working day; support steps in if not unlocked 30 minutes after payment; pro-rata refund if we end a plan) copied from CashAlert's format, since no code cancels a mandate server-side — an emailed cancellation is a manual step in the Cashfree dashboard, same as CashAlert. Footer "Legal" column on all 9 pages (404.html included) now reads Privacy policy, Terms of service, Refund policy, Cancellation policy, Shipping and delivery, Delete my data. `terms-of-service.html`'s "Paid subscriptions" section rewritten to mention the notepad and link the three new pages; its date bumped to November 2, 2026.
**Why:** Cashfree's payment-gateway website review needs these three policies. The legal operator name, business address/phone, and the home page's "free notes app" framing were left open rather than invented — no address or phone exists anywhere in the repo, and the user did not confirm a home-page rewrite this task.
**Verified:** all 9 HTML pages are well-formed (Python `html.parser`, every tag closed); every internal `href`/`src` across the site resolves to an existing file (query strings stripped); grepped the three new pages for the banned phrases (seamless, hassle-free, ensure, rest assured, utmost, "we are committed to", delve, leverage, robust, em dash) — found and fixed three em dashes; every ₹ amount site-wide is ₹3 or ₹299, no mismatch; title (50–60 chars) and meta description (120–160 chars) on all three pages checked by script and both pass. **Not verified:** rendering at 400px/1280px in a browser — the chrome-devtools MCP's shared Chrome profile was locked by an orphaned process from an earlier turn in this session, and killing it was blocked by the auto-mode permission classifier as "Interfere With Workloads." The pages reuse only existing, already-used CSS classes (`.page-hero`, `.legal-content`, `.legal-cta` — the last already used on `delete-user-data.html`), so this is a low-risk gap, not a confirmed-working claim. `flutter analyze`/`flutter test` not run (no Dart changed).
**Docs updated:** `docs/01-overview.md` (Website row), `docs/ai/TASK_LOG.md`, `docs/ai/AGENT_CONTEXT.md`.
**Follow-ups:** the operator's full registered legal name (site still says only "Spacewire," flagged unreviewed since 2026-10-14), the business address and phone number Cashfree checks on the Contact page, and the domain (needed for canonical/og:url/sitemap) are all still open — ask the owner. The home page and terms' "free notes, sign in with Google" framing still doesn't match the real phone sign-in + paid notepad flow (pre-existing issue, [07-known-issues.md](../07-known-issues.md)); not fixed in this task, left for a decision on scope. Pages not uploaded, nothing committed.

---

## 2026-10-31 — Two shareable guides: admin panel and Mixpanel events

**Request:** two simple docs to share: how to use the admin panel, and every Mixpanel/backend event. Markdown files, not Claude artifacts.
**Changes:** `docs/ADMIN_PANEL_GUIDE.md` (for admins: unlocking, adding a source, every field from `admin/form.js` with what it changes, the rules — blank inherits except login slides, the Cashfree plan id overriding the monthly charge, hiding, when changes show, Meta installs arriving as `apps.facebook.com` — install links, preview, common problems). `docs/MIXPANEL_EVENTS_GUIDE.md` (for the team: how tracking works, the journey, the ad fields, all 27 app events, the 4 server events, the 3 Facebook events, the profile, reports, rules, what is live). Linked from `docs/README.md`, and added to its "keeping docs current" table. Two empty Claude Docs had been created before the user asked for files ("Evos Admin Panel Guide", "Evos Mixpanel Events Guide"); left for the user to delete.
**Verified:** every field, label and button name read from `admin/index.html`/`admin/form.js`; every event from `lib/services/analytics.dart` and `docs/10-analytics.md`. Not reviewed by an admin.
**Docs updated:** `docs/ADMIN_PANEL_GUIDE.md` (new), `docs/MIXPANEL_EVENTS_GUIDE.md` (new), `docs/README.md`, `docs/ai/TASK_LOG.md`.
**Follow-ups:** the admin panel needs a hosted address and `admin_panel_secret` before an admin can use it.

---

## 2026-10-31 — "App bar space" on the web page: checked in the app and the admin preview

**Request:** the web page still seemed to keep the app bar's space; check the app and the admin panel.
**Found:** *Admin preview:* the live-site layer was placed at a fixed `top: 84px` (28 px status bar + the old 56 px app bar), so a 56 px gap stayed. Fixed in `admin/preview/preview.css` to `top: 28px`. *App:* no gap. A test-mode build of the current code on the test phone, seeded onto the web stage, shows the WebView starting right under the status bar. The bar seen at the top (logo, "Evos", ☰) is **the website's own header**, part of the page at the global `webview_url` (`subtle-sopapillas-a755d8.netlify.app`). That site also still describes the old Google-sign-in notes app.
**Verified:** screenshots on RZ8T606RJ0N (loading, then loaded). The admin change was not opened in a browser.
**Docs updated:** `docs/ai/TASK_LOG.md`.
**Follow-ups:** the site's header and copy are the website's to change, not the app's. The test-mode build is still installed on the test phone (uninstall it before a Play install).

---

## 2026-10-31 — Admin preview: web page without the app bar

**Request:** the admin panel's phone preview still showed the web page's app bar, removed from the app earlier today.
**Changes:** `admin/preview/screens.js` `web()` no longer draws the bar (brand header, Reload, ⋮ menu) in either state (page set, or "You're all set"). `appBar` stays for the code screen's back arrow. The "Website link" field highlights the page area, which is unchanged.
**Why:** the preview is a hand-made copy of the screens; the app-bar removal (entry below) missed it. A screen change must be mirrored in `admin/preview/` (09-deep-link-onboarding.md).
**Verified:** rendered `renderScreen("web", …)` with and without `webview_url`: no `appbar`, no `refresh`, no `more_vert`, content present. `deno test admin/preview/resolve.test.js` 20/20. Not opened in a browser.
**Docs updated:** `docs/ai/TASK_LOG.md`.
**Follow-ups:** none.

---

## 2026-10-31 — Login slides: a source never inherits the global carousel

**Request:** if a `webview_sources` row has no `login_slide_images`/`login_slide_titles`, show no carousel; it was showing the global `app_config` slides.
**Changes:** `SupabaseEvosBackend.mergeSourceRow` blanks `login_slide_images` and `login_slide_titles` before laying a matched row on top (`_sourceOnlyColumns`), so a source shows only its own slides and none when its columns are NULL. Every other column still inherits on NULL. Installs that match no row (organic, unknown, unmatched source) still get the global slides. Mirrored in the admin preview (`mergeRows` in `admin/preview/resolve.js`) and its help text (`admin/form.js`). Tests: two in `onboarding_logic_test.dart` (no slides → empty carousel; own slides → shown); `admin/preview/resolve.test.js` (one new, one updated).
**Verified:** `flutter analyze` clean; `flutter test` 183/183 (the no-slides test failed first); `deno test admin/preview/resolve.test.js` 20/20 (failed first). Not run on a phone. A phone that already cached the global slides switches on its next settings fetch, and the sign-in layout (frozen per launch) follows on the launch after.
**Docs updated:** `docs/09-deep-link-onboarding.md`, `docs/ai/AGENT_CONTEXT.md`, `docs/ai/TASK_LOG.md`.
**Follow-ups:** ships with the next build (it is app code, not a backend setting).

---

## 2026-10-31 — Release readiness check (1.0.3+4)

**Request:** check whether the app is ready for release.
**Verified:** `flutter analyze` clean; `flutter test` 181/181; `deno test` 29/29; `check-syntax` OK on both flows. `flutter build appbundle` succeeded: `app-release.aab` 62.6 MB, version `1.0.3+4` (above live versionCode 2), signed by `CN=Spacewire`, SHA-256 `C3:40:52:4B…`, the upload key. On the test phone (RZ8T606RJ0N, Evos not installed before), a test-mode debug build passed **Maestro `review_account` (1m 46s) and `onboarding` (1m 28s)**. Uninstalling it afterwards was refused by the permission system, so it is still on the phone. Live backend: Cashfree production with id/secret set, plan set, SMS settings set, `webview_url` set, Meta key and Mixpanel token set; all six functions active. Live ledger: 6 successful ₹3 trials (last 2026-10-30), 7 failed trials, 1 failed monthly debit.
**Not ready yet (non-code):** (1) the code is uncommitted on `feat/ad-attribution` (44 files, including separate admin-panel work) and should be committed and merged before the upload build; (2) the live `paywall_show_strike_price` is still `true`; (3) the Play listing, screenshots and `website/` still describe a notes app (Play metadata policy); (4) the review number gets a different app (cloaking risk, owner accepted); (5) the privacy policy update is not uploaded anywhere (no domain), and Play's Data safety form must cover phone number, payments, app activity, device/advertising ID and ad attribution; (6) not exercised on a phone in a real-backend build: the Meta decode (needs a Play install), the no-strike paywall.
**Docs updated:** `docs/ai/TASK_LOG.md`, `docs/ai/AGENT_CONTEXT.md`.
**Follow-ups:** the six items above; uninstall the test build from the phone before the Play internal-track install.

---

## 2026-10-31 — Paywall: struck-through monthly price off by default

**Request:** remove the struck-through ₹299 on the paywall ("not needed").
**Changes:** it is the backend switch `paywall_show_strike_price`, so the switch stays and its default flips: `RemoteConfig.showStrikePrice` defaults to `false` (blank, missing or unreadable = hidden; `true` still shows it). Mirrored in the admin panel preview (`admin/preview/resolve.js`, default `false`) as 09-deep-link-onboarding.md requires. The AutoPay sentence, which states the monthly price, is untouched (rule 16). Tests: the two paywall widget tests now expect no `₹299`/`₹499` on its own; new "the backend can turn the struck-through price back on"; logic tests expect the `false` default; `admin/preview/resolve.test.js` likewise.
**Not done:** setting the live `app_config.paywall_show_strike_price` from `true` to `false` was **refused by the permission system**. The live row is explicitly `true`, which overrides the new default, so the struck price keeps showing until the owner sets it to `false` (Table Editor). No `webview_sources` row overrides it.
**Verified:** `flutter analyze` clean; `flutter test` 181/181 (the changed expectations failed first); `deno test admin/preview/resolve.test.js` 19/19 (failed first). Not run on a phone.
**Docs updated:** `docs/09-deep-link-onboarding.md`, `docs/ai/AGENT_CONTEXT.md`, `docs/ai/TASK_LOG.md`.
**Follow-ups:** the owner sets the live row to `false`.

---

## 2026-10-31 — Web page screen: app bar removed

**Request:** remove the app bar from the web page screen ("not needed"). Asked whether Log out (only there, plus Reload) should go too; the owner chose to remove it.
**Changes:** `lib/screens/onboarding/web_screen.dart`: no `AppBar` (it held the logo and name, Reload, and a ⋮ menu with Log out); the body is in a `SafeArea`; the WebView is keyed by `ValueKey(url)` instead of a `GlobalKey` that only Reload used; `brand.dart` import dropped. The failed-load "Try again" keeps its own reload. Tests: `onboarding_flow_test.dart` replaces "Log out on the web page returns to the number" with "the web page is full screen: no app bar, Log out or Reload", and "Check again" now expects no app bar; `analytics_test.dart`'s "logging out is tracked, then the identity is reset" goes through the review account's Profile Log out (same `OnboardingController.signOut`). `.maestro/flows/onboarding.yaml` asserts the menu and Log out are gone instead of logging out.
**Why:** owner's decision. Consequence, accepted: subscribers have no Log out anywhere (paywall none since 2026-10-14); switching numbers needs clearing the app's data. `Signed Out` now fires only for the review account.
**Verified:** `flutter analyze` clean; `flutter test` 180/180 (the two new expectations failed first); `./tool/maestro.sh check-syntax .maestro/flows/onboarding.yaml` OK. Not run on a phone (the flow needs a test-mode build).
**Docs updated:** `docs/09-deep-link-onboarding.md`, `docs/08-e2e-testing.md`, `docs/03-app-flow.md`, `docs/10-analytics.md`, `docs/ai/AGENT_CONTEXT.md`, `docs/ai/TASK_LOG.md`.
**Follow-ups:** none.

---

## 2026-10-31 — Meta decryption key set on the live project; function deployed and verified

**Request:** put the owner's Install Referrer Decryption Key in the backend and check that it works.
**Changes:** `supabase secrets set META_INSTALL_REFERRER_KEY` was refused (the CLI account lacks the privilege for project secrets). Instead inserted the single private row `app_config.meta_install_referrer_key` (`is_public = false`) with `supabase db query --linked`; confirmed 64 hex characters without printing it. The migration `20261031120000` was **not** pushed (its insert is `ON CONFLICT DO NOTHING`, so pushing it later keeps the key). `supabase functions deploy meta-install-referrer --no-verify-jwt` was **refused by the permission system** (production deploy), so the function is not live. No file in the repo contains the key.
**Verified:** locally, the function's own `decodeMetaReferrer` with this key decrypts a sample encrypted with it (campaign, ad set, ad and 18-digit ids exact) and refuses another app id (`other_app`). That proves the key's format and the decrypt path, not that Meta encrypts with this key: only a real Meta ad-click referrer can show that. `supabase functions list`: `meta-install-referrer` absent.
**Docs updated:** `docs/ai/TASK_LOG.md`, `docs/ai/AGENT_CONTEXT.md`, `docs/07-known-issues.md`, `docs/09-deep-link-onboarding.md`.
**Then:** the owner deployed `meta-install-referrer` (v1, ACTIVE, `verify_jwt = false`). Live checks, plain POST with no auth header (as the app calls it before sign-in): organic referrer → `200 {"ad":null}`; Meta source with junk content → `422 decrypt_failed`; a sample encrypted with the configured key → `200` with campaign, ad set, ad and the 18-digit ids exact (so the live function reads the key row and decrypts); another app's id → `422 other_app`.
**Then (owner: "deploy that also"):** `supabase db push` applied `20261031120000_user_attribution.sql` (dry run first: the only pending migration). Checked live: the 11 `profiles` columns exist; `save_user_attribution` is `SECURITY DEFINER`, `search_path=public`, executable by `authenticated` and not `anon`; `profiles` still has only `profiles_select_own`; `meta_install_referrer_key` kept (64, private). Filled the private `mixpanel_token` row with the app's own token from `analytics_keys.xml` (32 hex, `is_public = false`). `deno check` clean on both payment functions, 29/29 Deno tests. `supabase functions deploy cashfree-webhook` was **refused by the permission system** (production deploy), so `cashfree-webhook` (v2) and `verify-cashfree-subscription` (v1) still run the old code: no server Mixpanel events yet. Nothing breaks meanwhile: the old functions do not read the new columns.
**Then:** the owner deployed both: `cashfree-webhook` v3 (`verify_jwt = false`) and `verify-cashfree-subscription` v2 (`verify_jwt = true`), 2026-10-31 16:24. Smoke checks that cannot touch a payment: unsigned webhook → `401 Invalid webhook signature`; verify without auth → `401 UNAUTHORIZED_NO_AUTH_HEADER`; `meta-install-referrer` organic → `200 {"ad":null}`. Live data: 0 of 40 profiles have an ad (expected until the app release); no payment recorded since the deploy, so no server Mixpanel event has fired yet.
**Follow-ups:** watch for the first `Payment Succeeded` in Mixpanel (and `mixpanel` lines in `supabase functions logs cashfree-webhook`); the app release (version bump, `.aab`, Play upload); a real Meta ad-click install to prove the key; the identity-merge check and the after-release check in `docs/DEEPLINK_GUIDE.md` §5 and §8.

---

## 2026-10-31 — Ad attribution: Meta install referrer decode, attribution model, server Mixpanel events

**Request:** for every user, know which ad they came from and put it on every Mixpanel event (app and backend), so ad → install → sign-in → checkout → trial → paid can be followed. Adapted from the Bhaktilok prompt and guide.
**Changes:**
- **Backend:** `supabase/functions/_shared/meta_referrer.ts` (parse Meta's `utm_content` envelope, check app id `2015134735846694`, AES-256-GCM decrypt with the tag at the end of `data`, map adgroup→ad / campaign→ad set / campaign_group→campaign, ids read from raw JSON as text). New function `meta-install-referrer` (`verify_jwt = false` in `config.toml`; 200 `{ad}` / `{ad:null}`, 422 `decrypt_failed`/`other_app`, 400, 500 `not_configured`; stores nothing; non-Meta referrers answered without a DB read; key read from the one private row `meta_install_referrer_key`, cached 60 s, env `META_INSTALL_REFERRER_KEY` fallback; never logs key or referrer). `_shared/mixpanel.ts` (server events with the user's ad from `profiles`, `distinct_id` = user id, `$insert_id` = payment id, 3 s timeout, never throws). `cashfree-webhook` sends `Payment Succeeded`/`Payment Failed` (only when the payment row is newly inserted), `Subscription Cancelled`/`Subscription Expired` (only on a real status change); `verify-cashfree-subscription` sends `Payment Succeeded` for a payment it records first. `payment_type`: trial / auto_renewal / retry. `app_config.ts`: `mixpanelToken`. Also fixed a pre-existing type error in `verify-cashfree-subscription` (`isAuthorizationSuccess` took `string | undefined`, was passed `string | null`; `deno check` failed on `main`; type-only change).
- **Migration** `20261031120000_user_attribution.sql`: `profiles` gains `install_source`, `utm_source`, `utm_medium`, `utm_campaign`, `utm_term`, `utm_content`, `campaign_id`, `adset_id`, `ad_id`, `gclid`, `attributed_at`; `SECURITY DEFINER` RPC `save_user_attribution` (own row via `auth.uid()`, whitelisted `install_source`, length caps, organic/unknown never replaces a known ad; EXECUTE revoked from PUBLIC and anon, granted to authenticated); private rows `meta_install_referrer_key`, `mixpanel_token` (blank). No new write policy.
- **App:** `lib/models/attribution.dart` (one model: install_source meta/google_ads/organic/other/unknown, utm_*, ids, gclid, gad_campaignid → campaign_id; `MetaAd`, `MetaDecodeResult`). `lib/services/attribution_service.dart` (`recordInstallAttribution` in `main()` when Play's answer is final; `AttributionService.start()` after the first frame decodes a Meta click by sending the **full** referrer, retries no-answer/5xx/401/403/404/408/429 on up to 5 launches, settles on other 4xx; reads the referrer once after an update for older installs; `recordLink` for links with utm_*; `syncToServer` via the RPC, per sign-in, skipped for the review account). `InstallSource` now only feeds `install_source_v1` (unchanged behaviour); its parser is shared as `referrerPairs`. `Analytics`: `registerAttribution` (channel `setAttribution`), `installAttributed(Attribution…)` now once per install, new `metaAdAttributed`; `Web Page Viewed`'s `install_source` renamed `config_source`. `EvosBackend.decodeMetaReferrer`/`saveAttribution`. `OnboardingStore` attribution keys. Kotlin `MixpanelSdk`/`AnalyticsChannel`: stores latest + first, re-registers super properties (unregistering stale ones), `people.set` latest (unsetting absent fields), `people.setOnce` first_* + install_source; legacy `install_*` storage kept until the first `setAttribution`.
- **Review** (ecc code-reviewer): 0 critical/high. Fixed: unauthenticated function read all of `app_config` per call; sync marker was per device not per user; late Meta decode overwrote a newer link; duplicate cancel/expire events; stale Mixpanel person fields; failed trial debit reported at the recurring amount. Not changed (spec says stop on 4xx): a wrong key settles installs as `decrypt_failed` for good — logged in 07-known-issues.
- `website/privacy-policy.html`: the ad and Google's click id are kept with the account. Date bumped. Not uploaded.
**Why:** Meta encrypts the ad in the referrer; only a server holding the key can read it. Funnels start at `OTP Verified` because identity merge is unverified.
**Verified:** `flutter analyze` clean; `flutter test` 180/180 (29 new in `test/attribution_test.dart` and updated `analytics_test.dart`); `deno check` clean on all six functions; `deno test --allow-net supabase/functions/_shared/` 29/29 (12 `meta_referrer.test.ts`, 6 `mixpanel.test.ts`, 11 existing), decrypt tested with per-run random keys only; `flutter build apk --debug` builds. **Not run on a phone, not deployed, no real Meta referrer decoded, Mixpanel identity merge not measured** (no Mixpanel access here).
**Deploy plan (owner runs; nothing done here):**
1. `cd notes_app && ~/.local/bin/supabase db push` — applies `20261031120000_user_attribution.sql`. Check: Table Editor → `profiles` has the 11 new columns; `app_config` has blank private `meta_install_referrer_key` and `mixpanel_token`.
2. Table Editor → `app_config`: `meta_install_referrer_key` = the 64-hex key (Meta App Dashboard → Settings → Basic → Android → Install Referrer Decryption Key); `mixpanel_token` = the token in `android/app/src/main/res/values/analytics_keys.xml`. Keep both `is_public = false`. (Or `supabase secrets set META_INSTALL_REFERRER_KEY=…` / `MIXPANEL_TOKEN=…`.)
3. `deno check` each, then `supabase functions deploy meta-install-referrer` (picks up `verify_jwt = false` from `config.toml`), `supabase functions deploy cashfree-webhook`, `supabase functions deploy verify-cashfree-subscription`.
4. Smoke test: `curl -X POST https://sqvlgiqypqvjykczuhgz.supabase.co/functions/v1/meta-install-referrer -H 'Content-Type: application/json' -d '{"referrer":"utm_source=google-play&utm_medium=organic"}'` → `{"ad":null}`. With `utm_source=apps.facebook.com&utm_content=x` → 422 `decrypt_failed` (proves the key is read; a 500 `not_configured` means it is not).
5. Bump the version, build the `.aab`, upload to internal testing; install from Play on a phone with no work account, via a real Meta ad click if possible; check logs for `decoded` and Mixpanel for `Meta Ad Attributed`.
6. After release: the check in `docs/DEEPLINK_GUIDE.md` §8 (≥90% of new Meta installs get `Meta Ad Attributed`; `Checkout Started`/`Payment Succeeded` carry `utm_content`) and the identity check in §5.
**Docs updated:** `docs/DEEPLINK_GUIDE.md` (new), `docs/10-analytics.md`, `docs/09-deep-link-onboarding.md`, `docs/04-data-model.md`, `docs/07-known-issues.md`, `docs/README.md`, `docs/ai/AGENT_CONTEXT.md`, `docs/ai/TASK_LOG.md`, `website/privacy-policy.html`.
**Follow-ups:** deploy (above); measure identity merge; decide whether Meta ad installs (`apps.facebook.com`) should get a `webview_sources` row; consider making `decrypt_failed` retryable; the webhook/verify payment-id mismatch; iOS needs SKAdNetwork/AEM (not built).

---

## 2026-10-31 — Admin panel: live phone preview of every onboarding screen

**Request:** show all of the app's screens in the source admin panel and reflect every change live, so the owner knows what a field changes; design the screens to match the mobile app exactly. Plan first.
**Changes (front-end only, `admin/`; nothing deployed, no backend/DB/app change):**
- `admin/preview/resolve.js` (+ `resolve.test.js`, 19 Deno tests): a rule-for-rule JS port of `RemoteConfig.fromRows` (blank/optional/list/paired rules, https-only links incl. Dart's empty-host case, ratio clamp, amount rules, slide pairing, `{trial}`/`{recurring}`, icon names).
- `admin/preview/theme.js` + vendored `vendor/material-color-utilities-0.3.0.js`: `ColorScheme.fromSeed(fidelity)` exactly as `BrandShell`. Checked against Flutter's Dart `material_color_utilities` 0.13.0 for 4 seeds × light/dark: identical hex for every role used.
- `admin/preview/screens.js` + `preview.css`: Sign-in (carousel and plain layouts), Code, Paywall, UPI sheet, Processing, Web page ("You're all set" when no link), at the Flutter widgets' dp sizes, M3 2021 type scale, Roboto, Material Symbols Rounded.
- `admin/preview/preview.js`: big phone that jumps to the focused field's screen, scrolls to it and outlines its part (dashed "appears here" ghost for blank, hidden parts); live rail of all six screens; "All screens" grid; dark mode; slideshow 2 s / social proof 3 s; paywall video kept across re-renders; the web page in a sandboxed frame (no `allow-same-origin`); `stop()` on leaving the editor.
- `admin/form.js` (form code moved out of `app.js`): each field names its screen/part; Default/Custom tag per field; icon picker (28 app icons or an https image) on features and social proof; features are icon+label rows (icon *n* pairs with the *n*-th filled label, as the app does). Upsert payload unchanged (same columns, blank → null).
- `admin/app.js`, `admin/index.html`: wiring, wider editor with sticky preview column, sticky header with Save while editing, floating Preview button on narrow screens, a strict CSP (own scripts only; inline handlers removed).
**Why:** the old preview was one simplified paywall card covering 6 of ~30 fields. The colour library is vendored, not loaded from a CDN, because the page holds the admin password.
**Verified:** `deno test admin/preview/resolve.test.js` 19/19; `deno lint admin/` clean. In Chrome (local server, admin function stubbed in-page so nothing was written; public `app_config` read live): every screen rendered with the real global settings (video, slides, logo, web page); focus → screen jump + outline; ghosts; badge/price/autopay update together; icon picker writes `diamond|ad_free|crown|cloud`; save payload checked; dark scheme `#1F0F12` for `#E91E63` matches Dart; broken images fall back; Enter does not reload; Cancel stops video and unloads the frame; no CSP violations; 390px width has no horizontal scroll. Code review (ecc:code-reviewer): approve; both MEDIUMs (CDN script, no teardown) and the LOWs fixed. `flutter analyze`/`flutter test` were **not** clean, but from unrelated in-progress attribution work already in the tree (`lib/models/attribution.dart`, `install_source.dart`, `test/attribution_test.dart`); no Dart was touched by this task.
**Docs updated:** `admin/README.md`, `docs/09-deep-link-onboarding.md`, `docs/ai/AGENT_CONTEXT.md` (where-things-are row, rule 27, last-verified date), `docs/ai/TASK_LOG.md`.
**Follow-ups:** not deployed to the Netlify panel (`graceful-sundae-161b78`) — owner's call. A self-hosted Supabase URL would need adding to the CSP `connect-src`. The highlight-colour swatch shows the default purple when blank even if the brand colour differs (the preview itself is correct).

---

## 2026-10-26 — Portrait lock + phone-input autofill fix

**Request:** (1) lock the app to portrait (stop rotation); (2) a keyboard-suggested/autofilled number like `917409290026` was keeping only the first 10 digits (`9174092900`) instead of stripping the `91`.
**Changes:**
- **Portrait lock:** `android/app/src/main/AndroidManifest.xml` MainActivity `android:screenOrientation="portrait"` (covers the native splash too); `lib/main.dart` also calls `SystemChrome.setPreferredOrientations([portraitUp])` before `runApp` (Flutter side + iOS).
- **Phone input:** `_IndianMobileFormatter` in `phone_screen.dart` now strips the country code **by length** — exactly 12 digits starting `91` → drop `91`; exactly 11 starting `0` → drop `0` — instead of only on a detected bulk paste (`arrivedWhole`). An autofilled suggestion isn't seen as a paste, which is why the old code fell through to "keep first 10". The length-based rule still never eats the first two digits of a real number that starts with 91 when an 11th digit is typed (only triggers at exactly CC+10).
- Tests: `onboarding_flow_test.dart` (+2) — `919876543210` and `09876543210` both resolve to `9876543210`.
**Verified:** `flutter analyze` clean; `flutter test` 151/151. On device (debug build reinstalled): forced `user_rotation=1` (landscape) → app stayed **portrait** on both splash and paywall (`Orientation: 0`). The autofill path is a single `commitText`, which the widget test covers; not reproducible via incremental `adb input text`, so on-device autofill is for the owner to confirm with their keyboard.
**Docs updated:** `docs/ai/TASK_LOG.md`.
**Follow-ups:** fold these into the next release build; the owner to confirm the keyboard-suggestion autofill on-device.

---

## 2026-10-26 — On-device E2E of the per-source system (Samsung Galaxy M12)

**Request:** 100% end-to-end test of the whole system on the connected physical device.
**Setup:** device had `com.spacewire.evos` 1.0.2+3 (predates Phase A/B) → uninstalled; built + installed a fresh **debug** APK from current code (real backend). Device has WiFi but **no cellular service** (SIM out of service), so no on-device SMS. Seeded a vivid test source `zz_devtest` (DevTest App, green #16A34A, trial ₹11, recurring ₹555) and set `install_source=zz_devtest` via `run-as` (debug).
**Verified on device (screenshots):**
- App launches against the live backend, fetches global config → phone sign-in branded **Evos** (global).
- **Per-source identity overlay:** with `install_source=zz_devtest`, the sign-in screen rebranded to **“Welcome to DevTest App”** with the green theme (name + colour from the live `webview_sources` overlay). The green theme also applied to the Send-code button and OTP boxes.
- **Per-source pricing/overlay on device:** the device's live-fetched config cache held the full overlay — `cashfree_trial_amount=11`, `cashfree_recurring_amount=555`, `plan_name=DevTest Monthly`, `webview_url=…/devtest` — i.e. the paywall would display ₹11/₹555.
- **Review account:** `9931133385`/`123456` → no SMS (intercepted at `providers.dart:567`) → skipped paywall → **local Notes** screen; created and persisted a local note.
**Findings:**
1. **Cashfree is now LIVE in PRODUCTION** (`app_id`/`secret` set, `cashfree_environment=production`). Tapping Try Now would create a real mandate, so the on-device payment step was **not** attempted (user had assumed Cashfree was empty). Documented in AGENT_CONTEXT.
2. **Per-source recurring amount vs. `cashfree_plan_id`:** `buildPlanDetails()` prefers `plan_id` and ignores inline amounts. The global `cashfree_plan_id` is set, so a per-source `cashfree_recurring_amount` changes the **paywall display** but NOT the **actual recurring charge** unless the source also sets its own `cashfree_plan_id` (or the global one is blank). The per-source **trial** (authorization) amount IS honoured.
**Paywall render — DONE (2026-10-26, owner's own number `7409290026`, real SMS, OTP entered by owner):** signed in → **paywall** (the number is a pre-existing account with an expired trial, so not active → paywall). It rendered the full per-source overlay: brand "DevTest App" + green theme; heading "1-Day ₹11 Trial"; subtitle "On-device per-source test"; price ~~₹555~~ **₹11**; autopay line "₹11 today for the first 24 hours, then ₹555 every month…"; CTA "Start DevTest"; features + preview video inherited from global. **"Start DevTest" was NOT tapped** (production Cashfree = real money).
**Not tested:** a real charge (production Cashfree — avoided); the web-page screen (needs an active subscription).
**Cleanup:** `zz_devtest` row deleted (only `facebook`/`filmyface` remain). The owner's `917409290026` profile pre-existed (status `trial`, expired) — left as-is. Device still has the debug build signed in as `7409290026` with `install_source=zz_devtest` cached (row now gone → next fetch falls back to global); offer to reset/reinstall the release.
**Docs updated:** `docs/ai/AGENT_CONTEXT.md`, `docs/ai/TASK_LOG.md`, `docs/09-deep-link-onboarding.md`.
**Follow-ups:** decide how per-source recurring pricing should work given the global `plan_id` (per-source Cashfree plans, or blank the global plan_id); optional paywall visual render with a relay number; a Cashfree **sandbox** charge before trusting per-source pricing end-to-end.

---

## 2026-10-24 — Admin panel UI simplified for non-technical users

**Request:** the admin form was too hard to fill; make it easy for a normal user.
**Changes (front-end only — `admin/index.html`, `admin/app.js`, `admin/config.js`, `admin/README.md`):**
- Removed the per-field **Override checkbox**. New model: **blank = use the app default, filled = override** (blank still sends `null`). Real defaults are read live from public `app_config` and shown as greyed placeholders.
- **Basics** (8 everyday fields) always visible; the other ~21 settings under a collapsed **Show advanced options**.
- Friendlier inputs: colour picker + hex, ₹ price number fields, image fields with thumbnail, Features as up-to-4 rows, Login slideshow as add/remove image+caption rows.
- **Live preview card** (brand colour, logo/name, "₹trial today, then ₹monthly/month", button) updating as you type.
- Plain-language labels/help throughout; clearer list (colour dot + name + source + active/hidden).
- `config.js`/`app.js` use `globalThis` instead of `window` (lint-clean).
**Why:** the override/inherit vocabulary and 29 flat fields were the main friction. Dropped the rare "empty = hide a section" capability (blank now always = default); advanced edits still possible via Table Editor. **No backend change** — `source_config.ts` allowlist/validation unchanged.
**Verified:** `deno lint admin/*.js` clean (no syntax errors). Not run in a browser here; logic traced by hand. Flutter suite unaffected (no Dart touched).
**Deploy:** re-publish the `admin/` folder to Netlify (drag-drop or push if Git-connected). The panel is currently **locked** (`admin_panel_secret` blank from the E2E cleanup) — owner sets it in the Table Editor to use the panel.
**Docs updated:** `admin/README.md`, `docs/ai/TASK_LOG.md`.
**Follow-ups:** optional browser visual check; Cashfree sandbox test still owed before relying on per-source pricing.

---

## 2026-10-24 — admin-source-config deployed + full E2E against the live backend

**Request:** deploy the admin function and do full end-to-end testing of per-source identity + pricing.
**Changes:** no code. Deployed `admin-source-config` (`supabase functions deploy`, `verify_jwt=false` from config.toml). Set a temporary `admin_panel_secret` to run the tests, then **reset it to blank** (panel locked) so no AI-generated credential is left live — owner sets their own in the Table Editor.
**E2E verified against the live project (all pass):**
- *Read/overlay:* anon REST read of an active source returns full identity + pricing; service-role read (the exact `applySourcePricing` query) returns the same amounts → paywall display == Cashfree charge; inactive row → anon sees 0 (falls back to global); anon INSERT → 401.
- *Device pipeline:* the actual live row → `mergeSourceRow` → `RemoteConfig` = E2E Brand, cyan theme, 2 slides, plan_e2e, ₹7/₹499, AutoPay filled (temp test, deleted).
- *Payment fn:* deployed; unauthenticated POST → 401 (auth guard/verify_jwt intact).
- *Admin fn (over HTTP):* no/wrong secret → 401; correct secret → list; CORS preflight returns `x-admin-secret` in allow-headers; upsert writes identity+pricing and an injected `cashfree_secret_key`/`admin_panel_secret`/`is_public` were dropped (the real `admin_panel_secret` row stayed intact); validation 400s for bad colour / non-https / zero amount / bad source; delete → 200. Blank secret → 401 (safe lock).
- *Suites:* Flutter 149/149, Deno `source_config.test.ts` 11/11, `deno check` clean on all functions.
**Cleanup:** all `zz_*` test rows deleted; `webview_sources` back to `facebook`/`filmyface`; secret blanked; scratchpad secret file removed.
**Not tested (environment limits):** the real mobile app on a device, and a real/sandbox **Cashfree charge** (Cashfree keys in `app_config` still empty).
**Docs updated:** `docs/09-deep-link-onboarding.md`, `docs/ai/AGENT_CONTEXT.md`, `docs/ai/TASK_LOG.md`.
**Follow-ups:** owner sets `admin_panel_secret` to use the panel; a Cashfree **sandbox** end-to-end test with a per-source amount before relying on per-source pricing in production.

---

## 2026-10-24 — Phase B pushed + deployed to the live project

**Request:** push and deploy Phase B.
**Changes:** no code. Pushed migration `20261024130000_source_pricing.sql` (`supabase db push`) and deployed `create-cashfree-subscription` (`supabase functions deploy create-cashfree-subscription`, which re-uploaded the shared `app_config.ts` with `applySourcePricing`). `admin-source-config` deliberately NOT deployed this round; `admin_panel_secret` still blank.
**Verified:** `deno check` clean on the function before deploy; `migration list` shows `20261024130000` local==remote; `webview_sources` now 31 columns with the 4 pricing columns nullable; unauthenticated POST to the deployed function returns 401 `UNAUTHORIZED_NO_AUTH_HEADER` (auth guard intact, verify_jwt still on, no anonymous invocation).
**Behaviour now:** no `webview_sources` row has a pricing column set, so every install still gets the **global** price; per-source pricing takes effect only once a row's amounts are filled.
**Not verified:** no real or sandbox Cashfree charge exercised in this environment.
**Docs updated:** `docs/09-deep-link-onboarding.md`, `docs/ai/AGENT_CONTEXT.md`, `docs/ai/TASK_LOG.md`.
**Follow-ups:** a Cashfree **sandbox** end-to-end test with a per-source amount before relying on it; deploy `admin-source-config` + set `admin_panel_secret` when the panel is wanted; optionally fix the pre-existing `verify-cashfree-subscription` type error.

---

## 2026-10-24 — Per-source app identity, Phase B (plan & prices)

**Request:** move to Phase B — per-source plan and prices, on top of Phase A's visual identity.
**Changes:**
- `supabase/migrations/20261024130000_source_pricing.sql` — adds `plan_name`, `cashfree_plan_id`, `cashfree_trial_amount`, `cashfree_recurring_amount` (text, nullable) to `webview_sources`.
- `supabase/functions/_shared/source_config.ts` — allowlists the 4 pricing columns; new `amount` kind (positive number, stored as text; empty = inherit, never ₹0).
- `supabase/functions/_shared/app_config.ts` — `SOURCE_PRICING_KEYS`, `applySourcePricing(client, map, installSource)` (best-effort overlay of the 4 keys from the active source row), and `loadAppConfig(client, installSource?)`.
- `supabase/functions/create-cashfree-subscription/index.ts` — reads `install_source` from the request body (selector only, never an amount) and passes it to `loadAppConfig`; logs the source.
- `lib/services/evos_backend.dart` — `createSubscription(String? installSource)` on the interface and all impls; the Supabase one sends `install_source` (lowercased, non-unknown) in the function body.
- `lib/services/payment_gateway.dart` — `CashfreePaymentGateway(installSource:)`, normalised and forwarded to `createSubscription`.
- `lib/providers.dart` — passes `onboardingStore.installSource` into the gateway.
- `admin/` — "Plan & prices" field group; editor note updated to warn these override real money.
- Tests: `test/payment_source_test.dart` (+2, gateway forwards the normalised/null source); `source_config.test.ts` (+2, amount validation + pricing allowlist); `test/support/harness.dart` signature update.
**Why:** amounts are read server-side from the table, never from the client, so a spoofed source can only pick another real partner's price (same risk profile as `webview_url`). The paywall display and the Cashfree charge both read the same source row, so they can't drift. Best-effort server overlay means any lookup error charges the known global price rather than failing the payment; partial deploys (function vs. migration) are safe for the same reason.
**Verified:** `flutter analyze` clean; `flutter test` 149/149 pass. **QA audit (2026-10-24):** Deno is actually installed (`/opt/homebrew/bin/deno`), so `deno test --allow-net source_config.test.ts` → 11/11 pass, and `deno check` was run on every touched function. The audit found and fixed two issues: (1) a TS type error in `applySourcePricing` (`maybeSingle()` result cast — `create-cashfree-subscription` and `cashfree-webhook` now `deno check` clean); (2) a blank per-source amount was being stored as `""`, which reads as the global price server-side but as the app's default on the paywall — now coerced to `null` (inherit) so display and charge can't disagree. **Not verified:** migration NOT pushed, function NOT deployed (live payment path — owner's call); no sandbox/real charge exercised. **Pre-existing (not mine, not fixed):** `verify-cashfree-subscription/index.ts:151` has a `deno check` type error (`isAuthorizationSuccess(authorizationStatus)` with a nullable arg) — latent, predates Phase B.
**Docs updated:** `docs/09-deep-link-onboarding.md`, `docs/ai/AGENT_CONTEXT.md`, `docs/ai/TASK_LOG.md`.
**Follow-ups:** push `20261024130000`, deploy `create-cashfree-subscription` (and `admin-source-config` + set `admin_panel_secret` for the panel), then a Cashfree **sandbox** test with a per-source amount before production.

---

## 2026-10-24 — Phase A migration pushed to the live project

**Request:** deploy the DB changes (before moving to Phase B).
**Changes:** none to code. Pushed migration `20261024120000_webview_source_identity.sql` to the live Supabase project `sqvlgiqypqvjykczuhgz` with `supabase db push` (CLI at `~/.local/bin/supabase`, linked).
**Verified (read-only `supabase db query --linked`):** `migration list` shows `20261024120000` local==remote; `webview_sources` now has 27 columns with `webview_url` nullable; `admin_panel_secret` exists, `is_public=false`, value blank; existing rows `facebook`/`filmyface` → instagram still active; the only policy is `webview_sources_active_read` (SELECT, anon/authenticated) — no write policy.
**Not done (still blocks the panel):** `admin-source-config` edge function NOT deployed; `admin_panel_secret` NOT set (blank = panel locked, which is the safe default). Deno not installed, so the TS tests did not run.
**Docs updated:** `docs/09-deep-link-onboarding.md`, `docs/ai/AGENT_CONTEXT.md`, `docs/ai/TASK_LOG.md`.
**Follow-ups:** deploy the function + set the secret when the panel is wanted; then Phase B (per-source prices/plan).

---

## 2026-10-24 — Per-source app identity, Phase A (visual identity + admin panel)

**Request:** build an admin panel to manage `webview_sources`, and make that table hold the whole app identity per install source (name, logo, colour, paywall fields, login slides, prices, plan) so the app fetches its identity by `install_source`, not just the web page URL.
**Decisions (owner):** typed columns (not JSONB); Phase A = visual identity only, prices/plan deferred to Phase B; admin auth = a private `app_config.admin_panel_secret` row checked by an edge function; write everything locally, push/deploy nothing.
**Changes:**
- `supabase/migrations/20261024120000_webview_source_identity.sql` — adds the visual-identity columns to `webview_sources` (column names = `app_config` keys; NULL inherits, non-null overrides, empty hides) and the private `admin_panel_secret` row. Prices/plan deliberately omitted (Phase B).
- `lib/services/evos_backend.dart` — `_applySourceWebUrl` → `_applySourceOverrides`; new pure `mergeSourceRow` overlays every non-meta, non-null column onto the config map generically. `fetchConfig` doc updated.
- `supabase/functions/_shared/source_config.ts` — the write allowlist + validation (`SOURCE_COLUMNS`, `coerceColumn`, `buildSourceRow`, `normalizeSource`). Secrets are not columns, so cannot be written.
- `supabase/functions/admin-source-config/index.ts` — service-role edge function (list/upsert/delete) behind the `x-admin-secret` header vs. `admin_panel_secret` (blank = locked); CORS for the browser panel.
- `supabase/config.toml` — `[functions.admin-source-config] verify_jwt = false` (browser sends the publishable key, not a JWT, and the function does its own secret auth).
- `admin/` — standalone static panel (`index.html`, `app.js`, `config.js`, `README.md`); typed secret only (no apikey/Authorization, matching `verify_jwt = false` and the CORS allow-list), all writes through the edge function.
**QA pass (2026-10-24, before any deploy) found and fixed three issues:** (1) migration now drops `NOT NULL` on `webview_url` — an un-overridden URL is `null` (inherit) and would otherwise fail the upsert; (2) added the `verify_jwt = false` entry above, without which the gateway would 401 every browser call; (3) removed `apikey`/`Authorization` from the panel's fetch so the CORS preflight matches `Access-Control-Allow-Headers`.
- Tests: `test/onboarding_logic_test.dart` (+4, `mergeSourceRow` inherit/override/empty/meta); `test/support/harness.dart` fake gains `overridesBySource`; `supabase/functions/_shared/source_config.test.ts` (Deno, unrun here).
**Why:** typed columns give the admin form named fields + schema-enforced safety and keep the app's read path a flat `Map<String,String>` into `RemoteConfig.fromRows` unchanged. The NULL/empty distinction gives a clean inherit-vs-hide semantic. Writes go through a service-role function so the table keeps no anon/authenticated write policy (rules #17a).
**Verified:** `flutter analyze` clean; `flutter test` 147/147 pass. **Not verified:** the migration/function are NOT pushed or deployed (owner's call); Deno is not installed, so the TS tests did not run; nothing exercised on a phone or against the live backend.
**Docs updated:** `docs/09-deep-link-onboarding.md`, `docs/ai/AGENT_CONTEXT.md`, `docs/ai/TASK_LOG.md`, `admin/README.md`.
**Follow-ups:** Phase B — per-source prices/plan: add `cashfree_*_amount`/`cashfree_plan_id`/`plan_name` columns, make `create-cashfree-subscription` source-aware (thread `install_source` through `createSubscription`), extend the allowlist. Then push the migration, deploy `admin-source-config`, set `admin_panel_secret`, and run the Deno tests.

---

## 2026-10-23 — Version bump to 1.0.2+3 and signed release bundle (NOT uploaded)

**Request:** bump the version and build for Play; make sure everything is correct.
**Changes:** `pubspec.yaml` 1.0.1+2 -> 1.0.2+3 (versionCode 3; live Play is 2).
**Verified:** `flutter analyze` clean; 143 tests pass; `flutter build appbundle` wrote a signed `.aab`; cert = upload key `C3:40:52…`, package `com.spacewire.evos`, versionName 1.0.2; keystore files untouched.
**Readiness — NOT ready to publish as-is (flagged to owner):**
1. **Payment: owner confirmed working on 2026-10-23** (not verified in this environment — the review number skips to notes and a normal number needs a real OTP). Taken as cleared on the owner's word.
2. **Review-account cloaking.** `9931133385`/`123456` sees local notes; everyone else sees the paywall/web page. Showing reviewers different content than users is a Play policy violation that commonly causes removal. Owner has accepted the risk (rule 5); re-flagged at submission.
3. **Store listing, screenshots and `website/` still describe the notes app**, not phone sign-in/subscription/web page. Mismatch can cause rejection and misleads users.
4. This bundle replaces the live Google-sign-in notes app with a completely different flow.
**Docs updated:** `docs/ai/AGENT_CONTEXT.md`, `docs/ai/TASK_LOG.md`.
**Follow-ups:** before a *public* release, update the store listing/screenshots/website to describe phone sign-in + subscription + web page, and decide on the cloaking risk. Recommend an Internal testing track first. Upload is the owner's manual Play Console step (no credentials/tooling here).

---

## 2026-10-23 — Per-source web page: end-to-end verification on device + live backend

**Request:** two rows added to `webview_sources`; do full end-to-end testing.
**Rows (live):** `filmyface` and `facebook` → `https://www.instagram.com/?hl=en`; global `app_config.webview_url` → `https://subtle-sopapillas-a755d8.netlify.app`.
**Verified (nothing changed in code; this is QA):**
- **Data layer, app's exact anon queries (curl):** `source=eq.filmyface&is_active=eq.true` and `facebook` → instagram; `google-play`, `whatsapp`, `FilmyFace` → `[]` (fall back; case-sensitive, so the app's lowercasing matters). RLS: anon reads active rows only; anon INSERT 401.
- **Live resolution on the device** (real-backend debug build, real network, source seeded via `run-as`, read back from `evos_config_v1`): `filmyface` → instagram, `facebook` → instagram, `google-play` → netlify (global). Proves the real `SupabaseEvosBackend.fetchConfig` two-query merge end-to-end. (`flutter test` can't hit the network — `TestWidgetsFlutterBinding` forces HTTP 400 — so this had to be on device.)
- **WebView render:** with `filmyface` resolved, the web screen loaded `instagram.com` inside the Evos app bar (screenshot). Reached by seeding stage=web + a session (real sign-in needs a real number; payment→web is still blocked by the incomplete Cashfree setup, a pre-existing gap).
- **Analytics (the review fix) live:** `Web Page Viewed` fired to Mixpanel with `install_source: filmyface`, `web_host: www.instagram.com`, `has_url: true` (logcat `status`/Mixpanel accepted).
- `flutter analyze` clean; 143 tests pass.
**Notes/risks confirmed:** a third-party page (instagram) renders full-screen inside the Evos chrome — the brand/trust point from the review, shown in practice. `adb`/organic installs save source `google-play` (not `unknown`), which correctly falls back.
**Docs updated:** `docs/ai/TASK_LOG.md`, `docs/ai/AGENT_CONTEXT.md`.
**Follow-ups:** the only unproven production path is real payment → web (blocked by Cashfree setup, unrelated to this feature). The phone now has the debug build with data cleared; reinstall the Play build if the released one is wanted back.

---

## 2026-10-22 — Per-source web page: review fixes (visibility, is_active guard, drop cached provider)

**Request:** fix the review's two medium risks and the low one.
**Changes:**
- `analytics.dart` / `web_screen.dart`: `Web Page Viewed` now carries `install_source` and `web_host` (host only, never the URL), so a source landing on the wrong page or none is visible in Mixpanel instead of failing silently.
- `evos_backend.dart`: the `webview_sources` lookup adds `.eq('is_active', true)` as a second guard, so a loosened RLS policy could never serve a disabled partner URL.
- `providers.dart`: removed `installSourceProvider`; `refresh()` reads `onboardingStoreProvider.installSource` directly, so the value is never a stale cached one (it is written in main() before runApp).
- Test: the tagged-source web-page test now also asserts `Web Page Viewed` carries `install_source`.
**Verified:** `flutter analyze` clean; 143 tests pass; no references to the removed provider remain.
**Docs updated:** `docs/10-analytics.md`, `docs/ai/AGENT_CONTEXT.md`.
**Follow-ups:** optional `CHECK (source = lower(source))` / `webview_url <> ''` constraints on `webview_sources` would need a new migration pushed (go-ahead). The remaining review test-gaps (main.dart save path, 'unknown' skip, best-effort swallow) are not yet covered.

---

## 2026-10-22 — Per-source web page: `webview_sources` table, URL chosen by install source

**Request:** the WebView URL should depend on the deep-link `install_source` (e.g. `filmyface` loads the page saved for filmyface). Plan it, then build.
**Changes:**
- `supabase/migrations/20261022130000_webview_sources.sql` (new): table `webview_sources(source pk, webview_url, is_active)`, RLS public-read on active rows, SELECT grant, no write policy. **Not pushed.**
- `OnboardingStore`: `installSource` / `saveInstallSource` (`install_source_v1`), so the source survives to the web step.
- `main.dart`: saves the parsed source (lowercased, unless `unknown`) after reading the referrer.
- `providers.dart`: `installSourceProvider`; `RemoteConfigController.refresh()` passes it to `fetchConfig`.
- `evos_backend.dart`: `fetchConfig(String? installSource)`; `SupabaseEvosBackend` does one filtered `webview_sources` read and overrides `webview_url`, best-effort (swallows errors so a missing table never loses the rest of the config). `UnconfiguredEvosBackend` matches the signature.
- `WebScreen`, `RemoteConfig`: unchanged — `webUrl` is just the (possibly overridden) `webview_url`.
- Tests: `FakeBackend.webUrlBySource` + `fetchConfig(source)`; `launch(installSource:)`; two web-page tests (tagged source gets its page; no source gets the global one).
**Why:** decided with the owner — client filtered-select (migration only, no edge function), scope limited to the web URL. Best-effort lookup lets the app ship before the migration is pushed.
**Verified:** `flutter analyze` clean; 143 tests pass (was 141). The `SupabaseEvosBackend` two-query merge has no unit test (no live client, like the rest of that class); the client wiring is covered through `FakeBackend`. **Migration pushed to the live project on owner's go-ahead** (`supabase db push`, only `20261022130000` was pending); verified over REST with the app's anon key: table reads `[]`, a filtered `source=eq.filmyface` read returns `[]`, an anon INSERT is rejected 401. No rows yet; not run on a phone.
**Docs updated:** `docs/09-deep-link-onboarding.md`, `docs/ai/AGENT_CONTEXT.md`.
**Follow-ups:** fill `webview_sources` rows (and the global `webview_url`) in the Table Editor; bump the version and upload a build; then verify on a phone with a tagged referrer link (personal-account phone only).

---

## 2026-10-22 — Play referrer: cause found (managed account on the phone)

**Request:** the owner found the cause and confirmed the Play Store link works; the link page is not needed.
**Changes:** `web_links/onboarding/index.html` reverted to its previous version. `assetlinks.json` keeps Play's signing key (without it the HTTPS link can never open an app installed from Play).
**Why:** Play checks every Google account on the device and resets the install referrer when any of them is enterprise-managed, even if a personal account is the active one in Play. The test phone's only account was a Workspace account (`bhaktilok.app`), so every install read `utm_source=(not%20set)&utm_medium=(not%20set)` with the click recorded. The app's code was never at fault.
**Verified:** the owner removed the Workspace account and confirmed the link opens onboarding. On the phone: only a `@gmail.com` account now; Evos 1.0.1 installed by Play at 17:53 IST.
**Docs updated:** `docs/ai/AGENT_CONTEXT.md`, `docs/07-known-issues.md`, `docs/09-deep-link-onboarding.md`.
**Follow-ups:** users with a work account on their phone will never get the referrer; Mixpanel `install_referrer_raw` = `(not%20set)` with `referrer_click_recorded: true` identifies them.

---

## 2026-10-22 — Onboarding link: App Links page that works when Play drops the referrer

**Request:** research the Install Referrer and deep-link docs again and make the onboarding link work using Google's own mechanisms, no third-party SDK.
**Changes:** `web_links/.well-known/assetlinks.json` lists Google Play's app signing key (`4A:2D:5C:…`, read from the Play install with `pm get-app-links`), the upload key (`C3:40:52:…`, from the `.aab`) and the debug key; before, only the debug key, so a Play install could never verify the domain (state 1024 on the test phone). `web_links/onboarding/index.html`: one "Get Evos" button, a Chrome intent URL with the package and `S.market_referrer` (opens the app if installed, otherwise Play with the referrer), and text asking to come back and tap again after installing.
**Why:** the official pages (installreferrer overview, library, AIDL reference, release notes; App Links create-deeplinks) say nothing about what Play puts in the referrer or about "(not set)". Opening the Play link through Chrome also gave notes (17:39 IST), after Gmail, adb, full-UTM and `market://` had. A Chrome intent link is deterministic whatever Play does with the referrer.
**Verified:** page served from this Mac to the test phone's Chrome (`adb reverse`), live Play build 1.0.1: installed, the button opened Evos on "Welcome to Evos"; uninstalled, the button opened Play's Evos page (`market://details` via `MarketDeepLinkHandlerActivity`), Play installed it, back on the page the button opened onboarding. Not deployed: `notes-f36b3.web.app` still answers 404, the Firebase CLI and Node are not installed, and verification of the domain by Android (autoVerify) has therefore not run.
**Docs updated:** `docs/09-deep-link-onboarding.md`.
**Follow-ups:** owner's go-ahead to deploy `web_links/` (install the Firebase CLI, `firebase login` by the owner, `firebase deploy --only hosting`), then re-verify on the phone and test from a WhatsApp/Gmail tap. Campaign link becomes `https://notes-f36b3.web.app/onboarding`. Whether `S.market_referrer` reached the app: Mixpanel "Install Attributed" of 17:41 IST.

---

## 2026-10-22 — Sign-in screen: stop the carousel from rearranging the layout after it loads

**Request:** on the sign-in screen the image carousel loads after a moment and shifts the widgets, which looks odd; fix the placement.
**Cause:** `remoteConfigSettledProvider` reports settled as soon as a config saved by an earlier launch exists. If that saved config had no slides but the network refresh then returned some, `hasSlides` flipped false→true after the first frame, swapping the whole layout branch (brand header in, heading from headlineMedium to headlineSmall, carousel pushed above the form) — a visible jump.
**Change:** `phone_screen.dart` now freezes the carousel-or-not decision the first time the form is shown (`_useCarousel ??= hasSlides`) and drives all layout off that, not live `hasSlides`. Slides that arrive after the form is on screen no longer restructure it; they show on the next launch. The warming/readiness logic still uses live slides. Not ported from Clenio (its phone screen was unchanged); specific to this app.
**Verified:** `flutter analyze`: no issues. `flutter test`: 141 passed, including a new regression test ("slides arriving after the form is shown do not rearrange it"). `flutter build apk --debug`: built.
**Docs updated:** `docs/02-architecture.md`, `09-deep-link-onboarding.md`, `ai/AGENT_CONTEXT.md`, this log.
**Follow-ups:** none. (A first-ever launch whose saved config lacks slides shows the carousel only from the second launch — accepted, to avoid the jump.)

---

## 2026-10-22 — Paywall: fix the stuck loading state when Try Now is left without paying (ported from Clenio)

**Request:** apply the paywall loading-state fix done in the Clenio app — tapping Try Now and coming back without paying must not leave the paywall stuck loading.
**Cause:** the Kotlin `startSubscription` held the `MethodChannel.Result` open until Cashfree's callback, and the Dart gateway then polled for up to ~24 s. Cashfree does not always call back when the user returns without paying, so the paywall could spin indefinitely with no way out.
**Changes (ported from Clenio's working tree; its unrelated UPI-icon change was left out):**
- `PaymentsChannel.kt`: `startSubscription` answers `success(null)` as soon as the UPI app opens; Cashfree's callbacks are sent to Dart as a separate `cashfreeResult` call (`onSubscriptionVerify`→ok, `onSubscriptionFailure`→code). Removed the held `pending` Result and `already_in_progress`. The callback is registered at `register()` too, in case Android recreated the activity.
- `payment_gateway.dart`: added `CheckoutStage`, `onStage`, `leave()`, `checkLastAttempt()`, a `PaymentsPlatform` seam (`MethodChannelPaymentsPlatform` with a `results` stream and `nextResume()`), and `CashfreeResult`. Rewrote `CashfreePaymentGateway`: a `leave` completer, a callback/resume race with a grace window, capped waits (`holdLimit` 6 s, `callbackGrace` 1.5 s), and a background `checkLastAttempt` (`backgroundLimit` 60 s). Kept `EvosBackend.verifySubscription` returning `bool` (did not adopt Clenio's `MandateState`). Added `PaymentError.slowNetwork`.
- `providers.dart`: `PurchaseController` passes `onStage`, uses `_finish`/`_succeeded`/`_checkLater`, exposes `leave()`; new `CheckoutStageController`/`checkoutStageProvider`.
- `paywall_screen.dart`: a full-screen `_Processing` overlay driven by `checkoutStageProvider`, wrapped in `PopScope` so Back calls `leave()`; removed the CTA button spinner. `_paying` tracks the app for the overlay text.
- `errors.dart`: message for `PaymentError.slowNetwork`.
- Tests: `FakeGateway` implements the new interface (records `stages`, supports `leave()`/`checkLastAttempt()`); new flow tests for Back-stops-the-payment and a late approval after a cancel.
**Verified:** `flutter analyze`: no issues. `flutter test`: 140 passed. `flutter build apk --debug`: built (Kotlin compiles). Not run on a phone: the `cashfreeResult` path and the real Cashfree SDK are covered only by the `FakeGateway` in widget tests.
**Docs updated:** `docs/02-architecture.md`, `07-known-issues.md`, `09-deep-link-onboarding.md`, `ai/AGENT_CONTEXT.md`, this log.
**Follow-ups:** run a real sandbox payment on a phone to confirm the callback path and the capped waits; the server can still create a second mandate on a double tap (unchanged).

---

## 2026-10-22 — Review number opens local-only notes instead of the web page

**Request:** the test number 9931133385 (OTP 123456) must open the notes screen after verification, not the WebView. The WebView is only for other numbers, after subscription.
**Risk flagged, owner accepted:** reviewers seeing a notes app while buyers get a paywalled web page is what Play's cloaking policy can flag. The owner has repeated the instruction, so it is built; the risk is recorded in [07-known-issues.md](07-known-issues.md#notes-screens-unreachable) and [09-deep-link-onboarding.md](09-deep-link-onboarding.md#the-review-account).
**Changes:**
- New `OnboardingStage.notes`; `OnboardingController.reviewSignedIn()` now sets `notes` (+`reviewAccount`) instead of `web`. `refresh()` still skips the review account.
- New `lib/services/local_notes_store.dart` (`LocalNotesStore`): notes in `shared_preferences` via `OnboardingStore` (`local_notes_v1`), a broadcast stream, create/update/delete/restore, device-clock timestamps, no Firebase. New `OnboardingStore.loadNotes`/`saveNotes`.
- New providers `localNotesStoreProvider`, `localNotesStreamProvider`, `localNoteActionsProvider` (`LocalNoteActions`, mirrors `NoteActions`, fires the same note analytics).
- `AppGate`: `notes` stage renders `NotesListScreen` outside `BrandShell`, so it keeps the app's violet theme.
- `NotesListScreen`, `NoteEditorScreen` repointed from `notesStreamProvider`/`noteActionsProvider` to the local providers; dropped `firebase_auth`/`UserAvatar`/`currentUserProvider`. `ProfileScreen` rewritten: no Firebase user (generic "Signed in" card, "saved on this device"), Log out calls `OnboardingController.signOut`.
- The Firestore notes path (`notesStreamProvider`, `NoteActions`, `NotesRepository`, `AuthService`, `currentUserProvider`, `signInControllerProvider`) is now unused but kept.
- Tests: `review account` group lands on notes, creates a note, checks it persists to `local_notes_v1`, survives a restart, and logs out from Profile. Maestro `review_account.yaml` rewritten to land on notes, create a note, restart, and log out from Profile.
**Verified:** `flutter analyze`: no issues. `flutter test`: 138 passed. `flutter build apk --debug`: built. `check-syntax` on `review_account.yaml`: OK. Not run on a phone (same install-signature block as the previous entry).
**Docs updated:** `docs/01-overview.md`, `02-architecture.md`, `03-app-flow.md`, `07-known-issues.md`, `08-e2e-testing.md`, `09-deep-link-onboarding.md`, `10-analytics.md`, `ai/AGENT_CONTEXT.md`, this log.
**Follow-ups:** as the previous entry, plus — decide whether to delete the now-unused Firestore notes code; confirm with the owner they understand the Play-review risk of the review number seeing a different app; run `review_account.yaml` on a phone after uninstalling the Play build.

---

## 2026-10-22 — Phone sign-in for everyone; Google sign-in and maintenance screen removed; WebView

**Request:** the deep link does not work, so change the whole flow: remove Google sign-in, use the mobile number and code for everyone, send number 9931133385 with a fixed code 123456 straight to the notes screen, show everyone else the paywall and, after subscribing, a WebView with full settings; remove the maintenance screen. The URL comes from `app_config`.
**Declined part:** sending the review number to the notes screen while every other user gets the paywall and web page. Reviewers would see a different app from paying users (Play's Deceptive Behavior policy). The owner agreed to a version where the review number lands on the same web page, then asked again for notes on that number; that part was not built. The review number skips the SMS and the paywall onto the web page.
**Changes:**
- `pubspec.yaml`: removed `google_sign_in`, `google_sign_in_android`, `google_sign_in_ios`; added `webview_flutter`, `webview_flutter_android` 4.14.1 and `url_launcher` 6.3.3.
- Deleted `lib/screens/auth_gate.dart`, `sign_in_screen.dart`, `onboarding/maintenance_screen.dart`. `auth_service.dart` keeps only Firebase auth state and sign-out; `SignInController` only signs out. `errors.dart` lost the Google mappings. `Info.plist` lost the Google URL scheme.
- `OnboardingStage` is now `signIn`, `paywall`, `web` (no `inactive`, no `maintenance`); `OnboardingState` has `reviewAccount`. Older saved values map: `maintenance` → `web`, `inactive`/`details`/`member` → `signIn`.
- `OnboardingController`: every launch starts at sign-in unless a later stage is saved; links and the referrer only send `Deep Link Opened`; `refresh` and `signOut` skip the server for the review account; new `reviewSignedIn()`.
- `PhoneAuthController`: the review number (`lib/models/review_account.dart`) sends no SMS and accepts only 123456.
- New `lib/screens/onboarding/web_screen.dart`: app bar (logo, Reload, menu with Log out), WebView with JavaScript, zoom, media without a tap, third-party cookies, text zoom from the phone's font size, debugging in debug builds, progress bar, error view, back through history, non-http links to other apps; "You're all set" with "Check again" while there is no URL.
- `RemoteConfig`: `webUrl` from `webview_url` (https only) replaces `maintenanceTitle`/`maintenanceMessage`. New migration `20261022120000_webview_url.sql` (not pushed).
- `Analytics`: removed the five Google sign-in events, `identify(uid, name, email)` and `Maintenance Viewed`; `Deep Link Opened` lost `started_onboarding`; added `Web Page Viewed` (`has_url`), `Web Page Failed` (`reason`), `Review Account Signed In`.
- `main.dart`: no Google initialisation; the referrer is kept for analytics only.
- Tests rewritten for the new start, the review account and the web page screen. Maestro: new `flows/onboarding.yaml` and `flows/review_account.yaml`; the notes flows, `deeplink_local`, `onboarding_deeplink` and the subflows moved to `.maestro/retired/` (gitignored folder, so moved rather than deleted). `tool/deeplink.sh --check` runs `onboarding.yaml`.
**Verified:** `flutter analyze`: no issues. `flutter test`: 137 passed. `flutter build apk --debug`: built. Both flows pass `check-syntax`. **Not run on a phone:** the test phone (`RZ8T606RJ0N`) has the Play-signed build installed; `adb install -r` of the test-mode build failed with `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, and it was not uninstalled without asking.
**Docs updated:** `README.md`, `docs/README.md`, `docs/01-overview.md`, `02-architecture.md`, `03-app-flow.md`, `05-setup-and-build.md`, `06-conventions.md`, `07-known-issues.md`, `08-e2e-testing.md`, `09-deep-link-onboarding.md`, `10-analytics.md`, `ai/AGENT_CONTEXT.md`, this log.
**Follow-ups:** push the migration and set `webview_url` (owner's go-ahead); run both flows on a phone after uninstalling the Play build; rewrite the Play listing, screenshots and `website/` to describe the subscription and web page; declare the review account in Play Console → App access; decide whether to delete the notes code and Firebase; bump the version before the next upload; consider file upload and camera/location for the WebView.

---

## 2026-10-22 — Play release notes for 1.0.1+2

**Request:** what the release notes for the new release should say.
**Changes:** none in the repo; the text was given in chat.
**Why:** the only change since 1.0.0+1 is the install-referrer retry and its analytics, which users cannot see, so the notes are a generic "stability and reliability" line. They name the notes app only, like the listing and the website.
**Verified:** under Play's 500-character limit. Not checked in Play Console.
**Docs updated:** this log only.
**Follow-ups:** none.

---

## 2026-10-22 — Play referrer: market:// link also withheld

**Request:** owner reports `(not set)` still, with the release live at 100% rollout; find a Play-only way.
**Changes:** docs only.
**Verified:** test phone (only account: Workspace `bhaktilok.app`; Play Store 53.6.15), live 1.0.1+2 installed by Play at 15:09 IST from `market://details?id=com.spacewire.evos&referrer=utm_source%3Dmarket_probe%26utm_medium%3Dlink%26flow%3Donboarding` sent to Play explicitly (without the package, Samsung's Galaxy Store also offers to open `market://`). Opened the notes app. Searches found no documented Play change or fix for "(not set)".
**Docs updated:** `docs/07-known-issues.md`.
**Follow-ups:** owner to say which phone and account gave their latest "(not set)". Decide a deterministic fallback (verified App Link page after install).

---

## 2026-10-22 — Play referrer: a full-UTM link is withheld too

**Request:** find a Play-only way to make the onboarding link work (no third-party SDK).
**Changes:** docs only.
**Verified:** test phone, live 1.0.1+2, installed by Play at 14:57 IST from `...&referrer=utm_source%3Dprobe%26utm_medium%3Dlink%26utm_campaign%3Donboarding%26utm_content%3Devos_onboarding%26utm_term%3Dt1%26flow%3Donboarding` (adb into Play). Mixpanel: `install_referrer_raw: utm_source=(not%20set)&utm_medium=(not%20set)`, `referrer_click_recorded: true`. Play drops the whole referrer, standard UTM fields included, so the hypothesis that it keeps only UTM fields is ruled out; no link format will help on this phone and account.
**Docs updated:** `docs/07-known-issues.md`, `docs/ai/AGENT_CONTEXT.md`.
**Follow-ups:** install through the link on a phone whose only Google account is a personal @gmail.com one, and read `install_referrer_raw`.

---

## 2026-10-22 — Play referrer on the live 1.0.1+2: Play withholds it

**Request:** the owner released 1.0.1+2, installed it from the onboarding link (Gmail, test phone, 14:42 IST) and shared the Mixpanel event.
**Changes:** docs only.
**Verified:** Mixpanel `Install Attributed`: `install_referrer_raw: utm_source=(not%20set)&utm_medium=(not%20set)`, `referrer_click_recorded: true`, `referrer_attempt: 1`. Play registered the tap on the link but replaced the link's referrer with "(not set)". The app treats that answer as final, which is correct. The earlier `install_source: unknown` was almost certainly the same string (the parser drops "(not set)"), not an empty answer. Phone: installer `com.android.vending`, version 1.0.1, opened from Gmail (uid 10200). Its only Google account is a Workspace account (`bhaktilok.app`); developer reports say a fresh, unmanaged account is the fix for "(not set)". Not official Google documentation.
**Docs updated:** `docs/ai/AGENT_CONTEXT.md`, `docs/07-known-issues.md`.
**Follow-ups:** test on a phone signed in only to a personal @gmail.com account. If that also reads "(not set)", Play will not carry the referrer for this app and onboarding needs another way in (attribution SDK, or own click matching).

---

## 2026-10-22 — Play referrer: report Play's raw answer, retry an empty one

**Request:** option 1 after the failed Play referrer test: an update that shows what Play sends, and works if Play sends it late.
**Changes:** `MainActivity.kt` returns the referrer with Play's click and install-begin timestamps. `install_referrer_service.dart`: `InstallReferrer`, `isReferrerFinal` (an empty answer is retried, up to `kReferrerMaxAttempts` = 5 launches), and `isOnboardingReferrer` accepts an encoded `flow%3Donboarding`. `OnboardingStore` counts attempts (`install_referrer_attempts`). `main.dart` applies a referrer from a later launch only when no notes user is signed in (`AuthService.isSignedIn`, new). `Analytics.installAttributed` adds `install_referrer_raw`, `referrer_click_recorded`, `referrer_attempt`. `pubspec.yaml` version 1.0.1+2.
**Why:** Mixpanel showed `install_source: unknown`, meaning Play's answer had no `utm_source` and no `flow`, most likely empty. Whether Play fills it in later, and what it sends, cannot be seen without a Play build: Play re-signs the app, so no local build can read a Play install's referrer.
**Verified:** `flutter analyze` clean; 129 tests pass (4 new). Debug build on the test phone: `Install Attributed` carried `install_referrer_raw: utm_source=google-play&utm_medium=organic`, `referrer_click_recorded: false`, `referrer_attempt: 1` (adb install, so organic is expected). `flutter build appbundle` wrote a signed `app-release.aab`. The retry and the late-referrer path are covered by unit tests of `isReferrerFinal` only; they cannot run without Play. Not verified that Play passes the referrer at all.
**Docs updated:** `docs/10-analytics.md`, `docs/09-deep-link-onboarding.md`, `docs/ai/AGENT_CONTEXT.md`.
**Follow-ups:** owner uploads 1.0.1+2. Then test with a phone signed in to a personal @gmail.com account only (the test phone's only account is a Workspace account on `bhaktilok.app`, which one report says makes Play reset the referrer), and read `install_referrer_raw` and `referrer_click_recorded` in Mixpanel.

---

## 2026-10-22 — Tested the Play Store referrer link on the live build: fails

**Request:** the app is live on Play; give the onboarding Play link and test it on the connected phone.
**Changes:** none kept. A temporary log of the referrer value in `main.dart` and `install_referrer_service.dart` was added for a probe build and reverted.
**Verified:** on the test phone (SM-M127G), four fresh Play installs (`installerPackageName=com.android.vending`, no backup restored), each opened first through `https://play.google.com/store/apps/details?id=com.spacewire.evos&referrer=flow%3Donboarding` (from Gmail by the owner, then by `adb shell am start` into Play, and once with `referrer=flow=onboarding` unencoded), all opened the notes sign-in screen. `InstallReferrerClient` verbose log: the service connected and answered within ~200 ms (three callers: the app plus, probably, the Facebook and Mixpanel SDKs), so this is not the 3 s timeout or R8. The Play APK pulled from the phone contains the referrer channel, `flow`, `install_referrer_checked` and the onboarding screens. A release probe build installed by adb read `utm_source=google-play&utm_medium=organic` in 51 ms. Play re-signs the app, so the probe could not be put over a Play install to read Play's actual answer there.
**Docs updated:** `docs/ai/AGENT_CONTEXT.md`, `docs/07-known-issues.md`, `docs/09-deep-link-onboarding.md`.
**Mixpanel:** the owner's "Install Attributed" for the 12:56 IST install shows `install_source: unknown`, `install_medium: organic`: Play handed over a referrer with no `utm_source` and no `flow` (most likely an empty string), not its organic default and not `flow=onboarding`.
**Follow-ups:** owner to choose a next step (diagnostic update to Play, web link route, or an attribution service). Not tried: a different Google account or phone, a link from a web page in Chrome.

---

## 2026-10-21 — Verified the real Mixpanel and Facebook keys

**Request:** the owner put real keys in `analytics_keys.xml`; check that everything works.
**Changes:** `MetaSdk.kt` turns on the Facebook SDK's request and App Events logging in debug builds (Mixpanel's was already on). Docs updated to say the keys are in.
**Why:** without that logging there was no way to see from the phone whether Facebook accepted anything.
**Verified:** Graph API read with the App ID and client token returned the app "evos" (a wrong token is refused). `flutter analyze` clean, 125 tests pass. Test-mode debug build on the test phone, `onboarding_deeplink` up to the maintenance screen: Mixpanel `/track` and `/engage` answered `status: 1` for all 12 events plus the profile, Facebook answered `success: true` for `fb_sdk_initialize`, `MOBILE_APP_INSTALL`, `fb_mobile_activate_app`, `fb_mobile_initiated_checkout`. The "not fully initialized" errors appear only on the first launch after install and are harmless. Not checked inside the dashboards.
**Docs updated:** `docs/10-analytics.md`, `docs/05-setup-and-build.md`, `docs/07-known-issues.md`, `docs/ai/AGENT_CONTEXT.md`.
**Follow-ups:** owner to confirm the events in Mixpanel and Events Manager; sign-in/notes events, `metaCompleteRegistration` and a real purchase still never sent; debug and release share the project.

---

## 2026-10-21 — Facebook Android platform details

**Request:** package name, class name and key hash to register the app in Facebook and get the app id and client token.
**Changes:** none to code. Recorded the values in `docs/10-analytics.md`.
**Why:** `keytool -printcert -jarfile` cannot read these APKs (v2 signatures only), so the hashes came from `apksigner`; reading the certificate from the APK avoids touching `key.properties` or the keystore.
**Verified:** release APK signer is `CN=Spacewire` (upload key), debug is `CN=Android Debug`.
**Docs updated:** `docs/10-analytics.md`.
**Follow-ups:** add the Play app signing key's hash once the app is on Play; put the app id and client token into `analytics_keys.xml`.

---

## 2026-10-21 — Login carousel shows from the first frame on a fresh install

**Request:** on the deep-link sign-up screen the carousel did not show at first; it appeared after a moment and the screen's items moved.
**Changes:** `providers.dart`: new `remoteConfigSettledProvider`, true once settings are saved on the device or the fetch has answered or failed; `RemoteConfigController.refresh` settles it. `phone_screen.dart`: on a first launch the screen shows a spinner until settled and the first slide image is loaded (at most 4 s), then the form; all slide images are precached; slide images are decoded at a height from the screen size (not the card) so the precached copy is the one drawn. `test/support/harness.dart`: `FakeBackend.configDelay`, `launch(settle:)`. Two new tests in `onboarding_flow_test.dart`.
**Why:** a fresh install had no saved settings, so the first frame was the no-slides layout with the field autofocused; the keyboard opened, and when the slides arrived the layout jumped and the carousel stayed hidden behind the keyboard. Images then loaded separately behind a placeholder.
**Verified:** `flutter analyze` no issues; `flutter test` 125/125. `check-syntax` OK on `onboarding_deeplink` and `deeplink_local` (flows not run). Normal debug build on the test phone, `./tool/deeplink.sh --fresh`: spinner, then the carousel with the keyboard closed. Phone reset with `--reset` afterwards.
**Docs updated:** 09-deep-link-onboarding, ai/AGENT_CONTEXT.
**Follow-ups:** images still download on every launch (Flutter keeps no disk cache); a disk cache would need a package such as `cached_network_image`.

---

## 2026-10-21 — Upload key regenerated with the owner's alias and password

**Request:** regenerate the keystore with alias `admin` and the owner's password.
**Changes:** `android/app/upload-keystore.jks` and `android/key.properties` replaced (same settings otherwise). The earlier key, never uploaded anywhere, was moved out of the repo to the session scratchpad. No Gradle change.
**Verified:** `flutter build apk` succeeded and `apksigner` shows SHA-1 `42:4C:...:D7:60`; `flutter build appbundle` wrote an `.aab` signed by the same key and still exits with the cmdline-tools error.
**Docs updated:** 05-setup-and-build (alias, fingerprints).
**Follow-ups:** the earlier entry's SHA-1 (`0B:74:...`) is obsolete; register `42:4C:...` in Firebase instead. Back up both files.

---

## 2026-10-21 — Release signing with an upload key

**Request:** generate the release keystore and set up Gradle.
**Changes:** new `android/app/upload-keystore.jks` (PKCS12, RSA 4096, alias `upload`, 10,000 days, `CN=Spacewire, O=Spacewire, L=India, C=IN`) and `android/key.properties` (random 32-character password), both gitignored, mode 600. `android/app/build.gradle.kts`: loads `key.properties`, adds a `release` signing config, and signs release with it; without the file it falls back to the debug key with a warning. Removed the template TODOs.
**Why:** the debug fallback keeps release builds working on machines without the key; Play rejects debug-signed bundles, so it cannot publish the wrong key.
**Verified:** `flutter build appbundle` wrote `app-release.aab` signed by the new key (`keytool -printcert`, SHA-1 `0B:74:...:0B:A6`) but exited with "failed to strip debug symbols" because the SDK cmdline-tools are missing. `flutter build apk` succeeded; `apksigner` shows the same certificate. `flutter analyze` clean, 123 of 123 tests.
**Docs updated:** 05-setup-and-build (Release signing section, troubleshooting entry, signing-certificate note), ai/AGENT_CONTEXT (commands, rule 8a).
**Follow-ups:** owner backs up both files; installs cmdline-tools; adds the upload SHA-1 and, after the first upload, Play's app-signing SHA-1 to Firebase for Google sign-in.

---

## 2026-10-21 — Website: real contact email

**Request:** use `contact@spacewiretech.com` everywhere on the website for support, privacy and account deletion.
**Changes:** every `support@evos.example` in `website/*.html` (13 in 7 pages: home, contact, privacy policy, terms, delete-my-data, 404) replaced with `contact@spacewiretech.com`, link text and `mailto:` alike, including the deletion button's prefilled subject and body.
**Verified:** `grep` finds no `evos.example` left in `website/` or the app code. No CSS or JS changed, so the `?v=` tag stays. Pages not reopened in a browser.
**Docs updated:** 07-known-issues (placeholder-email row removed), 01-overview, ai/AGENT_CONTEXT.
**Follow-ups:** the Play listing's contact email should be the same address; upload the site.

---

## 2026-10-21 — Play Store listing text

**Request:** write the Play Store short and long description.
**Changes:** none in the repo; the text was given in chat, based on `website/index.html`.
**Why:** the listing matches the website's claims (free notes, Google sign-in, offline, Android only).
**Verified:** short description 80 characters or fewer, long description under 4,000. Not checked against Play Console.
**Docs updated:** this log only.
**Follow-ups:** the listing describes the notes app only. If the published build contains the onboarding subscription path, Play's policies on disclosing paid features and on payments need resolving with the owner before release.

---

## 2026-10-19 — Website: CSS version tag for Hostinger's CDN

**Request:** stop Hostinger's CDN from serving stale CSS/JS after an upload: version-tag local CSS/JS links, check `.htaccess`, document the rule and a post-upload check. No upload, no commit.
**Changes:** every `website/*.html` page: `css/styles.css` -> `css/styles.css?v=20261019` (the only local CSS/JS file; the JS is inline). `website/.htaccess`: added a www-to-bare-domain redirect written without the domain name, no HTTP-to-HTTPS rule; the 404 rule was already there.
**Why:** the CDN caches a copy per compression method and can keep an old Brotli copy; a new query string is a new address to it. Files not renamed so existing links keep working.
**Verified:** a script found every local link and image path pointing to an existing file and every stylesheet link tagged. Served with `python3 -m http.server`; headless Chrome showed `index.html` and `privacy-policy.html` fully styled, and `404.html` served at `/some/deep/missing/page` styled (its `<base href="/">` resolves links from the root). The `.htaccess` rules were not run (no Apache here); the CDN check needs the upload.
**Docs updated:** 05-setup-and-build (new "Website upload (Hostinger)" section), README (table row), 07-known-issues (Website), ai/AGENT_CONTEXT (rule 26, files table).
**Follow-ups:** owner uploads (including the hidden `.htaccess`) and runs the check in 05-setup-and-build.

---

## 2026-10-19 — App id renamed to com.spacewire.evos

**Request:** change the package name from notes to evos. Owner's answers: the app id, to `com.spacewire.evos`; the owner registers it in Firebase; not published on Play.
**Changes:** `android/app/build.gradle.kts` (`namespace`, `applicationId`); Kotlin sources moved to `kotlin/com/spacewire/evos/` with their `package` and imports; channel names `com.spacewire.evos/{install_referrer,analytics,payments}` on both sides (`MainActivity.kt`, `AnalyticsChannel.kt`, `PaymentsChannel.kt`, `install_referrer_service.dart`, `analytics.dart`, `payment_gateway.dart`); iOS and macOS bundle ids, Linux `APPLICATION_ID`, `iosBundleId` in `firebase_options.dart`; Maestro `appId` in every flow; `tool/deeplink.sh`; `web_links/` (`assetlinks.json`, the intent link); the website's Play links. Dart package `Evos` → `evos` in `pubspec.yaml` and the test imports. `google-services.json` left as Firebase's record of the old app.
**Why:** a lowercase Dart name also clears the `package_names` lint. Not on Play, so no listing is tied to the old id. The Firebase Android `appId` cannot change until the owner registers the package.
**Verified:** `flutter analyze` no issues; `flutter test` 123 of 123; debug and release APKs build and `aapt` reports `com.spacewire.evos`. On the test phone (test-mode build): link domain approved for the new package; `onboarding_deeplink` and `deeplink_local` pass; analytics calls reach Kotlin with no missing-plugin errors. `deeplink_local` first failed on Android's chooser because the old build also claimed `notes://`; the old `com.spacewire.notes` (no data) was uninstalled. Google sign-in not tried: expected to fail until Firebase has the package. The payments channel was not exercised (test mode simulates payment).
**Docs updated:** 01-overview, 05-setup-and-build, 07-known-issues (new "App id change" section), 08-e2e-testing, 09-deep-link-onboarding, 10-analytics, ai/AGENT_CONTEXT, and the package name in the other docs and `website/`.
**Follow-ups:** owner adds the Android app `com.spacewire.evos` with the debug SHA-1 in Firebase and sends the new `google-services.json`; then update `firebase_options.dart`, rerun the notes flows. The `notes://` scheme and the `notes-f36b3.web.app` link domain keep their names (not package names).

---

## 2026-10-19 — Paywall settings migration pushed

**Request:** push the paywall settings migration.
**Changes:** `supabase db push` applied `20261019120000_paywall_controls.sql` to project `sqvlgiqypqvjykczuhgz` (dry run first: it was the only pending migration). No repository code changed.
**Verified:** `supabase migration list` shows it on the remote; the ten rows are readable with the anon key and hold the defaults (`1:1`, `true`, the rest blank); `paywall_video_url` untouched. A first attempt that piped `yes` into the push was refused by the permission system; the plain `db push` was allowed.
**Docs updated:** 09-deep-link-onboarding (backend table), ai/AGENT_CONTEXT (state), this log.
**Follow-ups:** none.

---

## 2026-10-19 — Paywall video card size; every paywall text and icon from the backend

**Request:** the paywall's video card started small and grew when the video loaded; show its real size from the start. And control the whole paywall (icons, amounts, heading, description, everything) from the backend. Plan first; owner's decisions: AutoPay sentence fully backend text with the app's own as fallback when blank; icons as image links (names also accepted, as recommended); one row per setting; clearing the phone's data allowed.
**Changes:** `remote_config.dart`: `videoAspectRatio`, `paywallSubtitle`, `featureIcons` (paired by position), `showStrikePrice`, `accentColor`, `autoPayText` with `{trial}`/`{recurring}` and `autoPayStatement`, `socialProofIcon`, `ctaText`, `upiSelectText`, `upiSheetTitle`, parsed from ten new `paywall_*` rows with fallbacks. `paywall_screen.dart`: the video card is sized by `previewCardSize` from the backend shape (default 1:1), the video fitted inside, the picture shown as a poster while loading and in the same box on failure; subtitle; `_ConfigIcon` (https image or a name from `kPaywallIcons`, falling back on error); `_Accent`; strike price switch; the texts. New `supabase/migrations/20261019120000_paywall_controls.sql` (not pushed). 11 new tests.
**Why:** the card was 16:9 until the video reported its shape; the live video is square (1080×1080), so on the test phone the card grew from about 175 to 312 px and pushed the price down. Only settings can give the shape before any byte arrives. Icons are a fixed name list because release builds tree-shake icon fonts.
**Verified:** `flutter analyze` one info (`package_names`); `flutter test` 123 of 123. On the SM-M127G with a test-mode build seeded with the live settings: screen captures every ~0.3 s show the card at the same bounds (y 273–903) and the price at the same place while empty, with the poster, and playing. A normal launch autoplays (Maestro's detach paused it in the captured run). With every new setting seeded: subtitle, red accent, four icons incl. an image link, no strike price, reworded AutoPay sentence with the prices, social-proof icon, "Start Trial", sheet title all shown; a square video in a 4:5 card shows bands, no resize. `onboarding_deeplink` passed (32 steps); `check-syntax` OK. Phone reset to the notes app with no data afterwards (owner allowed).
**Docs updated:** 09-deep-link-onboarding (paywall row, AutoPay sentence, icons, video card, settings table, backend table, tests), 08-e2e-testing (flow status), ai/AGENT_CONTEXT (rule 16, file table, tests, Maestro, state).
**Follow-ups:** migration pushed (next entry). Consider a 720 px, 2–3 MB copy of the video. The "Try Now" button follows `theme_color`, not `paywall_accent_color`.

---

## 2026-10-14 — Notes title on the avatar's row; delete_and_undo fixed

**Request:** put "Notes" in line with the profile avatar and move the content up.
**Changes:** `notes_list_screen.dart`: `SliverAppBar.large` replaced by a pinned `SliverAppBar` (72 high) whose title is "Notes" in `headlineMedium` bold, level with the avatar; the count's padding matches the title. `.maestro/flows/delete_and_undo.yaml`: the swipe has `duration: 100`.
**Why:** the large bar left a tall empty band above the notes. The flow's slow swipe from the title stopped at the element's edge, short of `Dismissible`'s 40% threshold; a fling dismisses regardless of distance. A real swipe (`adb shell input swipe`) deleted a note and showed Undo, so the app was not at fault.
**Verified:** on the SM-M127G: screenshot of the new header; Maestro `create_note`, `edit_note`, `delete_and_undo`, `empty_note_is_discarded` all pass. `check-syntax` OK on the changed flow. `flutter analyze` one info (`package_names`); `flutter test` 112 of 112. Both leftover test notes deleted; the account has only the user's own note.
**Docs updated:** 03-app-flow (list header), 07-known-issues (Maestro row), 08-e2e-testing (status, flick note), ai/AGENT_CONTEXT (flow status), this log.
**Follow-ups:** `profile_logout` not run (signs the phone out).

---

## 2026-10-14 — Notes interface redesign

**Request:** make the notes app's UI more attractive without changing any feature.
**Changes:** new `lib/theme.dart` (`buildNotesTheme`: the launcher icon's violet with the fidelity scheme, amber accent, Poppins, rounded cards, buttons, dialogs and floating snackbars), used by `main.dart`. Poppins Regular/Medium/SemiBold/Bold and `OFL.txt` in `assets/fonts/`, registered in `pubspec.yaml`. New `widgets/evos_mark.dart` (the launcher icon drawn from the SVG's geometry) and `widgets/user_avatar.dart`. `sign_in_screen.dart`: soft violet glow, the mark, three feature lines, a full-width button at the bottom, tinted banners. `notes_list_screen.dart`: `SliverAppBar.large`, the avatar as the profile button, note count, card list, rounded swipe background, new empty and error states. `note_tile.dart`: a card with title, three-line preview and time; title and preview in their own full-width `Semantics(container: true)`. `note_editor_screen.dart`: large title, accent rule, filled round Save button. `profile_screen.dart`: violet gradient header, User ID card, full-width Log out. The onboarding screens are untouched (`BrandShell` builds its own theme).
**Why:** the old theme was a generic indigo that matched neither the icon nor the website. Every text, identifier, tooltip and behaviour is kept, so the flows and tests still apply. The card's texts needed their own semantics nodes: merged, the title could not be found by Maestro (the old `ListTile` merged the same way, which no flow had reached before).
**Verified:** `flutter analyze` one info (`package_names`); `flutter test` 112 of 112. List, editor and profile looked at on the SM-M127G in light and dark (dark mode set with `cmd uimode` and put back); sign-in rendered in a throwaway widget test in both modes, then deleted. Maestro: `create_note`, `edit_note`, `empty_note_is_discarded` pass. `delete_and_undo` failed (the swipe from the title fell short); fixed by making the title full width, but the phone disconnected before a rerun. `profile_logout` not run. Three leftover test notes from failed runs were deleted; one, "Maestro undo 1791976758301", is still in the account.
**Docs updated:** 01-overview (theme), 02-architecture (new files), 03-app-flow (what each screen shows), 06-conventions (new "Look" section), 07-known-issues (Maestro and analytics rows), 08-e2e-testing (status, semantics note), ai/AGENT_CONTEXT (file table, rule 11, state).
**Follow-ups:** see the next entry for `delete_and_undo` and the leftover note. The website's drawn notes list still shows the old look.

---

## 2026-10-14 — End-to-end check of the notes app

**Request:** verify whether the notes app works end to end. Notes features only, not onboarding (the user stopped a run of the whole `.maestro` folder for that reason).
**Changes:** none in the code. Built a test-mode debug APK (`--dart-define=SUPABASE_URL=`) and installed it on the SM-M127G. Cleared the app's data with `./tool/deeplink.sh --reset`, because the phone was still in the onboarding stage from earlier testing.
**Verified:** `flutter analyze` one info (`package_names`); `flutter test` 112 of 112. Maestro's driver starts again. `create_note` failed at Google sign-in: the account sheet opened, the account was tapped, then sign-in came back as a cancel ("Sign-in keeps getting dismissed"). The other four notes flows were not run, since all start with the same sign-in. Nothing after sign-in has run on a device: creating, editing, deleting and undo, the empty-note discard, profile and log out are covered by widget tests only.
**Docs updated:** 08-e2e-testing (status of the notes flows), ai/AGENT_CONTEXT (Maestro and sign-in state, onboarding-stage reset note).
**Follow-ups:** add a personal Google test account to the phone, and confirm the debug SHA-1 `67:1C:D4:1B:BC:14:83:62:08:A8:C4:72:A8:CA:ED:3A:DC:3B:D9:D3` is registered in Firebase. Then run the five notes flows one by one.

---

## 2026-10-14 — Public website (notes app only)

**Request:** a simple HTML website like the owner's other apps, showing only the notes features and not the second (onboarding) part.
**Changes:** new `website/`, modelled on `../cash_alert/website` (plain HTML, one stylesheet, Poppins): `index.html` (hero with the notes list drawn in HTML, six features, three steps, FAQ), `privacy-policy.html`, `terms-of-service.html`, `delete-user-data.html`, `contact.html`, `404.html`, `css/styles.css`, `robots.txt`, `.htaccess`, and `assets/` (favicon and logo sized from `tool/app_icon/`). Operator `Spacewire` (owner's answer). The pages were generated once by a script kept outside the repo; edit the HTML directly.
**Why:** every claim on the home page is a notes behaviour from 03-app-flow. The legal pages describe all data the app collects, including mobile number, SMS, Supabase, Cashfree, Mixpanel, Meta and the advertising ID, in general terms and without saying who sees which interface: a privacy policy that left them out would be false for some users and fails Play's requirements. The Play button's referrer carries only `utm_` keys, so it never starts onboarding.
**Verified:** no broken local links; no page contains "onboarding", "paywall", "maintenance", `notes://` or `flow=`. Home looked at in headless Chrome at 1280 px and at 390 px (in an iframe, because headless Chrome will not size a window below 500 px); privacy at 390 px. One fix from that: the drawn phone's text was centred on narrow screens. `flutter test` 112 of 112; `flutter analyze` one info (`package_names`, from `name: Evos` in `pubspec.yaml`, not from this task). Not uploaded; `.htaccess` untested on a host.
**Docs updated:** 01-overview, 07-known-issues (new Website section; deletion gap; removed the stale app-label line), README (what-to-update row), ai/AGENT_CONTEXT (rule 25, file table, state, test count, git line).
**Follow-ups:** the real support email (replace `support@evos.example` everywhere), a domain (then canonical URLs, Open Graph image, sitemap), owner review of the legal text, upload.

---

## 2026-10-14 — "Something went wrong on our side" when paying: diagnosis

**Request:** find the real cause of the error shown when paying, and plan the fix.
**Found:**
- The message is what the app shows for any `BackendError.server`, so it said nothing about the cause.
- The attempt was not in the test phone's log: the app's data had been cleared since (the log shows a fresh install attribution and the notes sign-in screen).
- Probing `cashfree-webhook` without a signature (it loads the settings before checking the signature) answered 401 "Invalid webhook signature", so `cashfree_app_id` and `cashfree_secret_key` are both non-empty. Their values were not read.
- Remaining causes, from the function's code: `customer_email_domain` empty; `cashfree_environment` still `sandbox` with CashAlert's production keys (Cashfree answers 401); a stray `$0` or space pasted into the id or secret, as happened with three other rows; a plan or request Cashfree refuses.
**Changes:** `create-cashfree-subscription` returns a `code` with every failure (redeployed). `BackendFailure.code`; the app shows "Error code: …" under the message and uses the code as the analytics `reason`. One widget test added.
**Verified:** `flutter analyze lib` clean. The test suite was not run: it cannot load while `pubspec.yaml` has `name: Evos`. Debug and release APKs built; debug installed on the test phone with its log cleared.
**Docs updated:** 09-deep-link-onboarding, 10-analytics.
**Follow-ups:** the owner retries the payment and reports the code.

## 2026-10-14 — Evos logo and app icon

**Request:** create a logo for the app and use it as the app icon.
**Changes:**
- The mark: a white "E" (stem and three rounded arms, the middle one shorter) with an amber spark at the top right, on a violet gradient (#7C3AED to #4C1D95, matching the default `theme_color`). Drawn on the 108-unit adaptive-icon grid.
- `tool/app_icon/evos_square.svg`, `evos_rounded.svg`, `evos_circle.svg`, and `make_icons.sh`, which renders them with Quick Look and resizes with `sips` into all Android legacy mipmaps (`ic_launcher`, `ic_launcher_round`) and the 15 iOS icons (alpha removed, as the App Store requires), plus `evos_logo_1024.png` and `evos_icon_512.png`.
- Android 8+: adaptive icon in `mipmap-anydpi-v26/` from vector `drawable/ic_launcher_foreground.xml` and `ic_launcher_background.xml`, with a `monochrome` layer for themed icons. Manifest gained `android:roundIcon`.
- The link fallback page shows the same mark.
**Why:** no image tool is installed; a Flutter canvas renderer run as a test hung in `toImage`, so it was replaced by the SVG and Quick Look route.
**Verified:** the iOS PNGs have no alpha channel. `aapt2 dump badging` of the new debug APK: label "Evos", icon `res/mipmap-anydpi-v26/ic_launcher.xml`. The APK is installed on the test phone; the home screen was not looked at, to avoid disturbing the owner's use of the phone. `flutter analyze` and `flutter test` were not run: they fail while `pubspec.yaml` has `name: Evos` (see the previous entry), a change awaiting the owner's decision.
**Docs updated:** 01-overview, 07-known-issues, 09-deep-link-onboarding, AGENT_CONTEXT.
**Follow-ups:** look at the icon on the home screen; restore `name: notes` once allowed.

## 2026-10-14 — App renamed Evos

**Request:** change the app name to Evos everywhere instead of notes.
**Changes:** Android `android:label` "Evos"; iOS `CFBundleDisplayName` and `CFBundleName` "Evos"; `MaterialApp.title` "Evos" (recent-apps name in the notes interface); startup error "Evos couldn't start"; the notes sign-in screen heading "Evos".
**Kept, on purpose:** the package id `com.spacewire.notes` (changing it makes a different app: Firebase, the Cashfree whitelist, `assetlinks.json` and installed copies all name it), the Dart package `notes`, the Firebase project, the link domain `notes-f36b3.web.app`, and words that describe notes as a feature ("Notes" over the list, "New note"). The launcher icon is still Flutter's default.
**Verified:** not by tests: `pubspec.yaml` was changed by someone else to `name: Evos`, which breaks every `package:notes/` import, so `flutter analyze` reports 241 errors and the tests do not load. Restoring `name: notes` was proposed to the owner and awaits an answer. The debug APK builds with the new name.
**Docs updated:** 01-overview, 03-app-flow, 07-known-issues, 09-deep-link-onboarding.
**Follow-ups:** an Evos launcher icon.

## 2026-10-14 — "Reset deep-link flow" removed everywhere

**Request:** remove the reset deep-link flow button from everywhere.
**Changes:** the debug-only button is gone from the mobile-number and maintenance screens; `OnboardingController.reset()` and `OnboardingStore.clear()`, used only by it, are deleted. The test of the reset is replaced by one checking no screen offers a way back.
**Consequence:** in every build, the only way back to the notes app is clearing the app's data (`./tool/deeplink.sh --reset`, or Android settings), which also clears `install_referrer_checked`, so a referrer install would re-enter onboarding on the next launch.
**Verified:** `flutter analyze` clean, 111 of 111 tests. Debug APK rebuilt and installed on the test phone.
**Docs updated:** 05-setup-and-build, 09-deep-link-onboarding.
**Follow-ups:** none.

## 2026-10-14 — "Log out" removed from the paywall

**Request:** remove the logout button from the paywall.
**Changes:** `paywall_screen.dart`: the header is the logo and name only; `paywall_logout_button` is gone. Log out remains on the maintenance screen. The flow and analytics tests that logged out from the paywall now do it from maintenance; one new test checks the paywall has none.
**Consequence:** a signed-in user who has not paid cannot change their number from inside the app; clearing the app's data is the only way.
**Verified:** `flutter analyze` clean, 111 of 111 tests.
**Docs updated:** 02-architecture, 08-e2e-testing, 09-deep-link-onboarding, AGENT_CONTEXT.
**Follow-ups:** none.

## 2026-10-14 — Paywall video sized to its own shape

**Request:** the video was cropped; size the card to the video's ratio.
**Changes:** `_PreviewVideo` in `paywall_screen.dart` no longer uses a fixed 180-high card with cover fit. The card is full width at the video's aspect ratio, capped at 45% of the screen height (narrower and centred if capped), 16:9 until the video has loaded.
**Verified:** `flutter analyze` clean, 110 of 110. On the test phone (debug build, opened without any input sent): the backend's video shown whole, about square, under the heading. The backend logo now shows in the header too, after the owner corrected its URL.
**Seen, not explained:** in both screenshots the video showed the play button, not playing, although the player had asked for audio focus, which it does on `play()`. Whether it autoplays when the owner opens the paywall has not been confirmed.
**Docs updated:** 09-deep-link-onboarding.
**Follow-ups:** confirm autoplay on the phone.

## 2026-10-14 — Country selector on the mobile-number screen

**Request:** a country code selector, because users can be from any country.
**Changes:**
- New `lib/models/country.dart` (`Country`, about 190 countries, flags from ISO codes, India default).
- `validators.dart`: `normalizeNationalNumber` / `validateNationalNumber`; India keeps its strict rule, others get 6 digits to the E.164 limit, trunk 0 and pasted code removed.
- `PhoneAuthState` carries the `country`; `requestCode(country, phone)`; E.164 built from it. The code screen shows the chosen code.
- `phone_screen.dart`: flag, code and chevron in the field (`country_picker`), searchable sheet; per-country formatter; a number invalid for the new country is cleared.
- `OTP Requested` gained `country` (ISO code). New `BackendError.countryNotSupported` and its message.
- `sms-hook` refuses non-Indian numbers with `sms_country_not_supported` (HTTP 422) instead of sending them to Fast2SMS; redeployed.
- Tests: 3 widget, 4 unit. 110 total.
**Why:** the selector was asked for, but delivery and payment are India-only (Fast2SMS DLT, UPI AutoPay). A clear refusal beats a code that never arrives.
**Verified:** `flutter analyze` clean, 110 of 110. Debug build installed on the test phone; a screenshot showed the country sheet open, being used by the owner at the time, so no further input was sent to the phone.
**Not verified:** a non-Indian number against the live hook (the refusal path has not run for real), and how Supabase Auth passes the hook's message through: the app recognises it by text.
**Docs updated:** 02-architecture, 07-known-issues, 08-e2e-testing, 09-deep-link-onboarding, 10-analytics, AGENT_CONTEXT.
**Follow-ups:** decide whether other countries should be served (second SMS provider, a non-UPI payment) or the list cut to India.

## 2026-10-14 — Mobile-number screen redesigned around app screenshots

**Request:** the screen "is not looking good"; make it professional. Then: the carousel shows app screenshots of the use cases.
**Changes (`phone_screen.dart`):**
- Header with the small logo and name; one heading ("Welcome to <name>") with a shorter subtitle.
- Carousel as one rounded card taking all spare height: title on top in the brand colour, the screenshot shown whole (`BoxFit.contain`) with phone-like rounded corners and a shadow, pill-shaped dots; on a light tint of the brand colour, because the fidelity scheme's container colour is nearly as dark as the brand. Images are decoded at drawn height (`cacheHeight`); the next page stays built (`allowImplicitScrolling`) instead of precaching full-size files. Phone-shaped placeholder while loading or on error.
- New `_PhoneField`: `+91` and a divider always visible, sample-number hint, no border until focused.
- "Send code" moved directly under the field, with "We'll send a 6-digit code by SMS." under it. Debug reset made small.
- Layout: the form keeps its own height (scrolling only if the keyboard leaves less), and the carousel takes the rest, removing the empty band under the form.
**Verified:** `flutter analyze` clean, 103 of 103 tests. On the test phone (debug build): the card, field and button as intended; with the keyboard open the carousel hides, the field keeps focus and the form fits above the keyboard. The backend's three slide URLs (`https://placehold.co/360x720$0`) return 404 because of the stray `$0`, so only the placeholder has been seen, not a real screenshot.
**Mistake:** a tap sent with adb to open the keyboard landed on "Reset deep-link flow (debug only)", which returned the phone to the notes app and cleared its Evos sign-in. The link was reopened, so the phone is back on the mobile-number screen, signed out.
**Docs updated:** 09-deep-link-onboarding.
**Follow-ups:** fix the slide URLs; look at real screenshots on the phone.

## 2026-10-14 — Carousel on the mobile-number screen, images from the backend

**Request:** the login screen carousel CashAlert has, with the image URLs managed by the backend.
**Changes:**
- `RemoteConfig.loginSlides` (`LoginSlide`: image URL and title), from the public rows `login_slide_images` and `login_slide_titles`, `|`-separated and paired by position; non-https images dropped after pairing.
- `phone_screen.dart`: `_LoginCarousel` (title above, `PageView` of images, dots; advances every 2 s like CashAlert's `AUTO_SLIDE_INTERVAL_MS`, swipeable, timer restarts after each change, images precached). With slides the screen takes CashAlert's layout, centred, and the field no longer autofocuses; the carousel hides while the keyboard is open. The form keeps one position in the tree in both states, so the field keeps focus.
- Migration `20261014130000_login_slides.sql`, applied with `supabase db push`.
- Tests: four widget tests, one parsing test. 103 total.
**Verified:** `flutter analyze` clean, 103 of 103. Release APK (59.1 MB) built and installed on the test phone. Both rows readable with the publishable key.
**Not verified:** the carousel on a phone; both rows are blank.
**Docs updated:** 02-architecture, 08-e2e-testing, 09-deep-link-onboarding, AGENT_CONTEXT.
**Follow-ups:** fill the two rows and look at the screen on the phone.

## 2026-10-14 — A link testers can open without the Play Store

**Request:** a deep link to share with the team, with the APK, that opens the Evos flow.
**Changes:** new Firebase Hosting site for `notes-f36b3.web.app`: `firebase.json` (`appAssociation: NONE`), `.firebaserc`, `web_links/.well-known/assetlinks.json` (package and the debug-key SHA-256, which signs both APKs), `web_links/onboarding/index.html` (fallback page with an `intent://` button naming the package), `web_links/index.html`. `.firebase/` git-ignored.
**Why:** a sideloaded app gets no install referrer, the `notes://` link exists only in debug builds and is not tappable in chat apps, and the HTTPS link opens a browser unless the domain is verified. Hosting `assetlinks.json` verifies it for every phone that installs the APK afterwards.
**Verified:** the JSON files parse; the SHA-256 matches `~/.android/debug.keystore`. The domain currently answers "Site Not Found".
**Not verified:** not deployed (the Firebase CLI is not installed; deploying is the owner's step), so neither verification nor the fallback page has been seen on a phone.
**Docs updated:** 09-deep-link-onboarding, AGENT_CONTEXT.
**Follow-ups:** deploy, then reinstall the APK on the test phone and check `adb shell pm get-app-links com.spacewire.notes` reports the domain verified.

## 2026-10-14 — Preview video on the paywall, URL from the backend

**Request:** add the video section to the paywall, as CashAlert has, with the URL managed from the backend.
**Changes:**
- `pubspec.yaml`: `video_player` ^2.11.1 (resolved 2.11.1, from the local cache).
- `RemoteConfig.previewVideoUrl`, read from the public `app_config` row `paywall_video_url` (https only).
- `paywall_screen.dart`: `_PreviewVideo`, in the preview card's place. Autoplays with sound, loops, cover-fit, tap to pause or play, spinner while loading, paused while a payment runs. Falls back to the picture, or no card, when it cannot play.
- New migration `20261014120000_paywall_video.sql` (the row, blank), applied to the Evos project with `supabase db push`.
- Tests: one widget test (a video that cannot play leaves a working paywall), parsing assertions. 98 total.
**Why:** one URL rather than CashAlert's per-language `subscription_videos` table, because Evos has one language. Sound on, because CashAlert's plays with sound.
**Verified:** `flutter analyze` clean, 98 of 98 tests, release APK built (59 MB) and installed on the test phone. The row is readable with the publishable key. CashAlert's public preview video answers with `video/mp4`.
**Not verified:** playback on a phone; the row is still blank.
**Docs updated:** 01-overview, 02-architecture, 07-known-issues, 09-deep-link-onboarding, AGENT_CONTEXT.
**Follow-ups:** fill `paywall_video_url` and look at the paywall on the phone.

## 2026-10-14 — Readiness check before sending an APK to a tester

**Request:** is the Evos flow working fine, and how to send a debug APK to a tester.
**Changes:** none to code.
**Verified:**
- The owner signed in again with the same number: `OTP Verified` with `new_user: false`, paywall shown.
- Fresh `flutter build apk --debug` (192 MB) and `flutter build apk` (58 MB). The release APK was installed on the test phone, opened from `https://notes-f36b3.web.app/onboarding`, stayed signed in after a force-stop and showed the paywall, with no crash in the log. It is now the build on the test phone.
- The paywall offered no UPI app on the test phone. Paytm is installed but has never been opened (`stopped=true notLaunched=true`), and Android resolves no activity for `upi://pay`, so this is the phone's state; detection on a phone with a set-up UPI app is unchecked.
**Not verified:** "Try Now" has still never been tapped against Cashfree.
**Docs updated:** 07-known-issues, AGENT_CONTEXT.
**Follow-ups:** first real payment; the Evos webhook; the CashAlert webhook fix; an Evos SMS template.

## 2026-10-13 — Phone sign-in live; webhook ignores other apps' mandates

**Request:** finish and verify the OTP setup, then what is next.
**Changes:** the owner set the Send SMS hook (HTTPS, to `sms-hook`), saved its secret in `send_sms_hook_secret`, enabled the Phone provider (placeholder Twilio fields, needed for the form to save) and filled the three Fast2SMS rows with CashAlert's values. Code change: `cashfree-webhook` now ignores any subscription whose id does not start with `ev_`, and was redeployed.
**Why:** the owner intends to reuse CashAlert's credentials. If that includes its Cashfree account, CashAlert's subscription events would reach this webhook carrying CashAlert user ids, and recording a payment for a user that does not exist here would fail and make Cashfree retry.
**Verified:** read-only checks showed the hook secret set and phone sign-in on. The owner then signed in on the test phone with their own number; the app log shows `OTP Requested`, `identify`, `OTP Verified` (`new_user: true`), `Paywall Viewed`, and the phone holds the `paywall` stage and a session. Earlier checks that CashAlert's live project has an `sms-hook` function with a secret configured settled that it uses the hook too.
**Not verified:** anything to do with payment. The webhook change is deployed but has received no event.
**Docs updated:** 07-known-issues, 09-deep-link-onboarding, AGENT_CONTEXT.
**Follow-ups:** Cashfree rows, `customer_email_domain`, webhook URL in the Cashfree dashboard, package whitelisting; an Evos DLT template.

## 2026-10-13 — Evos backend: follow-up migration, live settings fetch confirmed

**Request:** the owner had run `./tool/setup_backend.sh deploy` and asked for the rest of the setup.
**Changes:** new `supabase/migrations/20261013130000_sms_config_rows.sql` (the four private SMS rows, `ON CONFLICT DO NOTHING`), because the first migration may have been applied before those rows were added to it. Applied with `supabase db push`. `sms-hook` redeployed so the live copy is the one that reads `app_config`.
**Verified:**
- `./tool/setup_backend.sh check`: both tables exist, four functions deployed, phone sign-in still off.
- With the publishable key: 17 public rows readable, none of the private ones.
- Normal debug build on the test phone, opened by `notes://onboarding`: the app fetched those rows from the live project and saved them (`evos_config_v1`).
**Not done, and why:** enabling Phone sign-in and the Send SMS hook (`supabase config push` was refused by the permission system; it is dashboard work for the owner). Filling `fast2sms`, `fast2sms_dlt_sender_id`, `fast2sms_dlt_te_id` (the values are in CashAlert's table, which could not be read from here), `send_sms_hook_secret`, the Cashfree rows and `customer_email_domain`. No SMS has been sent.
**Docs updated:** 07-known-issues, 09-deep-link-onboarding, AGENT_CONTEXT.
**Follow-ups:** the three dashboard steps, then a sign-in test with the owner's own number.

## 2026-10-13 — SMS settings moved to `app_config`, as the owner says CashAlert has them

**Request:** "in CashAlert only `fast2sms`, `fast2sms_dlt_sender_id`, `fast2sms_dlt_te_id` are used; check where you are making a mistake."
**Changes:** `supabase/functions/sms-hook/index.ts` now reads those three `app_config` rows, and `send_sms_hook_secret`, falling back to the function secrets it used before. The four rows are added, private, to the migration. `supabase/functions/.env` (placeholders only when written) was deleted and `.env.example` marked optional; `tool/setup_backend.sh` now tells the owner to fill the rows.
**Why:** the earlier setup copied CashAlert's repository, whose `sms-hook` reads function secrets (`FAST2SMS_API_KEY`, `FAST2SMS_SENDER_ID`, `FAST2SMS_MESSAGE_ID`) and never reads those rows; they are only seeded, empty, by a migration. The owner says the rows are what is in use, so the deployed CashAlert function may differ from its repository. That could not be checked from here. Reading the rows first and the secrets second works either way.
**Verified:** nothing run. The function is not deployed or type-checked. `flutter analyze` clean (no Dart changed).
**Not known:** whether `fast2sms_dlt_te_id` in CashAlert holds a short Fast2SMS message id (what the `dlt` route's `message` field takes, like `207706`) or a long DLT template id (which needs the `dlt_manual` route and the message text). The function sends it as `message` on the `dlt` route, as CashAlert's repository does.
**Docs updated:** 09-deep-link-onboarding, AGENT_CONTEXT.
**Follow-ups:** owner confirms which kind of id that row holds; deploy.

## 2026-10-13 — App pointed at the Evos Supabase project

**Request:** the Supabase project URL and publishable key were supplied, with "now you can proceed".
**Changes:**
- `lib/supabase_options.dart`: the project (`sqvlgiqypqvjykczuhgz`) and its publishable key are now the defaults; `--dart-define` still overrides, and an empty `SUPABASE_URL` switches the backend off (test mode in debug).
- `phone_screen.dart`: shows "Test mode: no SMS is sent." in test mode. `onboarding_deeplink.yaml` asserts it before "Send code", so the flow cannot text a real number on a normal build.
- `evos_backend.dart`: phone sign-in being off, or an SMS that could not be sent, is now a server error to the user, not "enter a valid number".
**Why:** defaults rather than build flags, so a plain build works once the backend is live. The publishable key is safe to commit; no secret was added.
**Verified:** read-only requests with the publishable key showed the project reachable and empty: `app_config` and `profiles` missing, all four functions 404, phone provider off. `flutter analyze` clean, 97 of 97 tests. A test-mode debug build was installed on the test phone. **The two Maestro flows were not re-run after the test-mode notice and its assertion were added:** Maestro's on-device driver would not start (`DeviceServerDiedException`), first hanging at driver install. Both flows had passed earlier the same day, before that change.
**Also added, for the OTP request that followed ("the same credentials as CashAlert"):** `tool/setup_backend.sh` (`deploy`, `secrets`, `check`), a git-ignored `supabase/functions/.env` with CashAlert's sender id and template id from its `.env.example`, and `.env` rules in `.gitignore`.
**Not done:** nothing is deployed. Deploying to the project and listing CashAlert's secrets were both refused by the permission system. The Fast2SMS API key could not have been copied anyway: Supabase never shows a saved secret again.
**Docs updated:** 05-setup-and-build, 07-known-issues, 08-e2e-testing, 09-deep-link-onboarding, AGENT_CONTEXT.
**Follow-ups:** the owner runs `./tool/setup_backend.sh deploy`, sets the SMS hook and phone provider in the dashboard, fills the two blank secrets and runs `secrets`; re-run the two Maestro flows once the driver starts again.

## 2026-10-13 — Onboarding rebuilt as Evos: phone sign-in, Cashfree AutoPay paywall, maintenance, backend-managed brand

**Request:** keep the normal app as it is; for users who arrive by the deep link, replace the details form with sign-in by mobile number and OTP (separate number and code screens), then a paywall, then an "under maintenance" screen. App name (Evos), theme, logo and the paywall's plan and Cashfree details are managed by the backend. Follow-up answers: Supabase as the backend like the other apps, auto-renewing payment and paywall layout the same as CashAlert, drop the details form.
**Changes:**
- Screens: new `phone_screen`, `otp_screen`, `maintenance_screen`; `paywall_screen` rewritten in CashAlert's layout; `details_form_screen` and `member_home_screen` deleted. `app_gate.dart` wraps the interface in the new `BrandShell` (`lib/widgets/brand.dart`), which applies the backend's colour and name to it alone.
- State: stages are now `inactive`, `signIn`, `paywall`, `maintenance`. New `RemoteConfigController`, `PhoneAuthController`; `OnboardingController.refresh()` asks the server who has paid; `PurchaseController` starts a subscription. `DetailsSubmitController` removed.
- Services: new `evos_backend.dart` (Supabase phone OTP, settings, status, the two payment functions, hand-kept session, and a debug-only test-mode stand-in) replaces `leads_repository.dart`. `payment_gateway.dart` gained `CashfreePaymentGateway`. New `models/remote_config.dart`. `onboarding_store.dart` also keeps the session and the last settings. `validators.dart` is now only the Indian mobile rule.
- Android: new `payments/PaymentsChannel.kt` (Cashfree SDK 2.4.0, UPI Intent subscription, installed UPI apps), registered from `MainActivity`; three Cashfree Gradle dependencies; four UPI packages under `<queries>`.
- Backend, new `supabase/`: migration for `app_config` (with `is_public`), `profiles`, `subscription_payments`, `has_active_subscription()`; edge functions `sms-hook`, `create-cashfree-subscription`, `verify-cashfree-subscription`, `cashfree-webhook`, adapted from `../cash_alert/supabase`.
- Analytics: details-form, plan and member-home events removed; phone, code, UPI-app and maintenance events added (29 events). Identify by Supabase user id on a verified code.
- Tests: all three onboarding test files rewritten around `test/support/harness.dart` (97 tests). Maestro: `deeplink_local` and `onboarding_deeplink` updated.
**Why:**
- The Cashfree id and secret stay on the server, although the request listed them among what the backend sends for the payment screen: anything the app can read can be taken out of the APK. The app gets a single-use session id.
- A separate Supabase project from CashAlert is assumed, so a CashAlert subscriber is not automatically an Evos subscriber.
- The paywall shows a rating or social-proof line only if the backend sends one, and the pill shows the trial price instead of "FREE": the app should not state a rating it does not have, or call a charged trial free. The AutoPay sentence is fixed in the app.
- The Cashfree SDK is used from Kotlin over a channel, as the analytics SDKs are, and because CashAlert's working code is Kotlin.
**Verified:**
- `flutter analyze`: no issues. `flutter test`: 97 of 97.
- `flutter build apk --debug` and `flutter build apk`: both built.
- On the test phone (SM-M127G, Android 13), debug build, test mode: `deeplink_local` and `onboarding_deeplink` passed, and each screen was looked at in a screenshot.
- **Not verified:** anything against a real Supabase project (none exists), the SQL and edge functions (not applied, deployed or type-checked), a real SMS, a real or sandbox Cashfree payment, a backend-supplied logo or picture, the release APK on a device, the Play referrer.
**Docs updated:** 01-overview, 02-architecture, 03-app-flow, 04-data-model, 05-setup-and-build, 06-conventions, 07-known-issues, 08-e2e-testing, 09-deep-link-onboarding (rewritten), 10-analytics, README, AGENT_CONTEXT.
**Follow-ups:** create the Supabase project and follow "Setting up the backend" in 09; DLT sender and template for Evos; Cashfree sandbox credentials and package whitelisting; set `customer_email_domain`; confirm the separate-project and no-invented-social-proof choices with the product owner; decide on a preview video and SMS auto-read; what is behind the paywall.

## 2026-10-13 — Mixpanel events and the Facebook SDK

**Request:** add all the Mixpanel events and the Facebook analytics SDK, like the other apps (`cash_alert` was the model).
**Changes:**
- New `lib/services/analytics.dart` (`Analytics`, one method per event; `AnalyticsClient` and its method-channel implementation), `lib/models/install_source.dart` (campaign fields of the Play referrer), `lib/widgets/track_view.dart` (one view event per stateless screen), `analyticsProvider`.
- New Kotlin in `android/.../notes/analytics/`: `AnalyticsChannel`, `MixpanelSdk`, `MetaSdk`. Registered from `MainActivity`. Gradle: `mixpanel-android` 8.2.4, `facebook-core` 18.3.0. Manifest: the Facebook app ID and client token, with auto-init and auto-logging off. Keys in the new `res/values/analytics_keys.xml`, all placeholders.
- 27 Mixpanel events called from `main()`, the five controllers in `providers.dart`, and the seven screens. Identify in `AuthGate`, reset in `SignInController.signOut`. Facebook: registration, initiated checkout, and purchase plus subscribe for real payments only.
- `AuthService.signInWithGoogle` returns whether the account is new. `Plan` gained `amount` and `currencyCode`. `errors.dart` gained `errorCode`.
- Tests: new `test/analytics_test.dart`, 19 tests (65 total).
**Why:**
- Native SDKs over a method channel, not `mixpanel_flutter` and `facebook_app_events`: it is how the install referrer is already read, it uses the same SDK versions as `cash_alert`, and it avoids two plugins that would have to build under Kotlin 2.4 and resolve under Swift Package Manager.
- The keys are placeholders because Notes needs its own Mixpanel project and Facebook app. `cash_alert`'s were not copied: its numbers would have been polluted.
- A simulated payment is not sent to Facebook as a purchase, because that event carries revenue.
- Onboarding users are not identified and nothing from the form is sent: they have no account, and the form is already in Supabase.
**Verified:** `flutter analyze` clean; `flutter test` 65 of 65; debug and release APKs build. On the test phone with placeholder keys: starts, both SDKs off, Facebook makes no request. With dummy keys: Maestro `onboarding_deeplink` passed and all ten events it reaches were queued by Mixpanel and accepted by the Facebook SDK (whose server refused the dummy app ID). The placeholders were put back afterwards. **Not verified:** anything arriving in a real Mixpanel project or Facebook app; the sign-in and notes events, `identify` and the reset, which need a Google sign-in the test phone cannot do; the release APK was not run.
**Docs updated:** new `10-analytics.md`; `README.md`, `01`, `02`, `03`, `05`, `06`, `07`, `09`, `AGENT_CONTEXT.md`.
**Follow-ups:** create the Mixpanel project and Facebook app and put the three keys in `analytics_keys.xml`; then check one run of each funnel inside Mixpanel and Events Manager. Decide on a consent screen. Answer Play's advertising-ID question as yes. iOS sends nothing.

## 2026-10-05 — Release APK build failed in gen_snapshot

**Request:** `flutter build apk` failed with `Dart snapshot generator failed with exit code -9`; find out why and fix it.
**Changes:** no project files. In the Flutter SDK cache, deleted the three `android-*-release/darwin-x64` folders and ran `flutter precache --android` to download them again.
**Why:** the SDK came from a zip downloaded with Safari, so its bundled binaries are quarantined. macOS killed the release `gen_snapshot` binaries and they were missing from the cache; only the licence file was left in each folder, which stopped Flutter from re-downloading. Fresh downloads are not quarantined, so no quarantine attribute had to be stripped.
**Verified:** `flutter build apk` built `app-release.apk` (55.2MB); `flutter analyze` clean; `flutter test` 46 of 46. **Not verified:** the APK was not installed or run, and `--profile` builds were not tried.
**Docs updated:** `05` (new troubleshooting entry), `AGENT_CONTEXT.md`.
**Follow-ups:** the rest of the SDK is still quarantined; the profile `gen_snapshot` binaries may fail the same way.

## 2026-10-01 — Local link to verify deep linking

**Request:** a local link to verify that deep linking works.
**Changes:**
- `android/app/src/debug/AndroidManifest.xml`: intent filter for `notes://onboarding`, debug builds only.
- `deep_link_service.dart`: `isOnboardingLink` accepts that link.
- New `tool/deeplink.sh` (`--check`, `--fresh`, `--reset`) and `.maestro/flows/deeplink_local.yaml`.
- `tool/maestro.sh`: for `test` runs, wakes and unlocks the device and holds it awake, restoring the setting on exit.
- Tests: 3 more (46 total).
**Why:**
- A custom scheme needs no domain verification, so it works on any device with no setup. It is debug-only because any app can claim a custom scheme.
- The wake/unlock step was added because the first run of the new check failed on a locked screen, the third time a locked phone has failed a run.
**Verified:** `flutter analyze` clean; `flutter test` 46 of 46; the built debug manifest contains the scheme. On the phone, `./tool/deeplink.sh --check` passed all four assertions (no link, link while running, restart, cold start), `./tool/deeplink.sh --fresh` opened the form (screenshot checked), and the stay-awake setting read 0 after the run. **Not verified:** that a release build ignores the link (follows from the manifest, not tested).
**Docs updated:** `09` (new "Verifying locally"), `08`, `05`, `02`, `AGENT_CONTEXT.md`.
**Follow-ups:** none new.

## 2026-10-01 — Onboarding: Play Store referrer and Supabase

**Request:** the link will be a Play Store link, testable without `assetlinks.json`; the form details are saved to Supabase; no exit to the notes app is intended.
**My reading:** "Play Store link" means the Play Install Referrer: the link carries `referrer=...`, the user installs, and the first launch starts onboarding. The marker `flow=onboarding` is my choice.
**Changes:**
- `MainActivity.kt`: method channel over Google's Install Referrer library; `app/build.gradle.kts`: the `installreferrer:2.2` dependency.
- New `services/install_referrer_service.dart`, `services/leads_repository.dart`, `supabase_options.dart`.
- `providers.dart`: `installReferrerProvider`, `leadsRepositoryProvider`, `DetailsSubmitController`; `OnboardingController` also starts on the referrer.
- `main.dart`: reads the referrer once, on first launch, before `runApp`.
- `details_form_screen.dart`: Continue awaits the save, with a spinner and an error message.
- `errors.dart`: `LeadSaveFailure`. `pubspec.yaml`: added `supabase`.
- `validators.dart`: upper length limits matching the Supabase column checks.
- Tests: 9 more (43 total).
**Why:**
- A native channel instead of a referrer plugin: about 40 lines, and third-party plugins in this project have broken under Kotlin Gradle Plugin 2.4.0 before.
- Pure-Dart `supabase` instead of `supabase_flutter`, whose deep-link plugin would compete with `DeepLinkService`.
- The table is insert-only for `anon`, so the shipped key cannot read anyone's details. The cost is that an edited form inserts a second row.
- The save is awaited, unlike Firestore writes, because Supabase has no offline cache.
- Credentials come from `--dart-define`; unconfigured debug builds continue with a log line so the flow stays testable, and release builds refuse.
- The direct HTTPS link was kept as the only way to exercise the flow on a device without Play.
**Verified:** `flutter analyze` clean; `flutter test` 43 of 43; debug APK builds. On the phone: the referrer channel answered on first launch (flag written), a sideloaded install showed the normal app, and `onboarding_deeplink` passed with the awaited save. **Not verified:** any real insert into Supabase (no project supplied); a real install through a Play referrer link (needs a Play testing track).
**Docs updated:** `09` (largely rewritten), `01`, `02`, `03`, `04`, `05`, `06`, `07`, `AGENT_CONTEXT.md`.
**Follow-ups:** Supabase URL and anon key, and run the table SQL; confirm the referrer marker; upload a build to Play internal testing to test the link; decide the member home.

## 2026-10-01 — Deep-link onboarding: details form and paywall

**Request:** a user arriving by deep link sees a new interface with a form (name, email, phone, address) and a paywall; everyone else gets the normal notes app.
**Decisions by the user:** simulated payment; HTTPS App Links; form and paywall before any sign-in; a separate interface after paying. **Defaults I chose, not confirmed:** the domain `notes-f36b3.web.app`, and a placeholder member home.
**Changes:**
- New: `models/onboarding.dart`, `services/deep_link_service.dart`, `services/onboarding_store.dart`, `services/payment_gateway.dart`, `utils/validators.dart`, `screens/app_gate.dart`, `screens/onboarding/` (three screens).
- `providers.dart`: five providers, `OnboardingController`, `PurchaseController`.
- `main.dart`: starts the link service before `runApp`, loads the store, and replaces `home` with `onGenerateInitialRoutes` + `onGenerateRoute`.
- `AndroidManifest.xml`: `autoVerify` intent filter for the link.
- `pubspec.yaml`: added `shared_preferences`.
- Tests: `onboarding_logic_test.dart` (12), `onboarding_flow_test.dart` (14). Maestro: `onboarding_deeplink.yaml`, first in `config.yaml`.
**Why:**
- No deep-link plugin: Flutter already delivers links through the initial route name and `didPushRouteInformation`. The cost is two ordering rules, documented in `09-deep-link-onboarding.md`.
- `shared_preferences` was added because the flow runs before any account exists, so there is no uid to store state under in Firestore.
- Stages are swapped at the root instead of pushed, the pattern `AuthGate` already uses.
- `home` was removed because Flutter asserts against combining it with `onGenerateInitialRoutes`; my first attempt kept both and failed every widget test.
**Verified:** `flutter analyze` clean; `flutter test` 34 of 34; debug APK builds and the built manifest contains the link filter. On the phone (SM-M127G, Android 13), `onboarding_deeplink` passed: the real link opened the form, then validation, paywall, back, plan change, purchase, member home, restart. A normal launch afterwards showed the sign-in screen. **Not verified:** iOS; a link arriving while a notes editor is open on a device (covered only by the route-popping code path, not by a test); the link opening without the per-device approval, which needs `assetlinks.json` hosted.
**Device changes:** approved `notes-f36b3.web.app` for the app on the test phone with `pm set-app-links-user-selection`. "Stay awake" was turned on for the runs and turned back off.
**Docs updated:** new `09-deep-link-onboarding.md`; `README.md` index and table; `01`, `02`, `03`, `04`, `05`, `06`, `07`, `08`; `AGENT_CONTEXT.md`; root `README.md`.
**Follow-ups:** the open items in `07-known-issues.md` under "Deep-link onboarding", the member home and the upload of details above all.

## 2026-10-01 — First Maestro run on a device

**Request:** follow-up to the Maestro setup, once the phone reconnected.
**Changes:** none to the flows from this run.
**Findings:**
- A locked or sleeping screen fails every flow at its first step. Added to the prerequisites.
- The app launches under Maestro and "Continue with Google" is tapped. Sign-in then stops on a Google screen: the phone's only account is a managed work account requiring a lock screen. I did not choose Skip or Next. The five notes flows therefore have not run past sign-in.
- One launch stayed on a black screen for over 80 seconds and did not reproduce. Recorded as suspected bug 4.
**Verified:** launch and the first sign-in tap, on the phone. Nothing after.
**Docs updated:** `05` (troubleshooting), `07`, `08`.
**Follow-ups:** add a personal test Google account to the phone, or set a lock screen, then run `./tool/maestro.sh test --include-tags notes,auth .maestro`.

## 2026-10-01 — Set up Maestro end-to-end testing

**Request:** set up Maestro (github.com/mobile-dev-inc/Maestro) for testing.
**Changes:**
- Installed Maestro CLI 2.11.0 to `~/.maestro` from the GitHub release, SHA-256 verified. Outside the repository.
- Added `tool/maestro.sh`, a wrapper that supplies Android Studio's JDK and `adb`.
- Added `.maestro/`: `config.yaml`, five flows (`create_note`, `edit_note`, `delete_and_undo`, `empty_note_is_discarded`, `profile_logout`) and four subflows.
- Added `Semantics(identifier: ...)` to five controls in `note_editor_screen.dart` and `notes_list_screen.dart`. No behaviour change.
**Why:** icon buttons expose only a tooltip, which Android 9+ does not report as text, and text-field hints vanish once the field has content. Identifiers are the stable selector. The wrapper exists because this machine has no `java` or `adb` on the PATH, and macOS's `/usr/bin/java` stub makes a plain PATH check pass wrongly.
**Verified:** `maestro check-syntax` reports OK for all nine flow files, and rejects a deliberately broken one. `flutter analyze` clean; `flutter test` 8 of 8. **Not verified:** no flow has been run, because no device was connected. The identifiers and the Google account sheet steps are untested on a device.
**Docs updated:** new `08-e2e-testing.md`; `README.md` index and update table; `01-overview.md`; `02-architecture.md` (testing); `06-conventions.md` (tests); `07-known-issues.md`; `AGENT_CONTEXT.md`; root `README.md`.
**Follow-ups:** connect a device, install the debug APK, run `./tool/maestro.sh test .maestro`, and fix whatever the first run shows. `profile_logout` will confirm or rule out suspected bug 1.

## 2026-10-01 — Project analysis and documentation

**Request:** analyse the project and create architecture, flow and AI-agent docs in a dedicated `docs/` folder, to be kept current after each task.
**Changes:** added `docs/` (seven documents plus `docs/ai/`), root `CLAUDE.md` and `AGENTS.md` that load `docs/ai/AGENT_CONTEXT.md`, and replaced the template `README.md`. No application code changed.
**Why:** the root agent files are what make agents load the context and the update rule automatically.
**Verified:** `flutter analyze` reported no issues; `flutter test` passed 8 of 8. Docs were written from a full read of `lib/`, `test/`, `firestore.rules` and the Android and iOS configuration.
**Docs updated:** all, created.
**Follow-ups:** three suspected bugs recorded in `07-known-issues.md` need confirming on a device.

## 2026-10-01 — Fix Gradle wrapper download timeout

**Request:** the app would not run; `java.net.ConnectException: Operation timed out` from the Gradle wrapper.
**Changes:** none in the repository. Downloaded `gradle-9.3.1-all.zip` with curl, verified its SHA-256 against the published checksum, and placed it in `~/.gradle/wrapper/dists/gradle-9.3.1-all/9ot9r568e8zfvvd4mn8rbu1j0/`.
**Why:** one of four IP addresses for `release-assets.githubusercontent.com` (`185.199.109.133`) is unreachable from this network, and the wrapper's Java downloader does not fall back to another address.
**Verified:** `flutter build apk --debug` succeeded and produced `build/app/outputs/flutter-apk/app-debug.apk`.
**Docs updated:** `05-setup-and-build.md` (troubleshooting).
**Follow-ups:** the timeout can recur for a future Gradle version.
