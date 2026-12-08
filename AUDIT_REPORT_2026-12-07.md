# ACADEX Daily Review — 7 December 2026

## Initiative: Share an opportunity directly from Opportunity Hub

Added a per-card Share opportunity action. On browsers with the Web Share API it opens the native share sheet; elsewhere it copies a short opportunity description and the listing's safe application/details URL using ACADEX's existing clipboard helper.

### Why
Students often discover scholarships, internships and jobs that classmates can also use. Sharing from the listing reduces friction and can create organic campus-to-campus discovery without adding a backend, database table, paid API or tracking.

### Changes
- `app.js`: share action added to Opportunity Hub cards; uses Web Share when available and clipboard fallback otherwise.
- `index.html`: app.js cache-busting version advanced to 3.2.44.
- `sw.js`: cache advanced to `acadex-3.2.44-opportunity-sharing`.

### Safety and compatibility
- No database, authentication, RLS, student data or existing modules changed.
- Share URL passes through existing `safeLink()` allow-listing.
- Native share cancellation is treated as user cancellation, not an application error.
- Existing browsers without Web Share API use the existing clipboard helper.

### Validation
- JavaScript syntax parsed successfully with `new Function(app.js)`.
- Verified exact insertion points and that the share action is only rendered for opportunity cards.
- Deployment and browser-level share-sheet/clipboard tests are pending GitHub Actions.
- No claim of live deployment until Pages workflow succeeds.

### Current baseline before this change
- Latest commit before this cycle: `a204ed0c317afba4ee7cb483dd2e5db5fbf91c5f`.
- Pages deployment, cross-platform smoke tests and release-safety checks for that commit all completed successfully.
- Supabase project `zhfgmtqmufbzbwgobqms` reported ACTIVE_HEALTHY; nine modules registered; RLS enabled on listed public tables.
- Security Advisor continues to report leaked-password protection disabled, eight authenticated-callable SECURITY DEFINER functions and one anon-callable SECURITY DEFINER function. No security permissions changed.
- Netlify `acadexng` published deploy remains ready but is not used as the production deployment path in this cycle.

## Release
- App commit: d6a8d0d6317844172c007645b6cd8818c1b472ad
- Service-worker commit: 91bae1fb1787848e456c8beb0626a5ada26e76b7
- HTML version commit: 0eecd14698de6df1e35e058d3c712a7085737c69


## 8 December 2026 — Service-worker asset cache alignment

### Finding
The current page references `app.js?v=3.2.44`, while the service worker precache still requested `app.js?v=3.2.41`. The service-worker cache name was also still tied to the 7 December opportunity-sharing release. This mismatch could leave offline/precache behaviour behind the active app bundle.

### Change
- Updated the service-worker cache namespace to `acadex-3.2.44-asset-cache-alignment` so clients install a fresh cache.
- Aligned the precached app bundle URL with the current `index.html` reference (`app.js?v=3.2.44`).
- Left the stylesheet URLs unchanged because they match the current HTML references.
- No database, authentication, RLS, student-data, or module logic changed.

### Validation and release
- JavaScript syntax parsing of the updated service worker passed.
- The first release-safety run caught that the cache namespace's numeric version must match the app bundle version. This was corrected to `acadex-3.2.44-asset-cache-alignment` while retaining a distinct cache name. The corrected commit `3c356e217ad61472687b0e6d8302262c74a9c474` is now the release candidate; Pages deployment and final release checks are not yet verified.
- The immediately preceding production commit `a50c0a6dd3777f8b25dd651539671ba2abf436c2` had successful Pages deployment, release-safety and cross-platform workflows.

### Supabase and Netlify
- Supabase project `zhfgmtqmufbzbwgobqms` remains ACTIVE_HEALTHY.
- Security Advisor still reports leaked-password protection disabled, eight authenticated-callable SECURITY DEFINER functions and one anon-callable SECURITY DEFINER function. No permission changes made.
- Performance Advisor reports 78 unused-index notices and 31 multiple-permissive-policy warnings; no indexes or policies changed.
- Netlify `acadexng` published deploy remains ready; GitHub Pages remains the configured production path.
