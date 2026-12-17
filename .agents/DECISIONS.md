## December 16 · Mobile typography roles, build 324

Use SF Pro Medium (500) for screen, card and conversation titles. Use Regular (400) for descriptions, dates, section labels and input. Keep the existing sizes and Dynamic Type scaling. This supersedes the single-weight decision below.

## December 16 · iPhone interface typography

Use SF Pro Light (weight 300) for app-owned interface text in both appearances, including when iOS Bold Text is enabled. Preserve Dynamic Type scaling. Use size, spacing and color to distinguish headings, links and actions.

## December 2 · Mobile label print settings

Use the same template paper, margins, orientation and assignment order on the mobile and web print paths. The editor owns paper changes. Saving for printing confirms the assignment and returns to selection. Native print receives a PDF with one label per physical page. A later whole-Space assignment supersedes earlier item assignments, and a subsequent item save can override that Space. Printer media imported into mobile is local to the signed-in account on the device.

## November 16 - World lives in mobile Settings

The visual World experience is opened from the profile-photo Settings panel,
not the Ask home header. Keep the existing World launch/return lifecycle and
refresh behavior; native and Flutter fallback Settings expose the same entry.

## November 16 - World is an existing-inventory view

FindEZ World reuses canonical Space/item/bin IDs. The item's location continues
to mean its Space/location; shelf/drawer/cabinet placement is separate metadata.
Do not create duplicate Spaces, alter enrolled people or repurpose location.
Showcase is deferred entirely, including public submissions and platform admin
permissions. Mobile hosts the same live web experience with a narrowly scoped
authentication bridge. Follow backend, then web, then TestFlight delivery.

## November 15 — Organisations and Spaces

The requested product hierarchy is Organisations -> Spaces. Existing organisation,
team and inventory membership rows and roles remain intact. Organisation membership
provides a viewer floor for every Space; it does not grant editing. Standalone
teams become organisations without combining their rosters. Personal is an
organisation, with the existing personal world/history alias retained. Legacy
container IDs remain internal compatibility storage for items, files and old links.
Never delete those containers as a hierarchy migration or re-enrol existing users.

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

## November 8 - Keep native scanning; limit follow-up to visual polish

The user cancelled the scan UI revert and paused the complete launch audit.
Keep build209 native progress and the tab selection lead. Only add a subtle
diagonal shine to loading placeholders and round the visible aspect-fit photo.
Respect Reduce Motion and stop decorative animation when inactive or detached.
No scan request, progress, cancellation, draft or save behavior changes.

## November 8 — Native selection leads page changes; scan display is UIKit

The user now wants the navigation selection to move before the page changes,
superseding the October24 immediate-callback rule. Keep UITabBar system-rendered
and allow its selection a 220ms lead before switching retained pages. Rapid
retarget, Add and disposal cancel pending switches; Reduce Motion has no wait.
Active Auto Extract display uses UIKit only on iOS. Flutter still owns all request,
region, cancellation, draft/review/edit/save and fixed-Space destination state.
The bridge never receives credentials or performs networking. Completed drafts
continue through the existing review UI; no inference or save behavior changes.

## November 8 — Screenshot light palette supersedes earlier light values

Use the exact colors sampled from IMG_3227–3229: #F6F7F9 background, white cards,
#202226 text, #70757D secondary text and #E6E8EC borders. Keep stronger outlines
for Increase Contrast. This user-requested palette replaces the heavy light
borders from build 203; layout, typography, behavior and dark values stay intact.

## November 7 - Readable mobile light surfaces

Light pages use #F6F8F9 and white content cards. Separators and control outlines have distinct opaque roles; custom palettes must not fade structural lines with dark-theme opacity values. Preserve original image/QR artwork and dark appearance. Secondary labels remain readable at normal text sizes.

## November 7 — post-auth notification choice

User explicitly requests iOS notification permission immediately after authentication,
followed by the eligible Founders Access announcement after the system decision closes.
This supersedes the previous contextual-only prompting policy. Signed-out launch never
prompts. Existing iOS decisions remain authoritative and do not reprompt. Registration
failure must not block use or the welcome announcement. Campaign eligibility remains
server-controlled. Closing the plan sheet must not reopen native Settings.

## November 7 - Preserve inventories and native background exchanges

Deleting a Space must not delete its parent inventory. Confirmed mutations refresh
Space listings and inventory counts. Captures initiated inside a Space keep that
destination through review/save. iOS uses a system-owned upload for assistant
requests; a bounded read-only mirror preserves live streaming without a second
model invocation or write. No private response spool or database schema is added.
Native welcome remains once per eligible account, supports drag dismissal, and
is considered immediately when the authenticated home is safe.

## November 7 - Account-scoped announcement delivery

Campaign eligibility and frequency live in the backend, with an atomic per-user
claim and durable campaign receipt. Claim consumes the delivery window before
returning so a lost response cannot replay on another device. Mobile local storage
is only an account-bound receipt outbox. Show at most one announcement per session,
after the shell is ready and idle. Access copy follows existing runtime allowances
and the approved policy, "Saved items stay accessible when plans change."
Draft campaigns are inactive until explicitly published. The user subsequently
authorized deployment: build196 and the API are delivered, with welcome at
10 percent and other campaigns held in draft. See `docs/plans/announcements-20261107.md`.

## November 7 - Contextual inventory chat uses a Cupertino route

Use Flutter's Cupertino sheet route on iOS for the existing scoped chat, with
nested navigation and `CupertinoSheetRoute.popSheet` for explicit dismissal.
Keep the content surface opaque and remove blurred chrome only for this sheet.
Do not replace the scoped client or change native Settings/Chats presentation.

## November 6 - Center scan action and Spaces utilities

The native bottom bar has two destinations, Ask and Spaces, with an unlabeled
plus action between them. Plus retains direct camera/Photos entry. More is a
compact section inside Spaces with the same three links. Unfinished extraction
cancellation returns empty chat to the full home and preserves existing messages
or typed text; completed draft retention remains unchanged.

## November 6 — Light-mode surface and border roles

Keep light pages white, use opaque light-gray surfaces for cards/inputs, and give
neutral separators their own color role. Critical field boundaries use a stronger
outline and at least one logical pixel; do not reuse near-transparent fills as
borders. Shared World/Utility overrides must preserve these roles. Dark-mode
values and native Chats/Settings presentation remain unchanged.

## November 6 — Charcoal dark page background

Use #111111 (sampled RGB17,17,17 from the user's ElevenLabs screenshots) as the
shared dark page background. Main tabs, retained transition layers and scroll-edge
fades must consume AppColors.background rather than opaque black. Keep light mode,
elevated cards, native Chats/Settings sheets, shadows and media/QR colors intact.

## November 6 — Notifications sheet and direct camera

Keep existing Chats and Settings native presentation untouched. Notifications
uses an isolated grouped UIKit controller with the existing feed/permission logic.
The separate bottom plus opens the system camera directly and offers Photos on
that capture surface; no intermediate Scan menu. Placeholder motion only changes
visual hint text, respects Reduce Motion and never edits the composer draft.

## November 5 — Settings is the typography reference

User explicitly requires the rest of the app to match the current native Settings
font and forbids changes to Settings. UIKit's `UIFont.systemFont` is the source of
truth. Flutter uses `CupertinoSystemText` and `CupertinoSystemDisplay` (20pt+),
normal tracking and regular weight. Remove separate voice font choices and custom
tracking across app screens. Preserve role sizes, line heights and existing text
scaling/weight preferences. Settings model/renderer and appearance source are
protected and verified by hashes. Keep native system fonts unbundled; old assets
remain packaged for compatibility but are no longer selected by app text styles.

## November 5 — One draft, one explicit create-and-save action

New destination proposals belong inside their existing draft, not in a separate hidden creation step. Creation and item save reuse the existing endpoints and stable draft IDs. A failed save retains the created destination so retry does not create a second Space. The bottom-right system plus offers Scan and keeps the existing Auto Extract UI.

## November 1 - Stop chat response and replace App Store build (166)

The user requests tapping the loading circular send button to stop the current response, then testing and submitting the newest build in place of the existing App Store review build. Preserve the listing, screenshots and manual-release setting. This explicitly authorizes review withdrawal/build replacement/resubmission and waiting for build processing, superseding the beta-only stop-at-upload rule for this task. Active branch `fix/chat-stop-166`, worktree `Projects/findez-voice-composer`.

## November 1 - Dark appearance default (build165)

The user requested Dark as the mobile default. Unset, invalid and unavailable appearance storage now fall back to Dark from first construction through loaded state. Explicitly saved Light, Dark and System choices retain their meaning; no preference migration or overwrite. The existing two themes and appearance controls remain available. Scoped to mobile, with build165 release under the standing TestFlight authorization. Active branch `fix/dark-default-165`, worktree `Projects/findez-voice-composer`.

## November 1 - TestFlight 164 authorized

The user explicitly requested uploading the inline voice composer to TestFlight, superseding the earlier local-only/no-push limit. Prepare 1.1.1 (164) on `feat/voice-in-composer`, publish accurate voice privacy wording, push the branch and complete signed release/CI checks. Stop at Apple upload acknowledgment. Physical microphone acceptance remains with the user; build162 App Review stays unchanged.

## November 1 - Inline voice composer (local only)

The supplied voice-v1 brief supersedes build163's manual draft flow on `feat/voice-in-composer`. Keep capture and the authenticated Whisper transport unchanged. Microphone levels drive the waveform and a 1.2-second silence threshold; batch transcription completes before a full two-second send countdown. Tapping the transcript permanently disables auto-send for that recording and opens editing. Cancel, hidden tabs, backgrounding and changed API/account context invalidate the session. No fake live transcript or spoken replies. Voice duration is local message presentation; historical server messages do not retain it under the unchanged API contract.

The user explicitly requested a local commit without a push or release. Physical iPhone acceptance is delegated to the user. Inter is bundled as `VoiceInter` for the requested voice typography only; the app's system typography remains the default. Before a future release, update the live privacy wording that currently describes build163's explicit Send flow, and complete physical microphone/permission checks.

## November 1 - Whisper voice input returns an editable draft

User selected voice input only. Build163 replaces Apple speech recognition with in-memory microphone recording and an authenticated `/voice/transcriptions` backend proxy to the supplied FTCTools Whisper endpoint. The provider credential is server-only. No spoken replies, automatic chat send, inventory write or provider fallback. The one-minute capture can be canceled during startup or transcription. The returned text appends to the typed draft and requires explicit Send. This supersedes the build158 automatic voice submission behavior. Preserve build162's App Review submission.

## October 29 — Restrained native-style crossfade after control fixes

Repair Spaces interaction regressions before changing motion. Shared primary tabs
and routes use a short stationary crossfade with modest staggering, no scale or
automatic translation and no blank-frame fade. The outgoing scene remains behind
an opaque incoming surface. UIKit Reduce Motion and Prefer Cross-Fade preferences
are read at launch, on native notifications and on resume. Reduce Motion without
explicit Prefer Cross-Fade switches immediately. UIKit-owned sheets keep system
animation handling. Interactive edge-back remains driven by the route gesture.
Spaces remains skeleton-free.

## October 29 - Spaces loading is static

