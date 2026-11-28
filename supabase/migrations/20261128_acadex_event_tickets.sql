-- ACADEX secure event ticketing and one-time organiser check-in
create table if not exists public.acadex_event_tickets (
 id uuid primary key default gen_random_uuid(),
 event_id uuid not null references public.campus_events(id) on delete cascade,
 attendee_id uuid not null references auth.users(id) on delete cascade,
 token_hash text not null unique,
 checked_in_at timestamptz,
 created_at timestamptz not null default now(),
 unique(event_id,attendee_id)
);
alter table public.acadex_event_tickets enable row level security;
drop policy if exists "Students view own event tickets" on public.acadex_event_tickets;
create policy "Students view own event tickets" on public.acadex_event_tickets for select to authenticated using(attendee_id=auth.uid());
drop policy if exists "Students create own event tickets" on public.acadex_event_tickets;
create policy "Students create own event tickets" on public.acadex_event_tickets for insert to authenticated with check(attendee_id=auth.uid());
drop policy if exists "Students renew own event tickets" on public.acadex_event_tickets;
create policy "Students renew own event tickets" on public.acadex_event_tickets for update to authenticated using(attendee_id=auth.uid() and checked_in_at is null) with check(attendee_id=auth.uid() and checked_in_at is null);
grant select,insert,update on public.acadex_event_tickets to authenticated;
create or replace function public.acadex_can_checkin_event(p_event_id uuid) returns boolean
language sql stable security definer set search_path=public,private,pg_temp as $$
 select auth.uid() is not null and (
  exists(select 1 from public.campus_events e where e.id=p_event_id and e.user_id=auth.uid())
  or private.can_manage_acadex_module('events')
 )
$$;
revoke all on function public.acadex_can_checkin_event(uuid) from public,anon;
grant execute on function public.acadex_can_checkin_event(uuid) to authenticated;