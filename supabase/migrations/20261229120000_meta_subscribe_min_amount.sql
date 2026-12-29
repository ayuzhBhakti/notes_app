-- Meta Subscribe only for a first payment of the full price (owner's decision, 2026-12-29; the same
-- rule as CashAlert's D-78). Read by cashfree-webhook, verify-cashfree-subscription and
-- on-demand-debits. Blank or missing: no minimum. Lower it whenever a plan is priced below it, or
-- that plan sends Meta no Subscribe at all.
INSERT INTO public.app_config (key, value, is_public) VALUES
  ('meta_subscribe_min_amount', '499', false)
ON CONFLICT (key) DO NOTHING;
