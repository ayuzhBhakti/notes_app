# On-demand mandates and a weekly plan: plan

Status: **plan, 2026-12-16. Nothing built.** Every migration, deploy and `app_config` change needs
the owner's go-ahead (AGENT_CONTEXT rule 17b). Ported from CashAlert (`../cash_alert`: T-143
on-demand, T-152/153 retry ladder, T-159 weekly), where it runs in production; Reelo ran it first.

Owner's request (2026-12-16): the plan's period (monthly or weekly) is set from the backend, like
CashAlert, so a later switch from monthly to weekly needs no app release; and mandates are
on-demand, like CashAlert.

## 1. Today and the goal

| | Today (Ghar AI 1.0.10) | Goal |
|---|---|---|
| Mandate | `PERIODIC`: Cashfree debits ₹299 every month on its own schedule, from the plan `cashfree_plan_id` made in the Cashfree dashboard | `ON_DEMAND`: our server sends each pre-debit notice and takes each debit |
| Period | Month, hard-coded: every paid debit opens one month (`monthlyEndsAt`), every non-trial debit is "monthly" | Month or week, read from the backend at checkout and **kept on the mandate for its whole life** |
| A failed debit | Access ends; Cashfree's own retries only | Retried on a ladder of amounts (CashAlert: ₹299 ×3, then ₹199, ₹99, ₹11, 72 h apart; weekly ₹499, ₹299, ₹99, ₹11, ₹1, 24 h apart) |
| Changing price or period | `app_config` rows, for amounts only; the period cannot change | `app_config` (and per install source, like Phase B pricing) for amount **and** period; applies to new checkouts only |

**Never affected:** every mandate already approved stays `PERIODIC` monthly and keeps being
debited by Cashfree exactly as today. A Cashfree mandate cannot change type, and moving paying users
to a new mandate would need them to approve again.

## 2. Decisions needed before building

| # | Question | Recommendation |
|---|---|---|
| D-1 | Weekly price: ₹X every week (how much)? Trial still ₹3 for 24 h before it? | The owner's number. The rest assumes "₹X every 7 days after a ₹3, 24 h trial". |
| D-2 | Who gets on-demand: every new checkout once switched on, or a percentage first? | The owner's test phone first (daily test cycle), then all new checkouts, monthly. |
| D-3 | Who gets weekly when it is switched on: all new checkouts, a percentage, an install source? | A percentage of **new accounts only** (stable per user), the rest as the comparison group, ramped 5 → 10 → 25 → 50 %. Per install source as an option (the `webview_sources` overlay already exists). |
| D-4 | Retry ladder: on, and with which amounts and gaps (monthly and weekly)? A paid lower try buys the whole period, as in CashAlert. | CashAlert's ladders, from `app_config` rows so they can be changed. Or off at first, to keep the first release smaller. |
| D-5 | Paywall words for a weekly plan (Hindi and English)? | "₹3 today for the first 24 hours, then ₹X every week by UPI AutoPay. Cancel any time in your UPI app." Same rules as today: placeholders, never blank (rule 16). |
| D-6 | App versions out today (1.0.10 and older) say "every month" on the paywall. May their users be given weekly? | **No.** Weekly only for app versions that show the period (the new release says so in the checkout request); older versions always get monthly. Otherwise a user would be charged weekly after reading "every month". |
| D-7 | `plan_name` shown in UPI apps (now "Evos Premium Monthly")? | Rename with this work, e.g. "Ghar AI Monthly" / "Ghar AI Weekly". |

## 3. Design

### Settings (`app_config`, private unless noted)

| Row | Meaning | Starts as |
|---|---|---|
| `on_demand_enabled` | `true`: new checkouts open `ON_DEMAND` mandates. `false`: `PERIODIC`, as today | `false` |
| `on_demand_test_phones` | Phones that always get on-demand with the daily test cycle, whatever the switch | the owner's number |
| `plan_period` (public) | `month` or `week` for new checkouts | `month` |
| `weekly_percent` | Share of new accounts given weekly when `plan_period` is `week` | `0` |
| `cashfree_weekly_amount` (public) | The weekly price | blank |
| `on_demand_retry_*` | Ladder amounts and gaps, per period | as D-4 |
| `on_demand_debits_url`, `debit_cron_secret` | For the minute job (below) | blank |

The amount charged is decided on the server from these rows, never from the app, as now
(`applySourcePricing`). The paywall reads the same rows, so the screen and the charge cannot drift.

### Tables (service role only, RLS on, no policies, like `house_rates`)

- `on_demand_mandates`: one row per on-demand mandate: id, user, `period` (`month`/`week`),
  `amount` (the price it was opened at, never changed later), `cadence` (`test_daily`/`regular`),
  created at.
- `mandate_debits`: one row per debit: cycle, our payment id `<mandate>_d<cycle>`, the payment it
  follows (unique: one debit per paid period, however often the job runs), amount, status
  `planned → notified → executing → paid | failed | skipped`, next action time, notice and execution
  ids, retry attempt.

