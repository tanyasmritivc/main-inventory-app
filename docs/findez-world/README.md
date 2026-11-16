> Current decisions and delivery status are in IMPLEMENTATION.md. Showcase is deferred; the original supplied prompts below are historical where they conflict.

# FindEZ World handoff

FindEZ World is the game mode: your real spaces as an isometric pixel art world, with Bolt the rover as your guide, XP and levels, quests, three games, room styles and cute decor. The core rule: the more real stuff you add and organize, the more your world grows and unlocks.

Unzip into the repo at `docs/findez-world/`, then run the three Codex prompts in order. Each one waits for the previous one to be live.

1. `CODEX_WORLD_1_BACKEND.md`: Supabase tables and FastAPI endpoints for layouts, XP, levels, seasons, quests, games and sharing. If Codex can't apply the migration, it gives you the SQL to run in the Supabase SQL editor.
2. `CODEX_WORLD_2_WEB.md`: the World page on findez.ai, wired to the backend, plus public share links and the Showcase.
3. `CODEX_WORLD_3_MOBILE_TESTFLIGHT.md`: the World button and full-screen World in the iOS app, portrait and landscape, uploaded to TestFlight.

Also in this folder:

- `SPEC.md`: the full product spec and every game rule (XP values, daily caps, levels, unlocks, quests, games, room styles).
- `prototype/findez-world.html`: the playable prototype every prompt ports from. Open it in a browser. It saves to the browser for now.
- `screens/`: desktop, phone portrait and phone landscape targets.
