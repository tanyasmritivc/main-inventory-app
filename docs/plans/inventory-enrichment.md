# Inventory classification and AI Inventory Enrichment

Deployed November 15, 2026 to FindEZ's existing self-hosted production server.
User approved the exact migration after rehearsal, then migration 086 was applied
once. The API, web and overnight worker are active; API/database health and the
authenticated public review page pass. Real product photos only.

Deployment receipt: `inventory-enrichment-deployment-receipt.json`.
Ordinary approved SSH/SCP commands were used, without credential transfer or
access-policy bypass. No customer inventory was modified for testing. No Vercel,
Render, native binary release, or historical-item backfill.

## Exact migration for review

File: `backend/supabase/migrations/086_inventory_intelligence.sql`

SHA-256: `f882faa02a353ff5c2bc95ccb8561f58709df7feb4f564ae534014b5ed8be3bc`

Remote identical copy:
`/home/ubuntu/findez-intelligence-release-20261115/086_inventory_intelligence.sql`

Within one transaction, with a 5-second lock timeout and 60-second statement timeout:

- Add `items.inventory_role`, default `unclassified`, with the seven-value check.
- Add `app_inventory_intelligence_settings`, `app_item_enrichment`, and
  `app_enrichment_image_cleanup`, protected by RLS and service-role grants.
- Add two queue indexes, seven functions, and three triggers for enqueueing,
  stale-identity invalidation, and durable image-cleanup receipts.
- Extend the existing `findez_delete_inventory_contents(uuid,uuid,text)` allowlist
  by ONLY `app_item_enrichment` and `app_inventory_intelligence_settings`.
  Preserve the newer production personalization entries and all other safeguards.
- Notify PostgREST to reload its schema.

No historical backfill. Existing items get the neutral `unclassified` default;
existing photos, quantities, import values, reorder policies and decisions are
unchanged. New items and identity edits may enqueue suggestions after migration;
the worker was enabled only after application rollout and provider checks passed.

## Implemented

- Seven persisted roles: personal_asset, consumable, replenishable_supply,
  equipment, retail_stock, raw_material, unclassified. Creation queues an AI
  suggestion. Accept it in review or override the classification in item details.
- Classification never enables alerts, invents a minimum, changes quantities or
  erases existing explicit reorder policies. Low-stock queries and the household
  summary require an enabled saved threshold. Zero stock remains separately
  queryable without implying an alert. Chat can filter by inventory role.
- New items and identity edits without a photo queue for the next 02:00 run in
  the inventory's time zone. This applies to imports and manual entry when
  photo suggestions are enabled. The November 29 scheduling migration preserves
  existing review decisions and timezone settings.
- Photo review checks source-row images, verified catalog records, linked
  product pages, edition-specific book covers, manufacturer listings and retail
  or grocery barcode references. The worker can search a product title or brand
  and model across categories. For manually entered names it uses the FindEZ
  gateway to extract a public product title before an external title lookup.
  Reviewers can inspect the source and match basis. The worker checks the actual
  image against the inventory description and can try another product photo
  when a picture is unusable. Unconfirmed items can remain without a suggestion.
- Worker mirrors candidates privately with bounded downloads, public DNS checks,
  TLS hostname validation, pinned addresses, redirect validation and raster
  normalization. Repeated photos for distinct product identities are rejected.
- Separate image and classification review cards, source links, qualitative
  confidence, pagination, per-item approve/reject/retry, and selected-page bulk
  approval. Item details provide manual classification and existing photo upload.
- API and transactional decisions recheck inventory membership and item identity.
  Existing or newly uploaded photos cannot be overwritten. Leases are durable;
  stale lease completions cannot replace newer work. Due photo jobs take priority
  over classification backlog. Up to four configurable workers can process jobs.
- Rejected/stale/deleted suggestion photos get durable cleanup receipts. Cleanup
  preserves files still referenced by any inventory, including shared content.
- Web uses existing appearance variables and font. Native imports also enqueue
  through the database, but no native review screen or mobile binary is included.

## Validation results

The exact migration above passed all 13 checks in
`docs/plans/inventory-enrichment-rehearsal-results.json`.
Runner: `backend/tests/sql/inventory_intelligence_rehearsal.py`.

- Fresh production schema-only dump restored into a Docker PostgreSQL 17 container
  with `--network none`, using synthetic records only. Schema SHA-256:
  `08dabcee18b5d2c0402af71e68015e235a0072d593269f87ed054a6f6c1e11f1`.
- All original row hashes across 114 tables match after migration, ignoring only
  the intentionally added classification column. No legacy jobs are queued.
- All original columns, ACLs, RLS policies, constraints, indexes and triggers match.
  The only existing function difference is the two reviewed allowlist additions;
  its existing permissions are unchanged.
- Anon/authenticated roles cannot directly access new tables or mutation RPCs;
  service role has the worker permission. Approval races use the service role.
- Simultaneous approvals are idempotent. Concurrent manual photos win; identity
  edits and inventory moves invalidate old approvals; authority loss denies writes.
- Concurrent workers claim different jobs; stale lease completions cannot overwrite
  the newer attempt.
- The non-destructive pause rollback passed twice: all rows are preserved, and new
  imports no longer create enrichment jobs.
- Earlier composed-fixture SQL checks also passed bulk rejection without partial
  writes, timezone scheduling, role/alert separation, existing-photo preservation,
  cleanup receipts and deletion in the composed fixture.
- Production-source web build passed with Webpack and the existing production
  environment. All 72 web suites / 543 tests passed across the full run and the
  focused rerun after restoring a missing account-deletion test fixture.
