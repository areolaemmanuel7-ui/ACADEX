# ACADEX operational review — 29 November 2026

## Priority improvement: restore pending-request admin notifications

### Why it matters
ACADEX relies on administrators to review student verification requests and moderate submissions across its campus modules. If the in-app notification trigger fails, requests can sit unnoticed and delay access for students or publication of useful campus content.

### Verified finding
- Supabase project status: `ACTIVE_HEALTHY`.
- In the preceding 24-hour log window, Supabase recorded 41 PostgreSQL ERROR entries. Eleven were the specific error `operator does not exist: unknown + text`.
- The latest four instances (around 06:32 UTC on 29 November) pointed to `public.acadex_notify_admins_on_pending()`, where the notification title used `'New pending ' + replace(...) + ' request'`. PostgreSQL does not use `+` for text concatenation.
- The admin Control Centre already reads `public.acadex_admin_notifications` and subscribes to new rows. The table had no notification rows before the repair.
- One global administrator is configured; no module-admin assignments were present. There were no pending verification requests or pending submissions to backfill.

### Change deployed
- Applied Supabase migration `20261129073849_acadex_fix_admin_pending_notification_concat`.
- Replaced the invalid text expression with PostgreSQL `format('New pending %s request', ...)`.
- Preserved the existing trigger function signature, `SECURITY DEFINER`, empty search path, global/module-admin recipient selection, and conflict-safe de-duplication.
- Kept every existing trigger and RLS policy unchanged. No frontend code, student profile, event, chat, or marketplace record was modified.

### Verification performed
1. Inserted a temporary pending verification request using an existing profile solely to exercise the trigger.
2. Confirmed that one in-app notification was created for the configured global administrator with title `New pending profiles request`.
3. Deleted the temporary notification and request. A follow-up query confirmed zero test rows remained.
4. Checked the post-migration log window (07:20–07:30 UTC): no PostgreSQL ERROR entries were returned.
5. Confirmed the migration appears in Supabase migration history.

This verifies the database trigger path. There was no real pending request available for a full live administrator-device notification test, and browser push permission was not tested. The feature is an in-app admin notification, not an email notification.

### Current platform and deployment state
- Current GitHub Pages production path: `https://areolaemmanuel7-ui.github.io/ACADEX/`.
- Latest observed Pages deployment before this database-only repair: commit `85c37a933fdd48d846bf09140b3ae2778fef9a0b`, successful. Release-safety checks for that commit also passed.
- The separate Netlify `acadexng` project has a ready deployment from an older commit; it is not the repository's configured public production path. No Netlify settings or deployments were changed.
- Database snapshot at review: 8 profiles, all 8 verified; 0 pending verification requests; 0 pending submissions in the monitored module tables.
- The existing admin page's realtime subscription is unchanged and remains responsible for refreshing the notification panel.

### Remaining items — not changed in this cycle
- Supabase Security Advisor still reports leaked-password protection disabled. Review Authentication → Password Security and enable it if supported by the current project plan/configuration.
- Security Advisor also flags several callable `SECURITY DEFINER` functions. The reviewed functions contain authentication, verified-student, or administrator-role checks as appropriate; no grants were broadened or revoked in this repair.
- Performance Advisor continues to report legacy RLS initialization-plan and multiple-permissive-policy warnings, plus unused indexes. These need a separate policy-by-policy review; no bulk policy changes were made.
- Complete authenticated mobile smoke tests with separate student and administrator accounts, including a real pending verification request and the Control Centre realtime panel.


- Repository record commit `d900c94ddda55e6dbf5427e44a11002c2fece64c` added this audit and the migration SQL. Its GitHub Pages deployment (`46239319086`) and release-safety check (`46239319420`) both completed successfully; this repository commit did not change frontend application code.

## Record
- **Proposed:** Repair the broken notification title expression without changing recipients, RLS, or existing module workflows.
- **Changed:** One additive Supabase function-replacement migration; migration SQL recorded in `supabase/migrations/`.
- **Tested:** Temporary insert generated the expected notification; cleanup verified no test rows remained; post-migration error window was clear.
- **Deployed:** Supabase migration `20261129073849` applied successfully. GitHub Pages application code was not changed in this cycle.
