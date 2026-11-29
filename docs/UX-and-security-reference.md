# ACADEX module UX and security reference notes

These are product-pattern references, not copied source code or branding. ACADEX should retain its own black-and-gold identity and campus-specific workflows.

## ACADEX Connect
- Use a community-first information architecture: feed, student directory, communities, inbox and moderation should be distinct destinations.
- Provide role-aware member management, discoverable communities, clear reporting tools and scoped moderation.
- Reference: Discord Members page and community channel permissions:
  https://support.discord.com/hc/en-us/articles/15946797617431-Members-Page
  https://support.discord.com/hc/en-us/articles/33023827550359-Discord-Server-Setup-Guide

## Academic Library and learning
- Group resources by subject and resource type; show ownership, availability, review status and relevant dates.
- Keep student and administrator views distinct, with role-based capabilities rather than merely hiding buttons.
- Reference: Moodle activities overview and dashboard:
  https://docs.moodle.org/501/en/Activities_overview
  https://docs.moodle.org/400/en/Dashboard

## Events and organiser tools
- Give organisers an event-scoped dashboard with attendee lookup, QR scanning, check-in status and a manual fallback when scanning fails.
- Prevent reuse of already checked-in tickets and show clear verification feedback.
- Reference: Eventbrite organiser check-in:
  https://www.eventbrite.com/features/check-in-app/
  https://www.eventbrite.com/help/en-us/articles/308105/how-can-i-prevent-attendees-from-sharing-the-same-ticket/

## Administration and access control
- Keep the administrator entry point visible only to authorised accounts, but independently enforce permissions on the admin page and in database policies.
- Use least-privilege roles, explicit per-module scopes, clear queue ownership, actionable errors and an audit trail.
- Reference: Supabase Row Level Security and user-management guidance:
  https://supabase.com/docs/guides/database/postgres/row-level-security
  https://supabase.com/docs/guides/getting-started/tutorials/with-nextjs

## ACADEX implementation rule
Improve navigation, information hierarchy, accessibility, empty states, moderation feedback, responsive layouts and reliability without removing existing features, changing the user's data model casually, or copying another platform's protected design assets.
