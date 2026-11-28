-- ACADEX platform completion migration (additive; existing content and student records preserved).
-- Module registry, profile data and legacy event tables are not dropped or renamed.

create table if not exists public.acadex_admin_audit (
 id uuid primary key default gen_random_uuid(), actor_id uuid not null references auth.users(id) on delete restrict,
 module_key text not null, action text not null, target_table text, target_id uuid,
 details jsonb not null default '{}'::jsonb, created_at timestamptz not null default now()
);
alter table public.acadex_admin_audit enable row level security;
drop policy if exists "Super admins read ACADEX audit" on public.acadex_admin_audit;
create policy "Super admins read ACADEX audit" on public.acadex_admin_audit for select to authenticated using(private.is_acadex_super_admin());
revoke all on public.acadex_admin_audit from anon,authenticated;
grant select on public.acadex_admin_audit to authenticated;

-- Super Admin assignment controls and Module Admin read scope.
drop policy if exists "acadex_admin_self_read" on public.admin_users;
drop policy if exists "Super admins manage admin users" on public.admin_users;
drop policy if exists "Admin users read own or super admin" on public.admin_users;
drop policy if exists "Super admins insert admin users" on public.admin_users;
drop policy if exists "Super admins update admin users" on public.admin_users;
drop policy if exists "Super admins delete admin users" on public.admin_users;
create policy "Admin users read own or super admin" on public.admin_users for select to authenticated using(user_id=(select auth.uid()) or private.is_acadex_super_admin());
create policy "Super admins insert admin users" on public.admin_users for insert to authenticated with check(private.is_acadex_super_admin());
create policy "Super admins update admin users" on public.admin_users for update to authenticated using(private.is_acadex_super_admin()) with check(private.is_acadex_super_admin());
create policy "Super admins delete admin users" on public.admin_users for delete to authenticated using(private.is_acadex_super_admin());

drop policy if exists "Admins read own assignments" on public.acadex_module_admins;
drop policy if exists "Super admins manage module admins" on public.acadex_module_admins;
drop policy if exists "Module admins read own or super admin" on public.acadex_module_admins;
drop policy if exists "Super admins insert module admins" on public.acadex_module_admins;
drop policy if exists "Super admins update module admins" on public.acadex_module_admins;
drop policy if exists "Super admins delete module admins" on public.acadex_module_admins;
create policy "Module admins read own or super admin" on public.acadex_module_admins for select to authenticated using(user_id=(select auth.uid()) or private.is_acadex_super_admin());
create policy "Super admins insert module admins" on public.acadex_module_admins for insert to authenticated with check(private.is_acadex_super_admin());
create policy "Super admins update module admins" on public.acadex_module_admins for update to authenticated using(private.is_acadex_super_admin()) with check(private.is_acadex_super_admin());
create policy "Super admins delete module admins" on public.acadex_module_admins for delete to authenticated using(private.is_acadex_super_admin());
grant select,insert,update,delete on public.admin_users,public.acadex_module_admins to authenticated;

-- Module-specific queue visibility; writes happen through the scoped RPC below.
drop policy if exists "acadex_public_read" on public.opportunities;
create policy "acadex_public_read" on public.opportunities for select to anon,authenticated using(status in ('approved','published') or (select auth.uid())=user_id or private.can_manage_acadex_module('opportunities'));
drop policy if exists "acadex_public_read" on public.library_resources;
create policy "acadex_public_read" on public.library_resources for select to anon,authenticated using(status in ('approved','published') or (select auth.uid())=user_id or private.can_manage_acadex_module('library'));
drop policy if exists "acadex_public_read" on public.marketplace_listings;
create policy "acadex_public_read" on public.marketplace_listings for select to anon,authenticated using(status in ('approved','published') or (select auth.uid())=user_id or private.can_manage_acadex_module('marketplace'));
drop policy if exists "acadex_public_read" on public.campus_events;
create policy "acadex_public_read" on public.campus_events for select to anon,authenticated using(status in ('approved','published') or (select auth.uid())=user_id or private.can_manage_acadex_module('events'));
drop policy if exists "acadex_public_read" on public.talent_profiles;
create policy "acadex_public_read" on public.talent_profiles for select to anon,authenticated using(status in ('approved','published') or (select auth.uid())=user_id or private.can_manage_acadex_module('talent'));
drop policy if exists "acadex_public_read" on public.advertisements;
create policy "acadex_public_read" on public.advertisements for select to anon,authenticated using(status in ('approved','published') or (select auth.uid())=user_id or private.can_manage_acadex_module('promotions'));
drop policy if exists "Signed-in users read published Connect posts" on public.connect_posts;
create policy "Signed-in users read published Connect posts" on public.connect_posts for select to authenticated using(status='published' or author_id=(select auth.uid()) or private.can_manage_acadex_module('connect'));

