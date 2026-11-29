-- Harden SECURITY DEFINER functions against search_path object shadowing.
-- All referenced application objects in these function bodies are schema-qualified.
ALTER FUNCTION private.acadex_find_student_by_email(text) SET search_path = '';
ALTER FUNCTION private.acadex_review_candidate(uuid, text) SET search_path = '';
ALTER FUNCTION private.acadex_review_report(uuid, text) SET search_path = '';
ALTER FUNCTION private.acadex_review_submission(text, text, uuid, text) SET search_path = '';
ALTER FUNCTION private.acadex_touch_connect_conversation() SET search_path = '';
ALTER FUNCTION public.acadex_create_connect_community(text, text) SET search_path = '';
ALTER FUNCTION public.acadex_list_pending_student_profiles() SET search_path = '';
ALTER FUNCTION public.acadex_list_pending_student_profiles_full() SET search_path = '';
ALTER FUNCTION public.acadex_review_student_profile(uuid, text) SET search_path = '';
ALTER FUNCTION public.acadex_start_direct_chat(uuid, text) SET search_path = '';
