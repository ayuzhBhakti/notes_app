# Marketing tracker (Ghar AI tabs)

Ghar AI's daily marketing numbers live in three tabs of the spreadsheet [CashAlert: Daily Marketing Tracker](https://docs.google.com/spreadsheets/d/1awa7Lw2M82scxC88h6Q6geXFE4nxLb6VMS0EdIKHzNA/edit), after CashAlert's (CA), Clean Wire's (CW) and Reelo's (RL) tabs.
- The tracker and backend-data tabs copy Reelo's column for column, with the same formats and colour scales.
- The raw-data tab copies CashAlert's `Raw Data CA`, which also splits trials and subs by Meta and Google.

**Never write to the other nine tabs.** Each app's tabs are filled by that app's own script:
- CashAlert's sync is bound to the spreadsheet (Extensions › Apps Script).
- Clean Wire and Reelo each have their own standalone receiver.

Ghar AI's receiver is a fourth standalone project. It never opens another app's tab.

## The tabs

| Tab | Holds | Filled by |
|-----|-------|-----------|
| `GA_Daily_Marketing_Tracker` | The view to read: every day, newest first, plus CPL, ROAS and spend with GST | Formulas only. A2 sorts `BE_data_GA_Daily`; M is CPL (spend ÷ sign-ups); N is ROAS (revenue ÷ spend × 100); O is spend × 1.18 |
| `BE_data_GA_Daily` | One row per India (IST) day, oldest first, from 2026-12-15 | A:F and N by the daily push. G:M and O are array formulas: never type in them |
| `Raw Data GA` | Ad spend and the Meta / Google split per day | **Meta Spend (B) and Google Spend (C) are typed by hand.** Meta/Google Trials and Subs (E:H) come from the daily push. D and I:N are formulas. Dates run to 2026-12-31; the push adds later dates itself |

`BE_data_GA_Daily` columns:

| Col | Header | What it is |
|-----|--------|-----------|
| A | Date | IST day |
| B | Sign ups | Profiles created that day |
| C | Trials (of sign ups) | Of those, the ones whose first ₹3 trial was paid within 24 h of signing up |
| D | S1 (D30) | Of the trials **paid** that day, the ones whose first monthly debit was paid by the 30th day after the first debit day (the IST day the 24 h trial ends) |
| E | Trials (of sign ups) % | C ÷ B |
| F | S1 (D30) % | D ÷ all trials paid that day (not ÷ C) |
| G | Overall Spends | `Raw Data GA` D for the same date; blank until a spend is typed |
| H, I | Trial CAC, with GST | G ÷ C, × 1.18 |
| J, K | Subscription CAC, with GST | G ÷ D, × 1.18 |
| L | Revenue | 0.82 × N |
| M | CPS | G ÷ B |
| N | S1 (D30) Amount | What those first monthly debits actually paid (₹299 until 2026-12-17 09:44 IST, ₹499 from 21:44 IST that day) |
| O | Overall Spends (with GST) | G × 1.18 |

`Raw Data GA` E:H split C's trials (all trials paid that day) and D's S1 by the user's install source:
- **Meta:** `profiles.install_source` = `meta`.
- **Google:** `google_ads`.
- Organic, other, unknown and unattributed users count in neither column, as on CashAlert's tab.

The install source is saved by the app from the Play referrer (`save_user_attribution`). CashAlert has to fetch its sources from Mixpanel; Ghar AI does not.

Rules, the same as the other apps':
- A user is counted on their first trial only. 16 users had paid a second trial by 2026-12-21.
- The review number and every number in `app_config.phone_login_test_phones` (last 10 digits, on the profile or on a payment) are left out of every count.
- A paid retry of a failed debit counts as S1 if it lands inside the window. Failed tries never count.
- Spend left blank (not ₹0) keeps CAC, CPL and ROAS empty instead of showing ₹0.

## How the numbers arrive

