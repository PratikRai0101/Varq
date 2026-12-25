# Varq — Design System

This is the single source of truth for all visual decisions in the app. Any agent writing View code should reference this before introducing colors, type, spacing, or motion.

## Design philosophy

**Blue hour.** The library is a landscape: a sky, a horizon and the land where the shelf stands. The book you are reading is the sun on that horizon, and it sinks as you get through the book. Light mode is day; dark mode is the blue hour after sunset. Inside a book the sky goes away and only the page is left.

The warmth of the original brief stays (parchment, saffron sun, umber page-turn shadow), and so does the restraint. Controls are quiet; the book cover, the title set in New York and the one sun carry the richness.

## Color palette

Views read semantic colors from `@Environment(\.varqPalette)`. `varqPalette()` on the window root picks the palette from the system appearance, the dark style in Settings and Increase Contrast. Never read `colorScheme` in a View to choose a color.

| Token | Day | Blue hour | Usage |
|---|---|---|---|
| `sky` | `#DCE6F1` | `#2F3F7E` | Hero, toolbar band, empty states |
| `rail` | `#CFDBEA` | `#283673` | Shelf rail, settings tab strip |
| `land` | `#F4EFE4` | `#24316A` | The shelf, sheets, settings rows |
| `raised` | `#FBF8F1` | `#34458A` | Popovers and cards on `land` |
| `ink` | `#1C2348` | `#F6F1E7` | Text and icons |
| `inkSecondary` | `#3E4670` | `#D3D7EA` | Supporting text |
| `inkTertiary` | `#4C547D` | `#B3B9D9` | Counts, captions |
| `rule`, `field`, `hover`, `selection`, `pressed` | ink at 14/6/5/9/14% | ink at 16/8/5/12/14% | Dividers, inputs and states |
| `sun` / `onSun` | `#F2B544` / `#1C2348` | `#F4BE4F` / `#1D2552` | **Fill only**: the current book and the primary action |
| `accentInk` | `#8C4A0B` | `#F4BE4F` | Accent-colored text such as "New" |
| `danger` | `#A8321F` | `#F2A493` | Destructive text |

Black and Monochrome are complete palettes with the same tokens (`VarqPalette.night(_:)`), not Blue hour with a black background. `VarqPaletteTests` holds every text token to 4.5:1 on every ground.

**E-ink** (`VarqPalette.eink`) looks like a Kindle's screen, in light and dark mode alike. It is made of grays alone: `sky` `#D9D9D9`, `rail` `#CECECE`, `land` `#E6E6E6`, `raised` `#F0F0F0`, `ink` `#1A1A1A`, and a near-black `sun` `#2B2B2B`. The sky's own sun is pale (`skySun` `#F7F7F7`), so the cover in front of it stands out. Covers, pictures and pages lose their color to `einkScreen(_:)`.

Rules:

- The sun has one job. Do not use it for selection, focus, links or decoration, and never as a text color.
- Light mode is never pure white.
- Selection is ink at 9% plus semibold text. Focus is a 2 pt ink ring with a 2 pt gap.
- Increase Contrast moves secondary text to full ink and gives covers, inputs and selections a 1 pt outline.

Fixed colors, the same in every appearance, live in `Color+Varq.swift`: the error banner (`varqErrorSurface`, `varqErrorInk`), destructive buttons (`varqDestructive`), typeset covers (`varqTypesetCovers`), cover badges (`varqCoverBadge`), the comic stage (`varqComicStage`) and the text-selection bar (`varqSelectionBar`).

Highlight colors offered in the reader are yellow `#F6E65C`, saffron `#E6AA5A`, green `#92E66B` and pink `#FF7EB6`. Terracotta, maroon and red highlights made earlier keep their color but are no longer offered.

Do not introduce colors outside `DesignSystem/` without updating this file first.

## Typography

- **New York** (`.serif`) is for books: titles, authors, quotes, chapter and state headings, and the wordmark. **SF Pro** is for everything you operate.
- **Weights:** Regular and Medium, with Semibold for the selected row, the primary button and small headers. Nothing heavier.
- Views use the named tokens in `VarqTypography` (`heroTitle`, `sectionTitle`, `row`, `control`, `caption` …), never `.system(size:)`.
- **Reading text** is Georgia or New York. Do not use a sans-serif for book text.
- Sentence case throughout: no Title Case, no ALL CAPS, except the format mark on a typeset cover.

## Controls and layout

Measurements live in `VarqSpacing`, `VarqRadius`, `VarqStroke`, `VarqControlSize`, `VarqLibraryLayout`, `VarqReaderLayout` and `VarqSheetLayout`. Buttons come from `VarqControls.swift`:

- `VarqSunButtonStyle` — the one primary action on a screen, a sun-filled capsule. Disabled, it falls back to `field` and `inkTertiary`.
- `VarqGhostButtonStyle` — quiet text actions beside it.
- `VarqBarButtonStyle` — toolbar buttons, 30 pt high.
- `VarqSheetButtonStyle` — secondary, primary and destructive buttons on sheets. A destructive action that isn't the sheet's purpose sits alone at the left as danger-colored text.
- `VarqSegmentedPicker`, `varqField()`, `varqFocusRing(_:)`, `varqSheet(width:)`.
- `VarqRadioButton` — a choice where each option needs a line of explanation, as in the export sheet.
- Popovers, sheets and menus from a book look the same in the library and in a book's own window; both use `LibrarySheets`.

