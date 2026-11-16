# Codex prompt 3 of 3: FindEZ World in the iOS app (TestFlight)

Run this after prompt 2 is live on findez.ai. Paste everything below the line into Codex from the repo root.

---

MOBILE (FLUTTER) ONLY. Add a **World** button that opens FindEZ World full screen inside the app, using the live web page at `https://www.findez.ai/world?embed=1`. Portrait and landscape both work on the World screen. Ship it to TestFlight.

## Read first

- `docs/findez-world/SPEC.md` (Platforms, Bolt and tour sections) and `docs/findez-world/screens/phone-*.png`.
- How the app stores the Supabase session today, and how the top bar of the Ask page is built.

## What to build

1. **Entry:** a "World" button at the top of the app (in the Ask page's top bar, beside the existing controls). Plain icon plus the word "World". No badge, no dot.
2. **World screen:** full screen, no app bar, with a small close button in the top-left safe area.
   - A `WebView` (use `webview_flutter`; add it only if the app doesn't already have a web view package) loading `https://www.findez.ai/world?embed=1`.
   - A JavaScript channel named **`FindEZApp`**.
   - **Session handoff:** when the channel receives `"ready"`, send the current Supabase session into the page with `runJavaScript` calling `window.postMessage({ type: "fz-session", access_token, refresh_token }, "https://www.findez.ai")`. Send it again if the app refreshes the session while the screen is open.
   - **Never put tokens in the URL**, in logs, or in analytics.
   - Allow navigation only to `https://www.findez.ai/world` paths. Open any other link in the system browser.
   - Show a simple loading state until `"ready"`, and a retry message if the page fails to load or the device is offline.
   - **Keyboard:** the page's "+ Add item" card has text fields. Make sure the web view resizes or scrolls so the focused field stays visible above the keyboard, in both orientations.
   - **Items added inside World are real items.** When the World screen closes, refresh the app's item lists the way the app already refreshes after an edit, so new items show up right away.
3. **Orientation:**
   - Add landscape left and right to the iOS supported orientations (Info.plist), and keep every other screen portrait by setting portrait-only preferred orientations at app start, exactly as before.
   - On entering World, allow portrait and both landscapes. On leaving, restore portrait-only and return to portrait.
   - Handle the safe areas and the notch in landscape (the page already respects `env(safe-area-inset-*)`; make sure the web view extends edge to edge).
4. **Crisp pixels:** the page draws pixel art and snaps its canvas to whole pixels. Don't zoom or scale the web view content (no text scaling, no `viewport` overrides); leave the page at its native scale so it stays sharp.
5. **Audio:** the page plays tiny sounds after a tap. Don't change the app's audio session in a way that interrupts the user's music; use the platform default for web views.

## Scope

- Only these may change:
  - the Ask top bar (to add the button);
  - the new World screen and its route;
  - `pubspec.yaml` (`webview_flutter` only, if needed);
  - iOS Info.plist orientation keys;
  - the startup orientation lock;
  - the item list refresh call on closing World;
  - the build number.
- **Don't touch:**
  - the backend;
  - Supabase;
  - the web app;
  - other screens, auth logic, data providers (beyond calling their existing refresh).
- **No em or en dashes** in UI text, comments or commit messages.
- Run `git diff --name-only` before committing. If anything else changed, undo it.

## Check before uploading

1. `flutter analyze` is clean and `flutter test` passes.
2. On an iPhone simulator signed in as a test user:
   - **Opens signed in:** World shows your real rooms, or the sample rooms with the strip if you have none.
   - **Tour:** Bolt's tour starts for a new test user, and "Skip tour" works.
   - **Add an item:**
     - add one with "+ Add item"; the keyboard never covers the field;
     - the item drops into its room;
     - after closing World it shows in the normal item list.
   - **Landscape:** the world fills the screen and the Build panel sits on the right. Room styles and Quests open and scroll.
   - **Closing:** the app is back in portrait and every other screen still only allows portrait.
   - **Offline:** turn on airplane mode and open World. The retry message shows, no crash.

## Deploy straight to TestFlight

**Don't make a local copy, a duplicate app, a preview build or a simulator-only test build.**

1. **Build number:** one more than the latest build already on TestFlight for this version.
2. **Commit** on the current working branch with the message "FindEZ World screen", and push it to `origin`. Don't merge into main.
3. **Upload the way this repo already releases iOS:**
   - **fastlane:** the beta lane;
   - **Xcode Cloud or Codemagic:** trigger it from that commit;
   - **otherwise:** `flutter build ipa --release` with the existing signing, then `xcrun altool --upload-app --type ios` with the API key already set up on this Mac.
4. **Credentials:** never create, print, log or ask for passwords, keys, certificates or profiles. If something is missing, stop and tell me exactly what.
5. **"What to Test" note:** "New World button at the top: your spaces as a pixel art world. Follow Bolt's tour, add an item, finish a quest, play Count it, and try room styles in Build. Rotate to landscape too."

## Report

- the version and build number, and whether the upload succeeded;
- the commit hash and branch;
- the output of `git diff --name-only`;
- how the session reaches the page, and what happens when it refreshes;
- screenshots: portrait and landscape World, the tour, and the Add item card with the keyboard open, on a simulator;
- anything you couldn't do.
