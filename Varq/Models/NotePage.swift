import Foundation
import SwiftData

/// A blank page the reader writes on, kept in the book's notebook.
@Model
final class NotePage {
    var id: UUID
    var paperRawValue: String
    /// A PencilKit drawing on a page of `NotePaper.pageSize`. Empty until something is written.
    var drawingData: Data
    /// The page of the book it was added from, the way `PageDrawing` keeps it.
    var spineIndex: Int
    var textOffset: Int
    var dateCreated: Date
    var dateModified: Date
    var book: Book?

    var paper: NotePaper {
        get { NotePaper(rawValue: paperRawValue) ?? .plain }
        set { paperRawValue = newValue.rawValue }
    }

    init(
        id: UUID = UUID(), paper: NotePaper, drawingData: Data = Data(), spineIndex: Int = 0, textOffset: Int = 0,
        dateCreated: Date = .now, book: Book? = nil
    ) {
        self.id = id
        paperRawValue = paper.rawValue
        self.drawingData = drawingData
        self.spineIndex = spineIndex
        self.textOffset = textOffset
        self.dateCreated = dateCreated
        dateModified = dateCreated
        self.book = book
    }
}
