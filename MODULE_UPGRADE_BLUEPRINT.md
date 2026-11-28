# ACADEX Module Experience Upgrade Blueprint

Status: research and implementation specification
Scope: nine core workspaces plus ACADEX Rewards
Baseline inspected: repository main branch, 2026-11-28

## Product and architecture guardrails

- Preserve the existing Supabase Auth identity, student records, tables, RLS policies, module-admin scopes, event ticket-token hashing, and election ballot privacy.
- Keep the public browser configuration limited to the Supabase URL and publishable/anon key. Never expose service-role keys or secrets.
- The current production app is a single responsive HTML/CSS/JS shell with query-based module workspaces. The `modules/*/index.html` files currently redirect into that shell; they are not independent frontends yet.
- Build distinct module experiences within the current deployment first. Give each module its own visual language, navigation, dashboard, filters, empty states, creation flow, and service layer. Share identity, accessibility primitives, notifications, and security conventions.
- Do not add paid APIs, payment processing, escrow, or mandatory third-party subscriptions. Keep advanced integrations optional and cost-aware.
- Add database migrations only after checking existing schema, constraints, RLS, storage policies, and Edge Function requirements. Never expose private ballots or student contact details.

## Experience system

Every module should have:
1. A unique workspace header, iconography, accent treatment, and purpose-built navigation.
2. A module dashboard with meaningful status/summary cards and clear primary actions.
3. Search, filters, sorting, pagination or incremental loading, and useful empty/loading/error states.
4. Mobile-first layouts, keyboard accessibility, labelled controls, reduced-motion support, and clear offline/network feedback.
5. Role-aware actions for students, module administrators, and Super Admins.
6. File/image upload only where appropriate, with type/size validation, safe storage paths, and RLS-backed access.
7. A consistent route back to the ACADEX ecosystem without making all module pages look identical.

## Module specifications

### 1. Opportunity Hub
- Career discovery dashboard with recommended, recent, closing-soon, and saved opportunities.
- Filters for job/internship/scholarship/volunteering, institution eligibility, discipline, location, work mode, experience, and deadline.
- Employer/organisation profiles, verified-posting indicators, saved searches, alerts, application links, and application status tracker.
- Career fairs, mentoring appointments, CV/resume resources, and employer Q&A.
- Admin: employer verification, duplicate/spam review, expired-post cleanup, and posting analytics.
- Benchmark: Handshake student career centre collections, jobs, events, appointments, and resources.

### 2. Academic Library
- Library home with course-code, department, institution, level, resource-type, and topic shelves.
- Search with filters, preview/read view, bookmarks, reading lists, recently viewed, and report-resource action.
- Research workspace: citation metadata, bibliography export, reading notes, study groups, and resource recommendations.
- Clearly distinguish user uploads, open-access links, and external book discovery; do not host copyrighted material without permission.
- Admin/librarian: review uploads, metadata quality, takedowns, duplicate detection, and usage analytics.
- Benchmark: Canvas course modules, files, discussions, assignments, and accessible mobile learning flows.

### 3. Campus Marketplace
- Discovery feed with categories, campus/location filters, condition, price range, and seller rating.
- Seller storefronts, listing images, availability/inventory, favourites, buyer enquiries, and order/request status.
- Buyer–seller conversation, terms acknowledgement, handover/delivery notes, ratings after completed transactions, and report/dispute intake.
- Safety: warnings against advance-payment fraud, never store card credentials, no escrow/payment claims, and clear platform-liability boundaries.
- Admin: listing review, report queue, seller restrictions, suspicious-pattern flags, and category analytics.
- Future payment integrations must be optional, compliant, and separately reviewed.

### 4. Events & Organisers
- Discovery calendar and event cards with institution, faculty, category, date, venue, and online/in-person filters.
- Organiser workspace for drafts, approval status, ticket categories, capacity, guest list, promo/referral links, and announcements.
- Unique QR ticket tokens, authenticated organiser scanning, one-time redemption, manual attendee lookup, and check-in progress.
- Attendance and registration analytics; downloadable attendee lists only for authorised organisers and with privacy controls.
- Admin: approval queue, event reports, organiser verification, duplicate detection, and audit trail.
- Benchmark: Eventbrite custom event pages, ticket types, QR scanning, mobile check-in, and real-time attendance reporting.

### 5. Talent Exchange
- Skill discovery by service, skill tags, campus, availability, and portfolio.
- Rich portfolios with images/documents/links, service packages, project briefs, collaboration requests, and proposal workflow.
- Milestones, deliverable status, client feedback, endorsements, and verified completion badges.
- No built-in escrow or payment holding; clearly label off-platform arrangements.
- Admin: abuse reports, portfolio moderation, and engagement insights.

