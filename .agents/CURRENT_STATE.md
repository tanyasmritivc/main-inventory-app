## December 16 · Home chat button spacing, build 325

The primary chat row uses an 18-point gap between the FindEZ mark and its text in the native and Flutter layouts.

## December 16 · Medium titles and Regular body, build 324

The Flutter interface and native iPhone views use two text weights at their existing sizes. Home uses Medium for the FindEZ heading, suggestion titles and conversations, and Regular for section labels and supporting text.

## December 16 · Home tap feedback, build 323

Home suggestions and chat rows open without a pressed background. The iOS inbox still uses its native row selection and swipe actions.

## December 16 · SF Pro Light, build 322

The shared Flutter theme, chat Markdown, onboarding and app-owned UIKit views use light-weight system typography. Printed label templates retain their document formatting.

## December 16 · Draft Space picker, build 319

Text drafts with destination suggestions use a single Choose a Space action. Its reply sheet offers suggested destinations, a custom reply, and access to the full Space directory.

## December 16 · Chat inventory links, build 318

Inventory breakdowns in iPhone chat can open current saved matches. Spreadsheet breakdowns with a named column match its imported values. Choosing a record opens the existing item detail view.

## December 15 · Space controls and chat questions, build 316

Space detail groups Notifications, Add and More on one UIKit glass capsule. Home and Spaces use the same heading style and leading inset. The launch animation shows the mark alone. New structured questions open a reply sheet in Home and contextual chat, with choices and a custom text field.

## December 15 · iPhone navigation, scan review and sign-in, build 311

The iPhone Spaces tab shows a plain heading above the directory and a centered native plus for creating another Space. Inside a Space, separate UIKit buttons open notifications, add and options. The Ask header enlarges the brand mark. Scan progress uses a larger animated bin, review opens with the actions above the items, and Save shows progress inside the button. The duplicate prompt lists matching records. The photo sign-in page uses a smaller headline without the explanatory paragraph.

## December 15 · Chat capture ownership, build 310

Capture cards stay with the reply that created them. Later replies carrying an older draft snapshot preserve the saved receipt.

## December 15 · Auto Extract receipt, build 309

Photo review shows a compact item list and one destination selector. Completing a save displays confirmed counts and keeps a receipt in chat. Rows sent to Review are identified separately.

## December 15 · Staged iPhone updates, build 308

Build 308 combines the returning sign-in photos with the staged Ask home and Spaces header layouts, haptics, themed links, item-detail footer spacing and saved-draft handling.

## December 15 · Returning iPhone sign-in, build 307

The returning sign-in screen shows four labeled workshop photos. Reduce Motion keeps the first photo still. More options opens the existing email account and recovery flows. The new layout is limited to the returning iPhone entry point.

## December 14 · Regular-weight Ask headings, build 306

The item count and suggested actions share the regular display typeface. Suggested actions retain their smaller title size and heading semantics.

## December 14 · Mobile Ask home, build 305

The item count and suggestion titles use semibold, accessible headings. Home omits the setup progress indicator and footer links. Recent chat rows have more vertical room and inset dividers. Inventory overview still opens from the summary card, and chat history is available in chat options. Verified the 320-item layout on an iPhone 16e simulator. Flutter analysis passed and the full suite passed with one skip.

## December 10 · Black iPhone launch screen, build 304

The native launch and animated splash use black in both appearances. The existing focus and fade animation reveals the regular-weight FindEZ wordmark. Flutter analysis and the light/dark splash tests passed. The animation was checked on an iPhone 17 Pro simulator.

## December 10 · Workspace handoff, build 303

Home and primary chat share the active workspace’s recent import, visible destination and goal. Home can reopen an unfinished review from another conversation. Suggestions follow the selected goal and support “Show less like this”. Confirmed photo, spreadsheet and text captures count toward their own setup steps. Stocktakes record the stable destination Space ID for cross-device receipt lookup.

Flutter analysis passed. The full suite passed 1,531 tests with one skip. Build 303 launched on iPhone 17 Pro Simulator and showed a pending draft. Release verification checked 34 signed device executables in both the archive and IPA.

## December 10 · Goal-based personalization, build 302

The mobile signup flow asks for a goal and item type. Only the counts path asks about an existing list. The primary FindEZ chat uses the person's goal and visible inventory for its introduction and follow-up questions. Home gives an unfinished chat draft or a recent accessible spreadsheet destination priority over setup suggestions. Spaces → More → Personalize FindEZ changes the person's focus for that organization via the existing account metadata store.

Flutter analysis passed. Onboarding, Home, conversation and capture receipt tests passed, and the signed-in Home screen was verified on iPhone 17 Pro Simulator.

## December 10 · Space action capsule, scan artwork and chat tables, build 301

Space notifications, add and options share a rounded toolbar group. The iPhone scan progress screen reuses the Home bin artwork when there is vertical space, with a still image for Reduce Motion. The chat composer relies on its existing activity control during photo picking. Markdown tables use content-sized columns and horizontal scrolling, with a maximum column width for long descriptions.

Static analysis and 157 focused widget tests passed. The native scan integration test passed on iPhone 17 Pro Simulator with the sample workbench photo, including Reduce Motion and scan completion.

## December 10 · Home conversations and full-screen Space scrolling, build 300

Home conversations use a 20-point leading inset, 36-point avatars, compact rows and one-line previews at standard text sizes. Native iOS rows keep their swipe actions. On Space detail the toolbar scrolls away with the rest of the header. Items extend behind a full-width UIKit material at the status bar. The floating tabs and fading scroll indicator remain available. Verified Home and a scrolled Sample Workshop on iPhone 17 Pro Simulator. Static analysis and 81 targeted tests passed.

## December 10 · Restore default text size, build 299

The app-wide Default setting again scales system text by 1.04. Home uses its earlier item-count and suggestion-title sizes with the wider cards. The Space header still scrolls with the list. All 101 targeted appearance, Home and Space scrolling tests passed.

## December 10 · Space detail header and scrolling, build 298

The detail screen keeps a slim navigation toolbar visible. The title, counts, segments and search scroll away with the items. Orders and Projects are in Space options, and categories are in Sort and filter. A thin Cupertino scroll indicator follows vertical scrolling on iOS. The iPhone 17 Pro simulator displayed the updated Sample Workshop screen. Static analysis and 46 targeted tests passed, including small reverse drags, indicator fade and tab changes in light and dark appearances.

## December 10 · Home typography and spreadsheet stock counts, build 297

Home uses 10-point side margins and a larger item count and suggestion titles. Default app text scaling is 1.12 and continues to compose with the system setting. The iPhone stock-count importer sends the sheet to the authorized destination and applies explicit quantities to matched items. A blank or indeterminate count preserves an existing quantity. Legacy clients retain their original import endpoint.

The new API route was deployed without a schema change. Nineteen backend checks passed. A local dry run with the 295-row Fastener workbook matched all 295 legacy rows on reimport, including two rows sharing a part number, and preserved 65 unspecified or approximate counts. Home was verified on iPhone 17 Pro Simulator. The web source in this checkout also points its two direct upload callers to the stock-count route. The live web Space picker uses a separate resumable connector.

## December 10 · Assistant shortcuts and import receipts, build 296

The iPhone Spaces directory opens closer to the toolbar. Ask from a Space opens the account and organization’s main assistant thread. Successful spreadsheet imports keep an actionable receipt on this device for that assistant. The first text follow-up can send the confirmed count and destination as receipt evidence. Scan review presents an iOS system sheet and keeps the existing draft, editing and save paths. Signup email fields follow appearance. Home identifies photo, sheet and chat as the three ways to add items.

Static analysis and 162 targeted tests passed. On iPhone 17 Pro Simulator, entering FindEZ from Sample Workshop returned the correct two out-of-stock items on the first send. Dragging inside the response table scrolled the conversation. The streaming fade now handles composited children safely. App Store Connect had no December 10 crash feedback at the time of verification, so the reported physical-device crash remains unconfirmed.

## December 10 · Space tab motion, build 295

Space detail keeps the title, actions, counts and segmented control in a shared vertically scrolling header. Only the results page slides horizontally. Tapping either segment and swiping between pages use the same pager. The iPhone 17 Pro simulator verified the header bounds during both directions of motion in light and dark appearance, along with header reveal and lazy list scrolling. The iPhone 17 Pro Max simulator verified row swipes and the low-quantity filter.

## December 10 · Spaces and item screens, build 294

The iPhone directory, individual Space, shared inventory and item sheet now use the supplied v2 layouts. Directory preview reads use the authorized inventory client. The simulator walkthrough opened an existing Space and item without editing inventory.

## December 9 · Native account circle, build 284

The top-right Ask account switcher now uses a circular UIKit button with the current organization initial and native loading indicator. It follows the app appearance and opens the existing organization and profile menu.

## December 9 · Dark-mode scrolling material, build 283

The iPhone header and footer now tint their native material with the dark page’s canvas color. The edge test samples both a charcoal surface and high-contrast stock rows to check brightness, translucency, and blur in both appearances.

## December 9 · Native iPhone scrolling material, build 282

iPhone scroll chrome uses a UIKit visual effect behind the existing controls. Both edges follow the app appearance and the system Reduce Transparency setting. The simulator regression in `mobile/integration_test/native_scroll_material_test.dart` compares rendered contrast at both edges to the center and exercises taps and scrolling in both appearances.

## December 5 · iOS camera dismissal, build 278

Apple's Photos picker can attach after the native presentation call returns. Build 277 could report a cancellation before the picker appeared, leaving it over FindEZ. Build 278 waits for presentation and dismissal before completing the request or accepting a new one. An iPad simulator reproduced the issue on 277 and verified immediate cancellation and reopening on 278. The spreadsheet picker test fixture now uses synchronous assertions inside its asynchronous callback.

App Store Connect processed 278 and marked it Ready for Review. It is in both internal TestFlight groups. Public submission and physical acceptance are pending. See the [release audit](../docs/plans/mobile278-release-audit.md).

Run the hardware checks in [the build 278 TestFlight checklist](../docs/plans/mobile278-testflight.md). The simulator cannot verify optical capture or physical flash.

## December 4 · Native iPhone photo camera, build 277

FindEZ opens the system photo camera for inventory capture and Ask attachments. Apple’s shutter and Retake controls handle still photos. On cameras with flash, the system picker starts in Auto. The camera overlay provides Photos and Scan barcode. The live barcode view keeps its photo shutter and offers the flash modes supported by the active camera. Confirm physical flash firing and return from both capture modes on an iPhone.

## December 4 · Ask item save receipts, iOS 1.1.6 (276)

Creating a destination from the item-save flow now binds the selected draft to the returned Space and submits the items. Ask keeps the draft visible until the server confirms the item write. A completed save shows the destination and item details. An unconfirmed save offers retry on the same draft. Capture-only chat messages can render their draft or receipt without an assistant text reply.

The Ask regression test covers creating a Space, failing the item write, retrying without creating another Space, and displaying the final receipt. Isolated API checks verified that a saved item could be read back in the newly created Space and that replaying the save produced one item. The paired iPhone was offline for this run.

## December 4 · Photo drafts and the Add menu, iOS 1.1.6 (275)

The center Add button and Start now open the same Auto extract, Spreadsheet and Chat menu. The photo draft editor has spaced fields, multiline notes and a keyboard-accessible update button. The draft destination sheet offers Create new Space to authorized members even when an organization has inventories but zero Spaces. It uses the returned Space and inventory IDs for saving.

Flutter analysis passed. The full suite passed 1,472 tests with one skip. The additional iPhone simulator run ran out of disk space during compilation. The paired physical device was offline.

## December 3 · Mobile onboarding and iOS spreadsheet destination, 1.1.6 (273)

Skip on any of the four onboarding questions opens account creation. Previous answers are retained and the remaining answers are cleared. Back returns to the question where Skip was tapped.

The iOS spreadsheet destination uses a UIKit page sheet with system text, grouped rows, an editable Space name, and navigation-bar Cancel and Save. Dart continues to resolve authorized destinations and import the spreadsheet. Flutter analysis passed and 1,465 tests passed with one skip. An isolated iPhone simulator UI test exercised name entry, saving with the keyboard open, selecting an existing Space, and canceling. The additional full-app Files picker simulator test could not build within available disk space.

## December 3 · Chat before the first Space, iOS 1.1.6 (271)

The Ask landing keeps its active text field when the keyboard opens or closes on the first-Space screen. Regression tests reproduced the lost input connection from both the field and Start now → Chat before the fix. Both paths now retain the draft after dismissing and reopening the keyboard, send one request, and display a mocked reply. Flutter analysis and all 52 focused tests passed. Apple validated the signed build. The isolated QA copy installed on the paired iPhone. Typing on the physical device remains unverified.

## December 3 · Spreadsheet destination sheet, iOS 1.1.6 (270)

The import sheet strips generated transfer IDs from displayed filenames, suggests a Space name within the API’s 100-code-point limit and checks user edits before submission. The compact layout hides the redundant creation row for a first Space and keeps Save and Cancel above the keyboard. The matching Fastener workbook mapped all 295 rows locally. Analysis and 34 focused tests passed. The isolated release copy launched on the paired iPhone.

## December 3 · Direct mobile spreadsheet imports, iOS 1.1.6 (269)

First Space onboarding, inventory tools in Ask, Space imports, spreadsheet connections and iOS shared files use the direct import flow. After choosing a file, the user selects an editable Space or names a new one and taps Save once. A failed commit can resume the same import session. Save waits for the connector to confirm completion.

Flutter analysis passed. The full suite recorded 1,456 passes and one skip. The focused import and menu run passed all 23 tests, including the first-Space flow from the Spaces tab, cancel, create, existing Space and retry. The deployed parser processed synthetic 295-row CSV and XLSX files in memory. Build 269 launched on the paired iPhone under the isolated QA identifier. A signed-in production inventory write was outside these checks.

## December 3 · Label borders, dividers and title fields

The label editor can bind a title to an inventory field and add frames and dividers. The native preview and PDF painter honor the saved frame, divider geometry and line weight. Build 268 includes the shared editor. Flutter analysis and 11 focused label tests passed. Physical printer output remains unverified.

## December 3 · First Space creation button, iOS 1.1.6 (267)

The Spaces tab shows only **Start now** while the first-Space prompt is visible. The bottom **New space** button returns for users with creation permission as soon as the first Space exists, even when it contains zero items. Flutter analysis passed, all 63 focused tests passed, and Apple acknowledged the TestFlight upload.

## December 3 · iOS 1.1.6 (266) App Review preparation

App Store Connect processed build 266 and it is selected in the editable 1.1.6 draft. Public App Review submission is pending. The in-app scanners now open FindEZ item and Space labels, retain caller permissions and refresh inventory after an edit. The signed release runtime passed an isolated physical iPhone launch and sign-in navigation check, preserving the installed TestFlight build 263. See [the release audit](../docs/plans/mobile266-release-audit.md) for test coverage and device limits.

## December 2 · Mobile label editor and print settings, 1.1.6 (264)

Mobile uses the web editor and stores physical stock and printer margins in the template. The newest applicable item or Space assignment determines each selected item's layout. Batch printing refreshes assignments and renders one correctly sized PDF page per item. Apple acknowledged the TestFlight upload of build 264.

The Flutter suite passed 1,446 tests with one skipped. The paired iPhone acceptance harness saved and rotated the template and verified both item QR codes in the two-page 50 × 28.13 mm PDF. Physical printer output and Android device acceptance are pending.

## December 2 · Mobile email signup confirmation, 1.1.6 (263)

A signup requiring email verification opens a dedicated confirmation screen in both mobile signup flows. It shows the submitted address, supports resend and address correction, and lets the user return to sign in. Fifteen focused Flutter tests passed, including on-screen instructions and contrast in light and dark themes. Targeted static analysis passed. Physical iPhone acceptance is pending.

## December 1 · Open printed inventory labels in iOS build 262

Camera links on either FindEZ domain can open the labeled item or Space with the current account. Pending links wait for sign-in and the authenticated inventory navigator. A scoped label resolves the exact inventory through the existing API and uses its permissions. Focused Flutter regressions passed. Physical Camera acceptance remains pending because the paired iPhone was unavailable.

## December 1 · Mobile label workflow, 1.1.6 (261)

The mobile app bundles the web label designer from web commit `4638df8a`. Use for printing opens the printer and media chooser on the personal, Space, item and bin label screens. The chooser ranks Brother QL-820NWB and generic stock by design shape, accepts imported driver media and printable margins, and passes the selected dimensions to native printing. Personal Labels supports item and Space QR codes, batch selection and single-label PNG export.

Seven Flutter regression tests, phone-width WebKit editor initialization and save-to-print checks, and touch and keyboard gesture checks passed. Physical printing and Android device acceptance are pending.

## November 30 · Multiline label text in build 260

The editor and native print painter wrap text by word at its chosen size and width. Narrow boxes can split long words, and custom text preserves explicit line breaks. Native raster checks cover drawing the second line. Apple acknowledged the upload of 1.1.6 (260). Physical-device acceptance is pending.

## November 30 · Boxed editor restored in build 259

The mobile label editor matches the shared editor from build 256. Gesture and printing checks passed. Apple acknowledged the upload of 1.1.6 (259). Physical iPhone acceptance is pending.

## November 30 · Contextual label controls, build 258

The editor opens on the canvas. A field selection reveals editing tools, the Templates menu opens the library, and a separate save screen handles naming and assignments. Touch, WebKit geometry and mobile printing checks passed. Apple acknowledged the upload of 1.1.6 (258). Physical iPhone acceptance is pending.

## November 30 · Compact label editor, build 257

The shared label editor groups template settings, canvas controls, field editing and assignment in a responsive layout. Touch gesture and mobile printing tests passed. Apple acknowledged the TestFlight upload of 1.1.6 (257). Physical iPhone acceptance is pending.

## November 30 · Mobile label editor, build 256

The mobile label editor shares field gestures, history, zoom, field locking, multi-selection and preview controls with web. Space printing previews real item data and QR codes. Native output honors bold text. Apple acknowledged the upload of 1.1.6 (256). Physical iPhone acceptance is pending.

## November 30 · Saved label templates and printing

The mobile editor saves the layout and its selected assignment from one action. Space printing supports a one-time library template and reads current assignments before preparing the print job. Item assignments take precedence over the Space default.

## November 30 · Label shape previews

The mobile template editor scales the preview width and height together. WebKit geometry checks at desktop and phone widths cover switching, saving, and reopening landscape, square, and portrait templates.

## November 29 · Label templates

The native Space label picker and QR cards include the template maker. Mobile reads the same account-owned templates and assignments as web. The shared editor asset matches the web implementation. Build 253 includes custom PDF output for selected items.

## November 29 · Organization invitations

Build 252 adds Copy link and Share link to the invitation receipt and identifies the recipient field as the teammate’s email. Forty focused Flutter tests passed. Physical-device sharing remains unverified.

## November 28 · Open saved items after camera lookup

Build 251 opens a matched item directly from Ask, Space camera lookup, and the Scan tab. Ask uses the authorized organization resource route. Space and shared scans load the full saved record before presenting its detail sheet. The camera navigation regression covers a view-only inventory. The analyzer and 69 focused tests passed. Physical iPhone acceptance is pending.

## November 28 · Apple and Google signup on iPhone

Build 250 shows the existing eligibility and terms confirmation when someone chooses Apple or Google during signup. Agreeing opens the chosen provider immediately. The 23 focused signup and onboarding tests passed. Production accepts the signed app’s native client identifiers for both providers. A real-account signup on a physical iPhone remains unverified.

## November 28 · Configurable iOS label paper

Build 249 adds Print settings to item and bin label printing. The picker supports full sheets, label presets, and custom dimensions in inches or millimeters. The iPhone simulator produced the expected page counts and decodable item QR codes at four sizes. Physical printer acceptance is pending.

## November 28 · iOS label roll printing

Build 248 defaults to a 50 × 28.13 mm label roll. Each item gets one page with its QR and name. Full sheet retains the existing grid. Simulator checks verified page dimensions and counts for one and two items, and decoded every QR at 300 dpi. Physical Brother output still needs an on-device check.

## November 28 · Mobile Space scroll continuity

Build 247 uses one vertical viewport on each Space page. The returning header floats over the list so a visible item keeps its position when the gesture ends. Focused gesture checks cover slow drags and reversals in Items, Review and Low quantity.

## November 28 · Mobile Space scrolling header

Build 246 groups the Space title, tabs and current page controls into one floating header. It scrolls out with the list and returns on a reverse scroll within Items, Review and Low quantity.

## November 28 · Mobile Space detail pages

On the Items page, organization members can print labels and editors can import orders for the open Space. Swipe across to Review & low quantity or tap the tab. The review queue and low-quantity list are scoped to the open Space. Build 245 includes this mobile change.

## November 28 · Space label printing

Build 243 adds Print labels to the organization Spaces menu and Print item labels inside a Space. Members can select all records or individual items and use AirPrint. Build 244 presents the AirPrint sheet directly from Print. The job uses the organization preference when available and can save the changed printer when the system returns it after printing. Physical printer output requires a device and reachable printer.

## November 17 - Spaces counts and outlines, build 226 uploaded

Apple acknowledged delivery of FindEZ 1.1.5 (226), runtime source b69dfda4.
The shared Space card restores server-provided item counts and rounded outlines
in organization and inventory views, preserving view-only labels and actions.
Counts represent saved records, not summed physical units; unknown is not zero.

Analyzer clean; 1,404 full tests passed with one existing skip; 28 focused Spaces
checks and four iOS simulator checks passed. Light/dark screenshots inspected.
The initial IPA was rejected locally for a stale simulator objective_c framework;
clearing generated native caches and rebuilding passed all 33 archive/export
device executable checks, strict signatures, 27 privacy manifests and production
configuration. Apple validation passed before upload.
Delivery: e29d00ba-4034-4222-88c0-5f13594bd5f4.
Processing/tester availability pending and unpolled; physical iPhone acceptance
unverified. No Git push or public App Store submission.
Receipt: docs/plans/findez-spaces-mobile226-release.json.
Visual evidence: docs/plans/spaces226-visual/.

## November 17 - World Settings build 225 uploaded

Apple acknowledged delivery of FindEZ 1.1.5 (225), runtime source
25c6f847dc72672ca881757e429072b99a1f7598. World opens from the profile-photo
Settings panel in both native iOS and Flutter fallback menus; the Ask header
entry is removed. Existing landscape/portrait lifecycle and refresh remain.

The preparation script completed after granting Flutter SDK/build access outside
the sandbox. Analyzer passed with no issues; the full suite passed 1,399 tests
with one skip. Archive and export each passed strict signature checks and all 33
device executable checks; 27 privacy manifests, app/extension versions, production
configuration, fonts and World splash were verified. Apple validation passed.
Upload acknowledgment: 8570364b-7d5e-48e3-9b7f-2cb4c96b07e0.
Processing and tester availability remain pending/unpolled. Physical iPhone
acceptance remains unverified. No public App Store submission or Git push.
Receipt: docs/plans/findez-world-mobile225-release.json.

## November 16 — World landscape and pixel splash, build 224

World now requests landscape only and restores portrait on exit. A dark blue
native splash with pixel FIND world lettering remains until the trusted embedded
scene reports rendered readiness. Portrait fallback blocks play without destroying
the WebView. Existing session retirement, navigation restrictions, timeout and
retry behavior remain. Global app orientation and launch screen are unchanged.

The embedded web companion adds a compact mode toolbar, bottom Space/Storage/
Search/Add dock and scrollable Build, menu, storage and form panels. Desktop World
is unchanged. No inventory, membership or backend changes.

Full host Flutter suite passed; six focused World tests and analyzer passed.
Rendered native splash inspected. Embedded component layouts inspected at small
landscape and keyboard-height viewports; physical-device acceptance remains
unverified. Apple Transporter acknowledged delivery of 1.1.5 (224) on November 15 at
23:51 Pacific. Runtime source c4a5cddb. Verified 33 archive and 33 export iOS
device executables, strict signatures, 27 privacy manifests, production config
and the exact bundled pixel splash. Apple processing was pending at acknowledgment;
tester availability remains unverified and was not polled. Embedded layout is live
in web build fDtG2-4SynhFl-_6-B2nP, preserving 671 unrelated files. Receipt:
docs/plans/findez-world-mobile224-release.json. No push or public App Store submission.

## November 16 - FindEZ World beta uploaded

The World button opens the deployed visual inventory experience in a fullscreen
WebView. Existing canonical Spaces/items/bins and account permissions remain the
source of truth. Session credentials are handed to the exact trusted embedded
World page via postMessage after ready and on auth refresh, never in URLs or logs.
Account changes retire the view. World allows landscape and restores portrait on
close; the existing inventory refresh runs on return. Large accessibility text
places the World entry on a second header row.

Final host validation: 1,398 tests passed, one existing config-only skip; analyzer
clean. The organization-removal test expectations were updated to match the
already-existing delete-only UI; removal application code is unchanged. Web is
live and verified with the selected test account. Native keyboard/orientation,
real item create/return and physical-device acceptance remain unverified.

Apple Transporter acknowledged delivery of 1.1.5 (223) on November 15 at
22:30 Pacific. Source c04427c4 (World implementation 699bddc6); all 33 archive
and 33 export device executables, strict signatures, 27 privacy manifests and
production configuration passed. Version 1.1.4 was rejected as an already-approved
closed train; only the marketing version changed for the final package.
Processing was pending at acknowledgment; tester availability is unverified.
Exact requested What to Test text is saved locally; the API lookups for note publication had
no build record, so publishing that note is still pending. No processing poll.
No pushes or public App Store submission changes. Receipt:
docs/plans/findez-world-mobile-release.json.

## November 15 — Organisation/Space backend and web deployed

User explicitly authorized “deploy”, including migration 087. Final deployment:
`/home/ubuntu/findez-organisation-spaces-20261115/candidate-flag/frontend`,
build `SRUFmeKnudVt-0UsLgpCo`; API `/home/ubuntu/findez/backend`. The production
preservation assertions passed: all 64 people, existing 21 org memberships,
15 team memberships and their roles, all 25 Spaces and 2,294 items retained.
Organisation members receive read access to every Space; prior editing stays.

Final restored-database migration/replay, AI/setup retries, quotas, ownership,
account deletion, member departure/removal and authenticated RLS checks pass.
The restore retains production object ownership/ACLs; only isolated pg_net and
unavailable realtime/function-admin extension roles differ. The API overlay was
three-way merged with current production, preserving 173 unrelated API files and
483 unrelated web files, including enrichment. The merged candidate passes 92 API
and 31 web tests, in addition to prior full web/mobile tests and server build.
API, web and enrichment worker health pass. Signed-in Safari verifies existing
Space cards/items and switching organisations. No customer writes made by UI QA.

The first web build omitted a separately enabled public enrichment flag. Rebuilt
and activated with `NEXT_PUBLIC_INVENTORY_INTELLIGENCE=true`, now retained in the
private release env and our systemd override. A separate enrichment UI task is
cleared to layer its changes over this final source; preserve its later release.

Mobile 223 source is prepared (29c5ee1d). Signed archive failed with “No space left
on device”. Own failed Xcode outputs were cleaned; no Apple upload or App Store
change. Latest confirmed uploaded build is 222. Need adequate free local disk,
then build/validate/upload 223 using completed tests. Do not repeat completed host
checks without a code change. No Git pushes: standing prohibition on Vercel
previews still applies. See docs/plans/organisation-spaces-release-20261115.json.

## November 9: compact organization menu correction uploaded

Apple acknowledged TestFlight 1.1.3 (216), delivery
`471fcc9c-67ca-4b41-b20a-fdb229d2f735`. Runtime
`27bfcb067f1f579815e954993a35ea59f7333510`; all five CI jobs passed
(42771665647). PR381, branch `fix/compact-organization-menu-216`.

The user reported that build215's grouped native organization table had excessive
blank bands. The popover now uses a single plain native list with no empty section
spacing, regular 16-point system text, consistent icon alignment and content-sized
height. Existing choices/actions, other native sheets and all chat/scan logic stay
unchanged. The synthetic preview includes a long organization name.

All 1,375 Flutter tests passed with one existing skip; analysis clean. Native
simulator checks covered light/dark, long names, accessibility-large text,
organization/Personal selection, creation open/cancel, invitation navigation and
outside dismissal. No customer writes. Disposable simulator removed. Physical
TestFlight acceptance remains pending.

Signed package signatures, production configuration, 33 device executables in
both archive/export and 27 privacy manifests passed verification. Apple validation
and upload passed. Processing/tester availability are pending, not polled. Public
App Store submission is unchanged. Receipt: `docs/plans/mobile216-release.json`.

## November 9: native home and invitation polish uploaded

Apple acknowledged TestFlight 1.1.3 (215), delivery
`945383dc-03a9-4cd0-9d90-db359d79f667`. Runtime
`7fb721f3de8cd8c1a9f2ba020d73911630d0d626`; all five CI jobs passed
(42768479596). PR380, branch `fix/native-home-invitations-215`.

Organization selection now uses a UIKit popover with existing choices and actions.
Notification invitations use expanded native details with explicit acceptance.
Home text is brighter with shine; placeholder hints are smaller, gray and faster.
Explicit sign-in shows freshly verified Founders Access after any OS notification
permission prompt closes. It persists until gesture or accessibility dismissal;
manual plan viewing retains its existing controls. Backend permissions, chat
requests and extraction behavior are unchanged.

All 1,375 Flutter tests passed with one existing skip, and analysis was clean.
Light/dark iPhone simulator checks used synthetic fixtures, including invitation
acceptance and returning to Notifications. Outside-tap dismissal was inspected;
swipe dismissal has widget coverage. Physical OAuth, VoiceOver, push delivery and
final device acceptance remain unverified. Disposable simulator removed.

Signed production archive and export passed strict signatures, 33 device executable
checks each, 27 privacy manifests and production configuration verification.
Apple validation and upload passed. Processing and tester availability are pending,
not polled. Public App Store submission is unchanged. Receipt:
`docs/plans/mobile215-release.json`; details: `docs/plans/native-home215.md`.

## November 9: profile notification dot and Settings history uploaded

Apple acknowledged TestFlight 1.1.3 (214), delivery
`d6913e2c-9087-4b4d-b0c0-fc90c642fb86`. Runtime
`a095ad7efece3f42713c9d70027c98a2cef4bc35`; all five exact-commit CI jobs
passed (42763110311). PR379, branch `fix/profile-notification-history-214`.
The main Ask home bell and history shortcut are removed. Settings retains
Notifications and now includes Chat history. An unread dot appears on the profile
avatar and refreshes through existing notification polling, push and lifecycle
handling. Opening Settings does not mark notifications read.

All 1,370 mobile tests passed with one existing skip, 34 focused checks passed,
and analysis was clean. Native iPhone simulator checks covered light/dark headers
and Settings, history opening and conversation selection, notification inbox and
mark-all-read clearing the avatar dot. Physical build214 acceptance and actual
push delivery remain unverified. Disposable simulator removed.

Signed production archive/export passed strict signatures, 33 device executable
checks each, 27 privacy manifests and configuration verification. Apple validation
and upload passed. Apple rejected the original 1.1.2 package because that version
was already approved and its train closed; this update therefore uses 1.1.3.
Public availability of 1.1.2 was not checked. No public App Store submission was
changed for build214. Processing and tester availability are pending, not polled.
Receipt: `docs/plans/mobile214-release.json`; task and separate unresolved bulk
scan investigation: `docs/plans/profile-notification-history214.md`.

## November 8: App Store 1.1.2 build213 submitted with automatic release

The user explicitly authorized public App Review submission, supplied replacement
iPhone and iPad screenshots, requested dot bullets with no em or en dashes in forms,
and then authorized automatic release after approval. This supersedes the earlier
manual-release and preparation-only limits for this version.

Apple accepted submission `c31eb784-d23a-43a3-8419-5cf4e088b140` at
2026-11-09T03:57:28.356Z. Version1.1.2 and review submission are WAITING_FOR_REVIEW;
build213 is VALID and selected. Release type is AFTER_APPROVAL. Seven iPhone
1320x2868 images and seven iPad2064x2752 images from the supplied device ZIPs were
uploaded in numbered order; all14 processed COMPLETE with matching checksums.
The light ZIP's iPhone images have identical pixels to the device-specific ZIP.
Description, release notes and review guide were saved and verified without em or
en dashes or hyphen bullets. Review credentials and existing app declarations
were retained. No new binary or runtime change was needed.

This records submission, not approval or a live public release. Previous audit
limitations remain historical facts; no new physical-device acceptance is claimed.
Receipt: `docs/plans/mobile213-app-store-submission.json`. Private originals,
metadata backups, screenshots and detailed Apple receipts remain outside git in
`projects/findez-submission213-private/submission`.

## November 8 - Mobile audit and scan colors uploaded (PR377)

Apple acknowledged TestFlight 1.1.2 (213), delivery
`002b26d4-0960-4db9-9a8c-14b89e68818b`. Runtime `bfd5e112e49ff09beddc129e554c98531ca72b17`;
all five exact-commit CI jobs passed (42554623319). Native Add to chat and short
submenus omit Search options while retaining all actions. Native scan loading
blocks have a muted rose shimmer in both themes; only the light panel becomes
soft #EEF0F3. Dark panel, white photo sweep, progress, Steps/Stop, scan/chat requests
and draft/save behavior are unchanged.

1,368 host tests passed (one existing skip), analysis clean. Primary177,
extended171, responsive matrix210, source-menu8, welcome12, scan8 and Space-chat4
native cases passed. All nine onboarding and six note-layout cases passed after
correcting synthetic keyboard scaling in their fixtures; initial failures retained.
Light/dark native visuals inspected. Dedicated review access, inventory directory,
backend/database health and legal/support URLs passed read-only checks.

Signed archive/export verified production configuration, 33 device binaries each,
27 privacy manifests and strict signatures. Apple validation passed. Processing
and tester availability were not polled. Physical build212 smoke covered navigation,
Space contents and item details; final213 physical acceptance remains pending.

App Store 1.1.2 draft is PREPARE_FOR_SUBMISSION with MANUAL release, corrected review
notes, existing dedicated review credentials and staged release notes. Public
submission was not performed. Older listing navigation screenshots need updating;
final device OAuth/APNs/media/VoiceOver/background checks and privacy review remain
submission gates. No backend/web/database changes. Audit and repeatable commands:
`docs/plans/mobile-submission-20261108.md`; receipt `docs/plans/mobile213-release.json`.
Disposable audit simulator removed; original simulator and saved releases retained.

## November 8 - Scan tips and smoother composer uploaded (PR376)

Apple acknowledged TestFlight 1.1.2 (212), delivery `40d56690-6d26-4566-96ba-83c765119437`.
Runtime `27679f3991d01adc39c1c783dbc637f21e12505a`; all five exact-commit CI jobs passed
(run42545353412). Placeholder text reveals/erases continuously on display frames.
Active scans rotate ten useful product tips every eight seconds, reserving space
to prevent layout movement; screen readers retain stable tip text. The native
photo has a soft white sweep clipped to its rounded aspect-fit image. Motion
respects Reduce Motion and lifecycle. Processing, regions, real progress,
Steps/Stop, draft/edit/save and navigation are unchanged.

1,368 host tests passed with one existing skip; analysis clean. Fifteen focused
Flutter checks, eight UIKit scan cases and seven native composer/tip cases passed.
Native rotation, stable layout, sweep, reduced motion and disposal verified;
light/dark photo sweep screenshots inspected. First full run exposed an extra
reduced-motion frame in the Flutter tip switcher; fixed and full suite rerun.
Native background test fixture now waits without asking for a paused frame.

Signed archive/export verified production configuration, 33 device binaries each
and 27 privacy manifests. Processing/tester availability were not polled;
physical-device acceptance remains pending. No backend/web/API/database/public
App Store changes. Scope: docs/plans/scan-presentation212.md. Receipt:
docs/plans/mobile212-release.json.

## November 8 - Mobile launch audit fixes uploaded (PR375)

Apple acknowledged TestFlight 1.1.2 (211), delivery `cdcf906e-6c89-4750-b322-a936ae817bc7`.
Runtime `0ece44664f66bc9c456180c7d873fe48e061593f`; all five exact-commit CI jobs passed
(run42542851869). The resumed audit fixed Documents rename overflow with large
text/keyboard and an off-screen restock error. Rename content/actions scroll
together; that error now uses fixed bottom placement. Scan/chat behavior, native
scan shine and photo corners, palette and navigation timing match build210.

1,365 host tests passed, one existing skip, 65.90% line coverage; analysis clean.
Extended171 and primary177 native cases passed across initial runs and focused
replays. Initial failures were retained and all covered by passing replays.
Eight UIKit scan, four Space layout and fifteen contrast/layout cases passed;
light/dark visuals reviewed. Repeatable functional and physical-device cases:
docs/plans/mobile-launch-audit-20261108.md.

Signed archive/export verified production configuration, 33 device binaries each
and 27 privacy manifests. Processing and tester availability were not polled.
Physical OAuth, APNs, camera/microphone, background lifecycle and VoiceOver remain
unverified; this does not certify the app as bug-free or fully launch-ready.
No backend/web/database or public App Store changes. Receipt:
docs/plans/mobile211-release.json. Disposable audit simulator removed; user's
original simulator and saved releases retained.

## November 8 - Native scan polish uploaded (PR374); broad audit paused

User explicitly paused the complete mobile launch audit and cancelled the scan
revert before it was applied. Keep build209 native scan and navigation timing.
Build210 only adds a subtle diagonal shine to the three loading placeholders
and rounds the visible aspect-fit photo corners. Decorative animation respects
Reduce Motion and stops when inactive/detached. Scan behavior remains unchanged.

Apple acknowledged TestFlight 1.1.2 (210), delivery `a8998e95-9a99-4ad4-85d8-a752954342ee`.
Runtime `f4d888969ae977e726ac99c50f37cd50a46b75a9`; all five exact-commit CI jobs passed
(run42537573630), nine focused Flutter checks, six UIKit layout/lifecycle cases,
clean analysis and final native dark/light visual inspection. Manual checks
confirmed rounded photo, diagonal shine, overlays, Steps and Stop.

Signed archive/export verified production configuration, 33 device binaries each
and 27 privacy manifests. Processing/tester availability were not polled and
physical-device acceptance remains pending. The interrupted broad launch audit
is not a pass and must remain paused until the user resumes it. No backend, web,
request, save or public App Store changes. Receipt: docs/plans/mobile210-release.json.

## November 8 — Native scan progress and tab timing uploaded (PR373)

