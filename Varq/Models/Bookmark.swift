import Foundation
import SwiftData

/// A page the reader wants to find again.
@Model
final class Bookmark {
    var id: UUID
    /// The page of a PDF or comic, or the chapter of an EPUB.
    var spineIndex: Int
    /// Where the page's text started in its chapter. EPUB pages move with the text size, and this finds the page again.
    var textOffset: Int
    /// The first words on the page, when it has any.
    var snippet: String?
    var dateCreated: Date
    var book: Book?

    init(id: UUID = UUID(), spineIndex: Int, textOffset: Int = 0, snippet: String? = nil, dateCreated: Date = .now, book: Book? = nil) {
        self.id = id
        self.spineIndex = spineIndex
        self.textOffset = textOffset
        self.snippet = snippet
        self.dateCreated = dateCreated
        self.book = book
    }
}
