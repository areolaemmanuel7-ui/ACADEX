-- Tighten execution privileges for trigger/admin-only profile functions.
-- Trigger execution remains valid; PostgreSQL checks EXECUTE when the trigger is created.
ALTER FUNCTION public.acadex_prepare_profile_username()
  SET search_path = '';
REVOKE ALL ON FUNCTION public.acadex_prepare_profile_username() FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION public.protect_profile_verification_fields() FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION public.acadex_list_pending_student_profiles_full() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.acadex_list_pending_student_profiles_full() TO authenticated;
