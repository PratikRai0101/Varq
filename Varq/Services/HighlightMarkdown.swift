import Foundation

/// A book's highlights and notes as Markdown, in reading order, each note under the passage it is about.
@MainActor
enum HighlightMarkdown {
    static func text(for book: Book) -> String {
        (["# \(book.title)"] + passages(of: book)).joined(separator: "\n\n")
    }

    private static func passages(of book: Book) -> [String] {
        let annotations = ReaderAnnotations(
            highlights: book.highlights, notes: book.notes,
            // Only PDFs and comics have pages that stay the same in every window.
            page: { $0.locator.format == .epub ? nil : $0.locator.spineIndex + 1 },
            chapter: { _, _ in nil }
        )
        let placed = (annotations.highlights + annotations.notes.filter { $0.highlight == nil })
            .sorted(by: ReaderAnnotation.isEarlier)
        // Marks whose place can't be read are still the reader's words, so they go last instead of missing.
        let shownIDs = Set(placed.flatMap { [$0.highlight?.id, $0.note?.id].compactMap { $0 } })
        let lostHighlights = book.highlights.filter { !shownIDs.contains($0.id) }.sorted { $0.dateCreated < $1.dateCreated }
        let lostNotes = book.notes.filter { !shownIDs.contains($0.id) }.sorted { $0.dateCreated < $1.dateCreated }
        return placed.map { passage(quote: $0.quote, page: $0.page, color: $0.color, note: $0.noteText) }
            + lostHighlights.map { passage(quote: $0.selectedText, page: nil, color: HighlightColorTag(rawValue: $0.colorTag), note: $0.note) }
            + lostNotes.map { passage(quote: $0.selectedText, page: nil, color: HighlightColorTag(rawValue: $0.colorTag), note: $0.body) }
    }

    private static func passage(quote: String?, page: Int?, color: HighlightColorTag?, note: String?) -> String {
        let source = [page.map { "p. \($0)" }, color.map { "#\($0.displayName.lowercased())" }].compactMap { $0 }.joined(separator: " · ")
        let quoted = quote.map { "> " + $0.replacingOccurrences(of: "\n", with: "\n> ") }
        return [
            [quoted, source.isEmpty ? nil : "— \(source)"].compactMap { $0 }.joined(separator: "\n"),
            note ?? "",
        ].filter { !$0.isEmpty }.joined(separator: "\n\n")
    }
}