User rejects skeleton loaders in Spaces and related inventory pages, including actual loading. Use a static loading status for missing data and preserve loaded directories during refresh. Do not reintroduce skeleton rows or shimmer in these flows. Existing short route fades remain.

## October 29 - Loading motion and readable default

Navigation-only skeletons are removed at the user's request. Page-specific placeholders belong only to real pending requests; no minimum display delay. Default text scales by 1.04 (previously .96), composing with system accessibility scaling and preserving explicit Small/Large/Larger preferences. New-chat suggestion pills are opaque neutral gray with no border, tint or elevation.

## October 29 - Mobile textures and navigation loading

User permits the four supplied colored textures only for Space thumbnails; other interface chrome remains monochrome. Stable Space identifiers determine the texture without storing server fields. Skeletons are driven only by pending page data, never navigation or a fixed timer. Ready pages use a short stationary fade; tab state and iOS edge-back remain intact. Regular text is the default, with the top Spaces and More headings preserved. Voice tap auto-submits only a final transcript; cancellation invalidates late results.

## October 28 — Mobile typography is Inter

Use bundled Inter for all app-owned mobile text, including labels/codes, chat, onboarding/auth, framework controls and UIKit inventory lists. Preserve existing sizes/weights and accessibility scaling; do not reintroduce Jakarta/Geist overrides. OS-owned permission/auth/camera sheets retain system typography. The Inter asset is bundled, so no font download is required. Web typography is outside this change.

## October 28 - Onboarding v5 metadata and release boundary

Pre-signup answers are preferences only: used_by does not grant sharing or create an organization. Persist to existing auth metadata and bind retries to the signup account. Keep legacy retained-item recovery. User authorizes TestFlight152 from feat/onboarding-v5 and explicitly leaves main unchanged; no migration or broad branch merge is part of delivery.

## October 26 — Restore build149 mobile behavior

The user explicitly reverted all build150 changes. Build151 restores build149's complete mobile implementation, with only a new distribution number. Build150's Scan entry and Personal/Team onboarding are historical and must not be reintroduced without a new request. PR260 is closed; rollback delivery is PR261. Web, server and account data are unchanged.

## 2026-10-26 — Photo-only Scan entry

Mobile onboarding uses Personal/Team → authentication → Personal Ask, or Team organization creation → single-choice referral → organization Ask. Scan is a monochrome composer control with Take Photo and Photo Library, using the existing extraction and explicit review/save. User explicitly cancelled live Scan Frames and Auto-add; do not restore them as part of this lane. Keep unrelated web/API and UI behavior unchanged.

## October 26 - Retained onboarding draft recovery

Real onboarding drafts must satisfy the existing capture contract: use Other for an empty category, including legacy retained drafts, while preserving stable request IDs and supplied categories. A failed startup save or unreadable draft must offer Continue to app without deleting local data. Deferral is session-only; a future launch retries through the same receipts. Do not call all startup failures connection errors, and never infer saved status from HTTP200 without accepted item receipts.

## October 25 - Sample onboarding TestFlight release authorized

The user requested TestFlight upload after local completion. This supersedes the
v2 prompt's earlier no-push restriction. Apple acknowledged 1.1.1 (138) from the completed
onboarding branch. No public App Store submission is authorized; processing and
physical-device acceptance remain separate from upload acknowledgment.

## October 25 - Offline sample onboarding with broader examples

The v2 sample photo and detections are a labelled local demonstration, not an AI
request. Never save sample inventory, request camera access, or create anonymous
auth sessions during the trial. Signup follows the first answer after 2.2 seconds;
Ask another question dismisses it without immediately showing it again. Retain
real list/describe drafts and existing account-scoped idempotency. Keep the
onboarding concise and useful for homes, dorms/students and labs as well as
workshops; do not introduce extra audience-selection steps. The supplied sample
image remains unchanged. This task's explicit no-push instruction overrides the
standing TestFlight delivery rule.

## October 25 - No automatic pre-launch cutoff

User requests continued use beyond planned Free quotas while gathering testers.
Keep PILOT_MODE enabled with no end date. Upgrade prompts require a fresh server
confirmation of non-pilot limits; cached or offline status cannot authorize them.
Payment activation and enforcement require a later explicit launch decision.

## October 25 - Plans must be reachable through iOS Settings

iOS uses showNativeAccountMenu, not the Flutter ProfilePage settings surface. Keep the informational Plans entry in both menus, independent of mobilePlansVisible (which gates legacy promotions). Test the platform-selected entry and return navigation, not only PlansPage in isolation.

## October 25 - Standard pricing only

User rejected promotional offers. Removed the student/robotics 50% discount from the plan comparison. Keep standard Free/Plus/Team prices and larger-team contact. No discounts are authorized.

## October 25 - Free, Plus and Team plan comparison (mobile)

User approved the proposed three-tier prices and asked for both apps to match,
with Stripe/Apple setup deferred. Plans are informational: $0, Plus $9.99/month
or $99/year, Team $29/month or $299/year for five people. Current access and
server quotas remain unchanged; purchases stay unavailable. See
`docs/pricing-and-limits.md` for exact allowances and future payment gates.
Validation/release in progress; no public App Store submission.

## October 25 — Petals release authorized

The user subsequently requested TestFlight delivery and website deployment. This supersedes the brand prompts’ local-only restriction. Public App Store submission remains explicitly held. Preparing 1.1.1 (133), including chat-first onboarding.

## October 25 — Petals brand v4 (mobile, local only)

Branch `mobile-brand-v4` applies the supplied v4 brand kit to logos/icons and theme tokens. Validation and the complete file list are in `mobile/design/brand-v4/IMPLEMENTATION.md`. The latest prompts say not to push/deploy; no release or TestFlight upload was performed. This branch includes the completed chat-first onboarding commit `90d4881`. Backend, schema, env and deployment configuration are untouched.

## October 25 - Try chat before signup; no structural setup

The new mobile first run offers Snap, Type and Describe before signup. Local
Describe/Type answers precede the Keep prompt; photo authentication rejection is
the explicit exception. No organization/workspace/inventory questionnaire.
Do not embed the reference app: only the provided 3D scene belongs in a WebView.
Persist the trial locally and preserve ownership plus stable bulk-save request
IDs through auth and retries. The repository's real API has persisted Spaces:
use that existing contract despite the prompt's stale no-Spaces-table statement.
The user's explicit local-only feat/chat-onboarding instruction overrides standing
push/TestFlight delivery instructions for this change. No production release.

## October 24 - Save unknown captures in the destination Space's Review

The user clarified that unknown items belong in the Review section of the Space
chosen when saving, rather than as a Review tag on ordinary stock. Save must not
block on their missing quantity. Identified, counted items can save directly and
be edited later. Preserve uncertainty and count units (tablet versus blister strip)
and never present a default one as a measured count. Review remains scoped to the
inventory and chosen Space; tapping a record opens the existing editor.

## October 24 - Space options and stoppable extraction

The user rejected the native iOS Space ellipsis menu; this menu uses Flutter on
all platforms. Other native controls remain unchanged. Extraction must offer an
immediate Stop action and discard late results. Timed loader copy must not claim
measured completion. Use the SVG's existing shadow without extra silhouettes.

## October 24 — Unknown counts are not one unit

A detected photo region is not a count. Keep uncertain quantities explicit until the user confirms or omits that row. Group only confidently counted, disjoint objects with matching visible identity markings; retain their full union crop and evidence. Destination selection does not save stock. A confirmed new destination may bind to the existing draft without losing its crops.

## October 24 — Latest rounded echo artwork supersedes previous icon selection

Use docs/brand-echo-current-20261024 as the current artwork source. The user supplied
findez-logo-echo.zip with standalone findez-app-icon-dark-2.svg/light-2.svg; those
standalone files exactly match round/ in the ZIP, not soft/. Preserve that variant's
1.42 app/favicon scale, rounded paths and original colors. Prior brand selection
receipts remain historical. Activity shine now travels left to right at the user's
request with unchanged two-second timing. Navigation motion remains untouched.

## October 24 - Authoritative brand source supersedes later icon variants

Use docs/brand-authoritative-20261024/source and its source-manifest.json as the
current artwork authority. The user explicitly reselected the original seven
SVGs/findez-logo-svg.zip over later echo/round icon variants. Web and in-app
wordmarks already match; regenerate launcher sizes without changing geometry,
adding strokes, recoloring the orange/blue or changing the UI/nav motion.

## October 24 - Whole-page tab fades and native glass timing

Headers and tab-specific actions belong inside each retained page's fade so a
selection cannot relayout outgoing content. Begin the 340ms ease-out immediately;
do not delay selection callbacks. Native UITabBar stays system-rendered, using
only the public layer timing API for a gentler clock; respect Reduce Motion.
User-supplied rounded app SVGs replace launcher artwork only in this mobile lane.

## October 23 — Native iOS standard controls

Use UIKit for history/settings sheets, simple alerts/choices, UIMenu and standard
header buttons; keep Flutter domain forms and authorization/services. Bridge
callbacks are session-scoped and async failures remain visible. Never replace
UIAlertController's presentation delegate. Glass belongs on navigation/controls;
review cards use quiet content surfaces. Preserve original chat background and
non-iOS fallbacks. See native-ios-controls-20261023 plan.

## October 23 - Use system iOS bottom navigation

User explicitly requested native iOS Liquid Glass. Host UITabBar through
a platform view, leaving its system appearance and selection gestures intact.
Do not substitute a Flutter blur/shader imitation on iOS. Preserve the Flutter
fallback on other platforms and use standard UIKit styling on older iOS.

## October 23 - Keep the original quiet chat background

User rejected the stronger beta 115 chat gradient. Retain the beta 114 background:
black in dark mode and the original warm light landing background. Preserve the
sheet, navigation, settings, Space and voice refinements independently.

## October 22 - Chat history sheet and unified Space scrolling

History is a route-owned bottom sheet, keeping the composer mounted. Avatar stays
on Chat only; Spaces has header search and a manual New space action. Space detail
uses one lazy sliver viewport rather than nested lists. Voice hold/release sends a
completed transcript once, with explicit cancellation and permission failure paths.

## October 22 — Chat executes clear edits and completes creation tasks

The user explicitly requests confirmation only for creation/deletion. New clients
advertise task actions: edits, moves and quantity deltas execute with durable
per-request receipts; one creation confirmation includes dependent adds/moves.
Current DB/card state overrides old prose. Identity is the signed-in actor, never
the shared inventory owner. See docs/plans/chat-control-center-20261022.md.

## October 21 — Native iPhone composer menu

Use UIKit UIMenu on a clear 48-point plus button for iPhone attachment/context
actions. Native camera/gallery alone does not satisfy the requested native menu.
Keep full onboarding and persist the created organization before entering Chat.
Photo name matches propose exact IDs for explicit confirmation; never silently
attach to a fuzzy match.

# October 21 - Explicit chat sources and existing assistant setup

The approved first phase uses file imports and existing Claude Desktop MCP / ChatGPT
Actions connections. Camera and gallery keep the native iOS image_picker integration
(UIImagePickerController camera and PHPicker library); no custom camera/gallery UI.
The plus popover keeps Auto Extract first, groups attachments and saved context,
and separates reference selection from inventory save destinations. Context resets
with a new chat/world and failed sends retain selected sources for retry.
Connections opens the existing web setup and API key management; it does not infer
connection status or advertise unimplemented inbound OAuth integrations.

