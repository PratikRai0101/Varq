import Foundation
import SwiftData

@Model
final class Book {
    var id: UUID
    var title: String
    var author: String
    var coverImageData: Data?
    var libraryRelativePath: String
    var contentHash: String
    var formatRawValue: String
    var dateAdded: Date
    var isPrivate: Bool
    /// Page tone, type and layout chosen for this book. Nil until something is changed in its reader.
    var readingAppearanceData: Data?

    @Relationship(deleteRule: .cascade, inverse: \ReadingProgress.book)
    var readingProgress: ReadingProgress?

    @Relationship(deleteRule: .cascade, inverse: \Highlight.book)
    var highlights: [Highlight]

    @Relationship(deleteRule: .cascade, inverse: \ReadingNote.book)
    var notes: [ReadingNote]

    @Relationship(deleteRule: .cascade, inverse: \PageDrawing.book)
    var drawings: [PageDrawing] = []

    @Relationship(deleteRule: .cascade, inverse: \NotePage.book)
    var notePages: [NotePage] = []

    @Relationship(deleteRule: .cascade, inverse: \Bookmark.book)
    var bookmarks: [Bookmark] = []

    var collections: [BookCollection]?

    var format: BookFormat {
        get { BookFormat(rawValue: formatRawValue) ?? .epub }
        set { formatRawValue = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        title: String,
        author: String,
        coverImageData: Data? = nil,
        libraryRelativePath: String,
        contentHash: String,
        format: BookFormat,
        dateAdded: Date = .now,
        isPrivate: Bool = false
    ) {
        self.id = id
        self.title = title
        self.author = author
        self.coverImageData = coverImageData
        self.libraryRelativePath = libraryRelativePath
        self.contentHash = contentHash
        self.formatRawValue = format.rawValue
        self.dateAdded = dateAdded
        self.isPrivate = isPrivate
        self.readingProgress = nil
        self.highlights = []
        self.notes = []
    }
}

extension Book {
    static let unknownAuthor = "Unknown Author"

    enum ReadingState {
        case notStarted
        case reading
        case finished
    }

    var readingState: ReadingState {
        guard let readingProgress else { return .notStarted }
        // The last page of a spread can stop just short of the end.
        return readingProgress.percentComplete >= 0.995 ? .finished : .reading
    }

    var isFinished: Bool { readingState == .finished }
    var lastReadDate: Date { readingProgress?.lastReadDate ?? .distantPast }
    var hasUnknownAuthor: Bool {
        author.isEmpty || author.caseInsensitiveCompare(Self.unknownAuthor) == .orderedSame
    }
}
