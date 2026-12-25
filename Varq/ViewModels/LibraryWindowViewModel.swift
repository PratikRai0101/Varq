import Foundation
import Observation
import SwiftData

/// One library window: what it shows, which book is open in it, and what its menus and buttons do.
@MainActor
@Observable
final class LibraryWindowViewModel {
    enum Sheet: Identifiable {
        case newCollection([Book])
        case editCollection(BookCollection)
        case editDetails(Book)
        case exportHighlights(Book?)
        /// Settings have a window of their own on the Mac.
        #if os(iOS)
        case settings
        #endif

        var id: String {
            switch self {
            case .newCollection: "new-collection"
            case let .editCollection(collection): "collection-\(collection.id)"
            case let .editDetails(book): "details-\(book.id)"
            case .exportHighlights: "export"
            #if os(iOS)
            case .settings: "settings"
            #endif
            }
        }
    }

    struct OpenBook: Identifiable, Equatable {
        let id = UUID()
        let book: Book
        var showsContents = false

        static func == (lhs: OpenBook, rhs: OpenBook) -> Bool { lhs.id == rhs.id }
    }

    let library: LibraryViewModel
    let importer: ImportViewModel
    let protection: PrivateBookViewModel
    let privateShelf: PrivateShelfViewModel
    let libraryDirectory: URL
    private let context: ModelContext
    private let fileService: BookFileService
    private let goalService: ReadingGoalService

    private(set) var missingBookIDs: Set<UUID> = []
    private(set) var week: ReadingWeek
    private(set) var openBook: OpenBook?
    private(set) var fileError: String?
    var sheet: Sheet?
    var booksToDelete: [Book] = []
    var collectionToDelete: BookCollection?
    var isImportListPresented = false
    /// The rail slides over the shelf when an iPad is held upright.
    var isRailOpen = false

    func closeImportList() {
        if !importer.isImporting { importer.dismissImportErrors() }
        isImportListPresented = false
    }
    var isSearchFieldRequested = false
    /// Books picked with ⌘-click, for dragging or filing several at once.
    private(set) var selection: Set<UUID> = []
    /// Where the arrow keys are on the shelf.
    var cursor: UUID?

    init(
        library: LibraryViewModel? = nil,
        importer: ImportViewModel,
        protection: PrivateBookViewModel,
        privateShelf: PrivateShelfViewModel,
        libraryDirectory: URL,
        context: ModelContext,
        fileService: BookFileService = BookFileService(),
        goalService: ReadingGoalService = ReadingGoalService()
    ) {
        self.library = library ?? LibraryViewModel()
        self.importer = importer
        self.protection = protection
        self.privateShelf = privateShelf
        self.libraryDirectory = libraryDirectory
        self.context = context
        self.fileService = fileService
        self.goalService = goalService
        week = goalService.week()
    }

    // MARK: Loading

    func start() {
        protection.recoverInterruptedChanges(using: context, managedLibraryDirectory: libraryDirectory)
        if protection.isRecoveryComplete { reload() }
    }

    func reload() {
        // A failed fetch leaves the shelf as it was; whatever changed it reports its own error.
        try? library.load(using: context)
        library.setPrivateShelfUnlocked(privateShelf.isUnlocked)
        missingBookIDs = fileService.missingBookIDs(among: library.allBooks, in: libraryDirectory)
        week = goalService.week()
        let ids = Set(library.allBooks.map(\.id))
        selection.formIntersection(ids)
        if let cursor, !ids.contains(cursor) { self.cursor = nil }
    }

    /// The goal may have changed in Settings.
    func refreshWeek() {
        let current = goalService.week()
        if current != week { week = current }
    }

    func url(for book: Book) -> URL { libraryDirectory.appendingPathComponent(book.libraryRelativePath) }
    func isMissing(_ book: Book) -> Bool { missingBookIDs.contains(book.id) }

    // MARK: Reading

    func open(_ book: Book, showingContents: Bool = false) {
        selection = []
        guard book.isPrivate, !privateShelf.isUnlocked else {
            openBook = OpenBook(book: book, showsContents: showingContents)
            return
        }
        Task {
            await privateShelf.unlock()
            if privateShelf.isUnlocked { openBook = OpenBook(book: book, showsContents: showingContents) }
        }
    }

    func closeBook() {
        openBook = nil
        reload()
    }

    // MARK: Private

    func unlockPrivateShelf() {
        Task { await privateShelf.unlock() }
    }

