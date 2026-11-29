# ACADEX — Everything Campus. One Ecosystem.

> Modular rebuild in progress on `refactor/full-modular-rebuild`; production remains on `main` until the full test matrix passes.

ACADEX is a mobile-first campus platform hosted as a static GitHub Pages frontend and powered by one Supabase project for shared student authentication and database services.

## Latest operational update — 29 November 2026

The pending-request admin notification trigger has been repaired and verified with a temporary test request. See [AUDIT_REPORT_2026-11-29.md](AUDIT_REPORT_2026-11-29.md) and migration [20261129073849_acadex_fix_admin_pending_notification_concat.sql](supabase/migrations/20261129073849_acadex_fix_admin_pending_notification_concat.sql) for the change and verification record.

## Ten module workspaces

1. **Opportunity Hub** — jobs, internships, scholarships and career opportunities.
2. **Academic Library** — notes, research resources, course materials and worldwide book discovery.
3. **Campus Marketplace** — student listings, services, seller details and buyer–seller terms.
4. **Events & Organisers** — event creation, moderation, RSVPs, share QR codes and one-time ticket QR check-in.
5. **Talent Exchange** — student skill and portfolio profiles.
6. **Community Promotions** — sponsored campaign submissions and moderation.
7. **Student Profiles** — shared identity, academic profile, portfolio basics and admin-reviewed verification status.
8. **Campus Voting & Elections** — election creation, candidate nominations, admin approval and one-vote ballots.
9. **ACADEX Connect** — campus feed, image/video posts, comments, reactions, reports, public communities, private direct chats and private media attachments.
10. **ACADEX Rewards** — referral links, verified invitations, points and campus growth.

The current production frontend is a single responsive application shell with query-based module workspaces (`?module=<key>`), not ten independently deployed frontends yet. All modules use the same Supabase Auth identity and preserve existing module-specific tables. Verified-student access is enforced both in the application and with restrictive Supabase Row Level Security policies on the existing protected module workspaces and their supporting Connect, event and election tables. Complete profiles that are awaiting review can access their profile/verification screen but cannot use the other student modules. When an administrator approves a profile, a realtime profile update unlocks the modules without requiring a new account.

## Contact

- Official ACADEX support and administration contact: acadexconsult@gmail.com
- This is a contact inbox; it is not configured as a transactional authentication sender. Supabase confirmation and password-reset delivery require a separately configured email provider.

## Administration

- Super Admin account: controlled by `public.admin_users` with role `super_admin`.
- Module Admin assignments: `public.acadex_module_admins`.
- Scoped moderation uses `acadex_review_submission` and `acadex_review_candidate`; privileged implementations are in the non-exposed `private` schema.
- Audit records are stored in `public.acadex_admin_audit`.
- Control Centre: `/admin.html`.

The existing verified Super Admin is already registered in `admin_users`. Assign other administrators from the Control Centre by exact registered email.

## Backend and storage

- Supabase project: ACADEX (existing project; existing student records and event data preserved).
- Browser config contains only the public publishable key. Never place a service-role key in frontend files.
- Existing tables were retained. The final additive SQL snapshot is in `supabase/migrations/`.
- Public media uploads use the `acadex-media` bucket (image formats only, 5 MB).
- Connect media uses the private `acadex-connect-media` bucket (20 MB). Private media is delivered using signed URLs.
- Event tickets store SHA-256 token hashes, not raw QR tokens. The `acadex-event-checkin` Edge Function requires an authenticated event organiser or Events Module Admin and redeems each ticket once. Its CORS allow-list includes the GitHub Pages and `acadexng.netlify.app` origins.
- Election votes are protected by RLS and are not exposed through a public ballot read policy.

## Deploy and configuration

- GitHub repository: https://github.com/areolaemmanuel7-ui/ACADEX
- Live site: https://areolaemmanuel7-ui.github.io/ACADEX/
- Supabase URL: https://zhfgmtqmufbzbwgobqms.supabase.co
- GitHub Pages is configured to deploy from repository commits. Check Actions → Pages build and deployment after each commit. Netlify deployment status is not verified by this repository configuration.
- Supabase Auth Site URL and redirect allow-list should include the live GitHub Pages URL.
- Keep email confirmation enabled and configure reliable email delivery before opening public registration.

## Product boundaries that remain

- ACADEX does not process payments, hold funds, provide escrow, or guarantee marketplace transactions.
- Voice/video calls, live rooms, screen sharing, stories, full polls, push notifications, and a full fraud/dispute workflow are not implemented in this release.
- The Connect direct-chat interface supports text and private media attachments; conversation membership creation now uses a non-recursive security-definer check. Group chat management and advanced moderation workflows still need completion.
- Election results reporting and independent audit exports need a separate release. Do not expose voter identities or raw vote rows.
- Privacy and terms pages are starter copy and need legal review for the actual operator and Nigerian data-protection requirements.

## Security notes

- Supabase security advisor currently reports leaked-password protection disabled. Enable it in Supabase Authentication → Password Security.
- Existing performance advisor warnings remain on legacy policies and tables; they are optimization warnings, not proof of a failed deployment. Profile email column access has been revoked from the authenticated student directory; only approved profile fields are selectable.
- Never expose `service_role`, database passwords, or signing secrets in browser JavaScript or GitHub.
- Review Supabase logs and perform end-to-end tests with separate student, module-admin and Super Admin accounts before public launch.
