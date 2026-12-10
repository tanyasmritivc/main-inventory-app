# FindEZ iPhone app: full redesign to match the prototype (v2)

Unzip this folder into the repo at `docs/redesign-v2/`. Then paste everything below the line into Codex from the repo root.

---

You are redesigning the whole FindEZ Flutter iPhone app (bundle `com.findez.app`) to match the prototype in `docs/redesign-v2/`. This is a redesign, not a rebuild of features. Every feature that exists today must still exist afterwards. Work through this prompt in order. Read every file it points to before you write code.

## 0. Hard rules (read first, they override everything else)

1. **Do not remove any feature.** Do not remove, disable, hide or "simplify away" any existing screen, action, field, menu item, state, permission flow, deep link, share target, notification route or setting, even if the prototype does not show it. `docs/redesign-v2/reference/build281-current-features.txt` lists what the app does today (sections 01 to 24). If a feature has no home in the prototype, keep it and give it the closest sensible place in the new design (see `docs/feature-map.md`). If you are unsure, keep it where it is and restyle it.
2. **Mobile only.** Do not change the FastAPI backend, Supabase schema, RLS, edge functions or the Next.js web app. If something in this redesign would need a backend change, do not make it. Write it down in the final report under "Needs backend" and build the mobile side so it works without it.
3. **Spaces stay what they are today:** unique location values on items. There is no spaces table. Do not create one.
4. **Secrets.** Never create, print, log, commit or ask for passwords, tokens, API keys, certificates or secrets. If something is missing, stop and tell me exactly what.
5. **Typography: keep the app's existing typography.** Use the text styles, font families, sizes and weights already defined in the app's theme. Do not copy the prototype's font sizes or weights. The prototype only shows hierarchy (what is a headline, a title, a body line, a caption). Map each prototype role to the nearest existing text style. Do not add a font.
6. **Colours: keep the current scheme** (amber for attention, indigo blue as the accent, ink and greys for everything else). Exact tokens are in `docs/design-tokens.md`. Do not invent new colours.
7. **Logo stays exactly as it is.**
8. **Onboarding: keep the existing onboarding screens and their existing design.** Do not use the prototype's onboarding screens. Add the extra questions from the prototype to the existing flow, built with the existing onboarding components and layout. Details in section 4.
9. **Any pop-up, sheet, alert, menu, picker or confirmation that this prompt and the prototype do not describe in detail must be Apple native** (see section 6).
10. **No new packages** unless one is truly required. If you think one is, stop and tell me which and why before adding it.
11. **Copy rules:** no em dashes or en dashes anywhere in user-facing text. Use commas, full stops or "to". Plain, friendly, short sentences.
12. **Build and ship:** work on the current branch. Do not merge into main. When everything in section 9 passes, bump the build number to the next one and upload to TestFlight.

## 1. What is in this folder

| Path | What it is |
|---|---|
| `prototype/index.html` | The working prototype. Serve the `prototype/` folder over http (for example `python3 -m http.server` inside it) and open it in a browser. Every button works. The panel beside the phone has an index that jumps to any screen, a light/dark switch and a "Show iOS native parts" switch that outlines which parts are native. |
| `prototype/src/*.js`, `prototype/src/css.css` | The prototype's source. This is the ground truth for behaviour, states, copy and flow. When this prompt and a screenshot disagree, the prototype source wins, except for typography and onboarding (rules 5 and 8). |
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
   - top-left: back button, or the FindEZ wordmark on Home;
   - top-right: round buttons (bell, …, compose, org avatar) and pills;
   - bottom: the floating Ask / + / Spaces tab pill on the three root screens, or a floating composer or action button inside flows.
   - Each floating control is a 44 pt circle or pill with a frosted blur background, a hairline border and a soft shadow.
2. **Edge blur on scroll.** The content scrolls under the floating controls. A soft blur strip with a fading mask appears at the top edge only once content is under it, and at the bottom edge only while there is more content below. Nothing is blurred when the content is at rest at the top. A compact title fades in near the top when the large title has scrolled away, except on Home, where the wordmark stays and no compact title appears. Respect safe areas.
3. **Sheets.** Page sheets that stack (the screen behind scales down slightly), with a grabber, swipe down to close, and a "discard changes?" native alert when closing with unsaved edits.
4. **Rows and groups.** Rounded grouped cards for lists that belong together, and plain rows on the background for chat-like lists (Home chats). Exact radii and spacing are in `docs/design-tokens.md`.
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
  - Home suggestions and their order;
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
- Home;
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

## 7. Screens

Build every screen in `docs/screens.md`, in both light and dark, matching the screenshots in `screens/` and the behaviour in `prototype/src`. Every screen uses the shared system from section 3. Every state listed there (loading, empty, no matches, error with retry, view only, offline) must exist and look finished.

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
- [ ] Every screen in `docs/screens.md` exists in light and dark and matches the screenshots, using the existing typography.
- [ ] No fixed headers or footers anywhere; edge blur appears only on scroll.
- [ ] Onboarding is the existing design plus the two new questions, and the answers are saved.
- [ ] The app visibly adapts: test as a robotics team on a spreadsheet, a product brand on Shopify, a home user with nothing tracked, and a team with existing inventory. Screenshot Home and the welcome chat for each.
- [ ] Section 8 passes on both devices and every text size.
- [ ] `flutter analyze` is clean and existing tests pass. Add widget tests for `UserContext`, the floating chrome and the onboarding additions.
- [ ] Build number bumped and uploaded to TestFlight from the current branch.

## 10. Report back with

1. The TestFlight build number.
2. Screenshots of every screen in light and dark from the simulator.
3. `IMPLEMENTATION_NOTES.md`: the feature map with ticks, anything you placed differently and why, and the "Needs backend" list.
4. Anything you could not do, and exactly what you need from me.
