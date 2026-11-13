# Codex prompt: add the hero animation to the live CAD Intelligence page (web only)

Unzip this folder into the repo at `docs/cad-hero-art/`. Then paste everything below the line into Codex from the repo root.

---

**ADD THIS TO THE LIVE CAD INTELLIGENCE PAGE AND DEPLOY IT DIRECTLY TO THE SELF-HOSTED SITE. DO NOT MAKE A VERCEL COPY.**

- No Vercel deployment or preview, no Render, no local copy, no staging copy.
- The only deploy target is the self-hosted production server for findez.ai.
- If the repo's deploy scripts point at Vercel, don't use them: find the self-hosted deploy path. If you can't find it, stop and tell me.

WEB (NEXT.JS) ONLY. Change **only the hero** of the public CAD Intelligence page (`/cad-intelligence`). The right side of the hero is empty right now. Fill it with the animation in `docs/cad-hero-art/`.

## What to build

- **Layout:** the hero becomes two columns on desktop. The current text, buttons and small print stay on the left, unchanged. The animation sits on the right in a square box (up to 580px wide). Below 980px it stacks under the buttons, centred, up to 460px wide.
- **The animation** is one `<canvas>`. Port `source/hero-art.js` exactly into a client component (`"use client"`, `useEffect`). It runs a 10-second loop:
  - a wireframe FTC drivetrain draws itself and turns slowly;
  - four labels appear with dotted leader lines to their parts: 96mm mecanum wheel, 5mm hex shaft, U-channel 288mm, and Servo 25T spline;
  - status chips land: Short 2 and Missing in amber `#E3B45C`, Covered as a white chip, Needs review in grey. The matching parts turn amber;
  - a summary line and split bar appear: "4 COVERED · 2 SHORT · 1 MISSING · 1 NEEDS REVIEW";
  - it fades out and starts again.
- **CSS:** `source/hero-art.css`. The wrapper class is `.hart`. Don't rename it to `.hv`, which clashes with an existing class on this page.
- **Background mark:** the faint FindEZ mark behind the page drops to 40% opacity while the hero is on screen, so it doesn't compete with the animation. If that changes any other page, leave the mark as it is and tell me.
- **The hero text:** if the live hero already looks like `screens/desktop-4-summary.png` (headline, then a smaller grey sentence), leave the text alone. Don't rewrite or restyle the copy.

## Behaviour

- **Pause when off screen** with an IntersectionObserver, and cancel the animation frame.
- **Clean up** every observer and animation frame on unmount.
- **Sharpness:** cap device pixel ratio at 2, and resize the canvas with a ResizeObserver.
- **Reduced motion:** show the finished state (all four labels, statuses and the summary) as a still picture.
- **Accessibility:** the canvas is decorative (`aria-hidden="true"`). The page's real text stays in the markup.
- **Sample data:** all four parts and statuses are sample data. Nothing calls an API.

## Rules

- **Change only the hero** of `/cad-intelligence`. Don't touch other sections, other pages, `/cad`, `/docs/cad`, the add-in files, the backend, Supabase, auth, env or config files, or the mobile app.
- **No new packages.** Plain React, CSS and `<canvas>`. No animation libraries.
- **No CSS `filter: blur` or `backdrop-filter`.**
- **No em or en dashes** in anything you write, including commit messages.
- **Credentials:** never create, print, log, commit or ask for passwords, keys or tokens. If deploy access is missing, stop and tell me what's missing.
- **Edit the real page in place.** No copy, no "v2" route, no feature flag, no local preview build. Only run what the deploy needs (install, lint, build). If the build fails, fix it. Never deploy a broken build.

## What's in this folder

- `prototype/findez-cad-intelligence.html`: the full page with the new hero, fonts embedded. Open it to see the motion.
- `source/cad-readable.html`: the same page without embedded fonts.
- `source/hero-art.js` and `source/hero-art.css`: just the new parts, ready to port.
- `screens/`: the targets. `desktop-1` to `desktop-4` show the loop at four moments. `mobile-1` and `mobile-2` show the phone layout.

## After deploying

1. Open the live `/cad-intelligence` at 1440×900 and at 390 wide, and compare with `screens/`.
2. Check that the loop runs, pauses when you scroll away and resumes when you come back.
3. In Safari, leave the page open for a minute. Memory should stay flat.

## Report back

- How you deployed, and confirmation that nothing went to Vercel or Render.
- The files you changed and added.
- Whether the background mark change affected any other page.
- The live URL, with a desktop and a phone screenshot of the hero.
