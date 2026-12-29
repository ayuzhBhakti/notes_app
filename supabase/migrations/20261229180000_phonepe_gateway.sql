-- PhonePe Autopay as a second payment gateway (docs/PHONEPE_PLAN.md). Ported from CashAlert
-- (../cash_alert: 20261201120000_subscription_mandates, 20261203120000_phonepe_checks,
-- 20261216120000_mandate_failure_reason, 20261224120000_phonepe_webhook_events,
-- 20261224140000_keep_cancel_on_late_payment, 20261009130000_subscription_status_events), live there.
--
-- EVERYTHING IS OFF until the owner turns it on. With this migration alone:
--   - gateway_checkout_enabled is 'false', so the app keeps calling create-cashfree-subscription;
--   - phonepe_percent is 0, phonepe_test_phones and new_scheme_users_since are blank and there are
--     no PhonePe keys, so create-subscription would pick Cashfree for everyone anyway;
--   - phonepe_sync_function_url and phonepe_webhook_retry_url are blank, so both jobs send nothing.
--
-- What it adds:
--   subscription_status_events  mandate status changes, in Cashfree's words. Written by the PhonePe
--                               path only (cashfree-webhook is unchanged and does not write it).
--   subscription_mandates       one row per mandate: its gateway, its owner and its state. Kept by
--                               three AFTER INSERT triggers on tables the functions already write,
--                               and by create-subscription for a Cashfree checkout it forwards.
--   phonepe_webhook_events      PhonePe's webhook events, saved before the answer and retried.
--   keep_cancel_on_late_payment a payment recorded after its mandate was cancelled does not make
--                               the user "active" again. Only fires where a status event exists,
--                               so only for PhonePe mandates.
--   gateway_rollout_metrics     the numbers the rollout is judged by.
--
-- A registry trigger never blocks the write it follows: any error becomes a WARNING in the Postgres
-- log and the checkout or payment goes on. Duplicate payments still fail with 23505 before any
-- trigger runs, so recordSubscriptionPayment stays idempotent.
--
-- state: created | authorised | failed | paused | cancelled | expired. A successful payment moves
-- created or failed to authorised and never reopens a paused, cancelled or expired one.
--
-- The jobs use debit_cron_secret in x-cron-secret, as run_on_demand_debits does (CashAlert:
-- retry_cron_secret in x-retry-secret).
--
-- Rollback (after deploying the previous on-demand-debits and with gateway_checkout_enabled false):
--   select cron.unschedule('ghar-ai-phonepe-sync'); select cron.unschedule('ghar-ai-phonepe-webhook-retry');
--   drop trigger profiles_keep_cancel_on_late_payment on public.profiles;
--   drop trigger subscription_mandates_register on public.on_demand_mandates;
--   drop trigger subscription_mandates_register on public.subscription_payments;
--   drop trigger subscription_mandates_register on public.subscription_status_events;
--   then the functions and tables made here.
-- Never roll back while a PhonePe mandate is live: nothing would debit or record it.

-- Creating a trigger briefly locks writes (not reads) to its table. Give up rather than queue behind
-- a long transaction and hold up checkouts; the migration can simply be run again.
set lock_timeout = '3s';

-- ---------------------------------------------------------------------------
-- subscription_status_events
-- ---------------------------------------------------------------------------

create table if not exists public.subscription_status_events (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  cashfree_subscription_id text,
  cashfree_status text not null,
  created_at timestamptz not null default now()
);

create index if not exists subscription_status_events_user_idx
  on public.subscription_status_events (user_id, created_at);
-- The keep-cancel trigger takes a mandate's latest event.
create index if not exists subscription_status_events_mandate_idx
  on public.subscription_status_events (cashfree_subscription_id, created_at desc, id desc);

alter table public.subscription_status_events enable row level security;
revoke all on public.subscription_status_events from anon, authenticated;
grant select, insert, update, delete on public.subscription_status_events to service_role;

