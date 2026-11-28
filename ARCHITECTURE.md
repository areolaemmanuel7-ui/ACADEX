# ACADEX architecture — 3.0

## Product model
ACADEX is one campus ecosystem with nine separately routed module workspaces and one shared student identity. GitHub Pages hosts static HTML/CSS/JS; Supabase provides Auth, Postgres, Storage, Realtime and Edge Functions. The database remains one Supabase project to preserve shared JWT identity and existing records.

## Modules and data boundaries
| Module | Frontend route | Main data boundary |
|---|---|---|
| Opportunity Hub | `/modules/opportunities/` | `opportunities` |
| Academic Library | `/modules/library/` | `library_resources` |
| Campus Marketplace | `/modules/marketplace/` | `marketplace_listings`, agreements, payment instructions |
| Events & Organisers | `/modules/events/` | `campus_events`, RSVPs, event tickets |
| Talent Exchange | `/modules/talent/` | `talent_profiles`, innovation posts |
| Community Promotions | `/modules/promotions/` | `advertisements` |
| Student Profiles | `/modules/profiles/` | `profiles`, `student_profiles` |
| Campus Voting & Elections | `/modules/elections/` | `acadex_elections`, candidates, votes |
| ACADEX Connect | `/modules/connect/` | `connect_*` tables |

The routes share the same app shell but have independent module configuration and table/service mappings. Public-schema tables are separated by RLS and module-specific admin scope; separate Supabase projects are intentionally not used because they would require an external OIDC/token-broker identity layer.

## Roles
- Student: own profile, module contributions, RSVP, ballot, Connect.
- Module Admin: review only the module assigned in `acadex_module_admins`.
- Super Admin: ecosystem governance, admin assignments, moderation and audit.

Authorization is database-enforced. Frontend visibility is not the security boundary. Privileged moderation logic is in `private` schema functions behind authenticated public invoker RPCs. The service-role key exists only in Edge Function runtime.

## Event ticketing
RSVP creates a random ticket token in the browser and stores only its SHA-256 hash. The QR carries the raw token. The Edge Function authenticates the scanner, checks event organiser/module-admin permission, hashes the submitted token and atomically marks the ticket checked in only once.

## Connect
Connect supports campus feed posts, photo/video attachments, reactions, comments, reports, public communities, safe student directory lookup, direct conversations, text messages and private file attachments. Private media is stored in `acadex-connect-media` and served with signed URLs. Profile directory reads expose only selected public profile columns; email lookup is restricted to the Super Admin RPC.

## Remaining release work
Voice/video calls, live rooms, screen sharing, stories, full polls, push notifications, group-chat management, advanced report workflows and election result exports remain future implementation work. Payments and escrow are not provided.