Apple acknowledged TestFlight 1.1.2 (209), delivery `9282a1de-61c3-4219-ba0e-d9f5b71e820c`.
Ask/Spaces selection now leads the page by 220 ms, with rapid taps, Add, world
changes and disposal cancelling obsolete navigation. Reduced motion bypasses
the lead. Active Auto Extract progress in chat and Spaces uses UIKit scroll,
progress, photo/region overlays, Steps and Stop. Requests, cancellation ownership,
Space destination and completed draft review/edit/save remain unchanged.

Runtime `bfa12c13774fb7035b4dc0d56282d9fa9b0bf0b2`. All five exact-commit CI jobs passed
(run42535411676); 1,363 Flutter tests / one existing skip and clean analysis.
Six native iOS tests passed across light/dark, normal/2.6x text/compact viewport,
including complete scroll-content geometry and disposal. Manual fixture checks
covered theme, photo/regions, Steps and Stop. Physical scrolling, VoiceOver,
keyboard, real scan and review/edit/save acceptance remain pending; desktop
scroll automation was inconclusive. No new provider speed claim is made.

Signed archive/export verified production configuration, 33 device binaries each
and 27 privacy manifests. Processing/tester availability were not polled. No web,
backend, database or public App Store submission changed.
Receipt: docs/plans/mobile209-release.json; scope: docs/plans/native-scan209.md.

## November 8 — Native chat source menu uploaded (PR372)

Apple acknowledged TestFlight 1.1.2 (208), delivery `f113e230-48c2-4a0b-a1cd-4050cee6082e`.
iPhone source options now use the existing UIKit grouped sheet, native search,
SF Symbols and navigation for Attach, Inventory tools and Add context. All eleven
existing action IDs and dismissal-before-dispatch behavior are preserved. Space
questions retain attachment-only restrictions. Non-iOS popup and main chat
behavior are unchanged. The separate crowded-scan backend recovery is PR371.

Runtime `1384e14b3bc1ae234e6fee5ff64a92818fc3e87e`. All five exact-commit CI jobs passed
(run42529791593); 1,362 Flutter tests / one existing skip and clean analysis.
Eight native simulator presentation/disposal tests passed. All eight screenshots
were inspected in light/dark. Manual native selections exercised all eleven IDs,
search, submenu Back, close, sheet expansion and restricted Space attachments.
Drag dismissal was not conclusively verified by desktop automation; physical
camera, photo/file-provider, barcode and swipe acceptance remain pending.
Signed archive/export verified production configuration, 33 device binaries each
and 27 privacy manifests. Processing/tester availability were not polled and no
public App Store submission was changed. Receipt: docs/plans/mobile208-release.json.

## November 8 — Reference light palette uploaded (PR370)

Apple acknowledged TestFlight 1.1.2 (207), delivery `aa8f2f11-860e-4d81-b2b4-6ae34eb6c393`.
Light colors match the supplied screenshots: #F6F7F9 canvas, white surfaces,
#202226 primary text, #70757D secondary text, #E6E8EC borders and #EEF0F3 soft
selections. Shared Flutter controls and native Settings/Notifications use the
palette. Layout, typography, behavior, dark mode, backend and web are unchanged.

Runtime `1c18ad4d49f0fcafe36c7a48f7604850e359ddda`. All five exact-commit CI jobs passed
(run 42526622012); 1,347 Flutter tests / 1 existing skip and clean analysis.
Nineteen native simulator checks passed; light/dark screenshots inspected,
including unobstructed native Settings and Founders Access on a clean simulator.
The Space search test submits the existing native Search action before checking
lazy rows, avoiding a keyboard-obscured assertion without changing app behavior.
Signed archive/export verified production configuration, 33 device binaries each
and 27 privacy manifests. Processing and tester availability were not polled;
physical iPhone acceptance remains pending. No public App Store submission.
Receipt: `docs/plans/mobile207-release.json`.

## November 8 — Overly crowded wording uploaded (PR369)

Apple acknowledged TestFlight 1.1.2 (206), delivery `a781679e-d074-4bcf-8fa3-79bf67e0e751`.
The shared notice now says “Overly crowded photos can take around 4 minutes.”
User-requested wording correction only; scan behavior unchanged.

Runtime `921bbfb9ca51ddddb92679e69c5db47347637360`. All five exact-commit CI jobs (42515744454),
1,347 Flutter tests / 1 existing skip, clean analysis and four native simulator
checks passed. Light/dark notice screenshots inspected. Signed archive/export
verified production settings, 33 device binaries each and 27 privacy manifests.
Processing and tester availability were not polled. Physical iPhone acceptance
pending. No public App Store submission. Receipt: `docs/plans/mobile206-release.json`.

## November 8 — Photo scan timing notice uploaded (PR369)

Apple acknowledged TestFlight 1.1.2 (205), delivery `9dc4936b-bf94-42bf-a41f-9fa37d6e0dd3`.
Runtime `be99348c32b1f2f2c21f663f94d8ebffcaa4b1dd`; all five exact-commit CI jobs passed in run
42513270916. Flutter: 1,347 passed / 1 existing skip; analysis clean. Four native
simulator checks and eight small-screen/large-text checks passed. Light/dark
progress screenshots inspected. Signed archive and export verified: production
configuration, 33 device binaries each and 27 privacy manifests. Processing and
tester availability were not polled. Physical iPhone acceptance remains pending.

Photo-scan choices and shared main/Space progress now say “Crowded photos can take
around 4 minutes.” Choices also suggest smaller groups for quicker results. Photo
source sheets scroll at large text sizes, keeping choices before explanatory copy.
No AI requests, saving, barcode or ordinary chat behavior changes. No public App
Store submission. Receipt: `docs/plans/mobile205-release.json`.

## November 7 — Space chat204 uploaded (PR360)

Apple acknowledged TestFlight 1.1.2 (204), delivery `0214c63e-ec28-4cf7-89ec-6fd538a1d815`. Runtime `54d706fd20bd030ff316bec932d83c54ea3d9f7c`; all five CI gates passed in run 42448114591. 1,347 Flutter tests passed / 1 existing skip, analysis clean, nine native iOS simulator checks passed. Signed archive/export verified device-only arm64, production configuration, 33 binaries each and 27 privacy manifests. Physical iPhone acceptance remains pending; processing and tester availability were not polled. No public App Store submission.

Contextual Ask uses the persistent Space ID/name and fresh Space-only records, with photo/file questions and no Auto Extract. Main chat and extraction remain unchanged. Companion backend runtime 1320b7cb is deployed healthy (PR359). Receipt: docs/plans/mobile204-release.json.

## November 7 - light-theme203 uploaded

Apple acknowledged TestFlight 1.1.2 (203), delivery d36695e4-04b5-4da8-9ae7-b24a994cc977. Runtime 1bda45645f51b0a97fe9d981234f0bca6e242d94, PR354. All five exact-commit CI jobs passed (42436247397), including 1,340 Flutter tests / 1 skip; analysis clean. Nineteen native simulator checks passed and light/dark screenshots were reviewed. Physical iPhone acceptance remains pending; processing/tester availability not polled.

Light theme uses #F6F8F9 canvas, white cards, softer neutral charcoal text and opaque readable separators/control outlines across Flutter and native Settings/Notifications. Dark styling and app behavior preserved. No web/backend/database or public App Store submission changes. Receipt: docs/plans/mobile203-release.json.

## November 7 - welcome201 uploaded

Apple acknowledged TestFlight 1.1.2 (201), delivery a6dba605-93b6-495a-b0da-db76b7cc1fe0. Runtime 6a4002d1, PR348. All five exact-commit CI jobs passed (42430591240). Processing and tester availability were not polled; physical iPhone OAuth/permission acceptance remains pending. Public App Store unchanged.

Google/Apple signup uses provider profile names; iOS permission choice precedes eligible welcome announcements; plan dismissal does not reopen Settings; compact #F6F8F9 text-only Space action pills. Main chat/extraction unchanged. Companion web provider signup is deployed in PR349. Receipt: docs/plans/mobile201-release.json.

## November 7 — signup and welcome201 verified

Owner: Codex, branch fix/signup-welcome201. Provider signup uses provider names; post-auth iOS notification consent precedes announcements; plan dismissal no longer reopens Settings; compact text-only Space action pills. Main chat/extraction unchanged. Flutter 1,336 pass / 1 skip, analysis clean, 16 native iOS simulator checks pass; four Space screenshots retained and dark/light inspected. Signing/upload pending.

## November 7 — repair200 uploaded

Apple acknowledged TestFlight 1.1.2 (200), delivery `97d95078-21f8-46f3-8c8a-65095b5faea6`. Runtime `57cc953d`, PR346. All five exact-commit CI jobs passed (42424952291). Processing and tester availability were not polled; physical iPhone acceptance remains pending. Public App Store unchanged.

Space photo extraction reuses main capture components with fixed destination. Inventory spreadsheets save directly without Review and retain original columns. Light backgrounds #F6F8F9 and raised surfaces white. Main chat/photo behavior protected. Companion backend PR345 and web PR347 are deployed; server disk has about 17 GB free. Receipt: docs/plans/mobile200-release.json.

## November 7 - Contextual chat build199 uploaded

Runtime `0f63e89e`, PR344, branch `fix/scoped-chat199`.
Contextual Ask reuses the main composer and answer rendering with a quieter scope
label, Cupertino sheet dismissal, cleaner icons and bottom safe-area spacing.
Space actions have a search-style Ask pill and separate white Review/Low quantity
pills. Context choices list actual Spaces and refresh/prune deleted selections
without deleting inventories. Photo history restores saved drafts and explicitly
opens empty failed scans; failed history loads preserve the current draft.
Main chat presentation, web, backend and database are unchanged.

Flutter 1331 pass/1 skip, analysis clean, native contextual-sheet and Space layout
checks pass. Screenshots inspected in both themes and narrow/keyboard conditions.
All five exact-commit CI gates passed in 42421146654. Signed production
archive/export and Apple validation passed. Physical iPhone acceptance is pending.

Apple acknowledged TestFlight 1.1.2 (199), delivery `f9632043-8b5e-4f58-9ece-8026008b1ee0`.
Processing and tester availability were not polled. Public App Store submission
is unchanged. Receipt: `docs/plans/mobile199-release.json`; implementation and
device checklist: `docs/plans/scoped-chat199.md`. IPA/archive retained privately.

## November 7 - Organization chooser build198 uploaded

Runtime `b6674343`, PR343, branch `style/organization-pill198`.
Organization chooser now has a flat charcoal/light surface, a subtle top sheen,
rounded edge and soft shadow. Dimensions, text, avatar, chevron, accessibility
and switching behavior are unchanged. The shared liquid-surface component and
all inventory, capture, chat and backend behavior are unchanged.

Flutter 1329 pass/1 skip, analysis clean; ten existing native iPhone layout checks
pass across both themes, small screens, large text, keyboard and tablet sizing.
Dark/light screenshots inspected. All five exact-commit CI gates passed in
42418176807. Signed production archive/export and 33 device executables / 27 privacy
manifests verified; Apple validation passed. Physical iPhone acceptance remains
pending.

Apple acknowledged TestFlight 1.1.2 (198), delivery `173144c6-1b81-48ce-912e-a5ee6de61914`.
Processing and tester availability were not polled. Public App Store submission
is unchanged. Receipt: `docs/plans/mobile198-release.json`. IPA/archive retained
privately. The companion web presentation change (PR342) is deployed as
`home-simplify-20261107`; its baseline web CI failures are unchanged.

## November 7 - Mobile197 deployed and uploaded

Runtime `8c735f6b3718a99f6f858d67c7181cc217339df3` (PR341, `fix/mobile-space-capture197`)
preserves inventories while refreshing deleted Spaces/counts, reuses main capture
progress inside a fixed Space, and adds native iOS background assistant delivery
with foreground streaming. Welcome supports swipe dismissal and prompt safe
presentation after authentication. The native Settings plan border is corrected.

All five exact-commit CI gates passed in42416359263. Flutter1329 pass/1 skip,
backend805 pass, native14 pass, analysis clean. Simulator app-switch and lock
completion passed with early, nonduplicated streaming. Physical iPhone acceptance
remains pending. Signed production archive/export verification passed for33 device
executables and27 privacy manifests; Apple validation passed.

The two-file backend overlay is live and healthy, preserving143 unrelated Python
files. HTTPS auth/isolation checks passed without model calls or customer writes.
Welcome is published at100 percent for eligible accounts, with prior dismissals
preserved and the other two campaigns still drafts. No schema change was needed.

Apple acknowledged TestFlight1.1.2(197), delivery
`23b32684-3568-4d5c-8899-d1f01cb7698b`. Processing and tester availability were not polled;
public App Store submission is unchanged. The preceding web item-info/label
release was deployed first and remains live. Receipt:
`docs/plans/mobile197-release.json`; implementation and device checklist:
`docs/plans/mobile-space-capture197.md`. IPA/archive retained privately.

## November 7 - Announcements activated and build196 uploaded

User explicitly authorized deployment before the web item-info task. Runtime
`5118c196` (PR339) passed all five CI gates. Additive announcement migration and
three-file API overlay are live, preserving 141 unrelated Python files and push
settings. Disposable HTTPS checks passed access, auth, private claims, receipts
and duplicate suppression; test accounts/campaign were removed. Welcome is
published at 10 percent; pricing and product update remain drafts.

Apple acknowledged TestFlight 1.1.2 (196), delivery
`0945f019-1c25-4f02-bfc7-59ec03f6b186`. Validation, strict signatures, 33 device
executables and 27 privacy manifests passed. Processing/tester availability were
not polled; physical acceptance remains pending. Existing mobile item info is
unchanged. Receipt: `docs/plans/announcements196-release.json`.

## November 7 - Contextual Ask FindEZ Cupertino sheet delivered (195)

TestFlight 1.1.2 (195), runtime `f3b5c293bde1fcb17feb0faa415cae8106270031`, PR335,
branch `fix/mobile-context-chat-sheet195`, based on `fix/plans-extraction194`.
The iOS contextual inventory chat uses a Cupertino sheet with a centered title,
round close control, system grouped surface and interactive drag dismissal.
The same scoped ChatPage preserves streaming, attachments and cancellation.
Only contextual iOS chat disables the old blurred header/footer bands.
Settings, Chats, other platforms, web and backend are unchanged.

All 1,306 Flutter tests passed (one existing skip), analysis is clean, and seven
iOS simulator integration cases passed: both themes, inventory isolation,
streaming cancellation, close, swipe and large-text keyboard layout. Dark/light
captures reviewed. All five exact-commit CI gates passed in42358588953.
Signed archive/export checks passed for33 device executables and27 privacy
manifests. Apple validation passed and upload was acknowledged:
`32f991af-8e4c-4bd4-8dc2-50ae9e375b4d`. Processing/tester availability were not polled.
Physical-device VoiceOver, Dynamic Type and motion acceptance remain pending.
Receipt: `docs/plans/context-chat195-release.json`. IPA/archive preserved.

## November 6 — Plans and extraction presentation delivered (194)

TestFlight 1.1.2 (194), runtime `0ed6e31bd8f11ae877e41e8c37f204d4cc9ada49`, PR334,
branch `fix/plans-extraction194`. Plans now uses theme-aware cards, the consistent
page background and a Cupertino billing-period selector. Pricing, quotas,
prelaunch behavior and onboarding presentation are unchanged. Extraction details
uses the existing UIKit grouped-sheet renderer with native close and read-only
rows. Settings and Chats retain their existing presentation and behavior.

All 1,305 Flutter tests passed (one existing skip); analysis is clean. iOS26.2
simulator visual review passed in both themes, annual pricing, read-only row taps,
long-list scrolling and close dismissal. All five exact-runtime CI gates passed
in42264330435. Signed archive/export verification passed for33 device executables,
27 privacy manifests and production configuration. Apple validation passed and
upload was acknowledged: `c8d554da-0751-4359-9cae-a14b328743ff`.
Processing/tester availability were not polled. Physical-device Dynamic Type,
VoiceOver and swipe acceptance remain pending. No backend, web or database changes.
Receipt: `docs/plans/plans-extraction194-release.json`. Signed IPA/archive preserved.

## November 6 — Notification preferences uploaded (193)

Lane `feat/notification-preferences193` implements the supplied notification package's
mobile interface. Preferences use the existing native grouped-sheet renderer;
Settings and Chats presentation source is unchanged. New policy inbox supports
read/dismiss/clear and preferences. OS permission is contextual, never requested on
launch. Personal thresholds synchronize to account-owned server rules without
changing inventory counts; failures retain the last confirmed local value.

1,304 Flutter tests passed (one existing skip), analyzer clean. Actual iOS26.2
simulator reviewed in light/dark: preferences load, quiet-hour child selection,
inbox dismissal and menus. Backend PR332 is activated after user approval:
runtime `a2d16cf4f079154de57b8471c36100f4f33b5084`,1,543 Python tests and58 SQL checks.
Live disposable-account API checks and all five backend CI gates passed. Notification
preferences and policy inbox are available; real-device APNs delivery remains pending.
Apple acknowledged 1.1.2 (193), runtime `3ce1959f9e1adbc25deddf0f50c1c735da63cd7d`,
PR333, delivery `66387503-b2f4-4fb2-b6a8-cece838b0cb7`. All five exact-runtime CI
jobs passed in42250147908. Apple validation, strict signatures, 33 device
executables and27 privacy manifests passed. Processing/tester availability were
not polled. IPA/archive and prior192 remain preserved. Receipt:
`docs/plans/notification-mobile193-release.json`.
Phone-local alert sends are retired; server push remains disabled pending device acceptance.

## November 6 - Navigation and scan return delivered (192)

TestFlight 1.1.2 (192), runtime `03a2c8ca095894183a5064ecc027702294257597`, PR331.
Ask, an unlabeled plus action, and Spaces now share the centered native tab bar.
The three More links sit in a compact section of Spaces. Plus retains the same
camera/Photos entry. Closing unfinished extraction restores the regular home
and controls when chat is empty, preserving typed text and existing conversations.
Completed drafts retain Keep draft in chat. Themes, native Chats/Settings, camera
implementation, scan/backend services, and web are unchanged.

All 1,294 Flutter tests passed (one existing skip); analysis is clean. Fifteen
native simulator flow cases passed. Actual UIKit taps verified both tabs and
repeated plus actions; light/dark bar and Spaces screenshots were reviewed.
All five exact-source CI gates passed. Signed production archive/export,
33 device binaries and 27 privacy manifests verified.
Apple validated and acknowledged upload: `bd4324e2-fc6b-41e7-91cc-2666af80294a`.
Processing/tester availability and physical camera/VoiceOver acceptance remain
pending; no processing polling or public App Store submission. See
`docs/plans/navigation-scan-return192-release.json`.

## November 6 — Light-mode contrast delivered (191)

TestFlight 1.1.2 (191), runtime `d0a137a09e8bbbdcd7ef5722199f807b857333fb`, PR330.
Light mode now separates white pages, opaque gray surfaces and inset fills;
field outlines and neutral separators remain visible across shared themes,
composer, cards, item forms, scanning, sharing and secondary pages. Native
Chats/Settings presentation and dark-mode treatment are preserved.

Validation: 53 focused checks and all 1,293 Flutter tests passed (one existing
skip); analysis is clean. Native light/dark layout, form and photo-popup checks
passed with retained screenshots reviewed. Border and hint contrast are measured
in regression checks. All five exact-source CI gates passed. Production archive
and export signatures, 33 device executables
and 27 privacy manifests verified. Apple validated and
acknowledged upload: `4df7bdeb-5fc6-49ab-b36d-eaf513474dd2`. Processing/tester availability and
physical-device acceptance are pending; no processing polling. Public App Store,
backend, web and database unchanged. See `docs/plans/light-mode-contrast191-release.json`.

## November 6 — Charcoal dark background delivered (190)

TestFlight 1.1.2 (190), runtime `baf086e89eaeb35bc7129cf870754bce66219eb2`, PR329.
The shared dark page background is #111111, sampled from the user's ElevenLabs
reference. Main tabs, nested pages, retained-tab paint and scroll fades use the
same shade. Light mode, elevated cards and native Chats/Settings styling remain.

Validation: 1,293 Flutter tests passed (one existing skip), clean analysis,
simulator dark Ask/Spaces/More pixel checks plus light-mode
visual review. All five exact-source CI gates passed. Production archive/export
signatures, 33 device executables each,
27 privacy manifests and production configuration verified.
Apple validated and acknowledged upload: `5d99dd9c-6700-4809-ac83-801ad35e1a34`. Processing and
tester availability are pending and were not polled; physical-device appearance
acceptance remains pending. Public App Store, backend, web and database unchanged.
See `docs/plans/charcoal-dark-background190-release.json`.

## November 6 — Native Notifications and direct camera delivered (189)

TestFlight 1.1.2 (189), runtime `f45f46cdac940b3edca6f0e2de30f6b260aff119`, PR328.
Notifications uses a native grouped sheet, home suggestion chips are removed,
placeholders reveal smoothly, and bottom plus opens the system camera with Photos.
Chats and Settings retain their existing UI. Full 1,293 Flutter tests pass with
one existing skip; analysis is clean. Native compilation and simulator light/dark
sheet, read state, dismissal, Photos selection and cancellation checks passed.
All five exact-source CI gates passed. Archive/export signatures, 33 device
executables each, 27 privacy manifests and production configuration verified.
Apple validated and acknowledged upload: `2964ea2b-d43b-4129-9f0b-3cdcf9619005`.
Processing/tester availability remains pending and was not polled. Physical
camera/permissions/VoiceOver acceptance remains pending. Public App Store,
backend, web and database are unchanged. See `docs/plans/native-inbox-camera189-release.json`.

## November 5 — Native Settings font matched, TestFlight188 uploaded

Mobile runtime `f6ea0a42a4458daad2cfb6caf8ccb5822685f153`, PR327, branch `fix/native-settings-font`.
App text now consistently uses Apple's native system-font proxies with normal
tracking and a display face for larger roles. Voice text/status/timer use the same
regular family. Role sizes, line heights, scaling and behavior remain intact.
The native Settings model, renderer, appearance controller and profile/settings
sources match their baseline hashes exactly. No backend/web/database changes.

Validation: 1,288 Flutter tests passed with one existing skip, clean analysis,
four native typography checks, and inspected light/dark simulator captures.
All five exact-source CI gates passed (42179782572). Archive and IPA each verify
33 device executables, signatures, 27 privacy manifests and production settings.
Apple validation and upload succeeded; delivery `8ac8b87e-589c-4d9c-990a-d278c874b9b4`.
Processing and tester availability are pending and were not polled. Physical-device
acceptance was not repeated. Public App Store submission remains unchanged.
See `docs/plans/native-settings-font188-release.json`.

## November 5 — Native Scan and draft-flow187 delivered

TestFlight1.1.2(187), runtime `d3807e9`, was signed, validated and acknowledged by Apple (delivery `f3c9daa0-ccfb-4145-8f87-3ff40ffebc9c`). Processing/tester availability is pending and was not polled. The public App Store submission is unchanged. Backend `92ff7d4` is live with exact saved-photo comparison and draft destination binding.

Validation:1,288 Flutter tests passed (one existing skip), clean analyzer, two native creation/retry cases, actual native plus/Scan and inventory picker taps in light/dark, all five CI gates (42176732144),33 device binaries verified in both archive/export,27 privacy manifests and strict signatures. Physical iPhone/VoiceOver acceptance remains unverified. See `docs/plans/native-scan-draft187-release.json`.

## November 5 — Native Scan and simpler draft destinations187

Branch `fix/space-flow-native-scan` adds the system circular plus/Scan menu beside the native tabs, reusing Auto Extract. Spaces new-Space selection uses an opaque native grouped inventory picker with concise names and subtitles only for ambiguous duplicate names. More contains only Documents and notes, Workspaces and Account settings. A server-bound creation proposal appears in the existing item draft as Create Space & save items; a successful creation remains selected if saving needs retry. Duplicate empty Choose a Space controls are removed. This depends on the backend saved-photo/draft-flow fix.

Validation: 1,288 Flutter tests passed, one existing skip; clean analysis; two native creation/retry tests passed. Real UIKit menu/picker taps and dark/light visual checks use synthetic data. Build187 packaging/upload pending. Physical TestFlight and VoiceOver acceptance remain unverified. Public App Store unchanged.

## November 5 — Progress and streamed choices186 delivered

Backend runtime `c563044` is live over the reviewed `3d8a2e0` streaming patch. The redundant READY/final-generation pass is removed; public chunks still pass receipt/control-markup/link safeguards. Concrete destination questions include verified existing/new Space choices without another presentation-only model request. Stage-based mobile scan progress, varied activity wording, reduced-motion-aware shimmer, summary-before-cards ordering and optional choice sheets are in signed TestFlight1.1.2(186), runtime `4ca37e0`. Apple acknowledged upload `b25f9858-a362-4074-a239-2ad2627a2697`; processing/tester availability pending, not polled. Public App Store remains unchanged.

Validation:1,556 backend tests;79 final targeted tests;76 compatible staged-live-source checks;1,286 mobile tests plus one existing skip; clean analysis;two native light/dark tests and six captures;all five CI jobs for both runtimes. Live model probes streamed first text at1.555 seconds for a greeting and3.205 seconds for an explicit synthetic draft/Space fixture; these are examples, not response-time guarantees. Scan model, inference limits, confidence ordering and save contracts remain unchanged. API/database health passed, invalid authentication returned401, and unrelated live source was preserved. See `docs/plans/chat-progress-choices186-release.json`.

## November 5 — Progress and streamed follow-up choices186

Branch `feat/chat-progress-choices-mobile` retains the scan review and real crop boxes from185. Scan progress now advances on received stages and checked crops, with three diagonal shimmer placeholders; reduced motion is static. Public scan/chat status wording varies within its actual activity. Draft cards wait for the model summary. The optional model-authored question sheet presents two to four choices, supports a custom reply, ignores stale turns, and never saves/creates anything itself. New text chunks still render immediately with the existing glyph fade. Full regression validation and delivery are in progress; native light/dark/reduced-motion progress and chooser checks passed (six retained images). Backend companion removes an unnecessary READY/final model pass; upstream first-token generation still adds latency.

## November 5 - Auto Extract review UI delivered as TestFlight184

Active branch `feat/scan-live-review`, based on exact App Store restore build183 (`fc47b0d`). User-provided `docs/photo-scan-live/` authorizes a mobile-only in-place scan/review UI and TestFlight upload. Only three existing UI files plus release metadata change at runtime. Display-only confidence sorting keeps unknowns last, stable row IDs, payloads and saved order. Fixed photo, plain sweep, opaque review card, scrollable detail list and pinned footer follow the supplied design; unavailable boxes/incremental items use the specified truthful fallback. Text/spreadsheet captures keep their existing surface.

Full Flutter suite: 1,275 passed, one existing skip; final focused suite: 80 passed; analysis clean. Three real-photo scenarios completed through native Ask; two initial server timeouts passed on retry. No backend/schema/API/model/dependency/web changes. Disposable account and 24 test images cleaned up. Exact original mutation/edit/save method region and request payloads verified; no old/new live-cloud save comparison or physical-device acceptance claimed. All 11 final native layout/keyboard checks passed. Apple validation and upload succeeded for 1.1.2 (184), runtime commit `450d5ea950d626e155ac63698297626a5eb3aa04`, delivery `5b391775-07b8-4aa7-90df-765ee273b9e2`. All 33 device binaries in both archive and export, signatures, 27 privacy manifests and production configuration verified. Apple processing is VALID, observed while attaching the requested testing notes; notes saved and verified. Tester-group availability was not checked. See `docs/photo-scan-live/delivery.json`. See `docs/photo-scan-live/IMPLEMENTATION.md` for scope and limitations. Do not resume the canceled web task or change the public App Store submission.

## November 5 - Public App Store source restored as TestFlight183

Apple verified the current public version as 1.1.1 (166), READY_FOR_SALE. At the user's request, the exact source 00605ebda6c4f22a3a36eb3d4fdb88c0beb75cb6 was restored on release/restore-app-store-166-build183. All 662 non-version mobile files match that source, including dependencies, original fonts, screens and native code. The only application change is release metadata: 1.1.1+166 to 1.1.2+183. Runtime commit: 369febecd06fefd84bba5d0158211e6274bab06f.

All 1,261 Flutter tests pass (one existing skip); analysis is clean. Signed archive and export each passed 33 device-executable checks, strict signatures, 27 privacy manifests, production configuration and original font-asset verification. Apple validation passed and upload was acknowledged as delivery 26cc9926-7277-4658-8f06-54c484347e79. Processing/tester availability remain pending and were not polled. Physical acceptance was not repeated. No public App Store submission, backend, database or website change. See docs/plans/restore-app-store166-testflight183.json. The previous web regression task was canceled; its uncommitted work is preserved separately and was not deployed.

## November 1 - Stop chat response and replace App Store build (166)

The user requests tapping the loading circular send button to stop the current response, then testing and submitting the newest build in place of the existing App Store review build. Preserve the listing, screenshots and manual-release setting. This explicitly authorizes review withdrawal/build replacement/resubmission and waiting for build processing, superseding the beta-only stop-at-upload rule for this task. Active branch `fix/chat-stop-166`, worktree `Projects/findez-voice-composer`.

## November 1 - Dark default delivered to TestFlight165

Apple acknowledged FindEZ 1.1.1 (165), source `34dcb4b7f1a11092d8f53e126fb0db79910eabf1`, delivery `7b82bff1-5316-4d15-9cbc-de0cd135c9d9`. Unset, invalid or unavailable appearance storage defaults to Dark from construction through loaded state. Saved Light, Dark and System preferences are preserved. Branch `fix/dark-default-165` is pushed; PR286 remains separate from main. No web/backend/database changes.

Validation: 28 focused appearance checks, all 1,251 Flutter tests (one existing skip), clean analysis and three native iOS appearance checks passed. All five exact-source CI gates passed (41378749175). The signed archive/export passed all 33 device-executable checks each, strict signatures, 27 privacy manifests, production configuration, font/credential checks and Apple validation. Artifacts are preserved in `Documents/FindEZ/AppStore/1.1.1-build165`; see `docs/plans/mobile-dark-default165-receipt.json`.

Processing/tester availability are pending and were not polled. Physical acceptance was not repeated; existing voice microphone acceptance remains with the user. Build162's public App Review submission is unchanged.

## November 1 - Inline voice composer delivered to TestFlight164

Apple acknowledged FindEZ 1.1.1 (164), source `67dd0ce36a1cf6577621ec7a9507b20936a6e8cb`, delivery `996b2c63-f063-44a1-8b6b-09cc372fefbb`. Branch `feat/voice-in-composer` is pushed; PR285 stays separate from main. Inline microphone levels, timer, silence-triggered transcription, a two-second auto-send countdown, tap-to-edit/cancel and voice duration labels follow the supplied design. The user explicitly authorized this release after the initial local-only implementation.

Validation: local full Flutter suite 1,249 passed (one existing skip), two added context-cancellation checks, 18 final focused checks, clean analysis, eight native flow/layout checks plus four final accessibility layouts. Web: 324 tests, TypeScript, lint and staged production build/smoke checks. All five CI gates passed on the exact runtime commit (41375848006). Archive/export: 33 iOS-device executables each, strict signatures, 27 privacy manifests, verified production configuration and voice font packaging, credential scans and Apple validation. Accurate voice privacy wording is live, with personalization and research preserved.

Processing/tester availability are pending and were not polled. Physical iPhone microphone acceptance remains with the user. Build162's public App Review submission remains unchanged. Signed IPA/archive and receipts are preserved in `Documents/FindEZ/AppStore/1.1.1-build164`; see `docs/plans/voice-composer164-receipt.json`.

## November 1 — Inline voice composer, local-only lane

`Projects/findez-voice-composer`, branch `feat/voice-in-composer`, implements the user-supplied voice-v1 composer brief over the existing Whisper capture/transport. This lane is not pushed, uploaded or deployed. Its silence → transcription → two-second countdown flow supersedes build163's explicit-Send draft behavior only when this local app is built. User will perform physical iPhone microphone checks. See `docs/voice-v1/IMPLEMENTATION.md` for verification and changed files. Build162's App Review submission and uploaded build163 remain unchanged.

## November 1 - Whisper voice input delivered to TestFlight163

Apple acknowledged FindEZ 1.1.1 (163), runtime `07a054ebc103ce97304ed7a3e7984a96a81dcbf6`, delivery `8af5f72d-422e-4ff9-92be-305f5eaaedb0`. PR284 remains isolated from main. The user selected voice input only: one-minute in-memory capture, authenticated Whisper transcription, editable draft and explicit Send. Cancellation covers startup, upload, backgrounding and stale accounts. Recording controls stay reachable at large text sizes. No spoken replies or automatic chat submission.

Validation: 1,240 Flutter tests passed (one existing skip), 21 final focused checks, clean analysis, 11 native flow and four final native layout checks. All five exact-runtime CI gates passed (41364756914). Backend: 834 tests. Web: 324 tests, final legal checks, TypeScript/lint and staged production build. Live authenticated transcription returned the generated phrase; unauthenticated audio returned401. The additive backend endpoint and privacy copy are deployed, with live health checks and the research page preserved. No schema changes.

The clean signed archive/export passed all 33 device-executable checks each, strict signing, 27 privacy manifests, production configuration, SF Pro packaging, provider-credential scans and Apple validation. IPA/archive and receipts are preserved in `Documents/FindEZ/AppStore/1.1.1-build163`. Processing/tester availability were not polled; physical iPhone microphone/permission acceptance remains pending. Build162 remains in App Review with manual release. See `docs/plans/voice-input163-receipt.json`.

## November 1 - App Store build 162 uploaded; submission preparation continues

Apple acknowledged 1.1.1 (162), runtime `eb48aba5521908c24bb4c10064ccad7b1d5d4420`, delivery `a79a77bb-80f9-4a4f-aa78-154932b99a5f`. The native-tab tooltip fix passed 1,234 host tests (one existing skip), clean analysis, seven final native checks, and all five CI gates (41090924534). The broader native audit passed 172 core, 168 extended (one documented skip), and 30 current surface checks.

The first archive was rejected locally for a cached simulator framework. A clean rebuild passed all 34 archive and 34 export device-executable checks, strict signing, 26 privacy manifests, production configuration, SF Pro packaging, and Apple validation. IPA/archive and receipts are preserved in `Documents/FindEZ/AppStore/1.1.1-build162`; see `docs/plans/mobile-release162-receipt.json`.

Public submission is explicitly authorized but not yet sent. The 1.1.1 draft remains manual. Review login, authenticated workspace read, backend/database health, and legal URLs passed again November 1. Corrected review instructions and release notes were saved and read back. Current screenshots and final physical build162 acceptance remain pending. UI control can inspect the simulator but currently rejects native-coordinate taps; user was asked to bring its window to the current desktop. Physical build161 checks are recorded separately in the release audit. Main and runtime code are unchanged during packaging; PR282.

## October 30 — Spaces controls and restrained navigation delivered

Apple acknowledged TestFlight 1.1.1 (161), runtime `0ff52f02acaf8305cbc0c583d5ca39e4b2dfe011`, delivery `bc9b127a-7053-4804-b1a5-7465619c5fde`. Fixed delayed Space opening, snapping add-menu controls, blocked interactive back and excessive scroll-blur passes first. Then added the explicitly requested restrained 160ms crossfade shared by primary tabs and pushed routes, using live UIKit Reduce Motion/Prefer Cross-Fade preferences. No skeletons or artificial loading delays added. Material tab surfaces preserve list tap feedback.

Validation: 1,233 Flutter tests passed with one existing skip, clean analysis, 12 final native iOS simulator checks and all five exact-source CI gates (41016601351). Dark/light screenshots reviewed. Signed archive/export passed 34 device-executable checks each, signature/privacy/configuration/font checks and Apple validation. Normal build161 restored in simulator. Physical smoothness and VoiceOver acceptance remain unverified. Processing was not polled; tester availability is pending. Main unchanged; PR281. See `docs/plans/mobile-navigation-controls-receipt.json`.

Active source is `/Users/tanyasmritivictorcharles/Projects/findez-navigation-controls`. The old temporary checkout lost older files at midnight; source had already been pushed and was restored at the exact commit. Build outside synced Documents: its file-provider metadata interferes with framework signing. No tests were skipped to bypass the initial CI failure; the ColoredBox ink-feedback issue was corrected and all checks passed on the final runtime.

## October 29 — Spaces skeleton removal delivered

Apple acknowledged TestFlight 1.1.1 (160), runtime `4ef1ef315535496062c231ae7dda105bdfbaedfa`, delivery `45c98b81-d3fa-419a-8c7d-0f4efcfa56bf`. Spaces, nested inventories and related workspace/document/activity/review/project/restock screens no longer show skeletons or shimmer placeholders. Initial requests use a small static status; loaded Spaces remain visible during refresh. Existing short fades and actions remain. Chat initialization/history placeholders are outside this scope.

Validation: 1,229 Flutter tests passed, one existing skip; analysis clean; 12 native iOS simulator checks and all five exact-source CI gates passed (41009171988). Dark/light pending and loaded screenshots reviewed. Signed archive/export passed 34 device-executable checks each, signature/privacy/configuration/font checks and Apple validation. Normal build160 restored in the simulator. Apple processing was not polled; tester availability and physical-device acceptance remain unverified. Main unchanged; PR279. See `docs/plans/mobile-spaces-no-skeleton-receipt.json`.

## October 29 — Mobile loading and motion delivered to TestFlight159

Apple acknowledged 1.1.1 (159), runtime `f8f49e4`, delivery
`8a2b819a-f10f-46d5-9d5c-7e6921b17539`. PR276 stays isolated from main.
Navigation-only skeletons are removed; real pending data uses content-shaped
placeholders. Ready routes/tabs use short stationary fades while preserving drafts,
scroll positions and iOS edge-back. New-chat suggestions are flat opaque gray;
Default text is about 8% larger with existing size choices/system scaling retained.

1,225 Flutter tests passed (one existing skip), analysis is clean, 22 native iOS
simulator checks and all five exact-source CI jobs passed (41004563323). Native
coverage includes ten UIKit Ask layouts, eight navigation/composer checks and four
real-loading/retained-page checks with Flutter controls. A clean rebuild removed a
cached simulator framework caught in the first package. All 34 archive/export device
executables, strict signing, 26 privacy manifests, production config, SF Pro
packaging and Apple validation passed. IPA/archive/screenshots are preserved.
Processing/tester availability is pending and was not polled. Physical-device
motion and VoiceOver acceptance remain unverified. No web/API/schema changes or
public App Store submission. See `docs/plans/mobile-loading-motion-receipt.json`.

## October 29 — Mobile fluid surfaces delivered to TestFlight158

