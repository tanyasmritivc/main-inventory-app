# One website typeface — November 15, 2026

User requested consistent fonts on every page after spotting mismatched headings
and body text on Connections. All website text now uses the existing self-hosted
Inter font. Semantic code, preformatted text, keyboard shortcuts and sample output
keep monospace. Component sizes, weights, spacing, colors and layout are unchanged.
This supersedes older separate display/body/AI-reply family choices for the web.
Native application typography is outside this website-only change.

The root-loaded globals.css owns a named typography layer with important family
rules, so legacy inline declarations, route styles and CSS loading order cannot
silently switch the family. The token uses current production --font-app-inter
with --font-inter fallback for older source layouts. SVG icons are unaffected.

## Verification

- Local web suite: 47 suites / 335 tests passed. TypeScript and diff checks passed.
- Fresh production-source webpack build passed with the existing production
  environment and inventory intelligence flag preserved.
- Browser fixture using compiled production CSS: eight text/control elements
  share one computed family despite late important/inline legacy declarations;
  nested code remains monospace.
- Live authenticated Connections and enrichment pages and public robotics landing
  page visually verified. No customer inventory or preference changes were used.
- Local/public web 200; API, web and enrichment services active.

## Deployment

One runtime file overlaid on a fresh snapshot; 515 baseline file hashes rechecked
immediately before activation and 514 unrelated files preserved. Previous release
retained. Only findez-web restarted. No database/backend/native changes.

- candidate_release: `/home/ubuntu/findez-font-unification-20261115/frontend`
- previous_release: `/home/ubuntu/findez-enrichment-ui-20261115/frontend`
- build_id: `yml4eiXi8IkeY3rF6aTpV`
- activated_at_utc: `2026-11-16T01:08:25Z`
- override: `/etc/systemd/system/findez-web.service.d/zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz-font-unification.conf`

Rollback: remove only the override recorded above, run systemctl daemon-reload,
then restart findez-web. Verify effective WorkingDirectory and public/local web
health. Existing overrides, environment references and the previous release remain
in place. The activation script automatically restores the old release on failure.
Full original/deployed hashes are in web-font-unification-deployment.json; release
folder also retains stage.py, activate.py, overlay.json and receipt.json.
No repository push, to avoid Vercel/Render automation. Removed only this new
build's disposable .next/cache after its successful build to recover disk space.
