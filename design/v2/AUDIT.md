# Varq — UI/UX audit of the current build

**Date:** 2026-12-21 · **Scope:** every SwiftUI view in `Varq/Views/` plus
`Varq/DesignSystem/` · **Method:** source review against `docs/design-system.md`,
`docs/PRD.md` §7 and macOS conventions. The app was **not run** for this pass,
so findings marked *verify* need a look on screen. Contrast ratios are computed
from the token hex values.

Severity:
- **P0:** looks broken, unreadable or wrong today. Fix regardless of redesign.
- **P1:** UX structure. The flow works but costs the reader effort.
- **P2:** visual polish. Mostly absorbed by the v2 redesign.

---

## P0 — fix now (independent of the v2 direction)

| # | Where | Problem | Fix |
|---|---|---|---|
| 1 | `ReaderView.swift:29`, `:301` | The reader always paints `darkTheme.background` (indigo) behind the page, and the renderer is inset 16 pt. In **light mode** every book gets a thick indigo frame around a parchment or sepia page. | Use the page-tone background behind the renderer (or `varqParchment` in light mode) and drop the 16 pt inset. Let the page run to the window edge. |
| 2 | `AnnotationReplayView.swift:23`, `:40` | Hard-codes `varqParchment` / `varqParchmentDeep` backgrounds with default (system) text colour. In **dark mode** that is near-white text on parchment, which is unreadable. | Use the same `colorScheme ? darkTheme… : parchment` pattern as the other sheets, with explicit ink colours. |
| 3 | `LibraryEmptyState.swift:15`, `:19`, `:28` | Hard-codes an indigo panel with light text. In **light mode** first launch shows a dark rounded slab inside the parchment window. It also ignores the Black and Monochrome themes. | Theme it like the rest of the library. See P1-4 for content. |
| 4 | `ReadingNoteEditor.swift:55` | The "Note color" label is tinted with the highlight colour itself. Yellow `#F6E65C` on parchment is about **1.2:1**, green about 1.4:1, so the label vanishes. | Put the colour in a swatch dot and keep the label in ink. |
| 5 | `BookCoverCard.swift:32`, `LibraryView.swift:234`, `:362` | Saffron used as **text** on parchment: "62% complete" and the selected sidebar row are **1.79:1**. | Use saffron only as a fill (progress bar, selection background). Text stays ink or a darker accent-ink token (about `#9A3E1E`, ≥ 4.5:1). |
| 6 | `BookCoverCard.swift:27` | Author line in terracotta on parchment is **4.43:1** at `.subheadline` (11 pt on macOS), which fails AA. | Use ink at 72% for the author, or darken the token. |
| 7 | `LibraryView.swift:240`, `LibraryViewModel.swift:189`, `:221` | **Functional bug:** default smart collections ("Currently Reading", "Finished", "Recently Read") can be renamed from the context menu, but the filter matches on the **name**. Renaming "Finished" to "Done" turns it into an empty manual collection. | Block editing of `isDefault` collections, or filter on a stable kind/ID rather than the display name. |
| 8 | `ReaderAppearanceControls.swift:25`, `:33` | Font size and margins are `Stepper`s inside a `Menu`. macOS menus can't host interactive steppers, so *verify*: these likely render as dead rows. That would make two of the five typography controls the PRD requires unusable. | Move appearance into a popover (`Aa` button) with real sliders or steppers and a live preview. |
| 9 | `ReaderView.swift:83`, `:236` | "Home" (house) and "Close reader" (xmark) both call `dismiss`. That's two toolbar slots for one action, at opposite ends. | Keep one back/close control. |

## P1 — UX structure

**Library**

1. **The sidebar isn't a real selection list** (`LibraryView.swift:225-262`).
   Rows are `.plain` Buttons inside a `List`, so there's no native selection
   highlight, no arrow-key navigation and no type-select. The only selected cue
   is saffron text at 1.79:1. The design also uses one "Collections" section
   for both smart shelves (All, Currently Reading, Recently Read, Finished) and
   manual ones (Want to Read, Favorites, user collections). There are no counts.
   → The bespoke rail (owner decision) should split **Shelves** (smart,
   read-only) from **Collections** (editable), show counts, and keep
   `List(selection:)` semantics underneath for keyboard and VoiceOver.
