# ACADEX review — 10 December 2026

## Initiative
Respect the operating-system reduced-motion preference across the existing student platform. This improves accessibility for students who experience motion sensitivity or prefer reduced animation, without changing module behaviour or adding dependencies.

## Verified baseline
- Repository: `areolaemmanuel7-ui/ACADEX`
- Baseline commit: `9ef625b35916551a3e8e3cf2d2f124f53db1950f`
- Supabase project: `zhfgmtqmufbzbwgobqms`, status `ACTIVE_HEALTHY`.
- Netlify project: `acadexng`; published deploy state reported ready, but it is not proof of the GitHub Pages release.
- Latest baseline release-safety and cross-platform workflows both completed successfully.
- Existing stylesheet had focus-visible styling but no `prefers-reduced-motion` rule.

## Changes
- Added a CSS media query that reduces animation and transition duration and disables smooth scrolling when the OS requests reduced motion.
- Updated the stylesheet asset query in `index.html` and the service-worker precache to `styles.css?v=3.2.44`.
- Rotated the service-worker cache namespace to `acadex-3.2.44-reduced-motion-accessibility`.
- No JavaScript, database, authentication, RLS, student records, or module workflows changed.

## Validation
- Confirmed the new media query was absent from the baseline stylesheet before adding it.
- Confirmed the HTML stylesheet reference and service-worker precache use the same version.
- Confirmed the cache namespace retains the app release number `3.2.44`.
- GitHub release-safety, Pages deployment and cross-platform checks must complete for the resulting commit before calling the release deployed.
- Manual reduced-motion testing on Android/iOS remains outstanding.

## Deployment
Pending GitHub Actions verification. No claim of live deployment is made in this report.

## Security
Supabase advisor still reports one anon-callable SECURITY DEFINER function (`get_acadex_user_count()`), eight authenticated-callable SECURITY DEFINER functions, leaked-password protection disabled, and 31 multiple-permissive-policy performance findings. No database changes were made. Each function and policy requires dependency-aware review; no blanket revocations were applied.

## History
- 2026-12-10: Reduced-motion accessibility support added; release verification pending.
