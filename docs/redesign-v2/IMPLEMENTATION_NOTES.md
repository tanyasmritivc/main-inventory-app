# Mobile redesign implementation notes

The original redesign baseline was FindEZ 1.1.7 (284). The revised brief uses 1.1.7 (287) as the Home reference. The supplied feature inventory describes build 281. Screen numbers below refer to the prototype index. Release checks are pending unless a result is explicitly recorded.

## Spaces and items on iPhone · build 294

Prototype screens 35, 37 and 40 now drive the directory, Space inventory and item sheet. Space cards use scoped item quantities and photo previews where available. The Space page groups stock status, search, filters and item rows. The item sheet groups stock controls, four quick actions and editable details. Existing Space IDs, legacy location membership and permission checks continue to determine what opens.

The mobile suite passed 1,529 tests with one skip. On iPhone 17 Pro the walkthrough opened Sample Workshop, inspected an item and dismissed it by dragging. Seven Pro Max simulator cases passed for inventory and review navigation, scoped menu actions, search and empty or populated layouts in both appearances. The menu route tests use the Flutter presentation harness.

## Space identity

The approved design keeps saved Space IDs, inventory scope, permissions, and legacy location-only items. Empty saved Spaces belong in the directory even when the item query returns no rows. Sharing, printed labels and navigation continue to use their existing identifiers.

## Additions since the supplied inventory

Builds 282 and 283 added UIKit scroll-edge material in the header and footer, including a dark canvas tint. Build 284 added the native account circle and loading indicator in the floating Ask header. Retain these on Home and in the shared scrolling controls.

## Feature coverage

The existing primary onboarding question remains single choice and advances on selection. Two new questions capture what the user tracks and where they track it today.

Regression fixtures cover opening an empty saved Space, distinguishing identically named Spaces across inventories, and retaining older location-only items after refresh. Verification results appear below.

Each row retains the existing action described in the supplied inventory. Source links point to the entry or implementation files for its section. An unchecked box means v2 end-to-end acceptance is pending.

### 01 Launch, sign-in and recovery