Apple acknowledged 1.1.1 (158), source `d24cce39dfda8d92965f02bd0e8d701abbe37278`, delivery
`5c865baf-4d60-4060-a12b-01f1895f46f9`. PR274 remains isolated from main. Regular SF Pro
retains the top Spaces/More heading exceptions; diagonal shimmer, compact
suggestions, supplied gradient thumbnails, photo sheets, recording feedback,
lower item-info polish and blurred scrolling are included. Existing features,
web, APIs and database remain unchanged except the requested tap-to-speak flow.

All 1,222 host tests passed (one existing skip), analysis is clean, 26 targeted
native iOS checks passed and all five exact-source CI jobs passed (41000230537).
Automated navigation uses Flutter fallback controls; UIKit Ask layout was checked
separately. Archive/export device platforms, signing, privacy, production config,
font packaging and Apple validation passed. IPA/archive/screenshots are preserved.
Processing and tester availability are pending and were not polled. Physical
camera/microphone, VoiceOver and final-device acceptance remain unverified.
Public App Store submission remains held. See `docs/plans/mobile-fluid-surfaces-receipt.json`.

## October 28 — Inter throughout mobile delivered to TestFlight154

`style/mobile-inter` replaces Jakarta/Geist text overrides with bundled Inter across Flutter pages, shared controls, AI Markdown and app-owned UIKit lists/search. Sizes, weights, colors, scaling and semantics are retained. The existing onboarding Inter asset and license are bundled offline with regular/medium/semibold mappings. Host tests now load the real font rather than Ahem. All 1,204 tests pass (one existing skip), analysis is clean; nine native iOS checks and all five CI gates (40818486949) passed. Apple acknowledged TestFlight1.1.1(154), source088950f, delivery59e983a4-81ed-4d08-b968-d495545cfe71. All 34 archive/export device binaries, signing, 26 privacy manifests, bundled Inter/license and Apple validation passed. Processing/tester availability remains pending; physical acceptance unverified. Web/API/main unchanged. See `docs/plans/mobile-inter.md`.

## October 28 - Onboarding v5 delivered to TestFlight 152

Apple acknowledged TestFlight 1.1.1 (152), source a9bf2f09f6135b49133f32722ac57d3e42b79e73, delivery 7ad953ff-2000-464b-a4d0-1194b2fba15c. All five CI gates (40809523164), 1,199 mobile tests with one existing skip, clean analysis, nine native iOS flow checks, approved disposable account persistence/cleanup, 34 archive/export device binaries, 26 privacy manifests and Apple validation passed. Processing/tester availability remains pending and was not polled. Physical OAuth, VoiceOver and motion acceptance remains pending. User requested main unchanged; release uses feat/onboarding-v5 and draft PR263 against release/onboarding-v5-base. No database migration or public App Store submission. Receipt: docs/onboarding-v5/RELEASE-152.json.

## October 26 — Build149 rollback delivered as TestFlight151

At the user's request, the complete mobile tree is restored to build149 (`ca3a43a`, runtime `6044eb0`), with only the release number changed to151. Build150 onboarding/Scan changes are removed and its unmerged PR260 is closed. Replacement runtime `7da9f72`, PR261. Apple acknowledged TestFlight1.1.1(151), delivery `ee9a130a-e4d9-42db-98a7-0d376e128ed1`. All five exact-source CI gates (40460187327), 1,190 mobile tests plus one existing skip, clean analysis, strict signing, 34 archive/export device binaries, 26 privacy manifests, production configuration and Apple validation passed. Simulator151 is installed with app data preserved; simulator returned to its prior shut-down state. IPA/archive preserved. Processing/tester availability pending, not polled; physical acceptance unverified. Public submission stays held. No web/server/database/customer-data changes. Receipt: `docs/plans/mobile-build149-rollback-receipt.json`.

## October 26 — Photo-only Scan entry delivered to TestFlight 150

Apple acknowledged TestFlight 1.1.1 (150), runtime `7f0e5f7`, PR260, delivery `2fb5cce0-e2ba-4a16-907d-ebc11770a7a0`. Personal/Team precedes authentication; Personal opens Ask, Team creates its organization and answers a single-choice referral question. Monochrome Scan, first-scan preview and Space Scan use Take Photo or Photo Library with existing extraction and explicit review/save. Live Scan Frames, periodic capture and Auto-add are removed at the user's request. Existing draft recovery is preserved; no web/API/schema/provider changes.

1,209 mobile regression tests (one existing skip), 20 final focused tests, 23 synthetic iOS flow/layout checks in light/dark and large text, clean analysis, all five exact-source CI gates (40458324893), strict signing, 34 archive/export device binaries, 26 privacy manifests, production config and Apple validation passed. The normal simulator app is installed and open on iPhone 17 Pro, with a copy in the build150 release directory. IPA/archive preserved. Apple processing/tester availability is pending and was not polled. Physical camera, permissions, OAuth, VoiceOver and resume acceptance remain pending; public submission remains held. Receipt: `docs/plans/mobile-photo-scan-entry-receipt.json`.

## October 26 - Onboarding startup recovery delivered to TestFlight 148

Apple acknowledged TestFlight 1.1.1 (148), runtime `a0c9c64`, PR257, delivery `e8ded15a-fed2-49dc-9d79-b08ec63f44ce`. Retained onboarding drafts with empty categories now use Other at the save boundary while preserving request IDs and supplied categories. Startup recovery offers Continue to app without deleting the draft, differentiates read failures from save failures, and supports large text. 1,188 mobile tests plus one existing skip, clean analysis, three native iOS checks, all five CI gates (40446544011), Apple validation, strict signing, 34 archive/export device executables and privacy/configuration checks passed. No server or schema change. Processing/tester availability is pending and not polled; physical startup acceptance for148 remains unverified. Public submission is held. Receipt: `docs/plans/onboarding-save-recovery-mobile-receipt.json`.

## October 26 — Live extraction progress delivered to TestFlight 147

Apple acknowledged TestFlight 1.1.1 (147), source `4a6ae7d`, PR256, delivery `ae945b42-3114-4f8e-aac4-747593e0024c`. Extraction loaders consume real preparation/upload/provider progress and show elapsed time during a long stage. Stop, late-result protection, reduced motion, large text and old JSON API compatibility are preserved; scans are not resubmitted for compatibility. 1,185 host tests passed with one existing skip, analysis is clean, and six selected native iOS checks passed. All five exact-source CI gates (40443344737), Apple validation, strict signing, 34 archive and 34 export device-binary checks, 26 privacy manifests and production configuration passed. Archive/IPA preserved. Processing/tester availability was not polled. Physical acceptance for build147 is unverified; public submission remains held. Receipt: `docs/plans/extraction-live-progress-mobile-receipt.json`.

## October 26 — Mobile signup plans delivered to TestFlight 145

Apple acknowledged 1.1.1 (145), source `4e41564526e9c91d4c3c158c119ee1e20304c0a0`,
delivery `3d9be244-7275-4680-8173-5759447e8ba7`. PR244 adds a skippable verified-signup
popup and Settings plan cards with a baby-blue glass finish. Prices match web;
Team includes ten people. Early access stays free; paid billing remains inactive.
All five CI gates (40426021126), Apple validation, strict signing, 34 archive/export
device binaries, 26 privacy manifests and production configuration passed.
1,178 host tests passed/one existing skip; final 14 focused tests, six native cases
and Flutter analysis passed. Final screenshots reviewed in both themes and large
text. Processing/tester availability is pending and was not polled. Physical
signup/VoiceOver acceptance for this build is unverified; public submission stays
held. No server deployment or migration. Receipt:
`docs/plans/mobile-signup-plans-receipt.json`.

## October 26 - Extraction keyboard follow-up, public submission held

User reported inaccessible composer/keyboard and duplicate headers in Auto Extract after pausing submission. Mobile lane fix/mobile-app-store-audit now pins the composer below a bounded scrollable preview, focuses the outer shell on scan start, adds keyboard dismissal, simplifies scan status and preview, and restores world response actions/photo retry. Full suite 1,167 passed plus one existing skip; 11 focused native checks passed in both themes/small/standard phones/large text. Apple acknowledged TestFlight1.1.1(144), delivery 383aea8e-cbb8-4fc8-9699-127e5df50e84, source 8a8bb6c. All five CI gates, Apple validation, signing/device-platform/privacy/config checks passed. Processing/tester availability pending, not polled. Delivery receipt docs/plans/mobile-extraction-keyboard-receipt.json. User reported physical acceptance on their earlier latest TestFlight; new screenshots supersede any blanket UI acceptance. Keep public submission on hold; beta delivery remains authorized. See docs/plans/mobile-app-store-audit-20261025.md.

## October 25 — Photo draft preview and compact actions delivered (PR237)

Apple acknowledged TestFlight 1.1.1 (142), runtime `8ca37ba`, delivery `cc7b440b-ea4b-4911-924c-6b68949dc67d`. Auto Extract opens the durable preview above chat; typed edits and save use the same draft. Ordinary photos wait for Send with optional caption. Prompt edit removed, confirmed ratings visually selected, resource links blue. API preview dependency/migration084 deployed separately. 938 host tests + one existing skip, 46 photo-focused and 41 control-focused tests; four iOS synthetic photo integration cases; analysis clean. All five CI gates pass (40272802298). 34 archive/export executables device-verified; 26 privacy manifests; production HTTPS/anon config, strict signature and Apple validation pass. Processing and tester availability not polled; physical camera/library acceptance unverified. No public App Store submission. Receipt docs/plans/mobile-photo-draft-composer-receipt.json.

## October 25 — Chat reliability fix delivered (TestFlight 140)

## October 25 — Response controls delivered to TestFlight 141

Apple acknowledged 1.1.1 (141), source `895a4c4d6e81abdfb0b69053323ea9f6200ee5cc`, delivery `37e20d76-fb6e-4563-ad52-14c224f28497`. Compact response/prompt controls, exact-message ratings, timestamps, safe retry, canonical completion handling and confirmed-save feedback are included. All five CI gates passed (40255674101); 936 mobile tests passed with one existing skip, clean analysis, and five synthetic simulator feedback cases passed. A simulator-framework cache was caught during archive verification; the clean rebuild passed all 34 archive/export device binaries, signing, 26 privacy manifests, production config and Apple validation. Processing/tester availability not polled; physical acceptance unverified. No public App Store submission. Receipt: `docs/plans/response-feedback-mobile-receipt.json`.

Apple acknowledged 1.1.1 (140), runtime `35d34e34b35e4c5fa862c3c62e61164a31f484a2`,
delivery `af1fa51c-0fee-4b17-a2bd-e2c0177771a6`. All five exact-source CI gates
passed (40246789775), 33 focused chat tests passed, and Flutter analysis is clean.
Retries reuse the failed assistant row and original request ID, removing duplicate
error messages without changing layout or navigation. Signed archive/export each
verified 34 device executables; strict signing, privacy/configuration checks and
Apple validation passed. Processing/tester availability were not polled;
physical-device acceptance remains unverified. No public App Store submission.
Receipt: `docs/plans/chat-retry-mobile-receipt.json`.

Shared backend fix `84a8991` is live for web and mobile: bounded generation budgets
now allow internal reasoning plus final tool output. The deployed long-request
probe completed with 30 records across five locations and a review card, using
synthetic context and mocked writes. Personalization migration 081 and API PR223
were also deployed in the separate API lane; personalized push remains disabled.

## October 25 — Personalization routing delivered to TestFlight139 (PR224)

Apple acknowledged 1.1.1 (139), runtime `d7cfb0590c41a69ff528d6b4d1b06365b3a6a818`,
delivery `c0eb1702-45ea-425c-96c9-118ae45fcba3`. All five exact-source CI gates
passed (40244305919). Signed archive/export each verified 34 device executables,
strict signing, 26 privacy manifests, production configuration and Apple validation.
Processing/tester availability were not polled. Physical APNs acceptance remains
unverified. No public App Store submission. No existing UI layout/navigation changes.
API PR223/migration081 remain undeployed; personalized dispatch stays disabled.
Receipt: `docs/plans/personalization-mobile-receipt.json`.

## October 25 — Personalization notification routing (beta139 preparation)

Lane `feat/mobile-personalization` extends existing APNs lifecycle handling and
opens existing authorized item/review sheets. No screen, layout, theme, navigation
or composer redesign. Capability registration prevents older clients receiving the
new destinations. API migration 081/deployment and opt-in are prerequisites; the
notification worker remains off. No real-user notifications were sent.
Verified: 925 full-suite tests (one existing optional visual skip), 28 subsequent
focused lifecycle/destination tests, clean analysis and simulator native build.
Physical APNs/background/terminated acceptance remains unverified. Build139 signed
archive/upload status will be recorded separately after Apple acknowledgment.

## October 25 - Sample onboarding delivered to TestFlight 138 (PR222)

Apple acknowledged 1.1.1 (138), runtime `79cc169f3c488f3b6455585ee0d5de1887afd407`,
delivery `1327b03b-29b8-45f9-a817-b17d75cdde4c`. All five exact-source CI gates
passed (40239099906), including clean Flutter analysis and 921 mobile tests with
one optional visual skip. All 26 focused host and 26 iOS simulator cases passed;
manual sample, broader choices and native Reduce Motion checks passed. Archive
and export verified 34 device executables each, strict signing, 26 privacy
manifests, production configuration and Apple validation. Processing and tester
availability were not polled; physical-device acceptance remains unverified.
No public App Store submission. Receipt: `docs/onboarding-v2/testflight-138-receipt.json`.

## October 25 - Pre-launch access delivered (PR221)

Apple acknowledged TestFlight 1.1.1 (137), runtime `6c498571131d867ab778d696c3cc5f14ee66ad1e`,
delivery `aa22f3c7-cdd9-4a5f-bc04-dcec4bf7f085`. All five exact-source CI gates
passed in 40235815810. Flutter analysis clean; 912 tests passed, one optional
visual test skipped. Plans verified in light/dark on iOS simulator. Signed device
archive/export, privacy/production configuration and Apple validation passed.
Processing/tester availability not polled; physical-device acceptance unverified.
No public App Store submission. API/web pre-launch changes are live; plan quotas,
purchases and automatic cutoff remain off. Subscription WIP remains separate and
unfinished. See `docs/plans/prelaunch-mobile-receipt.json`.

## October 25 - Missing iPhone Plans entry

Root cause: the prior pricing change exposed Plans only in Flutter ProfilePage; iOS showAccountMenu opens the separate UIKit menu. Added Plans to the native menu and routed its action to PlansPage. Team capacity remains five pending a pricing decision. Native navigation regression and actual UIKit simulator checks passed in light/dark. Apple accepted TestFlight 1.1.1 (136), runtime `9031c9cec09629c706de28a6592e8de099054e02`, delivery `3f71608d-1261-40c7-afbf-8610d5956d1e`. All five CI jobs passed (40230657021); signing, 34 device executables per archive/export, privacy/config and Apple validation passed. Processing/tester availability not polled; physical-device acceptance unverified. No public App Store submission. Details: `docs/plans/native-plans-entry.md`; receipt: `docs/plans/native-plans-entry-receipt.json`.

## October 25 - Standard pricing only

User rejected promotional offers. Removed the student/robotics 50% discount from the plan comparison. Keep standard Free/Plus/Team prices and larger-team contact. No discounts are authorized. Apple accepted TestFlight 1.1.1 (135), runtime `969c03ff4ca65ab81fa7526ee002a50d6726981d`, delivery `9e39bf43-955c-49b5-bcb7-055bc4cbc81a`. All five CI jobs passed (40221148268); Flutter analysis and three focused plan tests passed. Signed archive/export each verified 34 device executables; privacy/config/signing and Apple validation passed. Processing/tester availability not polled; physical-device acceptance unverified. No public App Store submission. Receipt: `docs/plans/no-offers-mobile-receipt.json`.

## October 25 - Free, Plus and Team plan comparison (mobile)

User approved the proposed three-tier prices and asked for both apps to match,
with Stripe/Apple setup deferred. Plans are informational: $0, Plus $9.99/month
or $99/year, Team $29/month or $299/year for five people. Current access and
server quotas remain unchanged; purchases stay unavailable. See
`docs/pricing-and-limits.md` for exact allowances and future payment gates.
Apple accepted TestFlight 1.1.1 (134), runtime `ed1f89e3ce9c49660adb7ad37846fed28159b991` (PR218), delivery `03aa6e45-73df-4174-8f15-2bccb8c255a6`. All five CI jobs passed (40219539005). Clean Flutter analysis, final host tests and two iOS simulator comparison cases passed, covering light/dark and annual prices; large-text regressions passed. Signed archive/export each verified 34 device executables; signing, 26 privacy manifests, production configuration and Apple validation passed. Processing/tester availability not polled; physical-device acceptance unverified. Receipt: `docs/plans/launch-plans-mobile-receipt.json`. Artifacts: Documents/FindEZ/AppStore/1.1.1-build134. No public App Store submission.

## October 25 — Petals and chat onboarding beta133 delivered (PR214)

Apple accepted 1.1.1 (133), runtime `f80248d8813ad88a47909bd5a030d7480382e9db`, delivery `4d60ceee-7770-44db-985d-5eaa164884f7`. All five exact-runtime CI jobs passed (40216741053). Signed archive/export verified 34 device executables each; strict signing, 26 privacy manifests, production configuration and Apple validation passed. IPA SHA256 `7ad1b6c5e5eb0a079c0d70000622c01a61762530e9140c3cbae37cc049f55c4f`. Processing and tester availability were not polled. Physical-device acceptance remains unverified. Artifacts: Documents/FindEZ/AppStore/1.1.1-build133.

All 24 supplied v5 screenshots were uploaded and verified COMPLETE in numbered order across four device sets (six each), replacing v4 with backups retained. Version 1.1.1/en-US remains PREPARE_FOR_SUBMISSION. No review submission, public release or build selection was performed. Screenshot receipt: mobile/design/brand-v4/screenshots-v5-receipt.json.

## October 25 — Petals release authorized

The user subsequently requested TestFlight delivery and website deployment. This supersedes the brand prompts’ local-only restriction. Public App Store submission remains explicitly held. Preparing 1.1.1 (133), including chat-first onboarding.

## October 25 — Petals brand v4 (mobile, local only)

Branch `mobile-brand-v4` applies the supplied v4 brand kit to logos/icons and theme tokens. Validation and the complete file list are in `mobile/design/brand-v4/IMPLEMENTATION.md`. The latest prompts say not to push/deploy; no release or TestFlight upload was performed. This branch includes the completed chat-first onboarding commit `90d4881`. Backend, schema, env and deployment configuration are untouched.

## October 25 - Chat-first onboarding complete locally

Branch `feat/chat-onboarding` replaces first-run structure setup with native
Snap/Type/Describe trials before signup, local answers, the supplied 3D scene,
durable drafts and idempotent Personal/Space saves into Ask. Existing permanent
sessions bypass the trial. Apple/Google linking and email fallback reuse auth.
No web/backend/schema/env/CI/deploy changes. No push, TestFlight or submission,
as explicitly requested for this lane.

Validation: clean Flutter analysis; final 44 focused host regressions and all 17
iOS simulator integration cases passed. The broad host run passed 901 cases with
one optional skip and one obsolete headline expectation; that expectation was
corrected and its entire 14-case file passed in the final focused run. One added
photo re-extraction regression also passes. Manual reference and native visual
checks covered the scene, list/edit/answer/Keep and Reduce Motion. Camera and
provider/network peers in integration tests are synthetic; live physical camera,
production OAuth/anonymous conversion and device acceptance remain outstanding.
Full implementation, file list and limitations: docs/onboarding-chat/IMPLEMENTATION.md.

## October 24 - Mobile thorough audit delivered (beta132; PR211)

Runtime `e8372ce2c161c0a2832787409946e171e1d3503a` on `fix/mobile-thorough-audit-20261024`.
Fixed light/dark hint contrast, visible Review refresh errors, protected unsaved
and pending-save drafts, short-screen/large-text Review layout, and accessible
quantity controls. Unknown captures remain in their destination Space's Review.
No web, backend, database, extraction model or stock-promotion changes.

Clean Flutter analysis, 886 tests with one optional skip and all five exact-runtime
CI jobs passed (40165620311). Final focused checks: 27 passed. Extended and corrected
native runs cover 167 distinct passing cases; UIKit Settings/appearance and Memory
confirmation were separately inspected on iPhone 17 Pro/iOS 26.5. Synthetic data
only. Physical camera, live extraction accuracy/latency, background APNs, OAuth
and physical-device acceptance remain unverified. Audit details:
`docs/plans/mobile-thorough-audit-20261024.md`.

Apple accepted 1.1.1 (132), delivery `8b873952-8afe-4f38-a5e2-abcaa48c4154`.
Processing/tester availability were not polled. All 32 archive/export native
executables, strict signature, 24 privacy manifests, production configuration and
Apple validation passed. IPA SHA256 `979c1497825f87f2901d895dbff2338463d019fc866013a31fb685611c0789aa`.
Artifacts: Documents/FindEZ/AppStore/1.1.1-build132. No public App Store submission.

## October 24 - Space Review saving and quantities delivered (beta131; PR208)

Runtime c4bc448ad2bd0832702b037d6bd1c55f1a1067c3 on fix/mobile-capture-save-edit-later.
Save to Space accepts identified/countable items directly and saves unknown or
uncounted captures in the selected Space's Review section without requiring a
quantity. Tapping the record opens the existing editor. Quantity and counted unit
are editable above collapsed evidence; no unknown placeholder becomes stock.
The Space entry is labeled Review. Existing receipt/retry and permission behavior
remain; backend and web code are unchanged in this mobile lane.

Clean analysis, 879 host tests (one optional skip), and all five exact-runtime CI
jobs passed (40161030215). Native synthetic iPhone 17 Pro/iOS26.5 QA verified blank
quantity Save, the saved Pantry Review row, and its editable details. Physical
customer-device acceptance remains unverified.

Apple accepted 1.1.1 (131), delivery 5449a60b-dd02-43cb-9ebe-db151501a2b5.
Processing and tester availability were not polled. All 32 archive/export native
executables, strict signature, 24 privacy manifests, production config and Apple
validation passed. IPA SHA256 d5314b55494109e8178b7ca04afe557e0d931cd73473709597f17628b2a358f9.
Artifacts: Documents/FindEZ/AppStore/1.1.1-build131. No public App Store submission.

Separate backend PR209/runtime962dddc is live with additive quantity units/notes
and preserved estimated counts. All five API CI jobs and 1480 Python tests passed;
health/database and anonymous denial passed. A real photo check returned one
blister strip with contents explicitly uncounted behind foil. See
`docs/plans/capture-save-quantity-20261024.md` for evidence and limits.

## October 24 - Mobile Pip cancellation and Space menu delivered (beta130; PR207)

Runtime `af3e64c182bd09e08830b6a7bd3a05c90718faee` on
`fix/mobile-pip-stop-space-menu`. The loader has one artwork shadow, a darker
backdrop, compact progress and a readable Stop extraction action. Stop cancels
client transport immediately and suppresses late success/errors and confirmation;
server computation may continue. Space options use the Flutter popup on iOS.
Other native controls, bottom tabs, extraction endpoint and save contract remain.

All five exact-runtime CI jobs passed (40158963134), including clean Flutter
analysis and 873 tests with one optional skip. Simulator iPhone 17 Pro/iOS 26.5
verified light/dark rendering, Flutter menu, immediate Stop, suppression of late
results and a subsequent two-item confirmation using a network-free delayed fixture.
Physical-device acceptance and real model performance remain unverified.

Apple accepted 1.1.1 (130), delivery `de7de827-d343-4607-b48f-688c33566059`.
Processing/tester availability were not polled. All 32 archive/export executables,
strict signature, 24 privacy manifests, production configuration and Apple
validation passed. IPA SHA256
`fa5ad56f652e0160a85e7becc425d16277e9785c21c81fb868ea1988bb5f723b`.
Artifacts and receipts: Documents/FindEZ/AppStore/1.1.1-build130.
No public App Store submission. User-authorized cleanup removed only rebuildable
inactive simulator caches and disposable build output; projects/data/releases kept.

## October 24 - Pip extraction loader delivered (beta129; PR205)

Branch `feat/pip-extract-loader`; runtime `7fa398c1a4f83fa1c4bdecfc4c2e1e8373365ce8`.
The shared Flutter photo extraction overlay shows the supplied Pip artwork directly
on a blurred, dimmed backdrop, timed captions, seed chips and indeterminate progress.
Actual returned item count drives the 600 ms found-it moment before existing review.
Space photos and Scan capture use it. Extraction APIs, retries/errors, save behavior,
backend, web and database are unchanged. Native iOS Reduce Motion is observed in
addition to Flutter disabled animations; all loader motion stops when enabled.

All five runtime CI jobs passed (40155086930), including clean Flutter analysis and
868 tests with one optional skip. Native iPhone 17 Pro/iOS 26.5 simulator exercised
photo selection through the real Space flow with a delayed network-free two-item
fixture, normal motion/success/Confirm Items and actual system Reduce Motion. This
validates loading UI, not live model latency/accuracy. Physical-device acceptance
remains unverified.

Apple accepted 1.1.1 (129), delivery `141bf00a-26cc-419d-b983-e6bc4c70ec03`.
All 32 archive/export native executables, strict signing, 24 privacy manifests,
production configuration and Apple validation passed. IPA SHA256
`620f9e553caa0a2ed6db98e0a998de05cd33832cb8eb5e05e1ecf9a1f6aeae3a`.
Preserved IPA/archive, recordings and receipts: Documents/FindEZ/AppStore/1.1.1-build129.
Processing/tester availability were not polled. No public App Store submission.
Reference, changed files and differences: docs/extract-loader/README.md.

## October 24 - Extraction reliability delivered (API203; beta128/PR204)

API runtime `ddaf60fb857acf5eb67fd9d50b1ab4d78877b319` is live with GLM retained; all five CI jobs passed (40152537949), including 1,477 Python tests. The two-file guarded overlay preserved 116 unrelated files; API/database health and anonymous denial passed. Rollback: /home/ubuntu/findez-extraction-reliability-20261024-v2. Real candidate/live API checks passed full fields, confidence/crops, signed previews, cross-account denial and explicit review/save with two disposable accounts per run removed. Live close-up extraction took 16.9s. No customer records or schema changes.

Mobile runtime `088c8fb85e6cb2f185082fbf46e03ccb0d6ce6b1`; all five CI jobs passed (40152324269), clean analysis and 860 Flutter tests with one optional skip. Apple accepted 1.1.1 (128), delivery `4015725e-2f11-412d-aada-eb932adffc97`. All 32 archive/export native executables, strict signature, 24 privacy manifests and production configuration passed; Apple validation passed. IPA SHA256 `cb0e558daa29b2102e6e9d2a4bcb7fd6599454b6e3fb705d31798aee7699bbc8`. Preserved archive/IPA/receipts: Documents/FindEZ/AppStore/1.1.1-build128. Processing/tester availability were not polled; physical-device acceptance remains unverified.

The API recovers valid sibling results without retrying a usable batch and keeps unreadable grounded crops as Unknown Review drafts, with unknown count/confidence. Mobile preserves clearer EXIF-correct 2048px photos, prepares images off the UI thread and offers explicit same-photo retry with public errors. Bottom navigation and explicit save remain unchanged. Crowded-scene latency remains a model limitation: the workbench probe took 61.9s versus 63.6s baseline (individual runs, no general speed/accuracy claim). Larger batches were rejected after timeouts. See docs/plans/extraction-reliability-20261024.md. No public App Store submission.

## October 24 - Mobile utility page polish delivered (beta127; PR202)

Mobile runtime `5cb8b885ed228af43b7403e7d9e668987609b00a`; PR #202, stacked on build126. Notifications, plus-menu context/connections/import destinations, and Settings Memory now use compact typography, separated rows, tidy fields and clear states. Existing actions, API behavior and bottom navigation remain unchanged.

All five exact-runtime CI jobs passed in run 40150209867, including clean Flutter analysis and 856 tests with one optional skip. Six light/dark layout scenarios cover eight pages at 1x, 2x and 3.2x text; sixteen bundled-font previews were inspected. The full suite caught a large-text header overflow, corrected before the final passing CI and signed build. Apple accepted 1.1.1 (127), delivery `1a776a1f-697e-45cb-807f-710f84d2a784`. Processing/tester availability were not polled; physical-device acceptance remains unverified. Preserved IPA/archive and receipts: Documents/FindEZ/AppStore/1.1.1-build127. All 32 archive/export executables, strict signature, 24 privacy manifests, production configuration and Apple validation passed. IPA SHA-256 `2a77fac2c5a2439200219551aec09fe6f70aeeb5c35da747da8a1c051f6ef035`. See `docs/plans/mobile-utility-pages-20261024.md`. No public App Store submission.

## October 24 — clearer drafts and correct photo quantities (mobile)

Runtime `8e40596142be213f51730874186c3eb87e06fed4`; PR #199; all five exact-runtime CI checks passed in run 40146414106. Apple accepted FindEZ 1.1.1 (126), delivery 373106d3-45e4-4cf0-bb0a-f1dfb14106ac. Processing and tester availability were not polled. Physical-device acceptance is unverified. IPA SHA-256 45c9284b80a7db787f6cf63d2f0b2301e18537142e5c705c4c2b70a5bac57619. Preserved archive, IPA and receipts: Documents/FindEZ/AppStore/1.1.1-build126. All 32 archive/export native executables, strict signatures, 24 privacy manifests and production configuration passed. Apple validation passed. A cached simulator framework was rejected locally; the clean rebuilt package passed and only that package was uploaded. See `docs/plans/draft-flow-20261024.md`. Bottom navigation remains unchanged; no schema migration.

## October 24 — Chat activity and current echo icons delivered (beta125; PR197)

Apple acknowledged 1.1.1 (125), delivery `e5f4a8f8-2426-4a60-8d99-4a86a23beffb`.
Runtime 52a82725900e32c2021d71a48d9ac55d58d7d94f includes actual activity with a two-second
left-to-right soft shine, expandable steps, text scaling and Reduce Motion. Text
drafts are labeled Inventory draft. Native navigation and its motion are untouched.
The latest findez-logo-echo.zip round/ artwork and matching app-icon-*-2.svg are now
canonical; native launchers, bundled/legacy and other platform exports match.

849 Flutter tests (one optional skip), clean analysis, focused progress checks and
13 brand checks passed. All 46 raster exports match the supplied SVG pixels/sizes/
opacity, and the launcher decoded from the signed IPA matches exactly. All five
runtime CI jobs passed (40143399990). Archive/export each passed 32 device-executable
checks, strict signing, 24 privacy manifests and production HTTPS configuration.
Apple validation passed. IPA SHA256: `de441e88902c521203d63db8581d06d95c0314d194ad2e37cbc8570ed4504f9e`.

Artifacts: Documents/FindEZ/AppStore/1.1.1-build125. Processing/tester availability
was not polled; physical-device acceptance remains unverified. No public App Store
submission. Build124's earlier upload is superseded by this build with the latest
artwork and reversed shine. Web/API were deployed through their separate lanes.

## October 24 - Authoritative brand icons delivered (beta 123; PR 189)

User-selected findez-logo-svg.zip and seven standalone SVGs are canonical, with
originals/checksums in docs/brand-authoritative-20261024. The later round/echo
launcher variants are superseded. Mobile iOS/Android and bundled/legacy launcher
copies are corrected; all 46 generated exports match the source pixels, size and
opacity. The launcher extracted from the signed IPA also matches exactly.
Mobile in-app logos/theme and all 15 live web branding/browser/touch/social/legacy
assets already match this set; no web redeployment was needed. All mobile Dart,
native UI/nav, page fades and behavior source remain unchanged from build 122.

Apple acknowledged 1.1.1 (123), delivery `cc77bb73-b867-44c6-b7d7-8add63508fd8`.
Runtime 1ddc102 / PR 189 passed all five CI jobs (40075508703), 847 Flutter tests
(one optional skip) and clean analysis. Archive/export each passed 32 iOS device
executable checks, strict signing, 24 privacy manifests and production HTTPS
configuration. Apple validation passed. IPA SHA256:
`29773e4d7b367af0c3b28f7d8a111cb76542f49f59cdf6b77aa6a36a441389ed`.

Artifacts: Documents/FindEZ/AppStore/1.1.1-build123. Processing/tester availability
was not polled; physical home-screen acceptance remains unverified. No public
App Store submission, backend/schema change or web behavior change.

## October 24 — Attach menus and quick page entry delivered (beta 122; PR 188)

Apple acknowledged 1.1.1 (122), delivery `be073265-056e-4e33-b8f3-c8b9e4e453a9`.
Nav shell, native tab widget and Swift tab implementation are unchanged from
build 121. Page opacity alone completes in 150ms. The root + menu and context/tool
submenus use FindEZ UI; only Attach opens native Photo Library/Take Photo/Choose
Files. All three composer layouts now show the selected photo thumbnail before
Send, retaining regular chat versus explicit Auto Extract routing.

Final full Flutter suite: 847 passed, one optional skip. Focused checks: 67 plus
2 menu regressions; analysis clean. Two native integration checks and iOS 26.5
manual menu/photo-preview inspection passed. All five CI jobs passed on 4389b88
(run 40074291896). The binary was built from e6e748c; only a test changed afterward,
with runtime-source equivalence recorded. Archive/export each passed 32 iOS
executable checks, strict signing, 24 privacy manifests and production HTTPS
config. Apple validation passed. IPA SHA256:
`060fe732667f3cb3f8f205f6f8f128676789236f96e4159ab0ebce7c5099a9c5`.

Private artifacts: `Documents/FindEZ/AppStore/1.1.1-build122`. Processing and tester
availability were not polled. Physical iPhone acceptance remains unverified; no
public App Store submission or backend/web/schema changes. See
`docs/plans/chat-attachments-20261024.md` for manual acceptance.

## October 24 — Smart search delivered (beta121; PR187)

Apple acknowledged1.1.1(121), delivery8604efa5-2f43-40ff-96e8-e051dc2a5a11.
Runtimec4fe0b8 passed all five CI jobs (run40071676839),847 Flutter tests
(one optional skip),21 focused search checks and clean analysis. Signed archive
and export each passed32 iOS executable checks;24 privacy manifests, production
HTTPS config, strict signature and Apple validation passed. Processing/tester
availability were not polled; physical-device acceptance remains unverified.
No public App Store submission. IPA SHA256:
42ab988f74bd263bf6237ef6361101d360de6cb16e86291ad94fb10a0112f0ff.
Artifacts: `Documents/FindEZ/AppStore/1.1.1-build121`.

Companion backend39ed171 / PR186 is live. Five authenticated search variants,
cross-user denial and three real-model chat lookups passed on temporary synthetic
inventory; stock stayed unchanged and both test accounts were removed. No customer
data changed. See `docs/plans/smart-space-search-20261024.md` for acceptance.

## October 24 — Smart Space search (build121 preparation)

Lane `fix/mobile-smart-space-search-20261024` fixes the visible part-number/search
mismatch. Space, global and Team-space discovery now share deterministic keyword
matching across saved item details and imported column values, identifier-format
variants, plural/adaptor variants and conservative word typos. Numeric identifiers
are not fuzzy. Existing Space/category/low-stock scope stays intact. Full Flutter
suite:847 passed,1 optional skip;21 focused search checks passed. Backend search
has a separate API lane/PR186. No UI/native motion changes. Build121 delivery is
pending; see `docs/plans/smart-space-search-20261024.md`.

## October 24 - Quiet composer and history typography delivered as beta120

Apple acknowledged 1.1.1 (120), delivery `71ce9f9d-276c-4610-8897-690b2b3b208c`.
Runtime `e70bdc43b397cc9b9cb3f1ee669ba90c4dc3f85f`, PR185 stacked on PR184. All five CI jobs
passed (40068444703). Full Flutter suite: 826 passed, one optional skip; final
focused native/history/voice/composer tests: 19 passed; analysis clean.

Ask now has a plain compact 18pt history clock with a 44pt hit area. Composer
has a flatter, softly translucent surface and plain microphone. History uses the
app text-size preference for titles, dates, search and empty states, with OS
Dynamic Type applied once. Native iOS26.5 simulator verified dark/light composer,
Default dark and Larger light history, wrapping and history search/clear.
Physical iPhone appearance/voice acceptance remains pending.

Signed archive/export each verified 32 iOS device executables; strict signing,
24 privacy manifests and production HTTPS configuration passed. Apple validation
and upload succeeded. Private artifacts: `~/Documents/FindEZ/AppStore/1.1.1-build120`.
Processing/tester availability not polled; no public submission. Backgrounds,
native Liquid Glass tabs, web/backend/database unchanged. See
`docs/plans/mobile-quiet-composer-history-20261024.md`.

## October 24 - Rounded app icons and tab fades delivered as beta 119

Apple acknowledged 1.1.1 (119), delivery `6a2505b0-3175-4743-abe6-56bb4d30f3ed`.
Runtime `0156e671784e280d0a2a6118676d0eda748c1ade`, PR184, all five CI gates
passed (run 40066591685). Local Flutter suite: 822 passed, one optional skip;
analysis clean. Native iOS 26.5 simulator shell inspected in both themes.
Physical-device motion/feel remains pending.

Exact supplied rounded light/dark app artwork replaces launcher icons. Complete
retained pages, including headers/footer actions, fade without relayout jumps;
340ms ease-out responds immediately. Native Liquid Glass is retained with gentler
layer timing and no delayed selection callback. Reduced motion is respected.
Signed archive/export each verified 32 device executables, strict signing and 24
privacy manifests; Apple validation passed. Artifacts preserved under
`~/Documents/FindEZ/AppStore/1.1.1-build119`. Processing/tester availability not
polled; no public App Store submission. Web/backend/database unchanged.
See `docs/plans/mobile-echo-icons-motion-20261024.md`.

## October 23 - Native iOS controls delivered as beta 117

Apple acknowledged 1.1.1 (117), delivery `81e1133e-f035-4b0c-bf55-af1197d5eaa3`.
Runtime `ffda41d5850550b6f32d38079beee0b2b00f77ee`, PR179 stacked on PR178.
All five CI gates passed on that exact commit (run 40036587851). Local full Flutter
suite: 816 passed / one optional skip; six final focused presentation/settings/
toolbar tests passed; analysis clean. Native iOS 26.5 simulator checks passed for
history search/selection, keyboard-open plus menu, attachment callback, dark/light
appearance, scanning toggle, Space prompt/save and alert cancellation.

