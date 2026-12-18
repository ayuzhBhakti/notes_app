-- The AI's realistic picture of a house (docs/HOUSE_3D_PLAN.md, step 2): house-generate's
-- actions render and render_quota. Switched OFF by default (house_3d_enabled = 'false').
--
-- What changes:
--   house_usage     gains kind ('plan' or 'render'); its key becomes (user_id, day, kind). Every
--                   row there is today stays a 'plan' row, and the plan functions count only
--                   those, exactly as before (same names, arguments and answers).
--   house_render_days  everyone's pictures per day (India time), for the global cap.
--   house_take_render_quota / house_return_render_quota / house_render_quota_used
--                   the picture allowance: one of the user's and one of everyone's, together.
--   house_sessions  gains render_path and render_hash (the saved picture and the design it is of)
--                   and render_started_at (one picture at a time per plot: set by a conditional
--                   update before any slot is taken, cleared when the call ends; a value over two
--                   minutes old is ignored, so a call that died does not hold the plot).
--   storage bucket  house-renders, private. Only the service role reads or writes it (it bypasses
--                   row-level security); the app gets links that last an hour, made by the
--                   function. No policy on storage.objects is added, so no user can list or read it.
--   app_config      house_3d_enabled (public), house_render_daily_limit, house_render_global_daily_cap,
--                   house_render_model (private).
--
-- Safe to run twice.
--
-- Rollback (in this order; the plan counting goes back to what it was):
--   drop function public.house_take_render_quota(uuid, integer, integer),
--     public.house_return_render_quota(uuid, date), public.house_render_quota_used(uuid);
--   drop table public.house_render_days;
--   delete from public.house_usage where kind <> 'plan';
--   alter table public.house_usage drop constraint house_usage_pkey;
--   alter table public.house_usage add constraint house_usage_pkey primary key (user_id, day);
--   then re-create house_take_quota, house_return_quota and house_quota_used exactly as in
--   20261214130000_house_plans.sql (on conflict (user_id, day), no kind filter);
--   alter table public.house_usage drop constraint house_usage_kind_check, drop column kind;
--   alter table public.house_sessions drop column render_path, drop column render_hash,
--     drop column render_started_at;
--   empty the bucket house-renders in the dashboard (Storage), then
--   delete from storage.buckets where id = 'house-renders';
--   delete from public.app_config where key in ('house_3d_enabled', 'house_render_daily_limit',
--     'house_render_global_daily_cap', 'house_render_model');

-- ---- house_usage: plans and pictures, counted apart ----

alter table public.house_usage
  add column if not exists kind text not null default 'plan';

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.house_usage'::regclass and conname = 'house_usage_kind_check'
  ) then
    alter table public.house_usage
      add constraint house_usage_kind_check check (kind in ('plan', 'render'));
  end if;

  -- The key gains kind, once.
  if (
    select count(*) from pg_constraint c
    join pg_attribute a on a.attrelid = c.conrelid and a.attnum = any (c.conkey)
    where c.conrelid = 'public.house_usage'::regclass and c.contype = 'p'
  ) = 2 then
    alter table public.house_usage drop constraint house_usage_pkey;
    alter table public.house_usage add constraint house_usage_pkey primary key (user_id, day, kind);
  end if;
end;
$$;

comment on table public.house_usage is
  'Plans (kind plan) and realistic pictures (kind render) made by a user on a day (India time), for the daily limits. Service role only.';

-- The plan functions, unchanged but for counting the plan rows only.
create or replace function public.house_take_quota(p_user uuid, p_limit integer)
returns integer
language plpgsql
set search_path = ''
as $$
declare
  v_day date := (now() at time zone 'Asia/Kolkata')::date;
  v_used integer;
begin
  if p_limit is null or p_limit < 1 then return -1; end if;
  insert into public.house_usage as u (user_id, day, kind, used) values (p_user, v_day, 'plan', 1)
  on conflict (user_id, day, kind) do update set used = u.used + 1 where u.used < p_limit
  returning u.used into v_used;
  return coalesce(v_used, -1);
end;
$$;

create or replace function public.house_return_quota(p_user uuid)
returns void
language sql
set search_path = ''
as $$
  update public.house_usage set used = greatest(0, used - 1)
  where user_id = p_user and kind = 'plan' and day = (now() at time zone 'Asia/Kolkata')::date;
$$;

create or replace function public.house_quota_used(p_user uuid)
returns integer
language sql
stable
set search_path = ''
as $$
  select coalesce((
    select used from public.house_usage
    where user_id = p_user and kind = 'plan' and day = (now() at time zone 'Asia/Kolkata')::date
  ), 0);
$$;

-- ---- Everyone's pictures per day ----

create table if not exists public.house_render_days (
  -- The day in India (Asia/Kolkata).
  day date primary key,
  used integer not null default 0 check (used >= 0)
);

