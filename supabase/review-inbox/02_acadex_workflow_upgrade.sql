-- ACADEX workflow upgrade. Additive and idempotent: no existing table is altered or dropped.
-- Run on a Supabase branch (or after a backup) AFTER 01_preflight_readonly.sql looks right.
begin;

create schema if not exists private;

-- ---------- Permission helpers (fail closed: unknown user = false) ----------
create or replace function private.acadex_is_super_admin()
returns boolean language sql stable security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.admin_users a
    where coalesce(to_jsonb(a)->>'user_id', to_jsonb(a)->>'id') = auth.uid()::text
      and to_jsonb(a)->>'role' = 'super_admin'
  );
$$;

create or replace function private.acadex_is_module_admin(p_module text)
returns boolean language sql stable security definer
set search_path = public, pg_temp
as $$
  select private.acadex_is_super_admin() or exists (
    select 1 from public.acadex_module_admins m
    where coalesce(to_jsonb(m)->>'user_id', to_jsonb(m)->>'admin_id') = auth.uid()::text
      and coalesce(to_jsonb(m)->>'module_key', to_jsonb(m)->>'module') = p_module
  );
$$;

grant usage on schema private to authenticated;
revoke all on function private.acadex_is_super_admin() from public, anon;
revoke all on function private.acadex_is_module_admin(text) from public, anon;
grant execute on function private.acadex_is_super_admin() to authenticated;
grant execute on function private.acadex_is_module_admin(text) to authenticated;

-- ---------- 1. Module registry (one source of truth for navigation) ----------
create table if not exists public.acadex_modules (
  module_key text primary key check (module_key ~ '^[a-z_]{2,30}$'),
  title text not null,
  summary text not null default '',
  sort_order int not null default 100,
  is_enabled boolean not null default true,
  requires_verified boolean not null default true
);
alter table public.acadex_modules enable row level security;

insert into public.acadex_modules (module_key, title, summary, sort_order, requires_verified) values
  ('opportunity','Opportunity Hub','Jobs, internships and scholarships',10,true),
  ('library','Academic Library','Notes, research and course materials',20,true),
  ('marketplace','Campus Marketplace','Student listings and services',30,true),
  ('events','Events & Organisers','Events, RSVPs and ticket check-in',40,true),
  ('talent','Talent Exchange','Skills and portfolios for collaboration',50,true),
  ('promotions','Community Promotions','Sponsored campaigns',60,true),
  ('profiles','Student Profiles','Identity, portfolio and verification',70,false),
  ('elections','Campus Voting & Elections','Elections, candidates and one-vote ballots',80,true),
  ('connect','ACADEX Connect','Feed, chats and communities',90,true)
on conflict (module_key) do nothing;  -- align keys with your ?module= values

drop policy if exists acadex_modules_read on public.acadex_modules;
create policy acadex_modules_read on public.acadex_modules for select to authenticated
  using (is_enabled or (select private.acadex_is_super_admin()));
drop policy if exists acadex_modules_write on public.acadex_modules;
create policy acadex_modules_write on public.acadex_modules for all to authenticated
  using ((select private.acadex_is_super_admin()))
  with check ((select private.acadex_is_super_admin()));
revoke all on public.acadex_modules from anon;

-- ---------- 2. Workflow timeline (append-only, written only through the RPC) ----------
create table if not exists public.acadex_workflow_events (
  id bigint generated always as identity primary key,
  module_key text not null references public.acadex_modules(module_key),
  record_table text not null,
  record_id text not null,
  subject_user_id uuid,
  from_status text,
  to_status text not null check (to_status ~ '^[a-z_]{2,40}$'),
  note text check (char_length(note) <= 1000),
  actor_id uuid default auth.uid(),
  created_at timestamptz not null default now()
);
alter table public.acadex_workflow_events enable row level security;
create index if not exists acadex_wf_module_idx on public.acadex_workflow_events (module_key, created_at desc);
create index if not exists acadex_wf_subject_idx on public.acadex_workflow_events (subject_user_id, created_at desc);

drop policy if exists acadex_wf_read on public.acadex_workflow_events;
create policy acadex_wf_read on public.acadex_workflow_events for select to authenticated
  using (subject_user_id = (select auth.uid()) or (select private.acadex_is_module_admin(module_key)));
revoke all on public.acadex_workflow_events from anon, authenticated;
grant select on public.acadex_workflow_events to authenticated;

