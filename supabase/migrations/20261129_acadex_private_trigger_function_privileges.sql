-- Keep private trigger functions unavailable to API roles after granting anon
-- schema usage for the single public-read policy helper.
REVOKE ALL ON FUNCTION private.acadex_touch_connect_conversation() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.reset_profile_verification_on_change() FROM PUBLIC, anon, authenticated;
