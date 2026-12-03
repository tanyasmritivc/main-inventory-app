# FindEZ iOS 1.1.6 (266) release audit

## Changes exercised

- Opening the standalone scanner from chat activates the camera. The tabbed scanner still follows the active tab.
- An in-app scan of a FindEZ item or Space label opens its authenticated destination and Back returns to the scanner. The scanner accepts current HTTPS labels, both FindEZ hosts and older Space QR codes. Duplicate camera frames open one destination. Ordinary product barcodes keep their inventory lookup flow.
- An item opened from a Space retains the calling screen’s permission and refreshes the originating inventory after an edit. Share-specific scans keep their existing share-scoped lookup.
- The app handles a link with unreadable encoded text and can still open a subsequent valid link. The test exercises an incoming link while another invitation is visible.

## Checks

| Check | Result |
| --- | --- |
| Flutter static analysis | No findings. |
| Full Flutter unit and widget suite | 1,449 passed, with 26,846 of 40,173 instrumented Dart lines covered (66.8%). One configuration-specific test was skipped in that suite and passed separately using the production defines. |
| Label settings and batch output | Regression tests passed for a whole-Space save superseding an older item layout, printing two selected items, selecting stock before items, and retaining the selected printer profile’s supported dimensions and margins. |
| Broad iPhone simulator run | The initial run completed in 72 minutes with 1,136 passes, one host-only source check skipped and 12 failures. Four copies of the Orders test expected an offscreen row before scrolling. Eight native scanner checks expected rotating tips retired by the scanner redesign. |
| Final iPhone simulator replay | All 28 checks passed, covering every earlier failure plus Space capture and QR navigation. The native checks verify the active sweep, Reduce Motion behavior, completion and scrollable footer in light and dark appearances at normal and large text sizes. The host suite covered the linker source check skipped on the simulator. |
| iPad simulator | 23 checks passed for contextual chat, permissions and formatting. A further 20 passed for Space capture, scanner navigation, caller permissions, and Orders search at large text. |
| Paired iPhone on iOS 26.5 | The isolated development-signed copy of the final release runtime launched, displayed the fresh-install welcome screen, and opened sign-in. The installed user app remained on build 263. |
| Live reviewer access | The dedicated App Review account signed in and read its workspaces. API and database health checks passed. The listed support page, privacy page, terms, and app-association files on both FindEZ domains were reachable. |
| Signed IPA | Apple validated the archive. All 34 device executables, strict signatures, app and extension versions, production configuration, push entitlement, Sign in with Apple entitlement, Universal Links, app group, label assets and 27 privacy manifests were checked. |

The physical-device check used a separate bundle identifier. OAuth consent with a real Apple or Google account, delivery of a real verification email or push notification, optical camera capture, and physical printer output were outside that check. Android device validation was outside the Apple release audit.

Before public submission, the [physical release checklist](../../test-data/release-checklist.md) still calls for a two-account sharing and revocation check, airplane-mode write failures, and Profile and Documents acceptance on the exact TestFlight build. These remain outstanding for 266. The isolated copy verified launch and navigation into sign-in.

## App Store listing

Apple processed the signed 1.1.6 (266) upload. App Store Connect confirmed that build 266 is selected in the editable 1.1.6 draft. Public App Review submission is pending. The English listing includes the release notes, description, review contact and demo credentials, seven iPhone screenshots and seven iPad screenshots. The existing release policy carries over from 1.1.5. Apple advised that uploads starting April 2027 require the iOS 27 SDK. The candidate uses the iOS 26.5 SDK.