-- Security-definer implementations live in the non-exposed private schema.
create or replace function private.acadex_review_submission(p_module_key text,p_table text,p_id uuid,p_status text)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
declare expected_table text; affected integer;
begin
 if auth.uid() is null or not private.can_manage_acadex_module(p_module_key) then raise exception 'Module administrator access required'; end if;
 if p_status not in ('approved','rejected','published','pending','open','closed','cancelled') then raise exception 'Unsupported status'; end if;
 expected_table:=case p_module_key when 'opportunities' then 'opportunities' when 'library' then 'library_resources' when 'marketplace' then 'marketplace_listings' when 'events' then 'campus_events' when 'talent' then 'talent_profiles' when 'promotions' then 'advertisements' when 'elections' then 'acadex_elections' when 'connect' then 'connect_posts' else null end;
 if expected_table is null or p_table<>expected_table then raise exception 'Table is not assigned to this module'; end if;
 execute format('update public.%I set status=$1 where id=$2',expected_table) using p_status,p_id;
 get diagnostics affected=row_count; if affected=0 then raise exception 'Submission not found'; end if;
 insert into public.acadex_admin_audit(actor_id,module_key,action,target_table,target_id,details) values(auth.uid(),p_module_key,'submission_status_changed',expected_table,p_id,jsonb_build_object('status',p_status));
end $$;
revoke all on function private.acadex_review_submission(text,text,uuid,text) from public,anon;
grant usage on schema private to authenticated;
grant execute on function private.acadex_review_submission(text,text,uuid,text) to authenticated;
create or replace function public.acadex_review_submission(p_module_key text,p_table text,p_id uuid,p_status text)
returns void language sql security invoker set search_path=public,private,pg_temp as $$ select private.acadex_review_submission(p_module_key,p_table,p_id,p_status) $$;
revoke all on function public.acadex_review_submission(text,text,uuid,text) from public,anon;
grant execute on function public.acadex_review_submission(text,text,uuid,text) to authenticated;

create or replace function private.acadex_review_candidate(p_candidate_id uuid,p_status text)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
begin
 if auth.uid() is null or not private.can_manage_acadex_module('elections') then raise exception 'Election administrator access required'; end if;
 if p_status not in ('approved','rejected','pending') then raise exception 'Unsupported candidate status'; end if;
 update public.acadex_election_candidates set status=p_status where id=p_candidate_id;
 if not found then raise exception 'Candidate not found'; end if;
 insert into public.acadex_admin_audit(actor_id,module_key,action,target_table,target_id,details) values(auth.uid(),'elections','candidate_status_changed','acadex_election_candidates',p_candidate_id,jsonb_build_object('status',p_status));
end $$;
revoke all on function private.acadex_review_candidate(uuid,text) from public,anon;
grant execute on function private.acadex_review_candidate(uuid,text) to authenticated;
create or replace function public.acadex_review_candidate(p_candidate_id uuid,p_status text)
returns void language sql security invoker set search_path=public,private,pg_temp as $$ select private.acadex_review_candidate(p_candidate_id,p_status) $$;
revoke all on function public.acadex_review_candidate(uuid,text) from public,anon;
grant execute on function public.acadex_review_candidate(uuid,text) to authenticated;

