-- Daily numbers for the Ghar AI tabs of the "CashAlert: Daily Marketing Tracker" spreadsheet
-- (docs/MARKETING_TRACKER.md). Ported from Reelo's
-- Video Editor-login/supabase/migrations/20261117130000_marketing_tracker.sql, itself from Clean
-- Wire's and CashAlert's (cash_alert/supabase/migrations/20261016130000_trial_date_metrics_sheet.sql
-- and, for the Meta / Google split, 20261216130000_install_source_attribution.sql).
--
-- Once a morning at 09:10 IST the database POSTs the last 35 days to the Apps Script web app in
-- supabase/reports/ghar_tracker_receiver.gs, which writes them into A:F and N of BE_data_GA_Daily
-- and E:H (Meta / Google trials and subs) of Raw Data GA. The sheet's own formulas do the rest.
--
--   signups            profiles created that IST day
--   trials_of_signups  of those, the ones whose first Rs 3 trial was paid within 24 h of signing up
--   trials_total       first successful Rs 3 trial per user, by the IST day it was paid
--   s1_d30             of that day's trials, the ones whose first monthly debit was paid by the
--                      30th day after the first debit day (the IST day the 24 h trial ends);
--                      CashAlert's S1 (D0) + S1 (D7) + S1 (D30). plan_type is set by amount
--                      (resolvePlanType in _shared/subscription.ts), so this holds while every
--                      price is above Rs 3
--   s1_amount          what those first monthly debits paid (Rs 299 until 2026-12-17 09:44 IST,
--                      Rs 499 from 21:44 IST that day), so Revenue is 0.82 x the real amount
--   meta_trials, google_trials, meta_subs, google_subs
--                      trials_total and s1_d30 split by profiles.install_source ('meta',
--                      'google_ads'), which the app saves from the Play referrer through
--                      save_user_attribution. Everything else (organic, other, unknown, none) is
--                      neither, as on CashAlert's Raw Data tab
--
-- A row keeps changing until its 30-day window closes, which is why 35 days are sent every time and
-- the script upserts by date. The store-review and test numbers (app_config phone_login_test_phones,
-- last 10 digits, on the profile or on a payment) are left out of every count. Nothing before
-- 2026-12-15, the first day of Ghar AI's ads (owner, 2026-12-21), is sent by default.
--
-- Inert until set up: nothing is sent until the owner fills both private rows below. Blanking
-- either stops the push; nothing else depends on it.
--   marketing_tracker_url     the web app's /exec URL
--   marketing_tracker_secret  the same value as TRACKER_SECRET in the script's properties
--
-- To read the rows:    select * from jsonb_array_elements(public.marketing_tracker_rows(date '2026-12-15', date '2026-12-20'));
-- To send by hand:     select public.push_marketing_tracker();
-- To backfill:         select public.push_marketing_tracker(date '2026-12-15', (now() at time zone 'Asia/Kolkata')::date - 1);
-- To read the reply:   select status_code, content from net._http_response order by id desc limit 5;
--
-- Rollback (nothing else depends on any of this):
--   select cron.unschedule('ghar-marketing-tracker');
--   drop function public.push_marketing_tracker(date, date); drop function public.marketing_tracker_rows(date, date);
--   delete from public.app_config where key in ('marketing_tracker_url', 'marketing_tracker_secret');

CREATE EXTENSION IF NOT EXISTS pg_cron;
CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions;

