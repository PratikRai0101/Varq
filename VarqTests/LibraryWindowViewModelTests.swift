import Foundation
import LocalAuthentication
import SwiftData
import Testing
@testable import Varq

@MainActor
struct LibraryWindowViewModelTests {
    private struct Setup {
        let window: LibraryWindowViewModel
        let context: ModelContext
        let directory: URL

        func addBook(_ title: String, isPrivate: Bool = false, hasFile: Bool = true) throws -> Book {
            let book = Book(title: title, author: "A", libraryRelativePath: title, contentHash: title, format: .epub, isPrivate: isPrivate)
            context.insert(book)
            if hasFile { try Data(title.utf8).write(to: directory.appendingPathComponent(title)) }
            return book
        }
    }

    private func makeSetup(authentication: LAError? = nil) throws -> Setup {
        let container = try ModelContainer(
            for: Book.self, BookCollection.self, ReadingProgress.self, Highlight.self, ReadingNote.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let window = LibraryWindowViewModel(
            importer: ImportViewModel(importer: ImportService(libraryDirectory: directory)),
            protection: PrivateBookViewModel(),
            privateShelf: PrivateShelfViewModel(makeGate: {
                BiometricGateService(authenticationContext: StubAuthenticationContext(error: authentication))
            }, lockDelay: { 300 }),
            libraryDirectory: directory,
            context: context
        )
        return Setup(window: window, context: context, directory: directory)
    }

    @Test func closingTheImportListForgetsItsErrors() async throws {
        let setup = try makeSetup()
        let broken = setup.directory.appendingPathComponent("broken.epub")
        try Data("broken".utf8).write(to: broken)
        await setup.window.importer.importFiles([broken], into: setup.context)
        setup.window.isImportListPresented = true
        #expect(setup.window.importer.failedCount == 1)
        setup.window.closeImportList()
        #expect(!setup.window.isImportListPresented)
        #expect(setup.window.importer.failedCount == 0)
    }

    @Test func opensAndClosesABookInTheSameWindow() throws {
        let setup = try makeSetup()
        let book = try setup.addBook("One")
        setup.window.reload()
        setup.window.open(book, showingContents: true)
        #expect(setup.window.openBook?.book.id == book.id)
        #expect(setup.window.openBook?.showsContents == true)
        setup.window.closeBook()
        #expect(setup.window.openBook == nil)
    }

    @Test func theMenusActOnTheShelfOnlyWhileItIsInFront() throws {
        let setup = try makeSetup()
        let book = try setup.addBook("One")
        let missing = try setup.addBook("Gone", hasFile: false)
        let window = setup.window
        window.start()
        #expect(window.isShelfInFront)
        #expect(window.bookForNewWindow == nil, "Nothing is picked.")

        window.cursor = missing.id
        #expect(window.bookForNewWindow == nil)
        window.cursor = book.id
        #expect(window.bookForNewWindow?.id == book.id)

        window.open(book)
        #expect(!window.isShelfInFront)
        #expect(window.bookForNewWindow == nil)
        window.exportHighlights()
        guard case let .exportHighlights(exported) = window.sheet else { return #expect(Bool(false), "The export sheet is up.") }
        #expect(exported?.id == book.id)
        #expect(!window.canExportHighlights, "One sheet at a time.")
    }

    @Test func aPrivateBookOpensOnlyAfterUnlockingAndClosesWhenLocked() async throws {
        let setup = try makeSetup()
        let book = try setup.addBook("Secret", isPrivate: true)
        setup.window.reload()
        setup.window.open(book)
        #expect(setup.window.openBook == nil)
        for _ in 0..<50 where setup.window.openBook == nil { await Task.yield() }
        #expect(setup.window.openBook?.book.id == book.id)

        setup.window.privateShelf.lock()
        setup.window.privateShelfChanged()
        #expect(setup.window.openBook == nil)
        #expect(setup.window.library.books.isEmpty)
    }

    @Test func cancellingTouchIDLeavesThePrivateBookClosed() async throws {
        let setup = try makeSetup(authentication: LAError(.userCancel))
        let book = try setup.addBook("Secret", isPrivate: true)
        setup.window.reload()
        setup.window.open(book)
        for _ in 0..<50 { await Task.yield() }
        #expect(setup.window.openBook == nil)
        #expect(setup.window.errorMessage == nil)
    }

    @Test func noticesMissingFiles() throws {
        let setup = try makeSetup()
        let here = try setup.addBook("Here")
        let gone = try setup.addBook("Gone", hasFile: false)
        setup.window.reload()
        #expect(!setup.window.isMissing(here))
        #expect(setup.window.isMissing(gone))
    }

    @Test func filesSeveralBooksAndKeepsHiddenPrivateOnes() throws {
        let setup = try makeSetup()
        let one = try setup.addBook("One")
        let two = try setup.addBook("Two")
        let secret = try setup.addBook("Secret", isPrivate: true)
        setup.window.saveCollection(nil, name: "Pile", books: [secret])
        setup.window.reload()
        let collection = try #require(setup.window.library.collections.first)

        setup.window.toggleSelection(of: one)
        setup.window.toggleSelection(of: two)
        #expect(Set(setup.window.targets(for: one).map(\.id)) == [one.id, two.id])
        #expect(setup.window.file([one.id, two.id], in: collection.id))
        #expect(setup.window.selection.isEmpty)
        #expect(setup.window.library.count(for: .collection(collection.id)) == 2)
        #expect(!setup.window.file([UUID()], in: collection.id))

        // The editor lists only One. Two was taken out; the locked book must survive.
        setup.window.saveCollection(collection, name: "Pile", books: [one])
        #expect(Set((collection.books ?? []).map(\.title)) == ["One", "Secret"])
        setup.window.toggle([one], in: collection)
        #expect((collection.books ?? []).map(\.title) == ["Secret"])
    }

    @Test func deletionNamesWhatGoesWithTheBook() throws {
        let setup = try makeSetup()
        let book = try setup.addBook("Nightjar")
        for index in 0..<4 {
            setup.context.insert(Highlight(locatorData: Data(), selectedText: "\(index)", colorTag: "saffron", book: book))
        }
        setup.context.insert(ReadingNote(anchorData: Data(), body: "n", colorTag: "saffron", book: book))
        try setup.context.save()
        setup.window.reload()
        setup.window.booksToDelete = [book]
        #expect(setup.window.deletionTitle == "Delete “Nightjar”?")
        #expect(setup.window.deletionMessage == "Its 4 highlights and 1 note are deleted too. The original file on your Mac isn't touched.")
        setup.window.confirmDeletion()
        #expect(setup.window.library.allBooks.isEmpty)
        #expect(setup.window.booksToDelete.isEmpty)
    }

    @Test func arrowKeysAndLettersMoveAroundTheShelf() throws {
        let setup = try makeSetup()
        for title in ["Ash", "The Brook", "Birch", "Cedar"] { _ = try setup.addBook(title) }
        setup.window.library.sortOrder = .title
        setup.window.reload()
        setup.window.moveCursor(.right, columns: 3)
        #expect(setup.window.cursorBook?.title == "Ash")
        setup.window.moveCursor(.down, columns: 3)
        #expect(setup.window.cursorBook?.title == "Birch")
        #expect(setup.window.moveCursor(toLetter: "C"))
        #expect(setup.window.cursorBook?.title == "Cedar")
        #expect(!setup.window.moveCursor(toLetter: "Z"))
    }

    @Test func searchResultsOpenFromTheKeyboard() throws {
        let setup = try makeSetup()
        for title in ["Salt", "Salt Road", "Pepper"] { _ = try setup.addBook(title) }
        setup.window.reload()
        setup.window.library.searchText = "salt"
        setup.window.searchChanged()
        let results = setup.window.library.searchResults.books.map(\.id)
        #expect(setup.window.cursor == results[0])
        setup.window.moveSearchCursor(by: 1)
        setup.window.moveSearchCursor(by: 1)
        #expect(setup.window.cursor == results[1])
        setup.window.openSearchCursor()
        #expect(setup.window.openBook?.book.id == results[1])
        setup.window.library.searchText = ""
        setup.window.searchChanged()
        #expect(setup.window.cursor == nil)
    }
}