1. **09:10 IST:** pg_cron job `ghar-marketing-tracker` runs `public.push_marketing_tracker()` ([migration](../supabase/migrations/20261221120000_marketing_tracker.sql)).
   - It POSTs the last 35 days, never earlier than 2026-12-15, from `public.marketing_tracker_rows`.
   - It sends 35 days because a row keeps changing until its 30-day window closes.
2. The Apps Script web app [`supabase/reports/ghar_tracker_receiver.gs`](../supabase/reports/ghar_tracker_receiver.gs) checks the secret and every row. Then it upserts each day by date:
   - A:F and N of `BE_data_GA_Daily`;
   - E:H of `Raw Data GA`.
   It refuses to write if a header was renamed.

Nothing is sent while either private `app_config` row is blank:
- `marketing_tracker_url`: the web app's `/exec` URL. It must be `https://script.google.com/macros/s/<id>/exec`, or the Workspace form `https://script.google.com/a/macros/<domain>/s/<id>/exec`. Anything else is refused, so the secret never reaches a mistyped address.
- `marketing_tracker_secret`: the same value as the script's `TRACKER_SECRET` property.

Blanking either row stops the push. Nothing else depends on it.

## Setup (owner, once)

The same steps are at the top of the script.

1. Open https://script.new to create a **new standalone** project.
   - Never use the tracker's Extensions › Apps Script, where CashAlert's sync lives.
   - Never use Clean Wire's or Reelo's receiver project.
2. Paste [`ghar_tracker_receiver.gs`](../supabase/reports/ghar_tracker_receiver.gs), name the project "Ghar AI tracker receiver" and save.
3. Under Project Settings › Script Properties, add `TRACKER_SECRET` with a new long random value. Don't reuse another app's.
4. Run **`setupTabs`** once and allow access. It adds the three GA tabs after the last tab, with their headers, formulas, formats, colour scales, widths, frozen panes and the dates 15–31 Dec. It refuses to run if any of the three exists.
5. Run **`setup`**. The log must say every header was found and the secret is set.
   If the tracker tab stays empty after the first push, run **`relinkFormulas`**. Tabs made by the first version of `setupTabs` need this once.
6. Deploy › New deployment › Web app. Execute as: Me. Who has access: Anyone.
7. In Supabase (project `sqvlgiqypqvjykczuhgz`), open Table Editor › `app_config`. Put the `/exec` URL in `marketing_tracker_url` and the secret in `marketing_tracker_secret`.
8. In the SQL Editor, send the history once:
   ```sql
   select public.push_marketing_tracker(date '2026-12-15', (now() at time zone 'Asia/Kolkata')::date - 1);
   ```

After any edit to the script: Deploy › Manage deployments › edit › New version. A plain save does not change what the URL serves.

## Checking

```sql
-- What would be sent (read-only)
select * from jsonb_array_elements(public.marketing_tracker_rows(date '2026-12-15', date '2026-12-20'));
-- The script's replies
select id, status_code, content from net._http_response order by id desc limit 5;
-- The job
select jobname, schedule, active from cron.job where jobname = 'ghar-marketing-tracker';
```

- `{"ok":true,"updated":…,"appended":…,"raw_dates_added":…}` is a success.
- `{"ok":false,"error":"…"}` names the problem, for example `bad secret` or a renamed header.
- A 404 carrying a Google HTML page usually means the write already happened: look at the sheet. Re-sending is always safe.

Tests:
- `supabase db query --linked -f supabase/tests/marketing_tracker.sql` checks the SQL. It is silent on success and undoes every change it makes. It covers:
  - the URL refusals and the 15 Dec floor;
  - IST against UTC days, the 24 h and day-30 boundaries;
  - pending, failed and late debits;
  - test numbers on a profile and on a payment;
  - the Meta / Google split.
