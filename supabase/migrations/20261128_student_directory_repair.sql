-- ACADEX student directory repair.
-- The browser calls acadex_search_students, but this RPC was missing from the
-- committed migrations. Keep directory reads limited to verified profiles and
-- return only fields intended for student discovery.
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
security definer
set search_path = public, pg_temp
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
  where auth.uid() is not null
    and length(i.q) between 1 and 40
    and p.verification_status = 'verified'
    and (
      lower(coalesce(p.username, '')) like replace(replace(i.q, '%', '\\%'), '_', '\\_') || '%' escape '\\'
      or lower(coalesce(p.full_name, '')) like '%' || replace(replace(i.q, '%', '\\%'), '_', '\\_') || '%' escape '\\'
    )
  order by
    case when lower(coalesce(p.username, '')) = i.q then 0
         when lower(coalesce(p.username, '')) like i.q || '%' then 1
         else 2 end,
    lower(coalesce(p.full_name, ''))
  limit 12;
$$;

revoke all on function public.acadex_search_students(text) from public, anon;
grant execute on function public.acadex_search_students(text) to authenticated;

create index if not exists acadex_profiles_verified_username_idx
  on public.profiles (lower(username))
  where verification_status = 'verified' and username is not null;

create index if not exists acadex_profiles_verified_full_name_idx
  on public.profiles (lower(full_name))
  where verification_status = 'verified' and full_name is not null;