UIKit now presents history/settings sheets, menus, simple alerts/choices and
standard toolbar controls. Inventory cards use quieter content surfaces. Existing
APIs/auth, upload-versus-extraction routing, restored chat background, native tabs
and hidden unfinished connectors remain. Signed archive/export verified 32 device
executables each, 24 privacy manifests; Apple validation passed. Artifacts retained
privately under AppStore/1.1.1-build117. Processing/tester availability was not polled.
Physical iPhone, VoiceOver, Reduce Motion/Transparency and older-iOS acceptance
remain pending. No public App Store submission or backend/database changes.
See `docs/plans/native-ios-controls-20261023.md` for scope and acceptance steps.

## October 23 - Native iOS tabs and restored chat background (beta 116)

PR #178 now also replaces the iOS custom bottom navigation with a real UIKit
UITabBar. Native material/selection/drag behavior comes from the system;
Flutter keeps existing page state and the non-iOS fallback. Default platform-view
gesture arbitration is intentional. The ancestor keyboard-dismiss gesture is
active only with the keyboard visible, when tabs are hidden. Restored beta 114
chat background remains.
Full host suite: 812 passed, one optional skip (including channel/shell checks).
Actual native taps, sliding selection and both themes verified in a running iOS
26.5 Simulator harness. Physical-device/accessibility acceptance remains pending.
Apple acknowledged 1.1.1 (116), delivery 2a1a948f-cfde-47a8-9f5e-4f519f5ff8a2.
Runtime `d4ccc0d`; all five CI gates passed (run 40029940276).
Signed archive/export, privacy/device-platform checks and Apple validation passed.
Processing and tester availability were not polled; no public App Store submission.
Earlier candidates were never uploaded.
See `docs/plans/native-ios-tabs-20261023.md`.

## October 23 - Restore the previous chat background

User rejected beta 115's stronger gradient. Restore the exact beta 114 background:
black in dark mode; warm off-white with the original subtle landing glow in light
mode. All other beta 115 UI/voice changes remain. Delivered in beta 116 above. Existing
23 shell tests passed (including both themes); analysis clean. No new tests needed
for this exact visual restoration.

## October 23 - Mobile UI refinement uploaded as beta 115

Apple acknowledged 1.1.1 (115), delivery ba84b6af-5da2-47a8-9dad-78666abc095b.
Runtime f98d6d4, PR #177 (stacked on mobile connector PR #175). All five CI gates
passed on that exact commit. Local full suite: 810 Flutter tests, one optional
skip; eight focused voice tests passed after the native cached-callback fix.
Analysis clean. Native iOS: 17 cases plus four corrected settings/detail cases
passed; light/dark screenshots inspected. Signed archive/export verified 32 device
executables each and 24 privacy manifests. Processing/tester availability was not
polled. Physical iPhone voice/gesture acceptance remains pending. No public store
submission or backend/database changes. Google/unfinished connectors stay hidden.
See `docs/plans/mobile-fluid-shell-20261022.md` for exact acceptance steps.

## October 22 — Connector release live; beta 114 uploaded

User approved migration 079 and activation. Migration/backend/web are live; Google
and unfinished connectors remain hidden. Apple acknowledged 1.1.1 (114), delivery
b5637833-5240-4f71-b04b-e48c0ddf238d. Processing, tester availability and physical-device acceptance
were not polled/verified. No public App Store submission.

