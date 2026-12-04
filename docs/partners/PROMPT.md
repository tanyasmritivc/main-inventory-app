# Codex: add the Partners section to the home page and a new /partners page on findez.ai (web only)

Unzip this folder into the repo at `docs/partners/`, then paste everything below the line into Codex from the repo root.

---

**ADD BOTH DIRECTLY TO THE LIVE SELF-HOSTED SITE AND DEPLOY THEM. NO VERCEL, NO RENDER, NO PREVIEW OR STAGING COPY.**

- The only deploy target is the self-hosted production server for findez.ai. If the repo's deploy scripts point at Vercel, don't use them: find the self-hosted deploy path. If you can't find it, stop and tell me.
- WEB (NEXT.JS) ONLY. Never change the backend (FastAPI or any Python), Supabase (tables, RLS, SQL, auth), the mobile app, or env and config files.
- Never create, print, log, commit or ask for passwords, tokens, keys or secrets. If deploy access or anything else is missing, stop and tell me exactly what.
- No new packages. Plain React, CSS, SVG and `<canvas>`. No animation or smooth-scroll libraries.
- No em or en dashes in any copy. No CSS `filter: blur` or `backdrop-filter`.
- Use the copy in the prototypes exactly. Don't add or remove lines.
- Edit the real home page in place for part 1. Don't make a copy, a duplicate route, a feature flag or a local test version.

## What's in this folder

- `prototype/`: the finished section and page with images embedded. Open them in a browser to see the motion.
- `source/`: the same two files with images as `/landing/partners/...` paths. **Port from these**: CSS, markup and every script.
- `assets/`: `ares.svg`, `atlas-cnb.svg`, `superpowered-jalapenos.png`. Put them in `public/landing/partners/` exactly as they are.
- `screens/landing-section/` and `screens/partners-page/`: the targets, desktop (1440 wide) and mobile (390 wide), top to bottom.

Both files already use the live site's tokens (`--w`, `--g1`, `--g2`, `--ln`, `--ln2`, `--amb`, `--e`), classes (`.x-in`, `.x-p`) and fonts (Inter, Inter Tight, Geist Mono). Use the site's existing setup for these; ignore the preview's Google Fonts link. The grey "examples section sits above" block at the top of the landing prototype and the stand-in nav and footer on the partners prototype are only context: use the site's real ones.

## Part 1: the home page section (`source/landing-partners-section.html`)

Add the `<section class="pt" id="partners">` block **between the examples section ("Built for people who manage a lot of physical things") and the Founders Access card**. Don't change any other section.

Top to bottom:

1. **Heading.** "OUR PARTNERS" label (its line draws in), headline "Partnering with robotics teams around the world." with "Teams and platforms that run on FindEZ AI." in grey, revealed word by word. On the right: the short paragraph, "See all partners →" (to `/partners`) and "Become a partner" (to `/book-demo`).
2. **Floating partners** (`#sky`). FindEZ mark in the middle with two dashed rings. Superpowered Jalapeños, Atlas CNB and ARES float around it, plus "Your team next" and "Your platform" slots (the second is hidden on phones). Port the canvas script exactly: as the area scrolls in, each line draws from its tile to the centre, then carries flowing dots; the four petals of the mark start apart, close, then breathe once everything is connected. Positions come from `data-p` (desktop) and `data-m` (phone). No border around this area.
3. **Superpowered Jalapeños story** (`#story`). Headline, the hardware lead quote with its attribution, and three clickable steps. The demo window loops through: the spreadsheet, the import (counter to 300 items), and "Where are my M4 screws?" typed out with the answer and its three tips. It starts when 40% visible and pauses off screen. Keep the "Example data" tag.
4. **ARES feature** (`#feat`). ARES × FindEZ logos, "Featured collaboration", the headline, paragraph and "Visit ARES" link (`https://aresftc.uvt.ro`, new tab). On the right, the small ARES inventory window where a soft highlight walks down the rows every 2.2s, with "Inventory powered by FindEZ AI" at the bottom. Keep the "Example data" tag.

## Part 2: the new `/partners` page (`source/partners-page.html`)

Create the route `/partners` with the site's real header and footer. Top to bottom:

1. **Hero.** "OUR PARTNERS", "Teams and companies that run on FindEZ AI." revealed word by word, the subline, "Become a partner" and "Read their stories" (both scroll on the page). Behind the headline, a large faint FindEZ mark whose four petals drift apart as you scroll down. Below, the partner wall: five tiles that pop in one by one, bob gently, and lean toward the cursor on desktop. Each partner tile links to its story; the two open tiles link to the form.
2. **Stories** (`#stories`). Heading revealed word by word, and filter tabs (All, Robotics teams, Platforms, Companies) with a sliding white pill. Cards fade out and back in when the filter changes. The Companies tab shows the empty state ("No companies listed yet.") with a button to the form. Each card has a soft light that follows the cursor, and its small window moves slightly slower than the page (parallax).
   - Superpowered Jalapeños: the quote, and a chat that plays each time it comes into view (question, typing dots, answer, then the three tips one by one).
   - ARES: the inventory window with the walking highlight, and "Visit ARES".
   - Atlas CNB: the servo hub example.
3. **Ways to partner.** Three dashed cards (Use FindEZ, Build it in, Roll it out) whose icons draw themselves in.
4. **Become a partner form** (`#join`), on a rippling dot field like the Founders Access card. Fields: name, email, team or company, type, and what they keep track of today. Check name and email in the browser as the prototype does.
   - **Submitting:** don't add a backend endpoint. If the web app already has a form that sends to the team (the Book a Demo form, for example), send this form the same way and show the success message. If there isn't one, stop and tell me what's available before building anything.
   - Remove the "Prototype: this form doesn't send anything yet." line once it really sends.
5. A thin white progress line at the very top of the page fills as you scroll.

**Momentum scrolling, `/partners` only, desktop only** (`pointer: fine`): port the "smooth, momentum scrolling" block exactly. Intercept the wheel, arrow keys, Page Up and Down, Space, Home, End and in-page links, and ease `window.scrollTo` toward the target at **0.075 per frame**, so the page keeps gliding for about a second after the wheel stops. Don't intercept pinch zoom, horizontal scrolling, or scrolling inside the textarea and select. Phones keep native scrolling. Don't change how the home page scrolls.

## Both

- Put each animated piece in its own client component (`"use client"`, `useEffect`). Keep the text server-rendered in the markup for SEO.
- One `requestAnimationFrame` loop per animated piece, paused when off screen. Clean up every timer, observer, listener and rAF on unmount.
- **Reduced motion:** no momentum scrolling, no bobbing, magnet, parallax or ripples; every reveal, chat and demo shows its finished state.
- Add "Partners" to the header nav and to the footer Company column, linking to `/partners`.
- The quote is from the team's hardware lead. Keep its wording and attribution exactly.
- All parts, counts and bins in the small windows are example data. Keep the "Example data" tags.

## Check after deploying

Open the live findez.ai at 1440 wide and at 390 wide and compare the home page section and `/partners` with `screens/`. Check that:

- the lines in the floating partners draw on scroll, then carry dots;
- the story demo loops and its steps are clickable;
- the filters work, including the empty Companies state;
- on desktop, `/partners` keeps gliding after the wheel stops; on a phone it scrolls normally;
- "See all partners", "Become a partner", "Visit ARES" and the form go to the right places.

## Report back

- How you deployed, and confirmation that nothing went to Vercel or Render.
- The files you changed and added.
- How the partner form submits, or what was missing.
- The live URLs, with one desktop and one phone screenshot of the home page section and of `/partners`.
- Anything you couldn't match exactly, and why.
