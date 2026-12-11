# ACADEX review — 11 December 2026

## Initiative
Add a keyboard-accessible “Skip to main content” link. It lets keyboard and screen-reader users bypass repeated header navigation and move directly to the primary page content. This is a small cross-platform accessibility improvement with no backend or recurring service cost.

## Verified baseline
- Repository: `areolaemmanuel7-ui/ACADEX`
- Baseline commit: `205dc171cd69827845d480a8ddc09bf45d03d6c6`
- Supabase project `zhfgmtqmufbzbwgobqms`: `ACTIVE_HEALTHY`, PostgreSQL 17.
- Netlify project `acadexng`: published deploy state reported ready; no production change made there.
- Latest baseline release-safety run #146 and cross-platform run #124 completed successfully.
- The main page had no skip link and the primary `main` element had no target id.

## Changes
- Added a first-focusable skip link immediately after the opening body tag.
- Added `id="mainContent"` and `tabindex="-1"` to the main landmark.
- Added visible-on-keyboard-focus styling with high contrast and a strong focus outline.
- Bumped stylesheet/app asset query versions and rotated the service-worker cache namespace to `acadex-3.2.45-skip-navigation` so installed clients can refresh the changed HTML and CSS.
- No module logic, database, authentication, RLS, student records, or external dependencies changed.

## Validation
- Confirmed the baseline had no skip link or main-content target.
- Confirmed the skip link appears before the header in document order.
- Confirmed the main landmark is a focusable target.
- Confirmed HTML stylesheet/script query versions and service-worker precache references align at 3.2.45.
- Automated release checks and live Pages deployment must complete before describing the release as deployed.
- Manual keyboard and screen-reader verification remains outstanding.

## Deployment
Pending GitHub Actions. No live deployment claim until the Pages deployment workflow is verified.

## Security
Supabase security issues remain: one anon-callable SECURITY DEFINER function (`get_acadex_user_count()`), eight authenticated-callable SECURITY DEFINER functions, and leaked-password protection disabled. The current Security Advisor details were reviewed; no database permissions or policies were changed. The 31 multiple-permissive-policy findings remain a performance review item, not a blanket deletion task.

## History
- 2026-12-10: Reduced-motion accessibility support.
- 2026-12-11: Skip-to-main-content keyboard navigation.
