# FindEZ World: product spec

FindEZ World is a game mode inside FindEZ. Your real spaces become small isometric rooms drawn in a detailed pixel art style. Your bins, drawers and containers become furniture, and your items sit inside them. You scan things the way FIND sees them, play three short games with your own inventory, decorate your space, and level up.

**The one rule behind the whole game: the more of your real stuff you add and organize, the more your world grows and the more you unlock.** Most XP comes from real inventory work (adding items, giving them a spot), not from grinding games.

The prototype (`prototype/findez-world.html`) is the look, feel, copy and game rules. It uses made-up spaces and saves progress in the browser. The real version uses each person's inventory and saves progress to their account.

## Who sees it, and when

- **Entry:** a "World" button at the top of the web app and the mobile app.
- **Before the first space is saved:** World opens the five sample rooms (Robotics lab, Garage, Kitchen, Desk, Workshop) with a strip: "Save your first space to see your own stuff here."
- **The unlock moment:** right after someone saves their first space with at least one item, show a card: "Your space is ready to explore" with "Open World".
- **First open:** Bolt's guided tour starts by itself (see Tour). It can be replayed from the "?" button.
- **After that:** World opens on their real spaces. The sample rooms stay reachable as "Sample spaces".

## The look

Match the prototype exactly. Key parts of the renderer:

- **Camera:** fixed isometric angle, orthographic (2:1 dimetric, 30 degree elevation, 45 degree azimuth). No rotation. Drag pans inside the room, scroll or pinch zooms. Panning is clamped to the room.
- **Pixel buffer:** the scene renders into a low resolution target (about 820 art pixels across the room), then a post shader enlarges it to the real screen size with nearest sampling, so every art pixel is a hard square. The canvas size is snapped to whole CSS pixels so Safari never smooths it.
- **Shading:** three step toon light (Hemisphere plus one sun with hard shadows).
- **Outlines (post shader):** dark ink silhouette outlines from depth, about 2 CSS pixels wide; light highlight on edges where a top face meets a side face, dark line on the side face below it; dark line on vertical creases.
- **Rooms:** floating diorama on a dark slab, two walls with caps and skirting, a window with sky and trees outside, sunlight patches on the floor, tube lights, shelves full of bins and boxes, pegboards, plants with vines. Static set dressing is merged into a few meshes per room for speed.
- **Textures:** bevelled floor tiles, wood planks, checker, concrete, terrazzo; block, panel, stripe, dot, star, gingham, cloud, heart and wood wallpapers.
- **UI:** monochrome, IBM Plex Mono for UI labels, Instrument Serif for headings, Inter for body. Solid 2px ink borders and hard offset shadows on panels, buttons and tiles, no soft blurred shadows. Amber only for "Running low", wrong answers and locked level labels. No em or en dashes in any copy. No glowing dots or badges next to words. No progress bars.

## The world

