# Varq — redesign direction

> **Brief status: self-authored.** The request was "redesign the app with this,
> it is a Swift native macOS app." The brief below is filled from `docs/PRD.md`,
> `docs/design-system.md`, `README.md` and the existing SwiftUI source, not from
> a live interview. Decisions that need the owner are listed at the bottom.

## Brief

1. **What it is, who for.** Varq (वर्क़ / ورق — "leaf/page", and the gold foil
   used in Indian sweets and art) is a native, open-source, DRM-free e-reader for
   macOS. It is for power readers who currently juggle Apple Books (locked
   formats) and Calibre (dated UI), plus students/researchers who want
   Markdown/Obsidian-exportable highlights and comic readers who want native CBZ.
2. **The core action.** In the first ten seconds: *pick up the book you were
   already reading and keep going.* Second to that: *add a book and watch a cover
   appear on the shelf.*
3. **Three words for the feel.** Warm. Considered. Quietly rich. References from
   outside apps: a **private lending library at dusk** (brass lamps, dark shelves,
   one lit chair), a **bookbinder's bench** (book cloth, gold foil, bone folder),
   and the **Varq idea itself** — gold leaf laid on indigo, used sparingly.
4. **What exists already.** Name, MIT codebase, a complete palette and type
   system in `docs/design-system.md`, one SVG brand mark
   (`docs/assets/varq-compass-mark.svg`), a working SwiftUI app (library grid,
   reader, highlights, private shelf, settings), and no app-store screenshots yet.
5. **What is needed.** A visual redesign of the macOS app: exploration,
   high-fidelity screens, an icon, a critic pass. SwiftUI implementation and App
   Store panels are follow-ups that need explicit sign-off.
6. **Image generation.** No image tool is connected in this session, and none was
   used. All imagery is drawn (SVG/CSS covers and shape language) plus the owner's
   existing compass idea. No spend.

