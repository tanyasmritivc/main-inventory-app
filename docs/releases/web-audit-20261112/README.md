# Web audit, November 12, 2026

## Fixes

- Session recovery: successful TOKEN_REFRESHED events now recover an initially failed session lookup and replace a stale account identity. Ordinary same-account refreshes still avoid restarting token-keyed page effects. Pending stale session responses cannot overwrite recovery.
- Inventory search: reserve space for the search icon after the shared themed input padding rule. The initial specificity-only adjustment did not win the final cascade in Safari; the final rule follows the generic control rule.
- Regenerated stale local Next route types left from the parked Onshape branch. No tracked configuration change.

## Validation

- Complete web Jest suite with coverage: 91 suites, 690 tests passed, zero failures or skipped tests. Four new session tests; two regression cases failed before the fix.
- TypeScript: passed after route type regeneration.
- Full ESLint: zero errors, 71 existing warnings. Warnings include legacy any types, unused variables, native dynamic image elements, and intentional generation-counter cleanup patterns. They were not suppressed.
- Production dependency audit: zero known vulnerabilities reported by npm audit --omit=dev.
- Production webpack build and its TypeScript gate: passed.
- 38 live public/download/protected-route checks: passed, including expected sign-in redirects. Marketing anchor checks found no missing targets.
- Signed-in Safari: organization navigation, CAD inventory selection, Fusion and spreadsheet source selection, disabled compare without a file, Profile, personal Connections scope, attachment menu open/close, inventory search, item details and imported fields, quantity editor open/cancel. No customer records changed.

## Scope and limits

This was the complete configured web automated suite plus read-only production acceptance. Live payment, OAuth account creation, camera hardware, external Onshape registration and destructive/customer-data write flows were not exercised. This is not a claim that every possible production defect has been eliminated. Backend and Flutter suites were outside this web-only change.

## Deployment

Direct SSH deployment to the existing self-hosted findez-web service. Production source copied from the active release with hash guards, existing environment and assets preserved, production build completed before service activation, rollback configured. No Vercel, Render, local preview or staging site. No dependency, database, backend, mobile or authentication-provider configuration changes.

Only use-api-session.ts and interior-tokens.css change runtime behavior; api-session-recovery.test.tsx adds regression coverage. Source manifests record deployment hashes. A prior imported-sheet test present locally but absent in the production source copy is retained locally; runtime source otherwise matched before this audit.

Local commit only because repository pushes have triggered prohibited Vercel previews.

Final live release: `/home/ubuntu/findez-web-audit-final-20261112/frontend`. Build: `essLPi5XXZJ85CQh_1Er9`. Web service active; post-deploy public checks passed for all 38 routes.

Final Safari reload confirmed separated search icon/placeholder and the existing 298-item inventory loaded successfully.
