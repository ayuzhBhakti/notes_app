-- Which Google Play in-app updates the app runs, switched from here so that
-- changing them needs no app release. Public: a forced update has to reach the
-- sign-in screen, before anyone is logged in.
--
--   update_min_version_code   whole number. An install whose versionCode is
--                             below it must update before it can be used
--                             (Play's immediate update). 0 forces nothing.
--   update_flexible_enabled   'true' offers Play's background update when Play
--                             has a newer version. Anything else is off.
--
-- To test: set the first to the new build's versionCode, or the second to
-- 'true'. To roll back: '0' and 'false'.
INSERT INTO public.app_config (key, value, is_public) VALUES
  ('update_min_version_code', '0', true),
  ('update_flexible_enabled', 'false', true)
ON CONFLICT (key) DO NOTHING;
