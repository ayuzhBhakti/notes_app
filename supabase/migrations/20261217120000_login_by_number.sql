-- Sign-in with the mobile number alone, behind a backend switch (owner request 2026-12-17, ported
-- from SpacePdf's auth_phone_login / private.login_attempts). Used by phone-login's action "number"
-- (_shared/phone_login_number.ts) only while the public row login_otp_required is 'false'.
--
-- ADDITIVE and SWITCHED OFF: login_otp_required is seeded 'true', which keeps today's behaviour
-- exactly (every number gets an SMS code). The owner flips it to 'false' himself. Anything but the
-- word 'false' means a code is required. "send" and "verify" are unchanged, so turning the code back
-- on needs no release.
--
-- What changes:
--   - public.login_attempts: one row per number sign-in, for its limits. No phone and no user: only
--     when, from which network (keyed hash, never the raw address) and whether it made an account.
--   - public.phone_login_number_attempt: counts and records under one lock (service role only).
--   - login_sessions.method may be 'number'.
--   - phone_login_cleanup() also clears attempts older than 2 days.
--   - app_config rows: login_otp_required (public), and the two limits (private).
--
-- Push this BEFORE deploying the phone-login that knows "number". Until the switch is 'false' the
-- action answers 409 otp_required without touching any of this, so the order is not critical.
--
-- Rollback:
--   drop function public.phone_login_number_attempt(text, text, integer, integer);
--   drop table public.login_attempts;
--   (restore phone_login_cleanup() from 20261214120000_phone_login.sql)
--   alter table public.login_sessions drop constraint login_sessions_method_check,
--     add constraint login_sessions_method_check check (method in ('otp', 'test', 'exchange'));
--     -- only after deleting or revoking the 'number' sessions
--   delete from public.app_config where key in ('login_otp_required',
--     'phone_login_number_ip_per_hour', 'phone_login_number_new_per_hour');

create table if not exists public.login_attempts (
  id bigint generated always as identity primary key,
  -- HMAC of the caller's network (IPv6 by /64), as login_otps.ip_hash; 'unknown' without one.
  ip_hash text not null,
  new_account boolean not null,
  created_at timestamptz not null default now()
);

comment on table public.login_attempts is
  'Sign-ins by number alone (phone-login "number"), for their per-network and new-account limits. No phone, no user. Service role only.';

create index if not exists login_attempts_created_idx on public.login_attempts (created_at);
create index if not exists login_attempts_new_created_idx on public.login_attempts (created_at) where new_account;
create index if not exists login_attempts_ip_created_idx on public.login_attempts (ip_hash, created_at);

alter table public.login_attempts enable row level security;
revoke all on table public.login_attempts from public, anon, authenticated;
revoke all on sequence public.login_attempts_id_seq from public, anon, authenticated;
grant select, insert, delete on table public.login_attempts to service_role;

-- A number sign-in may go ahead: 'ok' (and it is recorded), 'network_limit' or 'busy' (nothing
-- recorded), with the seconds to wait. One lock covers every call, so the counts and the insert are
-- one step. The per-network limit applies to everyone (a missing address is one shared bucket, as
-- for "send"); the hourly cap counts and limits NEW accounts only, so a flood of new numbers never
-- shuts out people who already have an account. The edge function has already checked the number,
-- the switch and the review/test numbers; the number check here is the backstop.
create or replace function public.phone_login_number_attempt(
  p_phone text, p_ip_hash text, p_ip_per_hour integer, p_new_per_hour integer
)
returns table (status text, retry_after integer)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_ip text := coalesce(p_ip_hash, 'unknown');
  v_new boolean;
begin
  if p_ip_per_hour is null or p_new_per_hour is null then
    raise exception 'phone_login_number_attempt: missing limit';
  end if;
  if p_phone is null or p_phone !~ '^91[6-9][0-9]{9}$' then
    raise exception 'phone_login_number_attempt: invalid phone';
  end if;
  perform pg_advisory_xact_lock(hashtext('phone_login_number'));
  v_new := not exists (select 1 from auth.users u where u.phone = p_phone);
  if (select count(*) from public.login_attempts a
      where a.ip_hash = v_ip and a.created_at > now() - interval '1 hour') >= p_ip_per_hour then
    return query select 'network_limit'::text, 3600;
    return;
  end if;
  if v_new and (select count(*) from public.login_attempts a
      where a.new_account and a.created_at > now() - interval '1 hour') >= p_new_per_hour then
    return query select 'busy'::text, 300;
    return;
  end if;
  insert into public.login_attempts (ip_hash, new_account) values (v_ip, v_new);
  return query select 'ok'::text, 0;
end;
$$;

revoke all on function public.phone_login_number_attempt(text, text, integer, integer) from public, anon, authenticated;
grant execute on function public.phone_login_number_attempt(text, text, integer, integer) to service_role;

-- Sessions started by a number sign-in say so.
alter table public.login_sessions drop constraint if exists login_sessions_method_check;
alter table public.login_sessions add constraint login_sessions_method_check
  check (method in ('otp', 'test', 'exchange', 'number'));

-- As in 20261214120000_phone_login.sql, plus number sign-ins older than 2 days.
create or replace function public.phone_login_cleanup()
returns void
language sql
set search_path = ''
as $$
  delete from public.login_otps where created_at < now() - interval '2 days';
  delete from public.login_attempts where created_at < now() - interval '2 days';
  delete from public.login_sessions
   where coalesce(revoked_at, expires_at) < now() - interval '30 days'
     and (revoked_at is not null or expires_at < now());
$$;

revoke all on function public.phone_login_cleanup() from public, anon, authenticated;
grant execute on function public.phone_login_cleanup() to service_role;

-- login_otp_required is public: the app reads it to say "Continue" instead of "Send code". The
-- server decides either way. The limits are private; a missing row means the default in
-- _shared/phone_login_number.ts (30 a network an hour, 5000 new accounts an hour).
insert into public.app_config (key, value, is_public) values
  ('login_otp_required', 'true', true),
  ('phone_login_number_ip_per_hour', '30', false),
  ('phone_login_number_new_per_hour', '5000', false)
on conflict (key) do nothing;
