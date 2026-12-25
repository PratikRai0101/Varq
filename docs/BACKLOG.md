# Varq — MVP Task Backlog

Ordered roughly by dependency. An agent picking up work should generally proceed top-to-bottom within a phase, but should confirm current state against the actual repo first — this list may drift from reality as work progresses.

## Phase 0 — Project scaffold
- [x] Create Xcode project: macOS App, SwiftUI interface, SwiftData storage, macOS 15+ deployment target
- [x] Establish the native macOS reader-engine boundary; defer format adapters until their viability is proven (see `docs/adr/0001-use-a-native-macos-reader-engine.md`)
- [x] Set up folder structure per `docs/ARCHITECTURE.md` (Models/Views/ViewModels/Services/DesignSystem)
- [x] Add `.gitignore` for Xcode (`DerivedData/`, `.xcuserstate`, `*.xcuserdatad/`)
- [x] Add MIT `LICENSE` file
- [x] Configure App Sandbox entitlement from the start (not retrofitted later)

## Phase 1 — Design system foundation
- [x] Implement `DesignSystem/Color+Varq.swift` with all tokens from `docs/design-system.md`
- [x] Implement `DesignSystem/Typography.swift` (UI font + reading serif definitions)
- [ ] Generate/finalize original brand art using `docs/art-prompts.md` (splash screen, app icon exploration, empty-state illustration) — verify each output against the sourcing rules in `design-system.md` before use
- [x] Build app icon from the compass mark motif (see `design-system.md` motif study), refined using the app icon generation prompt if a richer version is wanted
- [x] Verify light/dark mode both render correctly against the color table

## Phase 2 — Data models
- [x] Implement `Book`, `ReadingProgress`, `Highlight` SwiftData models per `ARCHITECTURE.md`
- [x] Write unit tests for model relationships and basic persistence

## Phase 3 — Import pipeline
- [x] `ImportService`: EPUB import via the native EPUB parser, extract title/author/cover
- [x] `ImportService`: PDF import via PDFKit
- [x] `ImportService`: CBZ import (archive extraction + first-page-as-cover)
- [x] Hold chosen-folder access through nested imports and report partial discovery failures
- [x] Journal managed-book imports and recover copy/save/cleanup interruptions without removing referenced or unknown files
- CBR import is deferred to v1.1+; see the CBR deferral decision in `docs/PRD.md` section 8.
- [x] Duplicate detection via content hash
- [x] Drag-and-drop target on LibraryView + `NSOpenPanel` fallback
- [x] Unit tests against fixture files in `VarqTests/Fixtures/` (small, permissively-licensed samples only)

## Phase 4 — Library view
- [x] `LibraryViewModel`: fetch/sort/filter books
- [x] `LibraryView`: responsive grid, cover art, title/author labels
- [x] Empty state (no books imported yet) matching design system voice/tone
- [x] Sort controls (title, author, date added, recently read)
- [x] Refresh EPUB/PDF metadata with the correct local parser and preserve existing metadata on failure
- [x] Journal managed-book deletion and recover file/save/key failures without losing surviving reading artifacts

## Phase 5 — Reader view core

- [x] Isolate EPUB author scripts, resource loads, and navigation while preserving trusted reader interactions — automated WebKit coverage passes; see ADR 0012
- [x] Verify signed sandbox EPUB HTTP/HTTPS isolation with public/private fixtures and real-request controls — see `docs/verification/epub-network-isolation.md` for evidence and remaining normal-app smoke checks
- [x] `ReaderViewModel`: coordinates the reader engine, exposes current reading locator/position
- [x] `ReaderView`: paginated rendering, arrow key + trackpad swipe navigation
- [x] Persist reading position to `ReadingProgress` on navigation/close
- [x] Typography controls (font size, line height, margins) wired to live re-render
- [x] Light / dark / sepia page-tone modes (independent toggle per `design-system.md`)
- [x] Custom warm-toned page-turn animation

## Phase 6 — CBZ comics/manga mode
- [x] CBZ-specific reader path (image sequence, not the text reader engine)
- [x] Right-to-left toggle
- [x] Dual-page spread option
- [x] Page-fit options (fit width / fit height / actual size)

## Phase 7 — Highlights & notes
- [x] Text selection → highlight creation UI (toolbar and contextual color picker from the design-system palette)
- [x] Separate personal notes on selected text or reader locations, with clickable citation markers and hover summaries
- [x] `Highlight` list view per book
- [x] `ExportService`: Markdown export (Obsidian-compatible frontmatter)
- [x] `ExportService`: JSON export
- [x] Unit tests for export format correctness

