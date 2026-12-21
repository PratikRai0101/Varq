import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class LibraryViewModel {
    enum SortOrder: String, CaseIterable {
        case title
        case author
        case dateAdded
        case recentlyRead

        var displayName: String {
            switch self {
            case .title: "Title A–Z"
            case .author: "Author A–Z"
            case .dateAdded: "Date added"
            case .recentlyRead: "Recently read"
            }
        }

        var symbolName: String {
            switch self {
            case .title: "textformat"
            case .author: "person"
            case .dateAdded: "calendar"
            case .recentlyRead: "clock.arrow.circlepath"
            }
        }
    }

    private let saveChanges: (ModelContext) throws -> Void
    private let deletionService: BookDeletionService

    init(
        deletionService: BookDeletionService? = nil,
        saveChanges: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) {
        self.deletionService = deletionService ?? BookDeletionService()
        self.saveChanges = saveChanges
    }

    private(set) var deletionError: String?
    private(set) var isDeletionRecoveryRequired = false
    private(set) var metadataRefreshError: String?
    private(set) var collectionError: String?
    private(set) var detailsError: String?
    /// The current shelf in its current order, without private books while they are locked.
    private(set) var books: [Book] = []
    private(set) var allBooks: [Book] = []
    private(set) var collections: [BookCollection] = []
    /// Letters for the current order. Empty when books are ordered by date.
    private(set) var sections: [LibrarySection] = []
    private(set) var searchResults = LibrarySearchResults()
    private(set) var isPrivateShelfUnlocked = false
    private var counts: [LibraryShelf: Int] = [:]
    var sortOrder: SortOrder = .recentlyRead {
        didSet { refresh() }
    }
    var shelf: LibraryShelf = .all {
        didSet { refresh() }
    }
    var searchText = "" {
        didSet { searchResults = search(for: searchText) }
    }

    var isSearching: Bool { !searchText.trimmingCharacters(in: .whitespaces).isEmpty }
    var isPrivateShelfLocked: Bool { shelf == .privateBooks && !isPrivateShelfUnlocked }

    /// The book to carry on with: the last one read that isn't finished.
    var currentBook: Book? {
        let started = books.filter { $0.readingProgress != nil && !$0.isFinished }
        return started.max { $0.lastReadDate < $1.lastReadDate }
    }

    /// The sky only fits a shelf in reading order. Any other order wants the room for books.
    var showsHero: Bool { shelf == .all && sortOrder == .recentlyRead && currentBook != nil }

    /// Books under the hero, which already shows the current one.
    var shelfBooks: [Book] {
        guard showsHero, let currentBook else { return books }
        return books.filter { $0.id != currentBook.id }
    }

    func count(for shelf: LibraryShelf) -> Int { counts[shelf] ?? 0 }

    func title(for shelf: LibraryShelf) -> String {
        switch shelf {
        case .all: "All books"
        case .reading: "Reading"
        case .notStarted: "Not started"
        case .finished: "Finished"
        case .privateBooks: "Private"
        case let .collection(id): collections.first { $0.id == id }?.name ?? "Collection"
        }
    }

    /// Private books join the other shelves only while they are unlocked.
    func setPrivateShelfUnlocked(_ isUnlocked: Bool) {
        guard isUnlocked != isPrivateShelfUnlocked else { return }
        isPrivateShelfUnlocked = isUnlocked
        refresh()
    }

    func deleteBook(_ book: Book, managedLibraryDirectory: URL, using context: ModelContext) {
        deletionError = nil
        let deletionContext = ModelContext(context.container)
        deletionContext.autosaveEnabled = false
        do {
            // Persist pending reading artifacts before deleting in an isolated context.
            if context.hasChanges { try saveChanges(context) }
            let persistedBooks = try deletionContext.fetch(FetchDescriptor<Book>())
            guard let target = persistedBooks.first(where: { $0.id == book.id }),
                  persistedBooks.filter({ $0.id == book.id }).count == 1,
                  target.libraryRelativePath == book.libraryRelativePath,
                  !persistedBooks.contains(where: { $0.id != book.id && $0.libraryRelativePath == target.libraryRelativePath }) else {
                throw BookDeletionError.invalidJournal
            }
            let record = try deletionService.stage(bookID: target.id, fileName: target.libraryRelativePath, isPrivate: target.isPrivate, in: managedLibraryDirectory)
            deletionContext.delete(target)
            do {
                try saveChanges(deletionContext)
            } catch {
                let saveError = error
                // Autosave is disabled; discard this deletion-only context on failure.
                do { try deletionService.restore(record, in: managedLibraryDirectory) }
                catch { throw BookDeletionError.rollbackFailed(operation: saveError, rollback: error) }
                throw saveError
            }
            do { try deletionService.complete(record, in: managedLibraryDirectory) }
            catch { throw BookDeletionError.cleanupFailed(error) }
            try load(using: context)
            isDeletionRecoveryRequired = false
        } catch {
            deletionError = error.localizedDescription
            do { isDeletionRecoveryRequired = !(try deletionService.pendingRecords(in: managedLibraryDirectory)).isEmpty }
            catch { isDeletionRecoveryRequired = true }
        }
    }

    func clearDeletionError() {
        deletionError = nil
    }

    func clearMetadataRefreshError() {
        metadataRefreshError = nil
    }

    func refreshMetadata(for book: Book, managedFileURL: URL, using context: ModelContext) async {
        metadataRefreshError = nil
        do {
            guard !book.isPrivate else { throw LibraryMetadataRefreshError.privateBook }
            let metadata: (title: String, author: String, coverImageData: Data?)
            switch book.format {
            case .pdf:
                let pdf = try await PDFParserService().parse(at: managedFileURL, fallbackTitle: book.title)
                metadata = (pdf.title, pdf.author, pdf.coverImageData)
            case .epub:
                let epub = try await EpubParserService().parse(at: managedFileURL)
                metadata = (epub.title, epub.author, epub.coverImageData)
            case .cbz, .cbr:
                throw LibraryMetadataRefreshError.unsupportedFormat
            }
            // Protection can change while the parser actor is running.
            guard !book.isPrivate else { throw LibraryMetadataRefreshError.privateBook }
            let original = (title: book.title, author: book.author, coverImageData: book.coverImageData)
            book.title = metadata.title
            book.author = metadata.author
            book.coverImageData = metadata.coverImageData
            do {
                try saveChanges(context)
            } catch {
                // Restore only this refresh's fields, not unrelated context edits.
                book.title = original.title
                book.author = original.author
                book.coverImageData = original.coverImageData
                throw error
            }
            try load(using: context)
        } catch {
            metadataRefreshError = error.localizedDescription
        }
    }

    func load(using context: ModelContext) throws {
        allBooks = try context.fetch(FetchDescriptor<Book>())
        collections = try context.fetch(
            FetchDescriptor<BookCollection>(sortBy: [SortDescriptor(\BookCollection.dateCreated)])
        ).filter { !$0.isReplacedByShelf }
        if case let .collection(id) = shelf, !collections.contains(where: { $0.id == id }) {
            shelf = .all
        }
        refresh()
    }

    // MARK: Collections

    func add(_ booksToAdd: [Book], to collection: BookCollection, using context: ModelContext) {
        let current = collection.books ?? []
        let new = booksToAdd.filter { book in !current.contains { $0.id == book.id } }
        guard !new.isEmpty else { return }
        saveCollections(using: context) { collection.books = current + new }
    }

    func removeBook(_ book: Book, from collection: BookCollection, using context: ModelContext) {
        saveCollections(using: context) { collection.books?.removeAll { $0.id == book.id } }
    }

    func isBook(_ book: Book, in collection: BookCollection) -> Bool {
        collection.books?.contains { $0.id == book.id } ?? false
    }

    @discardableResult
    func createCollection(named name: String, books: [Book] = [], using context: ModelContext) -> BookCollection? {
        guard let name = collectionName(name) else { return nil }
        let collection = BookCollection(name: name)
        saveCollections(using: context) {
            context.insert(collection)
            collection.books = books
        }
        return collectionError == nil ? collection : nil
    }

    func updateCollection(_ collection: BookCollection, name: String, books: [Book], using context: ModelContext) {
        guard let name = collectionName(name) else { return }
        saveCollections(using: context) {
            collection.name = name
            collection.books = books
            // A renamed starter collection is the reader's own from now on.
            collection.isDefault = false
        }
    }

    func deleteCollection(_ collection: BookCollection, using context: ModelContext) {
        saveCollections(using: context) { context.delete(collection) }
    }

    func clearCollectionError() { collectionError = nil }

    private func collectionName(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func saveCollections(using context: ModelContext, _ change: () -> Void) {
        collectionError = nil
        do {
            change()
            try saveChanges(context)
            try load(using: context)
        } catch {
            collectionError = "Varq could not save this collection. \(error.localizedDescription)"
        }
    }

    // MARK: Details

    func updateDetails(of book: Book, title: String, author: String, coverImageData: Data?, using context: ModelContext) {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let author = author.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        detailsError = nil
        let original = (title: book.title, author: book.author, coverImageData: book.coverImageData)
        book.title = title
        book.author = author.isEmpty ? Book.unknownAuthor : author
        book.coverImageData = coverImageData
        do {
            try saveChanges(context)
            try load(using: context)
        } catch {
            book.title = original.title
            book.author = original.author
            book.coverImageData = original.coverImageData
            detailsError = "Varq could not save these details. \(error.localizedDescription)"
        }
    }

    func clearDetailsError() { detailsError = nil }

    // MARK: Order

    private func refresh() {
        let visible = allBooks.filter { isPrivateShelfUnlocked || !$0.isPrivate }
        counts = [
            .all: visible.count,
            .reading: visible.count { $0.readingState == .reading },
            .notStarted: visible.count { $0.readingState == .notStarted },
            .finished: visible.count { $0.readingState == .finished },
            // Private keeps its count: the shelf says how much it holds, never what.
            .privateBooks: allBooks.count { $0.isPrivate },
        ]
        for collection in collections {
            let ids = Set((collection.books ?? []).map(\.id))
            counts[.collection(collection.id)] = visible.count { ids.contains($0.id) }
        }

        let onShelf = switch shelf {
        case .all: visible
        case .reading: visible.filter { $0.readingState == .reading }
        case .notStarted: visible.filter { $0.readingState == .notStarted }
        case .finished: visible.filter { $0.readingState == .finished }
        case .privateBooks: visible.filter(\.isPrivate)
        case let .collection(id):
            visible.filter { book in book.collections?.contains { $0.id == id } ?? false }
        }
        books = sorted(onShelf)
        sections = makeSections(from: books)
        searchResults = search(for: searchText)
    }

    private func sorted(_ books: [Book]) -> [Book] {
        switch sortOrder {
        case .title, .author:
            let keyed = books.map { (key: sortKey(for: $0), book: $0) }
            return keyed.sorted { first, second in
                let isFirstUnlettered = LibrarySortKey.letter(for: first.key) == "#"
                let isSecondUnlettered = LibrarySortKey.letter(for: second.key) == "#"
                guard isFirstUnlettered == isSecondUnlettered else { return isSecondUnlettered }
                return first.key.localizedStandardCompare(second.key) == .orderedAscending
            }.map(\.book)
        case .dateAdded:
            return books.sorted { $0.dateAdded > $1.dateAdded }
        case .recentlyRead:
            // Unread books follow in the order they arrived.
            return books.sorted { ($0.lastReadDate, $0.dateAdded) > ($1.lastReadDate, $1.dateAdded) }
        }
    }

    private func sortKey(for book: Book) -> String {
        sortOrder == .author ? LibrarySortKey.author(book.author) : LibrarySortKey.title(book.title)
    }

    private func makeSections(from books: [Book]) -> [LibrarySection] {
        guard sortOrder == .title || sortOrder == .author else { return [] }
        var sections: [LibrarySection] = []
        for book in books {
            let letter = LibrarySortKey.letter(for: sortKey(for: book))
            if let last = sections.last, last.letter == letter {
                sections[sections.count - 1] = LibrarySection(letter: letter, books: last.books + [book])
            } else {
                sections.append(LibrarySection(letter: letter, books: [book]))
            }
        }
        return sections
    }

    // MARK: Search

    private func search(for text: String) -> LibrarySearchResults {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return LibrarySearchResults() }
        var results = LibrarySearchResults()
        for book in allBooks.sorted(by: { ($0.lastReadDate, $0.dateAdded) > ($1.lastReadDate, $1.dateAdded) }) {
            let matchesTitle = book.title.localizedStandardContains(query)
            guard matchesTitle || book.author.localizedStandardContains(query) else { continue }
            if book.isPrivate, !isPrivateShelfUnlocked {
                results.hiddenPrivateCount += 1
            } else if matchesTitle {
                results.titles.append(book)
            } else {
                results.authors.append(book)
            }
        }
        return results
    }
}

enum LibraryMetadataRefreshError: LocalizedError {
    case unsupportedFormat
    case privateBook

    var errorDescription: String? {
        switch self {
        case .unsupportedFormat: "Metadata refresh is supported for EPUB and PDF books only."
        case .privateBook: "Unmark this book as private before refreshing its metadata."
        }
    }
}
