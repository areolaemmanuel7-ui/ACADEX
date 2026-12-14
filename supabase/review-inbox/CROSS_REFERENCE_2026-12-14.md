# ACADEX SQL upload cross-reference — 14 December 2026

## Decision

**REVIEW-ONLY — DO NOT RUN 02_acadex_workflow_upgrade.sql OR 03_rollback.sql AGAINST THE CURRENT ACADEX PRODUCTION DATABASE.**

The three uploaded SQL files have been preserved unchanged under `supabase/review-inbox/` on branch `review/sql-inputs-2026-12-14`. They are intentionally outside `supabase/migrations/`: this is an intake/review record, not an approved migration or production deployment.

No SQL in this upload set was applied to Supabase. No production tables, rows, policies, functions, or deployments were changed by this review.

## Cross-reference target

- GitHub repository: `areolaemmanuel7-ui/ACADEX`
- Reviewed source branch: `main`
- Source commit at review start: `8810426e3af41b6d5ddb7e3c686ca88307b4508b`
- Supabase project: `ACADEX` (`zhfgmtqmufbzbwgobqms`), PostgreSQL 17, `ACTIVE_HEALTHY`
- Existing architecture: nine module workspaces, shared identity, `public.admin_users`, `public.acadex_module_admins`, and `public.acadex_admin_audit`.

## File-by-file identification

| Uploaded file | Purpose | Review result |
|---|---|---|
| `01_preflight_readonly.sql` | Read-only inspection of admin columns, Super Admin count, and proposed object names | Safe as a read-only check, but it will reveal that `acadex_modules` already exists. It is not a sufficient compatibility check by itself. |
| `02_acadex_workflow_upgrade.sql` | Proposes module registry, workflow events, student notifications, release ledger, permission helpers and RPCs | **Not compatible with the current registry schema as written.** Do not execute. |
| `03_rollback.sql` | Drops the functions and tables named by the proposed upgrade | **Unsafe on current production.** It includes a drop of the existing `public.acadex_modules` table. Do not execute. |

## Verified database matches

- `public.admin_users` exists with `user_id` and `role`; a read-only count found one `super_admin`.
- `public.acadex_module_admins` exists with `user_id`, `module_key`, and `role`. These names are compatible with the helper's intended lookup.
- The existing module registry contains nine active rows.
- Existing notification systems include `public.connect_notifications` and `public.acadex_admin_notifications`.
- The proposed `acadex_workflow_events`, `acadex_notifications`, and `acadex_release_ledger` tables were not found in the inspected public schema.
- The uploaded helper/RPC function names were not found in the inspected public/private function catalog.

## Blocking incompatibilities

1. **Existing registry table collision.** Production already has `public.acadex_modules`, with columns `module_key`, `display_name`, `app_path`, `status`, and `created_at`. The upload assumes a different shape: `title`, `summary`, `sort_order`, `is_enabled`, and `requires_verified`. Because `CREATE TABLE IF NOT EXISTS` does not add missing columns, the subsequent INSERT and policy/function references will fail.
2. **Module key mismatch.** The existing registry uses `opportunities`; the upload seeds `opportunity`. The frontend uses query-based module routing, so the key must match the real route and existing records.
3. **Policy mismatch.** The upload's new `acadex_modules_read` policy refers to `is_enabled`, which is not a column in the current registry. It would fail after the table collision is encountered.
4. **Navigation RPC mismatch.** `acadex_my_access()` expects `title`, `summary`, `sort_order`, and `is_enabled`, which are absent from the live registry.
5. **Notification overlap.** ACADEX already has Connect notifications and admin notifications. A new general-purpose `acadex_notifications` table may be justified, but it needs a deliberate data model and frontend integration; do not silently create a third notification pathway.
6. **Rollback is destructive to existing data.** `03_rollback.sql` drops `public.acadex_modules` unconditionally if it exists. That table is live and contains the nine module entries. Its opening comment is therefore false for this environment.

## Module registry cross-reference

The live keys and names are:

- `opportunities` — Opportunity Hub
- `library` — Academic Library
- `marketplace` — Campus Marketplace
- `events` — Events & Organisers
- `talent` — Talent Exchange
- `promotions` — Community Promotions
- `profiles` — Student Profiles
- `elections` — Campus Voting & Elections
- `connect` — ACADEX Connect

The upload's singular `opportunity` key is inconsistent with the live `opportunities` key.

## Safe integration path

1. Keep the three uploaded files as review inputs, not runnable production migrations.
2. Design a revised additive migration against the actual `acadex_modules` schema. Do not replace or drop the existing registry.
3. Reuse the existing module keys and existing admin assignment model.
4. Decide whether workflow history should extend the existing `acadex_admin_audit` model or be a separate append-only table with clear retention and RLS rules.
5. Decide whether student status notices should integrate with existing notification tables or justify a new shared notification table. Avoid duplicate notifications.
6. Make rollback remove only objects introduced by the revised migration; it must never drop the existing module registry or notification tables.
7. Test on an isolated Supabase branch or disposable database, run security advisors, verify with student/module-admin/Super Admin roles, and only then prepare a production migration.

## What this review changed

- Added the three original SQL files unchanged to `supabase/review-inbox/`.
- Added this cross-reference report.
- Did not modify application HTML/JS/CSS, the production database, GitHub Pages configuration, or Netlify.
- Did not claim a deployment.

## References inside this repository

- `ARCHITECTURE.md` — nine-module architecture and role boundaries.
- `AUDIT_AND_DEPLOY.md` — existing admin, audit, notification and ticketing foundations.
- `README.md` — current module keys, shared identity, Supabase project and deployment configuration.
- `supabase/migrations/` — existing migration history, including nine-module registry, verification, referrals, Connect and admin-policy repairs.
