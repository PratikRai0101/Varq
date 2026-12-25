# Store page writing beside the book

**Status:** Accepted (2026-12-25). The owner asked for handwriting on the page.

## Decision

The iPad app lets the reader write on EPUB, PDF and comic pages with PencilKit. `PageDrawing` stores each page's strokes in SwiftData, and the book file is never changed.

- **PDF and comics** key a drawing by page number.
- **EPUB** keys it by chapter and the text offset at the top of the column, because page numbers change with the text size.
- Strokes are stored in page units (a page is 768 units wide), so they scale with the page. Writing that runs off a page's edge is kept.
- Fingers write until a Pencil has been seen; swiping then takes two fingers. After that the Pencil writes and one finger turns pages.

## Limits

- When the text size, margins or orientation change, EPUB writing stays with the page that holds its first words, but its strokes don't follow each line.
- The Mac stores drawings but doesn't show them. Exports leave them out.
- Drawings of private books are stored like their notes and highlights: in the app's database, not in the encrypted book file.

## Considered options

- PDF ink annotations: rejected because they change the book file and don't exist for EPUB or comics.
- Attaching each stroke to the nearest word: rejected for now because it would tear apart margin notes and drawings when the text reflows.
