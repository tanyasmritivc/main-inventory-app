# CAD hero release, 2026-11-12

Live: https://www.findez.ai/cad-intelligence

Deployed over SSH to the existing self-hosted server. Production Next.js webpack build passed; build ID `4ob0HP8Z_9TeP9I0cLYb9`. Activated `findez-web` using `/home/ubuntu/findez-cad-hero-art-20261112/frontend`. Source and configuration hashes were checked against the active release before switching. Only four hero-related runtime files differ. Public CAD page and sign-in health checks passed. No Vercel, Render, staging service, or local preview was used.

## Files

- Added `frontend/src/components/marketing-dark/cad-hero-art.jsx`.
- Updated `cad-public-content.tsx`, `cad-public.css`, and `cad-public-runtime.js` in that directory.
- Unpacked the supplied package into `docs/cad-hero-art/` and added this receipt plus live screenshots.
- Updated `.agents/ACTIVE_WORK.md` with release status.
- No files removed.

The original hero text, buttons, links and typography remain unchanged. The supplied geometry and drawing timeline use the site's existing font variables. The `.hart` canvas has a 10-second loop, visibility and document-hidden pausing, a ResizeObserver, DPR capped at 2, reduced-motion final state, and lifecycle cleanup. Background opacity is 40% while the CAD hero intersects the viewport. Only the CAD-specific background wrapper changed; other pages are unaffected.

## Verification

Changed-file ESLint passed with one pre-existing unused-variable warning in an untouched part of cad-public-runtime.js. Production build passed. Safari live checks used 1440 by 900 and 390 by 844 responsive viewports. Observed wireframe, labels, status chips, summary, repeat cycle and animation after scrolling away and returning. Screenshots are in `live/desktop.png` and `live/phone.png`.

Safari exported a 68.36-second memory timeline with 94 samples. Total sampled memory started at 113.33 MiB, peaked at 116.53 MiB and ended at 75.33 MiB. It did not show sustained growth in this sample. The recording includes a tab switch and an approximately 8-second pause, so this is not an uninterrupted one-minute leak test. The raw trace remains in the local Downloads folder as `findez-cad-hero-memory-20261112.json` and is not committed. Reduced-motion and cleanup behavior were reviewed in source, not independently profiled in the live browser.

Rollback: restore `/tmp/findez-cad-hero-service-backup.conf` to the original effective `findez-web` service override and reload/restart the web service. The previous production directory remains intact.

Changes are committed locally on `style/cad-hero-art-20261112`. Do not push this branch while GitHub pushes can trigger Vercel previews, which this task explicitly prohibits.