**The platform note that shaped the work.** This is a macOS app, so the skill's
iPhone device kit was adapted: every `.screen` is a 1440 × 900 macOS window
(16:10, the canvas that shoots at the App Store's 2880 × 1800), with real traffic
lights, a unified toolbar and a source-list rail — not a phone frame. Shoot at
**2× (Retina)**, not the skill's default 3×.

**Deliverables**
- `design/DIRECTION.md` — this file.
- `design/explore.html` + `design/shots/explore/` — three directions, one core screen each.
- `design/mockup.html` + `design/shots/final/` — **13 frames at 2×**: library, book detail, reader, highlights, first-run and the signature storyboard, **each in Lamp (dark) and Daylight (light)**, plus the icon.
- `design/before.html` + `design/shots/before/` — the current build, reconstructed, with its scan FAILs.
- `design/before-after.html` + `design/shots/comparison/01-before-after.png` — the current build beside both new modes.
- `design/CRITIQUE.md` — rubric scores and round history.
- `design/covers/` — 14 original demo covers; `design/make-covers.mjs` regenerates them.

## Current app — audit

The current build is a competent, well-structured MVVM SwiftUI app whose *identity
lives in the palette doc rather than on the screen*. Screens are assembled from
default components — `NavigationSplitView` + system `List` sidebar, an adaptive
`LazyVGrid`, `.borderedProminent` buttons, bare SF Symbols, `.formStyle(.grouped)`
settings — tinted with Varq's warm colours.

**Slop tells in the current build:** the default-but-tinted component stack
(≈ "a SwiftUI sample with warm colours"), the dashboard-adjacent cover grid with
an identical stats line under every card, and an empty state built from a lone SF
Symbol plus a generic "Your next page is waiting" line. It does **not** hit the
indigo-gradient or emoji tells. The palette is genuinely ownable; the composition
is not.

**The reconstructed build's own scan FAILs** (`design/shots/before/scan.json`):

- `before-library` — **Contrast below WCAG:** `1.62:1` 13px "All" (saffron on the
  selected shelf row), `1.79:1` 11px "24% complete" (saffron on parchment),
  `3.04:1` 11px "Collections", `4.42:1` 12px author line. **Only 3 text sizes
  across 31 text elements** — hierarchy is flat; **largest text is 13px** — no
  element owns the screen.
- `before-reader` — **Contrast:** `3.11:1` 12px running head on sepia.

The palette is right; the *application* of it (saffron as small text on
parchment) is where it breaks.

**Keep / lose / unknown (contract for the redesign).**

| | Item |
|---|---|
| keep | Cover-forward library with reading progress per book |
| keep | Collections in a persistent left rail (rename/create/delete) |
| keep | Drag-and-drop + file/folder import; duplicate detection messaging |
| keep | Reader with adjustable font, size, line height, margins |
| keep | Independent sepia page tone vs. UI chrome tone |
| keep | Highlights and notes with a colour palette; export to Obsidian Markdown |
| keep | Private shelf with Touch ID and an at-rest lock badge on the cover |
| keep | Settings that are functional (no dead toggles) |
| keep | Native keyboard/trackpad page turns; reduced-motion fallback |
| keep | App name "Varq", the compass mark, the indigo/saffron/terracotta family |
| lose | The generic adaptive cover grid as the *whole* first screen |
| lose | Bare SF Symbols floating in empty space as the only brand moment |
| lose | Default `.borderedProminent` terracotta buttons as the primary action |
| lose | Small saffron text on parchment (the contrast failures above) |
| lose | Card-inside-card settings and the flat "form" rhythm |
| unknown | Whether the sidebar becomes a shelf rail or stays a system source list |
| unknown | Whether the reader is chrome-dark-first or paper-first by default |

## Category default to refuse

The top e-readers (Apple Books, Kindle, Kobo, Calibre, Thorium) share: a **cover
grid on a neutral grey/white ground**, a **left sidebar of shelves**, a **toolbar
of icon buttons**, and a **white or blue-ish reading pane**. The colour cliché
for an "Indian" reading app is **parchment + terracotta + a mandala/pattern
border**. The Lending Room does neither: no grey grid-as-homepage, no decorative
mandala borders, no fruit-salad chrome. The Indian-ness stays in warmth,
contrast and one foil-stamp shape language — not in costume.

## Exploration result

Three concept sentences, each from a different source family, each rendered on
the core library screen in `design/explore.html`.

| | Concept | Source | Ground | Type | Accent | Richness |
|---|---|---|---|---|---|---|
| **A** | *Varq is a lending room at dusk.* | place | dark | serif | orange (brass) | shape |
| **B** | *Varq is a bookbinder's bench.* | object | light | expanded | red (terracotta) | colour-material |
| **C** | *Varq is a wall where every cover is a world.* | media | image | custom-display | yellow (gold) | photo |

**Winner: A, The Lending Room.** It is the most *this app*. It takes Varq's
own indigo-and-brass identity seriously, makes the book you were reading the
hero (the core action), and gives night readers the dark, calm surface they
actually want. Its richness — a foil-stamp shape language plus the covers
themselves — is on the first screen, not parked in a settings panel.

- **B lost** because it reads as a beautiful stationery/notebook app: the
  bench composition is lovely but it doesn't carry the *reading* act, and the
  hero had a large dead area. Its warm material language survives in A's brass
  hairlines and the on-the-desk cover.
- **C lost** because it is a poster, not a library: dramatic and memorable as a
  splash or an App Store panel, but it can't answer "keep going where I left
  off" and doesn't scale to collections or search. Its one good idea — *a book's
  cover colour tints its own chrome* — was merged into **A's book-detail screen**
  (the green-washed `book-detail`).

Merge note: A's ground and type, B's foil/material warmth, C's cover-derived
chrome tint on the detail screen only.

**History check** (winner must differ from every `~/.app-designer/history.md`
row on ≥3 of 5 columns). Winner = `place / dark / serif / orange / shape`:

| Prior row | Family | Ground | Type | Accent | Richness | Differ |
|---|---|---|---|---|---|---|
| Loom | object | light | serif | blue | colour-material | **4** |
| Monolith | object | colour-field | expanded | orange | colour-material | **4** |
| MonoCode | place | dark | grotesque | blue | colour-material | **3** |
| NeoBot | play | light | rounded | red | 3d-object | **5** |

Clears every row (≥3).

## Tokens — The Lending Room

Two designed grounds. **Lamp** (dark) is the direction's home; **Daylight**
(light) is the daytime room. A third, **Tinted**, is a book's own cover colour
washing its detail chrome.

### Colour roles

**Both modes ship.** Every screen is authored once and rendered in both grounds:
Daylight is generated from the dark screen's own markup with its ground class
swapped, so the two can never drift apart. Light is a second design, not an
inversion — the accent splits into a fill value and a text value, shadows soften,
and the reading page keeps its own sepia tone in both modes.

| Role | Lamp (dark) | Daylight (light) | Tinted (per book) |
|---|---|---|---|
| `ground` | `#14111F` | `#F3ECDD` | `#101F1B` |
| `bar` | `#1A1530` | `#EDE4D0` | `#152724` |
| `raised` | `#241E3C` | `#FBF6EA` | `#1B322B` |
| `ink` | `#F2EAD9` | `#241F3D` | `#EAF0E7` |
| `ink-2` | `#BCB3CE` | `#544B63` | `#A9C0B4` |
| `ink-3` | `#9A92AD` | `#5F5769` | `#95B0A3` |
| `rule` | `#332B4E` | `#DED2BC` | `#28453C` |
| `accent` (fill) | `#E6AA5A` | `#B5502A` | `#E6AA5A` |
| `accent-ink` (text) | `#E6AA5A` | `#9A3E1E` | `#E6AA5A` |
| `on-accent` | `#241F3D` | `#FBF6EC` | `#12211D` |

- **One accent, one role.** Brass/saffron owns "the book you are reading / the
  primary action". On light, the accent splits into a fill value (terracotta,
  for buttons) and a text value (`#9A3E1E`) so small accent text passes contrast.
  Progress fills use the accent; everything else is ink.
