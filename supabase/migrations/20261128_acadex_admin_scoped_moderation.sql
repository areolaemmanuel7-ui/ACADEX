-- ACADEX additive module administration and scoped moderation migration
create table if not exists public.acadex_admin_audit (
 id uuid primary key default gen_random_uuid(),
 actor_id uuid not null references auth.users(id) on delete restrict,
 module_key text not null,
 action text not null,
 target_table text,
 target_id uuid,
 details jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now()
);
alter table public.acadex_admin_audit enable row level security;
drop policy if exists "Super admins read ACADEX audit" on public.acadex_admin_audit;
create policy "Super admins read ACADEX audit" on public.acadex_admin_audit for select to authenticated using (private.is_acadex_super_admin());
revoke all on public.acadex_admin_audit from anon,authenticated;
grant select on public.acadex_admin_audit to authenticated;

drop policy if exists "Super admins manage admin users" on public.admin_users;
create policy "Super admins manage admin users" on public.admin_users for all to authenticated using (private.is_acadex_super_admin()) with check (private.is_acadex_super_admin());
drop policy if exists "Super admins manage module admins" on public.acadex_module_admins;
create policy "Super admins manage module admins" on public.acadex_module_admins for all to authenticated using (private.is_acadex_super_admin()) with check (private.is_acadex_super_admin());
grant select,insert,update,delete on public.admin_users,public.acadex_module_admins to authenticated;

create or replace function public.acadex_review_submission(p_module_key text,p_table text,p_id uuid,p_status text)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
declare expected_table text; affected integer;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if not private.can_manage_acadex_module(p_module_key) then raise exception 'Module administrator access required'; end if;
 if p_status not in ('approved','rejected','published','pending','open','closed','cancelled') then raise exception 'Unsupported moderation status'; end if;
 expected_table:=case p_module_key
  when 'opportunities' then 'opportunities' when 'library' then 'library_resources'
  when 'marketplace' then 'marketplace_listings' when 'events' then 'campus_events'
  when 'talent' then 'talent_profiles' when 'promotions' then 'advertisements'
  when 'elections' then 'acadex_elections' when 'connect' then 'connect_posts' else null end;
 if expected_table is null or p_table<>expected_table then raise exception 'Table is not assigned to this module'; end if;
 execute format('update public.%I set status=$1 where id=$2',expected_table) using p_status,p_id;
 get diagnostics affected=row_count;
 if affected=0 then raise exception 'Submission not found'; end if;
 insert into public.acadex_admin_audit(actor_id,module_key,action,target_table,target_id,details)
 values(auth.uid(),p_module_key,'submission_status_changed',expected_table,p_id,jsonb_build_object('status',p_status));
end $$;
revoke all on function public.acadex_review_submission(text,text,uuid,text) from public,anon;
grant execute on function public.acadex_review_submission(text,text,uuid,text) to authenticated;

create or replace function public.acadex_review_candidate(p_candidate_id uuid,p_status text)
returns void language plpgsql security definer set search_path=public,private,pg_temp as $$
begin
 if auth.uid() is null or not private.can_manage_acadex_module('elections') then raise exception 'Election administrator access required'; end if;
 if p_status not in ('approved','rejected','pending') then raise exception 'Unsupported candidate status'; end if;
 update public.acadex_election_candidates set status=p_status where id=p_candidate_id;
 if not found then raise exception 'Candidate not found'; end if;
 insert into public.acadex_admin_audit(actor_id,module_key,action,target_table,target_id,details)
 values(auth.uid(),'elections','candidate_status_changed','acadex_election_candidates',p_candidate_id,jsonb_build_object('status',p_status));
end $$;
revoke all on function public.acadex_review_candidate(uuid,text) from public,anon;
grant execute on function public.acadex_review_candidate(uuid,text) to authenticated;
