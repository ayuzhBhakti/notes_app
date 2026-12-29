-- Checks for migrations 20261229180000_phonepe_gateway and 20261229182000 (the backfill): the
-- registry and its triggers, the PhonePe checks, the saved webhook events, the late-payment rule,
-- the rollout numbers, and that everything is off and private as seeded.
-- Wrapped in a rollback: it leaves nothing behind, live rows included.
--   supabase db query --linked -f supabase/tests/phonepe_gateway.sql
-- Silent on success; raises an exception naming the first rule that does not hold.
begin;

create function pg_temp.cfg(p_key text, p_value text) returns void language sql as $$
  insert into public.app_config (key, value, is_public) values (p_key, p_value, false)
  on conflict (key) do update set value = excluded.value;
$$;

create function pg_temp.same(p_name text, p_got anyelement, p_want anyelement) returns void language plpgsql as $$
begin
  if p_got is distinct from p_want then
    raise exception '%: got %, want %', p_name, p_got, p_want;
  end if;
end $$;

-- An epoch-ms mandate id made [p_ago] ago.
create function pg_temp.mid(p_prefix text, p_ago interval) returns text language sql as $$
  select p_prefix || '_' || substr(md5(random()::text), 1, 12) || '_' ||
         floor(extract(epoch from clock_timestamp() - p_ago) * 1000)::bigint::text;
$$;

create function pg_temp.state_of(p_id text) returns text language sql as $$
  select state from public.subscription_mandates where subscription_id = p_id;
$$;

do $$
declare
  u uuid := gen_random_uuid();
  pp text := pg_temp.mid('pp', interval '10 minutes');
  ev text := pg_temp.mid('ev', interval '10 minutes');
  pp2 text := pg_temp.mid('pp', interval '2 minutes');
  v_n bigint;
  v_got record;
  v_role text;