-- ---------- 3. Notifications (own rows only; students may only mark read) ----------
create table if not exists public.acadex_notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  module_key text references public.acadex_modules(module_key),
  title text not null check (char_length(title) <= 140),
  body text check (char_length(body) <= 1000),
  link text,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.acadex_notifications enable row level security;
create index if not exists acadex_notes_user_idx on public.acadex_notifications (user_id, is_read, created_at desc);

drop policy if exists acadex_notes_read on public.acadex_notifications;
create policy acadex_notes_read on public.acadex_notifications for select to authenticated
  using (user_id = (select auth.uid()));
drop policy if exists acadex_notes_mark on public.acadex_notifications;
create policy acadex_notes_mark on public.acadex_notifications for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
revoke all on public.acadex_notifications from anon, authenticated;
grant select on public.acadex_notifications to authenticated;
grant update (is_read) on public.acadex_notifications to authenticated;

do $$ begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables
                     where pubname = 'supabase_realtime' and schemaname = 'public'
                       and tablename = 'acadex_notifications') then
    alter publication supabase_realtime add table public.acadex_notifications;
  end if;
end $$;

-- ---------- 4. Release ledger (handover item P3: one verified record per release) ----------
create table if not exists public.acadex_release_ledger (
  id bigint generated always as identity primary key,
  released_at timestamptz not null default now(),
  git_sha text not null,
  netlify_deploy_id text,
  environment text not null default 'production',
  status text not null check (status in ('building','live','failed','rolled_back')),
  notes text,
  recorded_by uuid default auth.uid()
);
alter table public.acadex_release_ledger enable row level security;
drop policy if exists acadex_release_admin on public.acadex_release_ledger;
create policy acadex_release_admin on public.acadex_release_ledger for all to authenticated
  using ((select private.acadex_is_super_admin()))
  with check ((select private.acadex_is_super_admin()));
revoke all on public.acadex_release_ledger from anon;

-- ---------- 5. RPCs ----------
-- What the signed-in user may see. The interface builds navigation from this, never from the browser.
create or replace function public.acadex_my_access()
returns jsonb language sql stable security definer
set search_path = public, pg_temp
as $$
  select jsonb_build_object(
    'signed_in', auth.uid() is not null,
    'super_admin', coalesce(private.acadex_is_super_admin(), false),
    'admin_modules', coalesce((select jsonb_agg(m.module_key) from public.acadex_modules m
                               where private.acadex_is_module_admin(m.module_key)), '[]'::jsonb),
    'modules', coalesce((select jsonb_agg(to_jsonb(x) order by x.sort_order)
                         from (select module_key, title, summary, sort_order, requires_verified
                               from public.acadex_modules where is_enabled) x), '[]'::jsonb)
  );
$$;

-- Record a status change and notify the student. Module admins only.
create or replace function public.acadex_record_workflow_event(
  p_module text, p_table text, p_record text,
  p_from text, p_to text, p_note text default null, p_subject uuid default null)
returns bigint language plpgsql security definer
set search_path = public, pg_temp
as $$
declare v_id bigint;
begin
  if auth.uid() is null then
    raise exception 'Sign in required' using errcode = '28000';
  end if;
  if not private.acadex_is_module_admin(p_module) then
    raise exception 'Not permitted for module %', p_module using errcode = '42501';
  end if;
  insert into public.acadex_workflow_events
    (module_key, record_table, record_id, subject_user_id, from_status, to_status, note)
  values (p_module, p_table, p_record, p_subject, p_from, p_to, p_note)
  returning id into v_id;

  if p_subject is not null then
    insert into public.acadex_notifications (user_id, module_key, title, body, link)
    values (p_subject, p_module,
            format('Status updated: %s', replace(p_to, '_', ' ')),
            p_note, '?module=' || p_module);
  end if;
  return v_id;
end $$;

revoke all on function public.acadex_my_access() from public, anon;
revoke all on function public.acadex_record_workflow_event(text,text,text,text,text,text,uuid) from public, anon;
grant execute on function public.acadex_my_access() to authenticated;
grant execute on function public.acadex_record_workflow_event(text,text,text,text,text,text,uuid) to authenticated;

commit;

-- ---------- Verify (sign in as a test student, then as an admin) ----------
-- select public.acadex_my_access();
-- select * from public.acadex_notifications;        -- own rows only
-- select public.acadex_record_workflow_event('events','events','test','pending','approved','Test note', null); -- admin only
