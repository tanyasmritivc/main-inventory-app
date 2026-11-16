# FindEZ World implementation

Status: backend and migration 088 deployed on November 16 UTC. Existing data and
access were preserved. Web and mobile implementation have not started.

## User decisions override the supplied prototype

- World projects the existing inventory. It does not create a parallel inventory.
- `items.location` remains the existing Space/location string.
- Canonical keys are `spaces.id`, `items.item_id` and `bins.id`. An organization can
  have several equally named Spaces; names are never identifiers.
- Shelf/drawer/cabinet positions are separate `world_storage_areas` and
  `world_item_places` metadata. Layout coordinates use `item:UUID`, `bin:UUID` or
  `area:UUID`; decorative pieces have independent UUIDs.
- No Showcase table, gallery, submission, moderation or platform-admin mechanism.
  Private, revocable share links remain in scope.

## Verified live model

`items` stores name, quantity, category, image_url, inventory_id, space_id, bin_id,
location and the existing reorder fields. `spaces` stores id, name, inventory_id,
user_id and its existing physical_location_id. `bins` belongs to an existing Space
and compatibility inventory. The physical-location tree maps Spaces; it is not an
item's internal shelf position.

`app_inventories` remains internal compatibility storage, with organization_id,
team_id and its existing role rules. `app_organization_members` gives organization
members a viewer floor over all its Spaces. Existing editor/admin/owner grants
remain authoritative. World wraps `findez_inventory_role` and preserves the old
personal Shared Space fallback with its exact Space/inventory/share boundaries.
World mutation functions reuse `findez_lock_inventory_authority` before checking
roles, in the existing parent-first lock order.

Low stock requires `reorder_enabled`, a saved `reorder_threshold`, and known
quantity at or below that threshold. Zero quantity alone does not imply low stock.

Existing web creation is `/inventories/{inventory_id}/add_item`; legacy `/add_item`
remains compatible. Its existing normalized-name/Space merge behavior is preserved.
Existing update_item paths still own inventory edits and Space moves. Neither
existing request schema accepts bin_id. Therefore the new World placement
transaction only updates canonical items.bin_id and the separate area association,
with expected prior values for conflict detection and Undo. It cannot create an
item or change location, Space, name or quantity. Existing item audit triggers run.

No platform admin is added. Showcase decisions and permissions are deferred.

## Migration and API

`backend/supabase/migrations/088_world_game.sql` adds 11 World tables and private
service functions. It does not alter existing tables, columns, functions, policies,
memberships or inventory rows. Direct authenticated writes are denied; readers can
read accessible layouts/areas/placements and their own XP ledger. Backend writes
enforce permissions, revisions, bounds, unlocks and transactional XP rules.

| Endpoint | Contract |
| --- | --- |
| GET /world/spaces | Canonical readable rooms, bins, areas, layout/revision, up to 400 items per Space, capped flag and organization scopes |
| PUT /world/layouts/{space_id} | `{layout, revision}`; returns confirmed layout and incremented revision; 409 on stale writes |
| POST /world/spaces/{space_id}/storage-areas | `{id,name,kind,parent_id?}`; idempotent new area |
| PUT /world/placements/{item_id} | `{area_id,expected_area_id,bin_id,expected_bin_id}`; returns confirmed and previous positions |
| GET /world/me | Season XP/level, lifetime XP/rank, streak, permanent best level/unlocks, quests and server rules |
| POST /world/events | `{kind,ref,value?}`; server-computed XP, new unlocks and completed quests |
| POST /world/quests/{quest_id}/claim | Complete quest award, once per season |
| GET /world/daily?scope_id= | Fixed UTC-day targets from the selected organization, or personal fallback |
| POST /world/daily/score | `{scope_id,seconds}`; confirmed best time and idempotent daily game XP |
| GET /world/daily/leaderboard?scope_id= | Top 20 first names, times and own-row flag; no emails or user IDs |
| POST /world/shares | `{space_id,request_id}`; retry-safe random-token link, toggles off |
| GET /world/shares?space= | Editor-only current links |
| PATCH /world/shares/{id} | Independent count/location/photo toggles or irreversible revoke |
| GET /public/world/s/{token} | Names and projected layout by default; opaque public IDs; optional fields only when opted in |

