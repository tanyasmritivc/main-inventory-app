# Codex prompt 1 of 3: FindEZ World backend (Supabase + FastAPI)

Run this one first. Unzip this folder into the repo at `docs/findez-world/`, then paste everything below the line into Codex from the repo root.

---

BACKEND (FASTAPI) AND SUPABASE ONLY. Add the data and endpoints for **FindEZ World**, a game mode inside the app: people see their real spaces as an isometric pixel art world, scan items, add items, level up, finish quests, play three games with their own inventory, decorate their space, and share a space by link.

## Read first

- `docs/findez-world/SPEC.md`: the product spec, including every XP value, daily cap, level threshold, unlock and quest. Follow it exactly.
- `docs/findez-world/prototype/findez-world.html`: the playable prototype. Open it in a browser. Its constants `LV`, `LOCK`, `QUESTS`, `THEMES` and `KW` are the source of truth for levels, unlocks, quests, room styles and keyword models. It saves to localStorage; the real version saves through your endpoints.
- The repo's markdown docs are out of date. **Check the code, not the docs**, for how items, spaces, bins, organizations and permissions really work.

## Step 1: map the real data model before writing anything

Find and write down (in your report):

1. The items table and its fields for name, quantity, photo, and place. FindEZ stores an item's place as flat fields (space, bin, location, container). Some code may also use `space_id`. Use whatever the live code reads and writes today.
2. How a space is identified: a `spaces` row, a `space_id`, or the unique space name on items. World must key everything to that same identifier.
3. Organizations, workspaces and membership tables, and how RLS decides who can read and edit an item.
4. Any low-stock or "running low" logic that already exists.
5. The existing item create and item update paths the web app uses.
6. Any existing admin check.

If any of these is unclear or contradictory, **stop and report** instead of guessing.

## Step 2: new tables (additive only)

One migration in the repo's existing migrations folder. **Only create new tables, indexes, functions and policies. Never alter or drop existing tables or columns.**

- `world_layouts`: one row per space (real space identifier) plus its owning scope; `layout jsonb` shaped `{ v: 2, floor: <room style 0 to 15>, pieces: [{ t, x, z, r, y }], places: { "<stable key>": { x, z, r, y } } }`; `updated_by`, `updated_at`. RLS: readers of the space's items can read; editors can write.
- `world_seasons`: `id`, `name`, `starts_at`, `ends_at`. Seed one row for the current FTC season. The current season is the row whose range contains now (UTC).
- `world_progress`: one row per user: `user_id`, `lifetime_xp`, `best_level` (highest level ever reached, for permanent unlocks), `streak`, `last_xp_day`, `tour_done`, `updated_at`. RLS: each user reads and writes nothing directly; all writes go through the backend.
- `world_season_xp`: `user_id`, `season_id`, `xp`; unique on both.
- `world_xp_events`: the ledger: `id`, `user_id`, `season_id`, `kind`, `ref` (item id, game id or quest id), `xp`, `day` (UTC date), `created_at`. **Unique on (`user_id`, `kind`, `ref`)** for one-time kinds (`scan`, `add`, `spot`, `tour`, `quest`) so the same thing can never pay twice. Users can read only their own rows.
- `world_quest_progress`: `user_id`, `season_id`, `quest_id`, `progress`, `claimed_at`; unique on the first three.
- `world_shares`: `id`, space identifier, `token` (random, at least 22 URL-safe characters, unique), `created_by`, `created_at`, `revoked_at`, `show_counts`, `show_locations`, `show_photos` (all default `false`). RLS: only editors of the space. **No anonymous access through RLS.**
- `world_showcase`: `share_id` (unique, references `world_shares`), `status` (`pending`, `approved`, `rejected`), `submitted_by`, `submitted_at`, `reviewed_at`.
- `world_daily_scores`: `scope_id` (organization, or the user when they have none), `user_id`, `day` (UTC date), `seconds`, `updated_at`; unique on (`scope_id`, `user_id`, `day`); keep only the best (lowest) time.

Put the game constants (XP per kind, daily caps, level thresholds, quests) in **one Python module** (for example `world_rules.py`) copied from SPEC.md and the prototype, so they can change per season without a migration.

## Step 3: endpoints

Use the existing FastAPI auth dependency on every signed-in route. Follow the repo's router layout and naming.

**World data**

- `GET /world/spaces`: the caller's readable spaces, each with items (id, name, quantity, photo path, space, bin, location, container, category if it exists, running-low flag if that logic exists) and `world_layouts.layout`. Cap 400 items per space and say if capped.
- `PUT /world/layouts/{space}`: save a layout. Validate size (under 200 KB) and shape. Editors only. Reject a `floor` style the editor hasn't unlocked (style unlock level comes from `THEMES` in the prototype, checked against `best_level`).

