# ACADEX technical review — 29 November 2026

## Executive status

This review is based on repository inspection and read-only Supabase schema, policy, advisor and API-log checks. It is not a claim that the live site has passed real-device testing.

## Administrator navigation

- The account associated with the current Super Admin session has a matching `admin_users` row with role `super_admin`.
- The main site's requests to `admin_users` and `acadex_module_admins` returned HTTP 200.
- No corresponding Supabase Data API requests with an `admin.html` referrer appeared in the inspected logs. The browser was repeatedly checking the role from the home page, but the Admin page was not reached.
- `admin.html` and `admin.js` exist. The Admin page independently checks the authenticated user and role; that restriction must remain.
- Branch fix: a dedicated signed-in account shortcut and capture-phase navigation handler re-check the role, then navigate to `admin.html`. No database role or RLS policy was weakened.
- The service-worker precache list was checked: all 12 referenced assets exist on the branch.

## Supabase findings

### Access control
- No public base tables were found with RLS disabled.
- The verification-request table has authenticated insert/select grants and RLS policies requiring the request owner and a complete student profile.
- Private-chat tables are RLS protected. The current client calls `acadex_start_direct_chat`, whose function requires a signed-in, verified student and a verified recipient.
- Several SECURITY DEFINER functions are exposed through the Data API. The inspected community, referral-code, profile-review and direct-chat functions contain authentication or module-role checks. The public user-count function returns only an aggregate count. The referral leaderboard exposes student display names, campus and points to authenticated callers and deserves a product/privacy review.
- Supabase Security Advisor flags leaked-password protection as disabled. Enable this in Supabase Auth settings after checking the impact on existing users.
- Do not revoke function execution or alter RLS blindly: some SECURITY DEFINER functions intentionally perform guarded actions that ordinary table policies cannot safely provide.

### Historical API errors
- Historical `acadex_verification_requests` POST requests returned HTTP 404. The table currently exists, has authenticated grants and RLS policies. This may have been a stale PostgREST schema cache or a transient deployment-order issue; confirm with a fresh signed-in verification submission before changing grants.
- Historical direct inserts to `connect_conversations` returned HTTP 403. Current code creates conversations through the guarded `acadex_start_direct_chat` RPC. Re-test with a verified account; do not bypass the verified-student policy.
- Repeated signup requests returned HTTP 429, consistent with rate limiting. Password sign-in returned HTTP 400 on several attempts; logs alone cannot distinguish wrong credentials, unconfirmed accounts or other auth validation errors.
- Some HTTP 401 reads came from unauthenticated search/reading crawlers, not necessarily students.

### Performance and schema consistency
- Performance Advisor reports 46 RLS init-plan findings and 31 multiple-permissive-policy findings. These are optimisation and policy-maintenance tasks, not proof of a data leak. Review policy semantics before consolidating.
- The database contains both older and newer table families for opportunities, library, marketplace and events. The current web app uses the older tables (`opportunities`, `library_resources`, `marketplace_listings`, `campus_events`, etc.). The newer `acadex_*` tables are mostly empty in the inspected counts, while the legacy events and ads tables each contain one row. Do not switch the app to the newer tables or delete either family until a data-and-policy migration is planned and verified.

## Reference patterns adopted

See [UX-and-security-reference.md](./UX-and-security-reference.md). The comparison covers Discord-style community/member navigation, Moodle-style learning resources, Eventbrite-style organiser check-in and Supabase's least-privilege/RLS model. ACADEX keeps its own identity and workflows.

## Verification still required

- GitHub Actions browser matrix: Windows/Chromium, macOS/WebKit (iPhone viewport), Linux/Chromium (Android viewport), plus Firefox runs. The workflow is configured, but no completed run has yet been observed.
- Real iPhone Safari and Android Chrome testing still requires physical devices. Emulation is not equivalent.
- Admin navigation must be re-tested with the Super Admin account after the branch is deployed.
- Re-test verification submission, Connect direct messaging, file uploads, event QR check-in, elections, marketplace agreements and all module review queues.
- The larger module extraction is still pending. The current branch is an Admin/navigation and QA foundation, not a completed conversion of every module into independent files.