-- Private student data is not exposed through the public profile API.
drop policy if exists "acadex_profiles_select_secure" on public.profiles;
drop policy if exists "ACADEX student directory read" on public.profiles;
create policy "ACADEX student directory read" on public.profiles for select to authenticated using(true);
revoke select on public.profiles from anon,authenticated;
grant select(id,full_name,university,faculty,department,course_of_study,academic_level,avatar_url,bio,created_at,updated_at) on public.profiles to authenticated;
revoke update on public.profiles from authenticated;
grant update(full_name,university,faculty,department,course_of_study,academic_level,avatar_url,bio,updated_at) on public.profiles to authenticated;

create or replace function private.acadex_find_student_by_email(p_email text)
returns table(id uuid,full_name text,email text) language plpgsql security definer set search_path=public,private,pg_temp as $$
begin
 if not private.is_acadex_super_admin() then raise exception 'Super Admin access required'; end if;
 return query select u.id,coalesce(p.full_name,u.raw_user_meta_data->>'full_name','Student')::text,u.email::text from auth.users u left join public.profiles p on p.id=u.id where lower(u.email)=lower(trim(p_email)) limit 1;
end $$;
revoke all on function private.acadex_find_student_by_email(text) from public,anon;
grant execute on function private.acadex_find_student_by_email(text) to authenticated;
create or replace function public.acadex_find_student_by_email(p_email text)
returns table(id uuid,full_name text,email text) language sql security invoker set search_path=public,private,pg_temp as $$ select * from private.acadex_find_student_by_email(p_email) $$;
revoke all on function public.acadex_find_student_by_email(text) from public,anon;
grant execute on function public.acadex_find_student_by_email(text) to authenticated;

-- Event ticket QR codes store only a SHA-256 hash. The edge function checks organiser scope and redeems once.
create table if not exists public.acadex_event_tickets(id uuid primary key default gen_random_uuid(),event_id uuid not null references public.campus_events(id) on delete cascade,attendee_id uuid not null references auth.users(id) on delete cascade,token_hash text not null unique,checked_in_at timestamptz,created_at timestamptz not null default now(),unique(event_id,attendee_id));
alter table public.acadex_event_tickets enable row level security;
drop policy if exists "Students view own event tickets" on public.acadex_event_tickets;
create policy "Students view own event tickets" on public.acadex_event_tickets for select to authenticated using(attendee_id=(select auth.uid()));
drop policy if exists "Students create own event tickets" on public.acadex_event_tickets;
create policy "Students create own event tickets" on public.acadex_event_tickets for insert to authenticated with check(attendee_id=(select auth.uid()) and exists(select 1 from public.campus_events e where e.id=event_id and e.status in ('approved','published')));
drop policy if exists "Students renew own event tickets" on public.acadex_event_tickets;
create policy "Students renew own event tickets" on public.acadex_event_tickets for update to authenticated using(attendee_id=(select auth.uid()) and checked_in_at is null) with check(attendee_id=(select auth.uid()) and checked_in_at is null and exists(select 1 from public.campus_events e where e.id=event_id and e.status in ('approved','published')));
grant select,insert,update on public.acadex_event_tickets to authenticated;
create index if not exists acadex_admin_audit_actor_id_idx on public.acadex_admin_audit(actor_id);
create index if not exists acadex_election_candidates_student_id_idx on public.acadex_election_candidates(student_id);
create index if not exists acadex_election_votes_candidate_id_idx on public.acadex_election_votes(candidate_id);
create index if not exists acadex_election_votes_voter_id_idx on public.acadex_election_votes(voter_id);
create index if not exists acadex_elections_created_by_idx on public.acadex_elections(created_by);
create index if not exists acadex_event_tickets_attendee_id_idx on public.acadex_event_tickets(attendee_id);
drop index if exists public.connect_community_members_user_idx;

create or replace function public.acadex_can_checkin_event(p_event_id uuid)
returns boolean language sql stable security invoker set search_path=public,private,pg_temp as $$ select auth.uid() is not null and (exists(select 1 from public.campus_events e where e.id=p_event_id and e.user_id=auth.uid()) or private.can_manage_acadex_module('events')) $$;
revoke all on function public.acadex_can_checkin_event(uuid) from public,anon;
grant execute on function public.acadex_can_checkin_event(uuid) to authenticated;
