-- House plans ask their model through OpenRouter, like CashAlert's parse-udhaar-command (owner's
-- decision, 2026-12-15). Same two rows as there, both private. Fill in the key in the Table
-- Editor; never put it in a migration.
--   openrouter_api_key  Blank: plans are made from the built-in rules, and a change request is
--                       refused.
--   openrouter_model    Any OpenRouter model with structured outputs. Blank: the function's default.
--
-- To undo:
--   delete from public.app_config where key in ('openrouter_api_key', 'openrouter_model');
insert into public.app_config (key, value, is_public) values
  ('openrouter_api_key', '', false),
  ('openrouter_model', 'google/gemini-2.5-flash', false)
on conflict (key) do update set is_public = false;

-- The rows this replaces, never used: removed only while still blank.
delete from public.app_config
where key in ('anthropic_api_key', 'house_ai_model') and coalesce(trim(value), '') = '';
