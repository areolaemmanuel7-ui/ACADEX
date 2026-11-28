# ACADEX — nine-module architecture
ACADEX keeps one student identity provider and isolates each product module at the application/service boundary. The current GitHub Pages deployment is static; backend operations remain in Supabase. Each module has its own route, data ownership, administrator scope, and release boundary.
## Modules
1. Opportunity Hub — opportunities, applications and career discovery.
2. Academic Library — resources, catalogues and learning materials.
3. Campus Marketplace — listings, agreements and buyer/seller workflows.
4. Events & Organisers — event moderation, RSVP, tickets and server-validated QR check-in.
5. Talent Exchange — skill profiles, projects and collaborations.
6. Community Promotions — advertiser submissions, approval and campaign reporting.
7. Student Profiles — identity, portfolios and verification.
8. Campus Voting & Elections — eligibility, secret ballots and independently audited results.
9. ACADEX Connect — social feed, direct/group messaging, media, communities, reactions, comments and reports.
## Administration
Super Admin governs the ecosystem; Module Admin is scoped to one module. Admin changes must be audited. `public.acadex_module_admins` stores assignments. Bootstrap the first super-admin only after confirming the intended account UUID; never allow ordinary users to assign themselves a role.
## Connect release status
Database foundation deployed: conversations, membership, messages, attachments, message reactions, posts, comments, post reactions, follows, communities, memberships, notifications, blocks, reports, module registry and scoped admin registry. RLS enabled. Private media bucket created. Message and post tables added to Realtime.
The included frontend currently implements feed publishing, reactions, comments, reports, public communities, and a conversation UI. Direct chat creation by email is deliberately disabled until a privacy-safe student directory / lookup service is implemented. Media upload is supported in the message composer, not post attachments.
## Not yet delivered
Voice/video calls, stories, polls, push notifications, live rooms, screen sharing, full moderation console, election application and secure QR check-in need separate implementation and testing. Do not represent these as complete.
## Security
Never expose service-role keys. Private message content is not available to module admins by default. Report review access should be narrow, logged and policy-governed. Full separate Supabase projects need an OIDC identity provider or a token-broker design; this release does not create nine paid projects.
## Hosting
Connect is independently routed at `/modules/connect/`. GitHub Pages serves static frontend only; secure privileged operations belong in Supabase Edge Functions or a separate backend.
