-- Our own phone login (owner request 2026-12-14): OTPs and sessions kept by us, so Supabase Auth
-- never signs a user in or refreshes their token. Used by the edge function phone-login
-- (_shared/phone_login.ts). Ported from CashAlert (../cash_alert, migrations 20261210120000 and
-- 20261214120000 there, folded into their final state; Truecaller left out).
--
-- ADDITIVE ONLY and OFF: two new tables, service-role functions, and app_config rows that keep the
-- login off for everyone but the store-review number (phone_login_enabled = 'false'). Nothing
-- existing changes; Supabase Auth and sms-hook keep working for every app version already out.
--
-- Stored only as hashes: OTP codes (HMAC with the server secret), refresh tokens (SHA-256) and the
-- caller's IP (HMAC). Phone numbers are stored as auth.users does ('91' + 10 digits) for lookup;
-- tables are closed to the app (RLS on, no policies, grants revoked).
--
-- Apply this migration BEFORE deploying the functions: user_auth.ts calls
-- phone_login_session_alive (if it is missing it falls back to Supabase Auth's own check).
--
-- Rollback (nothing else depends on these):
--   select cron.unschedule('evos-phone-login-cleanup');
--   drop function public.phone_login_create_otp(text, text, text, text, integer, integer, integer, integer, integer, integer),
--     public.phone_login_check_otp(text, text, text, integer, integer), public.phone_login_account(text),
--     public.phone_login_start_session(uuid, text, text, integer, text),
--     public.phone_login_rotate(text, text, integer, integer), public.phone_login_revoke(text),
--     public.phone_login_exchange_supabase(text, boolean, text[], text, integer, text, text),
--     public.phone_login_session_alive(uuid, boolean), public.phone_login_cleanup();
--   drop table public.login_otps, public.login_sessions;
--   delete from public.app_config where key like 'phone\_login\_%';

create table if not exists public.login_otps (
  id bigint generated always as identity primary key,
  phone text not null,
  -- SHA-256 of the one-time challenge id returned to the app that asked for this code. A check
  -- must name it, so nobody else can spend this code's attempts.
  challenge_hash text not null,
  code_hash text not null,
  ip_hash text,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  attempts smallint not null default 0,
  consumed_at timestamptz
);

comment on table public.login_otps is
  'OTPs sent by phone-login, as HMAC hashes, each bound to the challenge of the request that asked for it. Service role only.';

create index if not exists login_otps_phone_idx on public.login_otps (phone, created_at desc);
create unique index if not exists login_otps_challenge_key on public.login_otps (phone, challenge_hash);
create index if not exists login_otps_ip_idx on public.login_otps (ip_hash, created_at) where ip_hash is not null;
create index if not exists login_otps_created_idx on public.login_otps (created_at);

alter table public.login_otps enable row level security;
revoke all on table public.login_otps from anon, authenticated;
revoke all on sequence public.login_otps_id_seq from anon, authenticated;

create table if not exists public.login_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  refresh_hash text not null unique,
  previous_hash text,
  -- SHA-256 of the last few refresh tokens this session replaced (beyond previous_hash). A token
  -- found here was copied: the session is ended.
  retired_hashes text[] not null default '{}',
  method text not null check (method in ('otp', 'test', 'exchange')),
  app_version text,
  created_at timestamptz not null default now(),
  refreshed_at timestamptz not null default now(),
  expires_at timestamptz not null,
  revoked_at timestamptz,
  revoke_reason text,
  -- For method 'exchange': SHA-256 of the Supabase refresh token it replaced, so a repeat of the same
  -- exchange within 10 minutes (the reply was lost) gets a working session.
  exchange_hash text
) with (fillfactor = 80);

comment on table public.login_sessions is
  'Sessions issued by phone-login. refresh_hash is the SHA-256 of the current refresh token; previous_hash the one it replaced. Service role only.';

create index if not exists login_sessions_previous_idx on public.login_sessions (previous_hash) where previous_hash is not null;
create index if not exists login_sessions_user_idx on public.login_sessions (user_id);
create unique index if not exists login_sessions_exchange_key on public.login_sessions (exchange_hash) where exchange_hash is not null;
create index if not exists login_sessions_retired_idx on public.login_sessions using gin (retired_hashes);

alter table public.login_sessions enable row level security;
revoke all on table public.login_sessions from anon, authenticated;

-- Stated, not left to the platform's default privileges: newer Supabase projects no longer grant
-- these on new tables, and the functions below that run as the caller (service_role) would then
-- be refused.
grant select, insert, update, delete on table public.login_otps, public.login_sessions to service_role;

