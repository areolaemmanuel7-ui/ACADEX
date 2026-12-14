-- ACADEX preflight. READ-ONLY: changes nothing. Run first, check the results.
-- 1) The upgrade looks up admins by these columns. Confirm user_id (or id) and role exist.
select table_name, column_name, data_type
from information_schema.columns
where table_schema = 'public'
  and table_name in ('admin_users', 'acadex_module_admins', 'student_profiles')
order by table_name, ordinal_position;

-- 2) Confirm at least one super admin exists (count only, no personal data).
select count(*) as super_admins
from public.admin_users a
where to_jsonb(a)->>'role' = 'super_admin';

-- 3) Confirm the new objects do not already exist (expect 0 rows).
select tablename from pg_tables
where schemaname = 'public'
  and tablename in ('acadex_modules','acadex_workflow_events','acadex_notifications','acadex_release_ledger');