- **One room per space** the person can read: their own and their team's (organization) spaces.
- **Furniture comes from the place fields.** Each container becomes a shelf or drawer unit, each bin a bin on it, and items with no bin sit on a workbench or the floor. Laid out automatically the first time.
- **Items become models.** Common things map to built-in models by name or category keywords (the prototype's `KW` list: screws, bolts, nuts, washers and nails to a screw bin; gears; batteries; servos and motors; wires and cables; drills; wrenches and hex keys; tape; laptops; plants; books; mugs; pens; headphones; clamps; spools and filament; fruit; paint; toolboxes). Items added from World sit in a coloured tote with the model on top. Anything unmatched is a labelled box with the item's photo as a sticker (label only if the photo can't load).
- **Scan:** tapping an item runs the FIND scan (brackets, depth colours, name, count) and shows the real name, quantity, place (space · container · bin · location) and "Running low" in amber when the app already has that logic.

## Bolt, the guide

Bolt is the rover robot (chunky wheels, camera head with eyes, antenna). He is the game's personality.

- Shows as a small sprite with a speech bubble above the bottom bar, for about 5 seconds.
- Speaks on: tour steps, first scan of every third new thing, adding an item, quest done, level up, locked piece or style tapped, switching room style, answers in the games, and once per room per person ("The garage has 9 things in it. Add something you keep here and watch it fill up.").
- Tapping Bolt in the lab scans him: "That's me, Bolt! Count: one. Cuteness: off the charts."
- Copy lives in the prototype (`boltSay` calls). Keep the voice: short, warm, a little cheeky, never guilt-tripping.

## Guided tour

Eight steps, spotlighting the real control each time, with "Skip tour" and "Next". No step numbers.

1. Hi, I'm Bolt (welcome)
2. Tap to scan (waits for a real scan, or "Skip this")
3. Add your stuff (spotlights "+ Add item")
4. Level up (spotlights the level button)
5. Quests (spotlights Quests)
6. Play (spotlights Find it)
7. Build (spotlights Build)
8. You're all set

Finishing or skipping the tour marks it done for the person and gives 20 XP once. The "?" button replays it.

## XP, levels and seasons

**XP**

| Action | XP | Rule |
|---|---|---|
| Scan a thing for the first time | 10 | once per item, ever |
| Add an item | 25 | once per item id |
| Give it a spot (location filled) | 10 | once per item id |
| Finish any game | 30 | |
| Right answer in Count it or Where is it? | 10 each | |
| Place a piece in Build | 5 | |
| Finish the tour | 20 | once |
| Quests | 50 to 100 | collected by tapping "Collect" |

Daily caps so nobody farms: scans 200 XP, games 300 XP, Build 50 XP, adds 600 XP. Deleting an item never removes XP.

**Levels: 10 per season.** Thresholds: 0, 100, 250, 450, 700, 1000, 1400, 1900, 2500, 3200 season XP. The top bar shows "Level 4 · 250 XP to go · 4 day streak".

**Seasons** line up with the FTC calendar. Season XP resets each season, with a new set of quests and a new decor set. Unlocks you've earned are kept forever. A **lifetime rank** never resets: one rank per 500 lifetime XP, shown on the level card.

**Streak:** consecutive UTC days with at least one XP event.

**Unlocks**

| Level | Build pieces | Room styles |
|---|---|---|
| 1 | furniture, storage, robotics basics, cute basics | Lab grey, Garage, Vanilla, Rosewood, Sage, Strawberry milk, Matcha latte |
| 2 | plant, lamp, rug, big plant, teddy bear, heart rug | Lavender, Peach fizz |
| 3 | robot, 3D printer, toolbox, wire spool, sleepy cat | Cotton sky, Lemonade |
| 4 | robot arm cart, fridge, counter, pegboard, cloud lamp | Mint choc, Bubblegum |
| 5 | bike, tires, ladder, sawhorse | Night owl, Cabin |
| 6 | | Cherry blossom |
| 7 to 10 | room for future season sets | |

Locked tiles stay visible, faded, with "Level N" in amber. Tapping one makes Bolt explain how to get there.

Level up: a card "Level N", the list of new unlocks, a "Try them in Build" button, falling pixel confetti (none with reduced motion) and a Bolt line.

## Quests

Starter season quests (the prototype's `QUESTS`): scan 5 different things (50), add your first item (50), give 3 new items a spot (60), finish any game (50), find all five in under 20 seconds (80), get 4 right in Count it (60), get 4 right in Where is it? (60), add 5 items (100), place 3 pieces in Build (50), scan 15 different things (100).

Each row shows "2 of 5", "Not yet", a "Collect N XP" button, or "Done". The Quests button reads "Quests · 2 ready" when some are ready to collect.

## Adding items from World

"+ Add item" opens a card: What is it? · How many · Which space (chips) · Where in it. Saving creates a **real item** through the existing item create path (name, quantity, space, and "Where in it" goes to the location field), then the item drops into its room with a pop, FIND scans it, Bolt welcomes it, and XP is awarded (25, plus 10 with a spot).

## Games

All three use the person's real items. Pick from a "Pick a game" card that states each game's rules.

- **Find it:** five things to find across your rooms, as fast as possible. A wrong tap adds 2 seconds and shakes the target pill. Stars: under 15s three, under 30s two, otherwise one. "Copy result" line to share. Daily version: same five for the whole team each UTC day, team leaderboard (first names or initials only), one scored run per day.
- **Count it:** five rounds. The camera flies to an item with quantity over 1 and scans it with the count hidden. Pick the right quantity from three options. 10 XP per right answer.
- **Where is it?:** five rounds. Pick the right place for an item from three real places. After answering, the camera flies there and scans it.

Right answers fill dark, wrong answers get an amber border. Results card: "4 of 5 right", "Play again", "Other games".

## Build and room styles

Everything from the prototype's Build: drag to move, turn in 45 degree steps, copy, remove with Undo, Undo and Redo, cursor back with Esc or tapping empty floor, small things sit on tables and move with them, sounds, keyboard shortcuts. Categories: Cute, Furniture, Storage, Robotics, Tools, Home, Garage.

**Room style** (the Room button) picks one of 16 styles. Each sets the floor texture, wallpaper, wall cap and trim. The layout stores the style index in `floor` (0 to 15). Styles: Lab grey, Garage, Vanilla, Rosewood, Sage, Strawberry milk, Matcha latte, Lavender, Peach fizz, Cotton sky, Lemonade, Mint choc, Bubblegum, Night owl, Cabin, Cherry blossom.

**Moving a real item** into a different bin or container asks first ("Move M3 screws to Bin 4?" Move / Cancel) and offers Undo. Furniture and decor moves only change the layout.

## Sharing

- **Team play:** organization spaces are shared with members: same room, same layout, team leaderboard. XP is per person.
- **Share by link:** per space, an editor can create a view-only link. Counts, locations and photos are off by default. Links can be revoked.
- **Showcase:** editors can submit a shared space; it appears publicly only after an admin approves it.

## Not in this version

- No chat, comments, friend requests, follower counts or public profiles. Many FTC players are under 18.
- Leaderboards show first names or initials only, and only inside your own team.
- No live presence.

## Platforms

- **Web:** `/world` in the signed-in app, plus public `/world/s/[token]` and `/world/showcase`.
- **Mobile:** the same page inside the app, full screen from a "World" button, portrait and landscape on that screen only. In phone landscape the Build panel sits on the right.