## October 21 - Inventories open Spaces directly

Workspace inventory rows, Browse inventories and accepted inventory invitations
open a scoped Spaces directory, not MainShell's legacy dashboard. Back from the
workspace flow returns to the same inventory directory. Ask/Spaces/More remain
the main navigation. A shared anchored ellipsis menu exposes Open, Rename for
editors and Delete for inventory owners/admins. Deletion always uses the existing
preview, move-items-or-delete-contents choice and exact-name confirmation; a menu
tap alone never deletes contents. Do not add decorative unsupported menu actions.

## October 21 — Immediate destination save and floating chat controls

The user explicitly chose suggested Space chips to select and save immediately.
Keep inline resource links as navigation and preserve duplicate confirmation,
Review uncertainty and retry identity. Chat source capture never forces a Space
before extraction: photo, spreadsheet and barcode share the draft lifecycle.
Use a measured overlay viewport so content can scroll under the glass controls
while the first and last content remain reachable. Appearance opens collapsed.

## October21 — Auto Extract is a durable chat draft

The + menu exposes Auto Extract first; image-only attachments start FIND. Preserve
full observation evidence in a canonical private conversation message, refine that
same draft, and require explicit Save items. Uncertain observations go to Review;
confirmed items use existing idempotent capture-save. Freeze after save begins so
retries cannot change destinations or duplicate partially committed records.

## October 21 — Reviewed management, compact default and direct preferences

The former Small (.9) becomes Default; legacy Small selections retain their
physical size, and all choices compose with OS accessibility scaling. Organization
selection appears only on Ask; Spaces/More headings occupy the former header.
Avatar opens preferences directly. Placeholder typing is idle-only and respects
reduced motion, focus, drafts, lifecycle and offscreen tabs.

Chat may propose saved-detail edits, moves, tracked price/expiry and reorder rules.
Every write uses an exact review card and a fresh atomic snapshot/authorization
check. Reordering creates approval requests; approval never purchases or adds
stock. Receiving requires another explicit review and is idempotent. Moves retain
identity/media/history and require destination edit access; existing project
allocations must be released first. Older clients do not receive advanced tools.
Production migration074 still requires explicit user approval.

## 2026-10-20 — Ask iOS notification permission at app opening

The user's explicit request supersedes the former explicit-Enable-only prompt
policy. Request native alert/badge/sound authorization after the first active app
frame, even before sign-in, only while iOS reports notDetermined. Keep the OS as
the durable source of permission state. Never register an anonymous server token;
existing authenticated reconnect, Settings and sign-out cleanup remain in place.
Permission failure cannot block onboarding or inventory navigation.

## October 20 — local mobile glass presentation

World shell controls share a bounded frosted surface and native iOS typography.
Navigation remains Ask/Spaces/More, with tooltips and semantic labels on the
compact icon bar. High contrast uses solid surfaces and Reduce Motion disables
the selection animation. History title search is local to loaded scoped rows.
Keep styling separate from inventory permissions and AI action contracts; this
release does not address provider/photo processing behavior.

## October 20 — mobile starts with organization-scoped Ask

Ask, Spaces and More replace the normal dashboard-first entry. Organization is
an authorization boundary; each inventory write still resolves its explicit
inventory context. AI structure creation is reviewed and additive, never a
migration of existing customer contents. Active Chat retains its element and
in-memory session while navigation chrome changes. Invitation targets remain
explicit. Production073 precedes the dependent API and build100.

## October 19 — explicit removal choices and protected Owner

The user confirmed Admins cannot remove the organization Owner. Owner/Admin
removal of other members automatically revokes descendant assignments; owned
organization workspaces pass to the designated Owner. Removal confirmations offer
keeping/moving descendants or deleting together instead of requiring empty
containers. Existing owners and IDs are preserved during moves; destination
permissions apply and old sharing is revoked. Organization deletion remains
Owner-only; Viewers remain read-only. No unrelated Dashboard/layout changes.
Do not use the founder account for QA; use isolated synthetic identities.

## Session recovery and full item photos (October 19)

Expired access tokens must refresh without treating ordinary app inactivity as
sign-out. Use Supabase Flutter 2.16.0/GoTrue 2.26.0 recovery/race fixes; preserve
saved sessions through retryable errors but honor genuine revocation. Do not
extend JWT lifetime or disable token rotation. Item photos open full-screen via
the existing private delivery path, with zoom/pan and Close for all readers.

## 2026-10-19 — Organization administrators and inline items

The user explicitly grants organization Admins access to all child resources,
including restricted inventories. This replaces the earlier restricted-content
exception for organization Owner/Admin only. Viewers stay read-only. Only Owner
can delete the organization. Preserve personal/cross-organization isolation.
Task assignment and invitation issuer attribution must reflect an actual recorded
actor; do not invent missing historical attribution.

## One saved identity photo with explicit crop acceptance (2026-10-18)

Use the Settings photo for authorized People/task/file/activity identities, with
initials when missing or unavailable. Read only already-authorized roster IDs;
never expose raw private paths or broaden membership. Before upload, circular
preview and 512px PNG export must share the same source rectangle. Support drag,
pinch/controls and Reset; explicit Use photo commits, Cancel uploads nothing.
Keep account/late-response guards and unsaved profile fields. Photo replacements
and removal must refresh existing identity widgets, including task attribution.

## Chat transport and presentation are separate (2026-10-18)

Honor gateway stream requests and normalize fragmented text/tool calls. UI queues reveal short chunks with 180ms fades even if the gateway batches a whole model answer. Network completion must not flush pending text. Historical answers do not animate; Reduce Motion skips presentation effects. Keep permission, action-receipt and private-photo guards.

# October 18 Chat prose belongs to the model

Do not restore deterministic question/answer routers or canned project, preference,
photo or action replies. The configured model interprets each turn, chooses tools
and writes every successful reply. Retrieval, permissions, evidence and action
receipts remain code; failed/empty generation is an error, not an assistant answer.
An attached photo does not imply an identification task. Address the user's actual
intent and supplied capability facts. Never claim bulk attachment is available,
infer empty Spaces from photo matches or recommend Capture for existing-item
photo attachment. The current supported path is the saved item's photo gallery.

# October 18 Account containment and existing photo compatibility

Never push the transparent combined ProfilePage body directly from a main-page
account button. Use the opaque AccountPage with AppBar/safe areas, the compact
existing ProfileHubPage and separate account editor/Settings destinations.
Keep current-account binding and normal back navigation. Dashboard content stays
unchanged. Existing trusted Storage locators may contain //storage; treat them as
locators for authenticated delivery, never restore public access to hide a client
compatibility bug. After changing an immutable SQL path parser, rebuild its
expression indexes so existing rows receive the new authorization lookup.
Preserve the self-hosted Kong template outside the added service fragment and
probe its actual entrypoint substitutions, not only a raw YAML parse.

# October 18 resource roles and photo authorization

Use current workspace roles for inherited inventory access, with deliberate
custom/No access taking precedence. Workspace administration is separate from
restricted content. Only inventory content Owner/Admin deletes a Space.
Ownership transfers require exact-name confirmation and current membership.
Photograph URLs are locators, not grants: first-party photos require current
session authorization and old bearer/public Storage URLs must be blocked at the
gateway. Preserve ordinary team visibility and personal accepted legacy shares.
Activate with compatible web/mobile delivery, not by flipping bucket visibility
alone. The user withdrew the accidentally pasted Founder Dashboard request.

# Invitation acceptance establishes an explicit organization destination

Accepted access invitations target the exact organization/workspace/inventory
from the confirmed receipt, then revalidate current server access and parents.
A single account-bound root handoff retires old inventory clients/routes; do not
stack another shell that can reveal the prior organization on Back. Manual codes,
links and Notifications share the same consent and destination flow.

# October 17 Space creation starts with capture

The empty Space Add Item button and its plus control open the same three choices:
Scan Photo, Scan Barcode and Import Spreadsheet. Use the existing selected
inventory/Space and save-confirmation flows. Do not start this Space entry point
in an empty manual item editor. Keep manual correction of scan results and
editing existing items. Other entry points and the dashboard are unchanged.

# October 17 organization is the mobile navigation boundary

The top-left organization pill is the cross-organization selector. Workspace
choices and inventories are contained in its selected organization, validated
with authoritative parent IDs. Empty organizations remain selected on restart;
slow responses, failed refreshes and deleted workspaces cannot reveal another
organization's directory. Existing private/independent workspaces remain in the
separate Personal scope without moving records. People, Tasks and Files are
visible workspace controls, with settings/activity/deletion secondary. The
inventory context header hosts the pill; dashboard content, Scan, Ask and Spaces
stay unchanged. This supersedes the earlier global workspace picker and hidden
collaboration menu. Keep existing deletion guards and confirmed receipts.

# October 17 setup keeps the existing auth and collaboration owners

The interactive mobile world is one route with stateful steps and a persistent
canvas model. It replaces first-run setup; optional questionnaire and inventory
tutorials remain separate. Follow the user's later provider-first auth reference,
not the older package's auth-layout freeze. Never put a placeholder into the
organization controller. Selection advances without Continue. Team and personal
setup create real records only after auth, through the existing authorized APIs.
Bind drafts/receipts to one account before writes, save each returned ID before
continuing, and reconcile unknown outcomes rather than blindly repeating POSTs.
The existing APIs do not support server-level idempotency. Preserve an honest
unresolved state instead of creating duplicates. Keep the original auth gate
and composite its handoff, avoiding a second auth navigation owner. Do not reset
saved appearance choices; first-launch fallback remains light.

# October 17 shared catalog writes are server-owned

Client JWTs cannot insert, update, delete or truncate the shared catalog or barcode
aliases, even when signed in. Retain signed-in catalog reads. Ordinary backend
learning may only create/correct community records through the service-only
transaction; it cannot promote verification or overwrite verified manufacturer
data. Confirmed aliases require an existing verified target and cannot steal a
canonical or alias code, including UPC/EAN/GTIN equivalents. Both transactions
take the same normalized barcode lock. Trusted manufacturer maintenance remains
an explicit server/admin operation. Never restore public write grants on rollback.

# October 16 capture progress owns its route

Never dismiss an upload's root dialog by popping the caller's nested navigator.
Own the DialogRoute and remove exactly it in finally on success/error. Preserve
the source Space and unrelated modals. Check the originating route is still
current before showing results; mounted alone is insufficient during a suspended
pop animation. No automatic re-extraction or implicit inventory write is added.

# October 16 preserve per-item scan images independently of certainty

FIND result bbox is x/y/width/height, not opposite corners. Crop URLs can be absent;
use the documented item-ID crop endpoint and persist the decoded image before
job cleanup. If unavailable, crop the original using the stored-frame dimensions.
Keep the original source separately, and preserve uncertain Review behavior.
Do not guess geometry or rewrite existing customer images lacking persisted boxes.
No model, provider, schema or transport configuration changes are required.

# October 16 mobile alerts preserve identity and access boundaries

