-- Adds every mandate from before 20261229180000 to the registry (subscription_mandates). Reads the
-- payment tables and writes only the registry; its triggers were already live when this runs, so no
-- mandate is missed in between. Re-runnable: the result depends only on the source tables.
-- Nothing depends on these rows: PhonePe mandates all come after the triggers.
SELECT public.subscription_mandates_backfill(NULL);
