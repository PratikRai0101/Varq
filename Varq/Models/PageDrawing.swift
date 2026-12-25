import Foundation
import SwiftData

/// Handwriting on one page. Kept beside the book, so the book's own file never changes.
@Model
final class PageDrawing {
    var id: UUID
    /// The page of a PDF or comic, or the chapter of an EPUB.
    var spineIndex: Int
    /// Where the page's text starts in its chapter. EPUB pages move with the text size, and this finds the page again.
    var textOffset: Int
    /// A PencilKit drawing, measured in units of the page's width. See `PageInkService`.
    var drawingData: Data
    var dateModified: Date
    var book: Book?

    init(id: UUID = UUID(), spineIndex: Int, textOffset: Int = 0, drawingData: Data, dateModified: Date = .now, book: Book? = nil) {
        self.id = id
        self.spineIndex = spineIndex
        self.textOffset = textOffset
        self.drawingData = drawingData
        self.dateModified = dateModified
        self.book = book
    }
}
