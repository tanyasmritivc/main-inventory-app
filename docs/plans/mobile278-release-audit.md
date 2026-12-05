# FindEZ iOS 1.1.6 (278) release audit

## Release status

App Store Connect processed build 278, selected it for 1.1.6, and marked the version and its draft submission **Ready for Review**. The submission date is empty. Two internal TestFlight groups include 278. Version 1.1.5 remains the public release. The draft retains the existing automatic-release-after-approval setting.

## App and packaging fixes

- Immediately cancelling capture could let Apple's Photos sheet appear after FindEZ had already returned to the previous screen. The iPad reproduced this on 277. Build 278 completes the native presentation and dismissal before returning the result or admitting another request.
- The first local export picked up a simulator copy of the objective_c framework. Validation rejected it locally. A clean device archive passed validation for all 34 embedded executables, the share extension, signatures, production configuration, app groups, Universal Links, Sign in with Apple, push entitlements, permission strings, and 27 privacy manifests.
- The uploaded IPA's SHA-256 is `73e6bf1704c307db91bd7cf01f4fee37d8cbe3923df4165f8ea64cc17f1f7c2d`. Apple's validation and upload both succeeded. Its SDK advisory applies to uploads starting April 2027. Build 278 uses the iOS 26.5 SDK. [Apple SDK requirements](https://developer.apple.com/app-store/submitting/)

## Test results

| Check | Result |
| --- | --- |
| Flutter analyzer and full regression suite, 278 | Analysis clean. 1,474 passed. The one configuration-dependent test also passed when run with the production settings. |
| Broad iPhone 17 Pro simulator run, 277 | 1,185 passed, one host-only source check skipped, and two fixture failures in 77 minutes. Both failures passed on the same simulator after correction. |
| Focused iPhone 17 Pro run, 278 | All 26 passed, including the two prior failures, native Photos dismissal and reopening, organization-scoped chat, and formatting. |
| iPad Pro, iPadOS 26.5, 278 | 24 spreadsheet cancellation and organization chat checks passed. The native Photos cancellation and reopening regression passed separately. |
| Other iPhone simulators, iOS 26.2, 278 | 25 checks passed on the 16e, including voice editing, cancelling spreadsheet selection, contextual chat, and access boundaries. A system Apple Account verification dialog covered that simulator. The real picker regression passed on a clean iPhone 17. |
| Live review account | Production password sign-in and authorized workspace listing passed. Both health endpoints and the two Universal Link association files responded correctly. |
| Production service history | Across 5,427 backend log lines from the preceding 24 hours there were zero HTTP 5xx responses, resource-exhaustion errors, deque-mutation errors, missing-schema PGRST205 errors, or disk-full errors. |
| Store listing | Seven iPhone and seven iPad screenshots finished processing. App Review contact, demo login, notes, description, keywords and age-rating declaration are present. Support and privacy URLs returned HTTP 200. Release notes include the native camera, flash, photo saving and spreadsheet imports. |

The broad simulator tests use synthetic accounts and records. Two test fixtures needed corrections. The spreadsheet picker used a widget assertion inside a callback while a frame was being pumped. The voice editor test sometimes typed before transcription reached the countdown state. Each now checks the intended behavior on iOS. Neither fixture ships in FindEZ.

## Physical acceptance

The iPhone 13 Pro hands-on result is pending. The [TestFlight checklist](mobile278-testflight.md) covers flash, production signup and OAuth, real photo capture and save, barcode, voice, links, sharing and revocation, offline recovery, Profile and Documents. Use build 278 for these checks before sending the staged draft to Apple.
