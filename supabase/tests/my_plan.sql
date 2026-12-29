-- Checks for migration 20261216120000_on_demand_weekly: public.my_plan gives the same answers as
-- resolveUserPlan (supabase/functions/_shared/plan_scheme.test.ts, case for case), the grants and
-- RLS are as designed, and the job sends nothing while its rows are blank.
-- Wrapped in a rollback: it leaves nothing behind, live rows included.
--   supabase db query --linked -f supabase/tests/my_plan.sql
-- Silent on success; raises an exception naming the first rule that does not hold.
begin;

create function pg_temp.cfg(p_key text, p_value text) returns void language sql as $$
  insert into public.app_config (key, value, is_public) values (p_key, p_value, false)
  on conflict (key) do update set value = excluded.value;
$$;

create function pg_temp.base() returns void language plpgsql as $$
begin
  perform pg_temp.cfg('cashfree_trial_amount', '3');
  perform pg_temp.cfg('cashfree_recurring_amount', '299');
  perform pg_temp.cfg('monthly_amount', '299');
  perform pg_temp.cfg('weekly_amount', '499');
  perform pg_temp.cfg('plan_period', 'month');
  perform pg_temp.cfg('new_plan_users_since', '');
  perform pg_temp.cfg('new_plan_percent', '100');
  perform pg_temp.cfg('on_demand_test_phones', '');
  perform pg_temp.cfg('price_test_phones', '');
  perform pg_temp.cfg('price_test_amount', '');
end $$;

create function pg_temp.plan_for(p_user uuid, p_source text default null) returns jsonb language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', p_user::text, true);
  return public.my_plan(p_source);
end $$;

create function pg_temp.expect(p_name text, p_got jsonb, p_want jsonb) returns void language plpgsql as $$
begin
  if p_got is distinct from p_want then
    raise exception '%: got %, want %', p_name, p_got, p_want;
  end if;
end $$;

create function pg_temp.plan(p_scheme text, p_period text, p_trial numeric, p_recurring numeric) returns jsonb
language sql as $$
  select jsonb_build_object('scheme', p_scheme, 'period', p_period, 'trial_amount', p_trial, 'recurring_amount', p_recurring);
$$;

do $$
declare
  new_user uuid := gen_random_uuid();
  old_user uuid := gen_random_uuid();
  test_user uuid := gen_random_uuid();
  -- New accounts in buckets 19 and 20, either side of a 20 percent split. The random head keeps
  -- them clear of live rows; the last 8 hex digits decide the bucket.
  in_user uuid := (left(gen_random_uuid()::text, 28) || '00000013')::uuid;
  out_user uuid := (left(gen_random_uuid()::text, 28) || '00000014')::uuid;
  v_percent text;
  src text := 'zz_plan_test_' || floor(random() * 1e9)::text;
