-- House plans (owner's decision, 2026-12-14): the app's home screen makes a floor plan ("naksha")
-- and a building cost ("kharcha") for a plot. Written by the edge function house-generate; the
-- app reads its own rows and nothing else.
--
-- ADDITIVE ONLY: three new tables, three service-role functions, three private app_config rows.
-- Nothing existing changes.
--
--   house_sessions  one row per plot a user asked about: the form, the plan, the cost.
--   house_usage     how many plans a user made on a day (India time), for the daily limit.
--   house_rates     the owner's rate card: rupees per square foot by quality and kind of work.
--
-- Rollback (nothing else depends on these):
--   drop function public.house_take_quota(uuid, integer), public.house_return_quota(uuid),
--     public.house_quota_used(uuid);
--   drop table public.house_sessions, public.house_usage, public.house_rates;
--   delete from public.app_config where key in ('house_daily_limit', 'anthropic_api_key', 'house_ai_model');

create table if not exists public.house_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  -- The form as the user filled it: pincode, plot_width_ft, plot_length_ft, upper_floors, quality,
  -- scope, notes.
  inputs jsonb not null,
  -- The plan. Null status: none asked for yet (a cost alone). PROCESSING: being made; a row still
  -- PROCESSING after a few minutes was cut off and is shown as failed. FAILED keeps the plan there
  -- was before, if any.
  naksha_status text check (naksha_status in ('PROCESSING', 'READY', 'FAILED')),
  -- The drawing: plot, and per floor its rooms and doors, in feet (see _shared/house_types.ts).
  naksha jsonb,
  -- The list of rooms behind the drawing: what a change request starts from.
  program jsonb,
  -- Who chose the rooms: 'ai', or 'rules' (no wishes written, no key set, or the AI failed).
  naksha_source text check (naksha_source in ('ai', 'rules')),
  -- The cost: total, range, area, rate and the breakdown (see _shared/house_cost.ts).
  kharcha jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.house_sessions is
  'A plot a user asked about: the form, the floor plan and the building cost. Written by house-generate only; a user reads their own rows.';

create index if not exists house_sessions_user_idx on public.house_sessions (user_id, created_at desc);

alter table public.house_sessions enable row level security;

-- The only policy: a signed-in user reads their own rows. No insert, update or delete policy, so
-- the app cannot make, change or remove a plan (or give itself one for free) however it asks.
drop policy if exists "house_sessions_select_own" on public.house_sessions;
create policy "house_sessions_select_own" on public.house_sessions
  for select to authenticated
  using ((select auth.uid()) = user_id);

revoke all on table public.house_sessions from anon, authenticated;
grant select on table public.house_sessions to authenticated;
grant select, insert, update, delete on table public.house_sessions to service_role;

create table if not exists public.house_usage (
  user_id uuid not null references auth.users (id) on delete cascade,
  -- The day in India (Asia/Kolkata): the limit turns over at an Indian midnight.
  day date not null,
  used integer not null default 0 check (used >= 0),
  primary key (user_id, day)
);

comment on table public.house_usage is
  'Plans made by a user on a day (India time), for the daily limit. Service role only.';

alter table public.house_usage enable row level security;
revoke all on table public.house_usage from anon, authenticated;
grant select, insert, update, delete on table public.house_usage to service_role;

create table if not exists public.house_rates (
  quality text not null check (quality in ('basic', 'standard', 'premium')),
  scope text not null check (scope in ('full', 'structure', 'finishing')),
  rate_per_sqft numeric not null check (rate_per_sqft > 0),
  primary key (quality, scope)
);

comment on table public.house_rates is
  'The rate card for the building cost: rupees per square foot of built-up area, by build quality and kind of work. Edited by the owner in the Table Editor. Service role only.';

alter table public.house_rates enable row level security;
revoke all on table public.house_rates from anon, authenticated;
grant select, insert, update, delete on table public.house_rates to service_role;

-- PLACEHOLDER RATES, for the owner to replace with real ones before release: round figures in the
-- usual range for Indian house construction, so the feature can be built and tried. Every cost
-- the app shows is worked out from these nine numbers.
insert into public.house_rates (quality, scope, rate_per_sqft) values
  ('basic', 'full', 1500),
  ('basic', 'structure', 850),
  ('basic', 'finishing', 650),
  ('standard', 'full', 1900),
  ('standard', 'structure', 1050),
  ('standard', 'finishing', 850),
  ('premium', 'full', 2600),
  ('premium', 'structure', 1350),
  ('premium', 'finishing', 1250)
on conflict (quality, scope) do nothing;

-- Takes one plan from today's allowance of [p_limit]. Returns how many the user has now used
-- today, or -1 when the allowance is already spent. One statement, so two requests at once can
-- never both take the last one.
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
  insert into public.house_usage as u (user_id, day, used) values (p_user, v_day, 1)
  on conflict (user_id, day) do update set used = u.used + 1 where u.used < p_limit
  returning u.used into v_used;
  return coalesce(v_used, -1);
end;
$$;

-- Gives one back, when a plan that was paid for from the allowance could not be made.
create or replace function public.house_return_quota(p_user uuid)
returns void
language sql
set search_path = ''
as $$
  update public.house_usage set used = greatest(0, used - 1)
  where user_id = p_user and day = (now() at time zone 'Asia/Kolkata')::date;
$$;

-- How many plans the user has made today.
create or replace function public.house_quota_used(p_user uuid)
returns integer
language sql
stable
set search_path = ''
as $$
  select coalesce((
    select used from public.house_usage
    where user_id = p_user and day = (now() at time zone 'Asia/Kolkata')::date
  ), 0);
$$;

do $$
declare
  f text;
begin
  foreach f in array array[
    'public.house_take_quota(uuid, integer)',
    'public.house_return_quota(uuid)',
    'public.house_quota_used(uuid)'
  ] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to service_role', f);
  end loop;
end;
$$;

-- All private (never is_public).
--   house_daily_limit  plans (new or changed) one user may make a day. Owner's decision: 3.
--   anthropic_api_key  the key house-generate calls Claude with. Blank: plans are made from the
--                      built-in rules, and a change request is refused.
--   house_ai_model     the Claude model to ask. Blank: the function's default.
insert into public.app_config (key, value, is_public) values
  ('house_daily_limit', '3', false),
  ('anthropic_api_key', '', false),
  ('house_ai_model', '', false)
on conflict (key) do nothing;
