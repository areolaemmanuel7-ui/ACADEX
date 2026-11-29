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