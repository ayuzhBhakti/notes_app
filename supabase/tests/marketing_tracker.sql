-- Run after 20261221120000_marketing_tracker.sql:
--   supabase db query --linked -f supabase/tests/marketing_tracker.sql
-- Silent on success; raises an exception naming the first rule that does not hold.
-- Ported from Reelo's (Video Editor-login/supabase/tests/marketing_tracker.sql), with Ghar AI's
-- test-number list and the Meta / Google split added.
--
-- Leaves nothing behind, even under a runner that ignores begin/rollback: the whole test runs in a
-- block that ends by raising 'tracker_test_ok' and catching it, which undoes every change the block
-- made (the synthetic users dated 2031, their payments, the edited settings rows, the queued
-- request). Any other error is raised again.
begin;
do $$
declare
  u uuid[] := array[gen_random_uuid(), gen_random_uuid(), gen_random_uuid(),
                    gen_random_uuid(), gen_random_uuid(), gen_random_uuid()];
  v uuid[] := array[gen_random_uuid(), gen_random_uuid(), gen_random_uuid(),
                    gen_random_uuid(), gen_random_uuid(), gen_random_uuid()];
  -- '99' and 8 random digits; each user's number is base plus one or two digits, never a real
  -- account's, and in any case rolled back. Boundary users get base || '8' || 0..5 (12 digits):
  -- their last 10 digits can never equal the test numbers added below, which end in a single 4 or 7.
  base text := '99' || lpad(floor(random() * 1e8)::text, 8, '0');
  r jsonb;
  d jsonb;
