# On-demand mandates, a weekly plan, and an 8-language app: plan

Status: **server LIVE but switched OFF since 2026-12-29 (migration applied, five functions deployed, `new_plan_percent` = `0`, cut-off blank); the app part has been live since 1.0.10+11. No weekly mandate exists yet.** Every migration, deploy and
`app_config` change needs the owner's go-ahead (AGENT_CONTEXT rule 17b).

Owner's requests (2026-12-16):
- The plan's period (monthly or weekly) and its prices are set from the backend, like AutoPay Alert.
  The paywall shows one plan at a time.
- Mandates are on-demand.
- It applies to new users only; existing users stay as they are.
- A language screen like Kisan Bhai's, with all 8 of its languages, and the paywall in the chosen
  language.

## 1. Why: what the numbers say

Read from production on 2026-12-16 (read-only):
- 73 users have a paid ₹3 trial older than 2 days.
- 65 of them reached their first ₹299 debit; **only 6 were paid** (59 failed).
- So trial to paid is **8 %**.

In the sister apps the usual reason is **insufficient funds** (Clean Wire: 14 of 15 failures). Two
levers follow:
1. **A retry ladder at lower amounts.** It needs on-demand mandates: Cashfree does not let us lower
   the amount of a PERIODIC debit.
2. **A weekly plan.**

On-demand by itself does not raise conversion. Clean Wire measured 16.1 % on on-demand against
14.7 % on PERIODIC, with a small sample.

## 2. Decisions (owner, 2026-12-16)

| # | Decision |
|---|---|
| D-1 | **Weekly ₹499 after a ₹3, 24 h trial.** Monthly stays ₹299. Every amount is a backend row, as today. |
| D-2 | **Same Cashfree account as Clean Wire and Reelo**, with controlled subscription payments on. |
| D-3 | **New users only.** An account created before the cut-off keeps today's PERIODIC monthly mandate for good: when it renews, lapses, comes back or updates the app. |
| D-4 | **Retry ladder from the backend:** amounts, gaps and on/off are rows. |
| D-5 | **A language screen like Kisan Bhai's, with its 8 languages:** Hindi, Hinglish, English, Marathi, Telugu, Tamil, Kannada, Malayalam. The whole app follows the choice: sign-in, the paywall (backend text per language) and the house screens. |
| D-6 | **One plan on the paywall at a time:** the backend's `plan_period`. |
| D-7 | **No server-side Firebase `purchase`.** |

## 3. Part A: on-demand and weekly (server only)

### Where the code comes from

| Part | Source | Why |
|---|---|---|
| Debit engine: notice → debit → result, peak-hour waits, 6 h access buffer, ladder | **Clean Wire (`../Clenio`)**: `on-demand-debits`, `_shared/on_demand.ts`, `_shared/debit_retry.ts` | Live for new checkouts since 2026-11-13, ladder since 2026-11-20. Cashfree only. Same code family as ours. Same Cashfree account (D-2). |
| Settings: one period switch, a price per period, a mandate keeps what it was approved at | **AutoPay Alert** (`paywall_plan`, `monthly_price_inr`, `weekly_price_inr`) | The design the owner named. Its own debit code is not used: no real debit has been seen there yet. |
| Weekly timing and ladder: 24 h apart, within 7 days | **CashAlert** (T-159) | Live weekly rules. |
| New users only: a cut-off time on the server | **CashAlert** (`new_scheme_users_since`) | Same rule, against `profiles.created_at`. |

### Who gets what

- **Account created before `new_plan_users_since`** (blank means everyone is "existing"): today's
  checkout, PERIODIC monthly ₹299, unchanged.
- **Account created after it, inside `new_plan_percent`:** an ON_DEMAND mandate. Monthly or weekly
  from `plan_period`, the period's price, and the ladder when it is on.
- **Account created after it, outside `new_plan_percent`:** today's checkout, unchanged (the split,
  2026-12-29).
