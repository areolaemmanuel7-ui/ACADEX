-- Protect student contact emails from broad authenticated directory reads.
-- The app uses the signed-in auth user for their own email and a restricted
-- admin RPC for verification review; public student directory queries need no email.
REVOKE SELECT ON TABLE public.profiles FROM authenticated;
GRANT SELECT (
  id, full_name, username, university, faculty, department,
  course_of_study, academic_level, avatar_url, bio,
  verification_status, verified_at, created_at, updated_at
) ON TABLE public.profiles TO authenticated;