    func privateShelfChanged() {
        library.setPrivateShelfUnlocked(privateShelf.isUnlocked)
        guard !privateShelf.isUnlocked else { return }
        selection = []
        if openBook?.book.isPrivate == true { closeBook() }
    }

    func setPrivate(_ isPrivate: Bool, for book: Book) {
        if isPrivate {
            protection.markPrivate(book: book, managedFileURL: url(for: book), using: context)
        } else {
            protection.unmarkPrivate(book: book, managedFileURL: url(for: book), using: context)
        }
        reload()
    }

    // MARK: Adding

    func addBooks() {
        Task {
            importAndReload(await importer.chooseFiles()) { [importer, context] in await importer.importFiles($0, into: context) }
        }
    }

    func addFolder() {
        Task {
            importAndReload(await importer.chooseFiles(allowDirectories: true)) { [importer, context] urls in
                guard let folder = urls.first else { return }
                await importer.importDirectory(folder, into: context)
            }
        }
    }

    func addDropped(_ providers: [NSItemProvider]) -> Bool {
        guard protection.isRecoveryComplete, !providers.isEmpty else { return false }
        let dropped = DroppedFiles(providers)
        importAndReload(providers) { [importer, context] _ in await importer.importDroppedFiles(dropped, into: context) }
        return true
    }

    private func importAndReload<Source>(_ sources: [Source], _ run: @escaping ([Source]) async -> Void) {
        guard !sources.isEmpty else { return }
        isImportListPresented = true
        Task {
            await run(sources)
            reload()
            // Nothing needs attention, so the list gets out of the way by itself.
            guard importer.failedCount == 0 else { return }
            try? await Task.sleep(for: .seconds(VarqMotion.importListLinger))
            if !importer.isImporting, importer.failedCount == 0 { isImportListPresented = false }
        }
    }

    // MARK: Missing files

    func locateFile(for book: Book) {
        Task {
            let picked = await SystemFilePicker.pick(.init(
                types: ImportViewModel.supportedContentTypes, message: "Choose the original file of “\(book.title)”.", prompt: "Restore"
            ))
            if let source = picked.first { await restoreFile(for: book, from: source) }
        }
    }

    func restoreFile(for book: Book, from source: URL) async {
        fileError = nil
        do {
            try await fileService.restore(book, from: source, in: libraryDirectory)
            reload()
        } catch {
            fileError = error.localizedDescription
        }
    }

    // MARK: Editing

    func refreshDetails(of book: Book) {
        Task { await library.refreshMetadata(for: book, managedFileURL: url(for: book), using: context) }
    }

    func saveDetails(of book: Book, title: String, author: String, coverImageData: Data?) {
        library.updateDetails(of: book, title: title, author: author, coverImageData: coverImageData, using: context)
    }

    func saveCollection(_ collection: BookCollection?, name: String, books: [Book]) {
        if let collection {
            // Private books stay in the collection while they are locked, though the editor can't list them.
            let hidden = (collection.books ?? []).filter { $0.isPrivate && !privateShelf.isUnlocked }
            library.updateCollection(collection, name: name, books: hidden + books, using: context)
        } else {
            library.createCollection(named: name, books: books, using: context)
        }
    }

    func toggle(_ books: [Book], in collection: BookCollection) {
        if let book = books.first, books.count == 1, library.isBook(book, in: collection) {
            library.removeBook(book, from: collection, using: context)
        } else {
            library.add(books, to: collection, using: context)
        }
    }

    /// Returns false when nothing was filed, so a drop can bounce back.
    func file(_ ids: [UUID], in collectionID: UUID) -> Bool {
        let books = library.allBooks.filter { ids.contains($0.id) }
        guard !books.isEmpty, let collection = library.collections.first(where: { $0.id == collectionID }) else { return false }
        library.add(books, to: collection, using: context)
        selection = []
        return true
    }

    func confirmCollectionDeletion() {
        if let collectionToDelete { library.deleteCollection(collectionToDelete, using: context) }
        collectionToDelete = nil
    }

    func confirmDeletion() {
        let books = booksToDelete
        booksToDelete = []
        for book in books {
            if openBook?.book.id == book.id { openBook = nil }
            library.deleteBook(book, managedLibraryDirectory: libraryDirectory, using: context)
            if library.isDeletionRecoveryRequired {
                protection.requireDeletionRecovery(library.deletionError ?? "Book deletion needs recovery.")
                return
            }
        }
        reload()
    }

    var deletionTitle: String {
        guard booksToDelete.count == 1, let book = booksToDelete.first else { return "Delete \(booksToDelete.count) books?" }
        return "Delete “\(book.title)”?"
    }