begin
  begin
    -- Settings: present, private; the job scheduled once at 09:10 IST.
    if (select count(*) from public.app_config
        where key in ('marketing_tracker_url', 'marketing_tracker_secret') and not is_public) <> 2 then
      raise exception 'Tracker settings missing or public';
    end if;
    if (select count(*) from cron.job where jobname = 'ghar-marketing-tracker' and schedule = '40 3 * * *') <> 1 then
      raise exception 'Job not scheduled exactly once at 03:40 UTC';
    end if;

    -- Nothing is sent without both settings, over plain http, to anything but an Apps Script /exec
    -- URL, or for a range before 2026-12-15. (The script.google.com URL below is never contacted:
    -- the request it queues is undone with everything else.)
    update public.app_config set value = '' where key in ('marketing_tracker_url', 'marketing_tracker_secret');
    if public.push_marketing_tracker() is not null then raise exception 'Sent without a URL and secret'; end if;
    update public.app_config set value = 'https://script.google.com/macros/s/tracker-test/exec' where key = 'marketing_tracker_url';
    if public.push_marketing_tracker() is not null then raise exception 'Sent without a secret'; end if;
    update public.app_config set value = 'test-secret' where key = 'marketing_tracker_secret';
    update public.app_config set value = 'http://script.google.com/macros/s/tracker-test/exec' where key = 'marketing_tracker_url';
    if public.push_marketing_tracker() is not null then raise exception 'Sent the secret over http'; end if;
    update public.app_config set value = 'https://example.invalid/exec' where key = 'marketing_tracker_url';
    if public.push_marketing_tracker() is not null then raise exception 'Sent the secret to a non-Apps Script host'; end if;
    update public.app_config set value = 'https://script.google.com.example.invalid/macros/s/x/exec' where key = 'marketing_tracker_url';
    if public.push_marketing_tracker() is not null then raise exception 'Sent the secret to a look-alike host'; end if;
    update public.app_config set value = 'https://script.google.com/macros/s/tracker-test/exec?next=x' where key = 'marketing_tracker_url';
    if public.push_marketing_tracker() is not null then raise exception 'Sent to a URL with a query string'; end if;
    -- From here on a well-formed URL, so each null below has only the reason it names.
    update public.app_config set value = 'https://script.google.com/macros/s/tracker-test/exec' where key = 'marketing_tracker_url';
    if public.push_marketing_tracker(date '2026-12-01', date '2026-12-14') is not null then
      raise exception 'Sent a range from before 2026-12-15';
    end if;
    begin
      perform public.push_marketing_tracker(date '2025-01-01', date '2026-11-01');
      raise exception 'A range over 400 days was accepted';
    exception when raise_exception then
      if sqlerrm not like '%more than 400 days%' then raise; end if;
    end;

    -- Synthetic users. The sign-up trigger makes their profiles; their dates are moved to 2031.
    -- u1 Meta: trial within 24 h, paid Rs 499 the next day                -> trial of sign-up, S1, Meta
    -- u2 Google: trial two days later, first debit after the 30-day window -> trial on the 12th, no S1
    -- u3 organic: two trials, a failed debit, then Rs 299 on the 15th     -> counted once, S1 299
    -- u4 its profile's number is a test number: trial and debit paid      -> in no count
    -- u5 signs up only                                                    -> sign-up only
    -- u6 paid with a number (not its profile's) on the test list          -> in no count
    insert into auth.users (id, phone, aud, role, created_at)
    select u[i], base || i, 'authenticated', 'authenticated', now() from generate_series(1, 6) i;
    update public.app_config
       set value = value || ', +91 ' || base || '4, 91' || base || '7'
     where key = 'phone_login_test_phones';
    if not found then raise exception 'No phone_login_test_phones row'; end if;
    update public.profiles set created_at = timestamptz '2031-01-10 10:00+05:30', install_source = 'meta' where id = u[1];
    update public.profiles set created_at = timestamptz '2031-01-10 11:00+05:30', install_source = 'google_ads' where id = u[2];
    update public.profiles set created_at = timestamptz '2031-01-10 19:00+05:30', install_source = 'organic' where id = u[3];
    update public.profiles set created_at = timestamptz '2031-01-10 09:00+05:30', install_source = 'meta' where id = u[4];
    update public.profiles set created_at = timestamptz '2031-01-10 23:59+05:30' where id = u[5];
    update public.profiles set created_at = timestamptz '2031-01-10 08:00+05:30', install_source = 'meta' where id = u[6];
    if (select count(*) from public.profiles where id = any(u)) <> 6 then raise exception 'Profiles not made'; end if;

    insert into public.subscription_payments (user_id, phone, payment_id, amount, plan_type, status, paid_at, created_at) values
      (u[1], base || '1', 'mt_test_' || base || '_1t', 3, 'trial', 'success', '2031-01-10 12:00+05:30', '2031-01-10 12:00+05:30'),
      (u[1], base || '1', 'mt_test_' || base || '_1m', 499, 'monthly', 'success', '2031-01-11 12:30+05:30', '2031-01-11 12:25+05:30'),
      (u[2], base || '2', 'mt_test_' || base || '_2t', 3, 'trial', 'success', '2031-01-12 10:00+05:30', '2031-01-12 10:00+05:30'),
      (u[2], base || '2', 'mt_test_' || base || '_2m', 499, 'monthly', 'success', '2031-02-20 10:00+05:30', '2031-02-20 10:00+05:30'),
      (u[3], base || '3', 'mt_test_' || base || '_3t', 3, 'trial', 'success', '2031-01-10 20:00+05:30', '2031-01-10 20:00+05:30'),
      (u[3], base || '3', 'mt_test_' || base || '_3t2', 3, 'trial', 'success', '2031-01-11 09:00+05:30', '2031-01-11 09:00+05:30'),
      (u[3], base || '3', 'mt_test_' || base || '_3f', 499, 'monthly', 'failed', null, '2031-01-11 21:00+05:30'),
      (u[3], base || '3', 'mt_test_' || base || '_3m', 299, 'monthly', 'success', '2031-01-15 10:00+05:30', '2031-01-15 10:00+05:30'),
      (u[4], base || '4', 'mt_test_' || base || '_4t', 3, 'trial', 'success', '2031-01-10 09:30+05:30', '2031-01-10 09:30+05:30'),
      (u[4], base || '4', 'mt_test_' || base || '_4m', 499, 'monthly', 'success', '2031-01-11 10:00+05:30', '2031-01-11 10:00+05:30'),
      (u[6], '91' || base || '7', 'mt_test_' || base || '_6t', 3, 'trial', 'success', '2031-01-10 08:30+05:30', '2031-01-10 08:30+05:30'),
      (u[6], '91' || base || '7', 'mt_test_' || base || '_6m', 499, 'monthly', 'success', '2031-01-11 09:00+05:30', '2031-01-11 09:00+05:30');

    r := public.marketing_tracker_rows(date '2031-01-09', date '2031-01-13');
    if jsonb_array_length(r) <> 5 then raise exception 'Expected 5 days, got %', jsonb_array_length(r); end if;
    if r -> 0 ->> 'report_date' <> '2031-01-09' or r -> 4 ->> 'report_date' <> '2031-01-13' then
      raise exception 'Days not oldest first: %', r;
    end if;

    d := r -> 1;  -- 2031-01-10: u1, u2, u3, u5 signed up; u4 and u6 left out; trials u1 (Meta), u3
    if d <> jsonb_build_object('report_date', '2031-01-10', 'signups', 4, 'trials_of_signups', 2,
                               'trials_total', 2, 's1_d30', 2, 's1_amount', 798,
                               'meta_trials', 1, 'google_trials', 0, 'meta_subs', 1, 'google_subs', 0) then
      raise exception '2031-01-10 wrong: %', d;
    end if;
    d := r -> 2;  -- 2031-01-11: u3's second trial is not a new trial
    if (d ->> 'trials_total')::int <> 0 or (d ->> 'signups')::int <> 0 then raise exception '2031-01-11 wrong: %', d; end if;
    d := r -> 3;  -- 2031-01-12: u2's Google trial, its debit came after the window
    if d <> jsonb_build_object('report_date', '2031-01-12', 'signups', 0, 'trials_of_signups', 0,
                               'trials_total', 1, 's1_d30', 0, 's1_amount', 0,
                               'meta_trials', 0, 'google_trials', 1, 'meta_subs', 0, 'google_subs', 0) then
      raise exception '2031-01-12 wrong: %', d;
    end if;
    d := r -> 0;  -- 2031-01-09: an empty day is zeros, not missing
    if d <> jsonb_build_object('report_date', '2031-01-09', 'signups', 0, 'trials_of_signups', 0,
                               'trials_total', 0, 's1_d30', 0, 's1_amount', 0,
                               'meta_trials', 0, 'google_trials', 0, 'meta_subs', 0, 'google_subs', 0) then
      raise exception 'Empty day wrong: %', d;
    end if;

    -- Boundaries and IST days. Each case is placed so that counting in UTC instead of IST, or
    -- moving a boundary by one, changes an expected number below.
    -- v1 Google: signs up 02-02 00:30 IST (02-01 UTC); trial 02-03 00:20 IST, 23 h 50 m later;
    --    first debit day 02-04, debit paid 03-06 23:50 IST, the last day of the window
    --                                                                  -> trial of sign-up, S1 499
    -- v2 trial exactly 24 h after sign-up; debit paid 03-07 00:10 IST, a day after the window
    --                                                                  -> not a trial of sign-up, no S1
    -- v3 Meta: trial 23 h 59 m after sign-up; a pending debit, then a success with no paid_at
    --                                                                  -> trial of sign-up, S1 299
    -- v4 a failed trial only                                           -> sign-up only
    -- v5 trial, failed debit, then a paid debit on day 17              -> S1 499
    -- v6 a monthly payment before its trial, nothing after             -> trial, no S1
    insert into auth.users (id, phone, aud, role, created_at)
    select v[i], base || '8' || (i - 1), 'authenticated', 'authenticated', now() from generate_series(1, 6) i;
    update public.profiles set created_at = timestamptz '2031-02-02 00:30+05:30', install_source = 'google_ads' where id = v[1];
    update public.profiles set created_at = timestamptz '2031-02-02 10:00+05:30' where id = v[2];
    update public.profiles set created_at = timestamptz '2031-02-02 12:00+05:30', install_source = 'meta' where id = v[3];
    update public.profiles set created_at = timestamptz '2031-02-02 13:00+05:30' where id = v[4];
    update public.profiles set created_at = timestamptz '2031-02-02 14:00+05:30' where id = v[5];
    update public.profiles set created_at = timestamptz '2031-02-02 16:00+05:30' where id = v[6];
    if (select count(*) from public.profiles where id = any(v)) <> 6 then raise exception 'Boundary profiles not made'; end if;

    insert into public.subscription_payments (user_id, phone, payment_id, amount, plan_type, status, paid_at, created_at) values
      (v[1], base || '80', 'mt_test_' || base || '_v1t', 3, 'trial', 'success', '2031-02-03 00:20+05:30', '2031-02-03 00:20+05:30'),
      (v[1], base || '80', 'mt_test_' || base || '_v1m', 499, 'monthly', 'success', '2031-03-06 23:50+05:30', '2031-03-06 23:50+05:30'),
      (v[2], base || '81', 'mt_test_' || base || '_v2t', 3, 'trial', 'success', '2031-02-03 10:00+05:30', '2031-02-03 10:00+05:30'),
      (v[2], base || '81', 'mt_test_' || base || '_v2m', 499, 'monthly', 'success', '2031-03-07 00:10+05:30', '2031-03-07 00:10+05:30'),
      (v[3], base || '82', 'mt_test_' || base || '_v3t', 3, 'trial', 'success', '2031-02-03 11:59+05:30', '2031-02-03 11:59+05:30'),
      (v[3], base || '82', 'mt_test_' || base || '_v3p', 499, 'monthly', 'pending', null, '2031-02-04 12:00+05:30'),
      (v[3], base || '82', 'mt_test_' || base || '_v3m', 299, 'monthly', 'success', null, '2031-02-05 12:00+05:30'),
      (v[4], base || '83', 'mt_test_' || base || '_v4t', 3, 'trial', 'failed', null, '2031-02-02 13:30+05:30'),
      (v[5], base || '84', 'mt_test_' || base || '_v5t', 3, 'trial', 'success', '2031-02-02 15:00+05:30', '2031-02-02 15:00+05:30'),
      (v[5], base || '84', 'mt_test_' || base || '_v5f', 499, 'monthly', 'failed', null, '2031-02-03 16:00+05:30'),
      (v[5], base || '84', 'mt_test_' || base || '_v5m', 499, 'monthly', 'success', '2031-02-20 10:00+05:30', '2031-02-20 10:00+05:30'),
      (v[6], base || '85', 'mt_test_' || base || '_v6m', 499, 'monthly', 'success', '2031-02-02 16:30+05:30', '2031-02-02 16:30+05:30'),
      (v[6], base || '85', 'mt_test_' || base || '_v6t', 3, 'trial', 'success', '2031-02-02 17:00+05:30', '2031-02-02 17:00+05:30');

    r := public.marketing_tracker_rows(date '2031-02-01', date '2031-02-03');
    d := r -> 0;  -- 2031-02-01: v1 signed up on this day in UTC, not in IST
    if d <> jsonb_build_object('report_date', '2031-02-01', 'signups', 0, 'trials_of_signups', 0,
                               'trials_total', 0, 's1_d30', 0, 's1_amount', 0,
                               'meta_trials', 0, 'google_trials', 0, 'meta_subs', 0, 'google_subs', 0) then
      raise exception '2031-02-01 wrong (UTC day used?): %', d;
    end if;
    d := r -> 1;  -- 2031-02-02: all six signed up; v1, v3, v5, v6 trialled within 24 h; trials paid: v5, v6
    if d <> jsonb_build_object('report_date', '2031-02-02', 'signups', 6, 'trials_of_signups', 4,
                               'trials_total', 2, 's1_d30', 1, 's1_amount', 499,
                               'meta_trials', 0, 'google_trials', 0, 'meta_subs', 0, 'google_subs', 0) then
      raise exception '2031-02-02 wrong: %', d;
    end if;
    d := r -> 2;  -- 2031-02-03: trials of v1 (Google), v2, v3 (Meta); S1 for v1 (last day) and v3 (no paid_at)
    if d <> jsonb_build_object('report_date', '2031-02-03', 'signups', 0, 'trials_of_signups', 0,
                               'trials_total', 3, 's1_d30', 2, 's1_amount', 798,
                               'meta_trials', 1, 'google_trials', 1, 'meta_subs', 1, 'google_subs', 1) then
      raise exception '2031-02-03 wrong: %', d;
    end if;

    -- With both settings and an Apps Script URL, a send is queued (and undone below: never sent),
    -- including the Workspace form of the URL.
    if public.push_marketing_tracker(date '2031-01-09', date '2031-01-13') is null then
      raise exception 'Not sent with a URL and secret';
    end if;
    update public.app_config set value = 'https://script.google.com/a/macros/example.com/s/tracker-test/exec'
     where key = 'marketing_tracker_url';
    if public.push_marketing_tracker(date '2031-01-09', date '2031-01-13') is null then
      raise exception 'Not sent to a Workspace Apps Script URL';
    end if;

    -- The app's roles cannot call either function.
    if has_function_privilege('anon', 'public.marketing_tracker_rows(date, date)', 'execute')
       or has_function_privilege('authenticated', 'public.marketing_tracker_rows(date, date)', 'execute')
       or has_function_privilege('anon', 'public.push_marketing_tracker(date, date)', 'execute')
       or has_function_privilege('authenticated', 'public.push_marketing_tracker(date, date)', 'execute') then
      raise exception 'The app can call a tracker function';
    end if;

    raise exception 'tracker_test_ok';
  exception when others then
    if sqlerrm <> 'tracker_test_ok' then raise; end if;
  end;
end;
$$;
rollback;