A visible bell opens the existing authenticated inbox independently of inventory.
Request OS permission only from the user's phone-alert action; restore previously
authorized registration after launch/resume. Clear registration and native alerts
on signout. Push payloads carry recipient identity and never invitation secrets;
invitation delivery rechecks pending state, verified email and sender permission.
In-app activity also rechecks current workspace/inventory access. APNs acceptance
is not proof of device display; keep actual phone delivery as manual acceptance.
Migration 052 is additive and service-only. Keep it on runtime rollback. Planning
questions require advice/clarification rather than a literal no-match response;
current authorized context is the authority for owned-item claims.

# October 16 explicit deletion and category settings

The user explicitly extended 049 empty-only deletion to an optional contents
purge, approved in 050. Empty-only stays the default; name/role checks are atomic,
cross-inventory dependencies fail closed, files use private durable cleanup and
shared reference checks. Account Auth deletion precedes destructive cleanup;
ownership blocks are actionable and borrower history is retained. Deleted Auth
identities cannot use private Storage with stale JWTs. Preserve safeguards on
rollback. Web settings categories are real protected pages, not scroll anchors;
reuse existing fields/actions and keep inventory dashboard/Spaces unchanged.

# October 16 inventory-first workspace navigation

Keep dashboard, Spaces and opened-inventory flows intact. Workspace entry opens
its inventory directory with creation available at every inventory count;
organization and workspace management remain outside the inventory. Scope
professional directory typography/theme to these routes only. Organization IDs,
not duplicate display names, determine grouping. Deletion requires a current
owner/admin, exact name and no content foreign keys, all checked under database
locks through a service-only RPC. Do not add cascading content deletion to make
this convenient. On rollback keep migration 049; the prior runtime has no DELETE.

# October 16: approved account-memory activation preserves server work

After explicit user approval, apply reviewed migration 048 before the dependent
backend, with a fresh private backup and successful isolated restore/migration
rehearsal. Deploy only the reviewed backend overlay including the retrieval
prerequisite; preserve unrelated server modifications and production settings.
On runtime rollback retain the schema and tightened permissions; never restore
unsafe anonymous grants or automatic inferred-memory collection. Web fixture
builds remain prohibited for publication. Existing uploaded beta 70 uses this
backend; deployment documentation does not require another native binary.

# October 16 explicit account memory boundary

Use authenticated actor identity for account preferences, independently of the
inventory's effective owner. Keep aliases private to actor + authorized inventory
and bind them to actual Space IDs. No inferred traits, arbitrary profile facts,
model-generated key/value promotion or old Q&A as current inventory evidence.
Keep style enum-based and factual records authoritative. Users must opt in and can
inspect/edit/forget/export. Serialize writes and revisions in Postgres, deduplicate
operation IDs per actor, reject changed-body reuse and keep receipts without raw
content. Database guards block legacy extractors after migration, including after
forget. Existing legacy rows stay unverified until explicitly replaced or erased.
Keep migration 048's security boundaries on rollback; never restore public memory
policies. No new model provider, queue, vector service or infrastructure is needed
for synchronous explicit preferences. Inference, training, retention automation,
complete account erasure and broader evidence ingestion require later review.

# October 16 standing push and beta delivery instruction

Tanya explicitly requests pushing all completed task changes and a new TestFlight
build going forward. Reuse completed checks; do not repeat checks after pushing
or building. Stop after upload acknowledgment without waiting on processing.
Do not confuse a beta upload with backend deployment or public App Store review.
Documentation-only release receipts do not trigger another binary.

# October 16 grounded assistant candidate

Common selected-inventory questions use authorized saved fields and deterministic
evidence before model generation. Follow-ups reference an owned conversation's
saved result IDs and re-read current records, never another thread's account
history as fact. Retain server-validated inventory/actor context while consuming
SSE and deferred work, because dependency lifetime can end before the body.

Model tool output is untrusted. Keep existing provider selection, validate against
existing tool schemas, and require a fresh unique target and literal user values
for conditional name/category/location/notes edits. Unsafe additions, quantity
deltas, creation and destructive chat actions hand off to existing confirmation
editors until durable request receipts and atomic event/stock writes exist.
Never claim a saved edit from provider prose alone. These are local candidate
changes until backend deployment. The latest user instruction now authorizes
commits, pushes and a new TestFlight build using completed checks.

# October 16 mobile place versus inventory context

The phone reopens on the last authorized Personal/workspace home, scoped per
signed-in user. Opening an inventory does not replace that place preference.
Workspace grouping derives from authorized server overviews, never names or
client guesses. Offline restore is retryable; explicit lost access falls back to
Personal. Keep the reference visual theme local to place home/switcher/People.
Inventory dialogs must share their action navigator under the inventory host;
otherwise an outer dialog can accidentally pop the inner inventory root.

# Decisions

## October 16 TestFlight delivery preference

Tanya requests a new TestFlight build after each completed mobile change. Treat
this as standing authorization to increment, check, archive, validate, upload and
assign to the existing internal groups when available. Tanya subsequently said
to stop once upload is confirmed instead of waiting for Apple processing. Report
processing and assignment as pending; do not claim installability without evidence.
Keep public App Store version/build
selection and submission held. Distinguish Apple upload, processing, internal
availability, external beta review and physical acceptance. Never claim an upload
alone means testers can install. Keep credentials and durable release receipts
outside source control. Documentation-only follow-ups do not produce another IPA.

## October 16 mobile working context

Mobile now follows the existing optional organization -> workspace -> inventory
relationships. Replace the old Teams shell segment with a collection chooser and
keep Home/Capture/Ask/Find inside one authorized inventory. Workspaces remain the
existing Team records; do not duplicate or migrate them for mobile. Account-bound
immutable API clients and Navigator lifetimes prevent retargeting in-flight saves
or carrying drafts/caches across selections. Restore only a previously chosen ID,
reauthorized by the backend. Incoming spreadsheet shares require an explicit
inventory destination. Keep personal collections and existing explicit shared-code
Join flows compatible. This is source implementation, not a native release.


## October 15 organization actions and deletion scope

Use one owner-only three-dot menu for organization actions on cards and inside an
organization. Rename keeps the existing identity-preserving workflow. Tanya chose
deletion only when no workspaces are attached, including workspaces the owner
cannot see in their assigned directory. Require the exact current organization
name. A backend-only database function rechecks ownership/membership, serializes
changes on the organization, preserves workspaces and records a durable audit in
the same transaction as organization membership/invitation cleanup. Do not expand
this into cascading workspace, inventory or item deletion.

## October 15 workspace discovery versus inventory access

Workspace members may discover inventory names and explicitly approved directory
descriptions by default. Hidden inventories remain absent without current access.
This is an independent directory projection, not a broader content grant: counts,
items, documents, locations, AI and exports still require the current inventory
role. Pending requests are explicit recipient consent for viewer access only; a
current administrator must approve transactionally. Decisions cannot be replayed
to restore revoked access. Organization/workspace invitations keep their separate
acceptance flow. Personal stays simple; workspace Overview reuses existing tasks,
files and audited activity without inventing future discussions or workspace AI.

## October 15 resource rename ownership

Organization/workspace names can be changed by their existing `owner_user_id`
(the creating account); no separate creator column or migration is introduced.
Inventory creators use `created_by_user_id` and must retain current access. Existing
inventory owner/admin rename rights remain compatible. Rename changes only the
name, preserving resource IDs, parent scope, memberships and contents. Personal is
a fixed navigation context rather than a renameable workspace record.

## New collaboration members must consent (October 15)

An administrator's Add/Assign action creates an invitation when it would introduce
a new organization/workspace membership or inventory access. Access begins only
after the recipient, signed in with the invited confirmed email, explicitly
accepts. Email/code/notification previews and sign-in are read-only. Existing
memberships remain; authorized existing-role edits and revocation stay immediate.
Pending invitations expire after seven days and can be cancelled. Acceptance
rechecks current sender authority and parent scope transactionally; replay never
restores later-revoked access. Old Space/Team self-join flows remain compatible.

## 2026-10-15: Navigation follows the selected FindEZ context

Separate organization/workspace selection from management. Organizations expose
Workspaces and People; workspaces expose Inventories, People, Locations, Board,
Documents and Activity according to existing access. Inventory navigation exposes
capture/find/record workflows and people/access settings. Account navigation must
not offer unscoped inventory actions. Use restrained choice cards, on-demand
creation dialogs, one content heading and breadcrumbs that preserve the selected
context. Inventory-name breadcrumbs open that inventory's dashboard. Reuse working
team tools as individual workspace panels, preserving API authorization and legacy
routes. Do not copy infrastructure administration or invented usage data from the
Supabase visual reference.

## 2026-10-15: Explicit organizations and inventory permissions

Organizations administer membership; existing Teams remain workspaces/projects.
Organization membership never grants workspace data. Workspaces are collaboration
boundaries; inventories are collections; physical locations are independent trees
attached explicitly to inventories. Preserve existing access as `legacy`; new
inventories default to viewer access. Workspace owner/admin retain administration;
other members can receive narrower inventory admin/editor/viewer/none overrides.
Revocation invalidates grants, cached reads and older routes. Enforce permissions
in the backend and restrictive database policies, with audited transactional
management. Existing records and organization relationships must not be guessed
or rewritten. The migration is additive and must pass a restored-copy rehearsal.

## 2026-10-15: Choose workspace and inventory before the website dashboard

The user selected a two-level entry flow using Supabase organization/project
pickers as the reference. A workspace is Personal or an existing Team; an
inventory is an isolated collection within it; a Space is a physical location.
Use explicit URL inventory context and an authorized server boundary for every
inventory data journey. Keep account/billing administration global, membership
and roles authoritative, private conversations actor-specific, and legacy private
documents private. Existing records keep their IDs, owners and content and gain
default inventory associations. Existing mobile and integration contracts remain
compatible; the new selector is website-only. Never aggregate all workspace
history into a selected inventory or silently choose the first Team.


## 2026-10-14: Preserve original uploaded columns alongside live inventory

Excel, CSV and JSON imports retain an ordered source snapshot on each item, with
exact named headers, duplicate/unnamed positions, empty values and structured JSON.
Map each worksheet independently. Keep source values separate from current
quantity/location and show them as Imported details on mobile and web. Do not
collapse source data into generic Notes, discard unmapped columns or merge rows
whose source fields differ. Legacy items stay unchanged; historical lost columns
cannot be recovered without a source-file reimport.

## 2026-10-14: Use one visible page identity and open web layouts

The user explicitly selects open layouts with quiet dividers and fewer boxes.
Keep one page title in content; the shared toolbar is for navigation utilities.
Remove the redundant FindEZ navigation caption and contract navigation labels
with the rail. Prefer simple rows, spaced text tabs and restrained secondary
actions. Preserve necessary input, photo, dialog and permission boundaries.
Do not add decorative copy or icons to fill newly opened space.

## 2026-10-14: Guided tour belongs to a fresh installation

Automatic product guidance is installation-scoped, not account-scoped. Prepare
its durable state before onboarding/authentication can write preferences, and
consume the one automatic attempt before displaying any overlay. Finishing,
skipping, backgrounding, interrupted startup and sign-in changes must never
re-arm it. Existing sessions or legacy onboarding/tour preferences suppress it
on upgrade. Opening personal or shared Spaces no longer starts a separate tour.
Failed storage confirmation must keep automatic guidance closed. Preserve setup
questions and pending first-Space creation independently of tour eligibility.