### iPad

The same design with touch-sized measurements, set with `VarqDevice.pick(mac:pad:)` in the layout files.

- **On its side** (at least 1000 pt wide): the rail stands beside the shelf, as on the Mac.
- **Upright or narrow:** the rail becomes a drawer opened from the bar, and the sun stands under the text instead of beside it.
- Bar controls are 36 pt in the library and 40 pt in the reader, and answer to a finger at 44 pt. Drawer rows are 44 pt.
- The selection pill keeps 16 pt from the screen's edges.
- The ground runs under the status bar, the home indicator and the keyboard, so a page never reflows while someone types.
- The status bar hides with the reader's bar, and wherever its color can't be read on the page tone.
- **Writing on the page:** the reader's bar swaps its tools for Undo, Redo and Done, and stays until Done. Pens, colors and the eraser come from the system's palette. Black ink turns white on the Night page. The sidebar's Writing tab lists the pages with writing on them; comics have the sidebar for this and their bookmarks.
- **Note pages:** blank pages kept with the book, opened over the whole window from the writing bar or the Writing tab. They take the reader's own palette (`raised` paper, `rule` lines, `inkTertiary` dots), with rules 32 units apart on a page 768 units wide. The paper is plain, lined, dotted or grid, and new pages use the one picked last.
- **Larger text:** `VarqTypography` tokens are `VarqFont`s, which grow with the iPad's text size, up to twice their drawn size. The Mac always gets the drawn size.
  - Display titles from 24 pt and controls (`scaledFrame`) grow half as much. The sky's title and text drawn on covers and badges don't grow.
  - From the first accessibility size (`VarqTextScale.isLarge`) the shelf lists 84 pt covers with their text beside them, in up to three columns, and settings rows put the control under its name.
  - The sky lowers its horizon until its text fits (`HeroLayout.holding(copyHeight:)`).
  - Bars and the selection pill stop at the first accessibility size (`varqBarTextSize`). Holding one of the reader's symbols shows its name large.
- Say "Touch and hold" instead of "Right-click", and name the way in the device has: Face ID, Touch ID or passcode.

## Iconography and motifs

- App mark: a page with its corner turned, the same turn the reader makes. By day the page is sky `#DCE6F1` with a cream `#F4EFE4` back over indigo; by night the page is indigo with a sky back over cream. It fills the whole icon, in matte paper: no gold, metal, gloss or lettering, and no `sun`.
  - `Varq/AppIcon.icon` (Icon Composer) holds both, for the Mac and the iPad. The system cuts the corners and swaps the two with its appearance.
- Dividers are 1 pt `rule`. The horizon under the sky is the only decorative line in the library.
- Do not use literal cultural iconography (flags, deities, literal lotus flowers, generic "ethnic pattern" borders). The Indian-ness of this design should live in color, warmth, and restraint — not in decorative motifs that read as costume.
- **Bookmarks:** the bar's bookmark fills in on a marked page, and a small one in `sun` hangs beside the running head. The Contents tab offers Chapters and Bookmarks once there is a bookmark; comics list bookmarks alone. Each shows the first words of its page.
- System SF Symbols are fine for standard UI actions (search, settings, bookmark) — tint them with `ink` tokens rather than the system accent.

## Motion and animation

- A page turns like paper, in every format. The sheet rolls around a cylinder (`PageCurl.metal`, `VarqLayout.pageTurnRoll`) that crosses it in 600 ms (`VarqMotion.pageTurn`), bottom corner first (`pageTurnLean`), and straightens on the way. Reading on lifts the page off the next one; reading back lays the page before down again.
- The whole page moves: an EPUB's running head and footer go with the text, and only the paper of a PDF or comic turns, not the desk around it. The bar and the sidebar stay still.
- The back of a single page is bare paper (`varqPaperBack`) with a trace of the print showing through. In a two-page spread only one half turns, with the next page printed on its back, and it lands flat on the other half. Comics that read from right to left turn the other way.
- The shadow beside the sheet is umber (`varqTurnShadowDeep`), or near black where the page is dark (`varqTurnShadowNight`). It stays close to the paper and never tints the whole page.
- Under a finger the same sheet follows it (`VarqMotion.pageFollow`) and leans toward the corner that was taken hold of. Letting go after 48 pt, or with a flick, turns the page; less than that, or a flick back, returns it (`VarqMotion.pageSettle`). A page zoomed wider than the screen scrolls, and turns with a swipe from its edge.
- Asking for the next page while one is still moving hurries that one down (`VarqMotion.pageHurry`) and then turns the next. Several at once, as from a held arrow key, go over as one sheet.
- Prefer spring animations (`'.spring(response:dampingFraction:)'`) over linear/ease-in-out for anything the user directly triggers (swipes, taps) — this is what makes SwiftUI feel "fluid" versus a web-wrapper.
- Respect `reduceMotion` accessibility setting — a page turn becomes a 120 ms cross-fade with no shadow, and waits for the finger to let go. E-ink pages turn this way too, because such a screen can't show paper moving.
- Opening a book lifts its cover 140 ms, then grows it into the page (`VarqMotion.open`); closing returns it to the shelf. The page's ground fills in behind it, and the shelf keeps its order until the cover has landed. With Reduce Motion both are a 180 ms cross-fade.
- Hover lifts a cover 4 pt; other direct responses use `VarqMotion.direct`. All of them are instant with Reduce Motion.

