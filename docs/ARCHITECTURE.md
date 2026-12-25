# Varq — Architecture Notes

Supplementary to `PRD.md`. This covers implementation-level decisions an agent needs before writing code, so architectural choices don't have to be re-derived or guessed at each session.

## Pattern: MVVM

- **Models** (`Models/`): SwiftData `@Model` classes only. No business logic beyond computed properties directly derived from stored properties.
- **ViewModels** (`ViewModels/`): `@MainActor @Observable` classes. Own all state a View needs, call into Services for anything involving file I/O, parsing, or biometrics. Views should be near-trivial — if a View has more than a few lines of logic beyond layout, that logic likely belongs in the ViewModel.
- **Services** (`Services/`): Stateless (or minimally-stateful) classes/actors that do the actual work — parsing EPUBs, importing files, encrypting private-shelf content, exporting highlights. Services should be independently testable without any SwiftUI dependency.
- **Views** (`Views/`): SwiftUI only. Read from ViewModels via `@State`/`@Bindable`. No direct SwiftData queries in Views beyond simple `@Query` for straightforward list display — anything requiring filtering/sorting logic beyond trivial cases goes through a ViewModel.

## Mac and iPad

One app target builds both apps; see `docs/adr/0013-share-one-app-target-between-mac-and-ipad.md`. `Platform/` names AppKit and UIKit types once, `VarqDevice.pick(mac:pad:)` holds measurements that differ, and `#if os(...)` is kept to windows, input and page views. `LibraryArrangement` decides from the window's size whether the rail stands beside the shelf or slides over it. On iPad, dropped files are copied during the drop, because the system takes them back afterwards.

## Core models (initial shape — refine during implementation)

```swift
@Model
final class Book {
    var id: UUID
    var title: String
    var author: String
    var coverImageData: Data?
    var libraryRelativePath: String // relative path inside Varq's managed library
    var contentHash: String // SHA-256 digest used for duplicate detection
    var format: BookFormat // enum: epub, pdf, cbz, cbr
    var dateAdded: Date
    var isPrivate: Bool
    var readingProgress: ReadingProgress?
    var highlights: [Highlight]
    var notes: [ReadingNote]
    var drawings: [PageDrawing] // handwriting per page, see docs/adr/0014-store-page-writing-beside-the-book.md
}

@Model
final class ReadingProgress {
    var id: UUID
    var book: Book?
    var locatorData: Data // Reading locator, serialized
    var lastReadDate: Date
    var percentComplete: Double
}

@Model
final class Highlight {
    var id: UUID
    var book: Book?
    var locatorData: Data // versioned TextHighlightAnchor for the selection
    var selectedText: String
    var colorTag: String // maps to a design-system highlight color
    var dateCreated: Date
}

@Model
final class ReadingNote {
    var id: UUID
    var book: Book?
    var anchorData: Data // versioned ReadingNoteAnchor for selected text or current location
    var selectedText: String?
    var body: String
    var colorTag: String // maps to a design-system marker color
    var dateCreated: Date
    var dateModified: Date
}
```

Book file handling must account for App Sandbox constraints — `ImportService` uses the user's temporary security-scoped access only to copy a book into Varq's managed library. Persist the managed copy's relative path, never an external path or security-scoped bookmark.

## Reader engine boundary

- Keep each supported format behind a native reader-engine component: PDFKit for PDFs, WebKit plus EPUB parsing for EPUBs, and archive image decoding for CBZ comics.
- Follow `docs/adr/0003-use-css-columns-for-epub-pagination.md` for the `BookRenderer` interface and the versioned `BookLocator` schema. `ReaderViewModel` coordinates that interface; it must not expose WebKit or PDFKit types to SwiftData models or Views.
- `BookLocator` is the canonical serialized representation of "where in the book" for `ReadingProgress`. `Highlight` stores the separate, versioned `TextHighlightAnchor` contract from `docs/adr/0004-store-text-highlights-as-versioned-range-anchors.md`; EPUB anchors are exact and PDFs persist normalized selection geometry per `docs/adr/0007-store-normalized-pdf-selection-geometry.md`. `ReadingNote` stores the separate, versioned `ReadingNoteAnchor` contract from `docs/adr/0008-model-reading-notes-separately-from-highlights.md`.
- Validate EPUB and CBZ navigation with small permissively licensed fixtures before building a custom `ReaderView`. CBR is deferred to v1.1+ under the decision recorded in `docs/PRD.md` section 8.

## EPUB web isolation

See `docs/adr/0012-isolate-epub-web-content.md`. `EpubWebIsolationService` requires ephemeral website storage and installs resource blocking before the renderer loads a book. Navigation preferences disable author JavaScript; Varq evaluates trusted scripts in the default client content world. The navigation delegate cancels nonlocal/non-spine/subframe/new-window destinations, validates note IDs, and matches completions to pending native navigation objects. Local assets and reader annotations remain supported; interactive/online book content does not get an implicit fallback.

## Import pipeline