begin
  insert into auth.users (id, phone, created_at) values (u, '919000000011', now());
  insert into public.profiles (id, phone, created_at) values (u, '919000000011', now())
  on conflict (id) do update set phone = excluded.phone, created_at = excluded.created_at;

  -- ---- Private ---------------------------------------------------------------------------------
  if exists (select 1 from public.app_config where is_public
             and (key like 'phonepe\_%' or key in ('new_scheme_users_since', 'on_demand_rows_per_run', 'on_demand_concurrency'))) then
    raise exception 'a private PhonePe setting is public';
  end if;
  perform pg_temp.same('the app can read its switch',
    (select is_public from public.app_config where key = 'gateway_checkout_enabled'), true);
  foreach v_role in array array['anon', 'authenticated'] loop
    if has_table_privilege(v_role, 'public.subscription_mandates', 'select')
       or has_table_privilege(v_role, 'public.subscription_status_events', 'select')
       or has_table_privilege(v_role, 'public.phonepe_webhook_events', 'select')
       or has_table_privilege(v_role, 'public.subscription_mandates', 'insert')
       or has_function_privilege(v_role, 'public.claim_mandate_check(text, integer)', 'execute')
       or has_function_privilege(v_role, 'public.phonepe_setups_to_check(integer)', 'execute')
       or has_function_privilege(v_role, 'public.claim_phonepe_webhook_events(integer, integer)', 'execute')
       or has_function_privilege(v_role, 'public.abandon_phonepe_webhook_events()', 'execute')
       or has_function_privilege(v_role, 'public.gateway_rollout_metrics(integer)', 'execute')
       or has_function_privilege(v_role, 'public.subscription_mandates_backfill(timestamptz)', 'execute')
       or has_function_privilege(v_role, 'public.run_phonepe_sync()', 'execute')
       or has_function_privilege(v_role, 'public.run_phonepe_webhook_retry()', 'execute') then
      raise exception '% can reach the PhonePe tables or functions', v_role;
    end if;
  end loop;

  -- ---- The registry follows the tables the functions already write -------------------------------
  insert into public.on_demand_mandates (cashfree_subscription_id, user_id, cadence, period, amount, trial_amount)
  values (pp, u, 'regular', 'week', 499, 1), (ev, u, 'regular', 'week', 499, 1);
  select gateway, user_id, state into v_got from public.subscription_mandates where subscription_id = pp;
  perform pg_temp.same('a pp_ mandate is PhonePe''s', v_got.gateway, 'phonepe'::text);
  perform pg_temp.same('its owner', v_got.user_id, u);
  perform pg_temp.same('its state', v_got.state, 'created'::text);
  perform pg_temp.same('an ev_ mandate is Cashfree''s',
    (select gateway from public.subscription_mandates where subscription_id = ev), 'cashfree'::text);
  if (select abs(extract(epoch from created_at - (now() - interval '10 minutes'))) from public.subscription_mandates
      where subscription_id = pp) > 60 then
    raise exception 'created_at is not the time in the id';
  end if;

  -- A declined setup, then a paid one: authorised. A cancel is never reopened by a later payment.
  update public.subscription_mandates set state = 'failed' where subscription_id = pp;
  insert into public.subscription_payments (user_id, payment_id, cashfree_subscription_id, amount, plan_type, status)
  values (u, pp || ':setup_failed', pp, 1, 'trial', 'failed');
  perform pg_temp.same('a failed payment authorises nothing', pg_temp.state_of(pp), 'failed'::text);
  insert into public.subscription_payments (user_id, payment_id, cashfree_subscription_id, amount, plan_type, status, paid_at)
  values (u, pp || ':trial', pp, 1, 'trial', 'success', now());
  perform pg_temp.same('a paid trial authorises', pg_temp.state_of(pp), 'authorised'::text);
  insert into public.subscription_status_events (user_id, cashfree_subscription_id, cashfree_status)
  values (u, pp, 'CUSTOMER_PAUSED');
  perform pg_temp.same('paused', pg_temp.state_of(pp), 'paused'::text);
  insert into public.subscription_status_events (user_id, cashfree_subscription_id, cashfree_status)
  values (u, pp, 'ACTIVE');
  perform pg_temp.same('active again', pg_temp.state_of(pp), 'authorised'::text);
  insert into public.subscription_status_events (user_id, cashfree_subscription_id, cashfree_status)
  values (u, pp, 'CUSTOMER_CANCELLED');
  perform pg_temp.same('cancelled', pg_temp.state_of(pp), 'cancelled'::text);
  insert into public.subscription_payments (user_id, payment_id, cashfree_subscription_id, amount, plan_type, status, paid_at)
  values (u, pp || '_d1', pp, 499, 'monthly', 'success', now());
  perform pg_temp.same('a late payment does not reopen it', pg_temp.state_of(pp), 'cancelled'::text);

  -- ---- The late payment keeps the cancel, and the days it bought ----------------------------------
  update public.profiles set cashfree_subscription_id = pp, subscription_status = 'cancelled',
         subscription_ends_at = now() + interval '1 hour' where id = u;
  update public.profiles set subscription_status = 'active', subscription_ends_at = now() + interval '7 days' where id = u;
  select subscription_status::text as status, subscription_ends_at as ends into v_got from public.profiles where id = u;
  perform pg_temp.same('still cancelled', v_got.status, 'cancelled'::text);
  perform pg_temp.same('with the paid days', v_got.ends, now() + interval '7 days');
  -- A new mandate, and a mandate with no status event (every Cashfree one), are untouched.
  update public.profiles set cashfree_subscription_id = ev, subscription_status = 'trial',
         subscription_ends_at = now() + interval '1 day' where id = u;
  perform pg_temp.same('another mandate starts normally',
    (select subscription_status::text from public.profiles where id = u), 'trial'::text);
  update public.profiles set subscription_status = 'active' where id = u;
  perform pg_temp.same('Cashfree as before',
    (select subscription_status::text from public.profiles where id = u), 'active'::text);

  -- ---- One caller asks the gateway per interval ---------------------------------------------------
  perform pg_temp.same('first claim', public.claim_mandate_check(ev, 10), true);
  perform pg_temp.same('second claim', public.claim_mandate_check(ev, 10), false);
  update public.subscription_mandates set last_checked_at = now() - interval '11 seconds' where subscription_id = ev;
  perform pg_temp.same('after the interval', public.claim_mandate_check(ev, 10), true);
  perform pg_temp.same('an unregistered mandate is never throttled', public.claim_mandate_check('pp_none_1764567890123', 10), true);

  -- ---- The sweep ----------------------------------------------------------------------------------
  delete from public.subscription_mandates where gateway = 'phonepe' and state = 'created';
  insert into public.subscription_mandates (subscription_id, gateway, user_id, created_at) values
    (pp2 || 'a', 'phonepe', u, now() - interval '2 minutes'),
    (pp2 || 'b', 'phonepe', u, now() - interval '10 minutes'),
    (pp2 || 'c', 'phonepe', u, now() - interval '40 minutes'),
    (pp2 || 'd', 'cashfree', u, now() - interval '10 minutes');
  perform pg_temp.same('only setups 5 to 35 minutes old, PhonePe''s, still open',
    (select string_agg(right(subscription_id, 1), ',') from public.phonepe_setups_to_check(50)), 'b'::text);
  perform pg_temp.same('with the user''s phone',
    (select phone from public.phonepe_setups_to_check(50)), '919000000011'::text);

  perform pg_temp.cfg('debit_cron_secret', '');
  perform pg_temp.cfg('phonepe_sync_function_url', '');
  perform pg_temp.same('no URL: nothing sent', public.run_phonepe_sync(), null::bigint);
  perform pg_temp.cfg('phonepe_sync_function_url', 'https://example.invalid/sync');
  perform pg_temp.same('no secret: nothing sent', public.run_phonepe_sync(), null::bigint);
  perform pg_temp.cfg('debit_cron_secret', 'test-only');
  v_n := public.run_phonepe_sync();
  select url, headers into v_got from net.http_request_queue where id = v_n;
  perform pg_temp.same('sent to the sweep', v_got.url, 'https://example.invalid/sync'::text);
  perform pg_temp.same('with the jobs'' secret', v_got.headers ->> 'x-cron-secret', 'test-only'::text);
  perform public.claim_mandate_check(pp2 || 'b', 10);
  perform pg_temp.same('just asked: not again for ten minutes', public.run_phonepe_sync(), null::bigint);

  -- ---- Webhook events -------------------------------------------------------------------------------
  update public.phonepe_webhook_events set next_attempt_at = now() + interval '1 day' where processed_at is null;
  insert into public.phonepe_webhook_events (body_sha256, event, route, merchant_subscription_id, next_attempt_at)
  values ('due', 'subscription.cancelled', 'state', pp, now() - interval '1 minute'),
         ('later', 'subscription.cancelled', 'state', pp, now() + interval '5 minutes');
  begin
    insert into public.phonepe_webhook_events (body_sha256, event, route) values ('due', 'subscription.cancelled', 'state');
    raise exception 'the same waiting event was saved twice';
  exception when unique_violation then null;
  end;
  perform pg_temp.cfg('phonepe_webhook_retry_url', '');
  perform pg_temp.same('retry with no URL: nothing sent', public.run_phonepe_webhook_retry(), null::bigint);
  perform pg_temp.cfg('phonepe_webhook_retry_url', 'https://example.invalid/retry');
  if public.run_phonepe_webhook_retry() is null then raise exception 'a due event did not start the retry'; end if;
  select count(*) as n, max(attempts) as tries into v_got from public.claim_phonepe_webhook_events(25, 300);
  perform pg_temp.same('one due event claimed', v_got.n, 1::bigint);
  perform pg_temp.same('its try counted', v_got.tries, 1);
  perform pg_temp.same('not claimed twice', (select count(*) from public.claim_phonepe_webhook_events(25, 300)), 0::bigint);
  perform pg_temp.same('nothing due: no call', public.run_phonepe_webhook_retry(), null::bigint);
  update public.phonepe_webhook_events set attempts = 80 where body_sha256 = 'due';
  perform pg_temp.same('out of tries: abandoned, and named',
    (select count(*) from public.abandon_phonepe_webhook_events()), 1::bigint);
  perform pg_temp.same('recorded as abandoned',
    (select outcome from public.phonepe_webhook_events where body_sha256 = 'due'), 'abandoned'::text);
  -- Once done, the same body is a new event (pause, unpause, pause).
  insert into public.phonepe_webhook_events (body_sha256, event, route) values ('due', 'subscription.cancelled', 'state');

  -- ---- The rollout numbers --------------------------------------------------------------------------
  delete from public.subscription_mandates where opened_via is not null;
  perform pg_temp.cfg('new_scheme_users_since', to_char(now() - interval '1 day', 'YYYY-MM-DD'));
  update public.subscription_mandates set opened_via = 'create-subscription' where subscription_id = pp;
  select * into v_got from public.gateway_rollout_metrics(14);
  perform pg_temp.same('gateway', v_got.gateway, 'phonepe'::text);
  perform pg_temp.same('account', v_got.account, 'new'::text);
  perform pg_temp.same('period', v_got.period, 'week'::text);
  perform pg_temp.same('checkouts', v_got.checkouts, 1::bigint);
  perform pg_temp.same('trials', v_got.trials_paid, 1::bigint);
  perform pg_temp.same('first period paid', v_got.first_period_paid, 1::bigint);
  perform pg_temp.same('cancelled', v_got.cancelled_or_paused, 1::bigint);
  update public.on_demand_mandates set cadence = 'test_daily' where cashfree_subscription_id = pp;
  perform pg_temp.same('the owner''s test mandates are left out',
    (select count(*) from public.gateway_rollout_metrics(14)), 0::bigint);

  -- ---- The backfill ----------------------------------------------------------------------------------
  delete from public.subscription_mandates where user_id = u;
  perform public.subscription_mandates_backfill(now() - interval '1 minute');
  perform pg_temp.same('an unpaid mandate', pg_temp.state_of(ev), 'created'::text);
  perform pg_temp.same('rebuilt from its payments and events', pg_temp.state_of(pp) is not null, true);
  update public.subscription_mandates set state = 'failed' where subscription_id = pp;
  perform public.subscription_mandates_backfill(now() - interval '1 minute');
  perform pg_temp.same('a second run leaves PhonePe''s rows alone', pg_temp.state_of(pp), 'failed'::text);

  -- ---- The jobs, each once -----------------------------------------------------------------------------
  if (select count(*) from cron.job where jobname = 'ghar-ai-phonepe-sync' and schedule = '*/5 * * * *') <> 1
     or (select count(*) from cron.job where jobname = 'ghar-ai-phonepe-webhook-retry' and schedule = '*/2 * * * *') <> 1 then
    raise exception 'the PhonePe jobs are not scheduled exactly once';
  end if;
end $$;

rollback;