2. **No "continue reading" moment.** The first screen is a uniform cover grid.
   The core action (resume the book you're in) needs a scan and a click like
   any other book. → A resume hero (all three v2 directions have one).
3. **Toolbar clutter and duplicate icons** (`LibraryView.swift:304-335`). Sort,
   Import books, Import folder, Export to Obsidian and Settings sit in the
   toolbar, and "Import folder" uses the same `folder.badge.plus` symbol as
   "New collection" in the sidebar. → One "Add" menu (Books… ⌘O / Folder…
   ⇧⌘O). Move Obsidian export to File ▸ Export. Settings goes to ⌘, (see 9).
4. **Empty states are generic** (`LibraryEmptyState.swift`, `LibraryView.swift:358`).
   The first run shows a compass glyph, "Your next page is waiting", one
   button, no folder import and no drag-and-drop hint, although drop works. →
   Say what happens ("Books are copied into Varq; your originals stay where
   they are"), offer **Add books** and **Add a folder**, and show the drop
   affordance.
5. **Drop target feedback is too quiet** (`LibraryView.swift:493`). Only the
   background shifts slightly. → An outlined drop zone with "Drop to add 3
   books" while targeted.
6. **No library search.** Fine at 14 books, painful at 400. Not in PRD §7.1, so
   it **needs a scope decision**. It would be cheap (`.searchable` over title
   and author).
7. **Cards have no hover or focus state** (`BookCoverCard`). There's no
   keyboard focus ring and no pointer feedback before click.
8. **Cover-card text is inset 16 pt but the cover isn't**
   (`BookCoverCard.swift:38`), so titles don't line up with the cover's left
   edge.
9. **Settings is a sheet off the library toolbar**
   (`LibraryView.swift:94`, `:331`), not a `Settings` scene. ⌘, does nothing
   and the sheet blocks the library. There are no menu-bar commands at all
   (no `.commands` anywhere). → A `Settings { }` scene (its TabView already
   gives the centred icon tabs `design-system.md` asks for), plus File, View
   and Go commands with shortcuts.
10. **Collection editor** (`LibraryView.swift:147-181`): Save has no ⏎
    shortcut, titles are Title Case, and the icon picker tooltips and VoiceOver
    labels read raw SF Symbol names ("Use character.book.closed for
    collection"). → Human labels ("Book with letter"), and a
    `.keyboardShortcut(.defaultAction)` on Save.
11. **Copy follows Title Case in places**, against the design system:
    "Currently Reading", "Want to Read", "New Collection", "Edit Collection",
    "Delete Collection". → Sentence case. Renaming the defaults needs a data
    migration because of P0-7.

**Reader**

12. **Toolbar overload** (`ReaderView.swift:81-238`). An EPUB gets up to **15
    toolbar items**: home, session clock, goal, review annotations, highlights,
    highlight colour, reading aids, assistant toggle, page note, contents,
    recap, layout, appearance and close. At normal window widths most collapse
    into the » overflow. The page should be the hero, and the chrome should
    hide while reading.
    → Group into four: **Contents** (TOC plus highlights and notes in one
    sidebar), **Aa** (appearance popover), **Annotate** (highlight colours
    and note), **Assistant** (one sidebar holding Explain, Simplify, Recap,
    Explain page). Let the toolbar auto-hide in reading mode.
13. **No position in the book.** The toolbar shows *session* time, but there's
    no page, percentage, chapter title or progress line on the reading
    surface (*verify* whether the renderers draw their own). → A quiet running
    head or footer with chapter, page and percentage, plus a thin progress
    rule.
14. **The page turn is a coloured wipe** (`PageTurnOverlay.swift`). A
    full-width terracotta rectangle at 22% opacity with a 16 pt glow slides
    across the page, so the whole page flashes orange on every turn.
    → A narrow warm shadow along the turning edge, per `design-system.md`,
    with no tint on the page itself.
15. **Two overlapping annotation surfaces.** "Review annotations" (a modal
    carousel) and "Highlights" (a modal list) are separate buttons and
    separate sheets, and neither shows chapter, page or date.
    → One highlights sidebar: grouped by chapter, page number and date,
    colour filter, note inline, and a "review" mode as a toggle inside it.
16. **The Highlights sheet uses "Back to reader" with a chevron**
    (`HighlightsListView.swift:65`). That's navigation language inside a modal.
    Long highlights have no line limit, and colour is the only distinction
    (8 pt dot). → "Done", a 3-line clamp with expand, and colour plus label.
17. **Reading goal is a toolbar menu** (`ReaderView.swift:95`), but
    `design-system.md` lists reading goals as a **deferred** feature not to
    surface in Settings. → A scope question for the owner.
18. **AI affordances use `sparkles`** (`ReaderView.swift:359`,
    `ReadingAssistantControls.swift`), and the copy refers to "the sparkle
    menu". → Name what it does ("Assistant", "Explain"), with no sparkle glyph.
19. **Reader error banner** (`ReaderView.swift:45-54`) is a maroon strip with
    no dismiss, no icon and no retry.
20. **Table of contents is flat** (`TableOfContentsView.swift`). There's no
    nesting, no current-chapter marker and no page numbers, and its size
    borrows `noteEditorMinimum*` tokens.
21. **Dark page tone is always indigo** (`ReadingAppearance.swift:19`), even
    when the app theme is Black or Monochrome.
22. **Reader opens inside the split view's detail column** (`LibraryView.swift:381`),
    so the library sidebar can stay beside the book. *Verify*. Reading should
    take the whole window, or open its own window so several books can be open.

**Notes**

23. **The note editor puts Delete next to Cancel**
    (`ReadingNoteEditor.swift:65-71`), and Save is enabled with an empty note.
    → Delete on its own at the far left, Cancel and Save on the right, Save
    disabled when the note is blank.

## P2 — visual polish (largely what the v2 redesign replaces)

- **Flat hierarchy.** `VarqTypography` only offers regular and medium SF at
  system text styles. Book titles are SF `.headline`, and no element owns a
  screen. The design system allows the serif only for reading, which is the
  single biggest reason the app looks like "a SwiftUI sample with warm
  colours".
- **Three accents in one card.** Terracotta author, saffron percentage,
  saffron bar, on an indigo-at-50% track. → One accent, one role.
- **The missing-cover placeholder** is an indigo slab with `book.closed`. →
  A typeset cover (title and author on a tinted field) so cover-less PDFs
  still look intentional.
- **The sidebar is system vibrancy, the detail is parchment.** They read as
  two apps. The bespoke rail fixes this.
- **Cards inside cards.** The highlights empty state is a card in a sheet, and
  Settings sections are cards in a sheet.
- **Token hygiene** (`Typography.swift`). Layout and opacity tokens are named
  per screen (`settingsTabBorder` is reused for the assistant divider,
  `highlightEmptyStateMaximumWidth` for the assistant progress view,
  `noteEditorMinimum*` for TOC and annotation review). Semantic tokens
  (`panelMaxWidth`, `sheetMinSize`, `hairline`) would stop this drift.
- **No motion between library and reader.** The PRD promises "Apple Books
  animation quality". → A zoom transition from cover to page
  (`.matchedTransitionSource` + `.navigationTransition(.zoom)`).

## What's good — keep

- Accessibility labels, values and hints on cards and controls are thorough.
- Reduced-motion paths exist for the page turn.
- Sensitive operations (private books, AI on private books, recovery) have
  clear, honest confirmation copy.
- The light reading surfaces (parchment, sepia) are distinct from UI chrome,
  as designed.
- Settings only exposes working controls.

## Verify on screen (couldn't confirm from source)

1. Do the font-size and margin steppers in the Appearance menu work (P0-8)?
2. Does the reader take the full window or sit beside the sidebar (P1-22)?
3. Do the EPUB, PDF and CBZ renderers show any page or progress chrome (P1-13)?
4. How many reader toolbar items are visible at 1280 × 800 before overflow?

## Suggested order

1. **P0-1 to P0-9** as small, independent backlog items (each is one view,
   with its existing tests). None depend on the redesign choice.
2. **P1-9** (Settings scene and menu commands) and **P1-12** (reader toolbar
   grouping) as structure work. They also don't depend on the direction.
3. Everything visual (P1-1, P1-2, P1-4, the P2 items) folds into the v2
   direction once the owner picks A, B or C in `DIRECTION.md`.