## 2026-10-14: Launch capture identity and honest evidence

Capture saves represent separately reviewed physical observations, so equal names
must not merge their locations, variants or photos. Reuse existing item UUIDs with
owner-bound request identities and real read-back receipts for retry safety.
Imports retain their separate legacy contract. Neither an inventory edit nor an
answer retrieval time proves physical presence. Use recorded-location wording
until a genuine confirmation workflow exists. Exact identifiers establish a
product match; name similarity is tentative. The user explicitly defers visual
similarity because FIND source is unavailable. Shopify remains outside launch.

## 2026-10-14: Planned subscriptions are distinct from payment readiness

The user supplies five USD tiers and limits and requests UI preparation before
Stripe is configured. Show Free, Pro 19/149, Team 99/790, Business 299/2490 and
Enterprise custom, with monthly/yearly choices. Preserve current pilot access.
Do not enable checkout, fake a Stripe URL or grant access from a success page.
iOS subscriptions require an actual native purchase/restore and verified backend
entitlement path; a pricing screen alone does not implement it. New limits stay
planned until the provider lifecycle and server enforcement are implemented.

## 2026-10-14: Mobile UI accents are neutral except bottom navigation

The user expands the request to the whole mobile app and explicitly keeps
orange only in bottom navigation. Buttons, floating Add controls, selection
pills, focus accents, onboarding/tour controls, Teams icons and invite surfaces
use neutral grey or restrained glass. Keep navigation's orange in dedicated
tokens so shared action styles cannot recolour other controls. This supersedes
the earlier orange primary-action treatment. Preserve supplied logo assets,
the accepted Home number colours and semantic warning/error/success meanings.
Use readable foregrounds in both themes and the existing solid high-contrast
fallback. No route, API, permissions or data behavior changes belong here.

## 2026-10-14: Capture and Find selection pills use neutral glass

The user identifies Scan Barcode/Auto Extract and Spaces/Teams as the two
orange selection pills to change. Use neutral grey glass and ordinary readable
selected labels/icons, preserving their interaction and the bottom navigation's
existing palette. Reuse FrostedSurface and its high-contrast fallback. This is
a scoped selector change, not a return to coloured cards or a layout redesign.

## 2026-10-14: Home colour belongs to decision numbers, not card fills

The user rejects the experimental coloured surfaces. Home retains neutral cards
and labels; only the numbers use mustard for need identifying, purple for to buy,
maroon for out of stock and forest green for lent out. Zero uses its category's
colour; unknown reads keep a neutral dash. Search examples must look like hints:
smaller regular grey text on the neutral field, separate from larger typed input.
Suggestions are smaller regular grey text. Finish Home before changing another
page, and wait for the user's page-specific instructions.

## October 14 uploading does not commit a capture

New first-party Capture uploads request preview-only extraction. Uncertain
results receive an account-bound, expiring signed preview, without a Review
queue row. Only the explicit Save action persists them as pending reviews.
Preserve the original signed photo and FIND evidence; allow bounded identity
edits, scope reads/writes to the current owner, reject altered/expired previews,
and reuse one source key for retry-safe saves. A fresh upload gets a new preview
identity. Use a domain-separated key derived from the existing server-only
service credential, never a client credential or new model-generated evidence.

Photo chat retains its conversation/photo context and performs inventory reads,
but creates no Review items and does not claim results were saved there.
Keep the existing extraction contract for older clients without the preview
flag until updated clients are delivered. This compatibility path still queues
uncertainty on upload; the full Capture fix requires the new mobile binary.
No migration, historical Review cleanup or automatic inventory creation belongs
to this fix. Existing saved reviews and their resolve/dismiss behavior remain.

## October 14 assistant replies avoid em dashes

Apply a shared writing instruction to text chat, photo explanations, document
summaries and legacy EEZY chat. Normalize any remaining U+2014 punctuation to a
spaced ASCII hyphen before assistant text is emitted and saved. Keep user input,
tool arguments/results, inventory records and source/navigation snapshots intact.
This applies to new replies without rewriting existing conversation history.
The policy belongs in the shared backend so mobile and web use the same output.

## October 14 glass replaces inverted neutral controls

The user identifies black selected Appearance choices in Light mode and requests
a glass treatment for all neutral buttons using the same inverted fill. Reuse
the local frosted surface, with theme-aware labels and a tinted selection outline.
Keep selection semantics, hit targets, pending-save lockouts and real callbacks.
High contrast uses solid surfaces. Orange primary actions and destructive color
meanings stay distinct. This is Flutter presentation, not native Liquid Glass API
adoption or a backend/schema change. The validated pre-glass build-63 candidate
is superseded before upload; deliver only the rebuilt and verified candidate.

## October 14 Account belongs on Home and weights ignore OS Bold Text

The user removes Profile from the bottom navigation because FindEZ is an
inventory tool. Keep four core tabs and move a small account control to Home's
header. Its Account page retains existing editing, settings, documents, alerts,
lent items and setup functions. The shell-owned profile store and live unread
count stay shared so edits and notification reads update the Home control.
Back returns to the existing Home, retaining its draft and content.

This supersedes the earlier OS-dependent typography policy. Keep regular body
and editable text (400), with at most medium emphasis (500), whether iOS Bold
Text is enabled or disabled. Do not change the phone's global setting. Preserve
OS/app text scaling, VoiceOver, Reduce Motion, high contrast and semantics.
Remove obsolete bold-weight overrides rather than reintroducing them on screens.

## October 14 conversation focus stays in the existing shell

After a message is submitted, hide the tab bar and keep the same ChatPage in its
existing PageView. Pin a plain accessible Back control and New chat above the
scrolling messages. Back returns to the tab the user came from while preserving
the conversation, draft and streaming request; re-entering Ask resumes it.
New chat explicitly clears the conversation and restores navigation. The empty
Ask screen retains its normal tabs. Reduced motion skips navigation-size changes.
Spreadsheet import needs only its destination, file action and accepted format/
size limit, with real errors and result counts retained. Remove promotional
explanations and decorative icons without changing import processing.

## October 13 pre-submission mobile presentation

The user chooses a questionnaire without a brand header and with a plain small X
without a surrounding circle. Its invisible 44-point tap area stays accessible.
The presentation uses image-backed Home captures, a compact translucent guided tour, and simpler Ask
copy. Keep the questionnaire's saved-answer and launch behavior unchanged.
Home presentation excludes missing, invalid and failed images without removing
inventory or changing quantities. Empty capture strips are omitted.

Use one moving navigation indicator with a 350 ms spring, up to 1.4 horizontal
stretch, and a separate 1.06 surface pulse. Icons and touch targets stay fixed.
Reduce Motion uses a stationary cross-fade; high contrast uses solid surfaces.
Apply glass locally to navigation, tutorial and small controls, rather than
changing every product surface. Supplied logo assets are retained byte for byte
in mobile; generated native icons preserve their pixels. Light is the default
only when no valid appearance preference is stored. Explicit Dark and System
preferences remain supported. Use ASCII punctuation in new comments and commits.

Source is on `feat/mobile-submission-polish`, based on delivered build 62.
Public App Review submission remains held pending final acceptance. Uploaded
screenshots are assets in the 1.0.8 draft, not a completed review submission.

## October 12 reference-led onboarding and auth presentation

The user rejects the radio-circle list and decorative icon badge, then supplies
an outlined-choice reference. Use centered questions, full-width icon choices,
top progress and the established FindEZ sans-serif type. Glass is restrained and
contrast-safe; finite page/selection transitions respect reduced motion. Keep
the same four answers, owner isolation and confirmed-save behavior. Auth gets
one heading, inventory-specific copy and optional work details behind expansion;
preserve identity fields, signup consent/eligibility, recovery and all providers.

## October 12 onboarding answers and actual guided tour

The screenshot identifies the six-step app spotlight tutorial separately from
first-launch onboarding. Use opaque theme surfaces, short instructions, real
buttons, target highlights and layout from actual card size. No blur, glow or
perpetual bouncing arrow. Keep route targets, completion and Space discovery.
First-launch setup asks four optional questions: intended use, inventory types,
main goal and collaboration. Save after sign-in, bind local pending answers to
one account, serialize edits and confirm writes before reporting success.
Store the latest answers in `onboarding_responses`, independently of inventory
and Teams; operator reporting starts in the database, without an admin UI or
third-party tracking. Own-account reads and auth-user deletion cascade apply.
Profile supports changing answers. Preserve existing completion/signup/invite
flags and do not create a Space or Team from descriptive answers.

## October 12 walkthrough clarity

Keep the four account-free interactive examples and existing completion/replay,
invitation and launch behavior. Use short general-inventory copy, one simple
illustration per example and explicit theme contrast instead of dense diagrams.
Keep system app fonts and accessibility scaling. Native previews and fictional
examples do not create inventory or prove physical capture/permissions behavior.

## October 12 inventory audiences and Team categories

FindEZ is an inventory product for homes, businesses, labs, schools, teams and
industry. Team category describes a group, independently of licensing, roles or
catalog coverage. Retain legacy robotics program keys; add general categories
and `custom` with a trimmed, single-line 1-60 character `custom_category` label.
Persist and return that label instead of accepting arbitrary program codes.
Migration 040 must deploy before the expanded forms/backend. Category lists
start unselected and sort alphabetically; failed saves retain the draft.

## October 12 build-60 delivery scope

The user authorizes uploading the prepared notification/legal-link candidate to
TestFlight and enabling the two existing internal groups. After 1.0.7 approval
closed its build train, advance only version metadata to 1.0.8+60; preserve the
rejected original artifact and verified runtime behavior. Do not create a new
public submission or replace the released 1.0.7 (59) selection. Physical phone
acceptance remains deferred and is separate from Apple processing/group access.

## October 11 native notifications (launch prompt superseded October 20)

OS notification authorization belongs to the phone app; ask for new permission
from the explicit inbox Enable action and reconnect an already granted permission
without prompting at launch. Inventory refreshes must not ask. Keep server inbox
counts authoritative, never infer zero after a write, and invalidate stale reads.
Clear OS alerts and registration when leaving an account; reassign the backend
token on the next authenticated registration, without blocking offline logout
on an ancillary server cleanup. Use account keys to recreate the shell on an
identity switch. Automated/native compilation checks do not prove APNs delivery.
The user chose candidate preparation with physical acceptance deferred.

## October 11 legal consistency and actual storage

Use `/privacy` and `/terms` on `https://findez.ai` as the canonical documents for
web and mobile. Native settings/auth links open them in the external browser,
with visible retry/copy fallback; do not maintain another embedded policy.
Keep a restrained public header and redirect redundant feature pages to the
actual tools, preserving their sign-in guards. The current cookie notice is
informational because optional tracking is absent; do not manufacture consent
switches or add providers before the user selects them. Record explicit new
signup eligibility and Terms acknowledgments without claiming verified age or
retroactive acceptance by existing users. Permission purpose strings must name
actual features; remove unused location/photo-saving declarations. Legal text
must disclose current access/transport and deletion limits instead of making
unsupported security, training, retention or worldwide compliance promises.