- **Phones in `on_demand_test_phones`:** on-demand with a daily test cycle, whatever the cut-off.
- **Existing mandates are never touched.** A Cashfree mandate cannot change type.
- **A mandate keeps its period and price for life** (`on_demand_mandates`). Changing a row affects
  later checkouts only.

### Settings (`app_config`; public = the app reads it)

| Row | Meaning |
|---|---|
| `new_plan_users_since` | The cut-off time; set on switch-on day. Blank: no one is new. |
| `new_plan_percent` | How many in 100 of the accounts made since the cut-off get the new plan (0 to 100). Seeded `0`; blank or unreadable is also 0. The account's bucket (0 to 99) is the last 8 hex digits of its id modulo 100, so its plan does not flip and raising the number only adds users. Test phones ignore it. |
| `plan_period` (public) | `month` or `week`: the one plan the paywall shows to new users. Also a `webview_sources` column, for one ad source. |
| `monthly_amount`, `weekly_amount` (public) | Monthly seeded blank: it then follows `cashfree_recurring_amount` (₹299) with its per-source override. Weekly ₹499. |
| `cashfree_trial_amount` (public) | ₹3, as today. |
| `paywall_autopay_text_<period>_<lang>` (public) | The AutoPay sentence per period and language, with `{trial}`/`{recurring}`. |
| `plan_name_month`, `plan_name_week` | Shown in UPI apps ("Ghar AI Monthly" / "Ghar AI Weekly"). |
| `debit_retry_enabled`, `debit_retry_amounts_<period>`, `debit_retry_gap_hours_<period>` | The ladder (D-4). Missing or bad means off (Clean Wire's D24). |
| `on_demand_test_phones`, `on_demand_debits_url`, `debit_cron_secret` | Test phones; the minute job. |

**How the paywall and the charge stay in step:**
- The app shows the price and sentence that belong to the user's plan.
- **Existing users and old app versions** keep reading today's rows: `cashfree_recurring_amount`,
  `paywall_autopay_text`.
- **New users on the new app version** read `plan_period` and its rows, in their language.
- **Guard:** `create-cashfree-subscription` gives a weekly mandate only when the app's request
  says it showed the weekly plan (`shown_period`, `shown_amount`, as CashAlert does). Otherwise it
  gives monthly. So no one is charged weekly after reading "every month", and an old app version
  (which never says so) always gets monthly.

### Server changes

| Piece | Change |
|---|---|
| Migration | `pg_cron` and `pg_net`; `on_demand_mandates`, `mandate_debits` (Clean Wire's) with `period` and `amount`; `webview_sources.plan_period`; the rows above, all off. |
| `_shared/on_demand.ts`, `debit_retry.ts` | Clean Wire's rules with their tests, made period-aware with CashAlert's weekly timing. |
| `_shared/subscription.ts` | Access by `month`/`week`; the 6 h buffer on `profiles.subscription_ends_at` only (the ledger keeps the real period). |
| `create-cashfree-subscription` | Cut-off check; PERIODIC or ON_DEMAND; period, amount and the guard; writes `on_demand_mandates` before calling Cashfree; inline ON_DEMAND plan capped at the period's price. |
| `on-demand-debits` (new) | Clean Wire's job, every minute from `pg_cron`. Uses Cashfree API `2026-01-01` for the controlled calls only. Records paid debits itself, with Meta `Subscribe` (first paid debit, once per user) and Mixpanel `plan_period`. |
| `cashfree-webhook`, `verify-cashfree-subscription` | Access by period; an on-demand debit recorded once, whoever sees it first. |

## 4. Part B: language screen and 8 languages (app release 1.0.11)

- **Language screen first**, before the mobile number, as Kisan Bhai's. Two cards a row with the
  same pictures (`assets/images/languages`, the owner's), the title in the current language with
  English under it, Continue pinned at the bottom. Reachable later from Settings, which replaces
  today's Hindi/English chooser.
- **Strings move to Flutter's ARB translation files** (`gen-l10n`), as in Kisan Bhai, for every
  screen: sign-in, code, paywall, house form, plan, cost, history, Settings, About. Kisan Bhai's
  translations are reused where the wording is the same. Hinglish uses English for Flutter's own
  words, as Kisan Bhai does.
- **The plan drawing's room names** follow the language. The server keeps sending room kinds
  (`PlanRoom.type`), and the app names them (rule 33).
- **AI wishes in any language:** the model gets the language, so a reply such as "changes not
  possible" comes back in it.
- **Paywall from the backend, per language:** each paywall row can have a `_<lang>` version
  (`paywall_title_hi`, `paywall_features_ta` …). A blank one falls back to the plain row, then to
  the app's own words. The admin preview is mirrored (rule 27).
- **Language sent to the server** with the checkout and the plan requests, for the paywall guard
  and the AI.
- **Translations need checking by native speakers** before release, Hindi and Hinglish first. A
  sheet of every string per language is produced for that.
- The Maestro flows and the Play listing's screenshots change with the new first screen.

## 5. Order of work

Each step leaves production as it is until a switch is turned on.

**Part A (server):**
1. Port the rules and the job with their tests (Deno). No deploy.
2. Migration, everything off (go-ahead).
3. Deploy the functions (go-ahead each). A dry run of `on-demand-debits` shows nothing planned.
4. **Owner's phone, real money.** The ₹3 trial, then the notice 5 min later, then the debit 24 h
   later. Check:
   - the notice shows in the UPI app;
   - the debit is recorded, access extended and the next debit planned;
   - a declined debit goes on the ladder;
   - revoking the mandate in the UPI app stops it.

   Then the same on `week`.

**Part B (app):**
5. Language screen and ARB strings, all screens, tests. Translations out for checking.
6. Release 1.0.11, staged.

**Switch-on:**
7. Set `new_plan_users_since` and `plan_period = month`: new users get on-demand monthly. Watch a
   week.
8. `plan_period = week` on one ad source, then for all new users, as the numbers decide.

## 6. Risks

| Risk | Guard |
|---|---|
| Wrong amount or period debited | Stored on the mandate at approval and never re-read; tests; the owner's test cycle first. |
| Two debits for one period | Unique `source_payment_id`; our payment id per cycle; Cashfree refuses a repeated id. |
| The minute job stops, so no renewals | A daily check for debits overdue by more than an hour, sent to the owner; `cron.job_run_details`. PERIODIC mandates unaffected. |
| Weekly charged after "every month" was shown | The `shown_period` guard; old apps always get monthly. |
| Bad translation on the paywall: a legal and money risk | The AutoPay sentence and prices come from backend rows per language, checked by a native speaker; the app's own fallback is checked too. |
| Switching back is partial | Off stops new on-demand or weekly mandates only; approved ones keep being debited until cancelled. |

## 7. Estimate

- Part A: 2–3 days, then the owner's test cycle (2–3 days, monthly then weekly).
- Part B: about 4–5 days for the language screen and moving every screen to 8 languages, plus the
  time the native-speaker checks take.
- The two parts can run side by side. Switch-on follows the 1.0.11 release.

## 8. As built (2026-12-16)

**Server (Part A)**
- Code:
  - `_shared/plan_scheme.ts` is the one plan rule; the SQL `my_plan` matches it.
  - `_shared/on_demand.ts`, `_shared/debit_retry.ts`.
  - `on-demand-debits` (header `x-cron-secret`, `verify_jwt = false`).
- Migration `20261216120000_on_demand_weekly.sql`:
  - tables `on_demand_mandates`, `mandate_debits`, no app access;
  - views `on_demand_payments_due`, `on_demand_declined_debits`;
  - `webview_sources.plan_period`;
  - cron job `ghar-ai-on-demand-debits`, which does nothing while `on_demand_debits_url` or `debit_cron_secret` is blank;
  - every row from section 3.
- SQL check: `supabase/tests/my_plan.sql`, which rolls back.
- `my_plan(p_install_source)` returns `{scheme, period, trial_amount, recurring_amount}`.
- Checkout guard:
  - With `shown_period`, a period or amount that differs from the server's plan (legacy included) answers 409 `plan_changed` and creates nothing.
  - Without it, today's PERIODIC path runs unchanged.
- `verify-cashfree-subscription` refuses an on-demand mandate that is not the caller's (403 `not_owner`). For a PERIODIC one it only logs `not_callers_mandate` with `refused: false` (since 2026-12-29, so nothing changed for monthly users). That hole predated this work and is still open for monthly: once the logs show no real payer would be stopped, refuse those too.
- Ladder bounds:
  - A decline more than 24 h old is never retried (`stale_decline`).
  - A month ladder stops after steps × gap + 2 days; a week after 7 days.
- Amounts round to 2 decimals.

**App (Part B)**
- Languages:
  - Language screen `lib/screens/onboarding/language_screen.dart`, model `lib/models/app_language.dart`.
  - Codes: `hi`, `hinglish`, `en`, `mr`, `te`, `ta`, `kn`, `ml`.
  - Saved as `app_language_v1`.
  - 208 ARB keys a language (`lib/l10n/`).
- Per-language paywall rows: `<key>_<code>` for every `paywall_*` key and `login_slide_titles`. Order: language row, then plain row, then the app's own words.
- AutoPay sentence by period:
  - Weekly: `paywall_autopay_text_week[_<code>]`. It never falls back to the monthly wording.
  - Monthly: `paywall_autopay_text_month[_<code>]`, then `paywall_autopay_text[_<code>]`.
- Plan lookup and price display:
  - `fetchMyPlan` is tried twice (6 s cap, 1 s apart), then falls back to the legacy display. That is money-safe, because checkout then sends no `shown_*` and the server opens today's monthly mandate.
  - Price, sentence and Try Now stay hidden while the plan loads or reloads.
- Translations: `docs/TRANSLATIONS_REVIEW.md` lists every string for native-speaker review (9 MONEY rows).

**Owner's calls left as built**
- A paid ladder try of any amount buys a full period.
- Mandate rows are deleted with the user.
- Per-language paywall rows must be `is_public`. A plain English row (for example the live `paywall_features`) beats the app's translations until per-language rows are filled.

**Before switch-on, in order (each needs the owner's go-ahead)**
1. Cashfree: controlled subscription payments (API `2026-01-01`) on.
2. Push the migration, then run `supabase db query --linked -f supabase/tests/my_plan.sql` (silent on success).
3. Deploy `on-demand-debits`, `create-cashfree-subscription`, `cashfree-webhook`, `verify-cashfree-subscription`, `admin-source-config` (`deno check` first).
4. Set `debit_cron_secret` (random), then `on_demand_debits_url`.
5. Test-phone cycle, monthly then weekly (real money).
6. Native-speaker check of the translations; release the app (1.0.11).
7. Ladder rows, then `new_plan_percent` and `new_plan_users_since`.

**A 20 % weekly test (owner's request, 2026-12-29; steps 2 and 3 above are done, everything is off)**
- The released app 1.0.10 already asks `my_plan` and shows a week, so no release is needed.
- Rows: `plan_period` = `week`, `weekly_amount` = `499`, `new_plan_percent` = `5` then `20`,
  `new_plan_users_since` = the start time. The other 80 % keep the PERIODIC month.
- Until the start, those rows reach only `on_demand_test_phones`, so the owner's test can use a small
  `weekly_amount`; set it back to `499` before the start.
- When the percent goes up, a user in the added share who has seen the month but not paid sees the
  week next time. Count such users apart when comparing the groups.
- To stop: `new_plan_percent` = `0`. Approved weekly mandates keep being debited, so the minute job
  must stay on.
- Compare the groups by money collected per paywall visitor, over about 4 weeks, from the same
  bucket rule: `public.plan_bucket(user_id) < 20`.
