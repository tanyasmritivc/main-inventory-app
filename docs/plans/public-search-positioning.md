# Public website positioning

## December 7, 2026

Use **FindEZ AI** for public page titles. The visible homepage headline is **The Intelligence behind your physical resources.** Public marketing titles and descriptions use **The AI that knows your stock.** alongside the page topic. Each social preview should identify its destination. The footer reads **Know what you have. Find what you need.**

Lead with shops and stockrooms, product brands and online stores, then workshops and machine shops. Engineering and robotics have dedicated destinations. Makerspace and engineering lab pages remain available for people searching for those workflows.

Describe stock by quantity and location. For brands, describe finished goods, materials and packaging as separate inventory records. Shopify integration is coming soon. Publish customer stories only after the customer is live and consents. Use clearly identified sample records for illustrations.

The public Research page describes FIND as experimental. On December 7 the production photo extraction provider was GLM. Recheck the deployed provider before changing that claim.

## Historical search and App Store notes

### October 18, 2026

The supplied Google AI Overview calls FindEZ a workshop inventory assistant and
cites Apple. Direct App Store Connect and Apple's public US lookup now report
version 1.0.7, released October 12, with the memory-focused description. The
Google source snapshot still shows 1.0.6 and its older workshop copy. A TestFlight
upload does not update Google's cached sources or publish an App Store version.

The editable 1.0.8 draft also retained a conflicting name, "FindEZ: AI Inventory",
and an item-recognition subtitle. Its name is now saved as "FindEZ AI", subtitle
"AI memory for your things", with the description below. Live 1.0.7 promotional
text is refreshed; its approved description and all historical versions remain.
No version was submitted or released, and no build selection changed.

## Published sources

- Title: FindEZ AI | AI memory for the physical world
- Description: Turn the physical world into memory. Scan photos and barcodes,
  save items in Spaces, and ask FindEZ AI what you have and where it is.
- Root, homepage, Open Graph and Twitter use the same positioning.
- Homepage JSON-LD describes only public WebSite, SoftwareApplication and
  publisher identities, with implemented features. It includes no customer data,
  fabricated ratings, prices, SearchAction or promised Google placement.
- Keep the current independently changed landing renderer, local fonts, theme,
  authentication and Dashboard. The mobile download page gets matching copy.
- The sitemap advertises the homepage's actual October 18 update and omits unknown
  modification dates on other routes. It never invents a new date on every crawl.

Implementation: frontend/src/lib/public-positioning.ts, app/layout.tsx,
app/page.tsx, app/sitemap.ts and app/mobile-app/page.tsx. No backend, schema,
native code or product permission changes.

## App Store draft description

FindEZ AI gives the physical world a memory. Capture the things you own or manage,
remember where they belong, and ask about them in your own words.

At home, at work, or with a team, FindEZ keeps your items, locations, photos and
context together so you can find what you need.

SCAN AND REMEMBER

- Take or upload a photo to identify multiple items, or scan a barcode.
- Review suggested details and uncertain identifications before saving.
- Keep the item crop and original scan photo together for new captures.
- Import a spreadsheet to bring existing records into FindEZ.

FIND THINGS IN SPACES

- Organize items by the real places they belong, such as a drawer, garage,
  office or lab.
- Keep quantities, notes and photos with each saved item.
- Search what you have and check where it was recorded.

ASK FINDEZ AI

- Ask questions about your saved items, quantities, locations and context.
- Attach a photo to give a question more context.
- Review and confirm proposed item additions or deletions before they happen.
- Follow responses as they appear in a focused conversation.

USE IT YOURSELF OR WITH YOUR TEAM

- Keep personal belongings together or choose an organization to work in.
- Collaborate within workspaces and inventories with clear roles and permissions.
- Share access through invitations and work together on tasks and files.
- Use your saved profile photo across People and shared work.

Your saved records are the source for questions about what you own. Photo
identifications and AI answers can be uncertain; check important details before
acting. Built by AI Robots Inc.

Live promotional text: FindEZ AI gives the physical world a memory. Scan your
things, save where they belong, and ask what you have and where to find it.

## Verification and delivery

365 branch web tests across 48 suites, TypeScript, scoped ESLint and the actual
preserved production-configured webpack build pass. Isolated browser/Googlebot
HTML checks verify exact title, description, canonical, social previews and valid
public JSON-LD. Sitemap dates/route allowlist, robots.txt, mobile download copy,
sign-in/legal routes and protected Scan/Items/Ask routes pass. The release
preserves 261 unrelated runtime/public files, including the actual landing
renderer. No customer QA writes or signed-in content is used.

Server receipts: /home/ubuntu/findez-search-positioning-20261018. App Store
before/prepared/confirmed metadata is retained privately under
Documents/FindEZ/AppStore/search-positioning-20261018. Source `303bd45` is published
in PR125; all five CI gates pass (39174991125). Final candidate-current preserves
the simultaneous invitation association and account-deletion changes and passes
both-host public/auth checks. No native rebuild is needed for this metadata-only
web/static-file and external listing change; acknowledged TestFlight91 remains.

The user explicitly approved the signed-in Google account for site ownership and
completed Google reauthentication. The HTML proof file is retained in public/.
Google confirmed Ownership auto verified. Sitemap submission shows Success and 4
pages. Homepage URL Inspection showed already indexed, then confirmed Indexing
requested and placement in the priority crawl queue. These are submission
receipts, not evidence that search snippets or AI Overview wording have refreshed.
Google timing and generated wording remain external; do not resubmit repeatedly.
The editable App Store description targets the matching future release; public
review, binary selection and physical release gates still require separate work.

Google guidance: https://developers.google.com/search/docs/appearance/ai-features
and https://developers.google.com/search/docs/crawling-indexing/ask-google-to-recrawl.
Apple guidance: https://developer.apple.com/app-store/product-page/.