### Server

| Piece | Change |
|---|---|
| `_shared/on_demand.ts`, `_shared/debit_retry.ts` | Ported from CashAlert: when to notify, when to debit (24 h 5 min after the notice, NPCI's minimum), peak-hour retries, the ladder, access grace (6 h past the period, since the debit lands a little after it ends). Pure rules, tests first. |
| `_shared/subscription.ts` | `planEndsAt` by period (`month` or `week`) plus grace for on-demand; the plan type from the mandate's row, not guessed from the amount. |
| `create-cashfree-subscription` | Picks `PERIODIC` or `ON_DEMAND` and the period from the settings and the app's request; writes `on_demand_mandates` before calling Cashfree. Plan sent inline (`plan_type: ON_DEMAND`, maximum amount = the price). |
| `on-demand-debits` (new) | Every minute: plan → notify → execute → read the result; records a paid debit like any payment and opens the next period; a failed one goes on the ladder or ends access. Uses Cashfree API `2026-01-01` (controlled notify/execute) for these calls only; the rest stays on `2025-01-01`. |
| `cashfree-webhook` | Records on-demand debits by our payment id; period-aware access; Meta `Subscribe` stays "first paid debit, once per user" whatever the period; Mixpanel gets `plan_period`. |
| `verify-cashfree-subscription` | Unchanged except period-aware access. |
| Database job | `pg_cron` and `pg_net` turned on (this project has neither yet); one job a minute calls `on-demand-debits` with the secret, as CashAlert's `run_on_demand_debits` does. |

### App (one release)

- The checkout request says the app can show a weekly plan (`supports_weekly: true`).
- The paywall's price and AutoPay sentence use the period from the backend: `{period}` in
  `paywall_autopay_text`, "every week" / "har hafte" defaults, and the admin preview mirrored
  (rule 27).
- Old app versions keep working unchanged: they never send `supports_weekly`, so they always get
  monthly (on-demand or periodic, which they cannot tell apart).

## 4. Order of work

Each step is safe on its own: until the switch rows are turned on, production behaves exactly as
today.

1. **Decisions** D-1 to D-7.
2. **Rules, tests first** (no deploy): port `on_demand.ts`, `debit_retry.ts`, period-aware
   `planEndsAt`; Deno tests, CashAlert's included.
3. **Migration** (go-ahead): `pg_cron`, `pg_net`, the two tables, the settings rows, all **off**.
   Changes nothing for anyone.
4. **Functions** (go-ahead per deploy): `create-cashfree-subscription` (on-demand only for
   `on_demand_test_phones`), `on-demand-debits`, `cashfree-webhook`, `verify`. With the switches
   off, live users see no change; checked with a dry run of `on-demand-debits`.
5. **Owner's test cycle** (real money, small): the owner's phone in `on_demand_test_phones`
   approves a ₹3 trial; the job notices 5 minutes after each payment and debits 24 h later, so one
   renewal is seen in a day. Check: the notice reaches the UPI app, the debit is recorded, access is
   extended, the next debit is planned, a declined debit is retried, revoking the mandate in the UPI
   app stops it. Then the same with `plan_period = week`.
6. **App release** with the period-aware paywall (and `supports_weekly`).
7. **Monthly on-demand for all new checkouts** (`on_demand_enabled = true`). Watch a week: every
   planned debit noticed, executed and recorded; failures follow the ladder.
8. **Weekly ramp** (`plan_period = week`, `weekly_percent` 5 → 10 → 25 → 50), new accounts on the
   new release only. Compare trial-to-paid and revenue per user with the monthly group.

## 5. Risks

| Risk | Guard |
|---|---|
| A debit for the wrong amount or period | Amount and period stored on the mandate at creation and never re-read; tests on every rule; the owner's test cycle before anyone else. |
| Two debits for one period | `mandate_debits.source_payment_id` unique; our own payment id per cycle; Cashfree refuses a repeated id. |
| The minute job stops (cron off, secret blank, function failing): **no renewals at all** | A daily check for planned debits overdue by more than an hour, logged and sent to the owner; runs visible in `cron.job_run_details`. `PERIODIC` mandates are unaffected. |
| NPCI rules (24 h notice, peak-hour blocks 17:00–21:30) | CashAlert's proven rules; the access grace covers the delay. |
| Switching back is partial | Turning `on_demand_enabled` off stops new on-demand mandates only; existing ones keep being debited by the job until cancelled. Same for weekly. |
| Users charged weekly after reading "monthly" | D-6: weekly only for app versions that show it. |

## 6. Estimate

Server rules and functions with tests: 3–4 days. Owner's test cycle: 2–3 days of watching real
debits (monthly, then weekly). App change and release: 1 day plus review. Then the switch-on and
ramp over 2–3 weeks.