1. User drags a file in, or picks via `NSOpenPanel` (sandboxed-safe). Folder selection accepts one directory; `FolderImportService` keeps its transient security scope alive through recursive discovery and awaited imports. It skips/reports symlinks, accepts regular supported files, and reports unreadable branches without discarding readable siblings. `ImportViewModel` combines discovery and per-file failures (see ADR 0002).
2. `ImportService` detects format by extension + file signature (don't trust extension alone)
3. For EPUB/PDF: `EpubParserService` and `PDFParserService` parse local metadata (title, author, cover). PDF import and library refresh share the same PDFKit-based parser and sanitization policy. `LibraryViewModel` routes refresh by `Book.format`, keeps the saved title when PDF title metadata is absent, and restores the refreshed fields if saving fails. Private-book refresh is refused without decrypting; parser/save errors are shown in the library.
4. For CBZ/CBR: `ImportService` extracts the archive, treats each image as a page, derives a cover from the first image
5. Compute a content hash for duplicate detection before finalizing the import
6. Copy the file into the app's sandboxed container (`Application Support/Varq/Library/`) — do not rely on the original file staying in place, since the user may move or delete it

Actual copy/save ordering and recovery follow `docs/adr/0011-journal-managed-book-imports.md`: `ImportRecoveryJournalService` records ownership before the first managed-file byte; `ImportService` verifies and parses the copied snapshot, retaining original filename fallbacks. `ImportViewModel` serializes batches and saves a preassigned-ID book in an isolated autosave-disabled context. Cleanup never removes a committed reference or an unrecognized file. Startup reconciles against committed rows before deletion/protection recovery, and the shared gate skips reconciliation during active imports. Pending runtime cleanup closes that gate across windows; completed markers support interrupted recursive deletion.

## Book deletion

See `docs/adr/0010-journal-managed-book-deletions.md`. `LibraryViewModel` stages the managed file through `BookDeletionService`, saves deletion and cascaded artifacts in an isolated autosave-disabled context, then removes the staged file and private key. Failed saves restore the exact file; failed restoration/cleanup retains the checksummed journal and closes the app-shared recovery gate. Startup uses committed rows to choose restoration versus cleanup before protection recovery. The view only dispatches the operation and displays errors.

## Private shelf (Touch ID) implementation notes

See `docs/adr/0006-encrypt-private-books-before-marking-them-private.md`: protection is a journaled, rollback-capable workflow, not an atomic transaction across filesystem, Keychain, and SwiftData.

1. `BiometricGateService` wraps system authentication; the Keychain key has its own access-control protection. The Mac download has no provisioning profile, so it keeps the key in the login keychain and Varq asks before each read (`docs/adr/0016-keep-download-keys-in-the-login-keychain.md`).
2. On marking a book private: prepare AES-GCM ciphertext in memory, persist a checksummed hash-based recovery record, store the symmetric key in Keychain, atomically replace the managed file, then save the private flag and finish the journal.
3. On unmarking private: authenticate, journal and replace the file, save the public flag, then remove the key. Failed saves restore the exact original ciphertext; unsuccessful rollback or cleanup is reported and retains recovery state.
4. At startup, `PrivateBookViewModel` coordinates `PrivateBookProtectionService` and `PrivateBookRecoveryJournalService` to save flags matching verified file hashes before clearing records or unused keys. The ViewModel is shared across windows; an unresolved record blocks library access and exports. Recovery never guesses an unknown file state or prompts for authentication.
5. On reader access: authenticate and decrypt into an owner-only directory allocated by `ReaderSessionStorageService`. Decrypted copies and EPUB/CBZ extraction trees share the app-owned temporary `Varq/ReaderSessions` namespace. Each process holds a kernel `flock` lease on its owner directory; a coordinator lock serializes creation and stale-owner cleanup. Startup removes only abandoned owners and skips running processes before enabling the library. Cleanup failures block startup with the existing shared recovery gate; close failures remain tracked for retry before further cache allocation. Atomic `.discarded-<UUID>` markers allow recursive cleanup to resume after interruption. Unknown entries and unsafe paths are preserved and reported; unmarked legacy temporary folders are not guessed at or bulk-deleted. Default EPUB views use a nonpersistent WebKit data store. Plaintext is never copied back into the managed library.
6. Session-based unlock: retain reader keys for the app session rather than re-prompting per book.

## Export pipeline

- `HighlightMarkdown` turns a book's highlights and notes into Markdown: each quote with its color tag, and its note directly beneath it.
- `ObsidianVaultExportService` writes book, author and collection pages into its own folder inside the folder the user chose. Exporting one book keeps the books exported earlier on the author and collection pages.
- `ObsidianVaultExportViewModel` holds the choices in the export sheet: one book or all of them. Private books are never exported.
- `ExportService` also produces Notion-ready Markdown and JSON, with tests. No screen offers them yet.

## Testing strategy

- `Services/` layer: full unit test coverage, since this is where correctness matters most (parsing, encryption, export format correctness)
- `ViewModels/`: unit test the state transitions and logic, mocking Services
- `Views/`: rely on SwiftUI Previews for visual verification; describe manual verification steps in commit messages rather than attempting brittle UI snapshot tests for MVP

## Deferred architecture decisions (v1.1+, do not build against these yet)

- CloudKit sync will require adding a sync-conflict resolution strategy to `ReadingProgress` and `Highlight` — don't build assumptions today that would block adding a `lastModified`/CRDT-style merge strategy later
- Foundation Models integration belongs in a new `Services/AIAssistantService.swift`. Give it a small interface over bounded reading context and requested reading aid; do not expose prompts, Foundation Models types, or provider choices to `ReaderViewModel`.
- Local intelligence, Spotlight indexing, Private Cloud Compute, and vault exports are separate content destinations. Enforce private-book consent before each destination, per `docs/adr/0009-keep-private-content-local-by-default.md`.
- Obsidian Vault Export must use a system folder chooser and security-scoped bookmark; it must write only inside a dedicated Varq export directory and never modify unrelated user vault files.
