# Inventory chat reads imported spreadsheet records

Status: deployed to the self-hosted FindEZ backend on November 13, 2026.
Branch: `fix/inventory-chat-imported-records`.

The inventory chat said no order records existed even while the Space displayed
original spreadsheet columns with cancelled orders. Organization-wide chat had
an imported-record tool, but inventory and Space chat did not use it.

The existing inventory_query tool now accepts a spreadsheet query. It discovers
saved source columns, filters original values, groups records, and counts distinct
order IDs separately from item rows. The shared summarizer preserves the original
world-chat behavior. The scoped client and owner filter constrain reads; Space
chat forces its Space and rejects a different Space. Cross-inventory overrides
and silently ignored stock filters are rejected. The 10,000-record cap and
incomplete-result indicators remain explicit. Spreadsheet content is untrusted.

## Validation

- Full local backend suite: 1,683 tests and ten subtests passed.
- Focused imported-record tests: 30 passed locally and against fresh live source.
- Production-specific Space chat smoke: forced Space and cross-Space rejection pass.
- Live Safari inventory chat: real provider returned eight cancelled orders across
  113 item rows from 380 imported rows, with order IDs and per-order row counts.
  This agrees with the prior read-only source audit. No customer data is committed.
- Service API and database health passed after restart.

## Deployment

Applied the two-file source diff to a fresh snapshot of the deployed backend,
preserving unrelated live changes. The guarded installer verified hashes of all
175 Python source files, backed up originals, atomically installed only
app/services/ai_agent.py and app/services/world_imports.py, restarted the findez
systemd service, and checked health. All 173 unrelated files were preserved.
Rollback: /home/ubuntu/findez-inventory-import-release-20261113/rollback.

No inventory writes, migrations, web build, mobile build, Vercel deployment or
Render deployment. One verification chat was saved through the normal UI.
No push: repository automation may create a Vercel preview.
