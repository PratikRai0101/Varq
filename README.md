<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/varq-icon-dark.png" />
    <img src="docs/assets/varq-icon.png" width="144" alt="Varq app icon: a page with its corner turned" />
  </picture>

  <h1>Varq</h1>

  <p><strong>Your books, beautifully read.</strong></p>
  <p>
    A warm, native, open-source e-reader for macOS and iPad.<br />
    Read DRM-free EPUB, PDF, and CBZ files without Electron, accounts, ads, or tracking.
  </p>

  <p>
    <a href="#install">Install</a> ·
    <a href="docs/ROADMAP.md">Roadmap</a> ·
    <a href="https://github.com/PratikRai0101/Varq/issues">Issues</a> ·
    <a href="CONTRIBUTING.md">Contribute</a>
  </p>

  <p>
    <a href="#requirements"><img src="https://img.shields.io/badge/macOS-15%2B-24316A?logo=apple&amp;logoColor=white" alt="macOS 15 or later" /></a>
    <a href="#requirements"><img src="https://img.shields.io/badge/iPadOS-18%2B-24316A?logo=apple&amp;logoColor=white" alt="iPadOS 18 or later" /></a>
    <a href="#architecture"><img src="https://img.shields.io/badge/Swift-6-2F3F7E?logo=swift&amp;logoColor=white" alt="Swift 6" /></a>
    <a href="#project-status"><img src="https://img.shields.io/badge/status-pre--release-F2B544" alt="Pre-release status" /></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-1C2348.svg" alt="MIT License" /></a>
    <a href="https://github.com/PratikRai0101/Varq/stargazers"><img src="https://img.shields.io/github/stars/PratikRai0101/Varq?style=flat&amp;color=F2B544" alt="GitHub stars" /></a>
  </p>
</div>