[splash_page.dart](../../mobile/lib/features/splash/splash_page.dart), [main.dart](../../mobile/lib/main.dart), [auth_page.dart](../../mobile/lib/features/auth/auth_page.dart), [password_recovery_page.dart](../../mobile/lib/features/auth/password_recovery_page.dart), [launch_notification_permission.dart](../../mobile/lib/core/launch_notification_permission.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | The native launch frame is a plain light or dark background. The Focus splash brings in the glow, FindEZ mark and wordmark, then reveals the destination. A slow startup can hold the mark. Reduce Motion uses a fade. | 01 |
| [ ] | A fresh signed-out user lands on the introduction. A returning signed-in user goes through session restoration and opens their current app context. Pending setup, a shared file, an invitation or a label can lead to its own continuation. | 02, 09 to 14, 31 to 33, 43 |
| [ ] | Sign-in and account creation offer Apple, Google and email. Email signup includes account details, password, consent to terms, optional work details, a verification-email screen, change email address and continue to sign in. Existing users can use email and password. Forgot password leads to email recovery, then new password and confirm password. | 03 to 07 |
| [ ] | There are loading, cancelled-provider, failed sign-in, validation and verification-pending states. “Reconnect to continue” keeps a saved sign-in visible during a failed session refresh and offers Retry. It is a separate screen from the chat or scan retry. | 03 to 08 |
| [ ] | iPhone notification permission and account announcements can appear after authentication. | 11, 17, 19 |

### 02 First-time introduction and setup

[onboarding_v5_page.dart](../../mobile/lib/features/onboarding/onboarding_v5_page.dart), [onboarding_v5_store.dart](../../mobile/lib/features/onboarding/onboarding_v5_store.dart), [chat_onboarding_gate.dart](../../mobile/lib/features/onboarding/chat_onboarding_gate.dart), [world_setup_gate.dart](../../mobile/lib/features/onboarding/world_setup_gate.dart), [world_shell.dart](../../mobile/lib/features/world/world_shell.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | The opening line is “Memory for physical things.” Setup has a progress indicator, back navigation and Skip where offered. | 02, 09 |
| [x] | “What are you organizing?” offers Home, Workshop or garage, Robotics team, Lab or classroom and Business. | 09 |
| [x] | “Who will use FindEZ?” offers Just me, Me and my household, A team or class and A company or organization. | 09 |
| [x] | “What should FindEZ help with most?” covers finding things, running low, shared or borrowed items, duplicate purchases and getting started. | 09 |
| [x] | “How did you hear about FindEZ?” offers Instagram, TikTok, App Store, Friend or teammate, FIRST or robotics community, Search and Other. | 09 |
| [ ] | The account step offers Apple, Google or email, followed by “You're all set.” Answers that cannot sync immediately can be retained on the device. | 10, 11 |
| [ ] | A previously started setup can reappear. The app has a saved conversational setup flow with a sample workbench photo, list or description input, item/count review, follow-up question and account/save handoff. A saved world-setup draft can ask whether to add the setup to this account, skip or retry. These are continuation states. The four existing questions and the two v2 additions make up the standard fresh launch. | 14 |
| [ ] | The first signed-in visit to an empty organization can open straight into a personalized welcome conversation with three ways to add inventory. On a subsequent visit, a still-empty organization can show the normal Home setup card. | 12, 13 |

### 03 Home, account scope and bottom navigation

[world_shell.dart](../../mobile/lib/features/world/world_shell.dart), [inventory_inbox.dart](../../mobile/lib/features/world/inventory_inbox.dart), [organization_pill.dart](../../mobile/lib/features/workspaces/organization_pill.dart), [native_bottom_tabs.dart](../../mobile/lib/features/world/native_bottom_tabs.dart), [first_space.dart](../../mobile/lib/features/world/first_space.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | A floating FindEZ wordmark sits on the left. The notification bell with unread badge and the compact organization control sit on the right. Content scrolls behind a blurred edge. Search is on Spaces. The bottom Ask / + / Spaces controls also float over a blurred edge. | 15, 35 |
| [ ] | The organization control lists available organizations, marks the current selection and includes Personal, New organization, Review invitation and the account’s Settings entry. New organization asks for its name. Changing scope changes the inventory and chats being shown. | 18 |
| [ ] | The Home card summarizes the selected organization, item and Space totals when available, setup progress out of three, and low-stock information when present. The empty state uses getting-started copy. | 13, 15 |
| [ ] | “Suggested by FindEZ” offers “Snap a shelf,” “Import a sheet” and “Tell FindEZ what you have.” Each opens a real capture, import or chat flow. Completed setup actions are marked. | 13, 15, 20 |
| [ ] | “Chats” contains the FindEZ thread, last message preview and time where available, and Chat history. “Inventory overview” appears when there is inventory to summarize. Pull down to refresh. Loading and failure/retry have their own states. | 15, 25, 44 |
| [ ] | A focused conversation takes over the screen, with its own controls and composer. The bottom navigation also gets out of the way for the keyboard. | 21 |
| [ ] | Center + → “Add stuff” → “Snap a shelf,” “Just tell FindEZ” or “Import a sheet.” The first opens Auto Extract, the second focuses chat input and the third opens the system file picker. | 20 |

### 04 Talking to inventory

[chat_page.dart](../../mobile/lib/features/chat/chat_page.dart), [voice_composer_session.dart](../../mobile/lib/features/chat/voice_composer_session.dart), [ask_answer_view.dart](../../mobile/lib/features/chat/ask_answer_view.dart), [message_actions.dart](../../mobile/lib/features/chat/message_actions.dart), [chat_history_sheet.dart](../../mobile/lib/features/chat/chat_history_sheet.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Start a new chat, resume a conversation, ask a follow-up or go back to the inbox. A Space-scoped chat starts with the Space as context. Item → Ask starts a question about that particular item when available. | 15, 21, 37, 40 |
| [ ] | The composer supports typed text, send, attachments, photo capture and voice. Voice supports press-and-hold recording, microphone permission, recording time and transcription. A completed transcript enters a send countdown. Tap the text to edit before sending, send manually, or cancel. Pending photos and selected context appear above the composer and can be removed. The first-camera hint can open the camera. | 21, 23 |
| [ ] | Example questions and requests the UI accommodates include “Where are the M3 screws?”, “What is running low on this shelf?”, “We got 200 M3 screws” and “Move these items to Shelf 4.” Replies can be plain conversation, a clarifying question, stock results, or a proposed change requiring a tap. | 21 |
| [ ] | Ask can show a working/progress state, streamed text, formatted answers, quantities, recorded locations, availability or shortage rows, status, source information under “What it read,” and links to inventory, Space, item or project when returned. Context chips and sources used in an answer are separate from the destination where items get saved. | 21 |
| [ ] | A question card offers choices and “Write my own answer.” The user can follow up in the same conversation. While a reply is generating, “Stop response” cancels it. A pending follow-up can wait behind a response. | 21 |
| [ ] | Messages show timing and actions as applicable. Copy a message, retry a prompt or response, give a good/bad rating, and optionally submit a feedback reason and comment. Failure states include retry response, rate-limited requests and unavailable attachments. | 21 |
| [ ] | Chat history is available in the conversation header, Home → Chat history, and Settings → Chat history. Search threads, start a new one, open a thread or delete a conversation with confirmation. The list has loading, empty, no-match and retry states. | 25 |

### 05 Chat attachments, context and Connections

[chat_source_menu.dart](../../mobile/lib/features/chat/chat_source_menu.dart), [chat_context_picker.dart](../../mobile/lib/features/chat/chat_context_picker.dart), [chat_question_sheet.dart](../../mobile/lib/features/chat/chat_question_sheet.dart), [assistant_connections_page.dart](../../mobile/lib/features/chat/assistant_connections_page.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | “Auto Extract” starts a photo-to-inventory draft. | 23, 26 to 29 |
| [ ] | “Attach” → Photo library, Take photo or Choose files. An attached photo can be discussed in chat. Auto Extract is a distinct action for turning photographed objects into inventory. Documents/files can be attached as sources. Video is unsupported here. | 23 |
| [ ] | “Inventory tools” → Import inventory or Scan barcode. | 23, 30, 33 |
| [ ] | “Add context” → Spaces, Items, Projects, Documents and notes, or Connections. Resource pickers support search, selection, Done, loading more where available, empty results and retry. Attached context can include up to eight sources, including up to four files. Context availability follows the active inventory and access. | 23, 24 |
| [ ] | Some contextual question sheets expose only attachments and, where enabled, spreadsheet import. Their plus menu is smaller than the full Ask menu. | 21, 23 |
| [ ] | Connections is a searchable directory. “CSV & Excel” starts an inventory import. “Parts lists” handles KiCad and Fusion BOM file exports. “Claude Desktop” explains the MCP extension and scoped API key. “ChatGPT” explains Actions setup. Open setup and Manage API keys lead out to setup/management pages. | 24, 33, 34 |

### 06 Changes proposed inside a conversation

[chat_item_action_card.dart](../../mobile/lib/features/chat/chat_item_action_card.dart), [chat_capture_card.dart](../../mobile/lib/features/chat/chat_capture_card.dart), [chat_photo_attachment_card.dart](../../mobile/lib/features/chat/chat_photo_attachment_card.dart), [chat_page.dart](../../mobile/lib/features/chat/chat_page.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Item change cards show the affected items, quantities, locations and proposed details. The represented operations are add, edit, move, delete and reorder. The user can confirm or cancel. Deletion has an additional destructive confirmation. Completed cards show their receipt and may offer Open item. | 21 |
| [ ] | Structure-creation cards can show the proposed inventory/Space structure, items, destinations and moves. Create or “Create & complete” applies the offered changes. Cancel dismisses them. After completion a link can open the created destination. | 21 |
| [ ] | A photo can be attached to an existing item through a separate match/confirmation card. If there are multiple matches, choose the saved record, narrow the match in chat or cancel. Adding the photo preserves an existing main photo. | 21 |
| [ ] | Scan draft cards support row selection, editing, uncertain-item review, possible existing matches, separate saves, destination choice and creating a new Space. Saved and partially saved cards display receipts. A failed or interrupted action has its own retry/reload state. | 22, 28 |
| [ ] | Per-item price, expiration, low-stock and reorder information can be present in change details when supplied. A chat reorder request, a local restock plan and an imported supplier order are three different records. | 21, 40, 46, 50 |

### 07 Camera, Auto Extract and review before saving

[native_scan_camera.dart](../../mobile/lib/features/scan/native_scan_camera.dart), [space_extraction_page.dart](../../mobile/lib/features/scan/space_extraction_page.dart), [confirm_scan_sheet.dart](../../mobile/lib/features/scan/confirm_scan_sheet.dart), [scan_evidence_panel.dart](../../mobile/lib/features/scan/scan_evidence_panel.dart), [qr_sheet.dart](../../mobile/lib/features/scan/qr_sheet.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | The iPhone capture UI offers the camera shutter, photo library, back/cancel and flash where supported. Flash offers Auto, On or Off on compatible hardware. The camera can recognize a barcode and offer to look it up. Denied or unavailable camera access can lead to photo upload or a permission/error state. | 26, 27 |
| [ ] | The extraction screen shows the original photo, scanning tips, analysis progress and, when returned, numbered object regions. The person can inspect extraction steps/details. Interrupted or slow scans can be stopped or retried. “Could not finish scanning” keeps the photo ready for Retry. | 28, 29 |
| [ ] | Results show detected objects, proposed names and counts, confidence or “Needs Review,” and an empty-detection state. Reviewers can inspect a row, include/exclude it, uncheck unknown items, expand more rows, set an uncounted quantity, refresh extraction or keep the draft. | 28 |
| [ ] | Detailed scan confirmation can expose name, similar saved names, manufacturer, part/model number, category, quantity, counted unit and location. A manufacturer-verified match can show specifications, compatible interfaces and a source link. | 28 |
| [ ] | Identification evidence, when available, includes the reason, identification confidence, object-detection confidence, visible text, barcode, measured size, measurement note and analysis note. Evidence varies by photo. | 28 |
| [ ] | Choose an existing writable Space or create one as the destination. Saving can yield saved items, uncertain captures for Review, partial success with failed rows, or a read-only inspection. Uncounted rows can carry a placeholder pending review. A draft and an item saved into inventory are different states. | 28, 39 |
| [ ] | Some scan/save paths offer QR generation for new items without barcodes. The user can skip, generate an individual or batch set, share the QR image and finish. A retained standalone scanner also offers destination selection and editable rows. | 28, 48 |

### 08 Barcode and printed-label lookup

[space_barcode_flow.dart](../../mobile/lib/features/scan/space_barcode_flow.dart), [open_scanned_item.dart](../../mobile/lib/features/scan/open_scanned_item.dart), [label_link_page.dart](../../mobile/lib/features/scan/label_link_page.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Known barcodes can resolve a saved item. A FindEZ item or Space QR opens the corresponding resource after access is checked. A Space-scoped capture preserves the chosen destination. | 30 to 32 |
| [ ] | An unknown barcode prompts “Scan Product Label” to read manufacturer and part number, or “Enter details manually.” A newly identified item can be reviewed and saved. | 30 |
| [ ] | Opening a QR from outside the app can show a “Scanned label” loading screen, an unavailable/wrong-account state or Try again. A printed code does not grant membership in a Space. | 31, 32 |

### 09 Spreadsheet and parts-list import

[spreadsheet_destination_sheet.dart](../../mobile/lib/features/scan/spreadsheet_destination_sheet.dart), [import_sheet_page.dart](../../mobile/lib/features/scan/import_sheet_page.dart), [connector_review_page.dart](../../mobile/lib/features/scan/connector_review_page.dart), [bom_readiness_page.dart](../../mobile/lib/features/scan/bom_readiness_page.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Standard inventory import accepts an Excel .xlsx, CSV or supported JSON file up to 10 MB. The iOS file picker or a spreadsheet shared into FindEZ supplies the file. Google Sheets appears in the Home suggestion. The mobile importer accepts an exported file. | 20, 23, 24, 33 |
| [ ] | “Save to a space” shows the filename, eligible destinations, a New space option, name input and save action. Scoped imports can preselect a Space. An incoming share may first need sign-in or an inventory selection. No writable Space, empty file, unsupported file and interrupted upload have separate feedback. | 33 |
| [ ] | Standard inventory import saves to the chosen destination and displays the item-count receipt. From Home it can return to Ask with the import summary. Item detail retains the original imported metadata when present. | 21, 33, 40 |
| [ ] | The reviewed connector/parts-list flow offers worksheet selection, column mapping, preview rows, paging and re-preview after mapping changes. Where the reviewed inventory-import mode is in use, invalid or likely duplicate rows start as Skip. Valid choices include Create item and, for a possible duplicate, Create a separate item. Results can show progress, resume, retry failed rows or view inventory. | 34 |
| [ ] | Parts-list/build-readiness mode checks required, available and missing quantities. Possible matches need verification. Excluded rows are marked. Shortages can be copied or exported as CSV. The input and results screens are different from the purchase-order importer. | 34 |

### 10 Spaces directory and individual Space

[world_shell.dart](../../mobile/lib/features/world/world_shell.dart), [space_directory.dart](../../mobile/lib/features/inventory/space_directory.dart), [inventory_page.dart](../../mobile/lib/features/inventory/inventory_page.dart), [item_editor_sheet.dart](../../mobile/lib/features/inventory/item_editor_sheet.dart), [space_icon_picker.dart](../../mobile/lib/features/inventory/space_icon_picker.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Directory rows show Space names, visual identifiers, item counts where known and “View only” where applicable. Search Spaces filters by name. Pull to refresh. Empty, loading, no match and error states are supported. | 35, 36 |
| [ ] | Empty directory offers Snap a shelf and Import. A populated writable directory offers “Add another space.” The row options include Open Space and, with permission, Rename or Delete Space. A Space can have an automatic visual or, in inventory views offering the icon picker, a searchable custom icon saved for that account on the device. | 35, 36 |
| [ ] | Top-level … opens Print labels, Documents and notes, People and Account settings. Organization Orders can appear above the list. Some tools ask which Space or inventory to use before opening. | 35 |
| [ ] | Inside a Space, the header has Back, Space name, bell and …. The main views are “All items” and “Needs attention.” The summary distinguishes number of item records from total units. A running-low chip opens low quantity. Checked-out count and Orders appear when supported. | 37, 38 |
| [ ] | “Search or ask about [Space]” searches within the Space. The Ask control starts a scoped conversation. “Sort and filter” offers part number/item ascending or descending, quantity high/low or low/high, category A–Z, newest and oldest. Category chips narrow the list. | 37 |
| [ ] | Items show identifying text and quantity. Related sizes can appear as a group with size count, on-hand units and low-stock count. Expand the group or open an individual record’s details. Empty Space, no search matches and unavailable/deleted Space have different screens. | 37 |
| [ ] | The Space + offers Add Item, Scan Photo and Scan Barcode where editing is allowed. Manual add/edit has name, category, location and quantity, with suggestions and an optional create-Space confirmation for a new location. | 26, 30, 37 |
| [ ] | Space … can offer Import orders, Import Spreadsheet, Share Space, Join Space, Print item labels, Print Bin Label and Members. The exact list depends on scope, edit rights and a saved Space ID. Personal Space sharing and organization People/access use different menus. | 37, 41 to 43, 48, 50 |

### 11 Needs attention and review

[review_queue_page.dart](../../mobile/lib/features/review/review_queue_page.dart), [review_capture.dart](../../mobile/lib/features/scan/review_capture.dart), [inventory_page.dart](../../mobile/lib/features/inventory/inventory_page.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Review lists uncertain or unknown captures with available image, identification and quantity details. Open a capture, edit the identification/category/location, confirm the actual quantity and “Confirm and add to Find,” or dismiss it with confirmation. Closing a changed review asks whether to keep editing or discard the edits. | 38, 39 |
| [ ] | Low quantity lists saved records that meet their stock threshold. Open an item to adjust the count or threshold. Editors can “Add low items to restock plan.” The empty queue and empty low-stock list have separate states. | 38, 46 |

### 12 Item detail, photos and tracking

[item_detail_sheet.dart](../../mobile/lib/features/inventory/item_detail_sheet.dart), [item_photo_viewer.dart](../../mobile/lib/features/inventory/item_photo_viewer.dart), [item_editor_sheet.dart](../../mobile/lib/features/inventory/item_editor_sheet.dart), [imported_item_details.dart](../../mobile/lib/features/inventory/imported_item_details.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Item detail opens as a sheet. The top shows a photo or add-photo target, item identity, location and on-hand quantity. Controls include increase/decrease quantity and “Alert me at or below.” Read-only item details expose fewer controls. | 40 |
| [ ] | Add a photo from camera or library. Multiple photos can be selected and viewed full screen, paged, zoomed, reset or deleted with confirmation. Missing/private/unavailable photos have a fallback. | 40 |
| [ ] | The quick actions are Check out/return as applicable, Reorder, Label, and Ask when contextual chat is available. Reorder opens purchase planning. Label opens printing. Ask carries the item’s context. | 40 |
| [ ] | Details can include name or description, part number, category, location, brand, barcode, subcategory, date added, tags and AI confidence. Editors can reveal additional blank fields and edit values. Manufacturer-verified records can show compatibility, matching interfaces, other matching parts and a manufacturer source. | 40 |
| [ ] | “From your import” shows original spreadsheet fields and source file/worksheet when available. “Price, expiry and reordering” shows supplied currency/unit price, expiry date and reorder quantity/threshold. Chat is an entry to change tracking or review a reorder request. | 40 |
| [ ] | Checkout status shows availability or borrower. “Item QR code” shows a scannable code with Customize, Print / PDF and Share. “Where to buy” supports a saved purchase source and Find stores links that open in a browser. | 40 |
| [ ] | The lower sections include item notes and attached documents such as receipts, manuals or warranties. Add a photo or PDF document where allowed, open an attachment, save edited notes, or resolve unsaved changes on close. Reviewable items can offer Mark reviewed. Editing and deleting item records are permission-dependent. | 40 |

### 13 Inventory overview, full inventory and search

[home_overview.dart](../../mobile/lib/features/home/home_overview.dart), [inventory_page.dart](../../mobile/lib/features/inventory/inventory_page.dart), [inventory_context_host.dart](../../mobile/lib/features/workspaces/inventory_context_host.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | The dashboard has a scoped question field and item suggestions. “Needs a decision” links to items needing identification, items to buy, out-of-stock items and lent items. Recent captures can open item detail. “Where things live” lists Spaces and opens their contents. | 44 |
| [ ] | The overview can open the identified inventory, review queue, checkout tracker or a conversation. It is a different screen from both Home and Spaces. | 44 |
| [ ] | The full “My Inventory” view includes cross-item inventory search, Space groups with counts, low-stock and on-order summaries, new Space and Space options, joined/shared Spaces where applicable, and a Restock planner entry. Inventory options include Print labels, checkout tracking, Join Space and Refresh. The Space-only directory and inventory-wide item search are separate. | 45 |
| [ ] | Personal and organization inventories can have different access. A previously selected inventory may reopen directly to its Spaces view. Inventory selection and restricted-access screens can appear before opening a tool. | 45, 53 |

### 14 Restock planner and lending

[shopping_list_page.dart](../../mobile/lib/features/shopping/shopping_list_page.dart), [restock_plan.dart](../../mobile/lib/core/restock_plan.dart), [checkout_page.dart](../../mobile/lib/features/checkout/checkout_page.dart), [item_detail_sheet.dart](../../mobile/lib/features/inventory/item_detail_sheet.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Restock planner has “To buy,” “On order” and “Tracked stock.” Search inventory items or Spaces, add an item to buy, choose a purchase quantity, copy the to-buy list, mark an item ordered, move it back to To buy, record arrival, remove it from the plan or stop tracking. | 46 |
| [ ] | “Record arrival” asks for the total now on hand. Purchase plans are local to the account on that device. Stock counts sync. Removing a plan entry keeps the inventory item. A view-only Space has a corresponding state. These controls do not send an order to a supplier. | 46 |
| [ ] | Checkout asks who is taking the item, how many, optional notes and an optional due date. An active loan shows borrower and status. Return/check-in requires confirmation where offered. | 40, 47 |
| [ ] | “Check-Out Tracker” lists active loans, including shared-space loans when available, with item, Space, borrower, elapsed time and due date if set. It supports returning an item and has a “Nothing checked out” state. A joined shared Space also has its own Checked Out view. | 41, 47 |

### 15 Labels, print selection and the label designer

[space_labels_page.dart](../../mobile/lib/features/inventory/space_labels_page.dart), [label_templates.dart](../../mobile/lib/features/inventory/label_templates.dart), [bin_label_sheet.dart](../../mobile/lib/features/inventory/bin_label_sheet.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | The multi-label page switches between Items and Spaces. Search by item name/part number or Space name, select labels individually or in bulk, clear the selection, preview a label, save it or print the chosen batch. The item view can apply a template to a specific item or an entire Space. A bin label identifies the Space, shows an item/category summary and includes a QR that opens the bin. | 48 |
| [ ] | The template maker has a template library, New, Duplicate, editable template name, preview canvas, undo/redo and zoom. Preview sample records where available. Choose a title field and add QR code, item name, part number, Space, quantity, category, barcode or custom text. | 49 |
| [ ] | The designer lets users select one or multiple elements, move them, change field bindings, edit or bold text, duplicate, lock/unlock, center horizontally/vertically and delete. Borders and horizontal/vertical lines support size, position, line weight and corner radius as applicable. The canvas supports precise geometry and orientation. | 49 |
| [ ] | Choose paper/stock size, rotate the label, use a preset or custom size, and use compatible settings copied from FindEZ Print Setup. Print flows include printer selection or the iOS system print/share dialog as applicable. There are previews, empty-selection states, incompatible label-size feedback and retry on printing/sync failure. | 48, 49 |
| [ ] | “Use for” assigns a layout to its target. Save to library only, apply a layout, clear the assignment or discard unsaved changes. The saved template, generated QR image and physical printout are different outputs. | 49 |

### 16 Supplier orders

[organization_orders.dart](../../mobile/lib/features/world/organization_orders.dart), [space_order_import.dart](../../mobile/lib/features/world/space_order_import.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | The list is organization-wide or filtered to the chosen Space. Search by part, SKU or order number. “Recorded in Spaces” and “Supplier order lines” show different records. Lines can show ordered, received and outstanding amounts, or history-only status. Results are paginated. | 50 |
| [ ] | Import order → choose destination Space where needed → supplier name → choose an .xlsx, CSV or JSON file. “Purchase history only” is for past orders with no outstanding delivery. Limit shown is 10 MB and 500 order lines. | 51 |
| [ ] | Complete order lines can import directly. The review path supports including/excluding worksheets, choosing the header row or no header, manually assigning columns, filling blanks, editing or excluding individual lines and reviewing possible inventory matches. Columns include order number, supplier line ID, SKU, part description, quantity purchased, units per pack and supplier status. | 51 |
| [ ] | Review/confirm, already-imported, retry-preview and successful line-count receipts are distinct states. Import records the purchase without increasing stock. “Receive or reconcile in browser” is the explicit external handoff. Availability depends on organization, permissions and server support. | 50, 51 |

### 17 Documents and notes

[documents_page.dart](../../mobile/lib/features/documents/documents_page.dart), [notes_editor_page.dart](../../mobile/lib/features/documents/notes_editor_page.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Browse/search documents and notes, filter notes, PDFs, images or other files, and open a record. “Add document” offers New note and Upload file. In this library an unsupported file or video gives feedback. | 52 |
| [ ] | Notes have an editor, save, empty-note validation and an unsaved-draft choice on failure. Documents can open in an appropriate viewer; photos have an unavailable state. The actions menu offers Open, Rename, Summarize, Link to item, Remove link and Delete where applicable. | 52 |
| [ ] | “Link to inventory item” has its own item search, result selection, retry and no-match state. Summarize opens a separate summary. Delete asks for confirmation. An item’s own document area supports adding supporting photos/PDFs; attaching a source to chat serves a different purpose. | 52 |

### 18 Shared Spaces, invitation links and membership

[share_space_sheet.dart](../../mobile/lib/features/sharing/share_space_sheet.dart), [review_invitation_page.dart](../../mobile/lib/features/sharing/review_invitation_page.dart), [invitation_navigation.dart](../../mobile/lib/features/sharing/invitation_navigation.dart), [shared_inventory_page.dart](../../mobile/lib/features/sharing/shared_inventory_page.dart), [space_members_page.dart](../../mobile/lib/features/sharing/space_members_page.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Share sheet → choose View only or Can edit → create an invitation. Active invitations expose a link and code, Copy link, system Share link, and Stop sharing with confirmation. The sheet can also review an incoming invite or open joined Spaces. | 42 |
| [ ] | “Review invitation” accepts a FindEZ URL or a 6- or 12-character code. Where necessary it asks whether the invitation is for a Workspace or Shared Space. The legacy Join a Space field expects a six-character code. | 43 |
| [ ] | The invitation preview identifies the destination, inviter and access where supplied. Depending on invitation type/state it offers Join, Accept/Decline, Not now, Open if already a member, or retry. Pending, expired, wrong account, revoked and inaccessible destinations need distinct handling. Opening a link alone does not accept it. | 43 |
| [ ] | A joined shared Space has its own item, Members, Checked Out and Activity views and restock access. Writable shares can expose add/edit/delete, photo upload, barcode scan and spreadsheet import. Members can inspect the people list and leave. Authorized owners can manage access or remove a member. | 41 |
| [ ] | The shared-inventory tools also expose Projects → Build Readiness / Project Kits in the applicable view. Joining a personal Space grants the specified access to that Space; organization and workspace administration use their own access model. | 41, 54, 55 |

### 19 People, organizations, workspaces and permissions

[hierarchy_page.dart](../../mobile/lib/features/workspaces/hierarchy_page.dart), [workspace_home.dart](../../mobile/lib/features/workspaces/workspace_home.dart), [inventory_context_host.dart](../../mobile/lib/features/workspaces/inventory_context_host.dart), [resource_removal.dart](../../mobile/lib/features/workspaces/resource_removal.dart), [transfer_ownership.dart](../../mobile/lib/features/workspaces/transfer_ownership.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Personal is a private context. The shared hierarchy is organization → workspace → inventory → Space → item. Shared physical locations can also have a parent/child hierarchy and can be attached to an inventory. A Space is the physical location that people browse or scan into. | 53 |
| [ ] | The directory can show organizations, their workspaces, inventories, shared-with-me entries, People, Activity and access settings. Search changes with the level, such as search organizations, workspaces, inventories or people. Private/hidden and restricted inventories can have different visible entries. | 53 |
| [ ] | Organization owners/admins can see applicable actions for creation, rename, invitations, member roles, removal, transfer of ownership, deletion or leaving. Create a workspace, assign an organization member, inspect pending invitations, cancel an invitation, or invite by email and copy/share the invitation link or code if needed. | 53 |
| [ ] | Workspace management includes name, People and access, workspace roles, inventories, activity, physical locations, leave/delete and ownership transfer as authorized. Inventory management includes create/rename/delete, inherited workspace versus custom access, access assignments, directory visibility/description, and the ability to open the inventory. | 53 |
| [ ] | A restricted inventory can show Request viewer access, pending with Cancel request, or Check access. Administrators can approve or decline. Member rows can show role and available changes. Organization Member/Admin/Owner and inventory Viewer/Editor/Admin privileges describe different scopes. | 53 |
| [ ] | Management actions include moving a Space and its items to another inventory, attaching a shared location, or creating a nested physical location when exposed. Removal previews contents. Where supported the owner can select a destination to move contents, or explicitly delete contents. Certain destructive actions require typing the resource name. Transfer ownership selects an eligible person and confirms the named scope. | 53 |
| [ ] | If an account changes, access is revoked, an inventory moves, or a previously selected place disappears, the route can ask the user to retry, choose another inventory or reopen the invitation. | 53 |

### 20 Projects, BOMs and reservations

[project_kits_page.dart](../../mobile/lib/features/scan/project_kits_page.dart), [bom_readiness_page.dart](../../mobile/lib/features/scan/bom_readiness_page.dart), [chat_context_picker.dart](../../mobile/lib/features/chat/chat_context_picker.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Build Readiness imports a bill of materials for the selected inventory/Space, maps its rows and checks available stock. The result distinguishes required, available, missing and possible matches, with copy/export shortages. | 34 |
| [ ] | “Project Kits” lists saved kits and an empty state. New Project → enter project name → Choose BOM (.xlsx or CSV). Creating a kit tracks readiness over time. | 54 |
| [ ] | Project detail shows readiness percentage and location, requirement lines, available/required amounts and missing parts. Refresh, Copy Missing, Reserve Available and Release are available as applicable. Viewers can inspect; editors can change reservations. Release confirmation explains that other projects can use the parts again. Delete project kit asks for confirmation and preserves inventory. | 55 |
| [ ] | A project chosen as chat context gives the assistant a source. A project returned as a resource link opens kit detail. | 21, 23, 55 |

### 21 Notifications, phone delivery and announcements

[notifications_page.dart](../../mobile/lib/features/notifications/notifications_page.dart), [notification_preferences.dart](../../mobile/lib/features/notifications/notification_preferences.dart), [native_notifications.dart](../../mobile/lib/features/notifications/native_notifications.dart), [announcement_host.dart](../../mobile/lib/features/announcements/announcement_host.dart), [plan_widgets.dart](../../mobile/lib/features/profile/plan_widgets.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Notification center has an unread badge, list, read/unread state, open a supported destination, dismiss one, mark all as read, clear notifications and refresh. Invitations can open invitation review. Inventory notices can route into the relevant stock, review or capture flow when the referenced resource is available. | 19 |
| [ ] | Phone alerts have enable/permission-denied/system Settings states and a test notification action where available. iPhone permission and the account’s notification preferences are separate. | 19, 57 |
| [ ] | “Notification preferences” includes phone alerts, in-app notifications, inventory alerts, daily inventory update, inventory discoveries, weekly inventory insights, photo review reminders and additional quick-action reminders where supported. The preferences also cover time zone, quiet hours start/end, temporarily pausing/resuming alerts, and whether to show details on the lock screen. Some controls depend on the server configuration. | 57 |
| [ ] | Account announcements can appear as a welcome sheet, “What’s new” notice or dismissible banner at a suitable break in navigation. Some include a capture action or plan/access information. “Your plan” can show included features and current access versus the Free plan. | 11, 17, 58 |

### 22 Profile, account settings, appearance and memory

[native_account_menu.dart](../../mobile/lib/features/profile/native_account_menu.dart), [profile_editor_page.dart](../../mobile/lib/features/profile/profile_editor_page.dart), [appearance_settings.dart](../../mobile/lib/features/profile/appearance_settings.dart), [memory_page.dart](../../mobile/lib/features/profile/memory_page.dart), [settings_page.dart](../../mobile/lib/features/profile/settings_page.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | The native iPhone Settings sheet starts with the profile, Notifications, World and Chat history. The plan/access row shows the current plan or an option to load it. The normal sheet exposes account access information. The older paid-plan promotion is disabled. | 56, 58 |
| [ ] | Edit profile includes display name, profile image, avatar color and optional collaboration details such as organization/team, role and contact email. An image can be selected, cropped with pinch/drag and zoom/reset, replaced or removed. Leaving with pending edits asks whether to discard them. | 56 |
| [ ] | Appearance offers System / Light / Dark and Small / Default / Large / Larger text. Text also follows phone accessibility scaling. The current app uses iOS system text and display typography. The logo is a branded wordmark. | 56 |
| [ ] | “Personalization and memory” includes enable/disable personalization, answer length and format, saved preferences, private aliases for saved locations, and legacy unverified memory where present. Set or forget an alias, export/copy the memory JSON, or confirm forgetting personalization. Turning personalization off keeps its settings. Forgetting it leaves chats and inventory intact. | 56 |
| [ ] | Scanning preferences include Confirm before saving. Community opens Discord. Send feedback and Report a problem open an email draft. Privacy Policy and Terms of Service have their own views. Sign out ends the session. Delete account is a separate destructive confirmation. | 56 |

### 23 World, the landscape interactive view

[findez_world_page.dart](../../mobile/lib/features/world/findez_world_page.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | Opening World rotates into landscape, shows a loading/rotation prompt, then displays a signed-in, embedded FindEZ web experience. It has close, failed-connection/retry and session-changed states. Its interior can change separately from the TestFlight binary. | 59 |
| [ ] | The companion World implementation has Explore, Find it, Build and Menu. Choose a Space, browse its storage areas, search contents by name/category, look up a physical item, see quantity, place and stock status, and view unassigned items. | 59 |
| [ ] | Room/build tools cover cursor selection, adding storage areas, placing/turning/copying/removing pieces, undo/redo, room tools and moving items between storage areas. Item and storage forms have their own name, quantity, type and location controls as applicable. Access limits available edits. | 59 |
| [ ] | Space mission, quests/rewards, levels, unlocks and collection appear in World. Find it includes Count it and Where is it? activities, location practice, round results and leaderboard states. The mission explains its five-saved-item unlock. World also has a help/tour, room overview and sharing/link controls. These are embedded screens, not portrait navigation tabs. | 59 |

### 24 Older or alternate screens present in the project

[main_shell.dart](../../mobile/lib/features/shell/main_shell.dart), [scan_page.dart](../../mobile/lib/features/scan/scan_page.dart), [teams_page.dart](../../mobile/lib/features/teams/teams_page.dart), [home_page.dart](../../mobile/lib/features/home/home_page.dart), [activity_page.dart](../../mobile/lib/features/activity/activity_page.dart)

| Verified in v2 | Existing capability | Destination |
|---|---|---|
| [ ] | An older shell contains Home, Capture/Scan, Ask, Find/Inventory and Teams routes, an alternative profile hub and a guided tour. The current launch route mounts the redesigned shell. In build 281, Teams and Capture have no dedicated bottom tabs. | Retained routes |
| [ ] | The older Teams module includes create/join a team by code, team category or custom category, team Spaces, attach an existing Space, team board, people, documents and activity. Its board supports tasks, part requests and checklists, priority, assignee and To do / In progress / Completed states. Team management includes invite link/email/code, reset code, roles, remove member, leave/delete team and shared files. It is distinct from today’s organization People directory. | Retained routes |
| [ ] | Other retained views include a Command Center activity/insights page (totals, categories, most-used location, low stock, possible duplicates, unused and recent records), an older Team Sharing manager, alternative onboarding/welcome/tour screens, separate Settings/profile layouts and a planned plans catalog. A screen existing in the repository alone does not place it in today’s main navigation. | Retained routes |
| [ ] | Some retained components do have current callers. Examples are the scanner reached from chat, the shared-Space tools, the dashboard behind Inventory overview and account controls reached via a directory. Their current entry points are described above. | Retained routes |
| [ ] | Desktop CAD authoring and landing-page demonstrations are separate products/surfaces. Mobile does have parts-list import, project readiness and manufacturer compatibility as described above. | Retained routes |

## Needs backend

The deployed organization directory returns item totals per inventory. It does not include organization-wide counts for low stock, active checkouts, or restock plans. Home links to the scoped overview for details. A compact authorized summary response would let Home show those totals without loading each inventory separately.

Space preservation requires no backend change. Existing onboarding answers use account-bound, free-form user metadata. The new questions can use this same mobile persistence and sync path.

## Verification

The supplied prototype opened all 59 indexed screens in both appearances in Chrome without a JavaScript exception. These are reference screens. Simulator acceptance of the redesigned production app is tracked separately.

### Mobile checks

- The iPhone 17 Pro simulator passed 45 Home and navigation cases with disposable accounts and inventory. Four profiles cover a product brand using Shopify exports, a robotics team using a spreadsheet, an empty home inventory, and a stocked warehouse. Each has a light and a dark capture of Home and its first conversation. The stocked warehouse opens its regular inventory conversation. [Simulator captures](verification/)
- Two additional tests used actual UIKit components. They checked the blur at both scrolling edges in light and dark and opened the account circle’s menu. The fixture navigation tests use Flutter substitutes for native menus. Physical-device VoiceOver and performance checks are pending.
- Flutter analysis passed. The full mobile suite passed 1,497 tests with one skip. Another 85 simulator checks passed across the Space directory and its actions, item details, onboarding and appearance. The printed-label scanner regression covers an unresolved label, a retry, and returning to the scanner without a write.
- The suite covers retaining a saved sign-in after cancelling sign-out, keeping sample inventory unsaved on cancellation, and retaining Space identities across directories and refreshes. A returning account can open another empty organization and get its own first-visit welcome once. Personal keeps its pre-upgrade welcome preference. Durable API writes are pending on a staging service with its own authentication and storage.
- The shared VM has a restored QA database with Docker networking disabled. A read-only query found 25 saved Spaces, four without ID-linked items, and 336 items whose location is stored by name alone. This describes the QA copy. The inspected host has one running Supabase authentication stack, and no separate staging API configuration was found.
- The complete two-device, text-size, and per-screen acceptance matrix is still open. Outstanding design work includes detailed alert counts and the remaining secondary-screen comparisons. The release baseline is 1.1.7 (284).

### Space membership, Home shortcuts, and accessible history

- Location-only items now remain visible after a photo save, barcode save, spreadsheet import, and Space refresh. When a record has a Space ID, it stays with that ID even if another Space has the same name. The directory, overview links, and label picker accept both saved identifier spellings. Label tests print a saved-ID record and a legacy record together while excluding an identically named location with a different ID.
- On a stocked Home screen, the selected onboarding goal determines the second suggestion. Low-stock alerts open the selected writable Space with Needs attention and Low quantity selected. Loan tracking opens the chosen inventory's tracker. The duplicate-purchase shortcut opens an editable chat draft. Opening the draft sends no chat message and changes no inventory.
- Flutter layout checks covered Home and chat-history recovery at 375 × 667 and 440 × 956 logical points, in light and dark, with all four app text sizes and two system scale factors. At the largest combination the history error message pushed Retry outside its available space. The recovery message and button now scroll together.
- Flutter analysis passed. The full suite passed 1,516 tests with one skip. The layout checks cover 32 combinations on the Flutter test renderer. The iPhone SE simulator booted, but free Mac storage dropped below 1 GiB before app installation, so the new empty simulator was removed. Full simulator acceptance on the SE and 16 Pro Max is pending.
- The shared VM still has a network-isolated QA database. The staging API configuration was absent on the shared host when checked. Durable end-to-end writes and a v2 TestFlight upload remain pending.


### Internal build 285

The FindEZ title in the main inventory chat opens a UIKit menu with Chat history, New chat, Inventory overview, and Connections. The account circle and scrolling edges use their existing UIKit controls. The avatar in the title animates while a response is in progress and uses its still image when Reduce Motion is enabled. The existing app font settings also apply to the title.

The navigation regression opens all four menu actions from the chat, checks that a draft survives visiting History, choosing a Space for overview, and visiting Connections, then verifies that New chat clears it. The full Flutter suite passed 1,517 tests with one skip. Static analysis found no issues.

The owner approved an internal TestFlight build after focused checks on the iPhone SE (3rd generation) and iPhone 16 Pro Max simulators. The full 59-screen walkthrough, VoiceOver and performance on physical hardware, and live scan/save/chat verification remain open. Simulator tests used disposable fixtures.

Each simulator passed all 24 focused checks. These covered native blur and the account circle in light and dark, Home and chat-history layout at four app text sizes and two system scales, the three stock actions, chat title navigation, saved sign-in recovery, and test-notification feedback. The navigation and notification fixtures use disposable data and simulated service replies.

## Secondary screens after build 287

The December 9 revised brief applies to the destinations outside Home. The supplied prototype index opened all 59 entries in each appearance. Its four Home reference images are excluded from visual redesign acceptance.

| Screen or route | Change and verification |
|---|---|
| 05 Password recovery, 07 Verify email | Recovery uses the floating back control and scrollable title. Verification uses a centered bubble and theme text roles. Existing password validation, confirmation, resend and change-address flows stay available. |
| 28 Space extraction, 33 Spreadsheet import, 34 Parts-list review | Scrolling titles clear floating controls. The import uploader keeps its existing back-navigation lock. |
| 30 Barcode scanner | The live camera fills the viewport behind a framing guide and floating Back button. An unrecognized barcode offers Scan Product Label, Enter details manually and Cancel in a UIKit action sheet. The existing lookup and active Space determine the destination. |
| 35 Inventory-specific Space list, 43 Review invitation, Team Sharing, Inventory access | Floating controls use the existing route callbacks. Saved Space IDs, empty Space rows, permissions and account scoping still come from the original services. The inventory-specific list is a separate route from the main Spaces tab. |
| 46 Restock planner | The To buy, On order and Tracked stock segments select views of the same saved plan. Moving an entry between lists follows the entry. On iOS, the item options and removal confirmation use UIKit. The native number field accepts only a count in the existing range. |
| 47 Check-out tracker, 48 Print labels | Tracker and label selection use the same secondary-page presentation. Loan deadlines display a local date and time. Near-term and overdue loans use the theme’s attention and error colors. Scope, QR payloads, printing and loan mutations use their existing implementation. |
| 52 Documents and notes | Add and document actions use iOS menus. Rename and delete use native alerts. Editing options follow the original permission checks. |
| 54 Project kits, 55 Project detail | Scrollable titles, a retry action, a readiness ring based on the existing summary, and native release and delete confirmations. |

The screenshot walkthrough opens ten routes, captures light and dark, and exercises Back on each. Its fixtures contain a saved empty Space, a parts list, a loan, a document and a project kit. It uses the same Flutter screen classes as the app. It does not exercise live backend writes. The [SE screenshots](verification/secondary-se/) and [Pro Max screenshots](verification/secondary-max/) cover routes 05, 33, 34, the inventory-specific route for 35, 43, 46, 47, 52, 54 and 55. The native alert keyboard and external providers require separate interaction checks.

Static analysis passed. The mobile suite passed 1,523 tests with one skip. The four compact Documents layout cases also passed on the Pro Max simulator at 320 logical points with 1.0 and 2.6 text scaling in both appearances. These checks use a logical viewport and synthetic data.

The four [inventory profiles](verification/profiles/) now also cover the Spaces directory and opening a saved empty Space. The same Space identifier opens after navigating from the directory. The detail keeps its organization’s bin illustration and vocabulary. All eight profile cases passed in light and dark on the Pro Max simulator and Flutter test renderer. The Pro Max also passed the document, restock and organization interaction checks after correcting the narrow simulated viewports. On the SE, 50 focused tests passed and one host-only linker-source check was skipped. Two more SE checks passed for native edge blur and the account control.

The owner approved internal build 288 after focused verification. The full per-screen comparison, accessibility matrix, physical-device VoiceOver and performance, and authenticated staging scan, save and chat checks remain open.

## Build 290 Add sheet and chat

The center Add button presents a UIKit page sheet on iOS. The system owns its backdrop, grabber and dismissal. The three rows use the existing themed inventory artwork and return the selected action to the calling screen.

The inbox transcript groups messages by local date. FindEZ replies have a rounded background, an expandable source list and separate stock rows when the response includes inventory results. Clarifying choices appear inline. The composer includes a camera shortcut and uses “Talk to your inventory” in the inbox. Releasing a voice recording starts transcription and gives the user time to edit or cancel before sending. The native attachment sheet groups actions under Attach, Inventory tools and Add context according to the current chat’s permissions.

Focused UIKit checks on an iPhone SE (3rd generation) in light mode and an iPhone 17 Pro Max in dark mode selected each Add action, dismissed the sheet by dragging, opened a fixture conversation and opened Add to chat. The camera and voice checks used a test picker and recorder. Live camera, microphone and backend acceptance remain pending.