-- One JSON object per IST date in the range, oldest first.
CREATE OR REPLACE FUNCTION public.marketing_tracker_rows(p_from date, p_to date)
RETURNS jsonb
LANGUAGE sql
STABLE
SET search_path = ''
AS $$
  WITH days AS (
    SELECT generate_series(p_from, p_to, interval '1 day')::date AS day
  ),
  test_phones AS (  -- last 10 digits of every store-review and test number
    SELECT right(regexp_replace(x, '[^0-9]', '', 'g'), 10) AS phone
    FROM public.app_config c, unnest(string_to_array(c.value, ',')) AS x
    WHERE c.key = 'phone_login_test_phones'
      AND regexp_replace(x, '[^0-9]', '', 'g') <> ''
  ),
  excluded AS (  -- their users, found by the profile's number or the number on a payment
    SELECT p.id AS user_id
    FROM public.profiles p
    WHERE right(regexp_replace(coalesce(p.phone, ''), '[^0-9]', '', 'g'), 10) IN (SELECT phone FROM test_phones)
    UNION
    SELECT sp.user_id
    FROM public.subscription_payments sp
    WHERE right(regexp_replace(coalesce(sp.phone, ''), '[^0-9]', '', 'g'), 10) IN (SELECT phone FROM test_phones)
  ),
  first_trial AS (  -- first successful Rs 3 trial per user
    SELECT DISTINCT ON (sp.user_id)
      sp.user_id,
      coalesce(sp.paid_at, sp.created_at) AS trial_at
    FROM public.subscription_payments sp
    WHERE sp.plan_type = 'trial'
      AND sp.status = 'success'
      AND NOT EXISTS (SELECT 1 FROM excluded x WHERE x.user_id = sp.user_id)
    ORDER BY sp.user_id, coalesce(sp.paid_at, sp.created_at)
  ),
  trials AS (
    SELECT
      t.user_id,
      t.trial_at,
      (t.trial_at AT TIME ZONE 'Asia/Kolkata')::date AS day,
      ((t.trial_at + interval '24 hours') AT TIME ZONE 'Asia/Kolkata')::date AS due_day,
      CASE p.install_source
        WHEN 'meta' THEN 'meta'
        WHEN 'google_ads' THEN 'google'
        ELSE 'other'
      END AS channel
    FROM first_trial t
    LEFT JOIN public.profiles p ON p.id = t.user_id
    WHERE (t.trial_at AT TIME ZONE 'Asia/Kolkata')::date BETWEEN p_from AND p_to
  ),
  signups AS (
    SELECT
      (p.created_at AT TIME ZONE 'Asia/Kolkata')::date AS day,
      count(*) AS signups,
      count(*) FILTER (WHERE t.trial_at < p.created_at + interval '24 hours') AS trials_of_signups
    FROM public.profiles p
    LEFT JOIN first_trial t ON t.user_id = p.id
    WHERE (p.created_at AT TIME ZONE 'Asia/Kolkata')::date BETWEEN p_from AND p_to
      AND NOT EXISTS (SELECT 1 FROM excluded x WHERE x.user_id = p.id)
    GROUP BY 1
  ),
  s1 AS (  -- each trial's first paid monthly debit, if it came by the 30th day after the first debit day
    SELECT DISTINCT ON (t.user_id)
      t.user_id,
      sp.amount
    FROM trials t
    JOIN public.subscription_payments sp
      ON sp.user_id = t.user_id
     AND sp.plan_type = 'monthly'
     AND sp.status = 'success'
     AND sp.created_at >= t.trial_at
     AND (coalesce(sp.paid_at, sp.created_at) AT TIME ZONE 'Asia/Kolkata')::date <= t.due_day + 30
    ORDER BY t.user_id, coalesce(sp.paid_at, sp.created_at)
  ),
  cohort AS (
    SELECT
      t.day,
      count(*) AS trials_total,
      count(s.user_id) AS s1_d30,
      coalesce(sum(s.amount), 0) AS s1_amount,
      count(*) FILTER (WHERE t.channel = 'meta') AS meta_trials,
      count(*) FILTER (WHERE t.channel = 'google') AS google_trials,
      count(s.user_id) FILTER (WHERE t.channel = 'meta') AS meta_subs,
      count(s.user_id) FILTER (WHERE t.channel = 'google') AS google_subs
    FROM trials t
    LEFT JOIN s1 s ON s.user_id = t.user_id
    GROUP BY t.day
  )
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'report_date', to_char(d.day, 'YYYY-MM-DD'),
    'signups', coalesce(s.signups, 0),
    'trials_of_signups', coalesce(s.trials_of_signups, 0),
    'trials_total', coalesce(c.trials_total, 0),
    's1_d30', coalesce(c.s1_d30, 0),
    's1_amount', coalesce(c.s1_amount, 0),
    'meta_trials', coalesce(c.meta_trials, 0),
    'google_trials', coalesce(c.google_trials, 0),
    'meta_subs', coalesce(c.meta_subs, 0),
    'google_subs', coalesce(c.google_subs, 0)
  ) ORDER BY d.day), '[]'::jsonb)
  FROM days d
  LEFT JOIN signups s ON s.day = d.day
  LEFT JOIN cohort c ON c.day = d.day;
