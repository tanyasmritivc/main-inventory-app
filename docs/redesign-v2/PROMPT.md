# FindEZ iPhone app: full redesign to match the prototype (v2)

Unzip this folder into the repo at `docs/redesign-v2/`. Then paste everything below the line into Codex from the repo root.

---

You are redesigning the whole FindEZ Flutter iPhone app (bundle `com.findez.app`) to match the prototype in `docs/redesign-v2/`. This is a redesign, not a rebuild of features. Every feature that exists today must still exist afterwards. Work through this prompt in order. Read every file it points to before you write code.

## 0. Hard rules (read first, they override everything else)

1. **The Home page is already redesigned and finished. Do not change it.** That means the Home screen itself and its states: the populated Home, the empty-org Home, the load error card, the What's new banner on Home, its tiles, Suggested rows, chat list and links. Do not edit its files, layout, copy, spacing or behaviour, and do not "align" it with anything in this kit. If you build shared widgets (floating chrome, edge blur, tab pill, sheets, 3D object widget), make sure Home still looks and behaves exactly as it does now; if a shared change would alter Home, keep Home on its current implementation instead. Screens that only open from Home (Organizations, Notifications, Add stuff, Chat, Chat history, Inventory overview, My inventory and so on) are NOT Home and must be redesigned. Screenshots 13, 15, 16 and 17 are for reference only.
2. **Do not remove any feature.** Do not remove, disable, hide or "simplify away" any existing screen, action, field, menu item, state, permission flow, deep link, share target, notification route or setting, even if the prototype does not show it. `docs/redesign-v2/reference/build281-current-features.txt` lists what the app does today (sections 01 to 24). If a feature has no home in the prototype, keep it and give it the closest sensible place in the new design (see `docs/feature-map.md`). If you are unsure, keep it where it is and restyle it.
3. **Mobile only.** Do not change the FastAPI backend, Supabase schema, RLS, edge functions or the Next.js web app. If something in this redesign would need a backend change, do not make it. Write it down in the final report under "Needs backend" and build the mobile side so it works without it.
4. **Preserve existing Spaces.** Apply the redesign to their mobile presentation. Keep saved Space IDs, empty Spaces, sharing permissions and older items identified by location name.
5. **Secrets.** Never create, print, log, commit or ask for passwords, tokens, API keys, certificates or secrets. If something is missing, stop and tell me exactly what.
6. **Typography: keep the app's existing typography.** Use the text styles, font families, sizes and weights already defined in the app's theme. Do not copy the prototype's font sizes or weights. The prototype only shows hierarchy (what is a headline, a title, a body line, a caption). Map each prototype role to the nearest existing text style. Do not add a font.
7. **Colours: keep the current scheme** (amber for attention, indigo blue as the accent, ink and greys for everything else). Exact tokens are in `docs/design-tokens.md`. Do not invent new colours.
8. **Logo stays exactly as it is.**
9. **Onboarding: keep the existing onboarding screens and their existing design.** Do not use the prototype's onboarding screens. Add the extra questions from the prototype to the existing flow, built with the existing onboarding components and layout. Details in section 4.
10. **Any pop-up, sheet, alert, menu, picker or confirmation that this prompt and the prototype do not describe in detail must be Apple native** (see section 6).
11. **No new packages** unless one is truly required. If you think one is, stop and tell me which and why before adding it.
12. **Copy rules:** no em dashes or en dashes anywhere in user-facing text. Use commas, full stops or "to". Plain, friendly, short sentences.
13. **Build and ship:** work on the current branch. Do not merge into main. When everything in section 9 passes, bump the build number to the next one and upload to TestFlight.

## 1. What is in this folder

| Path | What it is |
|---|---|
| `prototype/index.html` | The working prototype. Serve the `prototype/` folder over http (for example `python3 -m http.server` inside it) and open it in a browser. Every button works. The panel beside the phone has an index that jumps to any screen, a light/dark switch and a "Show iOS native parts" switch that outlines which parts are native. |
| `prototype/src/*.js`, `prototype/src/css.css` | The prototype's source. This is the ground truth for behaviour, states, copy and flow. When this prompt and a screenshot disagree, the prototype source wins, except for typography and onboarding (rules 6 and 9) and Home (rule 1). |
| `screens/light/*.png`, `screens/dark/*.png` | 59 screens in each mode, numbered in the same order as the prototype's index. |
| `assets3d/loops/*.webp` | Animated, transparent, seamless 3D loops for every 3D object, light and dark. |
| `assets3d/stills/*.png` | One still frame of each loop, for Reduce Motion. |
| `reference/build281-current-features.txt` | What the app does today. Nothing in it may be lost. |
| `docs/feature-map.md` | Where every current feature lives in the new design. |
| `docs/screens.md` | Screen by screen spec. |
| `docs/adaptive.md` | How the whole app adapts to the user. |
| `docs/design-tokens.md` | Colours, radii, spacing, blur, motion. |
| `assets3d/README.md` | Which 3D file goes where. |