**Progress**

- `GET /world/me`: season, season XP, level, XP to next level, lifetime XP, lifetime rank (one per 500 lifetime XP), streak, `best_level`, `tour_done`, quests with progress and claimed state, and the unlock list for the caller's level.
- `POST /world/events`: body `{ kind, ref, value? }`. The server decides the XP. Never trust XP from the client.
  - `scan`: `ref` is an item id the caller can read. 10 XP once per item, ever.
  - `add`: `ref` is an item id created by the caller in the last 10 minutes. 25 XP once per item. If that item's location field is filled, also record `spot` (10 XP) once.
  - `game`: `value` is `{ game: "find" | "count" | "where", right?, seconds? }`. 30 XP per finished game, plus 10 per right answer (max 5) for count and where.
  - `build`: 5 XP per placed piece.
  - `tour`: 20 XP once.
  - Apply the daily caps from SPEC.md per kind. Over the cap still counts toward quests but gives 0 XP.
  - Update streak (consecutive UTC days with any XP event), season XP, lifetime XP, `best_level`, and quest progress in the same transaction.
  - Response: `{ gained, xp, level, leveled_up, new_unlocks, quests_completed }`.
- `POST /world/quests/{quest_id}/claim`: only when progress has reached the goal and it isn't claimed yet. Records a `quest` ledger event with the quest's XP.

**Games**

- `GET /world/daily`: today's five Find it targets for the caller's scope, chosen **deterministically** from that scope's real items (seed = scope id + UTC date), only items with a name and a place.
- `POST /world/daily/score`: `{ seconds }`. Reject under 2 or over 3600. Keep the best per day. Also records a `game` event.
- `GET /world/daily/leaderboard`: today's top 20 in the caller's scope, with each person's first name or initials only. **Never return emails.**
- Count it and Where is it? are built on the client from `/world/spaces` data; they report results through `POST /world/events`.

**Sharing**

- `POST /world/shares`, `PATCH /world/shares/{id}` (toggles and revoke), `GET /world/shares?space=`: editors only.
- `GET /public/world/s/{token}`: **no auth.** The shared space's layout and item names. Counts, locations or photo URLs only when that share's toggle is on. Photo URLs must be short-lived signed URLs. Revoked or unknown token: 404. Rate-limit if the app already has a limiter.
- `POST /world/showcase/{share_id}`: submit for review. `GET /public/world/showcase`: approved entries only, same field rules. `PATCH /admin/world/showcase/{share_id}`: approve or reject, only for the app's existing admin check. **If no admin mechanism exists, stop and report**; don't invent one with a hardcoded email.

Adding items and moving items from World **reuse the existing item create and update paths**. Don't add new ones.

## Rules

- **No changes** to existing tables, columns, policies, endpoints, auth, the web app or the mobile app.
- **Privacy:** public endpoints never return emails, user ids, organization names, or anything the share toggles don't allow.
- **No em or en dashes** in code comments, API messages or commit messages.
- **Credentials:** never create, print, log or ask for passwords, tokens, keys or secrets. If something is missing, stop and tell me exactly what.

## Migrate and deploy

1. Branch `feat/findez-world-backend` from the branch production deploys from.
2. **Migration:** apply it the way this repo already applies Supabase migrations. If there's no method you can run, don't apply it: put the full SQL in your report so I can run it in the Supabase SQL editor, and stop before deploying the API.
3. Deploy the API the way it already deploys. If production deploys from `main`, merge normally (no force push) and push. Don't change any hosting settings.
4. Tests:
   - deterministic daily targets;
   - best-score upsert;
   - XP ledger: the same scan or add never pays twice;
   - daily caps;
   - level and `best_level` math against the thresholds;
   - streak across UTC days;
   - quest claim only once and only when complete;
   - locked room style rejected;
   - share toggles hiding fields;
   - revoked token 404;
   - RLS blocking a non-member.

## After deploying

- Call each endpoint against production as a test user and confirm the shapes.
- Post a `scan` event twice for the same item and confirm the second gives 0 XP.
- Confirm `GET /public/world/s/{token}` hides counts, locations and photos when the toggles are off.
- Confirm existing item, space and auth endpoints behave exactly as before.

## Report

- the Step 1 data-model findings;
- the migration file and whether it was applied (or the SQL to run);
- each endpoint with an example response;
- where the game constants live;
- branch, commit and merge hashes, and the deploy result;
- `git diff --name-only` confirming no web, mobile or existing-endpoint files changed.
