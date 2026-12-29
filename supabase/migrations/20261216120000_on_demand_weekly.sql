-- On-demand mandates and a backend-set monthly or weekly plan, for new users only
-- (docs/ON_DEMAND_AND_WEEKLY_PLAN.md, Part A; owner's decisions D-1 to D-4, D-6, 2026-12-16).
-- Ported from Clean Wire (../Clenio: 20261111120000_on_demand_mandates, 20261116120000_debit_retries,
-- 20261120150000_debit_retry_ladder, live there), made period-aware with CashAlert's T-159: each
-- mandate keeps the period (month or week) and the price it was approved at, for life.
--
-- EVERYTHING IS OFF until the owner turns it on. With this migration alone:
--   - new_plan_users_since is blank and on_demand_test_phones is blank, so public.my_plan answers
--     "legacy" for every user and create-cashfree-subscription keeps opening today's PERIODIC
--     monthly mandate at cashfree_recurring_amount, byte for byte;
--   - on_demand_debits_url and debit_cron_secret are blank, so the minute job sends nothing;
--   - debit_retry_enabled is 'false' and the ladder rows are blank, so nothing is ever retried.
--
-- Switching on, in order (each with the owner's go-ahead, rule 17b):
--   1. deploy on-demand-debits, create-cashfree-subscription, cashfree-webhook,
--      verify-cashfree-subscription and admin-source-config (after this migration, never before:
--      admin-source-config writes plan_period);
--   2. debit_cron_secret = a long random string, then on_demand_debits_url =
--      https://<project-ref>.supabase.co/functions/v1/on-demand-debits;
--   3. a test phone in on_demand_test_phones, its test cycle (₹3, then a daily debit);
--   4. new_plan_percent = how many in 100 of the new accounts get the new plan (seeded 0: nobody),
--      then new_plan_users_since = the switch-on time (ISO, e.g. 2026-12-20T00:00:00+05:30).
--      Back to 0 stops new on-demand mandates; approved ones keep being debited.
-- Blanking on_demand_debits_url or debit_cron_secret later stops every on-demand renewal: Cashfree
-- never debits an ON_DEMAND mandate by itself.
--
-- Additive and re-runnable. Never touches a PERIODIC subscriber or a profile.
--
-- To run the job by hand:  SELECT public.run_on_demand_debits();
-- Its replies:             SELECT status_code, content FROM net._http_response ORDER BY id DESC LIMIT 5;
-- The debits:              SELECT * FROM public.mandate_debits ORDER BY id DESC LIMIT 5;
-- Checks:                  supabase/tests/my_plan.sql (silent on success; rolled back)

-- on-demand-debits will write mandate_debits every minute; never queue behind a long lock.
SET lock_timeout = '5s';

CREATE EXTENSION IF NOT EXISTS pg_cron;
CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions;

-- ---------------------------------------------------------------------------
-- on_demand_mandates: one row per ON_DEMAND mandate, written before Cashfree is asked
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.on_demand_mandates (
  cashfree_subscription_id text PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  -- When the next notice goes out: test_daily (5 min after each payment, only while the phone is in
  -- on_demand_test_phones) or regular (a day before the paid period ends).
  cadence text NOT NULL CHECK (cadence = ANY (ARRAY['test_daily'::text, 'regular'::text])),
  -- What a paid debit buys, fixed at approval: never re-read from app_config.
  period text NOT NULL CHECK (period = ANY (ARRAY['month'::text, 'week'::text])),
  -- What every debit of the mandate asks for (also the inline plan's plan_max_amount), fixed at approval.
  amount numeric(10, 2) NOT NULL CHECK (amount > 0),
  -- The authorisation (trial) amount it was opened with; for reports.
  trial_amount numeric(10, 2) NOT NULL CHECK (trial_amount > 0),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS on_demand_mandates_user_idx ON public.on_demand_mandates (user_id);

COMMENT ON TABLE public.on_demand_mandates IS
  'ON_DEMAND mandates whose debits on-demand-debits drives (notice, then debit). Written by create-cashfree-subscription before it calls Cashfree. period and amount are fixed at approval.';

-- RLS on with no policy: only the service role (the edge functions) reads or writes it.
ALTER TABLE public.on_demand_mandates ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.on_demand_mandates FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.on_demand_mandates TO service_role;

-- ---------------------------------------------------------------------------
-- mandate_debits: one row per debit try
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.mandate_debits (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  cashfree_subscription_id text NOT NULL REFERENCES public.on_demand_mandates(cashfree_subscription_id) ON DELETE CASCADE,
  -- 1 for the debit after the trial, then one more for each debit after a paid one.
  cycle integer NOT NULL CHECK (cycle >= 1),
  -- 0: the cycle's debit itself. 1, 2, ...: retries after a declined try.
  attempt smallint NOT NULL DEFAULT 0 CHECK (attempt >= 0),
  -- Step on the retry ladder: 0 for the debit itself, then 1, 2, ...
  retry_step smallint NOT NULL DEFAULT 0 CHECK (retry_step >= 0),
  -- Cashfree's payment id, ours to choose: <subscription id>_d<cycle>[_r<attempt>].
  payment_id text NOT NULL UNIQUE,
  -- The payment (or declined try) this one follows. Unique: one debit per payment, however often
  -- the job runs.
  source_payment_id text NOT NULL UNIQUE,
  -- What this try asks for: the mandate's price for the debit itself, the ladder's for a retry.
  amount numeric(10, 2) NOT NULL CHECK (amount > 0),
  status text NOT NULL DEFAULT 'planned' CHECK (status = ANY (ARRAY[
    'planned'::text,    -- waiting to send the notice
    'notified'::text,   -- notice sent; waiting 24 h to debit
    'executing'::text,  -- debit asked for; waiting for its result
    'paid'::text,       -- recorded in subscription_payments
    'failed'::text,     -- notice or debit failed, or refused too often: see result_reason, error
    'skipped'::text     -- never debited: see result_reason
  ])),
  -- When the job next acts on the row.
  next_at timestamptz NOT NULL,
  -- Refused tries of the current step; each try has its own notice or execution id.
  tries smallint NOT NULL DEFAULT 0,
  notification_id text,
  notified_at timestamptz,
  -- The IST day the notice told the bank the debit would be taken.
  schedule_date date,
  execution_id text,
  executed_at timestamptz,
  result_reason text,
  error text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT mandate_debits_cycle_attempt_key UNIQUE (cashfree_subscription_id, cycle, attempt)
);

CREATE INDEX IF NOT EXISTS mandate_debits_open_idx ON public.mandate_debits (next_at)
  WHERE status IN ('planned', 'notified', 'executing');
-- The declined-debits view takes each mandate's latest row.
CREATE INDEX IF NOT EXISTS mandate_debits_mandate_latest_idx
  ON public.mandate_debits (cashfree_subscription_id, id DESC);
CREATE INDEX IF NOT EXISTS mandate_debits_user_idx ON public.mandate_debits (user_id);

COMMENT ON TABLE public.mandate_debits IS
  'One row per debit try on an on-demand mandate: notice, debit, result. Written only by on-demand-debits.';

ALTER TABLE public.mandate_debits ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.mandate_debits FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mandate_debits TO service_role;

-- ---------------------------------------------------------------------------
-- on_demand_payments_due: what the planner reads every minute
-- ---------------------------------------------------------------------------

-- Successful payments on on-demand mandates whose next notice may be due: recent payments (the
-- trial, a debit just paid), and older ones whose period ends within the window the notice can fall
-- in (a day before the end, up to 3 days late). Wider than the rule; paymentsToPlan in
-- _shared/on_demand.ts decides exactly. Works for weeks and months alike: plan_ends_at already
-- holds the period.
CREATE OR REPLACE VIEW public.on_demand_payments_due
WITH (security_invoker = true)
AS
SELECT p.cashfree_subscription_id,
       p.user_id,
       p.payment_id,
       p.paid_at,
       p.created_at,
       p.plan_ends_at,
       m.cadence,
       m.period,
       m.amount AS mandate_amount
FROM public.subscription_payments p
JOIN public.on_demand_mandates m ON m.cashfree_subscription_id = p.cashfree_subscription_id
WHERE p.status = 'success'
  AND (p.created_at > now() - interval '4 days'
       OR p.plan_ends_at BETWEEN now() - interval '4 days' AND now() + interval '2 days');

COMMENT ON VIEW public.on_demand_payments_due IS
  'Successful payments on on-demand mandates whose next notice may be due. Read by on-demand-debits only.';

REVOKE ALL ON public.on_demand_payments_due FROM anon, authenticated;
GRANT SELECT ON public.on_demand_payments_due TO service_role;

-- One index per side of the view's OR, so the every-minute read stays small as the table grows.
CREATE INDEX IF NOT EXISTS subscription_payments_plan_ends_at_idx
  ON public.subscription_payments (plan_ends_at)
  WHERE status = 'success';
CREATE INDEX IF NOT EXISTS subscription_payments_success_created_at_idx
  ON public.subscription_payments (created_at)
  WHERE status = 'success';

-- ---------------------------------------------------------------------------
-- on_demand_declined_debits: what the retry planner reads every minute
-- ---------------------------------------------------------------------------

-- Each regular on-demand mandate whose latest debit was declined by the bank in the last 35 days,
-- with its period (which ladder applies), the cycle's own price (full_amount) and when the cycle's
-- first debit was taken (first_executed_at: a week's retries stay inside the week).
CREATE OR REPLACE VIEW public.on_demand_declined_debits
WITH (security_invoker = true) AS
SELECT
  d.user_id,
  d.cashfree_subscription_id,
  m.period,
  d.cycle,
  d.attempt,
  d.retry_step,
  d.payment_id,
  d.amount,
  coalesce(first_debit.amount, m.amount) AS full_amount,
  d.error,
  d.executed_at,
  first_debit.executed_at AS first_executed_at,
  d.updated_at
FROM (
  SELECT DISTINCT ON (cashfree_subscription_id) *
  FROM public.mandate_debits
  ORDER BY cashfree_subscription_id, id DESC
) d
JOIN public.on_demand_mandates m
  ON m.cashfree_subscription_id = d.cashfree_subscription_id AND m.cadence = 'regular'
LEFT JOIN public.mandate_debits first_debit
  ON first_debit.cashfree_subscription_id = d.cashfree_subscription_id
 AND first_debit.cycle = d.cycle
 AND first_debit.attempt = 0
WHERE d.status = 'failed'
  AND d.result_reason = 'debit_failed'
  AND d.updated_at > now() - interval '35 days';

COMMENT ON VIEW public.on_demand_declined_debits IS
  'Regular on-demand mandates whose latest debit the bank declined in the last 35 days. Read by on-demand-debits only (the retry ladder).';

REVOKE ALL ON public.on_demand_declined_debits FROM anon, authenticated;
GRANT SELECT ON public.on_demand_declined_debits TO service_role;

-- ---------------------------------------------------------------------------
-- webview_sources.plan_period: one ad source's new users on a week (or a month)
-- ---------------------------------------------------------------------------

ALTER TABLE public.webview_sources
  ADD COLUMN IF NOT EXISTS plan_period text;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.webview_sources'::regclass AND conname = 'webview_sources_plan_period_check'
  ) THEN
    ALTER TABLE public.webview_sources
      ADD CONSTRAINT webview_sources_plan_period_check
      CHECK (plan_period IS NULL OR plan_period = ANY (ARRAY['month'::text, 'week'::text]));
  END IF;
END $$;

COMMENT ON COLUMN public.webview_sources.plan_period IS
  'month or week: the plan this source''s NEW users (created after app_config.new_plan_users_since) are offered. NULL inherits app_config.plan_period. Read by my_plan and create-cashfree-subscription.';

-- ---------------------------------------------------------------------------
-- Settings. Public rows are ones the app reads; the rest are for the edge functions only.
-- ---------------------------------------------------------------------------

INSERT INTO public.app_config (key, value, is_public) VALUES
  -- The cut-off: accounts created at or after it can get the on-demand plan. Blank: nobody.
  ('new_plan_users_since', '', false),
  -- How many in 100 of those accounts do (0 to 100); the rest keep today's PERIODIC month. Blank or
  -- unreadable: nobody. An account's bucket comes from its id, so its plan does not flip.
  ('new_plan_percent', '0', false),
  -- The one plan the paywall shows new users: month or week.
  ('plan_period', 'month', true),
  -- Blank: an on-demand month costs cashfree_recurring_amount, with its per-source override, so
  -- it matches today's price until the owner sets a monthly price of its own.
  ('monthly_amount', '', true),
  ('weekly_amount', '499', true),
  -- What UPI apps show for an on-demand mandate.
  ('plan_name_month', 'Ghar AI Monthly', true),
  ('plan_name_week', 'Ghar AI Weekly', true),
  -- The retry ladder (D-4). Off; blank amounts or gaps also mean off for that period.
  ('debit_retry_enabled', 'false', false),
  ('debit_retry_amounts_month', '', false),   -- e.g. '299,299,199,99,11,1' (at most 10, each >= 1)
  ('debit_retry_gap_hours_month', '', false), -- e.g. '72' (24 to 168)
  ('debit_retry_amounts_week', '', false),    -- e.g. '499,299,99,11,1'
  ('debit_retry_gap_hours_week', '', false),  -- e.g. '24'
  -- Phones on the daily test cycle, whatever the cut-off: comma-separated, last 10 digits compared.
  ('on_demand_test_phones', '', false),
  -- The minute job: both blank means it sends nothing.
  ('on_demand_debits_url', '', false),
  ('debit_cron_secret', '', false)
ON CONFLICT (key) DO NOTHING;

-- ---------------------------------------------------------------------------
-- my_plan: what the app shows on the paywall. Keep in step with
-- supabase/functions/_shared/plan_scheme.ts (resolveUserPlan), rule for rule.
-- ---------------------------------------------------------------------------

-- A money row as a number: digits with an optional decimal part, rounded to paise (as
-- numeric(10,2) stores it and parseAmount rounds), above zero; else NULL.
CREATE OR REPLACE FUNCTION public.plan_amount_or_null(p_value text)
RETURNS numeric
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $$
  SELECT CASE
    WHEN trim(coalesce(p_value, '')) ~ '^[0-9]+(\.[0-9]+)?$' THEN
      CASE WHEN round(trim(p_value)::numeric, 2) > 0 THEN round(trim(p_value)::numeric, 2) END
  END;
$$;

-- new_plan_users_since as a time: an ISO date, optional time, optional zone (none = UTC); else NULL.
CREATE OR REPLACE FUNCTION public.plan_cutoff_or_null(p_value text)
RETURNS timestamptz
LANGUAGE plpgsql
STABLE
SET search_path = ''
SET "TimeZone" = 'UTC'
AS $$
DECLARE
  v text := trim(coalesce(p_value, ''));
BEGIN
  IF v !~ '^\d{4}-\d{2}-\d{2}([T ]\d{2}:\d{2}(:\d{2}(\.\d{1,6})?)?)?(Z|[+-]\d{2}(:?\d{2})?)?$' THEN
    RETURN NULL;
  END IF;
  RETURN v::timestamptz;
EXCEPTION WHEN others THEN
  RETURN NULL;
END;
$$;

-- new_plan_percent as a number: a whole number from 0 to 100; anything else is 0, so a typo never
-- puts everyone on the new plan. Twin of parsePercent.
CREATE OR REPLACE FUNCTION public.plan_percent(p_value text)
RETURNS integer
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $$
  SELECT CASE
    WHEN trim(coalesce(p_value, '')) ~ '^[0-9]{1,3}$' THEN
      CASE WHEN trim(p_value)::integer <= 100 THEN trim(p_value)::integer ELSE 0 END
    ELSE 0
  END;
$$;

-- An account's bucket, 0 to 99, from the last 8 hex digits of its id. Twin of planBucket.
CREATE OR REPLACE FUNCTION public.plan_bucket(p_user uuid)
RETURNS integer
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $$
  SELECT (('x' || right(p_user::text, 8))::bit(32)::bigint % 100)::integer;
$$;

CREATE OR REPLACE FUNCTION public.my_plan(p_install_source text DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_source text := lower(trim(coalesce(p_install_source, '')));
  v_created timestamptz;
  v_phone text;
  v_digits text;
  v_cutoff timestamptz;
  v_is_new boolean := false;
  v_src_trial text;
  v_src_recurring text;
  v_src_period text;
  v_trial numeric;
  v_legacy numeric;
  v_weekly numeric;
  v_monthly numeric;
  v_wanted text;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'not signed in' USING ERRCODE = '28000';
  END IF;

  -- The account: the profile's sign-up time and phone, else the auth account's.
  SELECT p.created_at, p.phone INTO v_created, v_phone FROM profiles p WHERE p.id = v_uid;
  IF v_created IS NULL OR v_phone IS NULL THEN
    SELECT coalesce(v_created, u.created_at), coalesce(v_phone, u.phone)
      INTO v_created, v_phone
      FROM auth.users u WHERE u.id = v_uid;
  END IF;

  -- The install source's overrides, as applySourcePricing and loadSourcePeriod read them.
  IF v_source <> '' AND v_source <> 'unknown' THEN
    SELECT nullif(trim(s.cashfree_trial_amount), ''),
           nullif(trim(s.cashfree_recurring_amount), ''),
           nullif(trim(s.plan_period), '')
      INTO v_src_trial, v_src_recurring, v_src_period
      FROM webview_sources s
     WHERE s.source = v_source AND s.is_active
     LIMIT 1;
  END IF;

  v_trial := coalesce(
    plan_amount_or_null(coalesce(v_src_trial, (SELECT value FROM app_config WHERE key = 'cashfree_trial_amount'))),
    3);
  v_legacy := coalesce(
    plan_amount_or_null(coalesce(v_src_recurring, (SELECT value FROM app_config WHERE key = 'cashfree_recurring_amount'))),
    299);

  -- New: a test phone, or an account made at or after the cut-off, in the share that gets the plan.
  v_digits := regexp_replace(coalesce(v_phone, ''), '\D', '', 'g');
  IF length(v_digits) >= 10 AND EXISTS (
    SELECT 1
      FROM regexp_split_to_table(coalesce((SELECT value FROM app_config WHERE key = 'on_demand_test_phones'), ''), ',') AS t(part)
     WHERE length(regexp_replace(t.part, '\D', '', 'g')) >= 10
       AND right(regexp_replace(t.part, '\D', '', 'g'), 10) = right(v_digits, 10)
  ) THEN
    v_is_new := true;
  ELSE
    v_cutoff := plan_cutoff_or_null((SELECT value FROM app_config WHERE key = 'new_plan_users_since'));
    v_is_new := v_cutoff IS NOT NULL AND v_created IS NOT NULL AND v_created >= v_cutoff
      AND plan_bucket(v_uid) < plan_percent((SELECT value FROM app_config WHERE key = 'new_plan_percent'));
  END IF;

  IF NOT v_is_new THEN
    RETURN jsonb_build_object('scheme', 'legacy', 'period', 'month',
                              'trial_amount', v_trial, 'recurring_amount', v_legacy);
  END IF;

  v_wanted := CASE
    WHEN lower(coalesce(v_src_period, '')) IN ('month', 'week') THEN lower(v_src_period)
    WHEN lower(trim(coalesce((SELECT value FROM app_config WHERE key = 'plan_period'), ''))) IN ('month', 'week')
      THEN lower(trim((SELECT value FROM app_config WHERE key = 'plan_period')))
    ELSE 'month'
  END;
  v_weekly := plan_amount_or_null((SELECT value FROM app_config WHERE key = 'weekly_amount'));
  -- A week with no usable weekly_amount is offered as a month: never an unpriced week.
  IF v_wanted = 'week' AND v_weekly IS NOT NULL THEN
    RETURN jsonb_build_object('scheme', 'on_demand', 'period', 'week',
                              'trial_amount', v_trial, 'recurring_amount', v_weekly);
  END IF;
  v_monthly := coalesce(plan_amount_or_null((SELECT value FROM app_config WHERE key = 'monthly_amount')), v_legacy);
  RETURN jsonb_build_object('scheme', 'on_demand', 'period', 'month',
                            'trial_amount', v_trial, 'recurring_amount', v_monthly);
END;
$$;

COMMENT ON FUNCTION public.my_plan(text) IS
  'The signed-in user''s plan: {scheme: legacy|on_demand, period: month|week, trial_amount, recurring_amount}. Twin of resolveUserPlan in supabase/functions/_shared/plan_scheme.ts.';

REVOKE ALL ON FUNCTION public.plan_amount_or_null(text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plan_cutoff_or_null(text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plan_percent(text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.plan_bucket(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.plan_amount_or_null(text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plan_cutoff_or_null(text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plan_percent(text) TO service_role;
GRANT EXECUTE ON FUNCTION public.plan_bucket(uuid) TO service_role;
REVOKE ALL ON FUNCTION public.my_plan(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.my_plan(text) TO authenticated, service_role;

-- ---------------------------------------------------------------------------
-- The job: every minute, POST to on-demand-debits with the secret. Blank URL or secret: nothing.
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.run_on_demand_debits()
RETURNS bigint
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
  v_url text;
  v_secret text;
  v_request_id bigint;
BEGIN
  SELECT trim(value) INTO v_url FROM public.app_config WHERE key = 'on_demand_debits_url' LIMIT 1;
  SELECT trim(value) INTO v_secret FROM public.app_config WHERE key = 'debit_cron_secret' LIMIT 1;
  IF coalesce(v_url, '') = '' OR coalesce(v_secret, '') = '' THEN
    RETURN NULL;
  END IF;

  SELECT net.http_post(
    url := v_url,
    body := '{}'::jsonb,
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-cron-secret', v_secret),
    timeout_milliseconds := 55000
  ) INTO v_request_id;
  RETURN v_request_id;
END;
$$;

REVOKE ALL ON FUNCTION public.run_on_demand_debits() FROM PUBLIC, anon, authenticated;

-- Every minute: the notice is due five minutes after a payment, so a minute late at most.
-- Scheduling the same name again replaces the job, so a re-run does not add a second one.
SELECT cron.schedule('ghar-ai-on-demand-debits', '* * * * *', $$SELECT public.run_on_demand_debits()$$);