## October 11 notification read state

Treat the server inbox as authoritative. After a read write, invalidate older
requests and re-read; do not assume the count is zero when another event may have
arrived. Same-tab snapshots update the bell immediately; other tabs receive an
invalidation and fetch their own data. Ignore foreign-account events, preserve
visible rows during background reads, and show failures instead of inventing an
empty feed. The bell feed contains Team updates within the current 14-day window;
local stock reminders are a separate capability. No web push provider is added.

## October 11 professional web presentation

The user wants the existing app font retained, with Source Sans 3 for AI replies
only. Render replies as safe Markdown with GFM; raw HTML and generated remote
images are disabled. User input remains plain text. Sources stay available in a
closed disclosure, without permanent evidence cards. Desktop navigation can be
pinned with an accessible button or blank-area double click; pinning resizes the
page and persists locally. Narrow drawers retain focus isolation. Empty Home
attention counts and example prompt chips are removed. Browser titles use `|`.
Do not introduce optional analytics/ads or pretend cookie switches: no providers
are selected. Separate notification and canonical legal/mobile-link work remains.

## 2026-10-11: Summarize Ask photo detections instead of repeating scan fragments

Photo detections can be overlapping fragments rather than distinct physical
objects. Group duplicate names with the same product identifiers into a short
list of item types, never infer physical quantity from repeated detections, and
do not name-match generic unknown labels. Present uncertainty and the inventory
check once; missing saved matches do not prove lack of ownership. Keep exact
barcode/brand-and-part matching separate from possible name matches. Omit generic
categories from chat and include estimated dimensions only when asked. This is
shared backend presentation, preserving the existing client and saved-context
contracts and the underlying FIND/Review results. It does not claim to correct
every model identification or rewrite previously saved conversations.

For a noisy scene with four or more labels and no product identifiers, use the
existing language gateway to select up to three coherent main subjects, allowing
only validated indices into supplied labels. No generated names, quantities,
URLs, inventory data or mutation tools enter this selection. Preserve certainty
from the original evidence. Bound this optional request to 12 seconds and retain
the deterministic six-type fallback on unavailable or invalid selection. A valid
empty selection reports that the scene could not be identified reliably. Clear
single-item and identifier-backed product replies do not need this extra step.

## 2026-10-08: Disclose AI processing by operator and feature

The developer confirms FIND and the FTCTools language gateway perform inference
on their own servers. Third-party model authorship does not imply third-party
hosted processing. Do not name OpenAI as a current mobile processor based on
obsolete legal copy, or imply every AI-related feature is private server-only:
optional Apple Speech can send microphone audio to Apple, and separately
configured external assistants can read user-authorized inventory via API keys.
Correct the in-app policy and Terms in a replacement binary rather than claiming
submitted build 58 already contains the correction. Replace reconstructed
marketing screenshots with genuine native iPhone/iPad captures and preserve the
original artwork. An App Review reply and uploads remain separate external
actions; do not claim them complete until verified in App Store Connect.

## 2026-10-08: Simplify landing copy and return signed-in visitors to Dashboard

The user's later landing-page request supersedes the earlier exclusion for these
two edits: remove the entire chatbot/database hero paragraph without replacement,
and show Dashboard linking to `/home` instead of top signup/sign-in actions for
signed-in visitors. Initialize the landing link from server-verified identity so
returning visitors see the correct first render; keep marketing links current
through Supabase browser session events. This is presentation, not an auth guard.
Existing per-page workspace verification remains authoritative. Preserve the
landing animation, remaining content, deployed interior and self-hosted release.

## 2026-10-08: Persist the workspace frame and reveal desktop navigation on hover

Put AppShell and its theme/profile state in `src/app/(workspace)/layout.tsx`.
Keep server authentication in every page, with the existing protected URL list.
Loading and retry boundaries replace only page content. The route group does not
change URLs and excludes marketing, authentication and public API documentation.

The user requested a compact desktop icon rail with smooth expansion on mouse
entry and collapse on exit. Reserve 72px for content and overlay the expanded
232px sidebar to avoid shifting the page. Keep labels available to keyboard
focus, retain link names/tooltips, respect reduced motion and preserve the
narrow-screen focus-trapped drawer. Avoid the old `is-hover-expandable` class,
which activates conflicting legacy global rules.

## 2026-10-06: Rebuild the web interior from actual mobile capabilities

Use submitted build 58 as the presentation and behavior authority. The supplied
desktop prototype guides hierarchy, spacing and navigation, but its future
features are not implemented or advertised. Keep all actual routes and developer
entry points accessible, and keep personal/shared Spaces and Teams distinct.
The user explicitly excluded the landing page: interior styles are scoped to
interior classes and public landing source/assets remain unchanged.

Web purchase planning follows mobile's opt-in, ordered and confirmed absolute
arrival semantics using existing stock routes. It remains account/browser-local;
do not imply shared orders or synchronization with mobile's local purchase plans.
Preserve a pending absolute stock count before a write so a lost-response retry
cannot double-add stock. Account-bound requests and keyed private views prevent
late responses from carrying another account's data into rebuilt clients.

No new backend contract or schema is needed. Preserve public API documentation
and downloadable integrations unchanged while their contract tests continue to
pass. Review this implementation against the build-58 record branch so unrelated
stacked mobile and landing changes do not enter the web PR diff.

## 2026-10-06: Deploy the web rebuild through existing self hosting

The user's hosting correction is authoritative: production remains the existing
Ubuntu VM, systemd `findez-web`, Caddy/nginx and self-hosted API/Supabase origins.
Do not route production work through Render or Vercel. Stage frontend changes in
an isolated release with actual production configuration, preserve the dirty VM
checkout and every unrelated deployed file, and switch only the web service's
working directory with a reversible drop-in. Preserve old immutable assets for
open tabs and verify original landing content and the public API contract.

## 2026-10-05: Make the Teams list monochrome after phone feedback

**Decision:** The user rejected build 57's orange Teams list as too orange.
Use black/white foreground for Create/Join/list icons and the selected Teams
segment; use a neutral bottom-navigation selection while this page is active.
Team Documents file icons are also neutral, with distinct file-type glyphs.
This is a scoped exception to the earlier brand-accent decision. Other main
screens retain the requested restrained orange roles; preserve photos, shapes,
routes, typography and all Team/file permissions and behavior.

## 2026-10-05: Use orange consistently and sparingly across mobile

**Decision:** Keep neutral black/white surfaces and text, with the supplied
Signal orange on primary actions and small destination/selection details across
Home, Capture, Ask, Find, Profile and Teams. Use an 8% tint for selected controls
and accessible orange foreground derivatives for small text in each theme.
Replace Team navigation's pastel category colors with this shared role,
including the Teams list, Create/Join icons and Team Documents file icons.
Use distinct file glyphs rather than a separate pastel for each file type.

**Restocking:** Active purchase counts use orange with explicit To buy/On order
labels and cart/delivery icons; zero counts stay neutral. This supersedes the
unshipped build-55 amber/blue purchase palette. Preserve semantic warning,
error and success colors where they describe actual outcomes, along with the
original logo assets, photos, avatar colors, typography and app behavior.

## 2026-10-05: Restock planning reflects purchases and confirmed physical stock

**Decision:** Replace disconnected Shopping List checkmarks with persisted To
buy and On order states. Ordering suppresses another purchase request without
changing stock. Record arrival requires a confirmed total on hand through the
existing inventory API; persist that absolute draft before saving so explicit
lost-response retries cannot add the same delivery twice. Stock alerts require
per-item opt-in, and removing a plan does not delete inventory. Preserve legacy
orders without inventing quantities. Planning remains account/device-local,
while inventory quantities sync; shared viewers cannot save stock.

**Presentation:** At the user's request, keep counts and one main action per
card on the planner. Put explanations in Info and secondary actions in the item
menu. Amber means To buy and blue means On order; zero counts are neutral.
Keep text labels, accessible actions, contrast and the shared Bold Text policy.
These colors apply to restock status, not the global brand theme. Pending stock
confirmation must remain visible until the save is confirmed.

Only decisions supported by current code or repository records belong here.

## 2026-10-05: Purchase progress and physical stock are separate

Replace the disconnected mobile Shopping List checks with explicit To buy and
On order states and a Record arrival action. Marking an order removes it from
actionable purchase counts, never inventing stock. Only arrival confirmation of
the actual total on hand updates inventory quantity through existing permission
checked routes. Persist an absolute count before the request so failed/lost
responses retain a safe explicit retry, and clear the purchase only after the
server confirms the item and count. The count is a snapshot confirmed by the
user, not an atomic increment or a reservation/partial-shipment system.

Keep planning account/device-local until a separate shared purchase system is
implemented, and disclose that scope. Migrate existing thresholds and ordered
checks, leaving unknown historical order quantities unknown. Do not clear real
inventory or add arbitrary stock to resolve existing alerts. Users can remove
irrelevant items or explicitly add a purchase. New capture follow-up chooses
individual items instead of bulk tracking a category at threshold 1. Shared
viewers may maintain their personal plan but cannot update stock. No new API,
database migration, billing or FIND change is required for this mobile lane.

## 2026-10-05: Shared mobile typography responds to iPhone Bold Text

The user approved the lighter Home hierarchy on build 52, then explicitly
requested it throughout the app. Keep San Francisco, existing sizes and layouts,
and intentional monospace code/status text. With the OS setting enabled, use
Medium (500) for supporting text and editable fields, and Semibold (600) for
headings, counts and emphasis. With it off, preserve normal weights while
capping old 700-900 emphasis at 600.

Use `AppTypography` at the app root and `AppText` for app-owned labels. Retain the
actual device preference in the inherited scope, exposed by
`AppTypography.boldTextOf`, while suppressing Flutter's blanket 700 override
below it. Adapt theme controls, fields/decorations, selectable and Markdown
answers, and nested date-picker themes consistently. Preserve OS-composed text
scaling, all other accessibility preferences, navigation and drafts; never
change the user's device setting. This supersedes the Home-only local policy.

## 2026-10-05: A registered Space destination is not a loaded inventory

Wait for Find's first or active inventory read before constructing the existing
Space item route. A failed read is a retryable error, not an empty inventory.
Deduplicate pending reads and route taps; ignore disposed/account-changed
continuations. Retain stable Space IDs, normal Find filters and complete Home
Space contents. This is a mobile loading correction, not a backend/schema fix,
new cache architecture or native lifecycle change.

## 2026-10-04: Physical-memory onboarding precedes authentication

On a fresh, signed-out installation, show the account-free introduction before
Auth. Complete or Skip persists only the confirmed `onboarding_completed` flag;
a failed save stays in the tour with a safe retry. Existing completed installs
and valid returning sessions keep their launch flow. Preserve queued Space/Team
invitations through onboarding and sign-in; never join automatically. Replaying
from Profile or Settings neither changes completion nor clears pending signup,
legacy Space drafts or invitation metadata.

Use four concise screens introducing physical memory, Capture/Review, Ask/Find
and personal/shared Spaces. The local examples change object, sample location,
question or sharing context without accounts, network calls, permissions or
inventory/Space creation. Retain old pending-first-Space handling for users who
already started the previous setup; the new tour creates no such draft. Both
onboarding entry-point classes now use the same introduction.

