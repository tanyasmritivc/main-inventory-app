# Codex prompt 2 of 3: FindEZ World on the web app

Run this after prompt 1 is live. The folder should already be in the repo at `docs/findez-world/`. Paste everything below the line into Codex from the repo root.

---

WEB (NEXT.JS) ONLY. Build **FindEZ World** into the web app by porting the prototype and connecting it to the `/world` backend endpoints from prompt 1. Ship it straight to production.

## Read first

- `docs/findez-world/prototype/findez-world.html`: the finished prototype. **Port from it.** It contains:
  - the pixel renderer: orthographic isometric camera, low-res render targets, the post shader (nearest upscale snapped to whole CSS pixels, depth silhouettes, bevel highlights and crease lines), three step toon materials, hard shadows;
  - every model maker (`mk` and the set dressing functions), the room builder and `bake()` that merges static decor;
  - textures: floors, wallpapers, the window view;
  - the FIND scan;
  - the game layer: XP, levels, quests, unlocks, Bolt, the tour, "+ Add item", Find it, Count it, Where is it?;
  - Build: drag, turn, copy, remove, undo and redo, stacking, riders, cursor back, room styles, cute pieces, thumbnails and sounds;
  - phone portrait and landscape layouts.
- `docs/findez-world/SPEC.md`: what changes for real inventory, and every game rule.
- `docs/findez-world/screens/`: desktop, phone portrait and phone landscape targets.
- The backend report from prompt 1: the real endpoint shapes. If those endpoints aren't live in production yet, **stop and tell me**.

## What to build

1. **`/world`** inside the signed-in app.
   - Loads `GET /world/spaces` and `GET /world/me`. One room per space with the prototype's room shell and set dressing.
   - **Auto layout** on first open, saved with `PUT /world/layouts/{space}`: containers become shelf or drawer units along the walls, bins become bins on them, items with no bin go on a workbench or the floor. Stable keys (`container:<name>`, `bin:<name>`, `item:<id>`) so saved positions survive inventory changes. New items get placed automatically; deleted ones disappear.
   - **Item models:** the prototype's `KW` keyword map, else a labelled box with the item photo as a sticker (label only if the photo can't load). Never block the page on images.
   - **Scan card:** real name, quantity, place line (space · container · bin · location, skipping empty fields) and "Running low" in amber only when the backend says so. Report each scan with `POST /world/events { kind: "scan", ref: item.id }`.
   - **Before the first space exists:** the five sample rooms with the strip "Save your first space to see your own stuff here." After, keep them under a "Sample spaces" chip.
2. **Game layer, wired to the backend.** Replace the prototype's localStorage game state (`GS`, `saveGS`, `addXP`, `bump`) with `GET /world/me`, `POST /world/events` and `POST /world/quests/{id}/claim`. The **server decides XP**: show `gained` from the response in the "+N XP" float, use `leveled_up` and `new_unlocks` for the level card and confetti, and `quests_completed` for Bolt's "Quest done" line. Keep:
   - the HUD row ("Level 4 · 250 XP to go · 4 day streak", "Quests · 2 ready", "+ Add item", "?");
   - the level card with lifetime rank and how to earn XP;
   - the Quests card;
   - locked pieces and room styles with "Level N";
   - Bolt and all his lines;
   - the tour (mark done with a `tour` event).
3. **"+ Add item"** creates a real item through the **existing** item create path the web app already uses (name, quantity, space, and "Where in it" into the location field). Then post `{ kind: "add", ref: <new item id> }`, drop the item into its room with the pop, scan it, and play Bolt's welcome line.
4. **Games**
   - **Find it (daily):** `GET /world/daily`, post the time to `POST /world/daily/score`, show `GET /world/daily/leaderboard`. Keep the rules card, target pill, timer, +2 seconds and shake on a wrong tap, stars, result card and "Copy result". If someone already played today, show their time and the leaderboard instead of restarting.
   - **Count it** and **Where is it?** exactly as the prototype, built from the person's items; report `{ kind: "game", ref: <uuid>, value: { game, right } }` when a round ends.
5. **Build** works exactly like the prototype, saving the space layout (debounced) through `PUT /world/layouts/{space}`, including the room style index in `floor`. Each placed piece posts a `build` event. Viewers who can't edit the space get Explore only.
   - **Real item moves:** dragging an item onto a different bin or container shows a confirm chip ("Move M3 screws to Bin 4?" Move / Cancel). On Move, update the item through the **existing** item update path, then a toast with Undo that moves it back. Furniture and decoration moves only change the layout.
6. **Share and Showcase:** in Build, "Name & share" becomes "Share":
   - create or revoke a view-only link;
   - set the three toggles (counts, locations, photos; all off by default);
   - copy the link;
   - "Submit to Showcase".

   Two public pages, no sign-in:
   - **`/world/s/[token]`:** read-only world from `GET /public/world/s/{token}`. Explore and scan only, no XP, with a "Make your own on FindEZ" button to sign up.
   - **`/world/showcase`:** public grid of approved spaces from `GET /public/world/showcase`. Opening one shows it read-only.
