# Share one app target between Mac and iPad

**Status:** Accepted (2026-12-22). Extends `0001-use-a-native-macos-reader-engine.md`, which covered the Mac only.

## Decision

Varq builds for iPadOS 18 from the same app target as the Mac app. The owner asked for the iPad app ahead of the v1.4 roadmap item.

- **Shared:** models, imports, storage, encryption, the reader engine's logic, view models and most views.
- **Separate:** window chrome, input and page views. `Varq/Platform/` names the system types once for both, and `VarqDevice.pick(mac:pad:)` holds each measurement that differs, inside `DesignSystem/`. Views don't choose sizes by platform.
- PDFKit, WebKit and archive decoding exist on both platforms, so Readium and Mac Catalyst are still not needed.
- The iPad app has its own entitlements file. It holds only the keychain group; the Mac's App Sandbox keys don't apply there.

## Limits

- Each device keeps its own library. Handoff and CloudKit sync stay in v1.4 and need their own decision.
- iPhone is not supported.
- Interface text follows the iPad's text size up to twice its drawn size. The bars stop at the first accessibility size, and the Mac's text stays as drawn.
- The unit tests run on the Mac. Touch and layout are checked by hand in the simulator; the Pencil needs a real iPad.

## Considered options

- A separate iPad target: rejected because every new file and setting would have to be kept in step twice.
- Mac Catalyst: rejected for the reasons in ADR 0001.
