# Compact inventory enrichment UI — deployed November 15, 2026

The review page now uses a compact heading, schedule summary, bordered review panel,
smaller controls and concise copy. Empty queues hide irrelevant bulk actions and
pagination. Inventory links retain their scope; the entry link reads “Review AI
suggestions”. Failed inventory reads show Retry without false zero counts or an
empty-inventory claim. Failed review reads are distinct from an empty queue.

Only four web runtime files were deployed from a fresh snapshot of the active
organization-spaces release. All 515 baseline hashes were checked immediately
before activation; 512 unrelated files remained unchanged. No backend, database,
customer inventory, or native app changes were made.

## Validation

- Ten enrichment tests and one inventory load/retry integration test pass.
- TypeScript and focused lint checks pass; production Next.js build passes.
- Desktop, 390px and 768px layouts reviewed in light/dark themes with synthetic data.
- Authenticated public review page displays the deployed compact layout.
- Read-only public inventory acceptance loaded 380 items successfully.
- Local/public web returned 200; API, web and enrichment services remain active.
- Full production-source test run exposed one unrelated existing stale navigation
  expectation in workspace-profile.test.tsx (Workspaces link removed by the
  organization-spaces change). Missing sandbox fixture failures passed on rerun
  after supplying the existing fixtures. No unrelated source/tests were changed.

The screenshot's original inventory loading failure was not reproduced; this
change corrects the error presentation and provides recovery, without claiming
to resolve an unconfirmed backend cause.

## Release and rollback

Active release: `/home/ubuntu/findez-enrichment-ui-20261115/frontend`

Build: `SS2nsm5wAoylGh3pXe0Dn`

Activated UTC: `2026-11-16T00:35:10Z`

Previous retained release: `/home/ubuntu/findez-organisation-spaces-20261115/candidate-flag/frontend`

Systemd override: `/etc/systemd/system/findez-web.service.d/zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz-enrichment-ui.conf`

Rollback removes only the override above, runs `systemctl daemon-reload`, then
restarts `findez-web`. Existing overrides and the prior release are retained.
Verify effective WorkingDirectory and local/public web responses afterward.
Activation automatically restores the prior release on failed health checks.
Only the web service was restarted. Production environment references were
preserved. No repository push was used, to avoid Vercel/Render automation.

Exact original/deployed hashes are in `inventory-enrichment-ui-deployment.json`.
The server release directory retains overlay.json, stage.py, activate.py and
receipt.json alongside the tested frontend build.
