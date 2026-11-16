# World storage overview and Space-scoped Find it

The room overview renders existing bins and World storage areas with names and
record counts. Unassigned records appear in an Unplaced items tray, rather than
hundreds of floor objects. Contents have name search, category filters when
applicable, and pages of 12 records. Opening a page reveals those items at their
saved coordinates; scanning focuses one item at a larger readable size. Public
share projections and sample scenes retain their original renderer/privacy rules.

Grouping is read-only: an existing bin takes precedence over an existing area,
and an unknown assignment falls back to Unplaced. Categories do not create
physical storage. No canonical item, Space, bin, location or layout positions are
changed by browsing. Storage badges do not affect physical drag/surface bounds.
Build continues to edit only explicit visual changes, with the existing placement
confirmation when a storage assignment changes.

Find it requests the current Space UUID for both daily targets and leaderboard;
score submissions retain that UUID. Switching Spaces/samples is disabled during a
round. The tray remains usable to select targets. Sample rooms cannot start this
game. Clients also reject targets outside the selected Space. Count it and Where
is it now use the selected Space on both mobile and web; their question builder
accepts one room and rejects explicitly foreign item Space IDs. All place choices
come from that room. Switching rooms clears quiz, daily, leaderboard and result
state. The game picker and quiz progress identify the current room. Find it also
rejects a response with a different scope before requesting a leaderboard.

Backend migration 089 replaces only findez_world_daily. It authorizes Space
access using the existing role function, chooses deterministic targets from the
same first 400 records as World, and invalidates a round if a target leaves the
Space. Existing organization/personal scope rounds remain compatible for older
clients; their histories are not reset. Score keys and leaderboard queries already
support independent UUID scopes, so no new table or API route is required.

Validation: 21 tests in five World suites, TypeScript, changed TS/TSX lint and
production build pass. Renderer lint retains seven pre-existing warnings and no
errors. Disposable SQL tests cover legacy behavior, Space isolation, viewer and
outsider permissions, independent/replayed scores, the 400-record boundary and
stale targets. Live in-process API checks passed for all three selected-account
Spaces. Production migration verified all 2,294 items, 25 Spaces, 64 users,
memberships, World metadata, other functions, policies and daily-function ACLs
unchanged. Candidate and live web checks cover 14 routes/downloads and 39 chunks.

Safari acceptance verified Web Auto Extract QA's clean overview, all 380 records
in the tray, contents search and a real item scan, plus the selected-Space Find it
instructions, round start, disabled Space switches and usable tray during a round.
The scan awarded normal World XP; no inventory writes or score submissions were
made. The user switched to another Safari tab before the final preview-size
refinement; the refinement has build/type/test verification but no subsequent
browser screenshot. Physical iPhone/rotation acceptance is not claimed here.

Release details and rollback are recorded in storage-release.json. No Git push:
standing user instruction prohibits Vercel previews. The native WebView loads this
same web experience; this change contains no native source or new binary.