    /// Names what goes with the book, so nobody loses notes by surprise.
    var deletionMessage: String {
        let isOne = booksToDelete.count == 1
        let original = "The original file\(isOne ? "" : "s") on your \(VarqDevice.name) \(isOne ? "isn't" : "aren't") touched."
        guard let marks = annotationSummary(for: booksToDelete) else { return original }
        return "\(isOne ? "Its" : "Their") \(marks.text) \(marks.isOne ? "is" : "are") deleted too. \(original)"
    }

    /// "12 highlights and 3 notes", or nil when nothing is marked.
    func annotationSummary(for books: [Book]) -> (text: String, isOne: Bool)? {
        let highlights = books.reduce(0) { $0 + $1.highlights.count }
        let notes = books.reduce(0) { $0 + $1.notes.count }
        let parts = [
            highlights > 0 ? Self.count(highlights, "highlight") : nil,
            notes > 0 ? Self.count(notes, "note") : nil,
        ].compactMap { $0 }
        return parts.isEmpty ? nil : (parts.joined(separator: " and "), highlights + notes == 1)
    }

    static func count(_ number: Int, _ noun: String) -> String { "\(number) \(noun)\(number == 1 ? "" : "s")" }

    // MARK: Menu bar

    /// Whether the shelf is what the menus act on: no book over it and nothing waiting for an answer.
    var isShelfInFront: Bool {
        protection.isRecoveryComplete && openBook == nil && sheet == nil && booksToDelete.isEmpty && collectionToDelete == nil
    }

    /// The book that File ▸ Open in new window acts on.
    var bookForNewWindow: Book? {
        guard isShelfInFront, let book = cursorBook, !isMissing(book) else { return nil }
        return book
    }

    var canExportHighlights: Bool { protection.isRecoveryComplete && sheet == nil }

    /// Starts with the book in front of the reader.
    func exportHighlights() { sheet = .exportHighlights(openBook?.book ?? cursorBook ?? library.currentBook) }

    // MARK: Errors

    /// One alert covers every action, because only one can fail at a time.
    var errorMessage: String? {
        // Recovery has its own screen, so its message isn't repeated in an alert.
        let protectionError = protection.isRecoveryComplete ? protection.errorMessage : nil
        return protectionError ?? privateShelf.errorMessage ?? library.deletionError ?? library.metadataRefreshError
            ?? library.collectionError ?? library.detailsError ?? fileError
    }

    func clearError() {
        protection.clearError()
        privateShelf.clearError()
        library.clearDeletionError()
        library.clearMetadataRefreshError()
        library.clearCollectionError()
        library.clearDetailsError()
        fileError = nil
    }

    // MARK: Selection

    func toggleSelection(of book: Book) {
        if selection.remove(book.id) == nil { selection.insert(book.id) }
        cursor = book.id
    }

    func clearSelection() { selection = [] }

    /// The books an action on this card applies to: the whole selection when the card is part of it.
    func targets(for book: Book) -> [Book] {
        guard selection.contains(book.id), selection.count > 1 else { return [book] }
        return library.books.filter { selection.contains($0.id) }
    }

    /// Up and down through search results, from the search field.
    func moveSearchCursor(by step: Int) {
        let ids = library.searchResults.books.map(\.id)
        guard !ids.isEmpty else { return cursor = nil }
        guard let index = cursor.flatMap(ids.firstIndex(of:)) else { return cursor = ids[0] }
        cursor = ids[min(max(index + step, 0), ids.count - 1)]
    }

    func searchChanged() { cursor = library.isSearching ? library.searchResults.books.first?.id : nil }

    func openSearchCursor() {
        if let book = library.searchResults.books.first(where: { $0.id == cursor }) { open(book) }
    }

    var cursorBook: Book? { cursor.flatMap { id in library.books.first { $0.id == id } } }

    func moveCursor(_ move: ShelfGrid.Move, columns: Int) {
        let groups = library.sections.isEmpty ? [library.shelfBooks] : library.sections.map(\.books)
        cursor = ShelfGrid(groups: groups.map { $0.map(\.id) }, columns: columns).book(move, from: cursor)
    }

    /// Typing a letter goes to the first book filed under it.
    func moveCursor(toLetter letter: String) -> Bool {
        guard let book = library.sections.first(where: { $0.letter == letter })?.books.first
            ?? library.shelfBooks.first(where: { LibrarySortKey.letter(for: LibrarySortKey.title($0.title)) == letter })
        else { return false }
        cursor = book.id
        return true
    }
}
