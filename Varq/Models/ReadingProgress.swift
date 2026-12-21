import Foundation
import SwiftData

@Model
final class ReadingProgress {
    var id: UUID
    var locatorData: Data
    var lastReadDate: Date
    var percentComplete: Double
    /// Where the reader was, in the words the library uses. Nil until the book is opened again.
    var currentPage: Int?
    var pageCount: Int?
    var chapterTitle: String?
    /// Time spent turning pages forward and how much of the book that covered.
    var secondsRead: Double?
    var progressRead: Double?
    var book: Book?

    init(
        id: UUID = UUID(),
        locatorData: Data,
        lastReadDate: Date = .now,
        percentComplete: Double = 0,
        book: Book? = nil
    ) {
        self.id = id
        self.locatorData = locatorData
        self.lastReadDate = lastReadDate
        self.percentComplete = percentComplete
        self.book = book
    }
}