## 2. Before you change code

1. Read every file listed above and click through the whole prototype in light and dark.
2. Map the current Flutter code: routes and screens, the theme and text styles, the onboarding flow and where answers are stored, the chat, capture, import, spaces, item detail, labels, orders, documents, sharing, people, projects, notifications, settings and World modules, and which packages are already installed.
3. Write `docs/redesign-v2/IMPLEMENTATION_NOTES.md` with:
   - a table of every bullet in `build281-current-features.txt` (sections 01 to 24), its current file(s), and its new location per `docs/feature-map.md`;
   - any feature you found in code that the inventory does not list, and where it goes;
   - anything that conflicts with the hard rules.
4. If anything conflicts with section 0, stop and tell me. Otherwise continue straight on to building.

## 3. The design system to build once and reuse everywhere

Build these as shared widgets first, then use them on every screen. Do not restyle screens one by one with copies of the same code.

1. **Floating chrome, no fixed header or footer.** No screen has an app bar or a solid bottom bar. Controls float over the content:
   - top-left: back button (Home keeps its own top bar, rule 1);
   - top-right: round buttons (bell, …, compose, org avatar) and pills;
   - bottom: the floating Ask / + / Spaces tab pill on the three root screens, or a floating composer or action button inside flows.
   - Each floating control is a 44 pt circle or pill with a frosted blur background, a hairline border and a soft shadow.
2. **Edge blur on scroll.** The content scrolls under the floating controls. A soft blur strip with a fading mask appears at the top edge only once content is under it, and at the bottom edge only while there is more content below. Nothing is blurred when the content is at rest at the top. A compact title fades in near the top when the large title has scrolled away, (Home is unchanged, rule 1.) Respect safe areas.
3. **Sheets.** Page sheets that stack (the screen behind scales down slightly), with a grabber, swipe down to close, and a "discard changes?" native alert when closing with unsaved edits.
4. **Rows and groups.** Rounded grouped cards for lists that belong together, and plain rows on the background for chat-like lists. Exact radii and spacing are in `docs/design-tokens.md`.
5. **Chips.** Amber for running low and due soon, red for out of stock, overdue and errors, blue for FindEZ, progress and "checked out to someone", green for done and saved.
6. **3D object widget** (`FindezObject3D(kind, kit)`): plays the right loop from `assets3d/loops` for the current brightness, shows the still from `assets3d/stills` when Reduce Motion is on, and keeps memory low. Only the visible ones animate, and they pause when off screen or when the app is in the background. The bin's `kit` comes from the adaptive engine (section 5).
7. **Motion:** push and pop slide like iOS; the root tabs cross-fade; sheets spring up; list items fade up slightly on first appear; buttons scale to 0.96 on press with a light haptic. With Reduce Motion, replace movement with fades.
8. **Every tappable thing does something.** No decorative buttons or cards. If a card looks tappable it must open something. Before shipping, walk every screen and tap every control (section 9).

## 4. Onboarding: keep the current one, add the prototype's questions

Keep the existing launch, sign-in, introduction and onboarding screens, their layout, components, progress indicator, Back and Skip behaviour, "Already have an account? Sign in", the conversational setup continuation, saved world-setup draft handling and offline answer retention, exactly as they work now.

Add these questions to the existing flow, built with the same question component and design as the existing questions:

1. **"What do you keep track of most?"** Ask it right after "What are you organizing?". One choice. Options (title and subtitle):
   - Products I sell (Stock, packaging, supplies)
   - Warehouse or stockroom (Shelves, bins, pallets)
   - Parts, tools and equipment (Workshop, machine shop, garage)
   - Engineering hardware (R&D, prototypes, labs)
   - Robotics team (Parts bins and builds)
   - Lab or classroom (Shared kits and supplies)
   - Home and personal (Your own things)

   Pre-select the closest option from the answer to "What are you organizing?" (Home → Home and personal, Workshop or garage → Parts, tools and equipment, Robotics team → Robotics team, Lab or classroom → Lab or classroom, Business → no preselection). The user can change it.