Use the original wordmark, monochrome code-native illustrations and Signal only
for the mark/primary action. Page transitions and finite sample animations honor
Reduce Motion, never auto-advance or loop. Scrollable pages and a pinned action
support OS-composed large text. Do not advertise proposed AR navigation, a full
memory graph or prediction as implemented. Build 50 remains simulator-only;
Apple submission and physical release checks remain held/deferred.

## 2026-10-04: Space icons are optional personal device preferences

Tap the leading Space icon to choose from a named, curated icon set or restore
Automatic. Keep the existing automatic defaults until an explicit Save icon.
The current Space/share APIs have no custom-icon field: this mobile-only feature
is account-scoped on this device, not an owner-wide change or cross-device sync.
Explain that scope in the picker. Store stable option names by account and Space
ID (legacy joined Spaces use a separate share-ID namespace), never by Space name
or font code point. Renaming does not lose the choice; the same Space ID in a
Team uses the same personal preference. Viewers may personalize without gaining
write permissions or changing another member's presentation.

Publish only confirmed local saves, preserve prior selection/drafts on failure,
and guard account changes, late reads/writes and disposal. Cancel does not save.
Use one native sheet handle, accessible named/selected choices and adaptive grid
columns for large text. Preserve the icon-only navbar and all inventory routes,
permissions, APIs/schema/backend/web/FIND. Build 49 is simulator-only; Apple
uploads/submission and physical release acceptance remain held/deferred.

## 2026-10-04: Mobile uses the supplied monochrome FindEZ brand

The user explicitly authorized mobile application of the provided brand guide
and original assets. This supersedes the earlier pixel-preservation constraint
for the Dark palette, not the device-local appearance/scaling behavior below.
Use exact light tokens and readable dark/status counterparts, never a global
filter on photos, identity colors or printed QR content. Signal is `#E8590C`;
it is not a warning, success or error color. Use Ink text on orange filled
actions for normal-text contrast. Neutralize retired blue/purple decoration and
brand gradients. Preserve the approved five-icon compact pill and all routes.

Keep the original outlined wordmark and chevron geometry; only reverse its Ink
to white on dark surfaces. Native icons flatten transparent corners onto Ink
before size generation rather than scaling or redrawing the mark. Custom sheets
own their grabber; native handles are explicit on simple pickers, never enabled
globally alongside a custom handle. Do not alter protected item-info gesture or
save semantics to solve the duplicate editor handle. Build 48 is simulator-only,
with physical acceptance and Apple release still held for later authorization.

## 2026-10-04: Mobile appearance is a device-local presentation preference

Keep the approved Dark/default-text experience until the user selects
Light/Dark/System or Small/Default/Large/Larger in Settings. Persist confirmed
preference writes locally; failed saves must retain the previous selection and
show a safe error. System mode follows live platform brightness. App text sizes
compose with the platform's scaler, including nonlinear accessibility scaling;
do not disable OS bold text or replace the user's accessibility settings.

Use adaptive presentation colors, not a global image filter. Photos, member
identity colors, camera imagery and printable black/white QR labels keep their
original appearance. Large text may expand cards and stack item-info values;
do not change their field semantics, routes, writes or protected dismissal.
The user explicitly holds Apple submission and chose simulator checks for now.
Build 47 is local-only; physical acceptance and any release require a later step.

## 2026-10-01: Invitation links require consent and an explicit install handoff

Opening a link previews a Space or Team after authentication; it never grants
membership until the recipient chooses Join. Forwarding a joined Space keeps
the existing owner's code and permission. Team invitation management remains
owner/mentor only. Codes are capabilities, not public inventory search keys.

The mobile inbox persists through restart and binds a presented invitation to
the signed-in account. The download page can save a versioned, 30-day invitation
pointer in private account metadata; signup stores it before email confirmation.
That pointer is untrusted and must be revalidated by the backend before joining.
No device fingerprinting, silent clipboard reads or pretend App Store deferred
links are used. Download-first users must reopen their link; account-first users
sign into the same account in the new app to get the prompt automatically.

Keep the existing Team-only AASA rules until a compatible Space-link handler is
released publicly. App Store build 17 cannot handle Space invitations: publishing
`/join/*` now would strand those users in the old app. TestFlight uses the web
landing and explicit custom-scheme/Safari banner fallback for Spaces. Publishing
an App Store update is a separate release decision, not part of a beta upload.
The user authorized preparing a manual-release App Store draft on 2026-10-01;
submission/publication and the subsequent AASA expansion remain separate gates.

The build-40 physical check exposed the old `app_links` 6.x callback mismatch
with the existing iOS scene lifecycle. Pin `app_links` to scene-compatible 7.0.0
for the current Flutter 3.41 toolchain; 7.1+ requires Flutter 3.44. Use the minimum
compatible Supabase Flutter adapter 2.12.1 (and its required lockfile updates),
not an unsupported dependency override or an unrelated latest-auth upgrade. Do not merge
the separate AppDelegate/Podfile lifecycle lane merely to fix link delivery.
Build 41 passed the user's cold Team prompt and real Safari Space fallback
checks. Build 42 retains that native fix and binds membership requests to the
account that pressed Join: neither Dio nor the web helper may substitute a later
account's token. Late responses must not navigate the switched account.

The October 1 production-dependency audit reports Next.js 16.3.4 in the range
of GHSA-vcvr-r3jv-pc5j (patched in 16.3.6). Source inspection finds no `next/og`
or `ImageResponse` usage, so the advisory's attacker-controlled SVG generation
condition is not present. Keep a separate minimal web security-patch lane; do
not call a dependency audit clean or mix a framework upgrade into native release
source without its own validation.

## 2026-08-22: Production is self hosted

**Decision:** Run the backend, web app, database, Auth, and Storage on the OpenStack
environment rather than Render, Vercel, or cloud Supabase.

**Reasoning:** Keep the product stack and data under project control and support the
private inference architecture.

**Implications:** Deployments and migrations are manual. Cloud Supabase is read-only.
Environment changes require service restarts, and Next.js public values require a
rebuild.

## 2026-08-30: Mobile leads item presentation

**Decision:** The iOS app is the source of truth for item field order and item
presentation. Web mirrors those semantics.

**Reasoning:** Mobile is the primary product client and the most developed inventory
workflow.

**Implications:** Do not redesign shared item concepts on web first. Preserve mobile
field meaning across platforms.

## 2026-08-30: Spaces are persistent records

**Decision:** Space operations use the Spaces API and `space_id`; deleting an owned
Space intentionally deletes its items.

**Reasoning:** Looping over item `location` strings caused split, orphaned, and stale
inventory.

**Implications:** Keep the legacy `location` value synchronized for compatibility.
Never reintroduce orphan-to-Unsorted deletion behavior.

## 2026-09-09: Public integrations use scoped API keys and RLS

**Decision:** External integrations use `/api/v1` with hashed, expiring, revocable
workspace or organization keys. They do not receive service-role access.

**Reasoning:** Team permissions, revocation, and least privilege must remain enforced
for assistant and automation clients.

**Implications:** MCP and Actions wrap the public API. They do not connect directly to
the database. Migration `034` and its PostgreSQL tests are part of the contract.

## 2026-09-19: FIND owns inventory photo understanding

**Decision:** Route single-item and multi-item photo analysis through the server-side
FIND pipeline.

**Reasoning:** Inventory capture needs segmentation, identification, OCR/barcode
evidence, and measurement rather than a general language model vision response.

**Implications:** Clients never receive the FIND key or call FIND directly. Current
jobs are temporary, so durable crops, geometry, review state, and training signals
require new persistence work.

## 2026-09-22: OpenAI is not a runtime dependency

**Decision:** Use FIND for photos and the FTCTools agent gateway for language tasks,
with no OpenAI SDK, key, model, or fallback in the application runtime.

**Reasoning:** The project uses its own inference pipeline and gateway while keeping
the existing authenticated application tool layer.

**Implications:** Keep FIND and the language gateway separate. Do not send inventory
images to the text-only tool path or silently restore an external fallback.

## Current coordination rule: one lane per pull request

**Decision:** A change should own one clear implementation lane and avoid concurrent
edits to the same area. Use a branch or worktree for isolation.

**Reasoning:** Several coding agents and local worktrees operate on this monorepo.

**Implications:** Register active work, inspect git state, keep changes scoped, and
write a handoff only when another agent must continue unfinished work.

## 2026-09-28: Recover the public App Store mobile baseline

**Decision:** Restore the complete mobile source from the live App Store release,
FindEZ AI `1.0.6 (17)`, and use that code for the next TestFlight build.

**Reasoning:** The current TestFlight line contains an unaccepted mobile rebuild.
The public release is the known product baseline the user asked to recover.

**Implications:** Commit `0bb4f01066ca8326e0bc807e8a790bf54bba935f` is the
mobile recovery source. The TestFlight artifact differs only in version/build
metadata. Keep later redesign work on its separate branch until it is explicitly
accepted.

## 2026-09-28: Keep item photo galleries backward compatible

**Decision:** Keep `items.image_url` as the primary item thumbnail and store
additional item photo references as `photo` records in `item_events`.

**Reasoning:** Existing mobile, web, barcode, import, integration, and sharing
paths already depend on the singular `image_url` field. The existing event table
was designed for item photos and supports a gallery without a production schema
migration.

**Implications:** New uploads become the primary thumbnail, deleting the primary
promotes the next photo, and scan-generated images remain compatible with older
clients. Photo access must use the owning user's item scope, including Team Space
and legacy Shared Space authorization.

## 2026-09-30: Uncertainty is Review state

**Decision:** Persist uncertain photo results in `capture_reviews`; create an
inventory item only after explicit user confirmation.

**Reasoning:** A guessed identity should not silently become a remembered fact.
Review must survive app restarts and work across mobile and web.

**Implications:** Clients read their own queue. The authenticated backend owns
mutations. Resolution is transactional and idempotent. Save flows require a
durable review identity for uncertain results.

## 2026-09-30: Evidence stays useful and implementation-neutral

**Decision:** Show identity, detection, text, barcode, measurement, assumptions,
warnings, and review reasons. Filter pipeline free text and infrastructure names
at the backend boundary.

**Reasoning:** Users need the evidence to correct an item without exposure to
changing implementation details.

**Implications:** Clients render only the public `scan_evidence` contract.

## 2026-09-30: Image-less inventory rows are text-only

**Decision:** Render a thumbnail only when `image_url` exists. Keep the existing
item photo gallery for adding and deleting photos on items from every source.

**Reasoning:** Empty thumbnail squares waste list space and look broken.

**Implications:** Photo captures retain their crop or source image. Barcode,
spreadsheet, and manual items can receive photos later from item detail.

## 2026-09-30: Home is a concise overview, not a second navigation menu

**Decision:** Match the user's supplied matte-dark Home reference: "My home",
one borderless Ask field, two real-item question suggestions, four "Needs a
decision" cards, retained-photo captures, and grouped persistent Spaces. Use
the previous floating rounded-pill four-tab icon Home / Capture / Ask / Find
navigation (30pt corners, inset 18pt, 70pt bar), per the user's
follow-up request; no separate Home app bar,
header gradient/divider, oversized greeting, or duplicate action tiles.

