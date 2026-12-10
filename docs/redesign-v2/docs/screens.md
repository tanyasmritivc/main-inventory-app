# Screens

Screenshot numbers refer to `screens/light/NN-*.png` and `screens/dark/NN-*.png`. Behaviour comes from `prototype/src` (file in brackets). These rules apply to every screen:

- floating chrome with edge blur on scroll;
- every control does something;
- every state looks finished;
- typography comes from the existing app, not the prototype.

## Launch and sign in (s_auth.js)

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

## First-time setup

| # | Screen | What to build |
|---|---|---|
| 09 | Onboarding questions | **Existing onboarding design.** The screenshot only shows the content of the new questions (see PROMPT section 4). |
| 10 | Save your setup | Existing account step. |
| 11 | You're all set | Existing screen. Its button opens the welcome conversation. |
| 12 | Welcome chat (new org) | **Chat screen, first visit.** FindEZ messages first: "Hey {name}, I'm FindEZ.", what it will keep track of, "Your inventory is empty right now. Let's fix that." Three big option cards with 3D objects, in adaptive order. Then "Just looking? Try sample stuff". Each card works: Snap opens the camera; Import opens the Files picker; Just tell me fills the composer. |
| 13 | Home (empty org) | Same as Home, with one tile: "Let's fill your inventory" and "Setup N of 3" with the bin; the right side stays empty. Suggested shows the first two adaptive suggestions. Chat list shows FindEZ with an unread dot. |
| 14 | Resume a setup | Page sheet "Pick up where you left off": the saved items, then Add it to this account, Retry sync and Skip. |

## Ask (s_home.js, s_chat.js)

| # | Screen | What to build |
|---|---|---|
| 15 | Home | **Top:** FindEZ wordmark left; bell with badge and round org avatar (initial) right. **Tiles:** "N items in N spaces" plus the org name and the adaptive 3D bin (opens Inventory overview); "Needs you" with three big numbers (N running low in amber, N checked out, N to restock), opening Inventory overview. **Suggested:** heading, then one rounded group with up to two rows (3D object, title, "Suggested by FindEZ", "New"). **Chat list** on the background: FindEZ (3D avatar, two-line preview, time, blue unread dot), then other threads with a chat icon. **Footer:** small grey links "My inventory · Chat history" (My inventory hidden when empty). Pull to refresh. No compact title on scroll. |
| 16 | Home load error | Error card at the top: "Couldn't load {org}", "Check your connection and try again.", Retry. |
| 17 | What's new | Banner at the top of Home (tap opens the What's new sheet; x dismisses). The sheet has the avatar, title, text and a button. |
| 18 | Organizations | Card sheet. Orgs with initials, kind and role, and a tick on the current one. New organization (native alert with a name field). Review invitation. Profile and settings row. Switching resets both tabs to their roots and shows a toast. |
| 19 | Notifications | Large title. Mark all read and Clear in a native … menu. Rows with an unread dot that open their destination. Swipe or … to dismiss, with Undo toast. Empty state with the bubble. Link to Notification preferences. |
| 20 | Add stuff | Card sheet from the centre +: Snap a shelf, Just tell FindEZ ("Add 20 zip ties to Pit cart", adaptive), Import a sheet. |
| 21 | Chat | Floating back, FindEZ pill (avatar, name, chevron, opening a native menu with Chat history, New chat, Inventory overview, Connections), bell, compose. FindEZ bubbles (card) and your bubbles (ink); time separators. Cards: stock list with photos and amber chips, quick replies, change cards (Needs a tap, Confirm or Cancel, then receipt with Undo and Open item), question cards with "Write my own answer", "What it read", streamed text with Stop response, rating, copy, retry and feedback. Floating composer: +, text field "Say something…", camera, and a send button that shows voice when empty. Hold the voice button to record (timer, release to transcribe), then a countdown ring to send, with edit and cancel. Pending photos and context chips sit above the composer. |
| 22 | Draft card in chat | "Inventory draft" card: checkbox rows with names and counts, uncertain rows marked, destination row, Save items. Receipt after saving. |
| 23 | Add to chat | Page sheet: Auto Extract; Attach (Photo library, Take photo, Choose files); Inventory tools (Import inventory, Scan barcode); Add context (Spaces, Items, Projects, Documents and notes, Connections) with pickers (search, select up to 8, Done). |
| 24 | Connections | Searchable directory. Each connector opens its own page with setup steps, Open setup and Manage API keys. |
| 25 | Chat history | Large title, search field, thread rows with time, delete with native confirmation, New chat. Empty, no-match and retry states. |

## Capture and import (s_capture.js)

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

## Spaces (s_spaces.js)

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

## Tools (s_more.js)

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

## Account (s_settings.js)

| # | Screen | What to build |
|---|---|---|
| 56 | Settings | Native grouped Settings sheet, with every row from the feature map. |
| 57 | Notification preferences | Native toggles, time zone, quiet hours pickers, pause, lock-screen details, test notification. |
| 58 | Your plan | Plan and included features. |
| 59 | World | Landscape. Keep its content; restyle only the close and retry chrome. |

## States to check on every list screen

- loading;
- empty (with an adaptive 3D object and copy);
- no matches;
- error with Retry;
- offline;
- view only;
- very long names;
- one item vs many (plurals);
- a large number (thousands separators).