begin
  -- Two accounts on either side of 2026-12-20 10:00 UTC, and one with a test phone.
  insert into auth.users (id, phone, created_at) values
    (new_user, '919000000001', '2026-12-20T10:00:00Z'),
    (old_user, '919000000002', '2026-12-01T10:00:00Z'),
    (test_user, '919818599930', '2026-12-01T10:00:00Z'),
    (in_user, '919000000003', '2026-12-20T10:00:00Z'),
    (out_user, '919000000004', '2026-12-20T10:00:00Z');
  insert into public.profiles (id, phone, created_at) values
    (new_user, '919000000001', '2026-12-20T10:00:00Z'),
    (old_user, '919000000002', '2026-12-01T10:00:00Z'),
    (test_user, '919818599930', '2026-12-01T10:00:00Z'),
    (in_user, '919000000003', '2026-12-20T10:00:00Z'),
    (out_user, '919000000004', '2026-12-20T10:00:00Z')
  on conflict (id) do update set phone = excluded.phone, created_at = excluded.created_at;

  -- Parsing, as parseAmount / parseCutoff.
  if public.plan_amount_or_null(' 299.50 ') <> 299.50 then raise exception 'amount 299.50'; end if;
  -- Rounded to paise, as parseAmount does and numeric(10,2) stores.
  if public.plan_amount_or_null('299.999') <> 300 or public.plan_amount_or_null('12.345') <> 12.35 then
    raise exception 'amounts are not rounded to paise';
  end if;
  if public.plan_amount_or_null('0.004') is not null then raise exception 'amount rounding to 0 accepted'; end if;
  if public.plan_amount_or_null('0') is not null or public.plan_amount_or_null('-5') is not null
     or public.plan_amount_or_null('1e3') is not null or public.plan_amount_or_null('abc') is not null
     or public.plan_amount_or_null('') is not null or public.plan_amount_or_null(null) is not null then
    raise exception 'bad amounts must be null';
  end if;
  if public.plan_cutoff_or_null('2026-12-20') <> '2026-12-20T00:00:00Z'::timestamptz then raise exception 'cutoff date'; end if;
  if public.plan_cutoff_or_null('2026-12-20 10:00') <> '2026-12-20T10:00:00Z'::timestamptz then raise exception 'cutoff no zone'; end if;
  if public.plan_cutoff_or_null('2026-12-20T10:00:00+05:30') <> '2026-12-20T04:30:00Z'::timestamptz then raise exception 'cutoff +05:30'; end if;
  if public.plan_cutoff_or_null('2026-12-20T10:00:00+0530') <> '2026-12-20T04:30:00Z'::timestamptz then raise exception 'cutoff +0530'; end if;
  if public.plan_cutoff_or_null('2026-12-20T10:00:00.123Z') <> '2026-12-20T10:00:00.123Z'::timestamptz then raise exception 'cutoff ms'; end if;
  if public.plan_cutoff_or_null('') is not null or public.plan_cutoff_or_null('tomorrow') is not null
     or public.plan_cutoff_or_null('2026-13-01') is not null or public.plan_cutoff_or_null('20/12/2026') is not null then
    raise exception 'bad cut-offs must be null';
  end if;

  -- The split's parsing and buckets, as parsePercent / planBucket.
  if public.plan_percent('0') <> 0 or public.plan_percent(' 20 ') <> 20 or public.plan_percent('100') <> 100 then
    raise exception 'percent parsing';
  end if;
  foreach v_percent in array array['', '101', '999', '1000', '-5', '20%', '20.5', 'all', null] loop
    if public.plan_percent(v_percent) is distinct from 0 then
      raise exception 'bad percent % must be 0', v_percent;
    end if;
  end loop;
  if public.plan_bucket('11111111-2222-4333-8444-555500000000') <> 0
     or public.plan_bucket('11111111-2222-4333-8444-555500000013') <> 19
     or public.plan_bucket('11111111-2222-4333-8444-555500000014') <> 20
     or public.plan_bucket('11111111-2222-4333-8444-5555ffffffff') <> 95
     or public.plan_bucket('11111111-2222-4333-8444-5555deadbeef') <> 59 then
    raise exception 'buckets differ from planBucket';
  end if;

  -- A blank cut-off keeps everyone legacy at today's price.
  perform pg_temp.base();
  perform pg_temp.expect('blank cut-off', pg_temp.plan_for(new_user), pg_temp.plan('legacy', 'month', 3, 299));

  -- Before the cut-off: legacy, even with plan_period week and a weekly source.
  perform pg_temp.cfg('new_plan_users_since', '2026-12-15T00:00:00Z');
  perform pg_temp.cfg('plan_period', 'week');
  insert into public.webview_sources (source, is_active, plan_period) values (src, true, 'week');
  perform pg_temp.expect('old account', pg_temp.plan_for(old_user, src), pg_temp.plan('legacy', 'month', 3, 299));

  -- At or after the cut-off: on-demand at the period's price.
  perform pg_temp.base();
  perform pg_temp.cfg('new_plan_users_since', '2026-12-20T10:00:00Z');
  perform pg_temp.expect('new monthly', pg_temp.plan_for(new_user), pg_temp.plan('on_demand', 'month', 3, 299));
  perform pg_temp.cfg('plan_period', 'week');
  perform pg_temp.expect('new weekly', pg_temp.plan_for(new_user), pg_temp.plan('on_demand', 'week', 3, 499));

  -- Legacy uses cashfree_recurring_amount, with the source's override.
  perform pg_temp.base();
  perform pg_temp.cfg('cashfree_recurring_amount', '199');
  perform pg_temp.cfg('monthly_amount', '399');
  perform pg_temp.expect('legacy price', pg_temp.plan_for(new_user), pg_temp.plan('legacy', 'month', 3, 199));
  update public.webview_sources set cashfree_recurring_amount = '149', cashfree_trial_amount = '5' where source = src;
  perform pg_temp.expect('legacy source price', pg_temp.plan_for(new_user, upper(src) || ' '), pg_temp.plan('legacy', 'month', 5, 149));
  update public.webview_sources set cashfree_recurring_amount = null, cashfree_trial_amount = null where source = src;

  -- monthly_amount blank (the seeded value): an on-demand month costs cashfree_recurring_amount,
  -- with the source's override.
  perform pg_temp.base();
  perform pg_temp.cfg('new_plan_users_since', '2026-12-01');
  perform pg_temp.cfg('monthly_amount', '');
  perform pg_temp.cfg('plan_period', 'month');
  update public.webview_sources set plan_period = null, cashfree_recurring_amount = '149' where source = src;
  perform pg_temp.expect('blank monthly_amount', pg_temp.plan_for(new_user, src), pg_temp.plan('on_demand', 'month', 3, 149));
  perform pg_temp.expect('blank monthly_amount, no source', pg_temp.plan_for(new_user), pg_temp.plan('on_demand', 'month', 3, 299));
  update public.webview_sources set plan_period = 'week', cashfree_recurring_amount = null where source = src;

  -- A source's plan_period wins over the global one; a junk source value does not.
  perform pg_temp.base();
  perform pg_temp.cfg('new_plan_users_since', '2026-12-01');
  perform pg_temp.expect('source week', pg_temp.plan_for(new_user, src), pg_temp.plan('on_demand', 'week', 3, 499));
  perform pg_temp.cfg('plan_period', 'week');
  update public.webview_sources set plan_period = 'month' where source = src;
  perform pg_temp.expect('source month', pg_temp.plan_for(new_user, src), pg_temp.plan('on_demand', 'month', 3, 299));
  update public.webview_sources set is_active = false where source = src;
  perform pg_temp.expect('inactive source', pg_temp.plan_for(new_user, src), pg_temp.plan('on_demand', 'week', 3, 499));
  perform pg_temp.expect('unknown source', pg_temp.plan_for(new_user, 'unknown'), pg_temp.plan('on_demand', 'week', 3, 499));

  -- A week with no usable weekly_amount is a month; a month without monthly_amount is the legacy price.
  perform pg_temp.base();
  perform pg_temp.cfg('new_plan_users_since', '2026-12-01');
  perform pg_temp.cfg('plan_period', 'week');
  perform pg_temp.cfg('weekly_amount', '');
  perform pg_temp.expect('unpriced week', pg_temp.plan_for(new_user), pg_temp.plan('on_demand', 'month', 3, 299));
  perform pg_temp.base();
  perform pg_temp.cfg('new_plan_users_since', '2026-12-01');
  perform pg_temp.cfg('monthly_amount', 'x');
  perform pg_temp.cfg('cashfree_recurring_amount', '249');
  perform pg_temp.expect('no monthly_amount', pg_temp.plan_for(new_user), pg_temp.plan('on_demand', 'month', 3, 249));
  perform pg_temp.base();
  perform pg_temp.cfg('new_plan_users_since', '2026-12-01');
  perform pg_temp.cfg('plan_period', 'daily');
  perform pg_temp.expect('bad plan_period', pg_temp.plan_for(new_user), pg_temp.plan('on_demand', 'month', 3, 299));

  -- A test phone is on-demand whatever its age; another phone is not.
  perform pg_temp.base();
  perform pg_temp.cfg('on_demand_test_phones', '9818599939, +91 98185 99930');
  perform pg_temp.expect('test phone', pg_temp.plan_for(test_user), pg_temp.plan('on_demand', 'month', 3, 299));
  perform pg_temp.expect('not a test phone', pg_temp.plan_for(old_user), pg_temp.plan('legacy', 'month', 3, 299));

  -- The split: only accounts in buckets below new_plan_percent get the new plan.
  perform pg_temp.base();
  perform pg_temp.cfg('new_plan_users_since', '2026-12-15');
  perform pg_temp.cfg('plan_period', 'week');
  perform pg_temp.cfg('new_plan_percent', '20');
  perform pg_temp.expect('split: bucket 19', pg_temp.plan_for(in_user), pg_temp.plan('on_demand', 'week', 3, 499));
  perform pg_temp.expect('split: bucket 20', pg_temp.plan_for(out_user), pg_temp.plan('legacy', 'month', 3, 299));
  perform pg_temp.cfg('new_plan_percent', '100');
  perform pg_temp.expect('100 percent', pg_temp.plan_for(out_user), pg_temp.plan('on_demand', 'week', 3, 499));
  perform pg_temp.expect('100 percent, old account', pg_temp.plan_for(old_user), pg_temp.plan('legacy', 'month', 3, 299));
  foreach v_percent in array array['0', '', '20%'] loop
    perform pg_temp.cfg('new_plan_percent', v_percent);
    perform pg_temp.expect('percent "' || v_percent || '"', pg_temp.plan_for(in_user), pg_temp.plan('legacy', 'month', 3, 299));
  end loop;
  delete from public.app_config where key = 'new_plan_percent';
  perform pg_temp.expect('no percent row', pg_temp.plan_for(in_user), pg_temp.plan('legacy', 'month', 3, 299));
  perform pg_temp.cfg('new_plan_percent', '0');
  perform pg_temp.cfg('on_demand_test_phones', '9818599930');
  perform pg_temp.expect('test phone at 0 percent', pg_temp.plan_for(test_user), pg_temp.plan('on_demand', 'week', 3, 499));

  -- Unusable trial and price rows fall back to 3 and 299.
  perform pg_temp.base();
  perform pg_temp.cfg('cashfree_trial_amount', '');
  perform pg_temp.cfg('cashfree_recurring_amount', '0');
  perform pg_temp.expect('fallbacks', pg_temp.plan_for(old_user), pg_temp.plan('legacy', 'month', 3, 299));

  -- No user: refused.
  perform set_config('request.jwt.claims', '', true);
  perform set_config('request.jwt.claim.sub', '', true);
  begin
    perform public.my_plan(null);
    raise exception 'my_plan answered without a user';
  exception when sqlstate '28000' then null;
  end;

  -- my_plan runs as its owner with a fixed search path, pg_temp last.
  if not exists (select from pg_proc where oid = 'public.my_plan(text)'::regprocedure and prosecdef
                 and proconfig @> array['search_path=public, pg_temp']) then
    raise exception 'my_plan is not security definer with search_path public, pg_temp';
  end if;

  -- Grants: the app's role may call my_plan, nobody else; the helpers are not exposed.
  if has_function_privilege('anon', 'public.my_plan(text)', 'execute') then raise exception 'anon can call my_plan'; end if;
  if not has_function_privilege('authenticated', 'public.my_plan(text)', 'execute') then raise exception 'authenticated cannot call my_plan'; end if;
  if has_function_privilege('authenticated', 'public.plan_amount_or_null(text)', 'execute')
     or has_function_privilege('authenticated', 'public.plan_cutoff_or_null(text)', 'execute')
     or has_function_privilege('authenticated', 'public.plan_percent(text)', 'execute')
     or has_function_privilege('authenticated', 'public.plan_bucket(uuid)', 'execute')
     or has_function_privilege('authenticated', 'public.run_on_demand_debits()', 'execute')
     or has_function_privilege('anon', 'public.run_on_demand_debits()', 'execute') then
    raise exception 'a helper or the job is callable by the app';
  end if;

  -- Tables: RLS on, nothing for the app's roles.
  if not (select relrowsecurity from pg_class where oid = 'public.on_demand_mandates'::regclass)
     or not (select relrowsecurity from pg_class where oid = 'public.mandate_debits'::regclass) then
    raise exception 'RLS is off';
  end if;
  if has_table_privilege('authenticated', 'public.on_demand_mandates', 'select')
     or has_table_privilege('authenticated', 'public.mandate_debits', 'insert')
     or has_table_privilege('anon', 'public.on_demand_payments_due', 'select')
     or has_table_privilege('authenticated', 'public.on_demand_declined_debits', 'select') then
    raise exception 'an on-demand table or view is open to the app';
  end if;

  -- Settings: every new row present; the private ones private.
  if (select count(*) from public.app_config where key in (
        'new_plan_users_since', 'plan_period', 'monthly_amount', 'weekly_amount', 'plan_name_month', 'plan_name_week',
        'debit_retry_enabled', 'debit_retry_amounts_month', 'debit_retry_gap_hours_month', 'debit_retry_amounts_week',
        'debit_retry_gap_hours_week', 'on_demand_test_phones', 'on_demand_debits_url', 'debit_cron_secret',
        'new_plan_percent')) <> 15 then
    raise exception 'a settings row is missing';
  end if;
  if exists (select from public.app_config
             where key in ('new_plan_users_since', 'new_plan_percent', 'debit_retry_enabled', 'debit_retry_amounts_month',
                           'debit_retry_gap_hours_month', 'debit_retry_amounts_week', 'debit_retry_gap_hours_week',
                           'on_demand_test_phones', 'on_demand_debits_url', 'debit_cron_secret')
               and is_public) then
    raise exception 'a private on-demand setting is public';
  end if;

  -- The test price (20261229181000): that phone only, on the new plan only.
  perform pg_temp.base();
  perform pg_temp.cfg('on_demand_test_phones', '9818599930, 9000000002');
  perform pg_temp.cfg('price_test_phones', '9818599930');
  perform pg_temp.cfg('price_test_amount', '2');
  perform pg_temp.expect('test price, month', pg_temp.plan_for(test_user), pg_temp.plan('on_demand', 'month', 3, 2));
  perform pg_temp.cfg('plan_period', 'week');
  perform pg_temp.expect('test price, week', pg_temp.plan_for(test_user), pg_temp.plan('on_demand', 'week', 3, 2));
  perform pg_temp.expect('another test phone', pg_temp.plan_for(old_user), pg_temp.plan('on_demand', 'week', 3, 499));
  perform pg_temp.cfg('price_test_amount', 'free');
  perform pg_temp.expect('bad test price', pg_temp.plan_for(test_user), pg_temp.plan('on_demand', 'week', 3, 499));
  perform pg_temp.cfg('price_test_amount', '2');
  perform pg_temp.cfg('on_demand_test_phones', '');
  perform pg_temp.expect('test price on today''s plan', pg_temp.plan_for(test_user), pg_temp.plan('legacy', 'month', 3, 299));
  if exists (select 1 from public.app_config where key in ('price_test_phones', 'price_test_amount') and is_public) then
    raise exception 'a test price setting is public';
  end if;

  -- A mandate keeps a known cadence and period only.
  begin
    insert into public.on_demand_mandates (cashfree_subscription_id, user_id, cadence, period, amount, trial_amount)
    values ('ev_test_' || src, new_user, 'regular', 'year', 499, 3);
    raise exception 'unknown period accepted';
  exception when check_violation then null;
  end;
  begin
    update public.webview_sources set plan_period = 'year' where source = src;
    raise exception 'webview_sources accepted plan_period year';
  exception when check_violation then null;
  end;

  -- The job: blank URL or secret sends nothing; scheduled once, every minute.
  perform pg_temp.cfg('on_demand_debits_url', '');
  perform pg_temp.cfg('debit_cron_secret', '');
  if public.run_on_demand_debits() is not null then raise exception 'job ran without a URL and secret'; end if;
  perform pg_temp.cfg('on_demand_debits_url', 'https://example.invalid/functions/v1/on-demand-debits');
  if public.run_on_demand_debits() is not null then raise exception 'job ran without a secret'; end if;
  if (select count(*) from cron.job where jobname = 'ghar-ai-on-demand-debits' and schedule = '* * * * *') <> 1 then
    raise exception 'job not scheduled exactly once, every minute';
  end if;
end $$;

rollback;