-- An OTP for [p_phone], unless a limit says no. Limits are passed in (policy lives in
-- phone_login.ts) and applied under a per-phone lock, so two quick requests cannot both pass.
-- Earlier codes stay valid until they expire: a new request (perhaps someone else's) never
-- cancels the user's own code. A missing network address is one shared bucket.
create or replace function public.phone_login_create_otp(
  p_phone text, p_challenge_hash text, p_code_hash text, p_ip_hash text, p_ttl_seconds integer,
  p_cooldown_seconds integer, p_phone_per_hour integer, p_phone_per_day integer, p_ip_per_hour integer,
  p_global_per_hour integer
)
returns table (status text, retry_after integer)
language plpgsql
set search_path = ''
as $$
declare
  v_last timestamptz;
  v_ip text := coalesce(p_ip_hash, 'unknown');
begin
  if p_ttl_seconds is null or p_cooldown_seconds is null or p_phone_per_hour is null or p_phone_per_day is null
     or p_ip_per_hour is null or p_global_per_hour is null then
    raise exception 'phone_login_create_otp: missing limit';
  end if;
  perform pg_advisory_xact_lock(hashtext('phone_login:' || p_phone));
  select max(o.created_at) into v_last from public.login_otps o where o.phone = p_phone;
  if v_last is not null and v_last > now() - make_interval(secs => p_cooldown_seconds) then
    return query select 'too_soon'::text,
      greatest(1, ceil(extract(epoch from v_last + make_interval(secs => p_cooldown_seconds) - now()))::integer);
    return;
  end if;
  if (select count(*) from public.login_otps o where o.phone = p_phone and o.created_at > now() - interval '1 hour') >= p_phone_per_hour
     or (select count(*) from public.login_otps o where o.phone = p_phone and o.created_at > now() - interval '1 day') >= p_phone_per_day then
    return query select 'phone_limit'::text, 3600;
    return;
  end if;
  if (select count(*) from public.login_otps o where o.ip_hash = v_ip and o.created_at > now() - interval '1 hour') >= p_ip_per_hour then
    return query select 'network_limit'::text, 3600;
    return;
  end if;
  if (select count(*) from public.login_otps o where o.created_at > now() - interval '1 hour') >= p_global_per_hour then
    return query select 'busy'::text, 300;
    return;
  end if;
  insert into public.login_otps (phone, challenge_hash, code_hash, ip_hash, expires_at)
  values (p_phone, p_challenge_hash, p_code_hash, v_ip, now() + make_interval(secs => p_ttl_seconds));
  return query select 'ok'::text, p_cooldown_seconds;
end;
$$;

-- Checks a code against the OTP of [p_challenge_hash]: ok (used up), wrong, locked or expired, or
-- none (no such live code). Wrong codes count per code, and per phone AND network (the ip_hash of
-- the request that asked for the code) per day: a code can only be checked with its own challenge,
-- so an attacker who burns wrong codes on codes they asked for locks only their own network, never
-- the user's own code. Guessing stays at most 5 per code x 10 codes a day.
create or replace function public.phone_login_check_otp(
  p_phone text, p_challenge_hash text, p_code_hash text, p_max_attempts integer, p_phone_fails_per_day integer
)
returns text
language plpgsql
set search_path = ''
as $$
declare
  v public.login_otps;
begin
  if p_max_attempts is null or p_phone_fails_per_day is null then
    raise exception 'phone_login_check_otp: missing limit';
  end if;
  select * into v from public.login_otps o
  where o.phone = p_phone and o.challenge_hash = p_challenge_hash and o.consumed_at is null
  for update;
  if not found then return 'none'; end if;
  if v.expires_at <= now() then return 'expired'; end if;
  if v.attempts >= p_max_attempts
     or (select coalesce(sum(o.attempts), 0) from public.login_otps o
         where o.phone = p_phone and o.ip_hash is not distinct from v.ip_hash
           and o.created_at > now() - interval '1 day') >= p_phone_fails_per_day then
    return 'locked';
  end if;
  if v.code_hash = p_code_hash then
    update public.login_otps set consumed_at = now() where id = v.id;
    return 'ok';
  end if;
  update public.login_otps set attempts = attempts + 1 where id = v.id;
  return case when v.attempts + 1 >= p_max_attempts then 'locked' else 'wrong' end;
end;
$$;

-- The user's existing account for a phone ('91' + 10 digits), whether it is banned or deleted, and
-- whether its phone was ever confirmed (Supabase makes the account when a code is asked for, before
-- it is typed; the function then confirms it and replaces any password). No row for a new number.
create or replace function public.phone_login_account(p_phone text)
returns table (user_id uuid, blocked boolean, confirmed boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select u.id, (u.deleted_at is not null or coalesce(u.banned_until > now(), false)), u.phone_confirmed_at is not null
  from auth.users u where u.phone = p_phone limit 1;
$$;

create or replace function public.phone_login_start_session(
  p_user_id uuid, p_refresh_hash text, p_method text, p_ttl_days integer, p_app_version text
)
returns uuid
language sql
set search_path = ''
as $$
  insert into public.login_sessions (user_id, refresh_hash, method, app_version, expires_at)
  values (p_user_id, p_refresh_hash, p_method, left(p_app_version, 32), now() + make_interval(days => p_ttl_days))
  returning id;
$$;

-- Renews a session: the refresh token is replaced (rotation).
--   - The current token: renewed; it becomes previous_hash, and the one before is retired.
--   - previous_hash again within the grace period: the reply to the last renewal was lost; renewed
--     again, and the token that reply carried (never received, or a thief's) is retired.
--   - previous_hash after the grace period, or any retired token: someone has a copy. The session is
--     revoked ('reused') for whoever holds it; the user signs in again with a code.
-- A banned or deleted account's session is ended ('blocked'). Retired tokens: the last 10 only.
create or replace function public.phone_login_rotate(
  p_old_hash text, p_new_hash text, p_ttl_days integer, p_grace_seconds integer
)
returns table (status text, session_id uuid, user_id uuid, phone text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v public.login_sessions;
  v_by_previous boolean := false;
  v_phone text;
  v_blocked boolean;
begin
  select * into v from public.login_sessions s where s.refresh_hash = p_old_hash for update;
  if not found then
    select * into v from public.login_sessions s where s.previous_hash = p_old_hash for update;
    if found then
      v_by_previous := true;
    else
      select * into v from public.login_sessions s where s.retired_hashes @> array[p_old_hash] for update;
      if not found then return query select 'invalid'::text, null::uuid, null::uuid, null::text; return; end if;
      if v.revoked_at is null then
        update public.login_sessions set revoked_at = now(), revoke_reason = 'reused' where id = v.id;
      end if;
      return query select 'reused'::text, v.id, v.user_id, null::text;
      return;
    end if;
  end if;
  if v.revoked_at is not null then return query select 'revoked'::text, v.id, v.user_id, null::text; return; end if;
  if v.expires_at <= now() then return query select 'expired'::text, v.id, v.user_id, null::text; return; end if;
  if v_by_previous and v.refreshed_at <= now() - make_interval(secs => p_grace_seconds) then
    update public.login_sessions set revoked_at = now(), revoke_reason = 'reused' where id = v.id;
    return query select 'reused'::text, v.id, v.user_id, null::text;
    return;
  end if;
  select u.phone, (u.deleted_at is not null or coalesce(u.banned_until > now(), false))
    into v_phone, v_blocked from auth.users u where u.id = v.user_id;
  if v_blocked or v_phone is null then
    update public.login_sessions set revoked_at = now(), revoke_reason = 'blocked' where id = v.id;
    return query select 'blocked'::text, v.id, v.user_id, null::text;
    return;
  end if;
  update public.login_sessions
     set refresh_hash = p_new_hash,
         previous_hash = case when v_by_previous then v.previous_hash else p_old_hash end,
         retired_hashes = array_remove((array_append(v.retired_hashes,
                            case when v_by_previous then v.refresh_hash else v.previous_hash end))[greatest(1, cardinality(v.retired_hashes) - 8):], null),
         refreshed_at = now(),
         expires_at = now() + make_interval(days => p_ttl_days)
   where id = v.id;
  return query select 'ok'::text, v.id, v.user_id, v_phone;
end;
$$;

-- Sign-out.
create or replace function public.phone_login_revoke(p_refresh_hash text)
returns boolean
language sql
set search_path = ''
as $$
  with revoked as (
    update public.login_sessions set revoked_at = coalesce(revoked_at, now()), revoke_reason = coalesce(revoke_reason, 'logout')
    where refresh_hash = p_refresh_hash returning 1
  )
  select exists (select 1 from revoked);
$$;

-- One-time move of a user already signed in through Supabase Auth (an app version before our own
-- login). Their live, unrevoked Supabase refresh token is checked here, in the database, never
-- through Supabase Auth. Only while our login is on for them (p_enabled, or their phone listed),
-- and not for a banned, deleted or phone-less account. Our session is created and their Supabase
-- session removed in the same transaction, so a failure leaves them signed in as before. Two calls
-- with the same token run one after the other (advisory lock); the second takes the repeat path.
create or replace function public.phone_login_exchange_supabase(
  p_refresh_token text, p_enabled boolean, p_test_phones text[], p_refresh_hash text, p_ttl_days integer,
  p_app_version text, p_exchange_hash text
)
returns table (session_id uuid, user_id uuid, phone text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_supabase_session uuid;
  v_user uuid;
  v_phone text;
  v_blocked boolean;
  v_session uuid;
begin
  perform pg_advisory_xact_lock(hashtext('phone_login_exchange:' || p_exchange_hash));
  select rt.session_id, s.user_id into v_supabase_session, v_user
  from auth.refresh_tokens rt
  join auth.sessions s on s.id = rt.session_id
  where rt.token = p_refresh_token and rt.revoked = false
    and (s.not_after is null or s.not_after > now())
  limit 1;
  if v_supabase_session is null then
    -- The same exchange again within 10 minutes: the first reply never reached the app (so the
    -- session was never renewed). Hand that session a new refresh token instead of failing, after
    -- the same checks as a first exchange.
    select l.id, l.user_id into v_session, v_user from public.login_sessions l
     where l.exchange_hash = p_exchange_hash and l.method = 'exchange' and l.revoked_at is null
       and l.previous_hash is null and l.expires_at > now() and l.created_at > now() - interval '10 minutes'
     for update;
    if v_session is null then return; end if;
  end if;
  select u.phone, (u.deleted_at is not null or coalesce(u.banned_until > now(), false))
    into v_phone, v_blocked from auth.users u where u.id = v_user;
  if v_phone is null or v_blocked then return; end if;
  if not coalesce(p_enabled, false) and not (v_phone = any (coalesce(p_test_phones, '{}'))) then return; end if;
  if v_session is not null then
    update public.login_sessions set refresh_hash = p_refresh_hash, refreshed_at = now() where id = v_session;
    return query select v_session, v_user, v_phone;
    return;
  end if;
  insert into public.login_sessions (user_id, refresh_hash, method, app_version, expires_at, exchange_hash)
  values (v_user, p_refresh_hash, 'exchange', left(p_app_version, 32), now() + make_interval(days => p_ttl_days), p_exchange_hash)
  returning id into v_session;
  delete from auth.sessions where id = v_supabase_session;
  return query select v_session, v_user, v_phone;
end;
$$;

-- Whether the session behind an access token is still live, for functions that check tokens
-- themselves (_shared/user_auth.ts), as auth.getUser() did: ours (login_sessions, not signed out or
-- expired) or Supabase Auth's (auth.sessions still there and not past not_after).
create or replace function public.phone_login_session_alive(p_session uuid, p_ours boolean)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case when p_ours then exists (
      select 1 from public.login_sessions l where l.id = p_session and l.revoked_at is null and l.expires_at > now())
    else exists (
      select 1 from auth.sessions s where s.id = p_session and (s.not_after is null or s.not_after > now()))
  end;
$$;

-- Daily tidy-up: codes older than 2 days, sessions signed out or expired more than 30 days ago.
create or replace function public.phone_login_cleanup()
returns void
language sql
set search_path = ''
as $$
  delete from public.login_otps where created_at < now() - interval '2 days';
  delete from public.login_sessions
   where coalesce(revoked_at, expires_at) < now() - interval '30 days'
     and (revoked_at is not null or expires_at < now());
$$;

do $$
declare
  f text;
begin
  foreach f in array array[
    'public.phone_login_create_otp(text, text, text, text, integer, integer, integer, integer, integer, integer)',
    'public.phone_login_check_otp(text, text, text, integer, integer)',
    'public.phone_login_account(text)',
    'public.phone_login_start_session(uuid, text, text, integer, text)',
    'public.phone_login_rotate(text, text, integer, integer)',
    'public.phone_login_revoke(text)',
    'public.phone_login_exchange_supabase(text, boolean, text[], text, integer, text, text)',
    'public.phone_login_session_alive(uuid, boolean)',
    'public.phone_login_cleanup()'
  ] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to service_role', f);
  end loop;
end;
$$;

-- 03:20 UTC every day (08:50 IST), when pg_cron is there.
do $$
begin
  if exists (select 1 from pg_namespace where nspname = 'cron') then
    perform cron.schedule('evos-phone-login-cleanup', '20 3 * * *', 'select public.phone_login_cleanup()');
  end if;
end;
$$;

-- All private (never is_public). Off for everyone; the store-review number alone may sign in, with
-- its fixed code and no SMS (it must be on BOTH lists). The owner sets phone_login_enabled to
-- 'true' once the functions are deployed and PHONE_LOGIN_JWT_SECRET is set. The hourly cap is the
-- ceiling on OTP SMS for the whole app, against SMS pumping; raise it with the sign-up volume.
insert into public.app_config (key, value, is_public) values
  ('phone_login_enabled', 'false', false),
  ('phone_login_test_phones', '9931133385', false),
  ('phone_login_test_otps', '9931133385:123456', false),
  ('phone_login_hourly_cap', '500', false)
on conflict (key) do nothing;