- Production-source backend: 1,415 passed / 301 failed. Unchanged production with
  the same repository tests: 1,379 passed / 304 failed. NO new failures were introduced;
  older chat mocks and absent documentation fixtures account for baseline differences.
- Source guard passed: 679 original snapshot files and 23 feature files checked.
  Exact originals/candidate hashes are in `inventory-enrichment-source-manifest.json`;
  result is `inventory-enrichment-source-validation.json` in this directory.

## Known limits and pre-existing issue

`commerce_connections` and `recognition_observations` already exist as inventory
foreign-key dependencies but are absent from the existing deletion allowlist.
The baseline and migrated copies both reject inventory deletion with
`Unreviewed inventory dependency`. This migration preserves that fail-closed
behavior and does not silently expand scope to repair unrelated deletion semantics.

The database rehearsal used a schema-only clone and synthetic data, not a full
customer-data restore. Live classification returned personal_asset for a synthetic
iPhone example without changing alert policy. Verified-catalog brand/part matching
successfully downloaded and normalized a real product photo (219,781 bytes).
The external Go-UPC barcode provider is not configured; catalog matching is
available, but unmatched products receive No match. Overnight throughput has not
yet been measured in production. The last observed free disk was about 612 MB;
preserve unrelated staging and coordinate future builds accordingly.

## Rollback plan

Rollback is additive and non-destructive; do not drop the new tables/column or
restore an old whole database over newer customer activity.

1. If the migration transaction fails, ON_ERROR_STOP plus its transaction prevents
   partial schema activation. Do not enable the app or worker. Inspect the result.
2. If later activation or health checks fail, stop the feature's new
   `findez-enrichment` worker first. Keep it disabled. Remove only this feature's
   newly created systemd overrides, never existing overrides or environment files.
   Exact override paths are recorded in the deployment receipt. Both basenames
   contain 40 z characters followed by `-inventory-intelligence.conf`.
3. Restore ONLY modified backend files from
   `/home/ubuntu/findez-intelligence-release-20261115/rollback/backend/`, and remove
   only newly added feature files whose hashes still match the deployed manifest.
   Refuse overwrite if another deployment has changed a file.
4. Return `findez-web` to its retained previous release:
   `/home/ubuntu/findez-sidebar-plan-20261113/frontend`.
   Removing this feature's newly added web override restores the existing configuration.
   Backend remains `/home/ubuntu/findez/backend` with its existing venv and env files.
5. Apply `backend/deploy/pause_inventory_intelligence.sql` to disable ONLY
   `item_intelligence_insert` and `item_intelligence_identity`. This script was
   rehearsed twice. It retains approved values, all review/cleanup receipts,
   existing customer data, and unrelated triggers.
   SHA-256: `144d6901786012205ce8d79adb745d0cf6fca9ecc589316576895d03dcb7c16e`.
6. Reload systemd and restart only the affected `findez` and/or `findez-web`
   services. Verify local `/health`, `/health/db`, and public HTTPS behavior.
   Leave the worker stopped if any check fails. Record resulting hashes/status.

Original-source rollback archive (12 previously existing feature files):
`/home/ubuntu/findez-intelligence-release-20261115/findez-intelligence-rollback-source.tgz`

Archive SHA-256: `c801e5a70093585ec312477ad79774524c44d61535dfdbd3c47c948d60742737`.
Original backend/web source snapshots are retained in the same staging directory.
No environment files or credentials are included in the rollback archive.
The production function's original definition is also in the schema-only snapshot;
no automatic destructive down-migration is planned.

## Deployment record

- Exact migration approval received in the user's “yes” reply after the rehearsal
  and hash review. Migration 086 committed once; it was not reapplied on retry.
- First activation rolled back because its check expected `/openapi.json`, which
  production intentionally disables. Original source/services were restored and
  both enqueue triggers paused successfully; the additive schema was retained.
  `activation-first-attempt.json` remains in the remote release directory.
- Corrected the deployment check to require HTTP 401 for anonymous enrichment
  access. The retained paused schema matched the rehearsed paused clone fingerprint.
  The resume script enabled only the two approved enqueue triggers. No runtime
  source change or rebuild was needed for this check correction.
- Application activated at 2026-11-16T00:01:03Z. API and database health passed;
  public homepage returned 200. Build ID: `KeBLTtH7OHg1GD_bbZSQ-`.
- Active web: `/home/ubuntu/findez-intelligence-release-20261115/candidate/frontend`.
  Backend remains `/home/ubuntu/findez/backend`. Previous web release retained.
- Read-only authenticated Chrome acceptance opened an inventory's review page:
  settings, filters, review controls and All caught up loaded without errors.
  No historical jobs were expected; no customer decisions/settings were changed.
- `findez-enrichment` installed, enabled and active with zero restarts. Uses the
  existing backend venv and environment files, concurrency 2. Its reviewed unit is
  `backend/deploy/findez-enrichment.production.service`; hash is in the receipt.
- Final verification matched all 23 deployed feature files and preserved all
  667 unchanged source files. All three services active. Receipt finalized at
  2026-11-16T00:09:47Z. No repository push into deployment automation.
- The committed activation script records this specific release and its guarded
  recovery, not a general redeploy command. Do not rerun it on the deployed state.
  Source preflight intentionally expects pre-deployment originals and will reject
  the already activated tree. Coordinate any later release against fresh snapshots.

To use: open an inventory and choose **Review photo and classification suggestions**.
Set its time zone in Overnight photo settings. New spreadsheet imports without
photos are eligible for the next 02:00 run. Review and approve suggestions before
images/classifications are applied. Review is on the web; native imports enqueue
through the same database but no native review screen was shipped.

Disposable QA container `findez-intelligence-qa-20261115` and its before/after
rehearsal databases remain for inspection. Preserve other tasks' staging and QA.
