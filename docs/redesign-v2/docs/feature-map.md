# Feature map: where every current feature lives in the redesign

**Every row about the Home screen itself (section 03 Home card, tiles, Suggested, chats on Home, pull to refresh and error on Home, the What's new banner on Home) is already done. Leave Home exactly as it is.** The other section 03 rows (org sheet, Add stuff, focused conversation) still apply.

Numbers match the sections in `reference/build281-current-features.txt`. "Same" means the feature works exactly as today and only gets the new visual system. Nothing here is removed. If you find a current feature that is not listed, keep it and add it to this table in `IMPLEMENTATION_NOTES.md` with its new place.

| # | Current feature | New place in the redesign | Prototype screen(s) |
|---|---|---|---|
| 01 | Native launch frame, Focus splash, Reduce Motion fade, slow startup hold | Same. Splash shows the 3D four-tile avatar (`findez_3d_avatar_*`) over the existing glow, then reveals the destination | 01 |
| 01 | Fresh launch → introduction; returning user → restore session; pending setup, shared file, invitation, label continue to their own route | Same routing. Introduction keeps its existing design | 02 |
| 01 | Apple, Google, email sign in; email signup with details, password, terms consent, optional work details, verification screen, change email, continue to sign in; forgot password → recovery → new password + confirm | Same flows and fields. Restyle with floating back button and the shared input and button styles | 03 to 07 |
| 01 | Loading, cancelled provider, failed sign in, validation, verification pending states | Same, each as a finished state | 03 to 07 |
| 01 | "Reconnect to continue" with saved sign-in and Retry | Same, own screen | 08 |
| 01 | Notification permission and announcements after auth | Native permission prompt, then the announcement sheet | 11, 17 |
| 02 | Introduction "Memory for physical things", Get started, Already have an account? Sign in | **Keep the existing screens and design.** | (existing) |
| 02 | Questions: What are you organizing, Who will use FindEZ, What should FindEZ help with most, How did you hear | **Keep, existing design.** Add "What do you keep track of most?" and "Where is it tracked today?" (see PROMPT section 4) | 09 shows the question content only, not the design |
| 02 | Account step, "You're all set", answers retained on device when offline | Same | 10, 11 |
| 02 | Conversational setup flow (sample workbench photo, list or description, review, follow-up, save handoff), saved world-setup draft (add, skip, retry) | Same. The resume prompt is a native-style page sheet "Pick up where you left off" | 14 |
| 02 | First signed-in visit to an empty org opens the personalized welcome conversation with three ways to add; later visits show the Home setup card | Same rule. Welcome conversation adapts (docs/adaptive.md). Home empty state shows the single setup tile | 12, 13 |
| 03 | Floating wordmark, bell with unread badge, org control, blurred edges, floating Ask / + / Spaces | Wordmark top-left. Bell and a round org avatar (initial only) top-right. Floating tab pill at the bottom. Edge blur only on scroll | 15 |
| 03 | Org control: list orgs, current tick, Personal, New organization (asks for name), Review invitation, account Settings; switching changes inventory and chats | Org avatar opens the Organizations sheet with all of these | 18 |
| 03 | Home card: org summary, item and Space totals, setup progress of 3, low-stock info, empty getting-started copy | Two tiles: "N items in N spaces" with the 3D bin (opens Inventory overview) and "Needs you" (running low, checked out, to restock; opens Inventory overview). Empty org: one tile "Let's fill your inventory, Setup N of 3" that opens the welcome chat | 13, 15 |
| 03 | Suggested by FindEZ: Snap a shelf, Import a sheet, Tell FindEZ what you have; completed ones marked | "Suggested" group with up to two not-yet-done suggestions, each with its 3D object and "Suggested by FindEZ". Completed ones leave the list and count toward "Setup N of 3". Order adapts | 15 |
| 03 | Chats: FindEZ thread with preview and time, Chat history | Chat list on the background: FindEZ first (3D avatar, two-line preview, time, blue unread dot), then other threads. Chat history and My inventory are small grey text links under the list | 15 |
| 03 | Inventory overview entry when there is inventory | The left tile and the "Needs you" tile both open it. Also in the chat header menu | 15, 44 |
| 03 | Pull to refresh, loading, failure and retry | Same. Native pull to refresh; error card with Retry at the top | 16 |
| 03 | Focused conversation takes over; bottom nav hides for keyboard | Same | 21 |
| 03 | Centre + → Add stuff: Snap a shelf, Just tell FindEZ, Import a sheet | Same three, as large rows with 3D objects in a card sheet | 20 |
| 04 | New chat, resume, follow up, back to inbox, Space-scoped and item-scoped chats | Same. Chat header: back, FindEZ pill (opens menu: Chat history, New chat, Inventory overview, Connections), bell, compose | 21 |
| 04 | Composer: text, send, attachments, photo capture, voice hold-to-record with permission, timer, transcription, send countdown (edit, send now, cancel), pending photos and context above composer, first-camera hint | Same, in the floating composer pill. Send button turns blue when there is text, otherwise shows voice | 21 |
| 04 | Replies: plain, clarifying question, stock results, proposed change; working state, streaming, formatted answers, "What it read", links to inventory, Space, item, project | Same, as chat cards | 21, 22 |
| 04 | Question card with choices and "Write my own answer"; Stop response; queued follow-up | Same | 21 |
| 04 | Message actions: copy, retry, good/bad rating, feedback reason and comment; failure, rate limit, unavailable attachment | Same. Feedback uses a page sheet | 21 |
| 04 | Chat history from header, Home and Settings: search, new, open, delete with confirmation; loading, empty, no match, retry | Same | 25 |
| 05 | Add to chat: Auto Extract; Attach (Photo library, Take photo, Choose files); Inventory tools (Import inventory, Scan barcode); Add context (Spaces, Items, Projects, Documents and notes, Connections) with pickers, up to 8 sources and 4 files | Same, in the "Add to chat" sheet | 23 |
| 05 | Smaller plus menu in contextual sheets | Same | (existing) |
| 05 | Connections directory: CSV & Excel, Parts lists, Claude Desktop, ChatGPT; Open setup, Manage API keys | Same | 24 |
| 06 | Item change cards (add, edit, move, delete, reorder) with confirm or cancel, extra delete confirmation, receipts, Open item | Same, as chat cards with Undo where the backend supports it today | 21, 22 |
| 06 | Structure creation cards (Create, Create & complete, Cancel, link to result) | Same | 22 |
| 06 | Photo match card (attach to existing item, choose among matches, narrow in chat, cancel) | Same | 21 |
| 06 | Scan draft cards (row select, edit, uncertain review, possible matches, separate saves, destination, new Space, receipts, retry) | Same, the "Inventory draft" card | 22 |
| 06 | Price, expiry, low-stock and reorder details in change cards; reorder request vs restock plan vs supplier order | Same, three separate records | 21 |
| 07 | Camera: shutter, library, back, flash Auto/On/Off, barcode recognition offer, denied camera → upload or permission state | Same. Full-screen dark camera with floating controls | 26, 27 |
| 07 | Auto Extract: photo, tips, progress, numbered regions, steps, stop, retry, "Could not finish scanning" | Same. Photo on top with numbered boxes, steps, Stop; failure state keeps the photo with Retry | 28, 29 |
| 07 | Results: names, counts, confidence or Needs Review, empty detection, include or exclude, uncheck unknown, show more, set count, refresh, keep draft | Same | 28 |
| 07 | Detailed confirmation fields, manufacturer verified, identification evidence | Same, in the row edit sheet | 28 |
| 07 | Destination (existing writable Space or new), saved, uncertain to Review, partial success, read-only, placeholder for uncounted | Same. Save receipt screen with the bin matched to the destination space | 28 |
| 07 | QR generation for new items without barcodes (skip, single or batch, share, finish); retained standalone scanner | Same | 28 |
| 08 | Barcode: known → item, FindEZ QR → resource after access check, Space-scoped capture keeps destination | Same | 30 |
| 08 | Unknown barcode: Scan Product Label or Enter details manually | Same | 30 |
| 08 | Opened label link: loading, unavailable or wrong account, Try again; code does not grant membership | Same | 31, 32 |
| 09 | Import from Add stuff, Home, chat, Space …, Connections, iOS Share sheet; .xlsx, CSV, JSON up to 10 MB; Google Sheets mention | Same entry points | 33 |
| 09 | Save to a space: filename, destinations, New space, name, save; preselected Space; share needing sign in or inventory pick; no writable Space, empty, unsupported, interrupted | Same | 33 |
| 09 | Receipt; return to Ask with summary; imported metadata kept on items | Same | 33 |
| 09 | Reviewed import: worksheets, column mapping, preview, paging, re-preview, Skip defaults, Create item, Create separate item, progress, resume, retry, view inventory | Same | 34 |
| 09 | Parts list / build readiness: required, available, missing, verify matches, excluded rows, copy or CSV export of shortages | Same | 34 |
| 10 | Spaces directory: rows with visual, counts, View only; Search Spaces; pull to refresh; empty, loading, no match, error | Large "Spaces." title, org line. Each space is a card with a photo mosaic (or the adaptive 3D bin when it has no photos), item and unit counts, and chips (running low, View only, Shared). Search is a floating button that opens an inline search field | 35, 36 |
| 10 | Empty directory: Snap a shelf, Import; populated: Add another space; row options Open, Rename, Delete; icon picker | Same. Row … is a native context menu: Open, Rename, Icon, Delete (type the name, or move contents), Leave for shared | 35, 36 |
| 10 | Top-level …: Print labels, Documents and notes, People, Account settings; Orders above the list; tools that ask which Space or inventory | Same, as a native menu on the top-right … button. Orders is a card above the list | 35 |
| 10 | Inside a Space: Back, name, bell, …; All items and Needs attention; records vs units; running low chip; checked out; Orders | Floating back, bell, + and … . Large space name, "N items · N units · updated". Chips: running low (opens Needs attention), checked out, Orders. Segmented All items / Needs attention | 37, 38 |
| 10 | Search or ask about the Space; scoped Ask; Sort and filter (all seven sorts); category chips | Same. One search field "Search or ask about [Space]" with an Ask button. Sort and filter page sheet. Category chips under it | 37 |
| 10 | Grouped sizes (size count, on-hand, low count), expand, open details; empty, no matches, unavailable Space | Same. Families group sizes into one expandable row with display-only clean names | 37 |
| 10 | Space +: Add Item, Scan Photo, Scan Barcode; manual add/edit with suggestions and create-Space confirm | Same, as a native menu on the floating + | 37 |
| 10 | Space …: Import orders, Import Spreadsheet, Share Space, Join Space, Print item labels, Print Bin Label, Members; personal vs org menus | Same items plus Activity, Rename and Delete Space, in a native menu. View-only shows Members, Checked Out, Activity, Leave space | 37, 41 |
| 11 | Review queue: open, edit identification, category, location, confirm quantity, "Confirm and add to Find", dismiss with confirmation, keep editing or discard | Same, as the Review capture sheet | 38, 39 |
| 11 | Low quantity list, open item, Add low items to restock plan; empty states | Same, under Needs attention | 38 |
| 12 | Item sheet: photo or add photo, identity, location, quantity with + and −, Alert me at or below; read-only version | Item page sheet: photo tile next to the name, big on-hand count with − and +, alert threshold right under it | 40 |
| 12 | Photos: camera or library, multiple, full screen, page, zoom, reset, delete with confirmation, fallback | Same, gallery sheet | 40 |
| 12 | Quick actions: Check out / return, Reorder, Label, Ask | Four buttons under the count | 40 |
| 12 | Details: name, part number, category, location, brand, barcode, subcategory, date, tags, AI confidence; reveal blank fields; manufacturer verified with compatibility | Details card shows filled fields only plus "+ Add part number, brand or barcode" to reveal the rest; Manufacturer verified section when present | 40 |
| 12 | From your import; Price, expiry and reordering | Same sections | 40 |
| 12 | Checkout status; Item QR code with Customize, Print / PDF, Share; Where to buy with Find stores | Same sections | 40 |
| 12 | Notes, documents, add photo or PDF, open, save notes, unsaved changes; Mark reviewed; edit and delete by permission | Same sections, at the bottom | 40 |
| 13 | Inventory overview: scoped question field, suggestions, Needs a decision (identify, to buy, out of stock, lent), recent captures, Where things live | Same | 44 |
| 13 | My Inventory: cross-item search, Space groups, low and on-order summaries, new Space, Space options, joined spaces, Restock planner entry, Print labels, checkout tracking, Join Space, Refresh | Same | 45 |
| 13 | Personal vs org access, previously selected inventory, selection and restricted screens | Same | (existing) |
| 14 | Restock planner: To buy, On order, Tracked stock; search, add, quantity, copy list, mark ordered, move back, record arrival, remove, stop tracking; local plan; view-only | Same | 46 |
| 14 | Checkout: who, how many, notes, due date; loan status; return with confirmation; Check-Out Tracker; shared Space Checked Out | Same | 40, 47 |
| 15 | Print labels: Items or Spaces, search, select, bulk, clear, preview, save, print; apply template; bin label | Same | 48 |
| 15 | Template maker and designer: library, New, Duplicate, name, preview, undo/redo, zoom, sample records, fields, multi-select, move, bindings, bold, duplicate, lock, centre, delete, borders and lines, size, orientation, presets, Print Setup, printer or system print, Use for, save, discard | Same, every control | 49 |
| 16 | Supplier orders: org-wide or per Space, search, Recorded in Spaces vs Supplier order lines, paging | Same | 50 |
| 16 | Import order: destination, supplier, file, Purchase history only, 10 MB and 500 lines, review path with header row, columns, edits, matches, states, receipts, Receive or reconcile in browser | Same | 51 |
| 17 | Documents and notes: search, filters, open, Add document (New note, Upload file), note editor, viewers, Open, Rename, Summarize, Link to item, Remove link, Delete | Same | 52 |
| 18 | Share Space (View only or Can edit), link and code, copy, share, stop sharing; Review invitation (URL or code, Workspace vs Shared Space); invitation preview (Join, Accept, Decline, Not now, Open, retry, all states); joined Space views; members, leave, manage | Same | 41, 42, 43 |
| 19 | People, organizations, workspaces, inventories, roles, invitations, transfer, delete, restricted inventory requests, moving Spaces, nested locations, type-to-confirm | Same | 53 |
| 20 | Build Readiness, Project Kits, New Project with BOM, project detail with readiness %, Refresh, Copy Missing, Reserve Available, Release, Delete | Same | 54, 55 |
| 21 | Notification center (badge, read/unread, open, dismiss, mark all read, clear, refresh); phone alert states and test; preferences (all listed, time zone, quiet hours, pause, lock-screen details); announcements and "What's new"; Your plan | Same | 19, 17, 57, 58 |
| 22 | Settings sheet: profile, Notifications, World, Chat history, plan; Edit profile with image crop and avatar colour; Appearance (System, Light, Dark; Small to Larger text); Personalization and memory (all controls); Scanning (Confirm before saving); Community, Send feedback, Report a problem, Privacy Policy, Terms; Sign out; Delete account | Same, native grouped Settings sheet | 56 |
| 23 | World: landscape, loading and rotation prompt, embedded experience, close, failed connection, session changed, and everything inside | Same. Only its entry and close chrome are restyled | 59 |
| 24 | Older or alternate screens with current callers (scanner from chat, shared-Space tools, dashboard behind Inventory overview, account controls) | Keep every route that has a caller and restyle it. Do not delete code for unreachable older screens in this change; list them in the notes | (existing) |
