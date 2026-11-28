-- ACADEX student directory repair.
-- The frontend already calls acadex_search_students, but this RPC was absent
-- from the committed migrations. Keep the privileged lookup in the non-exposed
-- private schema and expose only an authenticated invoker wrapper.
create or replace function private.acadex_search_students(p_query text)
returns table (
  id uuid,
  full_name text,
  username text,
  university text,
  department text,
  avatar_url text
)
language sql
stable
security definer
set search_path = ''
as $$
  with input as (
    select lower(trim(regexp_replace(coalesce(p_query, ''), '^@', ''))) as q
  )
  select
    p.id,
    coalesce(p.full_name, 'ACADEX student')::text,
    p.username::text,
    p.university::text,
    p.department::text,
    p.avatar_url::text
  from public.profiles p
  cross join input i
  where (select auth.uid()) is not null
    and length(i.q) between 1 and 40
    and p.verification_status = 'verified'
    and (
      left(lower(coalesce(p.username, '')), length(i.q)) = i.q
      or position(i.q in lower(coalesce(p.full_name, ''))) > 0
    )
  order by
    case when lower(coalesce(p.username, '')) = i.q then 0
         when left(lower(coalesce(p.username, '')), length(i.q)) = i.q then 1
         else 2 end,
    lower(coalesce(p.full_name, ''))
  limit 12;
$$;

revoke all on function private.acadex_search_students(text) from public, anon, authenticated;
grant usage on schema private to authenticated;
grant execute on function private.acadex_search_students(text) to authenticated;

create or replace function public.acadex_search_students(p_query text)
returns table (
  id uuid,
  full_name text,
  username text,
  university text,
  department text,
  avatar_url text
)
language sql
stable
security invoker
set search_path = ''
as $$
  select * from private.acadex_search_students(p_query);
$$;

revoke all on function public.acadex_search_students(text) from public, anon;
grant execute on function public.acadex_search_students(text) to authenticated;

create index if not exists acadex_profiles_verified_username_idx
  on public.profiles (lower(username))
  where verification_status = 'verified' and username is not null;

create index if not exists acadex_profiles_verified_full_name_idx
  on public.profiles (lower(full_name))
  where verification_status = 'verified' and full_name is not null;

-- Username is an intentionally public profile field used for @mentions and author labels.
grant select (username) on public.profiles to authenticated;