comment on table public.subscription_status_events is
  'Mandate status changes in Cashfree''s words. Written by the PhonePe path only. Service role only.';

-- ---------------------------------------------------------------------------
-- subscription_mandates
-- ---------------------------------------------------------------------------

create table if not exists public.subscription_mandates (
  subscription_id text primary key,
  gateway text not null default 'cashfree' check (gateway in ('cashfree', 'phonepe')),
  user_id uuid not null references auth.users(id) on delete cascade,
  state text not null default 'created'
    check (state in ('created', 'authorised', 'failed', 'paused', 'cancelled', 'expired')),
  gateway_status text,
  gateway_ref text,
  created_at timestamptz not null default now(),
  authorised_at timestamptz,
  last_checked_at timestamptz,
  failure_reason text,
  opened_via text,
  updated_at timestamptz not null default now()
);

comment on table public.subscription_mandates is
  'One row per mandate: which gateway owns it, whose it is, and its state. Service role only.';
comment on column public.subscription_mandates.subscription_id is
  'ev_<12 hex of user id>_<epoch ms> for Cashfree, pp_… for PhonePe. The value stored in the cashfree_subscription_id columns.';
comment on column public.subscription_mandates.gateway_status is
  'The gateway''s own latest status for the mandate, as sent.';
comment on column public.subscription_mandates.gateway_ref is
  'The gateway''s own id for the mandate when it differs from ours (PhonePe subscriptionId). Null for Cashfree.';
comment on column public.subscription_mandates.authorised_at is
  'When the mandate was first known to be approved: its first successful payment or ACTIVE status.';
comment on column public.subscription_mandates.last_checked_at is
  'When the gateway was last asked about this mandate by verify-subscription or the PhonePe sweep (claim_mandate_check).';
comment on column public.subscription_mandates.failure_reason is
  'Why the setup failed. PhonePe: "<errorCode> (<detailedErrorCode>)", "NO_CODE", or "SETUP_REFUSED (<http status>): <message>". Null otherwise.';
comment on column public.subscription_mandates.opened_via is
  'create-subscription when the checkout went through it. Null: the older checkout, which registers a monthly Cashfree mandate only once it is paid, so it cannot be used for rates.';

create index if not exists subscription_mandates_user_created
  on public.subscription_mandates (user_id, created_at desc);
create index if not exists subscription_mandates_phonepe_created
  on public.subscription_mandates (created_at)
  where gateway = 'phonepe' and state = 'created';
-- gateway_rollout_metrics.
create index if not exists subscription_mandates_rollout
  on public.subscription_mandates (created_at)
  where opened_via is not null;

alter table public.subscription_mandates enable row level security;
revoke all on public.subscription_mandates from anon, authenticated;
grant select, insert, update, delete on public.subscription_mandates to service_role;