comment on table public.house_render_days is
  'Realistic pictures made by all users together on a day (India time), for house_render_global_daily_cap. Service role only.';

alter table public.house_render_days enable row level security;
revoke all on table public.house_render_days from anon, authenticated;
grant select, insert, update, delete on table public.house_render_days to service_role;

-- Takes one of the user's [p_limit] pictures today and one of everyone's [p_global_cap], together.
-- Returns one row: left_today, the pictures the user has left after it (-1 when the user's are
-- spent, -2 when everyone's are; then nothing is taken), and charged_day, the India day it was
-- taken from, which a refund must name (a call can end after midnight). One lock for all callers,
-- so the cap holds however many ask at once.
create or replace function public.house_take_render_quota(p_user uuid, p_limit integer, p_global_cap integer)
returns table (left_today integer, charged_day date)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_day date := (now() at time zone 'Asia/Kolkata')::date;
  v_mine integer;
  v_all integer;
begin
  charged_day := v_day;
  if p_user is null or p_limit is null or p_limit < 1 then
    left_today := -1; return next; return;
  end if;
  if p_global_cap is null or p_global_cap < 1 then
    left_today := -2; return next; return;
  end if;
  perform pg_advisory_xact_lock(hashtext('house_take_render_quota'));

  select coalesce((
    select used from public.house_usage where user_id = p_user and day = v_day and kind = 'render'
  ), 0) into v_mine;
  if v_mine >= p_limit then
    left_today := -1; return next; return;
  end if;

  select coalesce((select used from public.house_render_days where day = v_day), 0) into v_all;
  if v_all >= p_global_cap then
    left_today := -2; return next; return;
  end if;

  insert into public.house_render_days as d (day, used) values (v_day, 1)
  on conflict (day) do update set used = d.used + 1;
  insert into public.house_usage as u (user_id, day, kind, used) values (p_user, v_day, 'render', 1)
  on conflict (user_id, day, kind) do update set used = u.used + 1;

  left_today := p_limit - (v_mine + 1);
  return next;
end;
$$;

-- Gives both back on [p_day], the day house_take_render_quota charged, when a picture paid for
-- from the allowance could not be made.
create or replace function public.house_return_render_quota(p_user uuid, p_day date)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  perform pg_advisory_xact_lock(hashtext('house_take_render_quota'));
  update public.house_usage set used = used - 1
  where user_id = p_user and day = p_day and kind = 'render' and used > 0;
  -- Everyone's count only goes back with a slot of this user's: a stray call cannot lower it.
  if found then
    update public.house_render_days set used = greatest(0, used - 1) where day = p_day;
  end if;
end;
$$;

-- How many pictures the user has had made today.
create or replace function public.house_render_quota_used(p_user uuid)
returns integer
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce((
    select used from public.house_usage
    where user_id = p_user and kind = 'render' and day = (now() at time zone 'Asia/Kolkata')::date
  ), 0);
$$;

do $$
declare
  f text;
begin
  foreach f in array array[
    'public.house_take_render_quota(uuid, integer, integer)',
    'public.house_return_render_quota(uuid, date)',
    'public.house_render_quota_used(uuid)'
  ] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to service_role', f);
  end loop;
end;
$$;

-- ---- The saved picture of a plot ----

alter table public.house_sessions
  add column if not exists render_path text,
  add column if not exists render_hash text,
  add column if not exists render_started_at timestamptz;

comment on column public.house_sessions.render_path is
  'The realistic picture in the private bucket house-renders (<user_id>/<session_id>/<hash>.<ext>), or null. Written by house-generate only.';
comment on column public.house_sessions.render_started_at is
  'When house-generate started making this plot''s picture; null when none is being made. One at a time per plot; older than two minutes counts as none.';
comment on column public.house_sessions.render_hash is
  'Which design render_path is of (a hash of the plan): a changed plan gets a new picture.';

-- ---- The private bucket ----

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('house-renders', 'house-renders', false, 10485760, array['image/png', 'image/jpeg', 'image/webp'])
on conflict (id) do nothing;

-- ---- Settings ----
--   house_3d_enabled               PUBLIC: the app shows "Make realistic picture" only when 'true';
--                                  the function refuses render (render_disabled) otherwise.
--   house_render_daily_limit       pictures per user per day (India time). Owner's decision: 2.
--   house_render_global_daily_cap  pictures for all users together per day. Owner's decision: 300.
--   house_render_model             the OpenRouter image model. Blank: the function's default.
-- The key is the existing private row openrouter_api_key.
insert into public.app_config (key, value, is_public) values
  ('house_3d_enabled', 'false', true),
  ('house_render_daily_limit', '2', false),
  ('house_render_global_daily_cap', '300', false),
  ('house_render_model', 'google/gemini-2.5-flash-image', false)
on conflict (key) do nothing;