- **Neutrals are tinted** toward the ground hue (a violet-leaning grey on Lamp,
  a warm grey on Daylight). No pure `#888`.
- **Reading surfaces are separate.** The sepia page (`#F0E6D2`, ink `#2E2717`)
  is a reading tone, not the UI mode — the same rule the current design system
  states, kept.

### Type

- **UI:** SF Pro (system). Native, fast, and the right partner for New York.
- **Editorial / titles / reading:** **New York** (`.fontDesign(.serif)`). Book
  titles move from SF headline to New York — this is the single biggest identity
  change on the shelf, and it is the reading app's own voice.
- **Scale (macOS pt, 8 steps):** 46 · 34 · 28 · 16.5 · 15 · 13 · 12 · 11.
  - 46 detail title · 34 first-run / storyboard headline · 28 hero title, screen
    title, rail figure · 16.5 reading body & detail blurb · 15 card title,
    quote, sub-label · 13 rail row, tab, button · 12 metadata, author, ref ·
    11 eyebrow, running head, folio, percent.
- Display sizes carry negative tracking (−0.4 to −0.8). Eyebrows are 11pt,
  +0.10-0.12em, uppercase, and used once per section.
- Numbers are tabular (`font-variant-numeric: tabular-nums`).

### Space, shape, margins

- Scale: **4 · 8 · 12 · 16 · 22 · 30 · 44**.
- Radius family: covers `8`, quote/panel `10`, controls `7–9`, window `12`.
- Side margin: rail `236`; main content `44`; two-column gap `40`.
- Grouping is proximity first, brass hairline second, containers last. There is
  one container on the library (the on-the-desk passage) and four quote panels
  on the detail; no cards-in-cards anywhere.

### Richness source — art direction

**A foil-stamp shape language, lit.** The room's richness is:
1. **The covers themselves**, drawn as one consistent "shoot": flat mid-century
   travel-poster abstraction, warm inks on uncoated stock, one geometric motif
   per cover (arch, jali lattice, compass, sun, wave, and so on), title set in a
   literary serif. 14 original covers in `design/covers/`.
2. **Brass hairlines and a jali arch** — the arch outline behind the hero, the
   `foilrule` under the rail's reading stat, the needle-thin rule above sections.
3. **One lamp** — a single warm radial of light over the on-the-desk book. It is
   light falloff, a physical phenomenon, not decoration.
4. **The compass medallion** — the owner's existing mark, kept and cleaned into
   an eight-point compass rose for the icon.

