# Inventory classification and AI Inventory Enrichment

Local feature draft on `feat/inventory-classification-enrichment`. Not deployed
or enabled. User selected real product photos only. No generated illustrations.

The user explicitly requested deployment on November 15 after the local delivery.
Deployment authorization is recorded; validation and network access are still
required. The renewed SSH probe cannot resolve openstack.ftctools.com in this
session. A request to run the SSH probe outside the sandbox was then rejected
by the tool policy because sandbox escalation is disabled. The public site
returned HTTP 200 through curl. No remote inspection succeeded and no migration,
restart or activation was attempted. Deployment needs a session with working,
authorized SSH execution; user deployment consent is already recorded.

## Implemented

- Seven persisted roles: personal_asset, consumable, replenishable_supply,
  equipment, retail_stock, raw_material, unclassified. Creation queues an AI
  suggestion. Accept it in review or override the classification in item details.
- Classification never enables alerts, invents a minimum, changes quantities or
  erases existing explicit reorder policies. Low-stock queries and the household
  summary require an enabled saved threshold. Zero stock remains separately
  queryable without implying an alert. Chat can filter by inventory role.
- New spreadsheet-imported items without photos queue for the next 02:00 run in
  the inventory's configured IANA time zone. UTC is the initial fallback; the
  review page offers Use my time zone. No historical-item backfill is performed.
- Real-photo matching uses the existing verified product catalog and configured
  Go-UPC barcode provider. Original named barcode/manufacturer/MPN columns are
  considered. Exact-name matching also requires brand and model evidence.
  Generic names and ambiguous matches produce a visible No match state. This
  is not a general web image search and cannot guarantee a photo for every item.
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

## Verification

- Full backend: 1,716 tests plus ten subtests passed.
- Full web: 46 suites, 329 tests passed.
- TypeScript passed. Changed-file lint has zero errors; 22 pre-existing warnings
  remain in the large inventory page and spreadsheet modal.
- Focused image/queue/API checks passed after adding the download deadline and
  supported-raster allowlist.
- PostgreSQL rehearsal remains BLOCKED: this sandbox denies local socket access
  and shared-memory attachment. The disposable cluster was stopped. A fixture at
  `backend/tests/sql/inventory_intelligence.sql` is prepared but not executed.
- Production build remains BLOCKED: default Turbopack rejects the shared external
  node_modules symlink; the documented Webpack build reaches the existing Google
  font downloads and fails because fonts.googleapis.com cannot resolve here.
- No production database, customer inventory, provider, worker, VM, or TestFlight
  changes. No visual/live-provider acceptance claimed.

## Required rollout gates

1. Reconcile this narrow patch with fresh production source and actual schema.
   Production is a composite tree; never reset or replace the full checkout.
2. In an empty disposable database, run api_key_rls.sql, then
   inventory_intelligence.sql. Rehearse 086 on a fresh isolated production restore
   and compare unrelated data, permissions, dependencies and object definitions.
   Add concurrent approval/edit/move/revocation and worker-lease acceptance before
   enabling. The inventory-removal guard must still reject unknown dependencies.
3. The November 15 deployment request authorizes this feature rollout. Complete
   the migration review above before using that authorization; do not ask for
   deployment permission again. Migration adds roles and queue/settings/cleanup tables,
   functions and triggers; existing item images/quantities/policies are unchanged.
4. Apply migration, confirm schema reload, deploy only changed backend files, then
   enable FINDEZ_INVENTORY_INTELLIGENCE_ENABLED=true. Worker additionally requires
   FINDEZ_ENRICHMENT_WORKER_ENABLED=true. Concurrency defaults to 2, maximum 4.
   `backend/deploy/findez-enrichment.service.example` is a template; replace paths
   and user from the inspected live API service. It contains no secrets.
5. Build the web with local dependencies and available font downloads, setting
   NEXT_PUBLIC_INVENTORY_INTELLIGENCE=true only after backend readiness. Verify
   light/dark layouts, phone widths, current inventory isolation, bulk receipts,
   failed provider handling, real photo approval and existing-photo preservation.
6. Verify real barcode/catalog provider configuration and worker capacity. A
   scheduled start is not a promise of morning completion for huge imports.
7. Keep repository pushes disabled while its automation can create prohibited
   Vercel previews. Deploy only to the established self-hosted environment.

Disable the web/API feature flags and stop the worker for rollback. Keep the
additive schema and approved images/roles; do not discard user approvals.
