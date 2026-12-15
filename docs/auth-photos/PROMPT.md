# FindEZ iPhone: sign-in screen with real workshop photos (TestFlight)

Unzip this folder into the repo at `docs/auth-photos/`. Then paste everything below the line into Codex from the repo root.

---

Redesign the FindEZ iPhone app's sign-in screen, the one with "Continue with Google / Apple / Email", "Welcome back" and the Terms and Privacy line. Match `docs/auth-photos/screens/auth-still.png` and `docs/auth-photos/screens/auth-animated.mp4`. `docs/auth-photos/prototype/auth.html` is the working mockup; open it in a browser to see the timing.

## Hard rules

1. **Typography: use what the app already uses.** Use the app's existing text styles, font family, sizes and weights everywhere on this screen. Do not copy the mockup's font or exact sizes. The mockup only shows hierarchy, so map each element to the nearest existing text style:
   - the headline uses the existing large title style, in its lightest available weight (light or regular, not bold);
   - the tagline uses the existing secondary body style;
   - the buttons use the existing button style;
   - the "More options" link uses the existing link or secondary button style;
   - the legal line uses the existing caption or footnote style.
2. **Keep every sign-in feature that exists today:**
   - Sign in with Apple and Google, with their loading, cancelled and failed states (for example "Apple sign-in failed. Try again.");
   - email sign-in and create account, with all their fields, validation and verification flow;
   - forgot password;
   - Terms of Service and Privacy Policy links;
   - the "Reconnect to continue" screen;
   - routing after sign-in, including pending setup, invitations, shared files and label links.

   Only the look of this one screen changes.
3. **Only this screen changes.** Do not touch the introduction or onboarding screens, the home page or any other screen.
4. **Mobile only.** No backend, Supabase or web changes. Spaces stay location values on items.
5. **Never create, print, log, commit or ask for passwords, tokens, keys or secrets.** If something is missing, stop and tell me exactly what.
6. **No new packages** unless truly required; ask first.
7. **No em or en dashes** in any text.
8. **Ship:** work on the current branch, bump the build number, upload to TestFlight. Do not merge to main.

## Layout

The screen is always dark (#0B0B0C background), whatever the system appearance, because the photos need it. Status bar text is light.

### Top: the photo carousel (about the top 66% of the screen)

- **Photos:** four photos from `docs/auth-photos/photos/`, shown full width, edge to edge, filling from the very top of the screen behind the status bar. Add them to the app's assets.
- **Timing:** each photo shows for 3.4 s, then crossfades into the next over 0.7 s, looping forever.
- **Zoom:** while a photo is showing, it zooms very slowly from 1.04 to 1.10 and drifts up a few points.
- **Scan:**
  - Just after each photo appears, a thin white scan line with a soft glow sweeps from top to bottom over about 0.9 s.
  - As the line passes each part, its label box pops in with a quick 0.2 s scale-up from 92%.
- **Label boxes:** a 2 pt white rounded rectangle (12 pt radius) with a soft shadow.
  - **Name pill:** inside the top-left corner of the box, 8 pt inset, a white pill with the part name in near-black and the count in the indigo accent (for example "GT2 pulleys × 9"). Show no count if `count` is null.
  - **Positions:** each box's position and size are in `docs/auth-photos/photos/labels.json`, in pixels of each 1170 x 1500 photo. Place them in the photo's own coordinate space so they zoom and move with the photo and stay locked on the parts.
- **Edge fades:** a soft dark gradient at the top (so the status bar reads) and a longer one at the bottom, fading the photos into the black background behind the text.
- **Page dots:** a row of four page dots sits just above where the photo fades out. The current one is a short white pill and the others are small dim dots.
- **Accessibility:** the photos and labels are decorative. Hide them from VoiceOver. With Reduce Motion, show the first photo with its labels, with no zoom, no scan line and no cycling.
- **Performance:** pause the animation when the screen is not visible or the app is in the background.

### Bottom: compact sign-in

Bottom aligned, centred, 24 pt side margins, in this order:

1. **Wordmark:** the small FindEZ mark and wordmark, slightly dimmed.
2. **Headline:** "Talk to your inventory." in the existing large title style, light weight, white, with the full stop in the indigo accent.
3. **Tagline:** "Scan a shelf or add items, then ask what you have, where it is, and what's running low." in the secondary style, grey, centred, balanced over two lines.
4. **Two buttons side by side,** about 22 pt below the tagline, 8 pt apart:
   - **Google:** the Google "G" plus "Google".
   - **Apple:** the Apple logo plus "Apple".

   Both are fully rounded, light (#F5F5F6) with near-black text, and about 46 pt tall. Keep Sign in with Apple as prominent as Google, as Apple's guidelines require. If the Sign in with Apple button component the app uses cannot be restyled this way and still meet Apple's rules, use Apple's official white button style at the same height and keep both buttons the same size.
5. **"More options" text link** under the buttons. It opens a native action sheet with:
   - Continue with Email;
   - Create account with Email;
   - Forgot password (only if the current flow offers it from this screen);
   - Cancel.

   These open the existing email flows.
6. **Legal line:** "By continuing, you agree to our Terms of Service and acknowledge our Privacy Policy." in the caption style. The two links are underlined and open the existing views.

**Errors and loading:**
- When a provider fails or is cancelled, show the existing message as one short line of secondary text between the buttons and "More options" (for example "Apple sign-in failed. Try again."). Remove the old "Fewer options" heading.
- While a provider is loading, show a spinner inside that button and disable both buttons.

## Check before shipping

- [ ] Matches the still and video on iPhone SE (3rd gen) and iPhone 16 Pro Max. The headline must not wrap awkwardly, and the photo area shrinks on small screens so the buttons never move under the home indicator.
- [ ] Every text size, including the largest Dynamic Type: buttons grow taller instead of clipping, and the tagline can wrap to three lines.
- [ ] Apple, Google and every email path still sign in and route correctly. Errors, cancel, loading, verification and reconnect all still work.
- [ ] Reduce Motion and VoiceOver behave as described.
- [ ] No other screen changed. Report the files you edited.
- [ ] `flutter analyze` is clean, existing tests pass.
- [ ] Build number bumped and uploaded to TestFlight.

Report back with the TestFlight build number, screenshots (normal, Apple failed, loading, More options sheet, smallest and largest text), and anything you could not do.
