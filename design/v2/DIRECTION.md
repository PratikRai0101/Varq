# Varq v2 — redesign direction (rethink)

> **Status: exploration, waiting for the owner's pick.** Mockups only; no Swift
> changes. The previous "Lending Room" direction (`design/DIRECTION.md`) was
> rejected by the owner on 2026-12-21 and is kept only as history.

## Brief

Carried over from `docs/PRD.md` and `design/DIRECTION.md`, with the owner's
2026-12-21 answers:

1. **What, who.** Native, open-source, DRM-free e-reader (EPUB, PDF, CBZ) for
   power readers leaving Apple Books / Calibre, researchers exporting
   highlights, and comic readers.
2. **Core action.** Pick up the book you were reading and keep going.
3. **Feel.** Warm, considered, distinctly Varq. Indian-art influence lives in
   colour and restraint, never costume (`docs/design-system.md`).
4. **Exists.** Name, MIT codebase, palette (indigo, saffron, terracotta,
   maroon, neon highlight set), 14 original demo covers in `design/covers/`.
5. **Needed.** A new visual direction for the **Mac app** and **iPad mockups**.
6. **Owner decisions.**
   - Rethink from scratch (Lending Room discarded).
   - **Follow the system** light/dark appearance.
   - **Bespoke shelf rail** for the sidebar, not the system source list.
   - **iPad: mockups only.** iPad is a v1.4 roadmap item, and all four
     renderers are AppKit-bound, so no iPadOS target yet.
7. **Image generation.** None used. All imagery is the demo covers plus
   CSS/SVG shapes.

**Frames.** Mac window 1440 × 900 (shoots at 3×). iPad Pro 11″ landscape
1210 × 834 pt with status bar and home indicator. Same markup in both frames;
the iPad variant gets 44 pt touch rows and fewer shelf columns.

## The current look counts as a history row

Lending Room = `place / dark / serif / orange / shape`. Each new direction
differs from it on at least 4 of 5 columns.

## Category default being refused

Apple Books, Kindle, Kobo, Calibre and Thorium share a cover grid on neutral
grey or white, a system sidebar, a toolbar of icon buttons and a white
reading pane. The cliché for an "Indian" app is parchment, terracotta and a
mandala border. All three directions refuse both. Richness comes from one
decided idea per direction, and the covers.

## Exploration — `explore.html`, `shots/explore/`

| | Concept | Family | Ground | Type | Accent | Richness |
|---|---|---|---|---|---|---|
| **A** Paperback | *Varq is a numbered paperback series.* | printed | light | grotesque (Gill Sans) | orange | shape |
| **B** Blue hour | *Varq is the sky at the hour you read.* | nature | colour-field | serif (New York) | yellow | colour-material |
| **C** Pop-up | *Varq is a pop-up book.* | play | dark | rounded (SF Rounded) | pink | illustration |

**A · Paperback.** Mid-century paperback cover logic. The rail is a saffron
spine, the main area is off-white stock (not cream), and the sections are
split by a black-ruled colour band. The current book has a heavy outlined
progress bar, your last highlight beside it, and flat black buttons with hard
offset shadows.

**B · Blue hour.** The library ground is one flat colour field that follows
the time of day: dawn, day, blue hour, night. It maps onto the system
light/dark setting. A saffron sun is the only accent. It holds the current
book and sets lower as you read (62% read means the sun is 62% down). The
shelf sits below a horizon line. New York is used for titles.

**C · Pop-up.** A dark stage where the current book stands up from an open
spread, with flat paper cut-outs behind it. It uses chunky SF Rounded,
pressable pill buttons and one pink taken from the neon highlighter palette.

**Recommendation: B, Blue hour.** It is the most *this app*. It keeps
Varq's own indigo and saffron palette without the heavy, lamp-lit room, and
it gives you a signature with real meaning: the sky is the time of day, and
the sun is your progress. Following the system appearance comes for free.
Day and dawn are the light-mode fields; blue hour and night are dark mode.

- **A** is the strongest light-mode option and the most legible. The risk is
  that it reads as a tribute to one publisher's covers rather than as Varq.
  Its offset shadows and hard rules would also fight the native macOS feel.
- **C** is the most fun and fits comics. It is the furthest from Varq's
  brand (pink accent, toy-like) and the least calm for long reading sessions.
- **Watch-out for B.** Its blue-hour frame is a deep blue, which is next to
  the rejected Lending Room's indigo. The hi-fi round must show the **daytime
  field first**, so light mode looks like a different app from the rejected
  one.

**History check** (`~/.app-designer/history.md`, the winner must differ from
every row on at least 3 of 5 columns). A, B and C each pass every row. The
closest rows: A vs TALLY (2 shared), B vs Strata (2 shared), C vs NeoBot
(2 shared). The row gets appended once the owner picks.

**Scan.** No FAILs. The warnings and why each is acceptable for now:
- 10–11 text sizes per screen. This is exploration. The winner gets a 6–7
  step scale in hi-fi.
- Shadows on 9–16 elements, in A and C only. Hard offset shadows are each
  concept's print or paper material, not ambient depth. They will be cut
  back to the cover and the primary button in hi-fi.

## Next (after the owner picks)

Content section, then hi-fi Mac and iPad frames: library (light and dark),
book detail, reader (sepia page), highlights, first-run, the signature
storyboard, and the icon. iPad gets landscape and portrait, plus the reader
with Pencil highlighting. Then critique rounds, then the before/after.

## Status (2026-12-21)

The owner didn't pick, so **B, Blue hour** went to hi-fi as recommended. It
can still be switched. The hi-fi frames are in `mockup.html`; each frame is
pinned to the AUDIT.md fixes it shows. The renders are in `shots/r1/`. The
scan has no FAILs. The warnings left are type-scale length (17 sizes
app-wide; trimming this is the next polish pass) and three hue families on
the iPad portrait frame.

## Interactive prototype (2026-12-21)

`mockup-2.html` is now the running Blue hour prototype rather than a spec
board. It opens on the Mac library at laptop size; the Preview pill switches
between Mac, iPad landscape and iPad portrait, and Day / Night. An iPad-sized
browser viewport renders the native iPad layout directly (status bar, home
indicator, rail drawer in portrait, touch targets, reader split with Notes).
The prototype is clickable end to end: shelves and collections, search,
import, private unlock, EPUB reader (Aa, highlights, notes, assistant,
review), PDF reader (thumbnails, zoom, selection bar, assistant) and comic
reader (spread, direction, fit, page strip). The original part 2 spec board
is kept at `part2-board.html`.

### Part 2 and motion (2026-12-21)

- `part2-board.html` covers four groups:
  1. Built features: comic, PDF, private/Touch ID, review, import, small sheets.
  2. Edge states: search, no results, a 1,284-book library, a slow PDF, a missing file, Increase Contrast, large text, Reduce Motion.
  3. Interaction states.
  4. Out-of-MVP proposals: focus mode, book detail, collection mosaics, iPad split view, iPhone.
- Renders are in `shots/r2/`. The scan has no FAILs.
- `motion.html` is a working animation of the cover→page zoom on the spring and the warm-edge page turn, with a Reduce Motion version and a 0.25× speed option.
- Shared styles and builders now live in `blue-hour.css` and `blue-hour.js`.
- `mockup-2.html`, `app.js` and `app.css` are a separate interactive prototype added outside these sessions. Not touched here.
