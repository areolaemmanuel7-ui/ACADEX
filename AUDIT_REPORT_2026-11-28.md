# ACADEX maintenance audit — 28 November 2026

## Maintenance window
- Maintenance flag: enabled in `maintenance.json`.
- Requested window: 20:16–23:16 Africa/Lagos (WAT).
- Public maintenance state is deployed by GitHub Pages; the newest Pages deployment was still in progress at the time this report was written. The previous deployment containing the maintenance flag completed successfully.
- Do not reopen the public site until the final deployment and smoke tests pass and the owner approves reopening.

## Changes applied during this audit
1. Extracted private messaging into `modules/connect/private-chat.js`; the existing Connect feed, directory, communities and other Connect handlers remain in `app.js`.
2. Fixed chat composer setup order: attach the form submit handler before awaiting message history, and confirm the chat host remains connected before starting realtime updates.
3. Moved Connect module initialization after shared app services are defined, so its injected `toast` dependency is initialized.
4. Bumped the application to 3.2.28 and the service-worker cache to `acadex-3.2.28-full-audit`; added the private chat module to the offline cache.
5. Extended release syntax checks to include `modules/connect/private-chat.js`.
6. Supabase migration `harden_profile_function_privileges` applied and recorded. It removes default PUBLIC execution from profile trigger functions, sets a fixed search path on the username trigger, and removes anonymous execution from the full pending-student admin RPC while preserving authenticated execution and its internal module-admin authorization check.
7. Supabase migration `index_verification_request_reviewer` applied and recorded. It adds an index to `acadex_verification_requests.reviewer_id`.

## Verified checks
- GitHub release-safety workflow passed for commit `8e7890cb`.
- JavaScript syntax checks include the isolated Connect private-chat module.
- Supabase health advisor returned no notices.
- Supabase inventory: zero public tables without RLS and zero RLS-enabled public tables without policies.
- After the privilege migration, the security advisor no longer reports anonymous access to the pending-profile admin RPC or profile trigger functions.
- The remaining anonymous SECURITY DEFINER warning is `get_acadex_user_count()`, which returns only the aggregate student count and is intentionally used for the public homepage counter.
- Authenticated SECURITY DEFINER RPC warnings remain. The inspected functions enforce authentication and/or module-admin or verified-student checks internally; keep reviewing these checks rather than blanket-revoking working RPCs.
- Supabase auth logs in the reviewed 24-hour window show failed sign-ins due to unconfirmed email, invalid credentials, and stale refresh/session tokens. These are warnings, not evidence of a database outage.
- Supabase storage policies show public read only for `acadex-media`; Connect media is restricted to conversation members or owners. Do not place private student documents in the public media bucket.

## Outstanding work — do not mark complete
1. Leaked-password protection is unavailable on the current Supabase Free plan (Pro and above only). Do not upgrade or change billing without approval. Free-plan mitigation: review Authentication → Sign In / Providers → Email and set a minimum password length of at least 8 characters plus stronger character requirements, if those controls are available.
2. Performance advisor reports 46 RLS policies that call auth functions per row. These require careful policy-by-policy review and test coverage before rewriting.
3. Continue extracting ACADEX Connect in stages: directory/search, feed/posts/media, communities/reactions/comments, then shared UI/service helpers.
4. The root `app.js` remains a large monolithic file. Several module route files currently redirect back to the shared shell; they are not yet independent frontends.
5. Run authenticated mobile smoke tests for sign-in, profile completion/verification, student search, chat send/receive, uploads, notifications, QR check-in, and all nine modules. Automated syntax checks do not prove these user journeys work.
6. Confirm the latest GitHub Pages deployment has completed, then verify the maintenance screen and the production page response on mobile.
7. Review Supabase email confirmation and redirect URL configuration for both the GitHub Pages and Netlify origins; no Auth configuration changes were made.

## Safety guardrails
- No student rows or files were deleted.
- No RLS policies were disabled or weakened.
- No service-role key was added to frontend code.
- No billing settings were changed.
- Keep maintenance enabled until the outstanding smoke tests are complete and the owner approves reopening.