-- Which gateway an id belongs to, from its prefix.
create or replace function public.subscription_mandate_gateway(p_id text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case when p_id like 'pp\_%' then 'phonepe' else 'cashfree' end
$$;

-- When the mandate was made: the epoch milliseconds at the end of its id, else the fallback.
create or replace function public.subscription_mandate_created_at(p_id text, p_fallback timestamptz)
returns timestamptz
language sql
immutable
set search_path = ''
as $$
  select coalesce(
    case when p_id ~ '_[0-9]{13}$'
      then to_timestamp(substring(p_id from '_([0-9]{13})$')::bigint / 1000.0)
    end,
    p_fallback)
$$;

-- The registry state after the gateway reports a status; an unknown or in-between status keeps it.
create or replace function public.subscription_mandate_state(p_gateway_status text, p_current text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case upper(coalesce(p_gateway_status, ''))
    when 'ACTIVE' then 'authorised'
    when 'CUSTOMER_PAUSED' then 'paused'
    when 'CANCELLED' then 'cancelled'
    when 'CUSTOMER_CANCELLED' then 'cancelled'
    when 'EXPIRED' then 'expired'
    when 'COMPLETED' then 'expired'
    when 'LINK_EXPIRED' then 'expired'
    else p_current
  end
$$;

-- Registers (or, for Cashfree rows, recomputes) every mandate that appears in the source tables;
-- p_since limits it to mandates with a source row written since then, null means all of them.
-- Re-runnable: the result depends only on the source tables. Returns the rows written.
create or replace function public.subscription_mandates_backfill(p_since timestamptz)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rows integer;
begin
  with sources as (
    select cashfree_subscription_id as id, user_id, created_at, 1 as rank
      from public.on_demand_mandates
    union all
    select cashfree_subscription_id, user_id, created_at, 3
      from public.subscription_payments where cashfree_subscription_id is not null
    union all
    select cashfree_subscription_id, user_id, created_at, 4
      from public.subscription_status_events where cashfree_subscription_id is not null
    union all
    -- A profile's created_at is the user's, not the mandate's: used only to find the owner.
    select cashfree_subscription_id, id, null, 5
      from public.profiles where cashfree_subscription_id is not null
  ),
  touched as (
    select distinct id from sources
    where p_since is null or (rank < 5 and created_at >= p_since)
  ),
  owners as (
    select distinct on (s.id) s.id, s.user_id
    from sources s join touched t on t.id = s.id
    order by s.id, s.rank, s.created_at
  ),
  first_seen as (
    select s.id, min(s.created_at) as at
    from sources s join touched t on t.id = s.id
    group by s.id
  ),
  paid as (
    select p.cashfree_subscription_id as id, min(coalesce(p.paid_at, p.created_at)) as at
    from public.subscription_payments p join touched t on t.id = p.cashfree_subscription_id
    where p.status = 'success'
    group by 1
  ),
  activated as (
    select e.cashfree_subscription_id as id, min(e.created_at) as at
    from public.subscription_status_events e join touched t on t.id = e.cashfree_subscription_id
    where upper(e.cashfree_status) = 'ACTIVE'
    group by 1
  ),
  latest as (
    select distinct on (e.cashfree_subscription_id) e.cashfree_subscription_id as id, e.cashfree_status
    from public.subscription_status_events e join touched t on t.id = e.cashfree_subscription_id
    order by e.cashfree_subscription_id, e.created_at desc, e.id desc
  )
  insert into public.subscription_mandates as m
    (subscription_id, gateway, user_id, state, gateway_status, created_at, authorised_at)
  select o.id,
         public.subscription_mandate_gateway(o.id),
         o.user_id,
         public.subscription_mandate_state(
           l.cashfree_status,
           case when p.at is not null or a.at is not null then 'authorised' else 'created' end),
         l.cashfree_status,
         public.subscription_mandate_created_at(o.id, coalesce(f.at, now())),
         least(p.at, a.at)
  from owners o
  left join first_seen f on f.id = o.id
  left join paid p on p.id = o.id
  left join activated a on a.id = o.id
  left join latest l on l.id = o.id
  on conflict (subscription_id) do update
    set state = excluded.state,
        gateway_status = excluded.gateway_status,
        authorised_at = excluded.authorised_at,
        updated_at = now()
    where m.gateway = 'cashfree'
      and (m.state, m.gateway_status, m.authorised_at)
          is distinct from (excluded.state, excluded.gateway_status, excluded.authorised_at);
  get diagnostics v_rows = row_count;
  return v_rows;
end
$$;

-- Trigger: a checkout opened a mandate (written before the gateway is called).
create or replace function public.subscription_mandates_on_mandate()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  begin
    insert into public.subscription_mandates (subscription_id, gateway, user_id, created_at)
    values (new.cashfree_subscription_id,
            public.subscription_mandate_gateway(new.cashfree_subscription_id),
            new.user_id,
            public.subscription_mandate_created_at(new.cashfree_subscription_id, new.created_at))
    on conflict (subscription_id) do nothing;
  exception when others then
    raise warning 'subscription_mandates on_demand_mandates: % %', sqlstate, sqlerrm;
  end;
  return null;
end
$$;

-- Trigger: a payment was recorded. Registers its mandate; a success authorises a created or failed one.
create or replace function public.subscription_mandates_on_payment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.cashfree_subscription_id is null then
    return null;
  end if;
  begin
    insert into public.subscription_mandates as m
      (subscription_id, gateway, user_id, state, created_at, authorised_at)
    values (new.cashfree_subscription_id,
            public.subscription_mandate_gateway(new.cashfree_subscription_id),
            new.user_id,
            case when new.status = 'success' then 'authorised' else 'created' end,
            public.subscription_mandate_created_at(new.cashfree_subscription_id, new.created_at),
            case when new.status = 'success' then coalesce(new.paid_at, new.created_at) end)
    on conflict (subscription_id) do update
      set state = case when m.state in ('created', 'failed') then 'authorised' else m.state end,
          authorised_at = coalesce(m.authorised_at, excluded.authorised_at),
          updated_at = now()
      where excluded.authorised_at is not null
        and (m.state in ('created', 'failed') or m.authorised_at is null);
  exception when others then
    raise warning 'subscription_mandates subscription_payments: % %', sqlstate, sqlerrm;
  end;
  return null;
end
$$;

-- Trigger: Cashfree sent a status for the mandate.
create or replace function public.subscription_mandates_on_status()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.cashfree_subscription_id is null then
    return null;
  end if;
  begin
    insert into public.subscription_mandates as m
      (subscription_id, gateway, user_id, state, gateway_status, created_at, authorised_at)
    values (new.cashfree_subscription_id,
            public.subscription_mandate_gateway(new.cashfree_subscription_id),
            new.user_id,
            public.subscription_mandate_state(new.cashfree_status, 'created'),
            new.cashfree_status,
            public.subscription_mandate_created_at(new.cashfree_subscription_id, new.created_at),
            case when upper(new.cashfree_status) = 'ACTIVE' then new.created_at end)
    on conflict (subscription_id) do update
      set state = public.subscription_mandate_state(excluded.gateway_status, m.state),
          gateway_status = excluded.gateway_status,
          authorised_at = coalesce(m.authorised_at, excluded.authorised_at),
          updated_at = now();
  exception when others then
    raise warning 'subscription_mandates subscription_status_events: % %', sqlstate, sqlerrm;
  end;
  return null;
end
$$;

revoke execute on function public.subscription_mandate_gateway(text) from public, anon, authenticated;
revoke execute on function public.subscription_mandate_created_at(text, timestamptz) from public, anon, authenticated;
revoke execute on function public.subscription_mandate_state(text, text) from public, anon, authenticated;
revoke execute on function public.subscription_mandates_backfill(timestamptz) from public, anon, authenticated;
revoke execute on function public.subscription_mandates_on_mandate() from public, anon, authenticated;
revoke execute on function public.subscription_mandates_on_payment() from public, anon, authenticated;
revoke execute on function public.subscription_mandates_on_status() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- PhonePe checks: who may ask, and what the sweep reads
-- ---------------------------------------------------------------------------

-- True for the one caller allowed to ask the gateway about [p_subscription_id] now: nobody asked in
-- the last [p_min_seconds]. Claims and stamps in one statement, so two callers never both win.
-- Also true for a mandate with no registry row (its trigger failed): never throttle it into a
-- "pending" that never ends.
create or replace function public.claim_mandate_check(p_subscription_id text, p_min_seconds integer)
returns boolean
language sql
security definer
set search_path = ''
as $$
  with claimed as (
    update public.subscription_mandates
    set last_checked_at = now()
    where subscription_id = p_subscription_id
      and (last_checked_at is null
           or last_checked_at < now() - make_interval(secs => greatest(0, least(p_min_seconds, 3600))))
    returning 1
  )
  select exists (select 1 from claimed)
      or not exists (select 1 from public.subscription_mandates where subscription_id = p_subscription_id);
$$;

-- PhonePe setups the sweep may read now: still 'created', 5 to 35 minutes old, not asked in the
-- last 10 minutes. Oldest first.
create or replace function public.phonepe_setups_to_check(p_limit integer)
returns table (subscription_id text, user_id uuid, phone text)
language sql
stable
security definer
set search_path = ''
as $$
  select m.subscription_id, m.user_id, p.phone::text
  from public.subscription_mandates m
  left join public.profiles p on p.id = m.user_id
  where m.gateway = 'phonepe'
    and m.state = 'created'
    and m.created_at between now() - interval '35 minutes' and now() - interval '5 minutes'
    and (m.last_checked_at is null or m.last_checked_at < now() - interval '10 minutes')
  order by m.created_at
  limit greatest(1, least(p_limit, 200));
$$;

-- Every five minutes: the sweep, only when a setup is due.
create or replace function public.run_phonepe_sync()
returns bigint
language plpgsql
set search_path = ''
as $$
declare
  v_url text;
  v_secret text;
  v_request_id bigint;
begin
  if not exists (select 1 from public.phonepe_setups_to_check(1)) then
    return null;
  end if;
  select trim(value) into v_url from public.app_config where key = 'phonepe_sync_function_url' limit 1;
  select trim(value) into v_secret from public.app_config where key = 'debit_cron_secret' limit 1;
  if coalesce(v_url, '') = '' or coalesce(v_secret, '') = '' then
    return null;
  end if;
  select net.http_post(
    url := v_url,
    body := '{}'::jsonb,
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-cron-secret', v_secret),
    timeout_milliseconds := 55000
  ) into v_request_id;
  return v_request_id;
end;
$$;

-- The rollout numbers by checkout day (IST), gateway, new or older account, and period, for the last
-- [p_days] (max 90). Only checkouts that went through create-subscription, so both gateways are
-- counted alike. Compare the "new" rows: PhonePe is offered to new accounts only
-- (new_scheme_users_since). Read it in the SQL editor: select * from gateway_rollout_metrics(14);
create or replace function public.gateway_rollout_metrics(p_days integer default 14)
returns table (
  day date,
  gateway text,
  account text,
  period text,
  checkouts bigint,
  trials_paid bigint,
  trial_rate_pct numeric,
  first_period_paid bigint,
  later_periods_paid bigint,
  debits_declined bigint,
  cancelled_or_paused bigint
)
language sql
stable
security definer
set search_path = ''
as $$
  with cutoff as (
    select public.plan_cutoff_or_null(
      (select value from public.app_config where key = 'new_scheme_users_since')) as at
  ),
  mandates as (
    select m.subscription_id as id,
           m.gateway,
           m.state,
           case when c.at is not null and p.created_at >= c.at then 'new' else 'older' end as account,
           -- A Cashfree mandate not in on_demand_mandates is today's PERIODIC monthly one.
           coalesce(o.period, 'month') as period,
           (m.created_at at time zone 'Asia/Kolkata')::date as day
    from public.subscription_mandates m
    cross join cutoff c
    left join public.on_demand_mandates o on o.cashfree_subscription_id = m.subscription_id
    left join public.profiles p on p.id = m.user_id
    where m.opened_via is not null
      and coalesce(o.cadence, 'regular') <> 'test_daily'
      and m.created_at >= now() - make_interval(days => greatest(1, least(p_days, 90)))
  ),
  per_mandate as (
    select m.id, m.day, m.gateway, m.account, m.period, m.state,
           coalesce(bool_or(s.plan_type = 'trial' and s.status = 'success'), false) as trial_paid,
           count(s.id) filter (where s.plan_type = 'monthly' and s.status = 'success') as periods_paid,
           count(s.id) filter (where s.plan_type = 'monthly' and s.status = 'failed') as declined
    from mandates m
    left join public.subscription_payments s on s.cashfree_subscription_id = m.id
    group by m.id, m.day, m.gateway, m.account, m.period, m.state
  )
  select day, gateway, account, period,
         count(*),
         count(*) filter (where trial_paid),
         round(100.0 * count(*) filter (where trial_paid) / nullif(count(*), 0), 1),
         count(*) filter (where periods_paid >= 1),
         coalesce(sum(greatest(periods_paid - 1, 0)), 0)::bigint,
         coalesce(sum(declined), 0)::bigint,
         count(*) filter (where state in ('cancelled', 'paused'))
  from per_mandate
  group by day, gateway, account, period
  order by day desc, gateway, account, period;
$$;

revoke all on function public.claim_mandate_check(text, integer) from public, anon, authenticated;
revoke all on function public.phonepe_setups_to_check(integer) from public, anon, authenticated;
revoke all on function public.run_phonepe_sync() from public, anon, authenticated;
revoke all on function public.gateway_rollout_metrics(integer) from public, anon, authenticated;
grant execute on function public.claim_mandate_check(text, integer) to service_role;
grant execute on function public.phonepe_setups_to_check(integer) to service_role;
grant execute on function public.gateway_rollout_metrics(integer) to service_role;

-- ---------------------------------------------------------------------------
-- phonepe_webhook_events: saved before the answer, worked on after it
-- ---------------------------------------------------------------------------
-- PhonePe blocks a webhook URL that answers slower than 5 s. Only the facts are kept (event name, our
-- ids, a hash of the body), never the body. Tries: the webhook's own, then after 2, 5, 10, 20, 30
-- minutes and hourly, until 3 days after the event (or 80 tries), then "abandoned" and logged. Rows
-- done or abandoned are removed after 30 days by phonepe-webhook-retry.

create table if not exists public.phonepe_webhook_events (
  id bigint generated always as identity primary key,
  body_sha256 text not null,
  event text not null check (char_length(event) <= 80),
  route text not null check (route in ('setup', 'debit', 'state')),
  merchant_order_id text check (char_length(merchant_order_id) <= 120),
  merchant_subscription_id text check (char_length(merchant_subscription_id) <= 120),
  received_at timestamptz not null default now(),
  next_attempt_at timestamptz not null default now() + interval '5 minutes',
  attempts integer not null default 0,
  processed_at timestamptz,
  outcome text,
  last_error text
);

-- The same body only once while it waits: its work reads PhonePe's state, which includes the resend.
-- Once it is done the same body is a new event (PhonePe may say pause, unpause, pause).
create unique index if not exists phonepe_webhook_events_waiting_body_idx
  on public.phonepe_webhook_events (body_sha256) where processed_at is null;
create index if not exists phonepe_webhook_events_due_idx
  on public.phonepe_webhook_events (next_attempt_at) where processed_at is null;
create index if not exists phonepe_webhook_events_subscription_idx
  on public.phonepe_webhook_events (merchant_subscription_id);

alter table public.phonepe_webhook_events enable row level security;
revoke all on public.phonepe_webhook_events from anon, authenticated;
grant select, insert, update, delete on public.phonepe_webhook_events to service_role;

comment on table public.phonepe_webhook_events is
  'PhonePe webhook events: saved before the answer, worked on after it, retried by phonepe-webhook-retry.';

-- Up to [p_limit] events whose time has come, each pushed [p_retry_seconds] ahead so an
-- overlapping run never takes it too, and the try counted now (so a run that dies before it records
-- the result still uses up a try). Returns the tries including this one.
create or replace function public.claim_phonepe_webhook_events(p_limit integer, p_retry_seconds integer)
returns table (
  id bigint,
  event text,
  route text,
  merchant_order_id text,
  merchant_subscription_id text,
  attempts integer
)
language sql
security definer
set search_path = ''
as $$
  update public.phonepe_webhook_events e
  set next_attempt_at = now() + make_interval(secs => greatest(p_retry_seconds, 30)),
      attempts = e.attempts + 1
  where e.id in (
    select d.id from public.phonepe_webhook_events d
    where d.processed_at is null
      and d.next_attempt_at <= now()
      and d.attempts < 80
      and d.received_at > now() - interval '3 days'
    order by d.next_attempt_at
    limit least(greatest(p_limit, 0), 200)
    for update skip locked
  )
  returning e.id, e.event, e.route, e.merchant_order_id, e.merchant_subscription_id, e.attempts;
$$;

revoke all on function public.claim_phonepe_webhook_events(integer, integer) from public, anon, authenticated;
grant execute on function public.claim_phonepe_webhook_events(integer, integer) to service_role;

-- Events out of tries (80) or older than 3 days and still not done: marked done as "abandoned" and
-- returned, so the retry function logs each one instead of leaving it unseen.
create or replace function public.abandon_phonepe_webhook_events()
returns table (
  id bigint,
  event text,
  merchant_subscription_id text,
  attempts integer,
  last_error text
)
language sql
security definer
set search_path = ''
as $$
  update public.phonepe_webhook_events e
  set processed_at = now(), outcome = 'abandoned'
  where e.processed_at is null
    and (e.attempts >= 80 or e.received_at <= now() - interval '3 days')
  returning e.id, e.event, e.merchant_subscription_id, e.attempts, e.last_error;
$$;

revoke all on function public.abandon_phonepe_webhook_events() from public, anon, authenticated;
grant execute on function public.abandon_phonepe_webhook_events() to service_role;

-- Every 2 minutes: phonepe-webhook-retry, only when an event not done is due.
create or replace function public.run_phonepe_webhook_retry()
returns bigint
language plpgsql
set search_path = ''
as $$
declare
  v_url text;
  v_secret text;
  v_request_id bigint;
begin
  if not exists (
    select 1 from public.phonepe_webhook_events
    where processed_at is null and next_attempt_at <= now()
  ) then
    return null;
  end if;
  select trim(value) into v_url from public.app_config where key = 'phonepe_webhook_retry_url' limit 1;
  select trim(value) into v_secret from public.app_config where key = 'debit_cron_secret' limit 1;
  if coalesce(v_url, '') = '' or coalesce(v_secret, '') = '' then
    return null;
  end if;
  select net.http_post(
    url := v_url,
    body := '{}'::jsonb,
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-cron-secret', v_secret),
    timeout_milliseconds := 55000
  ) into v_request_id;
  return v_request_id;
end;
$$;

revoke all on function public.run_phonepe_webhook_retry() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- keep_cancel_on_late_payment
-- ---------------------------------------------------------------------------
-- A user is debited, revokes the mandate in their UPI app, and the debit is recorded only later
-- (PhonePe can report it hours after). Writing "active" over the cancel would show a cancelled user
-- as renewing. So a change to active or trial on the SAME mandate, when that mandate's latest status
-- event is a cancel, is written as cancelled (or expired if the new end has passed). The new
-- subscription_ends_at stays: the user keeps every day they paid for. A pause is not a cancel.

create or replace function public.keep_cancel_on_late_payment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_latest text;
begin
  select upper(e.cashfree_status) into v_latest
  from public.subscription_status_events e
  where e.user_id = new.id and e.cashfree_subscription_id = new.cashfree_subscription_id
  order by e.created_at desc, e.id desc
  limit 1;
  if v_latest in ('CANCELLED', 'CUSTOMER_CANCELLED') then
    new.subscription_status := case
      when new.subscription_ends_at is not null and new.subscription_ends_at > now() then 'cancelled'
      else 'expired'
    end;
  end if;
  return new;
end;
$$;

revoke all on function public.keep_cancel_on_late_payment() from public, anon, authenticated;

comment on function public.keep_cancel_on_late_payment() is
  'Keeps a cancelled mandate cancelled when a payment taken before the cancel is recorded after it.';

-- ---------------------------------------------------------------------------
-- Settings: CashAlert's names. All off or blank.
-- ---------------------------------------------------------------------------

insert into public.app_config (key, value, is_public) values
  -- The app's switch (1.0.11 and later): 'true' sends Pay Now through create-subscription, where the
  -- backend picks the gateway. Anything else keeps the direct Cashfree checkout.
  ('gateway_checkout_enabled', 'false', true),
  -- How many in 100 of the accounts made since new_scheme_users_since get PhonePe.
  ('phonepe_percent', '0', false),
  ('new_scheme_users_since', '', false),
  -- Phones that always get PhonePe, comma-separated, last 10 digits compared.
  ('phonepe_test_phones', '', false),
  -- The exact word production takes real money; anything else is PhonePe's sandbox.
  ('phonepe_environment', '', false),
  ('phonepe_client_id', '', false),
  ('phonepe_client_secret', '', false),
  ('phonepe_client_version', '1', false),
  -- The UPI app asked for when the phone names none.
  ('phonepe_default_upi_app', 'com.phonepe.app', false),
  -- The pair typed into PhonePe's dashboard for the webhook.
  ('phonepe_webhook_username', '', false),
  ('phonepe_webhook_password', '', false),
  -- PhonePe is asked about one mandate at most this often while the user waits.
  ('phonepe_verify_min_seconds', '10', false),
  -- STANDARD: PhonePe retries a declined debit itself for up to 48 h. CUSTOM: one try (weekly only).
  ('phonepe_weekly_retry_strategy', 'STANDARD', false),
  ('phonepe_sync_function_url', '', false),
  ('phonepe_webhook_retry_url', '', false),
  -- on-demand-debits: rows worked per run (1 to 100) and side by side (1 to 8). As it runs today.
  ('on_demand_rows_per_run', '20', false),
  ('on_demand_concurrency', '1', false)
on conflict (key) do nothing;

-- Scheduling under the same name again replaces the job.
select cron.schedule('ghar-ai-phonepe-sync', '*/5 * * * *', $$select public.run_phonepe_sync()$$);
select cron.schedule('ghar-ai-phonepe-webhook-retry', '*/2 * * * *', $$select public.run_phonepe_webhook_retry()$$);

-- ---------------------------------------------------------------------------
-- The triggers, last in the file and back to back: each holds a write lock (reads go on) on its
-- table until the migration commits, so nothing slow may follow. The mandates from before are added
-- by the next migration (20261229182000), in its own transaction, so sign-ups and payments never
-- wait for it.
-- ---------------------------------------------------------------------------

-- Created only when missing, never dropped first: DROP TRIGGER would lock reads too.
do $$
begin
  if not exists (select 1 from pg_catalog.pg_trigger
                 where tgname = 'subscription_mandates_register'
                   and tgrelid = 'public.on_demand_mandates'::regclass) then
    create trigger subscription_mandates_register
      after insert on public.on_demand_mandates
      for each row execute function public.subscription_mandates_on_mandate();
  end if;
  if not exists (select 1 from pg_catalog.pg_trigger
                 where tgname = 'subscription_mandates_register'
                   and tgrelid = 'public.subscription_payments'::regclass) then
    create trigger subscription_mandates_register
      after insert on public.subscription_payments
      for each row execute function public.subscription_mandates_on_payment();
  end if;
  if not exists (select 1 from pg_catalog.pg_trigger
                 where tgname = 'subscription_mandates_register'
                   and tgrelid = 'public.subscription_status_events'::regclass) then
    create trigger subscription_mandates_register
      after insert on public.subscription_status_events
      for each row execute function public.subscription_mandates_on_status();
  end if;
end
$$;

-- Fires only for the change it is about; every other profile update skips it.
create or replace trigger profiles_keep_cancel_on_late_payment
  before update of subscription_status on public.profiles
  for each row
  when (
    new.subscription_status in ('active', 'trial')
    and new.subscription_status is distinct from old.subscription_status
    and new.cashfree_subscription_id is not null
    and new.cashfree_subscription_id is not distinct from old.cashfree_subscription_id
  )
  execute function public.keep_cancel_on_late_payment();

reset lock_timeout;