## Phase 8 — Private shelf (Touch ID)
- [x] `BiometricGateService`: LocalAuthentication wrapper
- [x] Mark-as-private UI flow
- [x] CryptoKit encryption at rest + Keychain-stored key with biometric access control
- [x] Preserve private-book file/key state across database-save failures and report rollback/cleanup failures
- [x] Add persistent recovery state and startup reconciliation for interrupted private-book protection changes
- [x] Verify protection-change crash recovery and multi-window blocking in a signed sandboxed build — nine forced-quit boundaries and two real production UI windows; see `docs/verification/protection-recovery.md` for evidence and authentication smoke-test limits
- [x] Remove stale private-reader plaintext session files after abnormal termination
- [x] Verify stale-reader cleanup after a forced quit in a signed sandboxed build — isolated production-service probe; see `docs/verification/private-reader-cleanup.md` for coverage and remaining manual UI checks
- [x] Session-based unlock behavior
- [x] Manual security review pass before considering this feature complete — this is the highest-stakes feature in the app from a trust standpoint

## Phase 9 — Polish & pre-submission
- [x] Full pass against `docs/design-system.md` — flag any screen that doesn't match the reference mockup's warmth/restraint balance
- [x] Accessibility pass (VoiceOver labels, reduceMotion fallback for page-turn animation, Dynamic Type where applicable)
- [x] App Store screenshots and listing copy
- [ ] TestFlight distribution to 5–10 real users
- [ ] Address TestFlight feedback
- [ ] Submit for App Store review

## Phase 10 — v1.1 local intelligence & knowledge export

See `docs/ROADMAP.md` for the approved release sequence and `docs/adr/0009-keep-private-content-local-by-default.md` for the private-content policy.

- [x] Add an `AIAssistantService` availability seam with macOS 26 handling and a deterministic test adapter
- [x] Implement bounded reading-context requests in `AIAssistantService`
- [x] Add per-book local-intelligence consent policy for private books
- [x] Resume private reading-aid requests after explicit consent and discard cancelled requests
- [x] Enforce private-content consent policy at future index, export, and Private Cloud Compute destinations
- [x] Add selected-passage explain, simplify, summarize, and discussion-question aids
- [x] Add EPUB chapter recap with evaluation coverage
- [x] Add bounded on-device OCR fallback for PDF/CBZ visible-page explanation (clearly labeled as unable to interpret artwork/layout)
- [ ] Add explicit on-device PDF/CBZ visible-page explanation with Foundation Models image input when the required SDK is available
- [x] Add Obsidian Vault Export with stable Markdown, canonical wikilinks, and sandbox-safe chosen-folder access
- [x] Add Notion-ready Markdown export profile (direct Notion integration remains later)
- [x] Add annotation replay, local reading goals/streaks, reading-session timer, and estimated time remaining

## iPad app (brought forward from v1.4)

See `docs/adr/0013-share-one-app-target-between-mac-and-ipad.md`.

- [x] Build the app for iPadOS from the shared target
- [x] Library, reader and settings laid out for touch, upright and on their side
- [x] Read by tap, swipe, held selection and Pencil
- [x] Write on EPUB, PDF and comic pages (`docs/adr/0014-store-page-writing-beside-the-book.md`)
- [x] List the pages with writing on them in the sidebar
- [x] Add blank note pages to a book (`docs/adr/0015-keep-a-notebook-with-each-book.md`)
- [x] Bookmark pages, on the Mac too
- [x] Turn pages under the finger
- [x] Turn pages like paper, in every format
- [x] Highlight with ink that follows the Pencil
- [x] Replace the compass icon with a turned page corner, by day and by night, on the Mac too
- [x] Offer a drawn highlight's choices in a small bar that leaves by itself
- [x] Number the pages on screen by their text, as highlights and contents do
- [x] Add an e-ink look, for one book or for all of Varq, on the Mac too
- [ ] Check the Pencil, Face ID and Touch ID on a real iPad
- [x] Follow the system's larger text sizes, with the list layout from `design/v2`

## Deferred beyond Phase 10
CBR support (unless `docs/PRD.md`'s CBR deferral decision has been revisited), MOBI/AZW3/FB2 conversion, metadata auto-scraper, CloudKit sync/Handoff, bionic reading/RSVP, OPDS, Siri/Shortcuts/App Intents, and the iPhone app remain planned for later releases in `docs/ROADMAP.md`. Do not pull them into the active backlog without completing their listed prerequisites.