**Reasoning:** Duplicated actions and an oversized greeting obscured the user's
inventory. The bottom navigation must reserve layout space rather than overlay
content.

**Implications:** "Where things live" uses actual Space records, including empty
ones, and opens by exact ID rather than ambiguous names or legacy locations.
Cards use real pending Review, positive low stock, zero stock, and owned distinct
checkout counts; unknown reads show a dash, not a false zero. Use "out of stock"
instead of inventing physical missingness. Older photos use "Recent captures"
rather than claiming "Captured today". Documents, notifications, and profile
remain reachable through Find's More menu; bottom navigation reserves layout
space and does not overlay the list. Embedded Ask, Capture and Find must not add
the old overlay-clearance padding on top of that reserved space. The user-requested navigation restoration
supersedes the reference's text-only five-tab bar without changing Home content.

## 2026-09-30: Ask presents checked records, not internal reasoning

**Decision:** Match the supplied Ask reference with a plain question card,
collapsed "What it read", readable response, and one grouped set of actual
quantity rows. Keep the restored four-tab pill and Home unchanged.

**Reasoning:** Evidence should explain which accessible records informed an
answer without exposing provider names, private reasoning, or tool internals.
Project readiness cannot be based on invented requirements or stock.

**Implications:** The additive public `answer_context` contract contains only
bounded source labels/details and item quantities. Named project readiness uses
the same authorization and reservation-aware calculation as project kits;
ambiguous or unknown projects request clarification. Status badges are derived
from available versus required quantities, and duplicate requirements cannot
reuse the same units. Migration `037` saves this snapshot on assistant messages
under existing conversation ownership/RLS, so later history does not imply a
fresh stock check. Older answers without a snapshot have no fabricated trace.
General streaming, voice input, and existing inventory actions remain intact.
Conversation setup and snapshot write failures must surface a safe error;
missing/foreign conversation IDs are rejected instead of silently opening a new
thread. Optional memory retrieval remains best-effort and is not claimed as a
successful history write.

## 2026-10-01: Ask photos identify and compare, not silently add inventory

**Decision:** Ask supports one camera/library image per question, with a removable
and replaceable preview. Reuse FIND's existing extraction and verified catalog
enrichment, then compare only access-scoped inventory. Barcode or brand/part
identifiers can support a product match; names alone are possible matches, not
proof of ownership. Uncertain objects go to Home Review with their retained
source/crop photos. Photo questions never automatically create inventory items.
Read-only explanations have no mutation tools. Public photo snapshots use the
existing assistant `answer_context`; history URLs are reconstructed from an
owned generated storage path, and mobile validates the origin and owner before
loading them. Uploads are validated/downscaled and stripped of metadata, and
consume the existing photo/chat quotas. Text-chat speed and FIND behavior are
unchanged: the user explicitly withdrew the speed request.

## 2026-10-01: Profile is the fifth pill destination and utility hub

**Decision:** The user's explicit follow-up adds a circular Profile destination
after Home / Capture / Ask / Find in the existing inset rounded icon pill. This
supersedes the earlier four-tab decision without changing the approved Home or
Ask designs. Keep existing PageView indices and tutorial targets intact; Profile
is appended at page 4.

**Implications:** Move the old Find More destinations and duplicate notification
header icons into Profile. Group profile editing separately from settings;
retain existing scanning, subscription, support, legal, sign-out and confirmed
account-deletion behavior. Documents/notes, notifications, lent items and app tour
remain explicit existing destinations, not invented settings. The hub uses real
account data, safe read errors and stale-response/account guards. This is a
mobile-only navigation change, not a billing or backend redesign.

## 2026-10-01: Shared profile identity and scoped Documents polish

**Decision:** Use one shell-owned, memory-only, account-scoped profile snapshot
for the profile editor, utility hub and navigation avatar. Confirm writes before
updating it; invalidate stale reads and image cache on photo replacement/removal.
Profile editing is a labeled, scrollable form with one Save changes action,
validation, preserved drafts on failure and explicit discard. Keep the existing
account API and profile photo bucket/5 MB contract; multipart uploads must declare
their actual supported image MIME type.

**Scope:** Documents and its note/link/rename subflows adopt the existing matte
grouped design, retaining all authorized actions. Reject foreign document/photo
URLs, guard late responses and account changes, and do not log private upload
payloads. Capture document-link preference keys before asynchronous work. The
supplied Settings images are style guidance, not implemented training, retention,
offline, export or text-size controls. Home, Ask speed, Capture, web, backend and
native lifecycle work remain unchanged.

## 2026-10-01: Mobile pill uses icons without visible tab labels

**Decision:** Hide every bottom-navigation label, including the selected tab,
at the user's request. Retain the existing five icons and their order, selected
indicator, inset pill, saved profile avatar, routing and tutorial targets.

**Accessibility:** Keep the destination names in semantics and long-press
tooltips. Icons stay centered and the full destination remains a touch target;
removing painted labels must not remove screen-reader names or selected state.
This changes mobile navigation only, not branding or screen content.

**Screenshot correction:** The user rejected build 43's label-era proportions.
Use a 56pt visible bar and a small circular selected highlight rather than the
wide badge. Keep SafeArea outside the decorated pill so the inset does not grow
the pill; a parent that already consumes it must not add it a second time. This
supersedes the earlier 70pt labeled-bar height, retaining 44pt-or-larger targets.

## 2026-10-02: Swipe dismissal belongs to item information in every Space

**Decision:** Give the existing item-info panel coordinated downward dismissal
and content scrolling through the same controller, across personal, shared/joined
and Team Spaces. Keep the separate Edit item form unchanged. Retain the existing
visual handle and Close fallback, with an accessible dismissal action.

**Safety:** The modal's independent drag pop is disabled so it cannot bypass save
checks. Pulls from the top dismiss; a short pull restores the panel. Notes require
Save/Discard/Keep editing consent, pending photo/note saves keep the panel open,
and debounced purchase-source and low-stock changes are flushed before closing.
Failed writes preserve drafts and show safe errors. Read-only dismissal never
writes, and dispose never starts a new write under a potentially changed account.

**Animation:** Accepted dismissal stays latched until route disposal. A late
scroll-end notification must not restore height during the exit animation;
only canceled or blocked dismissal restores the sheet. Build 45's unlatching
caused a reproduced upward jump and must not be reintroduced.

## 2026-10-04: Space mutations invalidate the owner's inventory snapshot

**Decision:** Rename and cascade deletion clear the same per-user inventory cache
used by search and shared reads. Invalidate on failure too, because a preceding
database write may already have succeeded; propagate the error rather than
reporting success. Do not evict unrelated users or solve stale backend state by
changing mobile field grouping. Existing ownership predicates, API contracts and
schema remain unchanged. This cache fix does not make the two rename writes
transactional.

## 2026-10-04: Preserve the existing FIND connection

**Decision:** The user explicitly withdrew the proposed FIND transport change
after the connection review. Leave the existing server-to-FIND HTTP URL,
allowance, credentials and proxy configuration unchanged. No transport change
was deployed; do not keep pursuing proxy access or silently switch protocols
while preparing build 46 for submission.

**Risk:** This preserves functionality, not end-to-end encryption. Keep the
unencrypted server-to-FIND hop documented. A future TLS/private-route migration
requires new authorization and its own verification. Other release checks and
screenshots remain outstanding.

## 2026-10-04: Free pilot is advertised through November 1, 2026

**Decision:** November 1 is the final free-pilot day requested by the user;
following-day plan copy says November 2. Keep backend `/me/limits`, web pricing
copy and the mobile fallback consistent. API notice remains authoritative on
refresh; offline clients retain their cached notice until a successful refresh.

**Scope:** This is a date/copy correction, not activation of billing or automatic
expiry. Preserve the existing manual `PILOT_MODE` gate, optional informational
`PILOT_ENDS_AT`, public visibility flag, Stripe guards and plan limits. No exact
cutoff timezone or automatic switching was specified. Billing activation needs
a separate authorized release/check; users are not charged automatically.
The mobile fallback is source for the next approved binary, not a new Apple
upload. Apple upload/submission remains explicitly held.

### October 5, 2026: fresh screenshots before Apple review

The user withdrew immediate App Store submission and requested a newly built
simulator to capture current screens before recreating the supplied artwork.
Keep the manual draft on valid build 58 with its saved description, release
notes and review instructions. No em dashes are permitted in entered form text.
No supplied screenshots were uploaded or replaced. Submit only after this
screenshot task is resumed by the user; do not treat the earlier request to use
the ZIPs unchanged as the final instruction.
# October 18: confirmed capture returns to its Space's items

Distinguish a partial inventory refresh from complete Capture success. Only the
complete receipt callback navigates to the saved Space's item list, using the same
inventory API context. Keep failed drafts visible. Crop/original photo ordering is
owned by the API gallery; keep the existing swipe viewer in both themes. Do not
cover the returned list with a QR offer. Preserve customer Dashboard content.

## October 22 — Compact chat attachment navigation

Use the supplied Lovable screenshots for the compact anchored menu proportions:
small light plus, searchable four-choice root, nested Back, and separate native
photo/file menu. Retain accessible tap targets and native system pickers. Ordinary
photos wait for Send and use direct GLM chat; only Auto Extract starts extraction.
## October 26 — Mobile plan presentation

Use one mobile catalog for the post-signup popup and Settings → Plans, matching
web pricing and ten Team members. The popup is optional and dismisses locally
even offline, with best-effort account-scoped metadata sync. Keep early access
free and paid plans informational until billing is separately enabled. Do not
infer entitlements from UI dismissal or signup timestamps. Public submission
remains paused independently of authorized beta delivery.


## October 28 — SF Pro throughout mobile

Use Flutter's native iOS CupertinoSystemText family for all app-owned mobile text, including framework controls and explicit page overrides. Preserve existing font sizes, weights and accessibility policy. Resolve SF Pro from iOS; do not ship Apple font files or bundle Inter. Web typography is outside this request.


## October 28 — monochrome UI and fast tab selection

Black, white and neutral gray are the mobile interface palette. Retired accent compatibility names resolve to neutral roles; account photos and supplied media are not filtered. Contextual Ask uses bounded gray glass. Tab feedback precedes a restrained 360ms page settle (minimum 94% opacity), replacing whole-screen crossfades. Keep page state and Reduce Motion support. No feature additions or backend/web changes.


## October 28 — readable Default and extraction glass

Increase only the app Default size from .90 to .96 through the existing root text scaler; preserve Small/Large/Larger choices and compose with system accessibility. Keep extraction within its existing chat lifecycle. Presentation may pin existing save controls on roomy layouts, but must fall back to scrolling when the keyboard, accessibility text or an error needs the room. Use actual pipeline status, never simulated progress.


## November 9: sign-in Founders Access welcome

The user requests a welcome immediately after explicit sign-in. Fetch verified
account access independently of server campaign frequency, retain the OS
notification permission ordering, and present once per authenticated host. Do not
wait for inventory/profile loads. Automatic access sheets dismiss only by gesture,
backdrop or accessibility escape. Manual plan views retain their controls. Never
claim Founders Access for unverified, non-pilot or changed accounts.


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

