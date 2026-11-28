-- Keep profile email private to Auth and Super Admin-only lookup RPCs.
revoke update on table public.profiles from public,anon,authenticated;
revoke update(email) on table public.profiles from public,anon,authenticated;
grant update(full_name,university,faculty,department,course_of_study,academic_level,avatar_url,bio,updated_at) on table public.profiles to authenticated;