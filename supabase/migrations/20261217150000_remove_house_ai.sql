-- House plans are made by code only since 2026-12-17 (owner: "remove this costing completely"):
-- house-generate no longer calls OpenRouter, so its key and model rows go. The planner is
-- _shared/house_plan_v2.ts; the user's wishes are choices, not typed text.
--
-- Push this only after the house-generate that does not read these rows is deployed (an older one
-- reads a missing key as "no AI": plans still come from the rules, and typed changes are refused).
--
-- Rollback: insert the two rows again (the key is secret: the owner pastes it in the Table Editor).
--   insert into public.app_config (key, value, is_public) values
--     ('openrouter_api_key', '', false), ('openrouter_model', 'google/gemini-2.5-flash', false)
--   on conflict (key) do nothing;

delete from public.app_config where key in ('openrouter_api_key', 'openrouter_model');
