-- Optimize RLS policies by evaluating stable Supabase auth helpers once per statement.
-- This preserves each policy's command, role list, permissive/restrictive mode,
-- USING expression, and WITH CHECK expression. No rows or grants are changed.

DO $optimize_rls_auth_calls$
DECLARE
  pol record;
  v_ddl text;
  v_using text;
  v_check text;
  changed integer := 0;
BEGIN
  FOR pol IN
    SELECT *
    FROM pg_policies
    WHERE schemaname = 'public'
      AND (
        coalesce(qual, '') || ' ' || coalesce(with_check, '')
      ) ~ 'auth\.(uid|jwt|role)\(\)'
      AND (
        coalesce(qual, '') || ' ' || coalesce(with_check, '')
      ) !~ '\( *SELECT +auth\.(uid|jwt|role)\(\)'
  LOOP
    v_using := pol.qual;
    v_check := pol.with_check;

    IF v_using IS NOT NULL THEN
      v_using := replace(v_using, 'auth.uid()', '(select auth.uid())');
      v_using := replace(v_using, 'auth.jwt()', '(select auth.jwt())');
      v_using := replace(v_using, 'auth.role()', '(select auth.role())');
    END IF;

    IF v_check IS NOT NULL THEN
      v_check := replace(v_check, 'auth.uid()', '(select auth.uid())');
      v_check := replace(v_check, 'auth.jwt()', '(select auth.jwt())');
      v_check := replace(v_check, 'auth.role()', '(select auth.role())');
    END IF;

    EXECUTE format(
      'DROP POLICY %I ON %I.%I',
      pol.policyname,
      pol.schemaname,
      pol.tablename
    );

    v_ddl := format(
      'CREATE POLICY %I ON %I.%I AS %s FOR %s TO %s',
      pol.policyname,
      pol.schemaname,
      pol.tablename,
      pol.permissive,
      pol.cmd,
      array_to_string(pol.roles, ', ')
    );

    IF v_using IS NOT NULL THEN
      v_ddl := v_ddl || format(' USING (%s)', v_using);
    END IF;

    IF v_check IS NOT NULL THEN
      v_ddl := v_ddl || format(' WITH CHECK (%s)', v_check);
    END IF;

    EXECUTE v_ddl;
    changed := changed + 1;
  END LOOP;

  RAISE NOTICE 'Optimized % RLS policies', changed;
END
$optimize_rls_auth_calls$;

DO $verify_rls_auth_calls$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM pg_policies
    WHERE schemaname = 'public'
      AND (
        coalesce(qual, '') || ' ' || coalesce(with_check, '')
      ) ~ 'auth\.(uid|jwt|role)\(\)'
      AND (
        coalesce(qual, '') || ' ' || coalesce(with_check, '')
      ) !~ '\( *SELECT +auth\.(uid|jwt|role)\(\)'
  ) THEN
    RAISE EXCEPTION 'Unoptimized direct auth helper calls remain in public RLS policies';
  END IF;
END
$verify_rls_auth_calls$;
