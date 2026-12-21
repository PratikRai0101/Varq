import Foundation
import Testing
@testable import Varq

@MainActor
struct HighlightMarkdownTests {
    @Test func putsEachNoteUnderItsPassageInReadingOrder() throws {
        let book = Book(title: "The Salt Road", author: "A", libraryRelativePath: "a", contentHash: "a", format: .epub)
        let late = try anchor("Later words", chapter: 4)
        let early = try anchor("Early words", chapter: 1)
        book.highlights = [
            Highlight(locatorData: try JSONEncoder().encode(late), selectedText: "Later words", colorTag: HighlightColorTag.highlightPink.rawValue),
            Highlight(locatorData: try JSONEncoder().encode(early), selectedText: "Early words", colorTag: HighlightColorTag.highlightYellow.rawValue),
        ]
        book.notes = [ReadingNote(
            anchorData: try JSONEncoder().encode(ReadingNoteAnchor(textSelection: late)),
            selectedText: "Later words", body: "Look again", colorTag: HighlightColorTag.highlightPink.rawValue
        )]

        #expect(HighlightMarkdown.text(for: book) == """
        # The Salt Road

        > Early words
        — #yellow

        > Later words
        — #pink

        Look again
        """)
    }

    @Test func givesThePageOfAPDFNote() throws {
        let book = Book(title: "Report", author: "A", libraryRelativePath: "a", contentHash: "a", format: .pdf)
        let page = ReadingNoteAnchor(pageLocator: try BookLocator(format: .pdf, spineIndex: 11, progression: 0))
        book.notes = [ReadingNote(anchorData: try JSONEncoder().encode(page), body: "Check this table", colorTag: HighlightColorTag.saffron.rawValue)]
        #expect(HighlightMarkdown.text(for: book) == "# Report\n\n— p. 12 · #saffron\n\nCheck this table")
    }

    @Test func keepsMarksWhosePlaceCannotBeRead() {
        let book = Book(title: "Old", author: "A", libraryRelativePath: "a", contentHash: "a", format: .epub)
        book.highlights = [Highlight(locatorData: Data(), selectedText: "Two\nlines", note: "Kept", colorTag: "gone")]
        #expect(HighlightMarkdown.text(for: book) == "# Old\n\n> Two\n> lines\n\nKept")
    }

    private func anchor(_ quote: String, chapter: Int) throws -> TextHighlightAnchor {
        try TextHighlightAnchor(
            locator: BookLocator(format: .epub, spineIndex: chapter, resourceHref: "c.xhtml", progression: 0),
            startOffset: 5, endOffset: 5 + quote.utf16.count, quote: TextQuoteSelector(exact: quote)
        )
    }
}
