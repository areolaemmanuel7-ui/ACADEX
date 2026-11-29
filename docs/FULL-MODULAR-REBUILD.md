# ACADEX full modular rebuild

## Scope
This is a coordinated replacement of the current monolithic browser application, not a sequence of production hotfixes. Production main remains unchanged while the replacement is assembled and verified on refactor/full-modular-rebuild.

## Current module inventory
The current home screen declares ten workspaces (the README lists nine and omits Rewards): opportunities, library, marketplace, events, talent, promotions, profiles, elections, connect, rewards.

## Target architecture
- core/: app shell, auth, profile and verification gates, router, Supabase client, notifications, shared UI, permissions.
- modules/opportunities/: index, view, data.
- modules/library/: index, view, data.
- modules/marketplace/: index, view, data.
- modules/events/: index, view, data, QR/check-in.
- modules/talent/: index, view, data.
- modules/promotions/: index, view, data.
- modules/profiles/: index, view, data.
- modules/elections/: index, view, data.
- modules/connect/: index, feed, directory, mentions, communities, chat, media.
- modules/rewards/: index, view, data.
- styles/: core.css and one stylesheet per module.

## Shared module contract
Each module will expose mount(context), render(context), and destroy(context). Shared context supplies the existing Supabase client, authenticated user, verified profile, safe DOM helpers, notifications, navigation and upload helpers. Modules must not create separate auth clients or bypass shared profile/verification checks.

## Preservation requirements
- Keep the existing Supabase project, Auth configuration, profile records, verification flow, RLS policies, storage buckets, Edge Functions and database tables.
- Keep every current feature and route/query parameter.
- Keep admin authorization through existing role tables and protected RPC/RLS. Never expose the admin page or service-role key.
- Keep Connect chat, mentions, student directory, communities, realtime and private media.
- Keep Events QR generation and one-time check-in.
- Keep Elections ballot privacy and one-vote enforcement.
- Keep the black-and-gold responsive design and accessibility behavior.
- Preserve static GitHub Pages deployment unless a tested reason requires change.

## Validation before production cutover
1. Inventory every event handler, DOM ID, module config, Supabase table/RPC/storage reference and shared-state dependency.
2. Extract all ten modules and shared core while preserving business logic.
3. Add module registration and lifecycle cleanup to prevent duplicate listeners and realtime channels.
4. Update HTML script loading and service-worker precache/versioning atomically.
5. Run syntax and browser smoke tests at desktop, Android-sized and iPhone-sized viewports.
6. Verify auth, profile completion, approval, admin access, module read/create flows, uploads, Connect messaging, event QR check-in and election restrictions against the existing Supabase project.
7. Merge to main only after the full test set passes and confirm GitHub Pages deployment.

## Status
Rebuild branch and architecture inventory created. Production has not been switched. A module is not considered migrated until its complete feature set and integration tests are in place.
## Execution order and release gates

The rebuild is executed in this order so shared access control is stable before module extraction:

1. **Quality and runtime foundation** — syntax checks, asset-path checks, module registration checks, service-worker precache checks, and browser smoke tests for Android Chromium, iPhone WebKit and desktop Chromium.
2. **Shared core** — Supabase client lifecycle, auth/session state, profile completion, verification gate, role/permission checks, router, notifications, upload helpers and common UI. Establish the module lifecycle contract before moving feature logic.
3. **Profiles and Admin** — profile editing, verification requests, Admin entry/navigation, pending-request notifications and scoped module-admin permissions. Test as guest, student, pending student, verified student, module admin and Super Admin.
4. **ACADEX Connect** — student directory and @mentions, keyboard/focus behavior, feed/media uploads, communities, direct chats, attachments, realtime and private-message access rules.
5. **Events** — organiser workflows, RSVP, ticket creation, QR generation, secure one-time check-in and organiser permissions.
6. **Elections** — election drafts, approvals, nominations, eligibility, private ballots, one-vote enforcement and results privacy.
7. **Content modules** — Opportunities, Library, Marketplace, Talent and Promotions; move each module's data/render/create/edit/filter behavior behind its own lifecycle without changing existing tables or policies.
8. **Rewards** — referral creation, attribution, verified referral points and leaderboard privacy.
9. **Release verification** — run the complete authenticated role matrix, mobile/browser matrix, storage and realtime tests; check Supabase security/performance advisors; verify Pages deployment and rollback path.
10. **Ownership/hosting migration** — only after the new deployment is verified, transfer GitHub ownership and reconcile Netlify/Supabase organisation ownership and redirect URLs.

## Repair log — rebuild branch only

- Removed the literal escaped newline that appeared between the Connect and Rewards home cards.
- Aligned stylesheet cache keys with the versioned stylesheet URLs in the HTML.
- Removed duplicate delegated handling for the Back, Create and Sign out controls; the Back control now returns to the ecosystem deterministically.
- Added a guest-state guard so unauthenticated visitors receive a sign-in prompt instead of issuing protected module-table requests.
- Restored the missing Playwright browser smoke runner and added a quality workflow that checks JavaScript syntax, local asset references, all ten module registrations, script order, manifest validity and service-worker cache consistency.
- Added Android, iPhone and desktop browser smoke coverage. The latest run passed all three targets, including all ten module workspaces, Back navigation, login-field focus, guest denial of protected REST access, and the guest Admin-page access gate. Syntax/static checks and release-safety checks also passed. This still does not replace authenticated end-to-end tests with student/admin test identities.

**Production safety:** These changes remain on `refactor/full-modular-rebuild`. They have not been merged into `main` or deployed to the public site. The existing Supabase project, Auth users, tables, RLS policies, storage and Edge Functions have not been changed by this repair pass.

## Backend audit snapshot — 29 November 2026

The existing Supabase project is `ACTIVE_HEALTHY`; the health advisor returned no findings. No database schema, policy, key, Auth or Storage changes were made during this pass.

- **Security advisor:** 1 public-execution SECURITY DEFINER warning, 8 authenticated-execution SECURITY DEFINER warnings, and leaked-password protection disabled. The flagged function definitions were inspected: admin list/review operations check the signed-in identity and module-admin permission; community/chat/referral operations check identity and/or verified-student status; the public user-count function returns only an aggregate count. These warnings still need a formal least-privilege review; do not bulk-revoke grants because that could break approved workflows.
- **Performance advisor:** 46 RLS init-plan findings, 31 multiple-permissive-policy findings and 78 unused-index notices. These are optimization/security-review items, not evidence that the project is offline. Review each policy pair and index against actual queries before changing production.
- **Immediate Auth hardening:** enable leaked-password protection in Supabase Authentication → Password Security. This dashboard setting was not changed by the available project actions.
- **Request audit:** the unauthenticated browser test was initially generating protected-table 401 responses. The guest guard was added; the latest log sample after that change showed no 401 requests in the most recent one-minute window. The stricter browser assertion now checks that guest sessions never request protected REST tables.


- **Connect community RLS:** historical `42P17` recursion errors were observed on 28 November. Current `private.is_connect_community_member` and `private.is_connect_community_public` helpers are SECURITY DEFINER functions owned by the RLS-bypass database role; subsequent logs show 198 successful `connect_communities` reads and no later 500s in the 24-hour sample. No policy was weakened or changed during this pass.
- **Pending-request notification trigger:** historical verification-request inserts failed because the trigger concatenated text with `+`. The current trigger uses `format(...)`; the corrective migration is already applied. No new trigger migration was made in this pass.