$$;

-- Queues the POST and returns pg_net's request id, or null when the URL or secret is not set, the
-- URL is not an https Apps Script /exec address, or the range is empty. The default range is
-- yesterday (IST) and the 34 days before it, never earlier than 2026-12-15, so no rows from before
-- Ghar AI's ads reach the sheet. The secret goes in the body: an Apps Script web app cannot read
-- request headers.
CREATE OR REPLACE FUNCTION public.push_marketing_tracker(p_from date DEFAULT NULL, p_to date DEFAULT NULL)
RETURNS bigint
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
  v_url text;
  v_secret text;
  v_first constant date := date '2026-12-15';
  v_to date := coalesce(p_to, (now() AT TIME ZONE 'Asia/Kolkata')::date - 1);
  v_from date := coalesce(p_from, v_to - 34);
  v_request_id bigint;
BEGIN
  IF v_to - v_from > 400 THEN
    RAISE EXCEPTION 'push_marketing_tracker: % to % is more than 400 days; send it in parts', v_from, v_to;
  END IF;

  SELECT trim(value) INTO v_url FROM public.app_config WHERE key = 'marketing_tracker_url' LIMIT 1;
  SELECT trim(value) INTO v_secret FROM public.app_config WHERE key = 'marketing_tracker_secret' LIMIT 1;
  IF coalesce(v_url, '') = '' OR coalesce(v_secret, '') = '' THEN
    RAISE NOTICE 'push_marketing_tracker: marketing_tracker_url or marketing_tracker_secret is blank; nothing sent';
    RETURN NULL;
  END IF;
  -- The secret travels in the body, so never over plain http, and only to an Apps Script web app
  -- (https://script.google.com/macros/s/<id>/exec, or /a/macros/<domain>/s/<id>/exec for a
  -- Workspace account): a mistyped or swapped URL must not receive the secret and the counts.
  IF v_url !~ '^https://script\.google\.com/(macros|a/macros/[A-Za-z0-9.-]+)/s/[A-Za-z0-9_-]+/exec$' THEN
    RAISE NOTICE 'push_marketing_tracker: marketing_tracker_url is not an https Apps Script /exec URL; nothing sent';
    RETURN NULL;
  END IF;

  v_from := greatest(v_from, v_first);
  IF v_from > v_to THEN
    RETURN NULL;
  END IF;

  SELECT net.http_post(
    url := v_url,
    body := jsonb_build_object('secret', v_secret, 'rows', public.marketing_tracker_rows(v_from, v_to)),
    headers := jsonb_build_object('Content-Type', 'application/json'),
    timeout_milliseconds := 30000
  ) INTO v_request_id;
  RETURN v_request_id;
END;
$$;

-- Both read every user's data, and the second reads a secret. Only the database owner (the cron
-- job) and the service role may call them; without this the API would expose them to the app.
REVOKE ALL ON FUNCTION public.marketing_tracker_rows(date, date) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.push_marketing_tracker(date, date) FROM PUBLIC, anon, authenticated;

-- Private (is_public false): the app never sees them. Blank: nothing is sent.
INSERT INTO public.app_config (key, value, is_public) VALUES
  ('marketing_tracker_url', '', false),
  ('marketing_tracker_secret', '', false)
ON CONFLICT (key) DO NOTHING;

-- 03:40 UTC is 09:10 IST, after the day has ended in IST. The other apps' syncs write their own
-- tabs from their own projects. Scheduling the same name again replaces the job.
SELECT cron.schedule('ghar-marketing-tracker', '40 3 * * *', $$SELECT public.push_marketing_tracker()$$);
