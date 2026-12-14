-- Removes ONLY what 02_acadex_workflow_upgrade.sql created. Existing ACADEX tables are untouched.
begin;
drop function if exists public.acadex_record_workflow_event(text,text,text,text,text,text,uuid);
drop function if exists public.acadex_my_access();
drop table if exists public.acadex_release_ledger;
drop table if exists public.acadex_notifications;
drop table if exists public.acadex_workflow_events;
drop table if exists public.acadex_modules;
drop function if exists private.acadex_is_module_admin(text);
drop function if exists private.acadex_is_super_admin();
commit;
