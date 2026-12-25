# Keep a notebook with each book

**Status:** Accepted (2026-12-25). The owner asked for blank note pages.

## Decision

Each book has its own note pages, stored as `NotePage` in SwiftData and deleted with the book. The iPad app shows and edits them.

- Every page is 768 × 1024 units and scales to the width of the screen, so writing looks the same on every iPad.
- Pages stay in the order they were added. Each remembers the page of the book it was added from, the way `PageDrawing` does.
- A page that is left without writing is removed.

## Limits

- Note pages can't be reordered, typed on or exported yet, and the Mac stores them without showing them.
- Like other notes, those of private books are kept in the app's database, not in the encrypted book file.

## Considered options

- One notebook for the whole library: rejected because the notes would lose their book.
- Inserting blank pages between the book's own pages: rejected because EPUB pages move with the text size, and page numbers would stop matching.
