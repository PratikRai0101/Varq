# Critique — Varq, The Lending Room

**Method note.** The skill wants a *fresh* critic — a separate agent that sees only
the rendered PNGs. This harness has no sub-agent tool, so the critique below is the
designer scoring their own work, deliberately harder than feels fair, using
`references/critique.md`. It is a known weaker signal than a fresh pair of eyes.
Every judgement cites something visible in a named PNG.

## Scoring history

| # | Line | R1 (explore + first mockup) | R2 | R3 | Final (2×) |
|---|---|---|---|---|---|
| 1 | Concept on the pixel | 4 | 4 | 5 | 5 |
| 2 | Not the category average | 5 | 5 | 5 | 5 |
| 3 | Not this skill's average | 4 | 4 | 5 | 5 |
| 4 | Hierarchy | 4 | 4 | 4 | 4 |
| 5 | Typography | 3 | 3 | 4 | 4 |
| 6 | Colour | 4 | 4 | 5 | 5 |
| 7 | Richness | 4 | 4 | 4 | 4 |
| 8 | Rhythm and space | 3 | 3 | 4 | 4 |
| 9 | Craft details | 3 | 3 | 4 | 4 |
| 10 | Native fluency | 4 | 4 | 4 | 4 |
| 11 | Signature | 4 | 4 | 4 | 4 |
| 12 | The feature test | 3 | 4 | 4 | 4 |
| 13 | Fidelity (redesign) | 3 | 3 | 4 | 4 |

**Final: no line below 3; twelve of thirteen at 4 or above.** Done by the stop rule.

## What each round fixed

**R1 — first render.** Scan FAILs: contrast below WCAG (rail counts, passage
chapter, quote refs, reader running head), 20 app-wide text sizes, a clipped
caption in the signature frame, and a cap text over cover art below contrast.
Covers showed motifs running under titles.

**R2 — contrast and scale.** Darkened the sepia running head to `#705727`, the
light-mode `ink-3` to `#5F5769`, and the tinted `ink-3` to `#95B0A3`; gave the
signature caption a scrim; consolidated to the 8-step scale (46/34/28/16.5/15/13/12/11).
Added a title band to the cover generator.

**R3 — craft.** Fixed the reader's hard-edged lamp seam (full-bleed radial);
repositioned the signature's turn frame so the cover is no longer cut; filled the
sparse highlights screen with a second chapter group. Scan: **no FAILs**.

**Final — the one dead-space defect.** `book-detail` had an empty lower third.
Filled it with a reading-history strip (started/finished/sessions/4h 51m) and the
export action. Re-shot at 2×.

## Five changes that would raise the lowest lines most

1. **Hierarchy on the reader (score 4).** The page is the hero but the largest
   text is the 28pt chapter title; the sepia plate carries the weight visually.
   Consider giving the folio/heading more presence, or accept the quiet page.
2. **Show the `Aa` appearance popover (Craft / Native fluency).** Typography
   controls are a kept feature; showing them as one frozen frame would prove it.
3. **Validate the signature in motion.** A static storyboard is a promise. Build
   the shelf-pull as a working HTML prototype or a SwiftUI `PhaseAnimator` and
   time it against `.spring(response: 0.42, dampingFraction: 0.84)`.
4. **Cover motif clearance.** A couple of motifs (`A Grammar of Small Machines`,
   `Notes on a Monsoon`) sit close to their titles even after the band. Widen the
   band offset for bottom-laid titles.
5. **Real device pass.** Glass, hover states and the zoom transition can't be
   judged from a PNG. Run the tokens in the simulator and compare.

## Post-final: both modes

The owner asked for every screen in both light and dark. Rather than redraw each
screen, `mockup.html` renders the dark screens once and clones them with the
ground class swapped (`.room` → `.day`, `.tinted` → `.tinted-day`), so the two
modes cannot drift. Shared surfaces were made mode-aware: the reader lamp, the
first-run lamp, the signature frame/shelf/caption, and the cover shadows all read
from tokens.

Two light-only contrast FAILs surfaced and were fixed: the highlights chapter
eyebrow and the signature step labels were still using the light fill value
`#B5502A` (4.2–4.3:1) instead of the lighter mode's accent-ink `#9A3E1E`. After
the fix the **full 13-frame set scans with 0 FAILs** and the same 8-step app-wide
type scale. The light modes were checked by eye and are designs in their own
right — pale green-washed detail paper, terracotta buttons, soft shadows — not
dark inverted.

Rubric effect: line 6 **Colour** holds at **5** (both modes designed, not
inverted); line 9 **Craft** holds at **4**; the redraw added no new weak line.

## Warnings answered (not fixed, deliberate)

- **"Em dash in visible copy."** Both instances are verbatim literary passages
  from the demo books, not UI copy. The app's own strings carry no em dashes.
- **"13 / 11 elements cast shadows."** Each shadow belongs to a *cover plate* —
  a physical object in the room — not to a UI tile. The chrome itself is flat;
  depth comes from the one lamp and the glass bar.
- **"Three saturated hue families" on highlights (24°, 264°).** The violet is a
  user-chosen highlight colour; per the existing design system, highlight colours
  are content, not chrome. The UI accent remains one hue.

## Declined asks

None — no external critic to decline. The three points under "Warnings answered"
would be the likely asks from a fresh critic and are declined with reasons here.

## Not verified

- Real-device feel: hover, trackpad page turns and the zoom transition.
- Motion timing: springs cannot be judged from stills.
- Fonts: New York renders here through the macOS system font files; a non-Mac
  machine would substitute Georgia and change the look.
- Settings and the Touch ID unlock were not designed this round.
