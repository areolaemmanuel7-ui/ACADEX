-- Allow anonymous visitors to evaluate public-read RLS policies safely.
-- The helper is SECURITY DEFINER with a fixed empty search_path and returns only
-- whether auth.uid() is an assigned ACADEX administrator. It does not expose data.
GRANT USAGE ON SCHEMA private TO anon;
GRANT EXECUTE ON FUNCTION private.can_manage_acadex_module(text) TO anon;
