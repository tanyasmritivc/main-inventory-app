# The app adapts to the user

FindEZ should feel like it already knows the business it is working for. One `UserContext` drives this everywhere. Adaptation only changes wording, order, examples and visuals. It never changes or deletes data.

## Inputs

| Signal | Source |
|---|---|
| organizing | "What are you organizing?" (Home, Workshop or garage, Robotics team, Lab or classroom, Business) |
| keepTrack | "What do you keep track of most?" (new question) |
| who | "Who will use FindEZ?" |
| trackedIn | "Where is it tracked today?" (new question) |
| helpWith | "What should FindEZ help with most?" (multi) |
| heard | "How did you hear about FindEZ?" (only for analytics, never shown back) |
| org | current organization: name, kind (Personal or Organization), the user's role, member count |
| inventory | item count, unit count, categories with counts, space names, running low, checked out, on order, items added in the last 7 days, last import source and file type |
| time | local time of day, time zone, quiet hours |

Profile kind = `keepTrack` if answered, else derived from `organizing`, else `mixed`. For an organization the user joined (not created), use the inventory signals instead of the onboarding answers.

## Kits (what the 3D bin shows and which nouns and examples to use)

| Kit | When | Bin loop | Nouns in copy | "Just tell me" example | Example questions |
|---|---|---|---|---|---|
| products | Products I sell, or trackedIn = Shopify | `bin_products` | products, stock | "We got 120 Oud 50ml bottles" | "What's running low before Friday?", "How many gift boxes are left?" |
| warehouse | Warehouse or stockroom | `bin_warehouse` | stock, cartons | "Received 40 cartons of 12oz mugs" | "Where are the 12oz mugs?", "What came in this week?" |
| tools | Parts, tools and equipment, or Workshop or garage | `bin_tools` | tools, parts | "Sam took the 3/8 socket set" | "Who has the torque wrench?", "What's due back?" |
| engineering | Engineering hardware | `bin_engineering` | parts | "Add 50 0603 10k resistors to Electronics" | "Can we build 10 more boards?", "Where are the 608 bearings?" |
| robotics | Robotics team | `bin_robotics` | parts | "We got 200 M3 screws" | "Where are the M3 screws?", "Can we build drivetrain v4?" |
| lab | Lab or classroom | `bin_lab` | kits, supplies | "Add 30 test tubes to Cabinet B" | "Which kits are checked out?", "What do we need for Friday's lab?" |
| home | Home and personal, or organizing = Home | `bin_home` | things | "Put the spare batteries in the hall drawer" | "Where are the spare batteries?", "Do I already have HDMI cables?" |
| mixed | nothing known | `bin_mixed` | items | "We got 200 M3 screws" | "Where is it?", "What's running low?" |

Per space: a space without photos shows the kit of the category that has the most units in it: Fasteners → `bin_fasteners`, Motion → `bin_motion`, Electronics → `bin_electronics`, Tools → `bin_tools`; otherwise the profile kit.

Once the user has at least 5 items, replace kit examples with examples built from their own items and spaces (for example "Where are the {top item}?", "Add 20 {item} to {space}"). Never invent items the user does not have once real items exist.

## Welcome conversation (first visit to an empty org)

- **Greeting:** "Hey {first name}, I'm FindEZ." then one line about what it keeps track of for this org, using the kit nouns ("I'll keep track of your products in {org}, so you can just ask.").
- **Option card order:**

  | trackedIn | First card | Then | Notes |
  |---|---|---|---|
  | A spreadsheet | Import a sheet | Snap a shelf, Just tell me | |
  | Shopify | "Import from Shopify" | Snap, Tell | Subtitle "Export products as CSV, send it here" |
  | Another app | "Import from your old app" | Snap, Tell | Subtitle "Export a CSV and send it here" |
  | Nowhere yet or unknown | Snap a shelf | Just tell me, Import | |

- **"Just tell me" card:** fills the composer with the kit example.
- **Sample stuff offer:** shows sample items in the matching kit, for example sample products for a product brand, never robot parts for a shop.

## Home (already done, do not change)

Home is finished. Do not change it to add these rules. The notes below only describe what Home already does or could do later; if Home does not do something here today, list it in the notes as a later idea instead of building it.


- **Suggestions:** show at most two not-yet-done suggestions. Order:
  1. the import suggestion first if trackedIn is a spreadsheet, Shopify or another app; otherwise Snap a shelf;
  2. once items exist, suggestions follow helpWith:
     - Knowing what's running low → "Set low-stock alerts", which opens the Space's Needs attention, low quantity;
     - Shared or borrowed items and who ≠ Just me → "Track who has what" (opens the Check-Out Tracker);
     - Avoiding duplicate buys → "Ask before you buy" (opens chat prefilled "Do we already have …").
  3. A suggestion disappears once done.
- **Tiles:** the inventory tile shows the profile kit bin. Hide "Needs you" until there is inventory.

## FindEZ messages and notifications

- **Morning heads-up:** sent only when there is something worth saying, in this order of priority:
  1. running low (always if helpWith includes running low, otherwise only when an alert threshold is set);
  2. check-outs due within 2 days (only for teams);
  3. review captures waiting.
- **Limits:** one heads-up per day at most. Respect quiet hours and pause.
- **Default notification preferences for new users:**
  - Just me: inventory alerts on, daily update off, weekly insights on;
  - teams: also check-out reminders on.
- **Not for viewers:** viewers never get messages about things they cannot change.

## Sharing and people prompts

Show "Invite your team" prompts only when who ≠ Just me, or the org has more than one member. Never nag a solo user to share.

## Composer and empty states

- **Composer:** the placeholder stays "Say something…". The "Try saying" chips and the first-camera hint use the kit examples.
- **Empty states:** use the kit nouns ("No products here yet", "No parts here yet").

## Rules

- **No data changes:** never change stored data to adapt.
- **Fallbacks:** if a signal is missing, fall back to the next one, then to `mixed` and neutral wording.
- **Unit tests:** write unit tests for the kit resolution table, the card order table and the suggestion rules.