- `node --test supabase/reports/ghar_tracker_receiver.test.mjs` checks the script against a fake spreadsheet (16 tests), including:
  - only A:F and N of the BE tab and E:H (plus a missing date) of the raw tab are written;
  - no other app's tab is opened;
  - `setupTabs` refuses an existing tab.

Known limits, the same as Reelo's on purpose:
- Only the last 35 days are re-sent. If a user is deleted later, older rows on the sheet keep the old counts.
- The receiver checks dates with a regex only.
- It writes the BE tab in two calls and the raw tab row by row. A failure part way leaves a row half-updated until the next post repairs it.

## Status (2026-12-21)

- **Database: LIVE** on the owner's go-ahead.
  - `pg_cron` 1.6.4 and `pg_net` 0.20.4 were switched on.
  - Migration `20261221120000` was applied alone in one transaction and recorded in the migration history. `20261216120000` (on-demand) is still unapplied.
  - Before that, the migration and its test ran together in a rolled-back transaction: passed. A deliberately wrong expectation failed as it should. Nothing stayed behind.
  - After applying, `supabase/tests/marketing_tracker.sql` passed on production.
  - Job `ghar-marketing-tracker` (`40 3 * * *`) is active. Both rows are private and blank, so nothing has been sent.
  - anon and authenticated cannot execute either function.
- **Sheet: built and filled, with one fix pending (2026-12-21).**
  - The owner ran `setupTabs`, deployed the script and gave the URL and secret. The agent set both `app_config` rows (private; the URL passes the allowlist) and sent the history.
  - The script replied `200 {"ok":true,"updated":0,"appended":6,"raw_dates_added":0,"from":"2026-12-15","to":"2026-12-20"}`.
  - Every day of `BE_data_GA_Daily` (A:F, N) and `Raw Data GA` (E:H) equals `marketing_tracker_rows`, read at the same time (export, 2026-12-21). Revenue is 0.82 × N, and there are no error cells.
  - The nine CA / CW / RL tabs are identical to the first read. AA and KB tabs (other apps) appeared meanwhile and were not touched.
  - **Bug found: `GA_Daily_Marketing_Tracker` stayed empty.** Its A2 formula is identical to RL's, but the first `setupTabs` wrote it before `BE_data_GA_Daily` existed, and Sheets left the reference unresolved. `BE_data_GA_Daily` G2 (which names `Raw Data GA`) was written the same way.
  - Fixed in the script: `setupTabs` now creates all three tabs before writing any formula, and a test guards that order. A new `relinkFormulas` re-enters only the formula cells of the three GA tabs.
  - **Resolved the same day:** the owner pasted the new script and ran `relinkFormulas`. The tracker tab now shows 15–20 Dec newest first, with the same numbers as the BE tab and no error cells. CA / CW / RL are still identical to the first read.
  - Not yet seen working: the spend lookup (BE G, and with it CAC, CPL and ROAS), because no spend has been typed. Check it after the first spend is entered.
- First rows the push will send (read 2026-12-21; 19 and 20 Dec are still changing):

  | Date | Sign ups | Trials (of sign ups) | Trials | S1 (D30) | S1 amount | Meta trials / subs | Google trials / subs |
  |---|---|---|---|---|---|---|---|
  | 15 Dec | 19 | 1 | 1 | 0 | ₹0 | 0 / 0 | 0 / 0 |
  | 16 Dec | 776 | 26 | 26 | 2 | ₹798 | 22 / 1 | 0 / 0 |
  | 17 Dec | 1,507 | 74 | 72 | 3 | ₹1,497 | 66 / 3 | 0 / 0 |
  | 18 Dec | 2,950 | 129 | 132 | 14 | ₹6,986 | 117 / 10 | 0 / 0 |
  | 19 Dec | 3,560 | 154 | 154 | 16 | ₹7,984 | 121 / 9 | 2 / 1 |
  | 20 Dec | 4,011 | 191 | 194 | 7 | ₹3,493 | 170 / 6 | 1 / 0 |
