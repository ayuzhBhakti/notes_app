-- price_test_phones and price_test_amount, as in CashAlert (its D-61): chosen phones pay a test price,
-- so a real debit can be tried cheaply without changing weekly_amount or monthly_amount for everyone.
--
-- Only on the on-demand plan (a phone in on_demand_test_phones, or a new account on the new plan);
-- the legacy monthly plan's amount is fixed in Cashfree's dashboard and is not touched. With the two
-- rows blank, as seeded, my_plan answers exactly what it answered before.
--
-- Twin of resolveUserPlan (supabase/functions/_shared/plan_scheme.ts). Checked by
-- supabase/tests/my_plan.sql. my_plan below is the one from 20261216120000 with the test price added;
-- its grants are kept by CREATE OR REPLACE.

INSERT INTO public.app_config (key, value, is_public) VALUES
  ('price_test_phones', '', false),
  ('price_test_amount', '', false)
ON CONFLICT (key) DO NOTHING;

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
  v_test numeric;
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
  -- A phone in price_test_phones pays price_test_amount instead, on this scheme only.
  IF length(v_digits) >= 10 AND EXISTS (
    SELECT 1
      FROM regexp_split_to_table(coalesce((SELECT value FROM app_config WHERE key = 'price_test_phones'), ''), ',') AS t(part)
     WHERE length(regexp_replace(t.part, '\D', '', 'g')) >= 10
       AND right(regexp_replace(t.part, '\D', '', 'g'), 10) = right(v_digits, 10)
  ) THEN
    v_test := plan_amount_or_null((SELECT value FROM app_config WHERE key = 'price_test_amount'));
  END IF;
  -- A week with no usable weekly_amount is offered as a month: never an unpriced week.
  IF v_wanted = 'week' AND v_weekly IS NOT NULL THEN
    RETURN jsonb_build_object('scheme', 'on_demand', 'period', 'week',
                              'trial_amount', v_trial, 'recurring_amount', coalesce(v_test, v_weekly));
  END IF;
  v_monthly := coalesce(plan_amount_or_null((SELECT value FROM app_config WHERE key = 'monthly_amount')), v_legacy);
  RETURN jsonb_build_object('scheme', 'on_demand', 'period', 'month',
                            'trial_amount', v_trial, 'recurring_amount', coalesce(v_test, v_monthly));
END;
$$;

COMMENT ON FUNCTION public.my_plan(text) IS
  'The signed-in user''s plan: {scheme: legacy|on_demand, period: month|week, trial_amount, recurring_amount}. Twin of resolveUserPlan in supabase/functions/_shared/plan_scheme.ts.';