No photography, no stock illustration, no gloss, no gradients on controls.

### Signature interaction — "The shelf pull"

Storyboarded in `mockup.html` § *signature*.

1. **Trigger.** Click or Space on a focused cover. Hover lifts the cover 2px and
   warms its top edge (`.onHover`).
2. **Frames.** (i) At rest, the cover sits in its shelf gap. (ii) 90ms: it leaves
   the gap and scales toward the viewer (`scale 1.15`, `rotate −5°`). (iii) 210ms:
   it turns like a held book (`rotate +7°`), its warm shadow falling across the
   shelf it left. (iv) 420ms: the sepia page slides out from under the cover into
   the reader.
3. **Timing.** One spring, `.spring(response: 0.42, dampingFraction: 0.84)`,
   interruptible; the page cross-fades under it.
4. **Haptic.** `.sensoryFeedback(.impact(weight: .light), trigger:)` as the cover
   leaves the shelf. Nothing on hover.
5. **Reduced motion.** `accessibilityReduceMotion` cross-fades the reader over
   the shelf in 180ms; no cover movement, no information lost.
6. **Native vocabulary used:** the lift hands off to `.navigationTransition(.zoom)`
   with `.matchedTransitionSource` on the cover, so SwiftUI's own zoom completes
   the pull. The page turn keeps the design system's warm lamp-shadow sweep.

## Content

Real, uneven, mid-state demo content (an original "Varq demo library", per the
App Store plan). All covers and quotes are original and drawn here.

**Library.** Rail — *Shelves*: All books 14, Reading now 5, Finished 2, Not
started 4. *Collections*: Monsoon reading 3, Comics 2, Research 4, Private 2.
*Reading this week:* 4h 12m · across 5 books · 96 pages. Hero — *On the desk*:
The Salt Road by Nadia Farouk (trans. Leila Haddad), Chapter 11 · The harbour
road, 62% · about 3h 40m left, **Resume page 214**. Shelf — 14 books sorted by
recently read, with states: 24%, 41%, 73%, 88%, 33%, New, Read, 55%, 12%, New.
One shelf book (Notes on a Monsoon) carries the private lock badge.

**Book detail** — The Weight of Water by Amara Okonkwo, EPUB, 312 pages, finished
12 September. Tabs Chapters / Highlights · 9 / Notes · 3. Four highlights with
real page numbers and dates, two with notes. Reading history: started 2 September,
finished 12 September, 6 sessions, 4h 51m; export to Obsidian.

**Reader** — the same passage, sepia page, running head, folio 214, one
highlight.

**Highlights & notes** — chapter rail with counts, five highlights across two
chapters, two notes, filter-by-colour.

**First run** — "Your library starts with one book." Import books / Import a
folder; "Books are copied into Varq, so the originals are never touched." Ghost
shelf, ⌘O hint.

**Voice.** Sentence case. Labels say what things are. No marketing words, no
exclamation marks, no emoji. The one literary flourish (the passage) is the
book's, quoted, not the app's.

## Not designed (and why)

- **Settings** and the **private-shelf unlock** (Touch ID) — the brief's frame
  budget went to the core loop. Both are listed in the keep contract and are
  straightforward applications of these tokens; flag before building.
- **CBZ two-page / RTL controls** — a reader-mode variant; same chrome as the
  reader screen.
- **Local Intelligence (reading assistant) panel** — a v1.1 surface; the reader's
  toolbar leaves room for it at the right.

## Decisions the owner needs to make

1. **Dark-first?** The direction's home is the dark "Lamp" room; Daylight is the
   second mode. Ship dark as the default on first launch, or follow the system?
2. **Sidebar shape.** Keep a system source list (fast, native) or the bespoke
   shelf rail shown here? The rail is more Varq; the source list is more free.
3. **New York for book titles.** This is the identity change. Confirm the
   licensed-serif plan later, or stay on New York.
4. **Icon.** The compass rose here replaces the 16-point mark. Confirm the
   direction before the App Icon Composer layered build.
5. **Scope.** Mockups only, or proceed to SwiftUI? Tokens are ready to port; the
   Views are a multi-item job under `docs/BACKLOG.md` discipline.