API runtime 595f269 (PR #176), mobile bc426f2 (PR #175), web f7bac21 (PR #174).
All five CI gates passed in each lane. Full local suites: 1,409 Python tests and
10 subtests, 799 Flutter tests (one optional skip), 478 web tests. Six native iOS
cases passed, screenshots inspected. Full-data rehearsal preserved all 91 existing
tables; live synthetic CSV/XLSX/BOM/replay/isolation checks passed and both accounts
were removed. Deployment preserved 109 unrelated API and 348 web files. No paid
SDKs/new model calls; no Google configuration needed. See
`docs/plans/connectors-phase1-20261022.md` for files, limits and exact test steps.

## October 22 — Connector imports and compact cards (mobile)

Implementation prepared; migration 079 and activation approved in this session.
Google and all unfinished connectors remain hidden. CSV/XLSX and file BOM review
reuse the shared backend. Existing outbound assistant setup remains available.
Native light/dark screenshots inspected; 799 mobile tests and six native cases
passed, 478 web tests passed, TypeScript/lint and Flutter analysis clean.
Release/build114 not yet delivered. See docs/plans/connectors-phase1-20261022.md.

## October 22 — Chat fixes live; beta 112 upload acknowledged

User explicitly approved migrations 077 and 078. Both are applied with a fresh
backup; final API runtime `223b95b` is live and healthy (PR #170). Guarded selective
publication preserved unrelated VM work. The previous create_space confirmation
shortcut was deliberately removed to honor the new creation-confirmation policy.

Actual deployed HTTPS/model/database checks with one disposable account passed:
one confirmation creates structure plus 10 batteries; repeated confirmation adds
nothing; set 8/use 3 saves 5; the same-request retry stays at 5; one confirmation
creates Garage and moves the same item; existing-Space moves execute directly;
resource navigation reads the current location. The account and its inventories
were removed. Customer inventory was not modified.

Apple validated and acknowledged **1.1.1 (112)**, mobile source `2b2ea7c` (PR #171),
delivery `2141c0fa-35c8-41ab-b935-1c6f108dccb3`. Apple rejected the initial 1.1.0
candidate because that approved version's train is closed; the final 1.1.1 upload
succeeded. Processing/tester availability was not polled. No new public App Store
submission. Physical-device acceptance remains unverified.

Validation: 1,355 Python tests plus 10 subtests; 793 Flutter tests (one optional
visual skip), clean analysis; 33 focused native iOS tests and two inspected native
light/dark visual cases. The exploratory unfiltered native suite's seven host-only
menu/semantics failures are documented in TESTING.md. Both final runtime commits
passed all five CI gates. PostgreSQL fixtures and seven synthetic real-model cases
passed. Isolated migration replay preserved all 91 tables' original data. Signed
archive/export checks verified 32 device executables each and 24 privacy manifests.

Artifacts: `Documents/FindEZ/AppStore/1.1.1-build112`, including receipts, logs,
previews and `delivery.md`. Product scope, known gaps and 25 acceptance prompts:
`docs/plans/chat-control-center-20261022.md`. Advanced visual search, inbound
connectors, arbitrary autobiographical memory, chat-native project reservations,
and photo-draft structure/save consolidation remain explicitly documented work.
This delivery does not claim the entire future product vision is implemented.

## October 21 — Build 110 onboarding, native menus and chat photos

Full onboarding is restored for incomplete/fresh installs. Created organization IDs
persist through setup, and fresh sign-ins select an owned organization with current
access checks; existing explicit Personal selection is respected. Chat photos can
link to existing items after choosing an exact saved candidate, including typo and
similar-name suggestions. Quantities and existing primary photos are preserved.

The iPhone plus button now has no circle and uses actual UIKit UIMenu for the root,
Attach and Add context menus. Apple controls compact spacing and materials; camera
and gallery still use native UIImagePickerController/PHPicker. Other platforms use
a smaller content-sized fallback menu. Build 1.1.0 (110).

Validation: 788 Flutter tests passed (one existing skip), 44 targeted onboarding/
auth/organization tests, seven native photo-card flows, and direct native menu
interaction verified root/submenu ordering and the selection callback. Light/dark
photo cards and large text inspected. Clean static analysis passed.
Physical camera/gallery, VoiceOver and final TestFlight acceptance remain unverified.

Release: runtime7ef16fc / PR167, all five CI gates passed on run39721774176.
The newer CI Flutter identified hidden ListTile ink feedback; a transparent Material
ancestor fixed it, and seven targeted photo tests plus clean analysis passed.
Apple validated and acknowledged1.1.0(110), delivery
9a4db965-4167-4df5-a26f-f23cd2b1693b. Processing/tester availability not polled.
Verified32 device binaries in archive/export, strict signatures,24 privacy manifests
and production configuration. Final IPA SHA256:
90e896dd9319260f17c3908844c39f4d9f2e46c8abca4c9801d88a712ccc2be8.
Artifacts and native previews: Documents/FindEZ/AppStore/1.1.0-build110.
API49374c1 / PR166 is live with guarded three-file activation,104 unrelated Python
files preserved,health/database200,private endpoints401,and synthetic typo/model
verification. No migration or customer QA writes. Earlier unuploaded mobile package
retained separately under superseded-pre-ci. Physical acceptance remains unverified.


## October 21 - Build 109 delivered: chat sources and connections

Runtime 1724a94 / PR165 adds the anchored plus menu, native iPhone camera and
PHPicker photo library, PDF/TXT/Markdown attachments, saved context chips and
existing Claude Desktop MCP/ChatGPT Actions setup links. Build 108 Space navigation
and menus are retained. 779 mobile tests passed across the full run and corrected
menu checks, one existing skip, clean analysis and seven native simulator flows.
All five CI gates and web preview passed. Physical camera/gallery acceptance is
unverified. Apple validated and acknowledged 1.1.0 (109), delivery
37d70e05-ca15-4050-8b96-8a491992ab0b. Processing/tester availability were not polled.
A clean device build verified 32 binaries in archive/export, strict signatures,
24 privacy manifests and production configuration. Signed artifacts and previews:
Documents/FindEZ/AppStore/1.1.0-build109. API5507499 / PR164 is live; no migration.

## October 21 - Spaces-only inventory entry and Space menus

Lane: fix/mobile-space-navigation-menus-20261021, build1.1.0(108).
Workspace inventory rows and accepted inventory invitations open the scoped Spaces
directory. The normal workspace flow preserves Back to the inventory list and
Ask/Spaces/More. Both Spaces directories share an anchored Open/Rename/Delete
menu with current inventory authorization. Existing removal previews offer moving
contents or deleting them after exact-name confirmation. No backend/schema changes
or customer QA writes.

Validation:772 Flutter tests, clean analysis, enabled production configuration and
14 native Spaces cases passed. Light/dark menus and directories plus large type
were visually reviewed; both final directory previews were refreshed and verified.
All five CI gates and the web preview passed for runtime d2a3606 / PR163. Apple
validated and acknowledged1.1.0(108), delivery aa13a46b-d98b-4883-b7f8-705e511a6d3d.
Verified32 device executables in both archive/export, strict signatures,24 privacy
manifests and production configuration. Signed artifacts, checks and five previews
are preserved privately in Documents/FindEZ/AppStore/1.1.0-build108. Apple processing
and tester availability were not polled. Physical-device acceptance remains pending.

## October 21 — Build107 delivered

Apple validated and acknowledged1.1.0(107), runtime9cc6de6 / PR162, delivery
62acc207-dba0-42c5-a39b-5542c31e20ee. All five CI gates and both runtime web previews
passed. The signed archive/export contain32 verified device executables each;
strict signatures,24 privacy manifests and production configuration passed.
Artifacts/previews/receipts remain private in Documents/FindEZ/AppStore/1.1.0-build107.

758 Flutter tests,1,276 Python tests plus10subtests, clean analysis, enabled
production-config check and11 native extraction cases passed. Both themes were
visually checked with1000-item compact cards. Apple processing/tester availability
were not polled; physical-device acceptance remains pending.

API1d638dc / PR161 activated at2026-10-22T02:16:34Z with3 guarded file replacements,
102 unrelated Python files preserved, healthy service/database and private access
boundaries. New save-status replies use current confirmed receipts. No migration,
customer QA writes, re-import or re-save is required for existing saved extractions.

## October 21 — Compact saved extraction cards

Lane: fix/mobile-compact-extraction-receipts-20261021, build1.1.0(107).
A saved capture now displays its saved/Review counts, one destination Space link,
and an optional details sheet. It no longer expands every receipt item into an Open
button in chat. The sheet builds selected item rows lazily. Unsaved Space pills,
direct select/save, duplicate confirmation and Review behavior are preserved.

Validation:758 Flutter tests, clean analysis, enabled production-config check and
11 native capture cases passed. Both light/dark1000-item receipt screenshots were
inspected; card height stays bounded and the destination opens the exact Space.
No customer QA writes. Signed production archive and Apple acknowledgment pending.

## October 21 — Build106 delivery receipt

Apple validated and acknowledged 1.1.0(106), runtime e02b7b1 / PR160, delivery
c60752ee-c06f-4204-b321-54ffcec9bb21. All five code CI gates passed. The separate
Vercel preview failed; its logs require an unconnected Vercel login. No web runtime
files changed in this lane.

756 Flutter tests, clean analysis, enabled production-config verification,9 native
capture cases and2 native New Chat cases passed. Verified32 device executables in
each archive/export, strict archive signatures,24 privacy manifests and production
configuration. Preserved signed IPA/archive and previews privately under
Documents/FindEZ/AppStore/1.1.0-build106. The first upload attempt could not access
Apple's Defaults.properties; retry outside the sandbox succeeded with the same
validated IPA. Processing and tester availability were not polled. Physical-device
acceptance remains pending.

API144a120 / PR159 is live since2026-10-22T01:40:24Z: three guarded file replacements,
102 unrelated Python files preserved, health/database200 and anonymous private401.
No migration or customer QA writes. Refresh and retry the same failed draft; the
Review record is reused. Destination pills stay with unsaved drafts and tap directly
to select/save in106. New Chat clears prior context and cancels the prior response.

## October 21 — Persistent destination pills and fresh-chat isolation

Lane: fix/mobile-chat-reset-destinations-20261021, build 1.1.0(106).
Writable Space pills belong to each unsaved extraction card and remain available
after follow-ups. A tap selects and saves directly; uncertain records still go to
Review and duplicate creation still needs explicit confirmation. A saving draft can
resume through its existing destination pill.

New Chat and return-to-home clear conversation IDs, draft keys, queued prompts and
reply presentation. Stream cancellation propagates to the response transport rather
than waiting for another event. Late history/import/photo results cannot restore a
reset conversation, and old request cleanup cannot cancel new progress timers.

Validation: 756 Flutter tests, clean analysis, enabled production-config check,
9 native capture tests with light/dark previews and 2 native New Chat regressions.
No customer QA writes. API save receipt repair is separate PR159. Signed device
archive and Apple acknowledgment pending; physical acceptance remains unverified.

## October 21 — Build105 delivered

Apple validated and acknowledged1.1.0(105), runtime9fd9c10 / PR158, delivery
fac9b202-02d0-46f0-91cb-ad371e797d53. All five CI gates passed for both runtime
PR157 and PR158. API1f31f97 activated at2026-10-22T00:44:17Z with nine guarded
file replacements, no migration and96 unrelated Python files preserved.

753 Flutter tests, clean analysis, production-config check,20 native simulator
cases, and1,273 Python tests plus10subtests passed. The first device export was
rejected locally for a cached simulator framework. A clean rebuild verified all
32 archive/export binaries as iOS device code, strict signatures,24 privacy
manifests and production configuration before upload. The correct archive and IPA
are preserved privately under Documents/FindEZ/AppStore/1.1.0-build105.
Processing/tester availability were not polled. Physical haptics, camera/barcode
capture and APNs receipt remain pending. No customer QA writes or test pushes.

## October 21 — Chat polish and unified capture delivery

Lane: fix/mobile-chat-workspace-flows-20261021, build1.1.0(105).
Chat scrolls across the full viewport beneath measured, fading glass overlays.
The composer has suggestion chips; send/backend-ack/first-visible-reply haptics
are discrete. Suggested Space chips select and save immediately (user-selected
behavior); inline links still navigate and duplicate confirmation remains.
Spreadsheet and barcode actions now create chat drafts before destination choice,
with resumable large import saves. The plus menus open immediately, Appearance
starts collapsed, and the chat header has a notification bell. Board notifications
open the team board, while historical accepted/expired invitations are read-only.

Validation: 753 Flutter tests passed plus enabled production configuration check;
20 native iOS simulator cases passed with preserved light/dark previews. Static
analysis is clean. No customer QA writes or test pushes. Physical haptic feel,
camera/barcode capture and APNs receipt need real-device acceptance. Signed105
archive/upload is pending; public App Store submission is not authorized here.
API dependency is PR157, with no migration and separate guarded activation.

## October 21 — Auto Extract build104 uploaded; backend live

Apple validated and acknowledged1.1.0(104), delivery
`90f1ae5e-6571-4476-8647-3bfe62f40fc6`. Mobile runtime43a9a39 / PR155;
API runtimee47deb0 / PR154 and explicitly approved075 are live. The + menu starts
with Auto Extract; image-only uploads extract immediately into durable editable
chat drafts, then require explicit saving. Original FIND/capture/Review paths,
verified links, duplicate approval and safe retry behavior are retained.

749 full Flutter tests plus32 final chat/config checks, clean analysis,26 native
iOS cases,1255 Python tests plus10subtests, synthetic SQL and isolated91-table
preservation/replay checks passed. Configured-model refinement passed.32+32 device
executables,24 privacy manifests and signatures verified; signed artifacts and17
previews preserved in Documents/FindEZ/AppStore/1.1.0-build104. All five CI gates pass for API PR154 and mobile PR155 (run39693439001).
Processing/tester availability was not polled. Physical-device camera and
TestFlight acceptance remain pending. No public App Store submission.

## October 21 — Chat Auto Extract prepared; approved backend live

Auto Extract is first in chat's + menu. Image-only uploads extract immediately;
typed photo questions wait for Send. Durable drafts retain FIND crops/evidence,
support chat refinement and explicit reviewed saving with duplicate checks.
Approved migration075 and APIe47deb0 activated2026-10-21T23:24:51Z after a fresh
backup. Health/database200, anonymous access401;102 unrelated Python files and
customer records preserved. No customer QA writes.

Validation:1255 Python tests plus10subtests;749 full Flutter tests and32 final
chat/config checks; clean analysis;26 native iOS tests;17 previews; synthetic SQL,
91-table restore/replay rehearsal and configured-model refinement probe pass.
API PR154 passes all five CI gates. Signed mobile104 delivery is in progress.
Physical-device camera and TestFlight acceptance remain pending.
See docs/plans/chat-auto-extract-20261021.md.

## October21 — Build103 uploaded; approved074 and API live

The user explicitly approved production074. The guarded activation applied it
transactionally after a fresh backup and published APIba8a2ce. Three runtime files
changed;101 unrelated Python files and existing database functions were preserved.
Health/database return200; anonymous World/private-photo access returns401. No
customer QA writes. Activation:2026-10-21T07:23:34Z.

Apple validated and acknowledged1.1.0(103), delivery`b5928b86-5154-4874-b1b7-db123c0e2220`.
Mobile source14285ce, notification parent6aae4a6; PR151/152/153 all pass five CI
gates.741 Flutter tests, enabled production-config check,20 native iOS cases,
1236 backend tests plus10subtests, and isolatedSQL/data-preservation rehearsal pass.
32+32 device executables,24 privacy manifests and signatures verified;13 previews
and signed artifacts preserved in Documents/FindEZ/AppStore/1.1.0-build103.
Processing/tester availability was not polled. Physical-device acceptance remains
pending. No public App Store submission. See docs/plans/chat-polish-item-management-20261021.md.

## October21 — Build103 validated; migration074 approval pending

PR151/152/153 all pass five CI gates. Mobile14285ce/APIba8a2ce are pushed.
Signed103 passes Apple validation, platform/privacy/config checks;13 native
previews preserved. Guarded deployment and isolated90-table restore rehearsal
pass. Neither074 nor its API runtime has been activated; TestFlight103 has not
been uploaded. Next step: explicit authorization for production074, then guarded
activation and standing-authorized TestFlight upload. Physical device acceptance
remains pending. See docs/plans/chat-polish-item-management-20261021.md.

## October 21 — Chat polish and reviewed item management prepared

Mobile `fix/mobile-chat-polish-20261020` builds on launch notifications for103.
API `fix/api-chat-links-latency-20261020` adds verified links, parallel photo reads,
and reviewed edit/move/price/expiry/reorder actions. User chose reorder requests
for approval, never purchases. Migration074 is additive and rehearsed against an
isolated fresh restore; **production application is not yet authorized**. Apply
074 only after explicit approval, before deploying dependent runtime. No customer
QA writes. See docs/plans/chat-polish-item-management-20261021.md.

## October 20 — Automatic notification permission prepared

Mobile build103 now asks iOS after the first active frame, including before sign-in,
only for notDetermined permission. 727 Flutter tests, clean analysis and the native
Apple alert/Allow/no-repeat check pass. Existing denied/allowed choices and
account-bound registration are preserved. Delivery is pending additional chat UI
and latency fixes requested during this task. No production data changes.
See docs/plans/launch-notification-permission-20261020.md.

## October 20 — Mobile glass polish 1.1.0 (102) delivered

Runtime 08b7f8c on `feat/mobile-glass-polish-20261020`, PR150, refines World
controls, navigation, chat, Spaces, More, and organization/account presentation.
History supports local scoped title search. 714 Flutter tests pass (one skipped),
analysis is clean, 18 native iOS cases pass, and eight previews were reviewed.
All five CI jobs pass on run39548738411; Vercel preview also passes. Signed
archive/export,32+32 iOS executables,24 privacy manifests, configuration and
Apple validation pass. Apple acknowledged build102, delivery `63b221a4-481b-4c23-b19f-8c035385aac0`.
TestFlight processing/availability were not polled; physical-device acceptance
remains pending. No public submission or backend/web/schema/customer-data changes.
Photo-to-inventory provider behavior remains outside this UI task. Details:
`docs/plans/mobile-glass-polish-20261020.md`.

## October 20 — Ask typography 1.1.0 (101) delivered

Mobile-only typography correction is committed on 0e7bf9a / PR149. Smaller native
iOS display heading, regular composer text and lighter labels match the reference
proportions; its exact font identity is not verified. 35 targeted tests, 16 native
simulator cases, clean analysis and all five CI test jobs pass (39545769323;
712 Flutter tests passed, one compiled-config test skipped). Archive/export,
privacy/config and Apple validation pass. Apple acknowledged 1.1.0 (101), delivery
1f58c797-1cae-4824-8efb-c9ce90c5ca59. Processing and physical-device acceptance
remain pending; no public submission. The separate Vercel web preview failed on
unchanged Next.js Google font resolution. No web/API/schema/data changes.
See `docs/plans/ask-typography-20261020.md`.

## October 20 — Ask-first 1.1.0 (100) delivered

Ask/Spaces/More, subtle peach glass controls, organization-wide private Chat and
reviewed inventory/Space creation are delivered on runtime58411f5 / PR148. All
five CI gates pass (39543694110);710 Flutter tests, separately enabled production
config, clean analysis,14 new native cases and161 existing native cases pass.
Approved073 and supporting API are live; customer data was preserved. Apple
validated and acknowledged signed1.1.0(100), deliverycb293add-bf18-49c1-89e1-24692f195964.
TestFlight processing/availability and physical-device acceptance remain pending.
No public submission of100. See `docs/plans/ask-world-mobile-20261020.md`.

## October 20 — simulator audit and beta99 delivered

User requested tests/fixes before App Store submission and allowed Simulator or
Mirroring. The simulator audit found and fixed narrow large-text/keyboard issues
in deletion dialogs, Capture status panels, focused Chat and avatar initials.
Dashboard, permissions and production data remain unchanged. Synthetic identities
only; the excluded founder account was not used.

Final696 Flutter tests, clean analysis, separately enabled production config,
159 native flow tests plus12 focused follow-ups,1,145 backend tests,495 deployed
web tests with matching fixtures, SQL/concurrency and MCP/bundle checks pass.
All five CI gates pass on runtimee219ac5, run39391119476, PR145. Apple acknowledged
signed1.0.9(99), deliverycc288dfb-0fc0-4ea3-8160-03962e8dfc5f. Archive/IPA/evidence
are preserved. TestFlight availability and physical-device acceptance are pending;
public App Store submission was not performed. See
`docs/plans/simulator-release-audit-20261020.md` for coverage and limits.

## October 19 - organization Admin access and beta98

User approved migration072 and a new TestFlight build. The shared directory SQL
now honors effective Organization Owner/Admin access without requiring a separate
workspace membership row. The fix is live for both mobile and web, including
existing installations. The private activation receipt records two corrected
checks, fresh backup, healthy API/database and denied anonymous photo access;
no customer data was changed. Backend PR143 contains the tested correction.

This release increments only mobile version metadata to1.0.9(98), source0dfb9e8.
Native runtime/UI remain build97. Twenty-one workspace/configuration tests pass;
693 previous mobile regressions remain applicable. Signed archive/export, all
31+31 iOS executables,24 privacy manifests and production HTTPS/anon config pass.
Apple acknowledged signed production1.0.9(98), delivery `7d00d31e-465a-4ca2-844b-536721d9a2f3`.
All five CI gates pass (run39382888411), including693 Flutter tests and clean
analysis; the skipped compiled-config gate was separately enabled and passed.
The signed IPA/archive are preserved; SHA256 `3ba1466a8f7d442139227215ec8904c85ca38210faadfb330e4d9cad336af55b`.
TestFlight processing and availability were not polled; physical-device acceptance
remains pending. No public App Store submission was performed.
Artifacts: Documents/FindEZ/AppStore/1.0.9-build98. No public App Store submission
and no testing with the excluded founder account.

## October 19 — organization leave/removal update published

Approved migrations 069/070 and matching API/web changes are live after fresh
backup and passing health/access checks. Apple acknowledged signed 1.0.9 (97);
processing, TestFlight availability and device acceptance remain unverified.
Admins cannot remove the organization Owner; removal offers keep/move or delete
choices. The web item expansion omits duplicate headings. No unrelated Dashboard
changes or founder-account testing. See
`docs/plans/organization-removal-choices-20261019.md` for exact evidence.

## Final submission audit — build 95 delivered; notification arrival confirmed

Signed 1.0.8 (95), source ca5c195, is installed and acknowledged by Apple (375271f5-080e-429c-9054-8b42518280df). All five CI gates 39188238121 pass. Native notification-center delegate registration fixed; user confirmed visible arrival. Camera/barcode/Ask microphone happy paths were user-confirmed on 94. Plans remain hidden. See docs/plans/final-mobile-delivery-20261018.md for completed checks and remaining provider, recovery, share-extension, offline, VoiceOver and cold-tap acceptance. GPU HTTP/origin restriction remain launch blockers; legacy server nonce bypass needs coordinated provider testing. Processing/tester availability not polled; public submission held. This supersedes historical candidate/pending entries below.

## October 18 final native corrections — build 94

Physical build93 exposed failed legal-browser launching. Build94 moves plugin registration and the push channel into Flutter 3.41's implicit-engine callback for the existing UIScene setup. Legal pages prefer the system browser view with external fallback; failed support-mail launches show the contact address. Plans remain hidden. Full suite:659 pass plus one separately enabled production configuration gate; clean analysis;42 follow-up legal/profile tests pass. Signed build and physical re-verification are in progress; do not count pending camera/barcode/mic/provider/push/share-extension checks as passed.

## October 18 final mobile audit — build 93

User requested hiding Plans. The mobile-only visibility flag removes Settings plan/pilot promotion and plan comparison from limit prompts; backend quotas remain enforced. All 655 tests pass (one config gate separately enabled and passing), 53 targeted tests pass, analysis clean. Build93 preserves build92 Apple nonce/deletion/privacy-manifest and restock-loading fixes. Signed export/upload and physical acceptance are in progress. GPU HTTP remains outside this lane and blocks unconditional public-launch signoff; camera/barcode/mic/provider/push acceptance remains pending.

## Final mobile security audit — October 18, build 92 candidate

Native Apple sign-in now binds a fresh SHA-256 nonce to the Supabase request. Apple-linked deletion requests fresh native authorization, verifies the active account, and sends the code to the server revocation flow. Both share-handler frameworks include their own app-group UserDefaults privacy manifest. All 655 mobile tests pass (one configuration test skipped in the general suite); the separately enabled production configuration test passes; analysis is clean. Build 92 signed delivery and exact-device acceptance are in progress. Runtime Apple deletion, blank-chat validation, AASA links, and approved migration 059 are deployed. GPU HTTP remains unchanged under the earlier user instruction and is a launch blocker.

## Chat actions and profile photos — delivered (2026-10-18)

The user approved "Apply 057 and publish build 91." Migration 057 is applied after
a fresh private database backup. API `65c90d4` and web `bee5088` are live. Public health
and database checks return 200; invalid-session Chat and anonymous private-photo
requests return 401. The deployment preserves 87 unrelated Python and 227 unrelated
web runtime source files. No customer QA writes or existing record rewrites.
Private activation receipts: /home/ubuntu/findez-chat-actions-release-20261018.

Chat can prepare item additions/deletions for explicit review and confirmation.
Service-only atomic receipts enforce current role/scope, stale-record protection,
limits, rollback and idempotent retries. Model-written replies use paced fades;
active mobile Chat hides the main header/navigation while keeping Back available.
Older clients receive ordinary model-written guidance until upgraded. The gateway
still batches a text event; upstream token-by-token delivery is not claimed.

The saved Settings photo appears in People, task assignees/creators, file
attribution and activity. Replacements/removal refresh correctly. Circular preview
supports drag, pinch zoom, zoom controls and Reset before explicit Use photo;
preview/export share the same crop and output 512px PNG. Cancel never uploads.
Dashboard content/layout, current inventory permissions and private photos remain.

Validation: 1,032 Python tests plus 10 subtests; 365 branch web tests/48 suites,
types and scoped lint; 651 Flutter tests with coverage and clean analysis.
The one compiled-production-config gate is separately enabled and passes.
Both-theme crop pixels/gestures, Settings, People/task refresh and Chat action
checks pass. SQL replay, real concurrent confirmation/revocation,87-table isolated
restore preservation and synthetic configured-model add/delete probes pass.
All five CI gates pass for API 39170702187, web 39170702070, mobile 39170880574.
The actual preserved web runtime builds/types and route smoke pass; its full
suite retains18 unrelated failures in five older signup/API-key/landing/legal/
account-deletion fixture suites. Do not change unrelated runtime to hide these.

Apple acknowledged signed production 1.0.8 (91), source `79b9abe`, delivery
c6cab1f6-1254-4395-87f7-9e449ad60d18. IPA SHA256:
aa4d26c06fb2a89cbe8ec3bbecee844c063de43a1bb2695e022ddbe0e2242647.
Strict signature, all 31 archive +31 export device executables, production defines
and main.dart target, archive preservation and Apple validation pass. Artifacts
and acknowledgment: Documents/FindEZ/AppStore/1.0.8-build91. Original 90 binaries/
Apple receipts remain intact;91 includes 90's 96b00d3 terms/config source fixes.
Stop at upload acknowledgment: processing/tester availability were not polled;
physical-device acceptance remains pending. Public App Store submission is held.
PRs120/119/121 contain Chat; stacked PRs123/122/124 contain photo consistency/crop.
This receipt supersedes earlier candidate/pending delivery notes below.

## Streaming and focus delivered (2026-10-18)

API17a60ac/webec14cee are live with 89 unrelated Python and 223 unrelated web runtime files preserved. 1,004 Python +10 subtests; 347 web tests/types/lint; 631 Flutter tests/analysis and rendered-pixel checks pass. All five CI gates pass on PRs110/111/112; all five also pass for focus PR113 (run39161964797). The existing branch landing Google-font build/preview failure is outside this change; the preserved actual live candidate builds/types and route smoke pass. The upstream gateway still batches a single SSE text event; client chunk fades/pacing handle that without scripted text.

Apple ACK88: e65c5314-3ab3-4eb1-92d8-290abf9dce21, sourcef440717, IPA83663dd3560322c6c60ce079f978f8681967ba6184608b8db4f6d72f75e89f54. Apple ACK89: 0bdf5216-4d6a-42d8-8e87-d859b16954a0, source4bfe0ff, IPA2cba9bb716e6b52c8f604f99fac995935fe991c6545c9a18ed6c071379fca26a. Both signed/Apple-validated, 31+31 device executables checked, signed archives preserved in Documents/FindEZ/AppStore. Processing/tester availability unverified and not polled; physical-device acceptance pending; public App Store held. No schema changes for streaming/focus.

## Active Chat focus follow-up (2026-10-18)

After Apple acknowledged streaming build88 (delivery e65c5314-3ab3-4eb1-92d8-290abf9dce21), the requested follow-up hides MainShell context/organization header and bottom navigation during an active conversation. Safe areas remain reserved, and Back restores the prior page without replacing ChatPage or its pending stream/draft. New chat restores normal navigation. No Dashboard content/layout changes. 33 focused chat tests and clean analysis pass; signed build89 and device acceptance pending.

## Chunked Chat delivery and fades prepared (2026-10-18)

631 Flutter tests and clean analysis; additional actual rendered-pixel assertions pass in Light and Dark. Signed production build 88 pending.

mobile lane uses incremental model events with paced UI chunks, stable earlier text and Reduce Motion. Tool arguments stay private; tool preambles reset before the final answer. Completion never dumps a queued suffix. No model/provider/config/schema changes, scripted successful answers or Dashboard changes. The current gateway probe returned one SSE text event (436 characters; first text 1.374s, total 1.378s), so upstream token granularity is not claimed. Photo fixes/056 and beta87 are already delivered. Release/physical-device acceptance for streaming remains pending.

# October 18 photo save/return — beta87 uploaded

Apple acknowledged signed production1.0.8(87), source445d3c7, delivery
e421ff27-a8c5-48bb-aef2-9ea6aeaaf8dc. Full627 Flutter tests, clean analysis,
Light/Dark Viewer gallery/return checks and all five CI gates39156943197 pass.
All31 archive and 31 export executables are iOS device code; strict signatures,
production defines/main target and Apple validation pass. IPA/archive preserved
in Documents/FindEZ/AppStore/1.0.8-build87. Stop at this upload acknowledgment:
processing/tester availability were not polled, physical acceptance remains
pending, public App Store stays held. Approved migration056 and matching API/web
are live. Captures return to the saved Space's items, keeping failed drafts open;
the gallery shows crop first/original second. Dashboard content/layout is unchanged.

# October 18 Capture return and original gallery — prepared

Branch fix/mobile-scan-original-return-20261018. Complete Capture saves open the
saved Space's item list with the same API/inventory; partial refresh stays in
Capture. Chat-launched scanning returns its Space before opening Items. In-Space
upload refreshes its current list without a QR offer. The existing swipe gallery
shows API-ordered crop/original photos. Both-theme navigation and Viewer gallery
checks are included. Final full mobile checks and signed production beta87 are
being prepared; migration056/API/web activation await reviewed DB approval.
Live model-written Chat stays active and beta86 is already acknowledged by Apple.
Physical camera/library acceptance remains manual; public App Store stays held.

# October 18 model-written Chat - delivered

The user requested removing scripted/fallback Chat answers and then reported a
photo-attachment request receiving an irrelevant identification report. Backend
0d2f38f removes the deterministic answer paths; final runtime 71c0ca4 keeps photo
answers focused on the actual requested action with truthful capability facts.
Both are live. Every successful text/photo/file Chat reply uses the configured
model. Model errors/empty replies are errors, never substitute assistant answers.
Permission checks, data-only tools, bounded evidence and conditional edit receipts
remain authoritative. No schema, provider configuration, FIND or client UI change.

The old interpreter/answer script is deleted. The model chooses semantic tools on
every turn, including planning and follow-ups. Photo-name matches cannot prove a
Space is empty. Attaching one photo to all existing entries from Chat is currently
unsupported; the model explains the per-item Add photo/Add another gallery flow
instead of listing objects, falsely claiming changes or directing this to Capture.
Customer Dashboard, stored conversations, permissions and private photos remain.

990 Python tests plus 10 subtests pass. All 127 former question fixtures exercise
model invocation in sync/events. Eight actual configured-model cases use synthetic
facts and no customer writes, including Roadrunner requirements/stock, empty
inventory clarification, preferences, uncertain photo and the exact Garage photo
request. All five runtime CI gates pass on 71c0ca4 (39152846348); the initial
0d2f38f run 39152004764 and native increment run 39152005559 also passed.

Production health/db and invalid-session Chat/private-photo denial pass. Initial
overlay preserves 86 unrelated Python files; the two-file follow-up preserves
92. The first non-privileged restart failed, restored the reviewed files and left
the existing service healthy; the corrected privileged restart succeeded.
Private backups/manifests/evaluations/receipts:
/home/ubuntu/findez-model-chat-release-20261018 and its -photo-intent sibling.
No customer inventory, membership, invitation or configuration writes for QA.

Apple acknowledged 1.0.8 (86), native source 326d578, delivery
a0d40e13-003f-4885-a83b-6c7539f9681c. Native runtime is unchanged from beta85;
the completed 623 Flutter tests and clean analysis are reused. All 31 archive/
export executables verify as iOS device code, strict signatures, production
configuration/main target and Apple validation pass. No Apple processing/group
polling followed acknowledgment. Availability and physical acceptance remain
unverified; public App Store submission remains held. Chat behavior is shared
backend delivery and does not depend on a new mobile install. PRs 105 and 106.

# October 18 permissions, private photos and Account — delivered

This entry supersedes the prepared/active rollout notes below. The user approved
"Apply 054/055 and publish the fixes." Migrations 054/055 were applied atomically
after a fresh private backup; backend, web and gateway rules are live. Inherited
Editor stays Editor, deliberate custom/No access remains authoritative, and
administrative access does not silently expose restricted contents. Source is
API b0c04e3 (Python runtime 1c2280c), web eccccc1, mobile 9cec0bc. PRs 102/103/104.
No Founder Dashboard is included; customer Dashboard content/layout is preserved.

Authorized teammates retain photo access through authenticated app requests;
copied URLs grant none. A follow-up accepts existing trusted-origin //storage
locators and rebuilds the two SQL expression indexes. All 16 existing photos are
recognized, 28 authorized member/photo pairs have 0 lookup failures, and an actual
authorized backend Storage download validates as an image. Old public links all
return 404; anonymous application photo requests return 401. No photos, locators
or customer membership/invitation data were rewritten for QA.

The initial gateway template rewrite missed real entrypoint substitution and
briefly prevented startup. The original was restored; the corrected fragment-only
insertion preserves original template bytes and passes all 7 actual-entrypoint
isolated HTTP privacy cases. Gateway/auth/health/database checks pass. Deployments
preserve 79 unrelated Python and 242 unrelated web source files. Private backups,
manifests and live receipts: /home/ubuntu/findez-permission-release-20261018.
Final web: /home/ubuntu/findez-web-releases/permissions-url-compat-20261018/frontend.

Mobile main-page account controls now open the existing compact Profile hub in an
opaque Account Scaffold with safe AppBar/back navigation. Profile editing and
Settings are separate destinations. This fixes the transparent previous-page
overlay and status-bar clipping without changing Dashboard content. Light/Dark
widget checks cover opacity, top insets, navigation and actual private Image
requests; test-font captures are synthetic, not native/device acceptance.

Completed validation: Python 901 + 10 subtests, web 344/46 suites plus types/build
(lint 0 errors, 54 existing warnings), Flutter 623 with coverage and clean analysis,
latest 25 focused profile/Review/photo cases, SQL replay/matrix, two real concurrent
revocations, and the isolated production restore preserving values across 86
tables. Runtime CI is green: API 39115338261, web 39115340558, mobile 39115340763.
No completed regression checks were repeated after push/build.

Apple acknowledged signed production TestFlight 1.0.8 (85), delivery
6a197534-7e09-453d-a1fa-efe1bf9adeec. All 31 archive/export executables are iOS device code;
strict signatures, production configuration/main target and Apple validation pass.
Private IPA and archive: Documents/FindEZ/AppStore/1.0.8-build85. Beta85 supersedes
acknowledged beta84, which missed legacy photo locators and the Account fix.
Older mobile builds need beta85 for private photo/crop loading. Processing and
tester availability were not polled; physical-device acceptance remains pending.
Public App Store submission remains held. Documentation receipts need no binary.

# October 17 invitation handoff delivery

Invitations now target their exact organization/workspace/inventory through the
account-bound mobile root. Manual link/code review is in the organization pill.
All 601 Flutter coverage tests, analysis, native synthetic light/dark review and
all five runtime CI gates pass. Backend/web fixes are published with exact source
preservation and health/denial checks; their five CI gates also pass. No migration
or customer writes. Apple acknowledged TestFlight 1.0.8 (83), runtime 032e86d,
delivery 60b49c4f-fde8-495d-9625-2338908d7cae. All 31 archive/export executables
verify as iOS device code. Processing/tester availability is unverified; no polling.
Real email delivery/two-account physical/fresh-install acceptance remains open.
See docs/plans/mobile-invitation-handoff.md and PRs 99, 100, 101.

# October 17 organization-scoped mobile navigation

Completed mobile lane fix/mobile-organization-scope-20261017, clean start 24bbcac.
Replace the global workspace selector with a top-left organization pill and
organization-contained workspace/inventory navigation. People, Tasks and Files
remain visible in the workspace directory. Preserve dashboard content, Scan,
Ask, Spaces, auth and existing API/schema/data. Personal contains existing
independent workspaces; no customer records are moved. All 588 Flutter coverage tests pass. Native iPhone 16e review covers
organization isolation and both light/dark appearances. Apple acknowledged TestFlight 1.0.8 (82), runtime 8e7ee6b, delivery
10545da8-eadf-447d-be11-de5957dfbc98. All 31 archive/export executables verify as
iOS device code, and strict archive signatures pass. All five automatic CI jobs
pass on runtime source (run 39079363353). Processing/tester availability remains
unverified; no Apple polling or post-push regression reruns. Physical acceptance
remains open. PR 98: https://github.com/tanyasmritivc/main-inventory-app/pull/98. This supersedes the previous global workspace picker design.

# October 17 Space Add Item starts with capture

Mobile fix/space-add-capture-20261017 connects Space Add Item and plus to the same
Scan Photo, Scan Barcode and Import Spreadsheet choices. Existing scoped capture
flows and corrections are preserved; direct manual creation is removed only from
this Space entry point. Eight focused cases and the full 557-test coverage suite
pass; analysis is clean. Native iPhone 16e review confirms the chooser, camera
choice and spreadsheet with the current Space. Apple acknowledged TestFlight
1.0.8 (81), runtime 257bb3e, delivery 0ada0dcc-7654-425e-870a-15607fdeb248.
All 31 archive/export executables verify as iOS device code. Processing/tester
availability unverified; no polling. Automatic checks are tracked in PR 97.
No dashboard, backend, web or schema change. The later deletion follow-up was
canceled when the user confirmed it worked; no memory/chat change was made.
See docs/plans/space-capture-entry.md.

# October 17 simpler mobile context directories

Mobile fix/mobile-context-directory-20261017 replaces the mixed place switcher
with a focused workspace picker and separate Organizations directory. The compact
inventory list keeps team utilities under Workspace options. Dashboard, Scan,
Ask, Spaces and auth are untouched. Failed deletion confirmations keep the typed
name/purge choice; removing the current resource avoids a stale reload. Existing
owner, empty-organization and workspace inventory-retention rules remain.
549 Flutter tests and clean analysis pass; 29 unchanged backend deletion tests
and 21 copied-record cases pass in a network-isolated restored production copy.
CI's newer Flutter exposed a settings Memory-row ink assertion: a transparent
Material wrapper fixes it, with 32 profile tests/analysis passing. A separate
compatibility parent fixes crop-test collection via existing AnyIO; 817 Python
tests plus 10 subtests pass without pytest-asyncio. All five CI jobs pass on
runtime fed141e and parent bac43eb (PR 96).
No production records removed, backend deployment or new migration required.
Historical deletion 501/502 was not reproduced; current routes/auth and today's
successful/protected responses are checked. iPhone 16e fixture review is complete;
real-account final-phone deletion acceptance remains open. Apple acknowledged
TestFlight 1.0.8 (80), runtime fed141e, delivery
30ec26e0-4246-4085-b0cc-42b22bceeb1b. Processing/tester availability unverified;
no polling. Clean archive/export verifies all 31 native binaries as iOS device
code after the first cached-simulator package was rejected. Mobile PR 95 is
stacked on compatibility PR 96. See design/mobile-context-directory/IMPLEMENTATION.md.

# October 17 responsive onboarding follow-up

Beta79 fits the persistent world between actual heading/control bounds through
the production SafeArea wrapper, including keyboard, long tags and wide screens.
The previous QA entry omitted that wrapper and missed the device overlap.
545 Flutter tests pass, analysis is clean; 39 new cases cover ten size profiles,
safe areas, keyboard and large text. iPhone 16e native keyboard/team path visually
reviewed in a disposable app. Auth/data and motion durations are unchanged;
physical-device acceptance and the existing 16 ms performance limit remain open.
Apple acknowledged TestFlight 1.0.8 (79), source 2897788, delivery
527fb98f-8feb-48d9-ad3b-f47a85c28e77. Processing/tester availability unverified;
no polling or post-push/build regressions. See design/onboarding-a/IMPLEMENTATION.md.
Separate follow-ups are complete: web dashboard panels are published as aafcbd5
(PR 93), and the shared Ask first-answer fix is live as f54517a (PR 94). Web has
327 full tests, 16 final focused passes, TypeScript/lint/production build and live
populated/empty Safari review. Ask has 831 full Python tests plus 10 subtests,
165 final focused passes, live populated/empty reads and health/auth checks.
Those lanes preserve 285 unrelated web sources and 91 unrelated backend sources.
No database changes; production migration 053 remains pending separately.

# October 17 interactive mobile setup

First-run onboarding now builds a persistent native canvas world. Team/personal
choices are local until auth, then an account-bound provisioner reuses existing
create APIs and opens the new inventory dashboard. Selection steps advance on
tap; typed names use Done; the empty organization hint is e.g. FindEZ AI.
Personal recap remains Personal / Only you. Provider-first auth follows the
user's later Wispr reference; existing auth handlers are unchanged. Optional
settings questionnaire is preserved separately. Default appearance is already
light and explicit stored choices remain honored. No backend/web/schema or
inventory-dashboard/Space interior changes. Migration 053 remains separately
pending. Baseline 466 tests; final full Flutter suite 506 pass, final focused
motion/onboarding 20 pass after a palette-only correction; analysis clean.
Both iPhone 16e paths recorded at normal speed, keyboard/restart/back/custom and
auth variants visually reviewed. Debug overlay worst UI 59.89 ms / raster 28.804 ms;
strict 16 ms and physical OAuth/email/VoiceOver acceptance are not claimed.
Apple acknowledged TestFlight 1.0.8 (78), source 269f1f0, delivery
5f203ae7-9cdd-437f-b149-eb9383f5241b. Processing/tester availability unverified;
no polling or post-push/build regressions. Full file list, motion audit,
API retry limits and comparison artifacts: design/onboarding-a/IMPLEMENTATION.md.

# October 17 catalog write permissions candidate

Branch fix/catalog-write-permissions-20261017, clean start 16eb6a1. Audit F01/F07
patch adds candidate migration 053 and two service-only catalog transactions.
Anonymous/signed-in direct writes are denied; verified details and equivalent
barcode ownership are protected; lookup responses/private inventory edits stay
compatible. 817 backend passes, 321 SQL PASS notices and real concurrent races
pass. Fresh dump restored with grants in a network-isolated database; migration
and replay preserve all public/auth rows and unrelated objects. Production 053
activation awaits separate approval. Patch 07c6d62 is pushed in draft PR 91. Apple
acknowledged TestFlight 1.0.8 (77), delivery cd2e3a2c-3ca2-4d2c-a2dd-cf6d8f1967ef.
Processing/tester availability unverified; no polling or repeated regressions.
Native code unchanged; prior 466 Flutter passes/analysis reused. GPU/FIND/web untouched.
See docs/plans/catalog-write-permissions.md for all files and rollout boundaries.

# October 16 simplified web inventory sidebar

Apple acknowledged TestFlight 1.0.8 (76), source d3109b3, delivery f8d15676-774f-4d88-9468-d0044da2db33. Native UI unchanged; processing/tester availability not checked. Web sidebar is published and visually verified.

Review is grouped under Your world. Restock, Lent items, Project kits, Smart
collections and Labels are removed from the shared web navigation and command
list; the empty Organize group disappears. Existing routes/data are preserved.
324 web tests, TypeScript, changed-file lint and a normal production webpack build
pass. Five old route-selection cases disappear with the removed entries; the
existing sidebar assertion now checks Review's group and absent links. Live
signed-in Safari visually confirms the exact sidebar. Self-hosted web release:
/home/ubuntu/findez-web-releases/web-sidebar-simplify-20261016/frontend. Its one-file
overlay preserves 285 unrelated source files, including the homepage. Public/auth
checks pass, no schema/backend/customer-data change. Mobile UI is unchanged;
beta76 is a standing-instruction delivery increment, reusing the prior 466 Flutter
passes. No checks repeated after push/build; stop at Apple upload acknowledgment.

# October 16 extraction overlay fix

Owned root-dialog cleanup replaces the mismatched local pop in in-Space photo
upload. Success/error removes exactly the progress route; departing Space routes
cannot receive stale confirmation. Four nested-navigation regressions and the full
466 Flutter tests pass; analysis is clean. No backend/web/schema changes in this
stage. Beta74 was acknowledged (0ebf355, 9106117d-0272-4d90-a140-687db472ee06);
Apple acknowledged TestFlight 1.0.8 (75), runtime 7ec84bb, delivery 2b18a905-cc65-4659-a391-20737ab6ed7e. Processing and tester availability remain unverified; no polling. Existing crop/notification changes remain.
No processing polling or post-push/build regression reruns. Manual iPhone camera,
background push and fresh email acceptance remain pending. Details and all files:
docs/plans/capture-progress-fix.md.

# October 16 per-item scan crop fix

The reviewed adapter now uses the documented item-ID crop endpoint when no URL
is supplied, and reads bbox as x/y/width/height in the stored image frame. Crops
remain independent of confidence and are persisted before job deletion; source
images and Review safeguards are retained. Missing crops fall back to scaled
boxes without discarding detections. The Review and Space toolbars also expose
the notification bell. 814 backend tests plus six subtests, 462 Flutter tests and
clean analysis pass. One-file backend overlay is live with 91 unrelated files
preserved, health 200 and missing-auth scan 401. No schema or customer-data writes.
Apple acknowledged TestFlight 1.0.8 (74), runtime 0ebf355, delivery 9106117d-0272-4d90-a140-687db472ee06. Processing/tester availability remain unverified and were not polled. Real new-camera/device acceptance is pending. Existing
records with missing geometry require a fresh scan. See docs/plans/capture-crop-fix.md.

# October 16 notification and reliability follow-up

Approved migration 051 fixed intermittent workspace creation (legacy UUID codes
violated the existing alphabet check); 052 adds a service-only confirmed invitation
recipient lookup with current sender permission. Both restored-schema rehearsals
and composed SQL pass. Reviewed backend overlay is live; 87 unrelated backend
files preserved. No customer mutations or notifications performed for QA.
Mobile now has a direct inbox bell on primary authenticated routes, badge refresh,
explicit phone-alert setup/test, account-bound registration cleanup and cold-tap
retention. Physical background delivery remains unverified. Ask planning no longer
becomes a literal saved-item search; provider selection and authorization unchanged.
Web auth recovery/resend is published; a fresh real email-link success remains
unverified. 802 backend tests plus six subtests, 329 web and 462 Flutter tests pass; analysis
is clean. Apple acknowledged TestFlight 1.0.8 (73), runtime d212f95, delivery cc0229a0-325c-42f4-90e2-04deec6a302d. Processing and tester availability remain unverified; no polling. Actual iPhone background delivery and fresh email-link success remain manual acceptance. See docs/plans/notification-reliability.md.

# October 16 deletion completion and account pages

Same hierarchy lane, includes workspace controls from 5d5f530. Approved migration
050, reviewed API/cleanup worker and Auth-first Edge handler are live. Explicit
purge preserves empty-only default and shared references; account ownership is
checked before deletion; borrower history remains. Web settings now have separate
category pages, compact layout/menu and persistent visible account navigation.
786 backend tests plus six subtests, 322 web tests, 457 Flutter tests, static
analysis, composed SQL, restored-schema rehearsal and normal production builds
pass. Public/auth/schema/hash rollout passes; no customer deletions for QA.
Final signed-in visual review and beta72 delivery are being completed.
See docs/plans/deletion-completion.md for files, receipts, limits and rollback.

# October 16 hierarchy flow production activation

Lane feat/hierarchy-navigation-20261016 replaces organization/workspace navigation
on both clients and preserves all inventory dashboard/Spaces code. New inventory
is always visible for authorized users; organization switcher entries are real
places; web workspace URLs open Inventories. Both clients add rename/delete menus.
Deletion is owner/admin-only, exact-name, empty-content-only, transactional and
audited. Tanya explicitly approved migration 049 and publication. Private backup
and live-schema restore rehearsal passed; 049 and one reviewed backend runtime
file are deployed. Public/local health/DB health pass, invalid/missing sessions
are denied, direct anon/authenticated RPC execution is denied. No customer
records changed for QA. Web runs web-hierarchy-20261016, preserving unrelated
source and the homepage. Authenticated read-only Safari shows the actual new
directory and Rename/Delete menu. Real writes/cross-client acceptance is pending.

Checks before push: 780 backend, 305 web, 448 Flutter tests; final 33 focused
mobile tests, composed SQL through 049, analysis, TypeScript and changed-file
ESLint pass. Native visual evidence is synthetic, saved in
design/hierarchy-navigation/out. Apple acknowledged TestFlight 1.0.8 (71),
runtime 9bec964, delivery f40d86ad-2880-424d-8aa7-c5e2fb2d8e9b.
PR #90. Processing/tester availability and physical acceptance remain pending;
no processing polling or post-push/build regression reruns.
Details, complete file list, rollback and manual acceptance:
docs/plans/hierarchy-navigation.md.

# October 16 account memory activated on self-hosted production

Tanya explicitly approved migration 048 and the reviewed backend after the source
implementation and TestFlight 70 upload. Migration 048 committed and systemd
findez restarted with the 12 reviewed backend files from runtime 967ab48,
including the PR #88 retrieval dependency. The production Git checkout remains
on main 98597c3 with selective overlays; it was not pulled, reset or cleaned.
Unrelated backend files match their preserved predeployment copies.

Fresh database/runtime backups are private on the VM at
/home/ubuntu/findez-memory-release-20261016. The actual public/auth/extensions
backup restored in a network-isolated disposable container and migration 048
passed there before live activation. Live read-only metadata confirms RLS,
owner-read grants, no anonymous reads/client mutations, service-only RPC and old
collector write guards. Real anonymous PostgREST requests to all five private
memory/history/log tables are denied (42501); local/public health and database
health are 200; memory GET/export/POST reject missing and invalid sessions (401).
No customer records were output or changed for QA. Backup remains on the same
server disk; off-host disaster recovery is not established by this deployment.

The earlier unsafe PUBLIC true memory grants are fixed in production. This does
not establish whole-product security or authenticated device acceptance. Build
1.0.8 (70), runtime 967ab48, was already uploaded successfully; no new binary or
Apple processing poll for this activation/documentation receipt. Web Memory
controls are now published after the normal production-configured webpack build
passed on the server with real fonts. Only the three reviewed Memory UI files
were overlaid; all other source, including the homepage, was preserved.
Source checks remain 772 Python, 302 web, 444 Flutter tests and clean static checks;
no regression-suite reruns after push/build. Live rollout checks are separate.
The web service runs web-account-memory-20261016. Candidate/public pages pass;
signed-out Settings emits the existing server sign-in redirect without protected
controls. Logged-in save/forget and cross-device acceptance remain pending.
See docs/plans/account-memory-implementation.md for evidence, rollback and gaps.

# October 16 assistant retrieval beta delivery

Active lane `feat/assistant-grounded-retrieval-20261016`, starting
HEAD `3e3e095`, implementation `1c44e5e`. The latest user instruction authorizes commit/push and a new
TestFlight build using completed checks, with no post-push/build reruns.
Adds bounded selected-inventory read capabilities, recorded-field answers,
conversation-bound follow-ups, linked document metadata/current notes/events,
guarded conditional literal edits and safe handoffs for unsafe chat writes.
An HTTP test exposed inventory scope loss before SSE consumption; the local fix
retains validated inventory/actor and effective owner across stream/deferred work.
No provider/model selection, FIND transport, schema, dependencies or client UI
change. 127 synthetic dataset cases; 727 full Python tests plus six subtests,
296 web tests, 434 Flutter tests, clean Flutter/TypeScript analysis, 29 connector
tests and the bundle check/test pass. Live providers, storage/RLS, two-client and
physical-device acceptance remain unverified. See
`docs/plans/assistant-grounded-retrieval.md` for mapping, evidence, changed files,
security gates and ordered next steps. Apple acknowledged signed TestFlight 1.0.8 (69), delivery
`dce3e75e-aaba-4994-b609-5953086d88b6`. Production archive/export succeeded;
no post-push/build checks or processing wait per user instruction. Artifacts and
receipts: `Documents/FindEZ/AppStore/1.0.8-build69`. PR #88. Processing and tester
availability are unverified. No backend deployment or schema changes.

# October 16 mobile place flow follow-up

Build 67 retained old organization, workspace management and Search routes. The
build 68 source updates organization/workspace/settings styling, returns to the
workspace home on organization workspace selection and limits Search to the
selected workspace's inventories. A production-connected iPhone 16e simulator
confirmed the new organization and Search screens, workspace selection, real
Tasks/Files responses, and Space Create/Cancel without blank navigation. No
customer data was written for QA. 434 Flutter tests pass with coverage; 29
focused organization/home/hierarchy tests pass after the final accessibility
change; static analysis is clean. All five exact-runtime CI jobs pass on
`1345ba7` (run `38981201657`), including 434 Flutter, 565 backend and 296 web
tests. The signed 1.0.8 (68) IPA passed Apple validation and Apple acknowledged
upload `72770f34-21ab-4514-bcc8-7b22ac97b299`. Strict package checks verified
the production entry/configuration, both signatures, fonts and 31 iOS-device
executables. IPA SHA-256:
`a63e0a051220bf305a3813f8e45a87242478cc3a2b029c9c63cffed506471e4d`.
Receipts, IPA and archive are in `Documents/FindEZ/AppStore/1.0.8-build68`.
Apple processing and tester availability are pending; no wait per Tanya's request.
No public App Store submission or backend/web/schema change.

# October 16 mobile place home delivered to TestFlight

PR #87 on `feat/mobile-place-switcher-20261016`, runtime `9b66023`. Apple
acknowledged FindEZ 1.0.8 (67), delivery
`8b0f89b7-a938-47fd-804a-c525d6bb7964`. Apple validation passes. All five exact-runtime
CI jobs pass: 430 mobile, 565 backend and 296 web tests, PostgreSQL permissions and
AI connectors. Local full Flutter coverage and static analysis pass. Strict app
and Share Extension signatures, production origins, bundled fonts, fixture
exclusion and all 31 device-platform native executables pass. The first cached
simulator-library package was rejected locally and never uploaded; clean rebuild
passed. Receipts, archive, IPA, checksums and verifier are preserved in
`Documents/FindEZ/AppStore/1.0.8-build67`. IPA SHA-256:
`633886e4d737f8b25fe55b8364f88c4e74e48beba7e413b3e9037ea959645ffb`.
Processing/group availability is pending; no processing wait per Tanya's request.
No public App Store selection/submission, web/backend/schema publication or
customer QA writes. Physical acceptance remains separate.

Workspace home and grouped place switcher replace the root Your world drilldown.
Account preferences restore authorized Personal/workspace context before home;
API inventory sessions remain independent. People contains Leave. The reported
blank space-creation screen is reproduced and fixed at the nested-dialog navigator.
Four iPhone 16e fake-data screenshots and two reference pairs are in
`design/workspace-switcher/out/`; native preference restore survived relaunch.
The isolated simulator visual entry intentionally does not serve real Tasks,
Files or inventory content; it must not be mistaken for functional acceptance.
See `design/workspace-switcher/IMPLEMENTATION.md` for files, limitations and tests.

# Current state

## October 16 mobile hierarchy beta uploaded

Apple accepted TestFlight upload 1.0.8 (66), runtime
`8dc9fdd4ad505e0e60f926e1510d1ae4573e143f`, PR #85. Validation and upload
both report no errors. All five exact-runtime CI gates pass (`38873503994`).
Signed app and ShareExtension are 1.0.8 (66); all 31 native executables target iOS
devices, signatures/profiles, production origins/anon key and supplied brand
assets are verified. Durable IPA, archive, checksums and receipts are in
`Documents/FindEZ/AppStore/1.0.8-build66`. IPA SHA-256:
`cf4a48231f5e83e46a7aa1931a07b0abb4680eb5abed3c8b98542963635a2e62`.

Tanya requests TestFlight uploads after completed mobile changes and explicitly
does not want to wait once Apple acknowledges upload. Processing, internal group
assignment and installability have not been verified for 66; the saved
`testflight-delivery.rb status`/`assign` helper can check/assign later. Physical
camera, real email and two-client acceptance remain pending. No public App Store
selection/submission or backend/database deployment. Approved updater-cache
cleanup freed about 3 GB and the native build completed; the earlier disk-space
build blocker below is resolved.

## October 16 mobile hierarchy source implementation

Branch `feat/mobile-inventory-context-20261016` adds the existing web hierarchy to
Flutter without changing backend, database, website, dependencies or native
configuration. Your world -> Personal or organization -> workspace -> inventory
replaces the old Teams shell entry. Existing Team records remain workspaces.
Inventory-scoped Home/Capture/Ask/Find, documents, item/Space edits, imports,
membership/recipient consent, restricted-directory access requests, permitted
rename/delete/leave and shared physical locations use current authenticated APIs.
Account-bound immutable clients, Navigator disposal, partitioned caches and late
response guards keep selections separate. Stored selection IDs are reauthorized;
transient permission-refresh failures preserve drafts with Retry, while confirmed
denial retires the inventory views. Import destination retries do not change the
normal remembered inventory.

409 Flutter tests pass (1m46s) and `flutter analyze --no-pub` reports no issues.
75 targeted backend route/service tests and 59 web compatibility tests pass;
their external I/O is stubbed. All five CI gates pass on implementation `a49f03d`
(run `38872280350`), tracked in draft PR #85. The full parity/file matrix is recorded in
`docs/plans/mobile-hierarchy-parity.md`. The later beta upload is recorded above.
Device camera/universal links,
actual invitation delivery and signed-in web/mobile round trips remain acceptance
gates using disposable accounts. Do not claim production security or physical
acceptance from adapter/widget tests or a successful TestFlight upload.

## October 15 organization actions published

PR #84 runtime `a21ea8d05c77d7328340000271a106d2d8d5a85e` is live on backend
and website with additive migration 047. Organization owners have a compact
three-dot menu with Rename and Delete on directory cards and selected
Workspaces/People pages. Deletion requires the exact current name, current owner
membership and no attached workspaces, including unassigned workspaces. The
service-only database function serializes concurrent workspace creation and
records a durable audit before removing the empty organization, its memberships
and invitations. It never cascades through workspaces or inventories. Personal,
workspace/inventory Rename and the approved homepage remain unchanged.

565 backend tests plus six subtests, 296 web tests, TypeScript, lint (zero errors;
existing warnings remain), production build and all five CI gates
(`38856358205`) pass. Isolated PostgreSQL fixtures check owner permissions, stale
names, blocked nonempty deletion, membership/invitation cleanup and audit/replay.
Three concurrency cases verify both workspace-creation race orders and duplicate
deletes. The live migration transaction preserves all existing public-table rows,
policies, table permissions and existing routine definitions/ACLs. No customer
records were renamed or deleted for QA. Real-component desktop/390px light/dark
checks pass. Signed-in live Safari verifies directory and selected-context menus,
prefilled Rename and disabled-until-confirmed Delete dialogs, using Cancel only.

Build `3hd1z4zQK8kaRdhzoIf3X` runs from
`/home/ubuntu/findez-web-releases/web-org-actions-20261015/frontend`.
Twelve public routes, 23 protected routes, 12 API authentication guards, 57 assets
and backend/database health pass. Original environment and 1,993 previous static
assets are preserved. Private preview and isolated QA database are stopped after
verification. Release receipts and runtime rollback backups are in
`/home/ubuntu/findez-org-actions-20261015/`; non-sensitive copies are in
`Documents/FindEZ/Releases/organization-actions-2026-10-15/`. Roll back the web to
`web-landing-lab-fade-20261015/frontend` and restore the prior collaboration.py
from runtime-backup if needed; keep additive migration 047. No main-branch merge,
mobile update or dependency change is implied by this selective release.

## October 15 approved Lab homepage published

PR #83 runtime `4caa38c32db198555436dd449d521b12eb6cfd43` publishes the
approved Lab design at `/`. Developers, iOS App and session-aware Get
started/Dashboard are the only header actions. Plans, Developers, iOS App,
Privacy, Terms and Contact remain at the very bottom with the copyright.
The main header moves at half page scroll speed while smoothly fading out. At
66px of page scroll it has moved 33px upward and is fully transparent/inert;
returning to the top restores visibility and keyboard access. Reduced motion
uses normal scrolling without the fade. The top announcement banner is removed. `/lab` preserves the original prototype layout and noindex.
The supplied waitlist remains explicitly confirmation-only, without persistence
or an API request. No backend, mobile, database or dependency changes.

288 web tests, TypeScript, changed-file lint and production webpack build pass.
Desktop/390px browser checks verify all retained links, no horizontal overflow or
console errors, scrolling header, absent announcement, waitlist and reduced
motion. Prior publication passed all five CI jobs (`38852281637`);
the fade follow-up is tracked on PR #83. Live verification passes 12 public
routes, 17 protected routes, 23 homepage assets and backend health. Chrome
confirms the published homepage and navigation. Original production source,
environment and prior static chunks are preserved.

The prior homepage-only build `nGSlTwykEqoUG8MlgI06u` is retained at
`/home/ubuntu/findez-web-releases/web-landing-lab-fade-20261015/frontend`.
Receipts and rollback configuration are in
`/home/ubuntu/findez-landing-lab-fade-20261015/`. Immediate rollback target:
`web-landing-lab-scroll-20261015/frontend`, build `JmfJ7pLKgby6LCYTjV_e3`.
The pre-Lab homepage is retained at `web-workspace-hub-20261015/frontend`, build
`hcDimgZUPWFa_3Kt4HoD6`. No merge into main is implied by this selective release.

## October 15 workspace hub and directory published

PR #81 runtime `5a2bc5540cc87f9cb43b5e60bd7b7f6be0fa204b` is live with
migration 046. Team workspaces open an Overview with the directory, assigned open
tasks, permission-filtered inventory activity and current administrator access
requests. Workspace navigation distinguishes Overview, Inventories, People,
Locations, Tasks, Files, Activity and Settings. Personal remains a direct chooser.
Inventory navigation shows Dashboard, Capture, Ask, Items, Locations, Documents,
existing utilities, Activity and Inventory settings within the selected scope.

Directory visibility is separate from inventory access. Current members discover
names and approved descriptions by default; counts require content access. Managers
can hide inventories from members without access. Restricted visible entries lead
to viewer-access requests, with explicit administrator approval, cancellation,
seven-day expiry, membership/authority checks, audited decisions and replay
protection. A request grants nothing. Existing recipient invitation consent and
content authorization remain. Workspace physical hierarchy administration remains
owner/admin-only; ordinary members use permitted inventory locations.

550 backend tests plus six subtests, 276 web tests, TypeScript, changed-file lint,
production build and all five CI gates (`38845755335`) pass. Isolated SQL and
simultaneous approve/approve, approve/cancel, approve/decline tests pass. Restored
copy rehearsal and live migration transaction preserve all original public-table
values and policies, creating no requests or grants. Desktop/390px light/dark
actual-component previews pass. Live signed-in Safari confirms Overview →
Inventories → scoped dashboard/navigation and existing count. A further settings
UI inspection was interrupted by CUA `failedToCreateImageDestination`; settings
behavior is covered by component/API tests. No customer records, memberships,
visibility settings or requests were changed for QA.

Web build `hcDimgZUPWFa_3Kt4HoD6` runs from
`/home/ubuntu/findez-web-releases/web-workspace-hub-20261015/frontend`.
Twelve public routes, 29 protected web routes, 17 API authentication guards and
four CSS assets pass; API/database health are good. Receipts and runtime rollback
backups are in `/home/ubuntu/findez-workspace-hub-20261015/`; non-sensitive receipts
are mirrored at `Documents/FindEZ/Releases/workspace-hub-2026-10-15/`. Rollback web
target is `web-creator-rename-20261015/frontend`; retain additive migration 046 if
rolling back runtime. Temporary VM preview and isolated restored-copy database
have been removed. No native app change or upload in this lane.

Remaining planned work: discussions/threads/mentions, richer task-resource links,
workspace AI, calendar/check scheduling, group permissions and enterprise features.
Access-request decisions are currently managed in Overview/People, without new
email/push notifications; the separate member invitation email/code/inbox remains.

## October 15 creator rename published

PR #80 runtime `905923aabaed03d402f73646236a7323b3485151` is live on backend
and website. Organization/workspace owners have Rename on choice cards and
selected-context pages; inventory creators can rename while retaining current
access, alongside existing inventory manager rights. Backend checks ownership
and current access before name-only writes. Stable IDs, scope, memberships and
contents are preserved; Personal remains a fixed context. No migration or mobile
change.

537 backend tests plus six subtests, 268 web tests, TypeScript, changed-file lint,
production webpack build and all five CI gates (`38841525417`) pass. Safari
actual-component desktop/390px light/dark checks pass. Signed-in live Safari
opens/cancels all three Rename dialogs with prefilled current names; no customer
records changed. Twelve public routes, 27 protected web routes, 14 API auth guards
and four CSS assets pass; backend/database health are good. Web build
`zWHbnBwBtqr3dslkvsMpa` runs from
`/home/ubuntu/findez-web-releases/web-creator-rename-20261015/frontend`.
Receipts: `Documents/FindEZ/Releases/creator-rename-2026-10-15/` and
`/home/ubuntu/findez-creator-rename-20261015/`. Backend runtime backups and previous
web drop-in are retained there; temporary release preview is stopped.

## October 15 recipient consent published

PR #79 runtime `8592a4d556352155cee7c619dd6c592a7cc6c7c9` replaces immediate new organization and
workspace membership, and newly granted inventory access, with recipient-bound
pending invitations. Email links, 12-character codes and Notifications open an
explicit Accept/Decline review. Sender cancellation, seven-day expiry, verified
email matching and acceptance-time authority/parent checks are enforced in new
migration 045. Existing memberships/role edits remain. The old immediate-grant RPC
is private and its replacement rejects new membership without consent. Existing
Space/Team code joins still require their established explicit Join action.

528 backend tests, 262 web tests, TypeScript and changed-file lint (zero errors,
one existing warning) pass. Disposable PostgreSQL verifies consent, wrong and
unverified recipients, signup after invitation, email changes, cancellation,
expiry, decline, replay after revocation, sender revocation and changed parents.
Concurrent acceptance/decline/cancellation produces one consistent decision and
at most one membership/audit. All five CI gates (`38837898405`), production build,
restored-copy migration rehearsal and live migration 045 pass. Original public
rows/policies and all existing memberships are preserved. Web build
`zS9LXpYxW5C_txX1tIPK5` runs from
`/home/ubuntu/findez-web-releases/web-invitation-consent-20261015/frontend`.
12 public routes, 27 protected web routes, 11 API auth guards and four CSS assets
pass. Signed-in Safari verifies Invite/Cancel, Notifications and invalid-code
handling; desktop/390px actual-component light/dark review/delivery previews pass.
Production email configuration is verified; actual customer email delivery was
not used as a probe. No customer invitations or membership changes were made for QA.

Receipts: `Documents/FindEZ/Releases/invitation-consent-2026-10-15/` and
`/home/ubuntu/findez-invitation-consent-20261015/`. That remote directory retains
`runtime-backup` and `previous-web-rebuild.conf`. Runtime rollback must retain the
consent schema/guard; the old runtime then cannot add new members immediately.
An initial runtime rollback caused by the legacy Teams redirect check was resolved;
the corrected publication passed without reapplying migration 045. Mobile source
and binary are unchanged; new organization/access invitations use web review links.

## October 15 contextual navigation published

`fix/web-context-navigation-20261015` separates context selection from management.
Organizations expose Workspaces/People; selected workspaces expose inventories,
people, locations, board, documents and activity. Inventory navigation contains
inventory workflows; account navigation no longer offers unscoped inventory tools.
Selection uses quiet cards and creation dialogs, and inventory-name breadcrumbs
open the selected dashboard. Existing team board/files are reused as scoped panels.
Inventory access settings are separated into People, Permissions, Locations and
History. Original backend authorization and APIs are unchanged.

PR #78 website runtime `5d9906f71e3dcc1eb0aadb98890876a33b1c0c15` is live.
Build `Xcfmg3hf5pyC4pQjI61SC` runs from
`/home/ubuntu/findez-web-releases/web-context-navigation-20261015/frontend`.
253 web tests, TypeScript, changed-file lint, production webpack build and all
five CI gates (`38832789463`) pass. Desktop and 390px actual-component Safari
previews verify both themes and creation dialogs. Signed-in live Safari verifies
organization/workspace choice, separate People/Locations/Board/Documents/Activity,
the existing 60-item inventory, inventory access tabs, contextual command menu,
inventory-name breadcrumb, browser Back and refresh. No customer records or
permissions were changed during verification.

11 public routes, 27 authentication guards and three CSS assets pass. Production
configuration and 1,431 prior static assets are preserved; backend/database/mobile
are unchanged. Receipts: `Documents/FindEZ/Releases/context-navigation-2026-10-15/`
and `/home/ubuntu/findez-context-navigation-20261015/`. Web rollback uses that
remote directory's `previous-web-rebuild.conf`. Existing-account membership tools
remain; automatic invitation emails and organization billing are still unfinished.

## October 15 organization and inventory access published

PR #77 runtime `5462d87010f4bc62baf57c5adc21bd8fc8574e15` and migration 044
are live on backend and web. Website build `9OGfGZwNlW6RtjMWJf1ee` runs from
`/home/ubuntu/findez-web-releases/web-organization-access-20261015/frontend`.
Entry: `/organizations`; Personal and independent existing workspaces remain
available. Organizations contain assigned project workspaces; inventories have
explicit inherited/restricted access, member overrides, shared physical-location
attachments and scoped audit history. Existing workspace roles remain `legacy`
until an administrator explicitly saves a new access policy. No demo rows or
inferred organization associations were added to production.

Validation: 516 backend tests plus six subtests, 243 web tests, TypeScript,
changed-file ESLint, production webpack build and all five CI jobs
(`38828116889`) pass. PostgreSQL fixtures cover Acme's 12/6-member client project,
25-member FTC robotics, differing inventory roles, direct DB/legacy-route denial,
revocation, shared locations and recorded-location audit evidence. Restored-copy
rehearsal and locked production migration compare all original public-table values
and policies; all preserved. Live checks: 11 public pages, 20 protected routes,
seven API authentication guards and read-only queries across 25 existing inventories.
Signed-in Safari verified Organizations → existing FTC workspace → its 60-item
inventory → Access and history. Actual-component light/dark 390px previews pass.

Receipts/backups: `/home/ubuntu/findez-organization-access-20261015/` and local
`Documents/FindEZ/Releases/organization-access-2026-10-15/`. Runtime rollback uses
`runtime-backup`; web rollback uses `previous-web-rebuild.conf`. Additive schema
can remain during a runtime rollback because original access is preserved.
Existing-account member assignment works; invitation email delivery, organization
billing and physical-tree reparenting are not part of this release. Mobile keeps
its existing navigation, with server-side restrictions also protecting old routes.

## October 15 centered Ask page published

PR #76 website runtime `80ba01b557dc38e5f24dc8d0472c39be2c56bb28` is live.
Ask uses a centered empty state and composer with a faint static sage/lavender
gradient in both themes. History opens in a bounded dialog; user prompts sit in
right-aligned neutral bubbles, and FindEZ replies remain on the left. Existing
photo, streaming, draft, source and inventory behavior is preserved.

All 238 web tests, TypeScript and all five CI jobs pass (38822672148). Changed-file
lint has zero errors and three existing warnings. Actual-component Safari
previews verify desktop centering, 390px light/dark prompt bubbles and 390x500
history dialogs. Live public/authentication checks pass; a signed-in visual
recheck was unavailable because the existing Safari session had expired.

Build `yM8utqb1HXdG80bVkcZYW` runs from
`/home/ubuntu/findez-web-releases/web-ask-centered-20261015-r2/frontend`.
11 public routes, 20 authentication guards and three CSS assets pass, preserving
production configuration and 1,304 prior immutable assets. Backend/database are
unchanged. Receipts: `Documents/FindEZ/Releases/ask-centered-2026-10-15/final`.
Rollback: `/home/ubuntu/findez-ask-centered-20261015-r2/previous-web-rebuild.conf`.

## October 15 workspace hierarchy published

PR #75 is live: Workspace (Personal or Team), then Inventory, then dashboard.
Physical Spaces belong to inventories. Home, capture/import, Find, Assist/history,
documents, Review, activity, lending, kits and purchase plans retain inventory
context. Account settings and billing remain global. Existing mobile/API routes
remain compatible; the new chooser is website-only.

Website runtime `eb67ce1120128a14ffcd369458cd268187dd62d0`, build
`PTR7zEZHl_uHR-Ay09uw3`, runs from
`/home/ubuntu/findez-web-releases/web-workspace-inventories-20261015-r2/frontend`.
Backend runtime `eb3eee0c0232c7433b25f05541737cc766b134cb` and migration 043
are live. All original values across 21 tables were preserved inside the locked
migration transaction. Historical records with removed account owners keep their
owner IDs; the NOT VALID owner foreign key enforces new writes without rewriting
those records. Documents remain private. No customer records were created for QA.

511 backend/API-doc tests, 237 web tests, TypeScript, PostgreSQL isolation and
record-preservation checks pass. All five CI jobs pass for final runtime in run
38702261152. Desktop/narrow and light/dark previews pass. Signed-in live Safari
verifies Personal and Team dashboards, refresh, scoped capture destinations,
private documents, separate Assist history, selected-Team administration and the
corrected Space toolbar. 11 public routes, 20 protected routes and three CSS
assets pass; 1,241 prior assets and production configuration are retained.

Receipts: `Documents/FindEZ/Releases/workspace-inventories-2026-10-15`.
Remote base record: `/home/ubuntu/findez-workspace-inventories-20261015`;
backend backup: `backend-backup-r2` beneath that record. Final web rollback:
`/home/ubuntu/findez-workspace-inventories-20261015-r2/previous-web-rebuild.conf`.
Runtime rollback retains the additive database schema. Payments remain disabled.

## October 14 original imported fields published

PR #74 runtime `bd1c8a1` preserves ordered original Excel/CSV/JSON source fields
and maps each sheet independently, preventing distinct source rows from merging.
Web and mobile source show Imported details with exact named headers, duplicate
and unnamed positions, nested JSON and empty/zero/false values. Read-only
verification retains all source values in 295 rows across the supplied workbook.
459 backend/API-doc tests, 225 web tests, TypeScript, changed-file lint and Flutter
analysis pass; all five exact-source CI jobs pass (38686833571), including full
mobile tests and PostgreSQL migration checks. Local mobile tests initially ran
out of disk; generated-cache cleanup was completed and a rerun was interrupted.
Migration 042 and three hash-guarded backend files are live, preserving existing
items and unrelated source. The isolated website build `dY0WQXameBIfVROypzxBZ`
at `web-import-columns-20261014/frontend` passes 11 public routes, 17 auth guards
and three CSS checks, preserving configuration and 1,122 prior assets. Receipts
and rollback are in `Documents/FindEZ/Releases/import-columns-2026-10-14` and
`/home/ubuntu/findez-import-columns-20261014`. Existing items were not reimported;
previously discarded fields cannot be recovered automatically. Mobile support is
committed and CI-verified but is not in the existing TestFlight build 65.

## October 14 Settings and navigation correction published

PR #73 runtime `7b44165` is live. Settings Plans/legal links use full-width text
rows, Developer icons stay with labels, and Appearance stays compact. The top
page-navigation dialog resets the independent utility translate, fits short
viewports, keeps its input visible above scrolling results, removes repetitive
section captions and returns keyboard focus on close. 224 web tests, TypeScript,
changed-file lint, production build and all five CI jobs pass (38685597933).
Safari verifies both themes and desktop/390px layouts. Live build
`D-x-qQyJQDdszMNcrtfXh` at `web-settings-navigation-20261014/frontend` passes
11 public routes, 17 auth guards and three CSS asset checks, retaining 1,064 old
assets and production configuration. Backend is unchanged. Receipts and rollback
are in `Documents/FindEZ/Releases/settings-navigation-2026-10-14` and
`/home/ubuntu/findez-settings-navigation-20261014`.

## October 14 website clarity published

PR #72, runtime `65226c5a49557a62298b8b9eb499c72a4b8d32f0`, is live on
the existing self-hosted website. The user selected open layouts with quiet
dividers: remove the repeated toolbar title, first FindEZ navigation caption,
duplicate Collections/Space headings, repeated Team tab headings and extra
Project kits Space prompts. Recent items and Spaces use open rows; filters and
secondary actions are lighter, inputs have consistent spacing, Labels tabs are
separated and Review photos no longer fill the page. Contracted/expanded sidebar
states work, with the user's original pinned preference restored after checking.

223 web tests, TypeScript and the production webpack build with actual production
configuration pass. Existing lint warnings remain; all five exact-runtime CI
jobs pass in run `38683070099`. Actual-component fixtures cover light/dark and
narrow layouts; signed-in Safari checks cover the screenshot routes and loaded
inventory. Public release checks cover 11 public routes, 17 protected route
guards and three workspace CSS files. Build ID is `bSG_l1U3Nn-HPx_vC7FHX` at
`/home/ubuntu/findez-web-releases/web-clarity-20261014-r3/frontend`.

The service switch preserves its production environment, unrelated dirty checkout
and 1,006 previous immutable assets. Rollback drop-in is
`/home/ubuntu/findez-web-clarity-20261014-r3/previous-web-rebuild.conf`; the first
release record also retains the original October 12 rollback. Receipts and hashes
are in `Documents/FindEZ/Releases/web-clarity-2026-10-14`, with final delivery in
`published`. Backend process/start time are unchanged; no database changes or
customer inventory writes were made. Pending web branding, pricing and capture
client preparation are included. Pricing remains planned, paid purchasing is
disabled, Shopify remains disabled and newer backend capture receipt/identity
semantics remain a separate deployment. Mobile/TestFlight state below is unchanged.

## October 14 guided tour limited to first installation

Lane `fix/first-install-tour` adds an installation-scoped, durable claim before
any automatic tour display. Existing authenticated/legacy installations migrate
to consumed state. Interrupted starts, backgrounding, sign-in flags and account
changes cannot restart it; opening personal/shared Spaces no longer launches a
second tour. Selected navigation destinations retain spotlight keys so the first
step correctly highlights Home. Setup answers and first-Space creation remain
independent. All 375 mobile tests with coverage pass and Flutter analysis is clean.
TestFlight 1.0.8 (65), runtime `8fbfacd84b1773f9332f55df6be1cc1049c550fb`, is
uploaded, VALID and IN_BETA_TESTING for both existing internal groups. All five
exact-runtime CI jobs pass. The signed app/ShareExtension versions match, all 31
native executables target iOS, production configuration/brand assets are verified,
and Apple validation passes. Simulator upgrade, Space entry and cold restart stay
quiet with the existing session/data retained. IPA, archive, checksums and receipts
are in `Documents/FindEZ/AppStore/1.0.8-build65`.

Vinod's existing private group contains build 65 and only the intended tester, but
external review submission returns Apple's 422
`ENTITY_UNPROCESSABLE.ANOTHER_BUILD_IN_REVIEW`: build 64 is WAITING_FOR_REVIEW.
Build 65 remains READY_FOR_BETA_SUBMISSION, so Vinod cannot install it yet. Retry
the saved private beta helper's `prepare`, then `status`, after build 64's review
finishes. Do not claim 65 is awaiting its own review or already available externally.
Public 1.0.7/build 59 and unselected draft 1.0.8 are verified unchanged. Shopify
stays disabled, no production backend/web deployment occurred, and physical phone
acceptance remains pending.

## October 14 launch reliability candidate and planned pricing UI

Lane `fix/launch-find-reliability` preserves individual captured objects instead
of aggregating names. Owner-bound retry identities, database read-back receipts
and indexed outcomes prevent duplicate retry quantities and silent batch loss.
Both clients keep unconfirmed drafts. Web capture/review requests bind to the
initiating token and ignore late results across accounts. Mobile stops disposed
multi-step saves. Photo ASK exposes identifier/name evidence, unknown quantities
stay unknown and result locations are labelled recorded, without fabricated
physical confirmations. The user defers image-similarity work because FIND source
is unavailable; the live API inspection exposes no such endpoint.

The public `/pricing` page and mobile Settings -> Plans now compare the requested
five tiers with monthly/yearly prices. They are explicitly planned, with paid
controls unavailable and current entitlements unchanged. No live payment link is
invented. Stripe subscription checkout, StoreKit purchase/restore/verification,
new tier enforcement and commercial configuration remain unfinished. Legacy
robotics pricing UI is replaced; its backend is not reactivated or repurposed.

Validation: 455 backend/API-doc tests and six subtests, 223 web tests, TypeScript,
changed-file lint (three existing Assist warnings), clean Flutter analysis and
362 mobile tests with coverage pass. The fictional-config production web build
passes with webpack caching temporarily disabled for disk space; source config
is restored. Safari renders the pricing comparison locally. The arm64 native
simulator app is rebuilt/installed and Plans is checked in Light/Dark, including
annual pricing and navigation back. Light is restored with Plans open. No
customer inventory or answers were written. No migration, production deployment, new TestFlight
binary or public submission. See
`HANDOFFS/2026-10-14-launch-readiness.md` for verified capabilities and release gates.

## October 14 app-wide neutral controls, orange bottom navigation

The user expands this lane to all mobile UI accents and confirms orange should
remain only in bottom navigation. Shared action/selection roles are neutral;
navigation has separate orange tokens. GlassFab uses a grey frosted surface
with a readable icon and quieter shadow. Primary/filled/elevated controls,
category/appearance pills, chat controls, onboarding/tour accents, Teams icons
and invite surfaces inherit neutral styles. Decorative owner badges are also
neutral. Supplied brand artwork, accepted Home counts and semantic statuses
remain. Native iPhone 16e checks cover Find, Space filters/Add menu, Teams,
chat and onboarding, with Space/Teams/onboarding checked in both themes.
The final arm64 debug build is installed; Light mode is restored and Find is
open for review. No inventory/answer saves or chat submissions were made.
Flutter analysis is clean and all 357 mobile tests with coverage pass. A final
parallel run stalled during tooling cleanup; a clean serial rerun passes in full.
Proof is in `Documents/FindEZ/Design/mobile-colors-2026-10-14` using the
`*-neutral-controls-*-native.png` filenames. No new TestFlight upload or public
submission; TestFlight remains build 64.

## October 14 neutral Capture and Find selectors installed in simulator

The user confirms the two requested controls are Scan Barcode/Auto Extract and
Spaces/Teams. Both now use neutral grey glass with primary-text labels/icons;
navigation palette and motion are retained. Existing FrostedSurface handles blur
and the solid high-contrast fallback. Analysis and all 357 mobile tests with
coverage pass. A full arm64 iOS Simulator build is installed and launched on
iPhone 16e (iOS 26.2), replacing the older installed preview. Capture, both Find
selection states and the accepted Home numbers/hints are visually verified.
Proof is in `Documents/FindEZ/Design/mobile-colors-2026-10-14`. This is a local
debug app, not another TestFlight delivery; TestFlight remains build 64.
The user finds Capture's first grey pill too heavy. A Capture-only refinement
lightens its tint and outline and keeps both labels at regular weight. Analysis
and all 357 tests pass again. The rebuilt app is installed and Capture is
visually checked in both themes, then returned to Light mode for review.
Proof: `capture-soft-grey-glass-native.png` and
`capture-soft-grey-glass-dark-native.png` in the same design folder.
Initial native builds hit disk exhaustion. Generated compiler cache and the
temporary build-64 verification extraction were cleared after the durable
release IPA/archive hashes were reverified. Release artifacts and app data are
preserved. Wait for further page instructions; no broad palette pass.

## October 14 Home-only number colours and smaller placeholder

`feat/mobile-color-accents` in `dev/findez-mobile-color-accents` is based on
`3a36026`. The user rejects coloured card fills and scopes this pass to Home.
Only decision numbers use mustard (identifying), purple (to buy), maroon
(out of stock) and forest green (lent), including zero; unknown values remain
neutral dashes. Cards and labels retain the neutral baseline. The white search
field has a 14pt regular grey hint and 17pt entered text; suggestions use 12pt
regular grey text. Other-page experiments are removed from the candidate.
Analysis and all 357 existing mobile tests with coverage pass. All four number
colours and the hint meet 4.5:1 contrast in both themes. The running iPhone 16e
debug simulator is refreshed through Flutter attach/hot restart, and Home is
visually verified with native fonts/icons. Native proof is in
`Documents/FindEZ/Design/mobile-colors-2026-10-14/home-numbers-light-native.png`.
No new binary is uploaded: TestFlight remains 64. Wait for the user's next-page
instructions; no broader palette or layout pass is authorized.

## October 14 backend fixes live; mobile 64 delivered to internal TestFlight

`fix/capture-review-save-boundary` in
`/Users/tanyasmritivictorcharles/dev/findez-capture-save-boundary` is based on
punctuation record `722b5c0`. New mobile/web Capture requests use `preview_only`;
the backend returns signed, account-bound previews without creating Review
rows. Explicit Save persists uncertainty with its original photo/evidence and
retry-safe identity. Chat photo analysis no longer writes Review at all.
All 438 backend/API documentation tests and six subtests, 212 web tests,
TypeScript, changed-file lint (existing warnings only), 357 mobile tests and
Flutter analysis and the placeholder-config production web build pass. Runtime
`19089e9` in Draft PR #68 passes all five CI gates (`38551614029`). Before
deployment, eight existing backend hashes matched the baseline and both new
helpers were absent. The exact combined ten-file backend bundle, patches and
manifest are in `Documents/FindEZ/Releases/capture-save-boundary-2026-10-14`.
The user authorizes deployment. The ten backend files are selectively deployed
with guarded hashes and backups at
`/home/ubuntu/findez-capture-fixes-20261014.1ztxtg/backup`; unrelated checkout
files are hash-verified unchanged. Service/database health pass, and missing
session/invalid integration-key requests return 401. Read-only production checks
verify reply punctuation, real preview signing, owner binding and the signed
save route without database writes or FIND/model calls. Deployment/live receipts
are beside the source bundle. No migration or historical Review deletion was
performed. New chat/photo behavior is live; updated web source is not deployed
and older Capture clients keep the old contract.

Mobile 1.0.8 (64), runtime `8001b13`, is VALID, APP_STORE_ELIGIBLE and
IN_BETA_TESTING in both existing internal groups, Testers and Internal Pilot
Findez AI, verified at 04:54 PDT October 14. All five exact-runtime CI gates
pass (`38554740296`), along with clean signed archive/export, production
configuration, supplied assets, strict app/extension signatures and all 31
native device-platform checks. Apple validation/upload and processing complete
without errors or warnings, delivery `3dc129af-4c32-48f7-a69d-d55c9e97cdef`.
Receipts, archive/IPA and the phone checklist are in
`Documents/FindEZ/AppStore/1.0.8-build64`. IPA SHA-256:
`a14d1d143abb399f37871fe8fbb16b712d3147d643572bbf0f4d0ac5bd28e393`.
Build 64 enables preview-only extraction and explicit Save with the deployed
backend. No build-64 simulator or physical-device acceptance is claimed;
repeat camera/library upload-cancel-Home, photo chat, explicit Save/retry and
account isolation on a phone. TestFlight 63 remains available with its legacy
Capture contract. Public 1.0.7 stays selected on 59; draft 1.0.8 remains
unselected with manual release. Public App Review and Shopify remain held.

The user subsequently requests build 64 for an existing external tester.
`Vinod Private Testing` contains only that tester, has no public link, and has
build 64 assigned. At 05:08 PDT October 14, beta submission is
WAITING_FOR_REVIEW/WAITING_FOR_BETA_REVIEW, with automatic notification enabled.
Apple rejects a repeat invitation as ALREADY_ACCEPTED; no new invitation was
sent and external build-64 availability is not yet claimed. Existing internal
access continues, the broader External Pilot group has not received 64, and
public App Store selection/release type remain unchanged. Targeted receipts
and the delivery helper are in the build-64 release folder.

## October 14 chat punctuation candidate

Backend-only `fix/ask-response-punctuation` is based on mobile release record
`1604e68`. A shared instruction and reply formatter remove em dash punctuation
from new text, photo, project and document chat replies before emission and
persistence, including legacy EEZY. User messages, tool data, inventory and
answer source/navigation snapshots are unchanged. Existing history is retained.
All 426 backend/API documentation tests and six subtests pass. Runtime `3b1c824`
in Draft PR #67 passes all five CI gates (`38548331842`). Preflight matched four
existing live hashes and confirmed the new helper absent. The exact
five-file bundle, patch and hash manifest are preserved in
`Documents/FindEZ/Releases/chat-punctuation-2026-10-14`. This change is live in
the combined backend deployment above; no migration or new binary is needed.
Shopify remains paused and public App Review remains held.

## October 14 build-63 internal TestFlight delivery

Build 1.0.8 (63) is VALID, APP_STORE_ELIGIBLE and IN_BETA_TESTING in both existing
internal groups, Testers and Internal Pilot Findez AI. Final runtime `8abe3cc`
on `feat/mobile-submission-polish` (PR #62) passes analysis, all 353 mobile tests
with coverage and all five CI gates in `38543470459`. Clean signed archive/export,
production configuration, supplied assets, strict app/extension signatures and
all 31 native device-platform checks pass. Apple validation/upload succeeds;
delivery `81fcc8ae-92f0-4d05-9dd0-e4a0a492e0c1` is COMPLETE without errors/warnings.
Group access and updated test notes are verified at 02:56 PDT October 14.

The beta includes Home Account access and four core tabs, stable regular/medium
weights independent of OS Bold Text, focused chat, concise import, plain setup X,
compact tour, spring navigation, supplied branding and Light default. Neutral
Appearance, inventory/scan choices and scan/QR/import/sharing/save actions use
`GlassControl`, preserving callbacks, busy/disabled states and high contrast.
The native preview caught RawChip's opaque canvas covering the glass outline;
a local transparent canvas fixes it. Light/Dark choices now render continuously.

Native build/install/launch, Home/Account routing, image-backed captures,
Light/Dark Appearance, plain-X setup and empty Ask are observed on iPhone 16e
(iOS 26.2). Automated text entry/paste could not submit a native chat prompt;
active chat/Back/stream acceptance still needs the final phone binary. Other
physical accessibility, camera/barcode, voice, provider auth, APNs, share handoff,
account isolation, full tour/import and store-artwork checks remain pending.
The simulator app is restored to Light; no inventory or setup-answer writes
were performed. No production deployment or schema change is part of this lane.

Durable archive/IPA, verifier, receipts, CI/tests, native screenshots and phone
checklist are in `Documents/FindEZ/AppStore/1.0.8-build63`. IPA SHA-256:
`d9fe4c008add1fd5f35e65fe5cc37bb58bca2596ec759cd8a1a1c62e2b8a6dea`.
The validated pre-glass candidate was never uploaded and is preserved in
`1.0.8-build63-before-glass`. Public 1.0.7 remains selected on 59; draft 1.0.8
is unselected with manual release. Public submission is held. Shopify stays
paused, preserved separately and excluded from this launch.

## October 14 launch excludes Shopify

The user pauses Shopify and keeps it for a later release. Preserve its separate
source lanes, draft PRs and development app/store. This mobile release lane
contains no Shopify client feature or backend configuration. Do not bring its
connector, linked physical-memory UI, owner edits, merchant guide or migrations
042 through 045 into the current launch. Resume Shopify only on a new user request.

## October 14 Home account control and lighter typography in source

Latest continuation moves Profile out of the pill, leaving four core destinations:
Home, Capture, Ask and Find. A small Home header control opens Account and its
existing utilities, with a Back route to the retained Home. Avatar edits and
live unread counts use the same owner-bound store/notifier; late count responses
cannot undo an inbox read. Four-tab indicator geometry preserves the existing
spring, stretch, fixed icons and reduced-motion behavior. Chat focus stays intact.

Shared typography now keeps body and inputs at 400 and caps emphasis at 500,
independent of OS Bold Text. Theme controls, AppText, editable fields and answer
styles use that policy. The old per-screen bold overrides and stored OS-weight
preference are removed. Larger Text, app text size, semantics and other
accessibility settings remain. The changed typography regression fails before
the fix; local full suite passes all 349 tests with coverage and analysis is
clean. Actual-widget Home renders are byte-identical with Bold Text on/off in
Light/Dark; Account and four-tab layouts are also checked. These changes are delivered in internal build 63. Physical acceptance remains
pending. No production or public submission change; Shopify stays excluded.

## October 14 focused chat and concise spreadsheet import in source

Latest mobile-only continuation on `feat/mobile-submission-polish` adds a minimal
spreadsheet ready view and conversation focus within the existing shell. A sent
message hides the pill; pinned Back restores the previous tab without replacing
ChatPage or losing its draft, conversation ID or streamed reply. Re-entering Ask
resumes that conversation, and New chat restores tabs and the empty prompt.
Import validation, processing, failures and actual result counts remain intact.
The original focus regression fails before the fix. Light/Dark, retained request/
draft, reset, previous-Find return, keyboard/large-text and pinned-scroll checks
are in `mobile/test/chat_focus_test.dart`. Local analysis and all 350 mobile tests
with coverage pass; the full local suite uses `--concurrency=1` after the parallel
run stalled and was stopped. Final build-63 source passes all five CI gates.
Actual-widget sample renders cover both themes, with narrow/large-text import
layouts, preserved in Documents/FindEZ/AppStore/mobile-polish-20261014.
These changes are delivered in build 63. Physical chat/import acceptance and
public review remain pending; Shopify stays paused and excluded.

## October 13 mobile pre-submission polish in source

Lane `feat/mobile-submission-polish` in `dev/findez-logo-light-default`, based on
delivered build-62 context `fdec959`, implements the user's latest mobile requests:
no questionnaire wordmark, an accessible plain small X, omission of pictureless/failed
Home thumbnails, compact frosted tour cards with a light scrim, and simple Ask
copy. One navigation pill slides and stretches up to 1.4 while the surface pulses
to 1.06 over 350 ms. Icons and touch targets stay fixed. Reduce Motion cross-fades
without scaling/stretch; high contrast uses solid surfaces.

The supplied October 13 logo ZIP replaces mobile wordmark/mark/icon assets byte
for byte, regenerates native icon sizes, and updates shared web branding. Light
is the default for missing/invalid appearance preferences; saved choices remain.
All 346 mobile tests with coverage and clean analysis pass. All 211 web tests,
TypeScript and production webpack build pass. Sample Light/Dark tour and navigation
renders pass. Exact source `7317590` passed all five CI gates in `38514764506`
(draft PR #62). The subsequent plain-X correction passes 26 onboarding tests.
The iPhone 16e iOS 26.2 native simulator build/install/launch passes; actual Light
questionnaire shows the small X with no background circle or wordmark. The initial
disk failure was recovered by user-approved removal of generated task caches.
These changes are included in internal build 63. Physical acceptance is pending;
no App Review submission or production deployment is performed.

Six iPhone and six iPad screenshots from the supplied ZIPs are COMPLETE in the
1.0.8 en-US draft, in supplied order with verified source MD5 checksums and image
dimensions. Durable assets, manifests and upload receipts are in
`Documents/FindEZ/AppStore/screenshots-20261013`. Version 1.0.8 remains
PREPARE_FOR_SUBMISSION, manual release, with no build selected. The optional
wide creative header is separate from these screenshots. Separate Shopify source
lanes remain disabled, unshipped and paused for a later release; the production
schema is unchanged.

## October 12 setup questions, guided tour and concise Auth delivered

- Runtime `346d9ae`, draft PR #59 stacked on #58, replaces promotional onboarding
  with four optional questions: use, inventory types, goal and collaboration.
  The final user reference is followed with centered FindEZ typography, full-width
  icon choices without radio circles, restrained glass and finite reduced-motion
  transitions. Auth has one heading, inventory copy and optional work-detail
  expansion; identity, provider, recovery and signup eligibility/Terms gates remain.
- Account-bound local pending answers sync after sign-in. Confirmed saves, visible
  retry, serialized edits and Profile → Setup questions are implemented. Migration
  041 stores the latest owned answers in `onboarding_responses`, separate from
  inventory/Teams, with owner reads, backend-only writes, integration-key exclusion
  and auth-account deletion cascade. Operator queries are in
  `docs/onboarding-answers.md`; no admin UI or tracking provider is added.
- Migration/API and public privacy disclosure are live. Backup/database dump,
  composed dirty-router preservation and deployment receipts are under
  `/home/ubuntu/findez-onboarding-20261012`. Active web release is
  `/home/ubuntu/findez-web-releases/web-onboarding-questions-20261012/frontend`;
  unrelated source/config and 813 prior static assets are retained. Public Privacy
  has the October 12 date; unchanged Terms retain October 11. Dedicated review
  account save/read/idempotency and owner-override rejection pass; only its newly
  created QA answer row was removed, restoring its initial state.
- The actual six-step spotlight tour uses concise target-specific instructions,
  opaque theme cards, adaptive measured layout and real Next/Back/Skip controls.
  All 338 mobile tests with coverage and clean analysis pass. Native iPhone 16e
  iOS 26.2 questionnaire completion, selected/multiple-choice accessibility and
  Light/Dark/Auth screenshots pass. All five exact-source CI jobs pass in
  `38346877463`, including 419 backend, 211 web and PostgreSQL isolation checks.
- Clean signed 1.0.8 (62) archive/export, production configuration (actual
  `PREVIEW_ONBOARDING` disabled), strict app/extension signatures, all 31 native
  device executables and Apple validation pass. Upload
  `3ab7200b-5045-499f-accb-2d5f4f7b6f2c` is COMPLETE without errors/warnings;
  build 62 is VALID, APP_STORE_ELIGIBLE and IN_BETA_TESTING. Both existing internal
  groups and saved test notes are verified at 21:49 PDT October 12. Durable IPA,
  archive, receipts, verifier, screenshots and phone checklist are in
  `Documents/FindEZ/AppStore/1.0.8-build62`. IPA SHA-256:
  `ed2721cb8a610a9604e1fb5e9e5bc28264d4ff08ad81fb42628867ec2f259017`.
  Released 1.0.7 (59), manual/unselected 1.0.8 and requested name/subtitle are
  verified unchanged. Physical phone acceptance remains deferred; public App Store
  submission remains held. The build-61 introduction below is historical and
  superseded; the simulator is left on the clean Dark sign-in preview.

## October 12 general inventory categories and walkthrough

- Category source `2384bbd`, draft PR #57 stacked on #56, passes all five CI jobs
  in `38312460669`. 398 backend tests, 211 web tests, TypeScript/changed-file
  ESLint, 319 mobile tests with coverage, clean analysis and disposable PostgreSQL
  category/permission checks pass. Migration 040 is live, preserving all five
  Teams and the existing plan constraint. Five selected backend files are deployed;
  the live Team document access guards are retained in the composed workspace file.
  Backup, migration and verified hashes are in
  `/home/ubuntu/findez-categories-20261012`. API/database health and unauthenticated
  Team-create 401 pass; no real Team or inventory is created for QA.
- Web categories and truthful Space-delete confirmation are live from
  `/home/ubuntu/findez-web-releases/web-inventory-categories-20261012/frontend`.
  Server 211 tests and production webpack build pass. Candidate/public checks
  verify 17 actual authenticated pages, six redirects, public legal documents,
  16 current static assets, exact integration downloads, production origins and
  category bundle markers. All other live source/config is preserved, including
  three unrelated styling files; 758 previous static files remain available.
  Restore `previous-web-rebuild.conf` from that release and restart only the web
  service for rollback.
- GitHub About, README, mobile setup, current product context, learning guide,
  legacy EEZY prompt and customer Team copy describe homes, businesses, labs,
  teams and industry. Editable App Store 1.0.8 has the exact requested name,
  subtitle and broader description; no public review submission or build selection
  is made. Categories are descriptive and do not change plans/access.
- `fix/onboarding-light-dark`, based on `2384bbd`, simplifies the four local
  onboarding examples, shortens copy, removes diagram clutter and uses explicit
  Light/Dark contrast and general inventory examples. All 319 mobile tests and
  clean analysis pass; rendered pages in both themes and 320pt layouts through
  3.4x text are checked. Native iPhone 16e iOS 26.2 compilation and walkthrough
  interactions pass in Light/Dark, including completion and persisted restart.
  All five CI jobs pass on runtime `86669ee` in `38314482069`. Apple validation
  rejects its first 1.0.8+61 export because `objective_c.framework` contains
  simulator slices (90087/91169). The failed signed package and receipts are
  preserved in `Documents/FindEZ/AppStore/1.0.8-build61-validation-rejected`.
  The clean replacement on runtime `5acd4c7` passes all five CI jobs in
  `38336413029`, strict app/extension signatures, production configuration and
  device-platform checks for all 31 Mach-O executables. Apple validation/upload
  pass without errors; delivery `f6a6c33f-7c34-4091-8df7-1c4ebf35e274` is accepted
  at 19:27 PDT October 12. Apple processing is COMPLETE without errors/warnings;
  build 61 is VALID, APP_STORE_ELIGIBLE, nonexpired and IN_BETA_TESTING. Both
  existing internal groups are verified at 19:31 PDT and test notes are saved.
  The clean archive, IPA, checksums, receipts, verifier
  and phone checklist are preserved in `Documents/FindEZ/AppStore/1.0.8-build61`.
  IPA SHA-256 is `527205291de7a52f6c1fff593a7f15acaffa7abc11e9eb830916e6b33c2c22c3`.
  Physical acceptance remains deferred. Released 1.0.7 (59) and manual/unselected
  1.0.8 draft states are verified unchanged after delivery; requested name/subtitle
  remain saved. The historical gateway proposal now explicitly defers to the
  deployed architecture and covers homes, businesses, labs, teams and industry.

## October 12 Space deletion and review lifecycle candidate

- `fix/deleted-space-review-refresh`, based on delivered build 60, adds migration
  039: pending identifications gain an owned stable Space link, cascade when the
  Space is deleted, and retain that link across rename/location edits. Existing
  matching owned records are bound; unassigned records and other users remain
  separate. Full PostgreSQL 17 permissions/documentation suite plus lifecycle,
  foreign-owner and failed-transaction regressions pass in a disposable container.
- Mobile confirms the delete response, invalidates old Find/cache reads, removes
  the deleted Space locally and refreshes Home. A failed review refresh shows an
  unknown count instead of retaining a known-obsolete value. All 317 mobile
  tests with coverage and clean analysis pass, including actual-shell Light/Dark,
  failed deletion/refresh and delayed warmup cases. Web confirmation copy now
  describes the existing destructive behavior accurately. All five exact-runtime
  CI jobs pass on `e3bb2f6` in `38310437658` (draft PR #56). Migration 039 is live;
  its cascade FK and both triggers are verified, all 83 pending records remain,
  and six owned matching records are bound. Database health passes. The private
  pre-migration backup and exact applied SQL are in
  `/home/ubuntu/findez-space-review-20261012`. No new native binary is yet delivered;
  web confirmation copy will deploy with the broader category lane.
- Read-only production schema confirms missing review-Space linkage and zero
  ambiguous names. The user's privately identified account still has Robot Room
  and six pending records, so these are not automatically purged as orphans.
  Migration backfill will associate them with that Space; the next confirmed
  deletion removes them. No real user Space or inventory is deleted for QA.

## October 12 TestFlight delivery and public release status

- The user authorized upload and internal TestFlight delivery. Apple reports
  App Store 1.0.7 selected build 59 as `READY_FOR_SALE`, release type `MANUAL`.
  The US storefront confirms 1.0.7, released `2026-10-12T01:59:13Z`. No public
  release or review-selection action is performed by this delivery lane.
- Apple validation rejected the original 1.0.7 (60) package with closed-train
  `90186` and version `90062` errors after approval of 1.0.7. Only
  `mobile/pubspec.yaml` changes to 1.0.8+60 in runtime `a6ea4c5`. Signed archive
  and export pass; strict app/ShareExtension signatures, unexpired App Store
  profiles, disabled debugging, production API/auth/APNs, anon-role client key
  and compiled feature markers are verified. All five runtime CI jobs pass
  in `38302159412`; original candidate simulator checks apply to identical code.
- Apple validation and upload pass without errors. Delivery
  `87711752-2586-445c-a2a5-ebc12e7b4b94` was accepted at 13:17:03 PDT October 12.
  Apple processing is `COMPLETE` without errors/warnings; the build is `VALID`,
  `APP_STORE_ELIGIBLE`, nonexpired and `IN_BETA_TESTING`. Both existing internal
  groups (`Testers` and `Internal Pilot Findez AI`) include 60, and its test notes
  are saved. Released build-59 selection/release type are verified unchanged.
  The durable package, receipt, script, checksums, phone checklist and report are
  in `Documents/FindEZ/AppStore/1.0.8-build60`. IPA SHA-256 is
  `ab3a606d28932f5d581b2ba3497733c5db9b711a1d5869b5dcc473b3b80401b1`.
  The rejected 1.0.7 artifact remains preserved in its original prepared folder.
  Physical acceptance is deferred by the user; TestFlight availability does not
  prove physical delivery,
  browser legal links, camera/library/voice or account-change behavior.

## October 11 mobile notification candidate

- Prepared on `fix/mobile-notification-permissions` based on legal deployment
  `5b21899`. Existing OS permission can reconnect on launch/resume; a new prompt
  only follows the inbox's Enable action. Denied permission points to Settings.
  Native registration has a 30-second bound and cannot overwrite an outstanding
  result; Dart serializes it and rejects account changes before device writes.
  Device requests capture auth headers. Logout stops OS delivery and clears
  delivered/pending alerts; the next registration reassigns the device token.
- Inbox opening no longer marks everything read. Explicit reads re-fetch,
  preserve newly arriving unread events, retain rows with visible failure copy,
  validate server counts and refresh on visible/resumed timers. Shell counts
  consume fresh snapshots and invalidate late responses. Shells are keyed by
  user and old routes close on account changes. Local stock refreshes no longer
  request permission without a chosen threshold/reminder action. Feed rows are
  plain, with meaningful unread state and no decorative dividers/test button.
- All 312 mobile tests with coverage, clean analysis, Swift parse and native
  simulator compilation pass. Candidate version is 1.0.7 (60), with verified
  production API/auth inputs and no onboarding preview. The user asked to prepare
  it and will test physically later; `devicectl` currently reports the iPhone
  unavailable. Actual camera/library/voice, browser legal links, APNs delivery
  and account-change/foreground/background acceptance are not claimed as passed.
  Signed archive and App Store export completed before interruption. October 12
  verification confirms strict app/ShareExtension signatures, unexpired App Store
  profiles, disabled debugging, production APNs/auth/API, public anon-role client
  key, canonical legal/inbox markers and new native registration handlers in the
  compiled app. All five runtime CI jobs pass on `37c5055` (`38210945770`), draft
  PR #55 stacked on #54. Durable IPA/checksums, verification script/JSON, phone
  checklist and legal/privacy follow-up report are saved in
  `Documents/FindEZ/AppStore/1.0.7-build60-prepared`. IPA SHA-256 is
  `4f07de9e189809ef219a9cf9aa5558cd8a16a1231184b6be188882f7e5c208bc`.
  Existing default launch-image asset warning remains; the native storyboard
  uses the FindEZ text wordmark. No Apple validation/upload/submission occurred
  for 60. Physical checks remain deferred by the user; do not present this local
  package as a TestFlight delivery or change build 59's review selection.

## October 11 canonical legal pages and mobile links

- Web source `1e6a8b3` is live from
  `/home/ubuntu/findez-web-releases/web-canonical-legal-20261011/frontend`;
  draft PR #54 is stacked on notification PR #53. All five CI jobs pass on
  `d459df3` (`38209066849`), which adds the native signup Material correction
  needed by the newer Flutter CI version; its web source is identical.
  Privacy and Terms now share readable public layouts, current factual content,
  working section links and canonical URLs. Mobile opens those HTTPS documents
  in the browser with retry/copy fallback. Redundant public feature pages redirect
  to their actual authenticated tools; the old mega menus are removed.
- Only essential authentication and requested feature storage are in use. The
  informational cookie notice can be dismissed without accepting Terms or
  enabling tracking. No analytics or advertising provider is installed. Signup
  requires an eligibility/Terms acknowledgment and stores a timestamped receipt
  in user metadata. This is an attestation, not verified age or immutable legal
  evidence; sign-in OAuth can still create an account after the continuing notice.
- Official California registry lookup on October 11, with the user's CAPTCHA
  authorization, confirms AI ROBOTS INC (4578465), Active, filed March 16, 2020,
  principal and mailing address 887 Poppy Ct, Sunnyvale, CA 94086. No private
  agent information is published. The legal contact is info@findez.ai.
- Read-only deployed Edge function inspection confirms document/image cleanup
  and ordered owned-row deletion with failure propagation. Its SHA-256 is
  `e55c0a6df8bdaf0102fc6fdf7db048ee0739630117cc6fe81e41c21b067896c1`.
  No real account was deleted. Failed deletion can partially complete; UI and
  notice no longer imply that failure leaves all data untouched.
- Known limits are disclosed: inventory photos have link-accessible public URLs,
  a legacy photo-processing connection is unencrypted, and logs/backups do not
  have a verified comprehensive retention schedule. The user's October 4
  withdrawal of FIND transport changes is preserved. Text changes do not fix
  these engineering issues. Private image access, TLS, retention/processor audits
  and a documented privacy-request/breach procedure remain follow-up work.
- Counsel should review minor/guardian and school agreements, country-specific
  eligibility and data-transfer requirements, legal bases and processor terms,
  consumer remedies, liability limits and effective assent. Worldwide Apple
  availability and a 13+ checkbox do not establish worldwide compliance. Relevant
  primary guidance: [FTC schools and COPPA](https://www.ftc.gov/business-guidance/resources/complying-coppa-frequently-asked-questions),
  [FERPA vendors](https://studentprivacy.ed.gov/resources/responsibilities-third-party-service-providers-under-ferpa),
  [EU children's safeguards](https://commission.europa.eu/law/law-topic/data-protection/information-business-and-organisations/legal-grounds-processing-data/are-there-any-specific-safeguards-data-about-children_en),
  [ICO storage exceptions](https://ico.org.uk/for-organisations/direct-marketing-and-privacy-and-electronic-communications/guidance-on-the-use-of-storage-and-access-technologies/what-are-the-exceptions/).
- Web: all 210 tests, TypeScript, changed-file ESLint and production webpack
  build pass. Safari verifies readable Privacy/Terms, section navigation,
  notice dismissal and absence of the old menus. All 301 mobile tests with
  coverage and clean analysis pass, including legal-link and signup gates;
  native camera/library/voice and
  push acceptance are required for a future binary. Build 59 App Review is held
  unchanged; this lane does not upload or resubmit it.
- Server build and 210 tests pass. Candidate/public checks verify both legal
  documents, canonical URLs, five redirects, 18 sign-in guards, static assets,
  exact API docs, production origins, headers and zero production dependency
  vulnerabilities. Both services are healthy; 702 previous static files are
  retained. Source manifest and rollback drop-in are beside the release. Safari
  confirms the deployed Privacy layout and absence of the old menus.

## October 11 notification inbox refresh

- Web runtime `0189a17` is live from
  `/home/ubuntu/findez-web-releases/web-notification-refresh-20261011/frontend`,
  draft PR #53 stacked on #52. Read state and bell snapshots stay in sync;
  stale requests and sender-document broadcast echoes are invalidated, visible
  inboxes refresh on focus/poll, and failed refreshes retain rows with an error.
  Read writes re-fetch instead of assuming no new events arrived.
- All 203 web and 380 backend/API-doc tests, TypeScript, webpack builds and five
  CI jobs pass (`38204481906`). ESLint has no errors and one generation-ref
  warning. Safari verifies a fictional update's unread marker and bell clear
  together. Production schema/APNs configuration checks are read-only; no actual
  push was sent. Physical APNs delivery and native permission/read races remain
  for the later mobile lane; existing App Review submission is preserved.
- Candidate and public title/headers, 18 page guards, static assets, exact API
  reference and production origins pass. 622 previous static files are retained;
  dependencies and all other live source stay unchanged. Restore the release's
  `previous-web-rebuild.conf` to the existing drop-in and restart only the web
  service for rollback. No backend runtime or schema is changed.

## October 11 professional web polish

- Runtime `6960b2d`, draft PR #52 stacked on #51, is live from
  `/home/ubuntu/findez-web-releases/web-professional-polish-20261011/frontend`.
  AI-only Source Sans 3, safe Markdown, collapsed Sources, plain history,
  message-scoped pending status, reduced decorative chrome, actionable Home
  attention counts, contextual pipe titles and remembered desktop pinning are
  delivered. Existing app fonts and routes are retained.
- All 195 web tests, TypeScript, webpack builds and five CI jobs pass
  (`38203294862`). Changed-file ESLint has no errors; existing warnings remain.
  Production dependency audit reports zero known vulnerabilities. Safari verifies
  dark/light replies, Sources, pin resizing, Home/settings/feed appearance and
  narrow navigation isolation. Local content was fictional, not recognition QA.
- Candidate and public HTTPS checks verify title/headers, 18 guarded pages,
  static assets, exact API docs and production origins. Unrelated live global
  CSS/dialog/import styling is preserved and 527 previous static files retained.
  Both services are healthy. Restore the release's `previous-web-rebuild.conf`
  to the existing systemd drop-in and restart only `findez-web` for rollback.
  Notification behavior and canonical legal/mobile content remain separate lanes.

## October 11 Ask photo reply clarity

- Shared backend runtime `fefcfe9` is deployed for web/mobile photo chat. Replies
  group duplicates, summarize stock and uncertainty once, skip generic unknown
  name matches and omit noisy categories. Scenes with several labels and no
  product identifiers use validated selection of up to three existing subject
  labels, with a bounded optional request and deterministic fallback. The
  original FIND evidence and Review records remain authoritative; this is not a
  guarantee of recognition accuracy or a rewrite of saved conversations.
- All 376 backend/API documentation tests and all five exact-runtime CI jobs pass
  (`38195426179`). Live synthetic-label consolidation took 4.66 seconds. Deployed
  hashes match; the configured `https://findez.openstack.ftctools.com` API passes
  health/database checks and rejects unauthenticated photo requests with 401.
  Backups and verification are in `/home/ubuntu/findez-ask-photo-20261011`.
  Draft PR #51 is stacked on #50. No client binary, web rebuild or migration is
  needed. New-photo user acceptance remains unverified.

## October 8 App Review corrections

- Apple rejected 1.0.7 (58), submission
  `2b777948-f7bd-46b3-bf43-9a2e60074361`, on October 7 with 2.1 AI information
  questions and 2.3.10 non-iOS screenshot status bars. Confirmed in the signed-in
  App Store Connect submission page. Public manual-release status is preserved.
- `fix/app-review-build58`, based on `669dde0`, prepares a policy-only candidate
  59. The developer confirms model inference runs on their servers. Current
  backend source and non-secret process settings route to their FIND and agent
  gateway, without OpenAI runtime/fallback. Submitted 58's mobile policy and Terms
  still contained obsolete OpenAI text. The replacement describes self-hosted
  photo/language processing, optional Apple Speech audio transcription, and
  separately configured external API assistants. Runtime AI behavior is unchanged.
- Native build-58 iPhone 17 Pro Max and iPad Pro 13-inch (M5) captures use the
  existing review account's five sample records. No inventory data is modified.
  One typed sample Ask returns the correct Space and quantity through the live
  service. Screenshots and review reply are preserved under
  `Documents/FindEZ/AppStore/1.0.7-review-fix`; originals remain preserved. All six
  iPhone captures are 1320x2868 and all six iPad captures are 2064x2752. Media
  Manager confirms every smaller family inherits the primary sets with zero
  separate uploads. Both native Ask tests return the correct Space and quantity.
- Runtime `68fbe55` passes Flutter analysis, all 296 tests with coverage,
  formatting and all five shared CI jobs (`37866116183`). Candidate 59 compiles
  for the simulator, opens the corrected policy date, and its compiled debug and
  release text contains the new disclosures without the obsolete OpenAI copy.
  Signed archive and App Store IPA export pass strict signature, App Store
  profile, non-debug, production API/auth and push checks. IPA SHA-256 is
  `f955090596197783cf3818b396c5ee040928f4f9f002630611cea08123e78296`.
- Draft PR #50 is stacked on #49. The durable folder contains the IPA, response
  draft, all 12 PNGs, screenshot ZIP, native policy first-page capture and
  verification records. Initial disk-space failures were recovered by approved
  rebuildable cache/dependency cleanup; all task-booted simulators were stopped.
  The user's continuation authorizes delivery of the prepared correction package.
  Apple validation passes without errors; upload accepted at 18:08:32 PDT,
  delivery `4c3ff9ff-6310-48cb-91ff-79c89af796d3`. All twelve native screenshots
  replace the original primary sets, pass Apple's COMPLETE processing and match
  their source checksums/order. App Store Connect verifies iPad's six direct
  screenshots and the inherited native iPhone set; no other direct sets exist.
  The four-answer AI clarification is sent and visible in Messages (2) at
  18:09 PDT. Apple processing is VALID/APP_STORE_ELIGIBLE, nonexpired, with
  encryption declaration false and internal state IN_BETA_TESTING. Build 59 is
  selected for 1.0.7 and the existing submission was resubmitted at 18:19:39 PDT
  October 8; both submission/version are WAITING_FOR_REVIEW. Release type is
  MANUAL. Physical-device acceptance has not been repeated; public release
  remains held. All five CI jobs also pass on docs head `28f8ffe` in run
  `37867707683`. Durable selected-build, upload-processing and resubmission JSON
  plus the guarded delivery script record the completed actions.

## October 8 landing copy and returning-user navigation

- Implemented on `fix/landing-dashboard-link` in
  `/Users/tanyasmritivictorcharles/dev/findez-web-navigation`, based on `f36ca25`.
  The user explicitly authorizes these landing edits after the interior release.
  The chatbot/database hero paragraph is removed without replacement. Signed-in
  landing visitors receive Dashboard linking to `/home` from server-verified
  identity, then browser session events keep the link current. Shared marketing
  desktop/mobile actions also replace signup/sign-in with Dashboard.
- All 184 web tests with coverage, TypeScript, changed-file ESLint and production
  webpack builds pass. Safari verified the live anonymous hero without the removed
  copy and signup action, then fictional local signed-in landing and desktop/mobile
  marketing Dashboard actions opening Home. The previous live browser session had
  ended; no new production login or data write was made. Final CI evidence is
  recorded on draft PR #49, stacked on the navigation branch.
- Deployed runtime `a4d1fc1` runs from
  `/home/ubuntu/findez-web-releases/web-landing-dashboard-20261008/frontend`.
  Candidate/live HTTPS checks verify the requested paragraph is the only landing
  visible-text removal, anonymous signup, all 18 workspace guards and exact API
  JSON. The production environment, 220 other source/config files, original dirty
  checkout, backend process, existing collection colors and prior static assets
  are preserved. Restore this release's `previous-web-rebuild.conf` to the existing
  systemd drop-in, reload systemd and restart only `findez-web` to roll back.
  Landing animation/assets, interior source, backend, mobile and schema are
  unchanged. Existing workspace server guards still authorize data.

## October 8 web navigation follow-up

- Implemented on `fix/web-navigation-hover` in
  `/Users/tanyasmritivictorcharles/dev/findez-web-navigation`, based on `5473694`.
  The earlier uncommitted temporary checkout was gone and was restored from the
  committed web rebuild. Workspace routes now share one persistent shell; each
  page still verifies authentication and keeps its existing URL and parameters.
- Content skeletons replace the full-page Opening message. Desktop navigation
  expands from 72px to 232px on mouse entry, collapses on exit, and overlays the
  page without changing its position. Keyboard labels, tooltips, reduced motion
  and the narrow focus-trapped drawer remain. Home/profile links close the drawer.
- All 181 web tests with coverage, TypeScript, changed-file ESLint and local and
  production webpack builds pass. All five runtime CI jobs pass in run
  `37861622831` on `0cc9f44`. Safari verified fictional local navigation and slow
  reads, then all 18 actual sidebar destinations, live Home data, hover/exit,
  stationary content and public API docs with theme cleanup. This was read-only;
  inventory, membership, key creation and profile saves were not tested by writes.
- Deployed runtime `0cc9f44` runs from
  `/home/ubuntu/findez-web-releases/web-navigation-hover-20261008/frontend`.
  Preflight verified all 18 anonymous workspace guards, public pages, preserved
  landing visible text and exact API JSON. Live HTTPS checks pass. The existing
  Smart Collections heading colors are retained as a recorded runtime override.
  Production environment, dirty original checkout and backend process remain
  unchanged. Prior static assets are retained. To roll back, install this release's
  `previous-web-rebuild.conf` over the existing `web-rebuild.conf` drop-in, reload
  systemd and restart only `findez-web`. Release manifests, build/preflight and
  activation records are beside the deployed frontend. Draft PR #48 is stacked
  on #47's web branch to keep the follow-up diff scoped.

## October 6 authenticated web rebuild

- `web/mobile-parity-rebuild` in `/private/tmp/findez-web-rebuild`, based on
  submitted build-58 record `1e36998`, rebuilds the web interior around the
  current mobile behavior. Draft review targets `release/appstore-build58`;
  targeting the old `main` would include unrelated stacked mobile changes.
- Permanent desktop labels, grouped feature links, searchable navigation,
  a narrow-screen focus-trapped drawer, mobile mark and a real-data Home make
  existing capabilities easier to reach. Spaces remains the actual flat
  personal/shared model; Teams retains its separate membership model.
- Find details follow mobile field order and include permission-aware personal,
  shared and Team photo galleries. Capture has full manual fields and JSON
  spreadsheet import. Existing review, lending, kits, labels, Team utilities,
  notifications, API keys and public documentation remain reachable.
- Ask handles text/photo streams, public answer context, confirmed conversation
  IDs and visible interrupted/save failures. Documents and notes use existing
  upload/rename/link/storage routes with retained failed drafts. Account changes
  discard stale responses and clear private views in rebuilt clients.
- Restock requires item opt-in, separates To buy from On order and confirms an
  absolute arrival count before clearing an order. Lost-response retries reuse
  the saved count. Personal/shared/Team stock uses existing permission-checked
  routes; viewers cannot write stock. Purchase plans remain account/browser-local
  and do not sync with mobile purchase plans or another device.
- Scoped `workspace.css` affects only interior classes. Landing source, its
  styling/assets, public API/downloads, backend, mobile, schema, billing and FIND
  are unchanged. Existing API documentation matches the mounted public router,
  so no contract regeneration was required. New form copy avoids em dashes.
- Local final checks: all 176 web tests across 24 suites with coverage,
  TypeScript, changed-file ESLint (0 errors, 38 warnings) and production webpack
  compilation/prerender pass. Shared exact-head CI status is recorded on the PR.
  Native Safari checks used a fictional local API: desktop Home/navigation, Ask
  query handoff and sources, Find/details/photos, document failure/draft retention,
  Restock ordering/arrival, Settings, 390px Home/drawer and manual Capture fields.
  No production inventory or membership was mutated. Light/Dark theme logic is
  covered by tests; this browser pass observed the device's dark theme.
- Deployed to the existing self-hosted Ubuntu server at `www.findez.ai` on
  runtime `afea356`. `findez-web` runs from
  `/home/ubuntu/findez-web-releases/web-mobile-parity-20261006-live/frontend`
  through its existing Caddy/nginx proxy and production environment. Backend
  service `findez` is unchanged and both services are active. Vercel and Render
  are retired hosting targets and were not used for this deployment.
- The dirty VM checkout was preserved. The isolated release overlays only this
  lane's frontend changes plus the reviewed theme-provider dependency; it keeps
  the VM's unrelated import success colors and all 160 other staged files,
  including deployed public assets/styles/configuration. Production build,
  self-hosted bundle origins, static assets, anonymous guards, HTTPS public
  pages, original landing visible text and exact public API JSON are verified.
- Native Safari observed actual Home data, Documents, Restock and Settings.
  Profile fields and the saved header/sidebar photo load correctly. Legacy
  pending signup completion is bounded to one attempt per account per mounted
  shell to prevent USER_UPDATED recursion and profile API throttling. Save stays
  disabled until profile loads; photo uploads use the backend's `photo` field.
  No inventory or membership was mutated during these checks.
- Previous builds and immutable assets are retained. Deployment, preflight and
  activation JSON records live beside the release. To restore the original web
  build, remove only this task's
  `/etc/systemd/system/findez-web.service.d/web-rebuild.conf`, reload systemd
  and restart `findez-web`; preserve the existing network drop-in.
- Ignored local fixture/environment/build output was excluded. Full live
  multi-account, file upload/storage and collaboration acceptance was not
  repeated and is not claimed. Purchase plans remain browser-local.

## October 5 App Store submission

- The user's final instruction authorizes checking the current mobile app and
  submitting to Apple, superseding the earlier screenshot hold. FindEZ AI
  1.0.7 (58), runtime `9657aed`, was submitted at 2026-10-06 06:06:37.722 UTC
  (October 5, 11:06 PM PDT). Both the version and submission report
  WAITING_FOR_REVIEW. Submission ID: `2b777948-f7bd-46b3-bf43-9a2e60074361`.
- Manual release is preserved. Existing public 1.0.6 (17) remains available
  during review; Apple approval does not automatically publish this update.
- Six supplied 1320x2868 iPhone screenshots and six supplied 2064x2752 iPad
  screenshots are uploaded in order, COMPLETE, with matching original MD5s.
  Earlier draft artwork was backed up before replacement. Original supplied
  screenshots and logo assets were not edited.
- Description, subtitle, promotional text, keywords, release notes and review
  instructions are saved and verified without em dashes. Copy follows the
  supplied AI-memory-for-the-physical-world vision while advertising only the
  current Capture, Ask, Find, sharing and personal-device purchase planning.
- The reviewer account signs in and loads eight live read endpoints. Six
  consecutive inventory reads consistently return five sample items. Public
  support/marketing and privacy URLs return 200. All five exact-runtime CI jobs
  pass in run `37412454402`, including mobile analysis and coverage tests. The
  existing release manifest records 296 mobile tests and Apple/signature checks.
- This pass observed populated simulator Home and Spaces. Further native UI
  automation became unavailable. Full physical-device acceptance was not
  repeated and is not claimed. No inventory, membership, runtime, backend,
  schema, billing, native lifecycle or FIND transport change was made.
- Submitted text/checks are in `appstore/metadata.json` and
  `appstore/submission.json`. Durable original artwork and records are at
  `/Users/tanyasmritivictorcharles/Documents/FindEZ/AppStore/1.0.7-build58`.

## Earlier October 5 simulator preparation

- The earlier user instruction paused immediate Apple submission and asked for a newly
  built simulator so they can capture current screens and recreate artwork.
- App Store 1.0.7 now selects valid/eligible build 58, with MANUAL release and
  PREPARE_FOR_SUBMISSION. Description, release notes and review instructions are
  saved without em dashes. The dedicated review account signs in successfully.
- Supplied iPhone and iPad ZIPs were inspected and extracted without editing.
  Their UI differs from the release source, including Mark as taken. No new
  screenshots have been uploaded and no review submission has been created.
- Simulator runtime source is `9657aed`, the exact source of TestFlight 58.
  The ARM64 Debug build succeeded after approved cleanup of regenerable caches
  corrupted by disk exhaustion. Production API/Supabase configuration and public
  anon role match the release environment; source remains unchanged and clean.
- Build 1.0.7 (58) is installed and launched on iPhone 17 Pro and iPad Pro 13-inch
  (M5), both iOS 26.2. Installed bundle metadata confirms 58 on both. Actual SDK
  screen captures verify populated Home on iPhone and onboarding on iPad.
  Native UI automation became unavailable, so final screen verification used
  the iOS Simulator SDK screenshot command. This is simulator verification, not
  a physical-device acceptance pass. The user can take fresh captures with Save
  Screen or Command-S. No inventory or membership edits were made.
- Simulator app is retained at
  `/private/tmp/findez-build58-simulator-cache/Build/Products/Debug-iphonesimulator/Runner.app`.
  Signed release archives, IPAs and manifests are preserved. Public release and
  screenshot upload remain pending the user's replacement artwork.


Last reviewed on 2026-10-05 during scoped launch-blocker fixes.

## Restrained mobile accents and monochrome Teams (October 5)

- `fix/mobile-accent-consistency` in `/private/tmp/findez-accent-consistency`,
  Draft PR #46 stacked on restock PR #45 (`64c4e47`), delivers internal TestFlight
  build `1.0.7 (58)` on runtime `9657aed`. The user rejected build 57's orange
  Teams list as too orange and requested this page black and white. Create,
  Join and Team-row icons now use neutral foreground; the selected Teams
  segment and bottom-nav highlight are neutral while this page is active.
  Team Documents icons are also neutral, retaining distinct file-type glyphs.
- Other main screens and the Team workspace retain restrained orange action/
  selection roles from build 56: original Signal for filled primary actions,
  readable orange foreground derivatives and 8% selected-control tints in
  Light/Dark. Surfaces and most text remain neutral. Genuine warning/error/
  success meanings, supplied logos, photos and personal avatar colors remain.
  Active purchase counts retain orange with To buy/On order labels and cart/
  delivery icons; zero counts stay neutral. Stock writes, purchase persistence,
  permissions, routes, layouts and shared typography are retained. No backend/
  web/schema/billing/FIND/native lifecycle change.
- Clean analysis and all 296 mobile tests with coverage pass, including existing
  large-text, navigation, save/error, stock and brand-contrast regressions.
  Both themes' actual-shell previews of the five tabs and populated Teams list
  -> workspace -> Documents pass with stubbed data. The complete monochrome
  list/segment/nav and all document glyphs were visually inspected; switching
  to another tab restores its standard shared brand styling. Build 56's earlier
  Team preview covered only its workspace and missed the separate list palette.
- All five exact-source CI jobs pass on `9657aed` (`37412454402`). Signed archive/
  export, deep strict signature, packaged production configuration/public anon
  credential, original SVG/native icon checks and Apple validation pass.
  Apple validation reports no errors at 21:14:19 PDT October 5. Apple accepted
  delivery `b9a53267-2cea-4d13-903f-a885f9e62351` with no upload errors at
  21:16:01 PDT October 5. Processing is COMPLETE/VALID with no errors/warnings;
  APP_STORE_ELIGIBLE, nonexpired and both internal groups (Testers and Internal
  Pilot Findez AI) are verified at 21:20:52 PDT.
- Final archive/IPA and manifest are preserved under
  `/private/tmp/findez-build58-native` and
  `/private/tmp/findez-build58-verification.json`. IPA SHA-256:
  `7673f09a77e21194ac41984b8f89f11f3f58bc7b9c581c3c6cd94da410053d4d`.
  Builds 56 and 57 remain VALID in both internal groups with native artifacts
  and manifests preserved under `/private/tmp/findez-build56-native`,
  `/private/tmp/findez-build57-native` and their matching verification JSON files. Build 57's initial missing-defines export was rejected before upload;
  the verified final IPA and source `6037389` passed all release gates. The
  user's TestFlight screenshot showed its orange list and rejected that density.
  Build 55 passed checks but was not uploaded after the palette request.
- The user chose final verification through TestFlight; physical build-58
  visual/stock/notification acceptance remains unverified. Public App Store
  review and publication remain held.

## Restock planner replacement (October 5)

- The user reported that Shopping List checked items still appeared as needing
  restocking in Find. Checkmarks only persisted an ordered selection; the old
  banner independently counted quantity against thresholds. Replace that mobile
  destination with a Restock planner on `feat/mobile-restock-planner` in
  `/private/tmp/findez-restock-planner`, based on build-53 record `3a08fd1`.
  Build `1.0.7 (54)` is available internally; Draft PR #45 is stacked on
  typography PR #44. The compact follow-up candidate is `1.0.7 (55)`.
- To buy and On order are separate, persisted states. Find/Space summaries,
  Home's To buy action, Ask's summary and the shared Space Restock tab use the
  same purchase rules. Mark ordered immediately stops requesting that purchase;
  it does not change physical stock. Editable quantities, Move to To buy,
  per-item removal, an inventory chooser and copying only the to-buy list are
  available. New post-capture planning chooses specific items rather than
  applying threshold 1 to every item in the category.
- Record arrival asks for the actual total on hand and saves only quantity
  through the existing authenticated personal/Team or membership-authorized
  shared-item route. Persist the absolute count before submitting, retain it
  after a failed/lost response, and finish the purchase only after confirming
  item ID and quantity. Explicit retry saves the same count without double
  addition. Shared viewers cannot save stock. A later drop below an explicit
  threshold reopens To buy; untracked single belongings are not automatically
  treated as low stock.
- Purchase planning and thresholds remain personal, account/device-local, with
  that scope disclosed in the planner. Inventory quantities sync through the
  existing API. Legacy thresholds and checked selections migrate without
  inventing historical order quantities; old account-scoped preferences remain
  as rollback copies. Failed preference writes restore the prior cache and
  surface a retry, malformed saved plans fail visibly, and stale account writes
  are rejected. Local restock notifications follow To buy and cancel evaluated
  ordered/removed items; native permission/delivery acceptance is unverified.
- All 292 mobile tests with coverage and clean analysis pass, including 18
  restock regressions. Phone-sized sample renders and Light/Dark 320pt/2.6x
  action/dialog checks pass. All five exact-runtime CI jobs pass for `98f019e`
  (`37406983954`). Signed archive/export, strict signature, packaged production
  configuration/public anon credential and supplied-logo checks pass. Apple
  validation reports no errors. Apple accepted delivery
  `99fa3764-17eb-4d95-95c9-d02a518324d9` with no upload errors at 20:09:15 PDT
  October 5. Processing is COMPLETE/VALID with no errors/warnings;
  APP_STORE_ELIGIBLE and both internal groups are verified. The user supplied a
  planner screenshot showing migrated 0 to buy / 8 on order.
  Final archive/IPA and verification manifest are preserved under
  `/private/tmp/findez-build54-native` and
  `/private/tmp/findez-build54-verification.json`.
  Final IPA SHA-256: `86f0c084a38542983ed4c4226db3ece8508df6cbdd8f6067a14bfedbbb8dbddb`.
  The user's earlier choice to check through
  TestFlight applies; no physical stock write or full device acceptance is
  claimed. Logo, shared typography, existing inventory data, billing, backend,
  web, database schema, FIND and native lifecycle are unchanged. Public App
  Store review/publication remains held.

- Build 55 addresses the user's wordiness and status-color feedback. The main
  screen contains counts, concise item/stock details and one main action per
  card; explanations move to Info, and editing/removal/back-to-buy actions move
  to each item's accessible menu. Legacy orders with unknown quantities omit
  that detail without inventing a count. Pending stock confirmation stays
  visible. Amber indicates To buy and blue indicates On order in Find and the
  planner; zero counts remain neutral, and labels remain readable without color.
  Purchase persistence, stock confirmation, account and permission rules are
  unchanged. Clean analysis and all 296 mobile tests with coverage pass, including
  22 restock regressions and Light/Dark large-text/contrast checks. All five exact-source CI jobs pass for `5d24797` (`37408858103`), as do
  signed archive/export, signature, configuration/logo and Apple validation.
  Build 55 was not uploaded: the user requested app-wide orange/white/black
  consistency during validation, and released build 56 now includes both changes.
  Artifacts/manifest are preserved under `/private/tmp/findez-build55-native`
  and `/private/tmp/findez-build55-verification.json`. Physical verification
  follows the user's TestFlight preference.

## App-wide typography consistency (October 5)

- The user approved build 52 Home on the physical iPhone with Bold Text enabled,
  then requested consistent typography throughout the app. The same
  `fix/mobile-home-bold-text` lane in `/private/tmp/findez-home-bold-text`, based
  on release record `e123c22`, now implements the complete app-wide change for
  `1.0.7 (53)`; Draft PR #44 describes the final app-wide scope.
- Shared `AppTypography` and `AppText` retain San Francisco and existing font
  sizes, colors, layouts and semantics. With Bold Text enabled, supporting text
  and editable fields use Medium (500); headings, counts and emphasis use
  Semibold (600). Normal styling remains when off, with old 700-900 emphasis
  capped at 600. Intentional monospace code/status text remains monospace.
- The actual OS preference is retained in the inherited typography scope while
  Flutter's blanket 700 override is suppressed below it. All app-owned text,
  input decorations, selectable answers, Markdown and the nested date-picker
  theme use the shared policy. OS-composed text scaling and other accessibility
  preferences remain intact; live preference changes retain routes and drafts.
- All 274 mobile tests with coverage and clean analysis pass, including rendered
  weights for app/framework text and editable fields, real-root preference
  changes, retained drafts and Light/Dark Home at 320pt through 3.4x scaling.
  Build 53 signed archive/export, strict signature, production-config and supplied-logo checks pass. All five CI jobs pass on runtime `afc39ac` (`37398740825`), and Apple validation reports no errors. The exact signed app installed before the user elected to check it through TestFlight; native process launch and app-wide visual acceptance are unverified. Apple accepted the upload with no errors at 19:00:26 PDT on October 5;
  delivery `67e8af04-e91a-4157-aa8d-e758c3222d3b`. Apple processing is `COMPLETE`/`VALID` with no errors/warnings;
  `APP_STORE_ELIGIBLE` and assignment to Testers and Internal Pilot Findez AI
  are verified. The final signed archive/IPA and verification manifest are
  preserved under `/private/tmp/findez-build53-native` and
  `/private/tmp/findez-build53-verification.json`.
  Final IPA SHA-256: `69cf90f89bd2748016fdae6b406d84548f27e7ddac280d775e8a0f913961d6b8`.
- Historical Home-only build 52 (`d37eb49`) passed 270 mobile tests, analysis,
  all five CI jobs (`37393604316`), signed archive/export, production-config and
  supplied-logo checks, Apple validation, and native install/process launch.
  The user confirmed its Home appearance. It was not uploaded after the scope
  expanded; build 53 replaces that local candidate.
- Branding and all routes/data/actions are retained. No backend/web/schema/FIND,
  Stripe/billing or native lifecycle implementation changed. Public App Store
  review/publication remains held; the existing TestFlight request authorizes
  the updated beta and existing internal-group availability.

## Current TestFlight beta (October 5)

- The user explicitly requested the current mobile build on TestFlight and
  reaffirmed using the previously supplied logo. That instruction authorizes
  this beta upload; the public App Store review/submission hold remains.
- `release/testflight-current` in `/private/tmp/findez-testflight-current` is
  based on latest mobile head `671e304`, not the older build-29 Interior v2
  checkout. Runtime source is unchanged; release commit `15b6374` advances the
  version to `1.0.7 (51)`. It includes appearance/branding, Space icons,
  physical-memory onboarding, November pilot copy, and the cold Home-to-Space fix.
- Clean Flutter analysis and all 265 mobile tests pass locally. The underlying
  runtime `ab506f2` has all five CI jobs passing in `37385102041`. The signed
  archive/export passes, the final IPA contains the production compile-time
  configuration, and the Supabase credential is public anon rather than service
  role. Signature verification and Apple server-side validation pass.
- The exported package's brand assets match the committed originals. Its three
  SVGs match the supplied Downloads files except newline formatting, and the
  native icon uses the supplied orange/white mark flattened onto opaque Ink as
  already authorized by the branding lane. No logo was redrawn or generated.
- Apple accepted the upload at 17:01:18 PDT on 2026-10-05. Delivery ID:
  `c005740a-d226-4fcf-a9f6-149c3968939e`. Apple reports `COMPLETE`/`VALID`, `APP_STORE_ELIGIBLE`, and both existing
  internal groups (Testers and Internal Pilot Findez AI) are verified. Final IPA SHA-256:
  `cacb003d9c3f84e733c8a0137b1be499cfa7a8b1ce418af59308a9b30ad601c9`.
- The paired iPhone reports installed `1.0.7 (51)`, and native process launch
  passed after it was unlocked. This is not a TestFlight-app download, visual
  first-frame confirmation, fresh-install/auth check, or full physical acceptance.
  The existing default-launch-image warning and broader release gates remain.
- No backend/schema/FIND, Stripe/billing, public website, Apple screenshots,
  App Store draft selection, review submission, or public release was changed.

## Cold Home-to-Space correction (October 5)

- `fix/mobile-home-space-cold-load` in `/private/tmp/findez-home-space-fix`,
  based on `2758498`, reproduces the observed failure in the actual shell:
  Home is populated, Find registers its destination before its first inventory
  request finishes, and the Space route captures the still-empty list.
- Space navigation now waits for the confirmed inventory read (including an
  active refresh), deduplicates reads and route taps, and refuses a false empty
  destination after a failed read. Retry and genuinely empty Spaces remain valid.
  Exact Space IDs and complete Home inventories are preserved independently of
  Find filters. Late disposed/account-changed reads cannot open a destination.
- All 265 mobile tests with coverage and clean Flutter analysis pass. Five new
  regressions cover actual cold-shell navigation in Light/Dark, failure/retry,
  confirmed empty data, duplicate taps and disposed late reads. The cold-shell
  assertion failed against the original source before the fix.
- Runtime `ab506f2`, PR #42, passes all five CI jobs in `37385102041`.
- Separate backend PR #43 runtime `4ac3c56` deployed private document storage
  after all five CI jobs passed (`37385848403`). Disposable personal/Team
  upload/open/denied foreign access and membership revocation checks pass; all QA
  data removed. Item photos remain public, and processor retention unconfirmed.
- This is source-only, not a newly installed native binary or physical acceptance
  pass. Apple upload/submission remains held, FIND unchanged. The unrelated
  public item-image storage, legal publication and physical release gates remain.

## November pilot date and current launch verdict

- User requested free pilot through **November 1, 2026**, inclusive. The API
  notice, dormant web pricing copy and mobile fallback now use that date, with
  November 2 as the following-day plan copy. Lane: `fix/free-pilot-november1`
  in `/private/tmp/findez-pilot-november`, based on `19da889` / onboarding PR #39.
  `PILOT_MODE=true`, optional `PILOT_ENDS_AT` (still unset in production), public
  visibility flags, Stripe guards, limits and manual activation are unchanged.
  This does not schedule a cutoff, enable payments or charge users automatically.
  Mobile fallback and narrow-card wrapping are source-only for the next approved
  binary; no native build, phone install or Apple upload/submission was performed.
  Active clients receive the API notice on successful Profile refresh; offline
  clients intentionally retain cached values rather than changing their plan.
- All 350 backend/API-doc, 134 web and 260 mobile tests pass, with clean Flutter
  analysis, TypeScript and local web production build. Pilot card regressions
  cover API/fallback copy in Light/Dark at 320pt and 1x/2.6x/3.4x text, preserving
  the existing free tier and failed-read cache behavior. Connector tests, exact
  Desktop bundle check and standalone bundle smoke test pass with lockfile-local
  dependencies (the initial symlinked dependency check had nonhermetic notices).
- Only `backend/app/services/limits.py` and the unused
  `frontend/src/lib/pilot.ts` were selectively copied to production after exact
  pre-change hashes matched. Rollback copies and the isolated web build are in
  `/home/ubuntu/findez-pilot-november.1t5vaz` (private directory). Backend restarted;
  both services are active. The current dirty deployed frontend built successfully
  in isolation, but `/pricing` redirects to `/` and does not render this copy;
  preserve that redirect and existing live web artifact rather than adding a
  pricing screen. Environment-file hashes are unchanged, including FIND and
  billing configuration. A read-only nil-user deployed-service probe confirms
  the exact new notice and unlimited maxima; it creates no account/data. Public
  API and database health from the Mac return healthy. The server's requests to
  its own public API timed out; local service checks and independent public
  checks pass. Public `/pricing` still returns its existing 307 redirect.
- **Not yet ready for broad public launch or Apple submission.** Automated CI
  and simulator passes do not close the physical release checklist. Latest
  mobile feature source is local build-50-era work, while the last verified
  unsubmitted App Store draft selects build 46. The exact final release binary,
  accurate final screenshots and physical fresh-auth/photo/profile/Documents,
  offline draft protection, second-account revoke and real invitation acceptance
  remain outstanding. The cold Home -> Space issue now has a separately tested
  source correction above; final-binary/device acceptance remains outstanding.
- The original storage audit found both documents and item images public. The
  separate October 5 PR #43 deployment above made documents private; item images
  remain public and profile photos private. Public item-photo URLs remain a
  privacy/access concern after revocation. Legal PR #40 is still draft/unpublished
  and needs
  provider/deletion verification and final publication/mobile alignment. The
  user's no-current-customer-training clarification is not proof of all provider
  practices. The existing unencrypted server-to-FIND hop is also a retained,
  documented risk; the user explicitly withdrew changing it. Apple holds remain.

## App Store submission preflight

- The physical-memory introduction is implemented as local `1.0.7 (50)` on
  `feat/mobile-physical-memory-onboarding`, stacked on icon-picker PR #38
  (`bea71f5`) in `/private/tmp/findez-appearance`. Four branded screens teach
  physical memory, Capture/Review, Ask/Find and personal/shared Spaces using
  interactive, code-native sample graphics. Samples are explicitly local and
  do not create a Space, save inventory, request permissions or call APIs.
  Fresh signed-out launch shows onboarding before Auth; Complete/Skip saves
  only the confirmed completion flag. Returning sessions, completed installs,
  queued Space/Team invitations and replay/legacy signup state are preserved.
  Navigation/fade/sample transitions respect Reduce Motion and pages scroll
  independently above the pinned action at large text sizes.
  PR #39, runtime `f6782d3`, passes all 246 mobile tests with coverage, clean
  Flutter analysis and all five CI gates (runtime run `37265597966`, repeated
  on documentation head `ff15a5d` in run `37265970841`). Local targeted
  regressions pass; the final local full-suite compiler rerun stalled on the
  disk-constrained Mac and was stopped after CI passed. A prior local 245-test
  full suite passed before the final compact-answer layout adjustment.
  Native iOS simulator build 50
  passes and the final app is installed/launched locally. Simulator verifies
  sample object/capture/location/question/sharing changes, Dark and Light/Larger
  styling, retained sample location, visible normal-size Ask answer and replay
  returning to Profile. CUA mouse drags did not confirm native vertical scrolling;
  automated scroll/layout tests pass through 3.4x at 320pt. Physical touch,
  VoiceOver, fresh-install/auth and reduced-motion checks remain deferred.
  A follow-up native signed-out cold-launch check reset only the existing
  simulator's completion flag while it was stopped, without erasing app data.
  Build 50 showed the welcome introduction before Auth; all four sample steps
  worked, final Continue opened Auth, and a force-quit/relaunch stayed on Auth.
  Completion was restored to its original confirmed `true` through the UI.
  This is a reset-flag simulator check, not an App Store download or physical
  fresh-install/auth pass. Dark/Default preferences are retained; the simulator
  is now left on sign-in, with no credentials entered during this follow-up.
  No inventory/membership/document data, auth credentials,
  backend/web/schema/FIND, native lifecycle, App Store draft or Apple release
  was changed. Submission remains held; the separate cold Home-to-Space issue
  and broader release gates still apply.

- Optional personal Space icons are implemented as local `1.0.7 (49)` on
  `feat/mobile-space-icon-picker`, stacked on brand PR #37 (`1d49e27`). Tap the
  leading icon in personal/owned, joined/shared or Team Space lists to open a
  searchable 24-icon picker, with Automatic reset and explicit Save/Cancel.
  Choices are saved per account and stable Space/share ID on this device only;
  they survive rename/restart and do not change shared data or permissions.
  Confirmed-write, safe read/write failures, duplicate saves, stale account
  reads/writes, draft retention and disposal are guarded. The themed picker has
  one native handle, named selected semantics, 44pt icon targets and adaptive
  large-text columns. All 226 mobile tests with coverage, clean analysis and
  native simulator build pass. Simulator confirms search, Cancel/no save,
  immediate saved card icon, restart persistence and Dark/Light with Larger text.
  Inventory, memberships and documents are untouched. There is no backend/web/
  schema/FIND or native lifecycle change, phone install or Apple upload/submission.
  Physical accessibility/touch acceptance remains deferred; existing broader
  release gates and the cold Home-to-Space issue remain separate.

- The user authorized the supplied FindEZ brand on mobile and identified two
  duplicated grabbers in Edit item. Local `1.0.7 (48)` on
  `feat/mobile-brand-theme`, stacked on appearance PR #36 (`def3d3c`), uses the
  original outlined SVG wordmark and new native icon, exact light-brand tokens
  and readable dark counterparts. Retired decorative blue/purple gradients are
  removed; orange is reserved for the mark and promoted primary actions, with
  separate warning/success/danger roles. The PNG's transparent outer corners
  are flattened onto Ink for native icon generation; the original SVGs remain
  unchanged. Existing five-icon/56pt navigation, routes, preferences and writes
  are preserved. The system sheet grabber is now opt-in so the custom editor
  draws one handle; simple photo/Space pickers retain their single native handle.
  Protected item-info dismissal code is unchanged.
  All 203 mobile tests with coverage, clean analysis and the native iOS
  simulator build pass. Simulator verifies the single editor handle in both
  modes, larger text, live System mode, restart persistence, readable Space
  counts, all five tabs and Documents/item-info presentation. Physical
  camera/QR/accessibility/swipe checks remain deferred by the user's explicit
  simulator-only choice. Build 48 has not been installed on a phone or uploaded
  to Apple; the submission hold and live build/draft remain unchanged.
  A separate release check remains: after a cold launch, a Home Space shortcut
  displayed an empty item list although Home showed five items; opening that
  same Space through Find displayed all five. That routing code was not changed
  in this presentation lane. Investigate before a release, not by changing
  backend/schema/FIND as part of this task.

- The user explicitly renewed the Apple submission hold while requesting mobile
  Light/Dark/System appearance and text-size settings. Work is isolated on
  `feat/mobile-appearance-accessibility` in `/private/tmp/findez-appearance`,
  based on `df7e1d1`. Local `1.0.7 (47)` adds persisted device-local
  Light/Dark/System and Small/Default/Large/Larger text choices under
  Profile → Settings → Appearance. Default remains Dark with OS text scaling;
  other sizes compose with OS accessibility scaling, and OS bold text is honored.
  Legacy fixed-color presentation now adapts across mobile screens without
  recoloring photos, identity colors, camera imagery or printed QR output.
  Light foreground/semantic contrast and status-bar styling have regressions.
  Large-text fixes cover item-info fields, populated Space cards/restock notices,
  Capture controls and scrollable forms. Routes, drafts, five-icon/56pt nav and
  protected swipe dismissal remain intact. All 190 mobile tests with coverage,
  clean Flutter analysis and the local iOS simulator build pass. Simulator
  checks are complete; this is not a phone/TestFlight/App Store release.
  The user explicitly chose simulator checks for now, so physical appearance,
  camera/photo/QR and accessibility acceptance remain deferred. FIND, real
  inventory, native lifecycle and the App Store draft are unchanged.
  Item-info presentation/navigation was checked in the simulator; CUA mouse
  drag attempts did not dismiss it, so native swipe is not marked passed.
  The existing protected-swipe widget regressions still pass in both themes.
  The user chose raw app screenshots; the image-edit
  trial was rejected and no generated artwork was uploaded.

- User requested submission and authorized isolated QA accounts and a dedicated
  Apple review account. App Store `1.0.7` now selects build `46`, remains
  `PREPARE_FOR_SUBMISSION` with manual release, and has not been submitted.
  The public `1.0.6 (17)`, pricing, real memberships and Team-only AASA are
  unchanged. The next-release privacy URL is saved as
  `https://www.findez.ai/privacy`.
- The user subsequently asked to wait for their assets. Original
  `findez-wordmark.svg`, `findez-icon.svg`, `findez-mark.svg` and
  `findez-icon-1024.png` have now been supplied in their Downloads directory.
  All three SVGs are readable path-based assets; the wordmark uses outlines,
  not a font dependency. The PNG is 1024x1024 RGBA with alpha. No assets were
  modified or installed during the earlier build-46 preflight; mobile now uses
  local build-48 brand assets as recorded above. Six supplied `findez-appstore-1.png`
  through `findez-appstore-6.png` have now arrived in Downloads. All are
  1320x2868 PNGs without alpha, accepted iPhone screenshot dimensions. They are
  not uploaded: depicted phone UI differs from build 46's icons-only navigation
  and Profile destination, and image 5 includes a drawer-location diagram and
  `Mark as taken` action absent from the current mobile source. Apple guidelines
  2.3/2.3.3 require metadata to reflect the shipping app. Request corrected
  current-app captures or permission to revise the artwork; do not silently
  expand into a redesign or publish these as accurate build-46 screenshots.
  Existing release checks remain recorded separately; no submission occurred.
- The previous saved review login failed. Three new task-only accounts were
  created with confirmed emails; password sign-in passed for each. Dedicated
  review credentials were saved to Apple and re-read successfully, without
  logging secrets. Its inventory contains five sample items across Hardware,
  Tools and Electronics, plus an empty sample Space. This admin-created setup
  does not prove public signup/email-confirmation acceptance.
- Live API-only checks passed for recipient access to the five sample items,
  denial before joining, unrelated-account denial, view-only write denial,
  individual-member removal, share revocation, and revoked-code rejoin denial.
  No real account inventory or memberships were changed. These results do not
  satisfy the physical multi-account/invitation acceptance gates by themselves.
- The build-46 simulator app built, installed and signed in to the review
  account. All six Ask-to-Find cycles retained the two Spaces and their counts.
  The rename check failed: changing `Test Workshop` to `Main Workshop` showed
  `0 items` on the Space card, while all five entries remained accessible by
  Space ID inside it. An isolated live API reproduction at
  `2026-10-04T22:10:26Z` confirmed canonical Space count 5 and no old Space, but
  all five `/search_items` results still had the old location (zero new-location
  results). Production `spaces_repo.py` and `items_repo.py` match the inspected
  source byte-for-byte. The root cause was missing invalidation of the 60-second
  per-user inventory cache. The user then approved the scoped correction.
- `fix/release-cache-find-transport`, based on `2376d0f`, now invalidates only
  the affected owner's inventory after Space rename and cascade deletion,
  including failure paths without swallowing errors. Six hermetic regressions
  and all 349 backend/API-documentation tests pass. Only `spaces_repo.py` was
  selectively deployed after matching its original hash, preserving unrelated VM
  work and a mode-600 backup in
  `/home/ubuntu/findez-space-cache-backup-es4heqOb`. Backend and database health
  pass. The live QA rename at `2026-10-04T22:27:04Z` retained all five items,
  returned five new locations and zero old locations immediately, with no old
  Space. A subsequent build-46 simulator UI rename also immediately displayed
  `Sample Workshop / 5 items` and retained the empty Space. All-category behavior
  is covered automatically; broader physical/filtered acceptance remains open.
  The existing two database writes are not transactional; this fix invalidates
  stale snapshots and propagates failures, rather than claiming atomic rollback.
  Runtime `6027a87` is pushed in PR #35 against the release-record branch; all five
  CI gates pass (run `37240403382`). Live API-only access/revocation checks were
  repeated after deployment and again passed, including unrelated-user and
  read-only-write denial, member removal, revoked reads and revoked-code reuse.
- Updated screenshots are not uploaded; supplied new iPhone artwork needs
  current-app UI correction as noted above, and existing iPhone/iPad screenshots still
  show old navigation/Ask. Camera, profile/Documents, offline writes and real
  invitation acceptance remain unverified. iPhone Mirroring repeatedly reports
  the phone in use despite the user's lock confirmation. No real-account sign-out
  was performed in this preflight.
- Exact signed IPA hash remains
  `0c0bf3a0db16dc2603acf7576eae9ddb8713423b6d8bc5678624517209b65a0e`;
  all five CI jobs remain green on runtime `78404fa` (run `37033574121`).
  Regenerable Xcode compiler/intermediate caches were removed with approval to
  make the simulator build; source, signed archive/IPA and verified backups were
  preserved. The embedded ShareExtension still declares build 17 (Apple already
  marks main build 46 valid/eligible); native handoff remains unverified.
  Production FIND plain-HTTP transport remains a separate security limitation.
  No TLS correction was deployed: verified-certificate probes of
  `https://pipeline.findez.ai/health` fail with a TLS internal-error alert from
  both the Mac and the backend VM, including a TLS-1.2 probe. Current production
  settings still select HTTP with the explicit insecure allowance. Caddy runs on
  a separate operator-managed machine, not the accessible FindEZ VM. The user
  subsequently explicitly withdrew the transport change and instructed keeping
  the existing working connection unchanged. Preserve the FIND URL, HTTP
  allowance, key and proxy settings; do not continue this transport change
  without new authorization. No certificate bypass, credentials or images were
  sent in these probes, and photo extraction was not disabled. The unencrypted
  server-to-FIND hop remains a documented risk, not a completed security fix.
  Transport migration is no longer part of this release's requested work;
  the outstanding release checks and screenshots still remain.

## Working and deployed

- The self-hosted backend, web app, Supabase database, Auth, and Storage are the
  production architecture. `/health` and `/health/db` were verified healthy after
  the physical-memory backend and web deployment on 2026-09-30. Migration `036`
  is applied in production with RLS enabled; direct authenticated mutations and
  authenticated resolver execution are denied.
- The public landing page and authenticated Next.js workspace are in source and
  first-class routes. The old redirect-only web description in `CLAUDE.md` is stale.
- Mobile is a substantial iOS client with inventory, scan, Ask FindEZ, sharing,
  teams, projects, documents, check-outs, notifications, onboarding, and profile.
- Item photo galleries are deployed in the backend and included in TestFlight build
  31. FIND captures retain their crop or source photo, and personal, Team Space, and
  legacy Shared Space items can add, view, and delete up to ten photos.
- The live backend and web now persist uncertain FIND captures for Review and show
  structured, model-neutral scan evidence. The authenticated web workspace and
  public integration bundle were deployed and checked against the public host.
- OpenAI runtime code has been removed. FIND serves photo analysis and the private
  agent gateway serves language tasks.
- A real production parts-bin smoke test returned 18 mapped FIND items with scan
  evidence. A later client-lifecycle fix is on `main`.
- The scoped integration API, API key management, public API docs, local Claude
  Desktop MCP extension, ChatGPT Actions assets, and OpenCode MCP configuration exist.
- Automated backend, frontend, Flutter, connector, and PostgreSQL RLS checks run in
  CI through the commands documented in `TESTING.md`.

## Active development

- `fix/icon-only-mobile-nav`, based on released build 42, hides visible labels
  in the existing five-icon navigation pill (PR #33). Icons, touch targets,
  accessible names, profile avatar, routes and tutorial targets are preserved.
  Branding and screen content are unchanged; backend/web/native lifecycle files
  are not modified. Build-43 source `4adaea9` passes all 117 mobile tests with
  coverage, clean analysis and all five CI gates (run `36973804731`). Its signed
  app installed, reports 43, and launched; the user confirmed icons-only but
  rejected the appearance. The supplied screenshot shows the old tall pill and
  wide selected badge. Build 43 was not uploaded: Apple validation hit low disk
  and was stopped. Its archive/IPA are recoverable from the verified private
  server backup `/home/ubuntu/findez-preserved-build43.tar.gz` (683 entries,
  SHA-256 `d5a7e68f4bf61cef91910889c9b8f2155b799e8c0bd02c2c9811832dc71bdc34`);
  only the local copies were removed. The compact build-44 correction
  reduces visible navigation height to 56pt, keeps safe insets outside the pill,
  and uses a subtle circular selected indicator. All 117 mobile tests with
  coverage, focused glyph-loaded layout capture and clean analysis pass. The
  captured fake-data pill was inspected. Exact runtime `42f977c` passes all five
  CI gates (run `36976126350`). Signed build 44 installed, reports 44, and
  launched; the user approved the slimmer pill and circular highlight. Apple
  validation and upload passed (delivery `350a7049-8b9d-4654-bccc-722be9d53916`);
  processing is `VALID` / `APP_STORE_ELIGIBLE`, with both internal groups
  (Testers and Internal Pilot Findez AI) assigned. Production compile
  configuration matches the existing mobile environment without logging values.
  IPA SHA-256 is `0dbc24b0db6776679c9c8c073e471b496f5aff90c723a8117ae09111cc905949`.
  Signed build 44 is preserved in verified private backup
  `/home/ubuntu/findez-preserved-build44.tar.gz` (mode 600, 683 entries, SHA-256
  `3b196d02806bf20691a95aad4d7a46771770ba90f683c10ddf40fa5a0b44429d`).
  Build 42 remains recoverable from verified private server backup
  `/home/ubuntu/findez-preserved-build42.tar.gz` (683 entries, SHA-256
  `ba374f01046d82ce2b6c98b45e1213a190152cd827a8ff1f6a716c705b67ad6b`).
  At build-44 delivery the App Store draft still selected build 42. The current
  build-46 draft and submission hold are recorded above.

- `fix/item-detail-swipe-dismiss`, stacked on navbar PR #33, updates the shared
  item information panel used by personal, joined/shared and Team Spaces, not
  the separate Edit item form. Its content uses the draggable sheet's scroll
  controller: pulling down at the top closes, scrolling inside the body does
  not. Small pulls restore the full sheet and horizontal photo swipes stay in
  the gallery. Downward dismissal, Close, system Back and barrier dismissal
  share unsaved-note confirmation and confirmed autosave flushing; read-only
  access cannot write. Build 45/runtime `55dd4fd` passed all five CI gates
  (run `37032241160`), Apple validation, signed installation and launch, but the
  user reported an uneven exit. It was not uploaded. A regression reproduced
  late scroll-end events restoring the sheet to full height during route exit;
  build 46 keeps accepted dismissal latched until disposal. All 135 mobile
  tests with coverage and clean analysis pass, including 18 item-info tests and
  two animation regressions. Runtime `78404fa` passed all five CI gates
  (run `37033574121`). Signed build 46 installed, reports 46, and launched on
  the paired iPhone; the user confirmed a smooth Parts Room info-panel exit.
  Apple validation and upload passed; delivery
  `6d44ee23-5d42-4abb-a196-0df58223f415`. Apple processing completed with
  `VALID` and `APP_STORE_ELIGIBLE`; build 46 is assigned to both internal groups
  (`Testers` and `Internal Pilot Findez AI`). No external review/submission was
  started during that delivery. The public App Store release remains unchanged;
  the later build-46 draft selection and acceptance hold are recorded above.
  IPA SHA-256:
  `0c0bf3a0db16dc2603acf7576eae9ddb8713423b6d8bc5678624517209b65a0e`.
  Build 45 is recoverable from verified private backup
  `/home/ubuntu/findez-preserved-build45.tar.gz` (mode 600, 683 entries, SHA-256
  `7868dd3e8aa84baddff2f12f1cc4836b83be76ea4675e8a175d89a5f4ee1014e`).
  Signed build 46 remains local and is also preserved in verified private backup
  `/home/ubuntu/findez-preserved-build46.tar.gz` (mode 600, 683 entries, SHA-256
  `1e3d6a916af48c7795d2e1a754c8a6d12561a672e6e503f51e938623116a3133`).
  Its extracted IPA matches the signed/uploaded hash above.
  Redundant local build-42/45 archives and IPAs were removed with approval after
  backup integrity and extracted IPA hashes matched. Test caches were cleared
  and are regenerable. The original shared checkout and device data are untouched.
  Backend/web, API/schema, navbar and native lifecycle files are unchanged.

- `feat/workspace-invite-links`, based on released build 39, adds authenticated
  read-only Space/Team previews, explicit join consent, existing-owner links for
  joined/shared Spaces, and restart/account-safe mobile presentation. An optional
  account-first download handoff uses a private, expiring invitation pointer;
  downloading first still requires reopening the link. No membership is granted
  by the handoff. The public Team-only AASA remains unchanged while App Store
  build 17 is live. The reviewed backend/web are deployed, public backend/DB
  health pass, anonymous previews return 401, and all five CI gates passed on
  `47aa8ef` (PR #32). Build `1.0.7 (40)` is valid in both internal groups and
  installed/launched, but the signed-in user did not see its cold Team prompt.
  The application-only link library does not register scene callbacks. Build
  41 pins the scene-compatible library and minimum compatible auth adapter;
  the user confirmed its cold Team prompt and Space prompt from a real Safari
  tap. Final build 42 adds actor-bound membership requests so a queued request
  cannot use a switched account's token. Runtime source `0b4c207` passes all five
  CI gates (run `36969482272`), 343 backend/133 web/114 mobile tests,
  MCP/bundle checks, analysis, typecheck and production web compilation. The
  final web actor-binding files are deployed byte-for-byte with rollback output
  retained. Signed `1.0.7 (42)` passed Apple validation/upload, `VALID`
  processing and `APP_STORE_ELIGIBLE`; both internal TestFlight groups are
  assigned. Exact final archived app installed, reports 42, and launched. The
  user repeated cold Team and real Safari Space prompt confirmations on build
  42; nonexistent test codes added no membership. At that delivery App Store
  1.0.7 selected build 42 with manual release and release notes, in
  `PREPARE_FOR_SUBMISSION`. The current selection is build 46 as recorded above;
  it is not submitted/published. Fresh-install/account-confirmation continuity,
  real acceptance/revocation, additional platform/browser checks and the broader
  physical/security checklist remain before submission. The public 1.0.6(17)
  and Team-only AASA are unchanged.

  Build-40/41 archives and IPAs were removed locally only after private server
  backups passed gzip validation and each listed both artifacts (683 entries):
  `/home/ubuntu/findez-preserved-build40.tar.gz`, SHA-256
  `45ef01c99b682200645ab605805d13306787e38e27a98b44fd9eb70628e7c9b2`;
  `/home/ubuntu/findez-preserved-build41.tar.gz`, SHA-256
  `c0d2650597535615df2c371b767f9eb0be763a9e1e7397c775e9d1342b74dc68`.
  Build 42 is preserved in its verified private server backup above. The older
  build-39 originals were
  removed only after the private server backup passed gzip validation and listed
  both artifacts: `/home/ubuntu/findez-preserved-build39.tar.gz` (683 entries,
  SHA-256 `349809879acea986d541fe1c7c96b11dbdb6c1db73ec092efae52437cfaa4151`).
  Builds 36-38 remain recoverable from verified private server backup
  `/home/ubuntu/findez-preserved-builds36-38.tar.gz` (mode 600, SHA-256
  `e997c5fab2520bc49fdf7a6b76d96ca65096d53b894e17b5933fe3162b2d4caf`).
  Its SHA-256 matches the local tar; gzip validation passed, with 2,049 GNU tar
  entries (2,046 on macOS tar). Only the redundant local backup was removed.

- A production-dependency audit flags Next.js 16.3.4 under
  GHSA-vcvr-r3jv-pc5j, patched in 16.3.6. No `next/og` or `ImageResponse` usage
  exists in this source, so its vulnerable SVG-generation condition is absent.
  A separate minimal web patch and validation remain; do not report a clean
  web dependency audit from the invitation tests.

- A separate local branch, `mobile/flutter-uiscene-migration`, contains committed
  and uncommitted iOS lifecycle work in the Podfiles, Xcode project, and
  `AppDelegate.swift`. Its owner and release status are not recorded in the repo.
- Branch `feat/physical-memory-home-review` implements a Home/Capture/Ask/Find
  shell, model-neutral structured scan evidence, a durable Review queue, and
  conditional item thumbnails. Its backend, migration, and web are deployed.
  Builds 32 and 33 were rejected visually. The current Home matches the user's
  supplied reference with actual Spaces, four decision cards, and retained-photo
  captures. The user subsequently requested restoring the previous four-tab icon
  rounded pill; build 35 has uploaded, with analysis and all 34 Flutter tests
  passing, including embedded Ask composer spacing. All five CI test jobs passed
  on implementation commit `c4c95fa`. Apple processing completed with `VALID` and
  `APP_STORE_ELIGIBLE` status, and build 35 is available in both internal
  TestFlight groups.
- Fixed editor ownership rules in older documents are stale. Current work is
  assigned per task and coordinated through `.agents/ACTIVE_WORK.md`.
- Branch `feat/ask-grounded-reference`, based on build 35, recreates the supplied
  Ask reference without changing Home or the pill. It adds collapsed checked
  sources, authorized project-readiness rows, and saved public answer snapshots
  through migration `037`. Flutter analysis, all 46 mobile tests with coverage,
  and all 292 backend tests pass. The narrowly scoped backend and migration are
  deployed and healthy. Signed build `1.0.7 (36)` passed Apple validation,
  uploaded, and installed/launched on the physical iPhone. Apple processing is
  `VALID` and `APP_STORE_ELIGIBLE`, with assignment to both internal TestFlight
  groups confirmed. Failed conversation or
  snapshot writes now surface safe errors rather than silently losing history.

- Ask photo attachments are implemented on `feat/ask-fast-photo-questions` in
  `/private/tmp/findez-ask-reference` (a separate lane based on build 36). One
  camera/library image can be previewed/replaced/removed, sent with a question or
  the default identification/ownership question, and retained in saved answer
  context. Photo identification checks access-scoped inventory, labels possible
  matches honestly, and sends uncertain objects to Review without automatically
  adding inventory. The user cancelled text-speed work; it is excluded. All 327
  backend and 55 mobile tests, clean analysis, and all five CI test jobs pass on
  implementation `6944ed3` (PR #29 stacked on #28). The selected backend files
  are deployed and healthy; build `1.0.7 (37)` is valid and in both internal
  TestFlight groups. Native physical install/launch passed. Hands-on photo
  acceptance is not yet claimed.

- `feat/profile-nav-hub` adds the user's requested fifth circular Profile tab
  to the restored rounded icon pill. Profile groups account editing, settings,
  documents/notes, notifications, lent items and the app tour; duplicate utility
  header icons and Find's old More sheet are replaced by this destination.
  Existing account, billing, scanning and support actions are preserved. Home,
  Ask/photo attachments, text speed, backend and web are unchanged. All 66 Flutter
  tests with coverage, clean analysis and all five CI test jobs pass. Build 38
  is valid and available in both internal TestFlight groups. Native physical
  install/launch passed; full hands-on acceptance remains unverified.

## Known limitations and risks

- FIND production transport currently uses a public plain-HTTP endpoint behind an
  explicit temporary allow flag because the private route was unreachable.
  On October 4 the user explicitly instructed preserving this connection and
  withdrew the proposed TLS migration. Keep the risk visible without changing
  runtime configuration or representing it as encrypted.
- FIND jobs are deleted after mapping. Uploaded source images and available object
  crops survive as item photos. Unresolved objects, public evidence, and review
  status persist. Masks, geometry, and training-quality
  correction events remain outside the durable data contract.
- Photo scans can take tens of seconds. The documented production smoke completed,
  but user reports include scans timing out or appearing stuck.
- The production VM checkout is dirty and has been deployed by carefully copying
  reviewed files. A blind pull, reset, or full checkout replacement can destroy work.
- Numbered migrations alone do not reconstruct the database. The schema baseline
  and live verification are required.
- Three physical release gates remain documented: Google sign-in, Apple sign-in,
  and APNs delivery on a real iPhone. Password recovery also needs a fresh-link
  device check.
- Offline inventory is not implemented. The mobile cache is memory-only.
- Low-stock thresholds are stored on one device and do not sync.
- Two Stripe route families are mounted. The live webhook source and iOS payment
  strategy must be settled before changing pricing or shipping paid digital access.
- Backups are restore-checked on the same disk. Off-machine backup is not implemented.
- The broader AI grounding path can still rely on bounded previews and remembered
  facts outside the explicit inventory knowledge tool.

## Release status requiring verification

- The current US App Store release is FindEZ AI `1.0.7 (59)`, verified October 12
  as recorded above. The recovery history below concerns former public
  `1.0.6 (17)`. The recovery branch
  restores the complete `mobile/` tree from its matching release commit,
  `0bb4f01066ca8326e0bc807e8a790bf54bba935f`, with only the version metadata
  advanced to `1.0.7+30`.
- Recovery build 30 passed Flutter analysis and all 19 tests in the recovered
  suite. Its signed release installed and launched on a physical iPhone, where
  the installed app reported `1.0.7 (30)`. The exported IPA contains the
  production Supabase and API configuration and was delivered to App Store
  Connect at 11:23 PM PDT on 2026-09-28. Apple finished processing it and App
  Store Connect lists build 30 in the internal TestFlight groups. An install from
  TestFlight remains to be verified.
- Item-photo build 31 is FindEZ `1.0.7 (31)`. Its signed IPA contains the production
  API configuration, passed Apple server-side validation without errors, uploaded on
  2026-09-29, and finished processing with `VALID` and `APP_STORE_ELIGIBLE` status.
  TestFlight group assignment and a physical install from TestFlight remain to be
  verified; the camera/library add, gallery, and delete flows also need that device
  check against the deployed backend.
- Physical-memory build 32 passed Apple validation, uploaded and processed as
  `VALID` and `APP_STORE_ELIGIBLE`, and is linked to the two internal TestFlight
  groups. It installed and launched on the paired iPhone as `1.0.7 (32)`. The user
  rejected its crowded Home layout; later build 33 was also rejected visually.
- Build 33 (`1.0.7`) passed Flutter analysis, all 27 Flutter tests, signed archive,
  and Apple server-side validation. It uploaded on 2026-09-30, processed as
  `VALID` and `APP_STORE_ELIGIBLE`, and is linked to both internal TestFlight
  groups. Its signed release installed and launched on the paired iPhone, which
  reports `1.0.7 (33)`. Installation through the TestFlight app and hands-on
  capture, review, photo editing, and multi-account checks remain unverified.
  The public App Store release remains `1.0.6 (17)`.
- Build 34 (`1.0.7`) recreated the supplied Home and initially used the reference's
  text-only five-tab bar. Analysis, all 33 Flutter tests, signed archive, Apple
  validation, upload, and native physical-device install/launch passed. The user
  requested the previous four-tab icon navigation while upload was underway;
  build 34 is superseded by build 35.
- Build 35 (`1.0.7`) restores the user's exact floating rounded four-tab pill,
  keeps the reference-matching Home, and removes duplicate overlay-clearance
  padding from embedded Ask/Capture/Find. The scan evidence panel has its own
  Material ink surface for compatibility with the newer Flutter CI runner.
  Analysis, all 34 Flutter tests with coverage, all five CI jobs, signed archive,
  Apple server-side validation, upload, and native physical install/launch passed.
  Upload delivery ID: `58ec17b7-1985-4cce-a101-c487ac1d1c08` at 9:43 PM PDT on
  2026-09-30. Apple processing completed with `VALID` and `APP_STORE_ELIGIBLE`
  status; App Store Connect confirms assignment to `Testers` and
  `Internal Pilot Findez AI`, both internal TestFlight groups.
  Installation through the TestFlight app and the hands-on release checklist
  remain unverified. Existing default-launch-image archive warning is unchanged.
- Deployment notes and source agree on self-hosting, but older documents still name
  retired Render, Vercel, or cloud Supabase paths. Check live DNS and service state
  before a release.

- Build 36 (`1.0.7`) implements the supplied Ask reference: plain title/question
  card, collapsed "What it read", readable streamed answer, and grouped real
  quantity rows with missing/low/have badges. Home and the original four-tab pill
  are unchanged. Named project questions use authorized requirements and
  reservation-aware stock; unknown or ambiguous projects ask for clarification.
  No invented requirements, private reasoning, or internal provider/tool names
  are added to the public evidence contract. Saved snapshots use migration `037`
  and existing conversation RLS; safe errors report history-write failures.
  Flutter analysis, all 46 mobile tests with coverage, all 292 backend tests,
  PostgreSQL 17 ownership/constraint checks, and all five CI test jobs pass on
  implementation `f1204d8`; the final server safeguard is `44a2a14`.
  Signed archive, Apple validation, upload, and native physical install/launch
  passed. Delivery/build ID: `02154bba-e589-4447-b529-8e7331ddac9a`; App Store
  Connect uploaded date: 10:59 PM PDT on 2026-09-30. Processing completed with
  `VALID` and `APP_STORE_ELIGIBLE` status, and assignment to `Testers` and
  `Internal Pilot Findez AI` is confirmed. The deployed backend and public
  database health checks pass, unauthenticated Ask/history reads return 401, and
  deployed file hashes match the reviewed source. PR #28 is stacked on #27.
  TestFlight-app installation and hands-on keyboard, voice, source navigation,
  ambiguous-project, and multi-account checks remain unverified. The broader
  physical-memory vision and existing launch-image warning remain separate work;
  the public App Store release is still `1.0.6 (17)`.

- Build 37 (`1.0.7`) adds one camera/library attachment to Ask with preview,
  replace/remove, image-only default question, photo identification, strong
  identifier versus possible-name inventory matches, public saved photo context,
  and uncertain objects in Home Review. No attached object is automatically
  added to inventory. Text-chat speed, Home, Capture, FIND, and navigation are
  unchanged. Existing migration `037` stores the photo snapshot; no new schema
  was required. Uploads are validated/downscaled with metadata stripped; quota,
  conversation ownership, URL owner/origin and safe failure tests are included.
  All 327 backend and 55 Flutter tests with coverage, clean Flutter analysis,
  and all five CI test jobs passed on `6944ed3`. The signed final archive passed
  Apple validation, physical install/launch (installed `1.0.7 (37)`), upload,
  `VALID` processing and `APP_STORE_ELIGIBLE`. Delivery/build ID:
  `e671ac63-e931-48bc-ba52-655258142a9e`; uploaded 00:09:43 PDT on 2026-10-01;
  assigned to `Testers` and `Internal Pilot Findez AI`. Build-36 archive and IPA
  are retained under `mobile/build/ios/archive-build36` and `ipa-build36`.
  Four selected Ask backend files were deployed only after matching the build-36
  base hashes; backup: `/home/ubuntu/findez-backup-ask-photo-20261001.tar.gz`.
  Deployed hashes match, service/database health passes, unauthenticated photo
  requests return 401, and unrelated production changes are preserved. PR #29
  is stacked on #28. TestFlight-app installation and hands-on camera/library,
  matching/Review, follow-up and account-switch acceptance remain unverified.
  The existing public-HTTP FIND transport security limitation and default launch
  image warning remain; this is not a claim that the whole app is production-ready.

- Build 38 (`1.0.7`) adds the requested fifth circular Profile pill destination
  and utility hub, with separate account editing/settings and existing documents,
  notifications, lent items and app tour. Duplicate utility header icons and
  Find More are replaced by Profile. All 66 mobile tests with coverage, clean
  analysis and all five CI jobs pass on `b4aa726`; newer-Flutter Material ink
  compatibility is included. Apple validation, signed native install/launch,
  upload and `VALID` processing passed. Delivery/build ID:
  `f3fd1470-274e-4b93-be11-f9aba147546e`; uploaded 00:43:33 PDT on 2026-10-01;
  both internal groups are assigned. Build 37 archive/IPA are preserved in
  `archive-build37`/`ipa-build37`. PR #30 is stacked on #29. Home, Ask attachments,
  text speed, backend and web are unchanged. Hands-on acceptance remains
  unverified. The user subsequently reported cramped profile editing, missing
  overview avatars and old Documents styling; a scoped follow-up is required.

- Build 39 (`1.0.7`) follow-up is released on `fix/profile-documents-polish` in the
  existing `/private/tmp/findez-ask-reference` worktree: labeled profile editing,
  shared saved avatars in editor/overview/pill, correct image MIME uploads and
  matte Documents/note/link/rename flows. Private upload logs are removed;
  foreign URLs, stale account reads/draft writes and asynchronous document-link
  cache keys are guarded. All 94 Flutter tests with coverage and clean analysis
  pass, including 28 new failure/security/keyboard and note Back-autosave
  regressions. All five CI jobs pass on final implementation `6a0118e` (run
  `36958595854`); PR #31 is stacked on #30. Fake-data layout captures were
  inspected. Final signed archive, Apple validation/upload, `VALID` processing,
  `APP_STORE_ELIGIBLE` and assignment to `Testers`/`Internal Pilot Findez AI` are
  confirmed. Delivery/build ID: `8b7ff936-fefa-4ff1-8cd7-095c40aab00f`; uploaded
  20:11:17 PDT on 2026-10-01. The exact final app installed on the paired iPhone
  and reports `1.0.7 (39)`, but final launch was blocked by iOS `Locked`; user
  unlock was requested. An earlier superseded build-39 binary launched, not the
  final source, so do not report final launch as passed. Final launch,
  TestFlight-app install and hands-on photo/document/account-switch acceptance
  remain unverified. Build-38 artifacts are retained in `archive-build38` and
  `ipa-build38`. Home, Ask speed/attachments, Capture, Find, backend/web and
  existing settings behavior remain unchanged; no server deployment/migration
  was required. The public App Store stays `1.0.6 (17)` and existing broader
  FIND transport/native acceptance limitations remain separate work.

## October 26 account consistency: beta 146 delivered

Runtime `3dab494` delivered as signed TestFlight 1.1.1 (146). Five exact-source CI gates, host regression tests, clean analysis and native open-Space rename/delete check passed. Apple upload acknowledged; processing/tester availability unpolled. Shared web/API fixes are live; server snapshots refresh on visible pages and foreground return without replacing drafts. No migration or public submission. Physical two-device acceptance of this binary remains unverified. See `docs/plans/account-consistency-mobile-receipt.json`.


## October 28 — Space search and Ask placement — build 155

Space search opens from the header icon. Ask FindEZ occupies a contrasting monochrome row beneath the summary, above items, with existing inventory scope and chat sheet. Main Ask and other destinations remain unchanged. Interrupted streams retain the received prefix and show an incomplete notice. Native iOS light/dark populated/empty layout and search checks pass; analysis clean. Build 155 delivery pending CI/signing. Physical device acceptance remains unverified; main unchanged.


## October 28 — TestFlight 155 — upload acknowledged

Uploaded 1.1.1 (155), source 4dfc88dbcacf97615c408c89a8ee6a350dbc4b2f. Apple delivery a8697901-91de-467a-a532-837d1ff2eb98. Five CI gates passed (40823502359); 1,209 local tests passed with one existing skip, analyzer clean, four native iOS populated/empty light/dark layout/search checks passed. Archive/export each verified 34 iOS device executables, strict signing, 26 privacy manifests, production configuration, Inter assets and license. Apple validation passed. Artifacts/receipts: Documents/FindEZ/AppStore/1.1.1-build155. Processing and tester availability not polled; physical device acceptance remains unverified. Main unchanged; no App Store submission.


## October 28 — native SF Pro typography (active)

Mobile-only lane fix/mobile-sf-pro replaces Inter throughout app-owned text, theme, inputs, chat, onboarding and page overrides with the native iOS SF Pro family. Preserve weights, layout, icons, behavior and existing release 155 features. No Apple font binary is bundled. Build 156 pending verification and delivery; main remains unchanged.


## October 28 — SF Pro TestFlight 156 delivered

Native SF Pro replaces Inter across app-owned text, framework controls, inputs, chat and explicit page styles. Runtime source 6b0cfe5d2817f4431b329a7ddd6b9bac3afe6b18. Build 1.1.1 (156) uploaded; Apple acknowledgment 067e1aab-e997-436d-b1a4-a0ce2857ea4b. All five CI gates passed (40825853896), 1,209 local tests passed with one existing skip, analyzer clean, and 14 native iOS typography/chat/layout checks passed. Production IPA contains no Inter or Apple font binary; native CupertinoSystemText resolves SF Pro. Verified 34 archive and 34 export device executables, strict signing, 26 privacy manifests, production configuration, and Apple validation. Artifacts and receipts are in Documents/FindEZ/AppStore/1.1.1-build156. Apple processing and tester availability remain pending/unpolled; physical-device acceptance unverified. Main remains 1c97e1f; no web/API changes or public submission.


## October 28 — monochrome mobile UI and subtle motion (active)

Mobile-only monochrome UI and motion update: remove retired orange/blue/cream interface styling, use gray glass for contextual Ask, preserve SF Pro and existing features. Retained tabs use a 360ms 94%-to-100% settle with under 4px motion; fallback indicator finishes in 140ms and UIKit tab animation clock is faster. Reduce Motion remains immediate and mounted drafts are retained. Build 157 pending regression, native visual checks, CI and signed beta delivery. Main unchanged.


## October 28 — larger Default text and extraction presentation

User added a UI-only follow-up during build157 packaging. Hold upload of the first archive; rebuild157 from the final source after checks. Default text factor rises from .90 to .96 (about7%); other explicit size choices and nonlinear system scaling remain. Extraction preview uses bounded gray glass, a compact native activity indicator with actual stream statuses, grouped review rows, and a pinned destination/save area when space permits. Small/keyboard/accessibility layouts scroll all review content instead. Capture, edit, selection, destination, save/retry, cancellation and scopes remain unchanged.


## October 28 — mobile UI TestFlight 157 delivered

Build 1.1.1 (157), runtime source fbfde35014185b8d6ee482eb7c86dea420bf3871, was acknowledged by Apple (9b63d37e-f88d-4fe8-ad28-d017e6e54ff5). Monochrome interface surfaces replace orange/blue/cream; contextual Ask uses gray glass; pages have a subtle settle with faster tab selection. Default text rises about7% (.90→.96) through the existing scaler with SF Pro and accessibility preserved. Extraction has bounded glass, actual stream status with a native activity indicator, grouped review rows and pinned existing destination/save controls when space permits; small/keyboard/large-text layouts scroll safely. No features, API behavior, chat scopes or web changes.

Validation: 1,211 Flutter tests, one existing skip, clean analysis, 85 focused extraction/appearance checks, 21 native layout/motion checks plus9 native extraction/keyboard checks and a loader visual recapture. All five CI jobs passed on final source (40831509387). Signed IPA/device binaries verified (34 archive +34 export),26 privacy manifests, production config, SF Pro font manifest and Apple validation passed. Artifacts/receipts: Documents/FindEZ/AppStore/1.1.1-build157. Processing/tester availability remain pending and unpolled; physical-device visual acceptance is unverified. Main remains1c97e1f; no public App Store submission. PR273 remains isolated from main.

## November 24 · Organization Orders screen, iPhone build 233

The mobile Orders screen now distinguishes first use, read-only access and an empty search. Organization owners and admins can open the existing web import flow from a labeled button. Search results show recorded Space stock and supplier order quantities in separate cards, with pull-to-refresh and search clearing. All 29 world shell tests passed, including narrow-screen large-text coverage. Targeted Dart analysis passed. The signed 1.1.6 (233) archive and export passed local release verification.

## November 24 · Spaces overflow menu, iPhone build 234

Documents and notes, People and Account settings moved from inline rows to the ellipsis beside Search in the Spaces header. The menu uses the shared iOS toolbar control. All 30 focused world shell and toolbar tests passed and targeted Dart analysis reported no issues.

## 2026-11-25 — Native Space order imports, build 240

Organization Space detail opens its Orders list and offers Import orders in the add menu. The iOS Files picker, original-column mapping, order-line edits, possible stock matches and explicit import run in Flutter against the Space-scoped API. Receiving or reconciling uses a separate labeled browser action. Existing inventory imports retain their original route. Flutter analysis and 21 targeted regression tests passed. Physical-device acceptance is pending.

## November 25 · Orders spreadsheet picker, build 241

Space Orders uses the native spreadsheet file picker for Excel (.xlsx), CSV and JSON up to 10 MB. With a supplier entered, complete order lines import directly. Incomplete rows open for review and duplicates are flagged. The API retains the existing 500-order-line limit. Flutter tests covered file rejection, direct import, review and duplicate handling. Apple accepted the signed 1.1.6 (241) upload for TestFlight. Physical-device verification remains pending.

## November 26 · Native order import layout, build 242

Space Order import displays its destination, groups supplier and purchase history, and presents the native file picker as its primary action. The 120-character supplier limit remains enforced with a hidden counter. The file limits and direct-import behavior are displayed beside the picker. Light and dark layout checks and seven focused import tests passed, including large-text access to the file picker and history switch.