## Settings / preferences

- Settings are a standard macOS Settings window (⌘,) with a centered icon-tab strip (General, Reading, Library, Advanced) on `rail` and grouped rows on `land`.
- Appearance choices are System, Light, Blue hour, Black, Monochrome and E-ink.
- Settings must be functional. Do not add controls for deferred features merely to fill the layout.

## Reading page tones

The page tone is separate from the library's appearance, so a sepia page can be read at night:

| Tone | Page | Ink | Secondary ink | Raised |
|---|---|---|---|---|
| Paper | `#F5EFE3` | `#2E2717` | `#6B5C42` | `#FBF8F1` |
| Sepia | `#F0E6D2` | `#2E2717` | `#6E5A35` | `#F8F1E3` |
| E-ink | `#E6E6E6` | `#1A1A1A` | `#4D4D4D` | `#F0F0F0` |
| Night | `#1B2246` | `#E9E4D8` | `#BAC0DC` | `#252D57` |

Night follows the dark style in Settings, so Black gives a true black page. E-ink can be picked for one book like any other tone; the E-ink appearance puts every book in it and brings back each book's own tone when it is switched off. The reader takes the whole window and the page tone runs edge to edge; panels use the tone's raised color.

Inside the reader the shared controls take their colors from the page (`VarqPalette.reader(_:)`), so a bar, sheet or button never brings the library's blue onto a sepia page. Comics use `VarqPalette.comic(_:)`, a dark stage in both appearances. PDFs keep their own white pages: only `ReaderPalette.surround` around them follows the system appearance. In the E-ink appearance `einkPaper(_:)` brings white paper down to the page's gray, in PDFs and comics alike.

Highlights are `HighlightColorTag.ink(on:)`: a translucent fill that keeps the text on it above 4.5:1, plus a line under yellow on dark pages. On e-ink each color is its own gray over a thin line. A note is an ink circle with its number.

The Pencil lays the same ink while it draws, snapped to whole words, and never the system's blue selection. A stroke that starts between two lines or in the margin belongs to the nearest line.

On iPad a highlight's choices are a small bar: the colors, Note and More, which opens Explain, Copy and Delete in the same bar. After drawing it fades by itself (`VarqMotion.drawnHighlightChoicesLinger`), because the highlight is already saved. It stays after a tap on a highlight, after More, and always with VoiceOver.

## Reference mockup

The Blue hour screens (library, reader, comics, PDF, settings and edge states, in day and night) are the target look. Compare new screens with them before calling them done.

## Brand art assets — sourcing rules (important)

The mood references used to derive this palette (Yoshida Hiroshi woodblock prints of Mughal architecture, Raja Ravi Varma-style Mahabharata oil paintings) are **inspiration for color and composition only** and must never be used directly as shipped assets:

- Yoshida Hiroshi's prints may or may not be public domain depending on jurisdiction and specific print date — do not assume any specific piece is clear to use without per-piece verification.
- The Mahabharata oil paintings referenced were explicitly identified as the work of a named living/recently-working artist (Giampaolo Tomassetti) — these are under copyright and must never be reproduced, cropped, or used as a direct visual reference in any shipped asset, marketing image, or App Store screenshot.
- Do not prompt any AI image generator with a living or named artist's style (e.g. "in the style of [artist name]") for final production assets — use palette/mood/motif language instead (see prompts below), which is both legally cleaner and produces more original, ownable brand material.

All splash screens, app icons, empty-state illustrations, and marketing art must be either (a) originally commissioned/AI-generated art using the prompts in `docs/assets/art-prompts.md`, or (b) built directly from the color tokens and geometric motifs in this file — never derived from or closely resembling the reference paintings/prints themselves.

### Original geometric motifs (safe, on-brand, icon-ready)

Three motifs were developed as legally clean, ownable brand marks — abstracted from architectural/pattern concepts (which are not copyrightable) rather than copying any specific artwork:

1. **Reduced-to-line arch** — a Mughal arch silhouette simplified to two nested outlines in gold/terracotta on indigo. Suitable for section dividers or a loading state.
2. **Jali lattice texture** — repeating circular lattice pattern (inspired by jali screen architecture generally, not any specific historical structure) used as a subtle background texture, never as a foreground decorative element.
3. **Compass mark** — an eight-point compass/star form in gold and terracotta outline on indigo. It was the app icon until December 2026, when the turned corner replaced it (see "Iconography and motifs").

See `docs/assets/motif-study.svg` (export the in-conversation SVG reference) for the source shapes. Any agent working on the app icon or splash screen should start from the turned corner, not invent a new symbol.
