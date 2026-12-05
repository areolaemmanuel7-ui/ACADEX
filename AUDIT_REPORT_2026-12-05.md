# ACADEX improvement log — 5 December 2026

## Initiative: Opportunity applicant safety guidance

Added an accessible, collapsed-by-default safety checklist to Opportunity Hub cards. It reminds students to verify vacancies through official organisation channels, be cautious of unofficial processing fees, never disclose passwords/PINs/one-time codes, and check domains and contacts before sharing personal information. It directs suspicious listings to ACADEX administrators.

## Scope
- `app.js`: opportunity-card safety details block.
- `styles.css`: responsive, keyboard-visible focus styling.
- `sw.js`: cache version advanced to `acadex-3.2.42-opportunity-safety`.
- No database schema, policies, authentication, existing records, or module routes changed.
- No external API or recurring operating cost added.

## Validation
- JavaScript parsed with `new Function(app.js)`.
- Insertion point and service-worker cache declaration checked before writes.
- Browser/mobile interaction test and production deployment still pending.

## Current review context
- Supabase project reports ACTIVE_HEALTHY.
- Supabase Security Advisor continues to report outstanding security-definer and RLS performance findings; no permissions were changed.
- Netlify `acadexng` has a published deploy marked ready, but its non-production branch has SSO access control; GitHub Pages remains the production deployment route.

## Deployment
Pending GitHub Actions verification for this commit.