> [!IMPORTANT]
> **Varq is pre-release software.** You can [download it for the Mac](#download-for-mac) now. On iPad, [build it from source](#build-from-source) until TestFlight and App Store versions are ready.

## Why Varq?

Apple Books is polished but restrictive about formats. Calibre is powerful but does not feel at home on a Mac or an iPad. Varq sits between them: a focused reader for the files you already own, built with native Apple frameworks and a look of its own.

**Varq** (वर्क़ / ورق) means “leaf” or “page” in Hindi and Urdu. It also refers to the fine decorative foil used in Indian art and cuisine—an idea behind Varq’s icon, a page with its corner turned, and its palette of pale sky, deep indigo, cream, and one warm sun.

## See Varq in action

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/library-mac-dark.webp" />
    <img src="docs/screenshots/library-mac.webp" width="1000" alt="The Varq library on a Mac, with the book being read standing in front of a sun and the shelf below" />
  </picture>
  <br />
  <sub><strong>Your library, by day and at blue hour.</strong> The book you are reading comes first, and the rest wait on the shelf.</sub>
</p>

<table>
  <tr>
    <td width="33%"><img src="docs/screenshots/page-turn-ipad.webp" alt="A page on the iPad curling over under a finger, with the next page beneath it" /></td>
    <td width="33%"><img src="docs/screenshots/highlights-ipad.webp" alt="Highlights in four colors on the iPad, listed beside the page with their notes" /></td>
    <td width="33%"><img src="docs/screenshots/writing-ipad.webp" alt="A drawing, a circled phrase and an underline written straight onto a book page on the iPad" /></td>
  </tr>
  <tr>
    <td align="center"><strong>Pages that turn like paper</strong><br /><sub>They follow your finger and show what comes next</sub></td>
    <td align="center"><strong>Keep the lines that matter</strong><br /><sub>Highlights and notes, listed by chapter</sub></td>
    <td align="center"><strong>Write on the page</strong><br /><sub>With Apple Pencil or a finger, in any book</sub></td>
  </tr>
</table>

<p align="center"><sub>The pre-release app with made-up sample books.</sub></p>

## What it does

### Build a library that stays yours

- Import individual files or entire folders with drag and drop or the system file picker
- Read DRM-free **EPUB**, **PDF**, and **CBZ** files in one library
- Extract titles, authors, and covers automatically
- Detect duplicate files with content hashing
- Organize books into custom and smart collections
- Sort by title, author, date added, or recently read
- Resume each book from the exact place you left it

### Read comfortably

- Pages that turn like paper in every format, by finger, trackpad, keyboard, or tap
- Bookmarks on any page
- Adjustable font, text size, line height, margins, and EPUB page layout
- Light, Blue hour, Black, Monochrome, and E-ink app appearances, or whichever your device is using
- Paper, sepia, e-ink, and dark pages, set separately from the app
- An e-ink mode that turns the whole app gray, like a Kindle: no color, no glare, and pages that change at once
- Table-of-contents navigation for EPUB books
- Right-to-left reading, one- or two-page spreads, and fit controls for CBZ comics
- Reading-session timer, estimated time remaining, and optional local daily goals
- Reduced-motion behavior, larger text sizes, and VoiceOver-friendly controls

### Keep the lines that matter

- Persistent text highlights with brand and high-contrast color choices
- Reading notes attached to selected text or the current location
- One-click navigation back to saved annotations
- Annotation replay for reviewing highlights in sequence
- Sandboxed Obsidian Vault Export with stable Markdown and wikilinks

### Write with Apple Pencil on iPad

- Highlight by drawing over the words, with ink that follows the Pencil
- Write and draw on EPUB, PDF, and comic pages without changing the book’s file
- Add blank, lined, dotted, or grid note pages to a book
- Find every page with writing on it from the sidebar

Writing and note pages show on iPad only for now, and exports leave them out.

### Keep private books private

- Protect selected books with Touch ID or Face ID, with your password or passcode as the fallback
- Encrypt managed book files at rest with AES-256-GCM
- Store encryption keys in the Keychain. In the Mac download, Varq itself asks for Touch ID before it reads a key; in App Store and Xcode builds, the system does ([why](docs/adr/0016-keep-download-keys-in-the-login-keychain.md))
- Skip Private Books during Obsidian exports
- Require explicit per-book consent before using Private Book content with Local Intelligence
- Store the library, progress, annotations, collections, and preferences locally

### Read with Local Intelligence

On supported Macs and iPads running **macOS 26 or iPadOS 26 or later** with Apple Intelligence enabled, Varq can produce Generated Reading Aids entirely on-device:

- Explain, simplify, or summarize a selected passage
- Generate discussion questions
- Recap the current EPUB chapter
- Explain readable text on a visible PDF or comic page with local OCR
- Copy a result or explicitly save it as a note—generated text is never saved silently

Core reading does not require Local Intelligence and remains available on macOS 15 and iPadOS 18 or later.

## Supported formats

| Format | Reader experience |
| --- | --- |
| **EPUB** | Reflowable, paginated reading; typography controls; table of contents; precise highlights and notes |
| **PDF** | Native PDFKit rendering; saved position; text highlights, notes, and visible-page OCR |
| **CBZ** | Native image-sequence reader; left-to-right or right-to-left; single or dual-page layouts |

Varq reads DRM-free files. CBR, MOBI, AZW3, FB2, and DRM-protected books are not currently supported; see the [roadmap](docs/ROADMAP.md) for planned format work.

## Install

### Download for Mac

Needs macOS 15 (Sequoia) or later, on Apple silicon or Intel.

1. Download [Varq.dmg](https://github.com/PratikRai0101/Varq/releases/latest/download/Varq.dmg), open it, and drag Varq to Applications.
2. Open Varq. macOS says it can't check the app, because Varq isn't notarized by Apple yet. Close that message.
3. Go to **System Settings › Privacy & Security**, scroll down to the message about Varq, and click **Open Anyway**. You only do this once.

If you already run a copy you built in Xcode, keep that one: the download can't open books that copy made private.

### App Store

Coming soon. Watch this repository or follow the [release roadmap](docs/BACKLOG.md) for TestFlight and App Store updates.

### Build from source

#### Requirements

- macOS 15 (Sequoia) or later, or iPadOS 18 or later
- Xcode 26 or later
- Git

```bash
git clone https://github.com/PratikRai0101/Varq.git
cd Varq
xcodebuild -resolvePackageDependencies \
  -project Varq.xcodeproj \
  -scheme Varq
open Varq.xcodeproj
```

In Xcode, select the **Varq** scheme, choose your Mac or iPad as the destination and your development team if prompted, and press `⌘R`. One target builds both apps.

To compile from the command line without a local signing identity:

```bash
xcodebuild -project Varq.xcodeproj \
  -scheme Varq \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

After configuring development signing in Xcode, run the full test suite with:

```bash
xcodebuild -project Varq.xcodeproj \
  -scheme Varq \
  -destination 'platform=macOS' \
  test
```

Swift Package Manager resolves the only third-party package, [ZIPFoundation](https://github.com/weichsel/ZIPFoundation), automatically.

## Quick start

1. Launch Varq and drag an EPUB, PDF, or CBZ file—or a folder—into the library.
2. Organize books into collections and choose your preferred sort order.
3. Open a book, then tune its page tone, typography, and layout from the reader toolbar.
4. Select text to highlight it, add a reading note, or request a Local Intelligence aid when available.
5. Export public reading artifacts to your Obsidian vault, or mark sensitive books as private.

## Privacy by design

Varq has no account system, advertising, analytics, telemetry, or remote sync service. Imported books are copied into the app’s sandboxed managed library; reading data stays on your device. Nothing syncs between your Mac and iPad yet. Local Intelligence uses Apple’s on-device Foundation Models framework and does not send book content to a model provider.

Read the full [privacy policy](docs/app-store/privacy-policy.md).

## Architecture

Varq is a native Swift and SwiftUI application. Format-specific readers sit behind a shared reader-engine boundary, keeping UI and persistence independent from rendering details.

| Technology | Used for |
| --- | --- |
| SwiftUI | Native Mac and iPad interface and interaction |
| PencilKit | Writing and note pages on iPad |
| Metal | The page turn |
| SwiftData | Local books, collections, progress, highlights, and notes |
| WebKit | Paginated EPUB content |
| PDFKit | Native PDF rendering and annotations |
| ZIPFoundation | EPUB and CBZ archive handling |
| CryptoKit, Keychain & LocalAuthentication | Encrypted Private Books and system authentication |
| Foundation Models | On-device Generated Reading Aids on eligible Macs and iPads |
| Vision | Local OCR for visible-page explanations |

The codebase follows MVVM: Views stay focused on presentation, ViewModels coordinate state, and testable Services own parsing, file access, encryption, export, and intelligence work. See the [architecture notes](docs/ARCHITECTURE.md) for details.

## Project status

The core reader, library, annotation, Private Book, export, and Local Intelligence flows are implemented. Varq is now in pre-release polish and distribution work:

- [ ] TestFlight beta with real readers
- [ ] Address beta feedback
- [ ] App Store review and public release

Progress is tracked in the [MVP backlog](docs/BACKLOG.md). Future work—including grounded chapter Q&A, Spotlight and App Intents, more formats, iCloud continuity, and an iPhone app—is ordered in the [post-MVP roadmap](docs/ROADMAP.md).

## Documentation

| Document | Purpose |
| --- | --- |
| [Product requirements](docs/PRD.md) | Product goals, audience, and supported scope |
| [Architecture](docs/ARCHITECTURE.md) | Modules, boundaries, storage, and security decisions |
| [Design system](docs/design-system.md) | Varq’s palette, typography, motion, and visual principles |
| [Roadmap](docs/ROADMAP.md) | Approved release sequence and privacy commitments |
| [Backlog](docs/BACKLOG.md) | Current implementation and release progress |
| [App Store materials](docs/app-store/listing-copy.md) | Distribution copy and claim review |

## Contributing

Contributions and thoughtful issue reports are welcome.

1. Read the [contributing guide](CONTRIBUTING.md).
2. Check the [backlog](docs/BACKLOG.md) and [open issues](https://github.com/PratikRai0101/Varq/issues).
3. Read the [design system](docs/design-system.md) before changing UI.
4. Keep changes focused and include tests for Service or ViewModel behavior.

Please open an issue before starting a large feature so its scope and release fit can be agreed first.

## License

Varq is available under the [MIT License](LICENSE).

## Support the project

If Varq is useful to you, [star the repository](https://github.com/PratikRai0101/Varq)—it helps more readers discover the project. A Star History chart will be added once the project has enough public history to make the chart useful and reliable.