2. **"Where is it tracked today?"** Ask it after "Who will use FindEZ?". One choice:
   - A spreadsheet (Excel, CSV or Sheets)
   - Shopify (Bring your products in)
   - Another app (Export a file from it)
   - Nowhere yet (Snap a shelf to start)

Keep every existing question and option exactly as it is, including "What are you organizing?", "Who will use FindEZ?", "What should FindEZ help with most?" (multi-select) and "How did you hear about FindEZ?".

Store the new answers alongside the existing onboarding answers, using the same mechanism. If the existing answers are sent to the backend in a free-form payload, include the new ones there too. If the backend has no place for them, keep them on the device with the other retained answers, and list this under "Needs backend". Do not add backend fields.

After onboarding, the user lands in the welcome conversation as today. That conversation and the rest of the app now use these answers (section 5).

## 5. The whole app adapts to the user

Build one `UserContext` provider and make every screen read from it. Do not scatter ad-hoc checks. The full rules are in `docs/adaptive.md`. In short:

- **Inputs:**
  - all onboarding answers;
  - the current organization (name, kind, role, number of members);
  - inventory signals: item and unit counts, categories, space names, running low, checked out, on order, recent activity, and the import source if known.
- **Outputs:**
  - which 3D bin contents to show;
  - the welcome conversation's wording and the order of its three option cards;
  - the composer's example and "Try saying" prompts (taken from the user's real items once they exist);
  - which heads-up messages FindEZ sends first;
  - default notification preferences for new users;
  - sharing and people prompts (only for teams);
  - empty-state wording and the nouns used in copy (products, parts, kits, things).
- **Bin per space:** a space without photos shows the bin contents that match what is mostly in it.
- **Fallback:** if nothing is known, use the neutral "mixed" set and neutral wording. Never show a wrong guess more confidently than a neutral default.
- **Copy only:** adaptation changes copy, order and visuals. It never changes or deletes the user's data.

## 6. Apple native vs FindEZ custom