7. **Unlock moment:** the first time a user ends up with a space that has at least one item, show "Your space is ready to explore" with "Open World". Once per user (local storage is fine).
8. **Entry point:** a "World" item in the signed-in app's top navigation. No badge, no dot.
9. **Embedded mode for the mobile app** (`/world?embed=1`):
   - hides the web app's header and nav;
   - if there's no session, waits for one from the app: listen for `window.postMessage` messages shaped `{ type: "fz-session", access_token, refresh_token }`, accept them only when `window.FindEZApp` exists and the message comes from the same window, then call the existing Supabase client's `setSession`;
   - when ready, calls `window.FindEZApp?.postMessage("ready")`;
   - **never** reads tokens from the URL.

## Rules

- **Port, don't redesign.** Same look, motion, copy, rules and controls as the prototype. Convert it into React components and modules; keep the three.js scene code imperative inside one component with proper cleanup.
- **Keep the renderer details** that make it crisp:
  - fixed camera with no rotation;
  - render targets at the prototype's resolution (`sizeAll`);
  - the canvas backing size equal to its CSS size times `devicePixelRatio`, with the CSS size in whole pixels;
  - the post shader as written;
  - nearest filtering on render targets;
  - test on Safari with a retina screen.
- **Dependency:** add `three@0.160.0` only (the prototype loads it and its addons `OrbitControls` and `BufferGeometryUtils` from a CDN; bundle them instead). No other new packages. No CDN scripts.
- **Fonts:** Inter, IBM Plex Mono and Instrument Serif through `next/font/google`, the way the site already loads fonts.
- **Performance:**
  - render only when something changes (the prototype's `dirty` flag);
  - shadow map only on the color pass;
  - keep `bake()` merging static decor;
  - dispose renderers, render targets, geometries, materials and textures on unmount;
  - stop the loop when the tab is hidden.
- **Accessibility:** keep the prototype's labels, focus styles, keyboard shortcuts and `prefers-reduced-motion` handling (no confetti, no pops, instant camera).
- **Copy:** no em or en dashes anywhere, including code comments and commit messages. No glowing dots or badges next to words. No progress bars.
- **Don't touch:**
  - the FastAPI backend;
  - Supabase (tables, migrations, policies);
  - the mobile app;
  - other pages, auth flows, the marketing site.

  Use the existing API client, auth and Supabase client patterns.
- **Don't use Vercel or Render.** findez.ai is self-hosted. Don't create, link or change any Vercel or Render project or setting.
- **Credentials:** never create, print, log or ask for passwords, tokens, keys or secrets. If something is missing, stop and tell me exactly what.

## Deploy straight to production

1. Branch `feat/findez-world-web` from the branch production deploys from.
2. Build in place. Run only what the deploy needs (install, lint, build); if the build fails, fix it. Never deploy a broken build.
3. Deploy the way this repo already deploys the self-hosted web app. If production deploys from `main`, merge normally (no force push) and push. If you can't find a deploy method you can run, stop after pushing and tell me the exact step.

## After deploying (on the live site)

1. **New user:** sign in as a test user with no spaces. World shows the sample rooms and the strip, and Bolt's tour starts by itself. Finish it and check +20 XP once.
2. **Scan:** scan an item and check +10 XP. Scan it again and check 0 XP.
3. **Add an item:** use "+ Add item" with a spot. The item appears in the normal app with that location, drops into the room, and gives +35 XP.
4. **Quests and levels:** complete and collect a quest, and reach level 2. The level card and confetti show, Lavender and Peach fizz unlock in Room, and locked tiles show "Level N".
5. **Find it:** play today's round, try a wrong tap, check stars, the leaderboard and that replay is blocked for the day.
6. **Other games:** play Count it and Where is it? and check XP.
7. **Build:**
   - drag, turn, copy, remove, undo;
   - change the room style, reload, and check the layout and style persisted;
   - move an item into another bin, confirm, check the item's place changed in the normal app, then Undo.
8. **Share:** create a link with all toggles off, open it signed out, and confirm no counts, locations or photos appear. Revoke it and confirm it 404s.
9. **Embedded mode:** `/world?embed=1` hides the app chrome.
10. **Visual check:** compare with `screens/` on desktop (1440x900), phone portrait (390x844) and phone landscape (844x390), including Safari on a retina Mac. The pixels must be crisp, not smooth or blurry.
11. **Nothing else broke:** no console errors, and every other page works as before. If anything outside World broke, roll back with the repo's existing method and tell me.

## Report

- the live URLs (`/world`, a share link, `/world/showcase`);
- branch, commit and merge hashes, and the deploy method;
- `git diff --name-only main...feat/findez-world-web`, confirming no backend, Supabase or mobile files changed;
- the keyword-to-model mapping you used;
- screenshots:
  - desktop, phone portrait and phone landscape;
  - the tour;
  - the scan card on a real item;
  - Quests;
  - a level-up card;
  - Room styles;
  - a signed-out share link;
- anything from the prototype you couldn't match.