### 6. Community Promotions
- Campaign builder with objective, creative/media, destination, audience institution(s), dates, placement, and budget note (informational only unless an approved payment system exists).
- Submission, moderation, scheduling, pause/resume, campaign preview, and sponsor disclosure.
- Performance dashboard for views, clicks, engagement, and referral source only where reliable event tracking exists.
- Frequency caps, relevance controls, reporting, and clear sponsored-content labels.
- Admin: approval queue, advertiser verification, campaign scheduling, audit log, and analytics.

### 7. Student Profiles
- Student identity card with institution, department, course, level, academic interests, and verification status.
- Portfolio sections for skills, projects, certificates, achievements, publications, volunteering, and experience.
- Profile completeness guidance, public share link, visibility controls, and institution-aware student discovery.
- Verification review workflow with evidence handling and limited staff access; never expose private email or sensitive identity documents publicly.
- Admin: scoped verification queue, reasoned decisions, re-verification, and audit history.

### 8. Campus Voting & Elections
- Election home with upcoming/open/closed states, rules, timeline, candidates, and eligibility explanation.
- Candidate nomination and review workflow, campaign profiles/statements, accessible ballot, confirmation, and clear vote-cast receipt.
- Preserve one-vote enforcement and secret ballot design. Never expose voter-to-choice mappings or raw vote rows to dashboards.
- Results dashboard with aggregate counts, turnout, invalid/abstention treatment where applicable, and controlled export/audit evidence.
- Admin: election configuration, eligibility rules, candidate approval, opening/closing controls, incident log, and independently reviewable aggregate tally.
- Require security review before any changes to vote tables, RLS, or tally functions.

### 9. ACADEX Connect
- Personalised campus feed with post types, image/video/document attachments, reactions, comments, replies, shares, mentions, and reporting.
- Direct and group conversations, membership controls, message reactions, reply/threading, media attachments, and unread state.
- Communities by institution, course, faculty, club, and interests; topic channels and forum-style discussions.
- Stories, polls, voice notes, voice rooms/study rooms, and push notifications as staged enhancements, not assumed existing capabilities.
- Safety: block/mute, report queues, rate limits, moderation actions, private-media signed URLs, and role-scoped access.
- Benchmark: Discord channel categories, text/voice channels, forum posts, and channel-specific permissions.

### 10. ACADEX Rewards (ecosystem growth)
- Personal referral code/link, invite tracking, pending/verified states, points ledger, and campus leaderboard.
- Transparent eligibility and anti-abuse rules; award points only after verified qualifying actions.
- Referral attribution across registration and approved profile verification; do not leak invitees' private information.
- Ambassador dashboards and institution-level campaign codes can be added after fraud controls are in place.

## Shared platform improvements

- A consistent notification centre with module-specific notification preferences.
- Unified global search that respects each module's RLS and visibility rules.
- Shared profile/avatar, university context, accessible design tokens, and mobile navigation.
- Module-scoped admin dashboards and central Super Admin audit/health view.
- Upload controls with explicit file limits, MIME checks, safe filenames, storage policies, and signed URLs for private content.
- Observability for failed requests, auth errors, upload errors, and moderation actions without logging secrets.
- Performance: lazy-load module code/data, paginate long feeds, optimise images, and avoid loading all module datasets at once.

## Recommended delivery sequence

1. **Foundation:** reconcile nine-vs-ten module navigation; add distinct module design system, routes, responsive layouts, shared shell, and error/empty/loading states.
2. **High-value workflows:** Opportunity Hub, Academic Library, Events & Organisers, Student Profiles, and Marketplace.
3. **Community and creator tools:** Talent Exchange, Community Promotions, and ACADEX Connect.
4. **Trust and governance:** election audit/results, moderation queues, verification workflows, admin analytics, and security tests.
5. **Growth:** Rewards/ambassador analytics, referral safeguards, and multi-university discovery.

## Acceptance tests for every module

- Student, module-admin, and Super Admin access tested separately.
- Unauthenticated browsing and authenticated contribution behave as intended.
- RLS denies cross-user and cross-module unauthorised writes/reads.
- Search, filters, create/edit, upload, and moderation flows tested on mobile.
- Empty, loading, network failure, and permission-denied states are usable.
- No private keys, private student fields, private media, or ballot choices appear in public responses.
- GitHub Pages build succeeds and live deployment is checked before claiming release.
