-- Align legacy ACADEX admin policies with the live admin_users role source.
-- The application stores admin roles in public.admin_users; it does not issue
-- app_metadata.role claims. Module admins remain limited by module-specific policies.

DO $align_admin_policies$
DECLARE
  table_name text;
  target_tables text[] := ARRAY[
    'acadex_ad_submissions',
    'acadex_ads',
    'acadex_businesses',
    'acadex_event_rsvps',
    'acadex_events',
    'acadex_marketplace_agreements',
    'acadex_marketplace_listings',
    'acadex_marketplace_payment_instructions',
    'acadex_opportunities',
    'acadex_resources'
  ];
BEGIN
  IF NOT has_function_privilege('authenticated', 'public.is_acadex_admin()', 'EXECUTE') THEN
    RAISE EXCEPTION 'Authenticated role cannot execute public.is_acadex_admin()';
  END IF;

  FOREACH table_name IN ARRAY target_tables LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', 'ACADEX admin full access', table_name);
    EXECUTE format(
      'CREATE POLICY %I ON public.%I AS PERMISSIVE FOR ALL TO authenticated USING (public.is_acadex_admin()) WITH CHECK (public.is_acadex_admin())',
      'ACADEX admin full access',
      table_name
    );
  END LOOP;
END
$align_admin_policies$;