Example layout save: `{"revision":0,"layout":{"v":2,"floor":0,"pieces":[],"places":{}}}`.
First scan result includes `{"gained":10,"xp":10,"level":1,"leveled_up":false}`;
the same scan returns gained 0. Public item defaults are only `{id,name}`.
Private images use existing authenticated delivery. Explicitly shared photos use
known, authorized bucket paths and 60-second signed URLs, with label fallback.
Public shares send no-store/noindex headers, are rate limited, and become invalid
when revoked or when their creator no longer has edit access.

## Rules and compatibility decisions

`backend/app/services/world_rules.py` is the single source for XP, caps, thresholds,
quests and unlocks. Add and spot share the 600-XP daily budget. A recent creation
earns automatic spot XP only for a verified storage area or canonical bin, never
merely for its required Space/location string. Every event has a retry identity;
game/build retries cannot pay twice. Daily targets are snapshotted by scope and
UTC day. Counts/Where games never invent unavailable quantities or storage labels.

Season ftc-2026-2027 starts at the announced September 12, 2026 kickoff. The
September 1, 2027 end is a configurable game-season boundary, not a claim about
the next official kickoff. Future season ranges must be configured before expiry.

## Verification and release protection

- Full backend/API-doc suite: 1,717 passed, ten subtests passed.
- Fresh deployed-source candidate: 49 World/inventory/org/private-image checks.
- Disposable database: real RLS, canonical placement and Undo, forbidden viewers,
  conflict checks, XP idempotency/caps/quests/streak, locked styles, daily scores,
  share defaults/retry/revoke and automatic spot XP.
- Concurrent requests: one scan award, 300-XP game cap, one layout revision winner,
  one share token, and four permission-revocation races denied.
- The existing rename test failed identically at the unchanged base commit. Only
  its fake's empty-table initialization was corrected; production rename code was
  untouched.

The candidate overlays four new Python modules and appends one router registration
to a fresh production source snapshot. Hash guards must preserve all unrelated
files. Back up the database and compare existing data/permission fingerprints
before and after migration. Preserve current live web changes when the web phase
starts. No Vercel preview or blind production git reset/pull is authorized.
Revert the router registration and remove only the new modules for API rollback;
unused additive World tables can remain without affecting existing functionality.

Live acceptance account selected by the user: tanya28c@gmail.com. Existing stock
must not be used as disposable fixtures. Test inventory writes stay in the isolated
database; production read checks and new World metadata checks are separately
reported. Public App Store submission is outside this release.

## Backend delivery receipt

Migration 088 applied with a verified private database backup and transactional
row fingerprints over 14 existing tables. All 64 users, 25 Spaces and 2,294 items,
existing memberships/roles, and existing public functions/policies were preserved.
The source overlay preserved 183 existing app files and appended router registration.
Public HTTPS health and DB health return 200; anonymous World reads return 401.

For the selected live account, in-process API read contracts pass for World data,
progress, daily targets, leaderboard and share listing, plus existing profile,
Spaces and personal directory. This uses the explicit actor with existing server
DB permissions, not a new login token. Real signed-in Safari identity was verified
separately. Live SQL scan/retry, storage placement/Undo, spot XP, layout and share
create/revoke probes passed inside one transaction that was rolled back. No stock,
layout, share or XP probe writes were retained. A daily challenge snapshot is the
only World metadata created by the read checks. See backend-release.json.

Web/mobile are still pending. Source commits stay local because the standing
prohibition on Vercel previews prevents an unverified push-triggered deployment.
