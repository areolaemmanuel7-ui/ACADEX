# ACADEX Daily Improvement — 4 December 2026

## Initiative
Add a deadline-aware **Closing soon** filter to the Opportunity Hub.

## Why
Students can miss scholarships, internships and jobs when deadlines are buried in listings. A seven-day closing window makes urgent opportunities easier to find without introducing a new backend service, notification provider, database table or recurring cost. It can support every university using the existing Opportunity Hub.

## Changes
- Added a **Closing soon** tab to the existing Opportunity Hub filters.
- The filter includes records with a valid deadline from the current time through the next seven days.
- Records without a valid deadline and already-expired records are excluded from this view.
- Bumped the service-worker cache to `acadex-3.2.41-opportunity-deadlines` so existing installations can receive the updated application shell.
- No database schema, records, authentication, RLS policies or existing modules were changed.

## Validation
- JavaScript syntax parsing with `new Function(app.js)`: passed.
- Source inspection confirmed the new tab is connected to the existing filter handler and deadline field already used by opportunity cards.
- Live browser interaction and device testing: not yet performed.
- First release-safety attempt caught an app/service-worker version mismatch (app `3.2.41`, cache `3.2.1`). Corrected the cache to `3.2.41`; follow-up workflows are pending.
- Deployment: pending verification from GitHub Actions.

## Release history
- App change commit: `7fc38c5cfb114a8dc04ea3c7de7c1e5729518918`
- Cache change commit: `5ceec35939d3037804e9f31b65533589d89e52d7` (initial cache commit; version alignment follow-up: `217bcc0284f6b68e6cb65e80a685fd7e48733e3e`)

## Outstanding observations
- The 3 December cross-platform smoke-test workflow completed successfully.
- The 3 December release-safety workflow failed; its cause needs inspection before treating that check as green.
- Supabase performance advisor continues to report multiple permissive RLS policy combinations. No policy was altered in this cycle.
