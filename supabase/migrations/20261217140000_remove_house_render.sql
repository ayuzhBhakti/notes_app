-- Removes the AI's realistic picture of a house (owner's decision, 2026-12-17: "remove the feature
-- of realistic picture"; docs/HOUSE_3D_PLAN.md). Undoes 20261217130000_house_render.sql, except:
--
--   house_usage.kind and the key (user_id, day, kind) STAY. The plan functions house_take_quota,
--   house_return_quota and house_quota_used count kind = 'plan' and are left exactly as that
--   migration wrote them: dropping the column would rewrite them again for nothing. Only 'plan'
--   rows are allowed from now on.
--
-- What goes:
--   functions  house_take_render_quota, house_return_render_quota, house_render_quota_used
--   table      house_render_days; every house_usage row of kind 'render'
--   columns    house_sessions.render_path, render_hash, render_started_at
--   app_config house_3d_enabled, house_render_daily_limit, house_render_global_daily_cap,
--              house_render_model
--   bucket     house-renders, but only once it is empty (see below)
--
-- The bucket. Supabase does not let SQL delete a stored file (a row deleted from storage.objects
-- leaves the file's bytes behind, out of reach of the Storage API), so this migration never
-- touches storage.objects. Empty the bucket through the Storage API FIRST (it held 1 picture on
-- 2026-12-17), in the dashboard (Storage > house-renders > select all > Delete) or with:
--   supabase storage rm -r ss:///house-renders --linked --experimental
-- Then this migration deletes the empty bucket. If the bucket still holds files, the bucket is
-- left in place with a WARNING and nothing else fails; empty it and run:
--   delete from storage.buckets where id = 'house-renders';
--
-- Safe to run twice.
--
-- Rollback (everything comes back, switched off): drop the constraint this file tightens, then run
-- 20261217130000_house_render.sql again (it is safe to run twice and re-adds the functions, the
-- table, the columns, the bucket and the rows with house_3d_enabled = 'false'):
--   alter table public.house_usage drop constraint house_usage_kind_check;
--   supabase db query --linked -f supabase/migrations/20261217130000_house_render.sql
-- The picture that was made is not restored.

-- ---- The picture allowance ----

drop function if exists public.house_take_render_quota(uuid, integer, integer);
drop function if exists public.house_return_render_quota(uuid, date);
drop function if exists public.house_render_quota_used(uuid);

drop table if exists public.house_render_days;

-- ---- house_usage: plans only, the key unchanged ----

delete from public.house_usage where kind <> 'plan';

alter table public.house_usage drop constraint if exists house_usage_kind_check;
alter table public.house_usage add constraint house_usage_kind_check check (kind = 'plan');

comment on table public.house_usage is
  'Plans made by a user on a day (India time), for the daily limit; kind is always plan. Service role only.';

-- ---- The saved picture of a plot ----

alter table public.house_sessions
  drop column if exists render_path,
  drop column if exists render_hash,
  drop column if exists render_started_at;

-- ---- Settings ----

delete from public.app_config
where key in ('house_3d_enabled', 'house_render_daily_limit', 'house_render_global_daily_cap', 'house_render_model');

-- ---- The private bucket, once it is empty ----

do $$
declare
  v_files bigint;
begin
  -- Supabase always has the storage schema; a bare Postgres (a scratch test) may not.
  if to_regclass('storage.buckets') is null or to_regclass('storage.objects') is null then
    return;
  end if;
  if not exists (select 1 from storage.buckets where id = 'house-renders') then
    return;
  end if;
  select count(*) into v_files from storage.objects where bucket_id = 'house-renders';
  if v_files > 0 then
    raise warning 'Bucket house-renders still holds % file(s) and was kept. Empty it through the Storage API (dashboard, or: supabase storage rm -r ss:///house-renders --linked --experimental), then run: delete from storage.buckets where id = ''house-renders'';', v_files;
    return;
  end if;
  begin
    delete from storage.buckets where id = 'house-renders';
  exception when others then
    raise warning 'Bucket house-renders could not be deleted (%). Delete it in the dashboard (Storage).', sqlstate;
  end;
end;
$$;