**Stays Apple native** (use the platform's native look and behaviour; in Flutter, Cupertino widgets or platform plugins already in the project):
- launch screen;
- Sign in with Apple and Google;
- permission prompts (notifications, camera, microphone, photos);
- alerts and destructive confirmations, including type-the-name confirmations;
- action sheets;
- context menus and every … menu;
- share sheet, Files picker, Photos picker, camera capture where the system camera is used, print dialog, Mail compose, Safari view for outside links, Quick Look or the native viewer for PDFs;
- date and time pickers;
- keyboard;
- swipe back;
- pull to refresh;
- haptics;
- the Settings sheet's grouped list style, toggles and pickers.

**Any pop-up, sheet, alert, menu, picker or confirmation not described in detail in this prompt or in the prototype is Apple native.**

**FindEZ custom:**
- floating chrome with edge blur;
- the Ask / + / Spaces tab pill;
- chat and all its cards;
- the composer, with voice recording and send countdown;
- Add stuff;
- the camera and Auto extract screens;
- Spaces directory, Space and the item sheet;
- review;
- restock planner and check-out tracker;
- labels and the label designer;
- orders;
- documents;
- people;
- project kits;
- notifications list;
- World chrome;
- the 3D objects.

## 7. Screens: everything except Home

Home is done (rule 1). This redesign covers every other screen in the app, every sheet, menu and state behind them. Do not stop after Spaces or chat. Work through the list top to bottom and tick each one in `IMPLEMENTATION_NOTES.md`.

Build every screen below, in both light and dark, matching the screenshots in `screens/` and the behaviour in `prototype/src`. Every screen uses the shared system from section 3. Every state listed there (loading, empty, no matches, error with retry, view only, offline) must exist and look finished.

### Full screen list (same as docs/screens.md)

Screenshot numbers refer to `screens/light/NN-*.png` and `screens/dark/NN-*.png`. Behaviour comes from `prototype/src` (file in brackets). These rules apply to every screen:

- floating chrome with edge blur on scroll;
- every control does something;
- every state looks finished;
- typography comes from the existing app, not the prototype.

#### Launch and sign in (s_auth.js)

| # | Screen | What to build |
|---|---|---|
| 01 | Launch splash | Existing Focus splash. The mark can be the 3D avatar loop. Reduce Motion fades. |
| 02 | Welcome / introduction | **Keep the existing introduction design and copy.** Only make its buttons and spacing use the shared button styles. |
| 03 | Sign in | Floating back button. Apple, Google and email buttons. "Forgot password?" link. Native provider sheets. |
| 04 | Email sign in | Email and password fields, Sign in, Forgot password, validation and failure states. |
| 05 | Forgot / new password | Recovery email, then new password and confirm, with validation. |
| 06 | Create account | All existing fields, including optional work details and terms consent, with validation. |
| 07 | Verify email | Bubble 3D object. "I've verified, continue", Resend email, Change email address, Continue to sign in. |
| 08 | Reconnect to continue | Avatar 3D object, the saved account row, Retry, Sign out. |

#### First-time setup

| # | Screen | What to build |
|---|---|---|
| 09 | Onboarding questions | **Existing onboarding design.** The screenshot only shows the content of the new questions (see PROMPT section 4). |
| 10 | Save your setup | Existing account step. |
| 11 | You're all set | Existing screen. Its button opens the welcome conversation. |
| 12 | Welcome chat (new org) | **Chat screen, first visit.** FindEZ messages first: "Hey {name}, I'm FindEZ.", what it will keep track of, "Your inventory is empty right now. Let's fix that." Three big option cards with 3D objects, in adaptive order. Then "Just looking? Try sample stuff". Each card works: Snap opens the camera; Import opens the Files picker; Just tell me fills the composer. |
| 13 | Home (empty org) | **Already done. Do not change** (rule 1). |
| 14 | Resume a setup | Page sheet "Pick up where you left off": the saved items, then Add it to this account, Retry sync and Skip. |

#### Ask (s_home.js, s_chat.js)

| # | Screen | What to build |
|---|---|---|
| 15 | Home | **Already done. Do not change** (rule 1). |
| 16 | Home load error | **Already done. Do not change** (rule 1). |
| 17 | What's new | **Already done. Do not change** (rule 1). |
| 18 | Organizations | Card sheet. Orgs with initials, kind and role, and a tick on the current one. New organization (native alert with a name field). Review invitation. Profile and settings row. Switching resets both tabs to their roots and shows a toast. |
| 19 | Notifications | Large title. Mark all read and Clear in a native … menu. Rows with an unread dot that open their destination. Swipe or … to dismiss, with Undo toast. Empty state with the bubble. Link to Notification preferences. |
| 20 | Add stuff | Card sheet from the centre +: Snap a shelf, Just tell FindEZ ("Add 20 zip ties to Pit cart", adaptive), Import a sheet. |
| 21 | Chat | Floating back, FindEZ pill (avatar, name, chevron, opening a native menu with Chat history, New chat, Inventory overview, Connections), bell, compose. FindEZ bubbles (card) and your bubbles (ink); time separators. Cards: stock list with photos and amber chips, quick replies, change cards (Needs a tap, Confirm or Cancel, then receipt with Undo and Open item), question cards with "Write my own answer", "What it read", streamed text with Stop response, rating, copy, retry and feedback. Floating composer: +, text field "Say something…", camera, and a send button that shows voice when empty. Hold the voice button to record (timer, release to transcribe), then a countdown ring to send, with edit and cancel. Pending photos and context chips sit above the composer. |
| 22 | Draft card in chat | "Inventory draft" card: checkbox rows with names and counts, uncertain rows marked, destination row, Save items. Receipt after saving. |
| 23 | Add to chat | Page sheet: Auto Extract; Attach (Photo library, Take photo, Choose files); Inventory tools (Import inventory, Scan barcode); Add context (Spaces, Items, Projects, Documents and notes, Connections) with pickers (search, select up to 8, Done). |
| 24 | Connections | Searchable directory. Each connector opens its own page with setup steps, Open setup and Manage API keys. |
| 25 | Chat history | Large title, search field, thread rows with time, delete with native confirmation, New chat. Empty, no-match and retry states. |

#### Capture and import (s_capture.js)

| # | Screen | What to build |
|---|---|---|
| 26 | Camera | Full-screen dark camera. Floating close, flash (native menu Auto, On, Off) and tips buttons. The shutter, the photo library thumbnail and a hint pill. A barcode banner appears when a code is in view. |
| 27 | Camera access off | Camera 3D object, "Camera is off for FindEZ", Upload a photo, Open Settings. |
| 28 | Auto extract | The photo on top with numbered boxes (dashed amber for uncertain). Under it, the live steps with a progress bar and Stop. Then the results: rows with include toggles, count, Set count for uncounted, "Needs review" chips, a row edit sheet with evidence and manufacturer data, "Show N more", destination picker (existing writable spaces plus New space), and Save N items. Receipt screen with the adaptive bin, "Saved N items in {space}", Review, Retry failed and the QR offer (Skip, one or a batch, Share). |
| 29 | Scan that fails | "Couldn't finish scanning" with the photo kept and Retry. |
| 30 | Barcode scan | Viewfinder with a frame. Known code opens the item. Unknown code shows a native action sheet: Scan Product Label or Enter details manually. |
| 31, 32 | Opened label link | Loading "Opening label…, Checking you have access". Unavailable state with Try again and Close. |
| 33 | Import a sheet | "Save to a space": file card (name, size), Review columns, destination list with New space, Save N items. Receipt with the sheets 3D object and the "Your column names were kept" line. Error states for empty, unsupported and too large files, interrupted uploads and no writable space. |
| 34 | Parts list check | Tabs: Import items and Check readiness. Column mapping chips, preview rows with Skip, Create or Create separate, results (required, available, missing, possible matches), Copy shortages and Export CSV. |

#### Spaces (s_spaces.js)

| # | Screen | What to build |
|---|---|---|
| 35 | Spaces | Floating search and … (native menu: Print labels, Documents and notes, People, Account settings). Large "Spaces." title and an "{org} · N spaces" line. Orders card ("Supplier orders across spaces", N open). Space cards: 2x2 photo mosaic or adaptive bin, name, "N items · N units", chips (N running low, View only, Shared), and … (native menu: Open, Rename, Icon, Delete or Leave). Add another space. Pull to refresh. |
| 36 | Spaces (empty) | Bin, "No spaces yet", "A space is a shelf, bin, cart or room…", Snap a shelf, Import. |
| 37 | Space | Floating back, bell, + (native menu: Add item, Scan photo, Scan barcode) and … (native menu, full list in the feature map). Large space name and "N items · N units · updated today". Chips: N running low, N checked out, Orders. Segmented All items / Needs attention. Search field "Search or ask about {space}" with an Ask button; sort and filter button; category chips. Rows: icon per kind of part, clean display name, size or variant, quantity, status chip. Size families collapse into one expandable row. Empty, no-match and unavailable states. View-only hides editing. |
| 38 | Needs attention | Review captures and Low quantity lists, with "Add low items to restock plan". |
| 39 | Review a capture | Page sheet: photo, identification, category, location, confirm quantity, "Confirm and add to FindEZ", Dismiss capture (native confirm), discard-changes alert. |
| 40 | Item | Page sheet. **Top:** photo tile beside the name, space and size; big "On hand" count with − and +; "Alert me at or below N". **Quick actions:** Check out or Return, Reorder, Label, Ask. **Details:** only filled fields, plus "+ Add part number, brand or barcode". Then, when present: Manufacturer verified, From your import, and Price, expiry and reordering. **Lower sections:** Item QR code (Customize, Print / PDF, Share), Where to buy (Find stores opens Safari view), Notes, Photos and documents, Mark reviewed and Delete item (native confirm). Swipe down to close; unsaved changes alert. |
| 41 | Shared space (view only) | Same as Space without editing. The … menu holds Members, Checked Out, Activity and Leave space. |
| 42 | Share a space | View only or Can edit, then the invite link and code with Copy link, Share and Stop sharing (native confirm). |
| 43 | Invitation | Preview with inviter and access, Accept and join, Decline and Not now, plus every state in the feature map. |

#### Tools (s_more.js)

| # | Screen | What to build |
|---|---|---|
| 44 | Inventory overview | "Ask about {inventory}" field, suggestions, Needs a decision rows, recent captures (horizontal), Where things live. |
| 45 | My inventory | Cross-item search, space groups, low-stock and on-order summaries, Restock planner entry, and an options menu. |
| 46 | Restock planner | Segmented To buy, On order and Tracked stock. Rows with quantity steppers, Mark ordered, Record arrival (native alert with a number field), Remove and Stop tracking. Copy list. Empty state with the bin. |
| 47 | Check-out tracker | Loans with item, space, borrower, time and due date (amber when soon, red when overdue). Return with native confirm. "Nothing checked out" state. |
| 48 | Print labels | Items / Spaces switch, search, select all or clear, preview, Template, Print. |
| 49 | Label designer | Canvas with elements, plus a toolbar for undo, redo, zoom, rotate, size, fields, bold, text, line weight, move, centre, duplicate, lock and delete. Template library, Use for and Save. Every control from the feature map. |
| 50, 51 | Orders, Import an order | As in the feature map. Status chips: Partially received (amber), Received (green), Ordered (blue). |
| 52 | Documents and notes | Search and filter chips. Rows open the viewer, with a native … menu: Open, Rename, Summarize, Link to item, Remove link, Delete. Add document. |
| 53 | People and roles | Org, then workspace, then inventory; people with roles; invites; and every admin action with native confirms. |
| 54, 55 | Project kits, Project detail | Readiness ring and %, requirement rows, Refresh, Copy missing, Reserve available, Release (native confirm), Delete. |

#### Account (s_settings.js)

| # | Screen | What to build |
|---|---|---|
| 56 | Settings | Native grouped Settings sheet, with every row from the feature map. |
| 57 | Notification preferences | Native toggles, time zone, quiet hours pickers, pause, lock-screen details, test notification. |
| 58 | Your plan | Plan and included features. |
| 59 | World | Landscape. Keep its content; restyle only the close and retry chrome. |

#### States to check on every list screen

- loading;
- empty (with an adaptive 3D object and copy);
- no matches;
- error with Retry;
- offline;
- view only;
- very long names;
- one item vs many (plurals);
- a large number (thousands separators).


## 8. Check every page and tidy it

After building, go through every screen, sheet and state one by one:

1. **Wording:**
   - make every label, title, button and message short, clear and consistent;
   - remove repeated words and jargon;
   - fix plurals ("1 item", "2 items");
   - write numbers with thousands separators;
   - no em or en dashes;
   - use the same name for the same thing everywhere (for example "Space", "Restock plan", "Check out").
2. **Layout:**
   - nothing overlaps, clips or collides: titles vs floating buttons, chips vs text, the tab pill vs the last row, the keyboard vs the composer, the bottom blur vs the last button;
   - long organization, space and item names truncate cleanly with an ellipsis;
   - nothing jumps when data loads.
3. **Sizes and settings:**
   - check on iPhone SE (3rd gen) and iPhone 16 Pro Max, in light and dark;
   - check at the app's Small, Default, Large and Larger text settings and with the largest system Dynamic Type;
   - check with Reduce Motion and Reduce Transparency (frosted surfaces fall back to solid colours);
   - check with VoiceOver (every control has a label).
4. **Behaviour:**
   - every button, card and row does something;
   - every back, close and cancel goes where you'd expect;
   - no double navigation on fast taps;
   - no spinner that never ends;
   - errors are recoverable;
   - the app restores the right screen after backgrounding.
5. **Performance:** scrolling stays smooth with 3D objects on screen. Pause loops that are off screen and stop all of them in the background.

Fix what you find. Then do the pass again.

## 9. Done means

- [ ] Every bullet in `build281-current-features.txt` is reachable in the new design and works (tick it in `IMPLEMENTATION_NOTES.md` with its new location).
- [ ] Home is byte-for-byte unchanged in behaviour and looks exactly as before.
- [ ] Every screen in `docs/screens.md` except Home exists in light and dark and matches the screenshots, using the existing typography.
- [ ] No fixed headers or footers anywhere; edge blur appears only on scroll.
- [ ] Onboarding is the existing design plus the two new questions, and the answers are saved.
- [ ] The app visibly adapts: test as a robotics team on a spreadsheet, a product brand on Shopify, a home user with nothing tracked, and a team with existing inventory. Screenshot the welcome chat, an empty Space and Spaces for each.
- [ ] Section 8 passes on both devices and every text size.
- [ ] `flutter analyze` is clean and existing tests pass. Add widget tests for `UserContext`, the floating chrome and the onboarding additions.
- [ ] Build number bumped and uploaded to TestFlight from the current branch.

## 10. Report back with

1. The TestFlight build number.
2. Screenshots of every screen in light and dark from the simulator.
3. `IMPLEMENTATION_NOTES.md`: the feature map with ticks, anything you placed differently and why, and the "Needs backend" list.
4. Anything you could not do, and exactly what you need from me.
