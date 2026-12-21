import Foundation
import SwiftData
import Testing
@testable import Varq

@MainActor
struct LibraryShelfTests {
    private func makeContext() throws -> ModelContext {
        ModelContext(try ModelContainer(
            for: Book.self, BookCollection.self, ReadingProgress.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        ))
    }

    @discardableResult
    private func addBook(
        _ title: String,
        by author: String = "Someone",
        progress: Double? = nil,
        read: TimeInterval = 0,
        isPrivate: Bool = false,
        in context: ModelContext
    ) -> Book {
        let book = Book(title: title, author: author, libraryRelativePath: title, contentHash: title, format: .epub, isPrivate: isPrivate)
        context.insert(book)
        if let progress {
            context.insert(ReadingProgress(
                locatorData: Data(), lastReadDate: Date(timeIntervalSince1970: read), percentComplete: progress, book: book
            ))
        }
        return book
    }

    @Test func shelvesFollowReadingProgress() throws {
        let context = try makeContext()
        addBook("Reading", progress: 0.4, in: context)
        addBook("Unread", in: context)
        addBook("Done", progress: 0.998, in: context)
        try context.save()
        let viewModel = LibraryViewModel()
        try viewModel.load(using: context)

        #expect(LibraryShelf.automatic.map(viewModel.count(for:)) == [3, 1, 1, 1])
        viewModel.shelf = .reading
        #expect(viewModel.books.map(\.title) == ["Reading"])
        viewModel.shelf = .finished
        #expect(viewModel.books.map(\.title) == ["Done"])
        viewModel.shelf = .notStarted
        #expect(viewModel.books.map(\.title) == ["Unread"])
    }

    @Test func aNewLibraryStartsWithoutCollectionsAndOldShelvesStayHidden() throws {
        let context = try makeContext()
        let viewModel = LibraryViewModel()
        try viewModel.load(using: context)
        #expect(viewModel.collections.isEmpty)

        context.insert(BookCollection(name: "Finished", isDefault: true))
        context.insert(BookCollection(name: "Favorites", isDefault: true, dateCreated: .distantPast))
        context.insert(BookCollection(name: "Finished", isDefault: false))
        try context.save()
        try viewModel.load(using: context)
        #expect(viewModel.collections.map(\.name) == ["Favorites", "Finished"])
        #expect(try context.fetchCount(FetchDescriptor<BookCollection>()) == 3)
    }

    @Test func theHeroIsTheLastUnfinishedBookAndLeavesTheShelf() throws {
        let context = try makeContext()
        addBook("Older", progress: 0.2, read: 10, in: context)
        addBook("Current", progress: 0.6, read: 20, in: context)
        addBook("Finished later", progress: 1, read: 30, in: context)
        try context.save()
        let viewModel = LibraryViewModel()
        try viewModel.load(using: context)

        #expect(viewModel.showsHero)
        #expect(viewModel.currentBook?.title == "Current")
        #expect(viewModel.shelfBooks.map(\.title) == ["Finished later", "Older"])
        viewModel.sortOrder = .title
        #expect(!viewModel.showsHero)
        #expect(viewModel.shelfBooks.count == 3)
    }

    @Test func lettersIgnoreArticlesAndPutSymbolsLast() throws {
        let context = try makeContext()
        for title in ["The Salt Road", "1984", "Étude", "A Grammar", "Sand", "The"] { addBook(title, in: context) }
        try context.save()
        let viewModel = LibraryViewModel()
        try viewModel.load(using: context)
        #expect(viewModel.sections.isEmpty)
        viewModel.sortOrder = .title

        #expect(viewModel.sections.map(\.letter) == ["E", "G", "S", "T", "#"])
        #expect(viewModel.sections[2].books.map(\.title) == ["The Salt Road", "Sand"])
    }

    @Test(arguments: [
        ("Nadia Farouk, translated by Leila Haddad", "F"), ("S. Kulkarni and R. Iyer", "K"), ("Iyer, R.", "I"), ("Homer", "H"),
    ])
    func filesAuthorsBySurname(author: String, letter: String) {
        #expect(LibrarySortKey.letter(for: LibrarySortKey.author(author)) == letter)
    }

    @Test func privateBooksStayOutOfSightUntilUnlocked() throws {
        let context = try makeContext()
        addBook("Salt and Stone", in: context)
        let hidden = addBook("Salt secrets", progress: 0.5, read: 50, isPrivate: true, in: context)
        let collection = BookCollection(name: "Mine", books: [hidden])
        context.insert(collection)
        try context.save()
        let viewModel = LibraryViewModel()
        try viewModel.load(using: context)
        viewModel.searchText = "salt"

        #expect(viewModel.count(for: .all) == 1)
        #expect(viewModel.count(for: .reading) == 0)
        #expect(viewModel.count(for: .collection(collection.id)) == 0)
        #expect(viewModel.count(for: .privateBooks) == 1)
        #expect(viewModel.currentBook == nil)
        #expect(viewModel.searchResults.titles.map(\.title) == ["Salt and Stone"])
        #expect(viewModel.searchResults.hiddenPrivateCount == 1)
        viewModel.shelf = .privateBooks
        #expect(viewModel.isPrivateShelfLocked)
        #expect(viewModel.books.isEmpty)

        viewModel.setPrivateShelfUnlocked(true)
        #expect(viewModel.books.map(\.title) == ["Salt secrets"])
        #expect(viewModel.searchResults.titles.count == 2)
        #expect(viewModel.searchResults.hiddenPrivateCount == 0)
    }

    @Test func searchSeparatesTitleAndAuthorMatches() throws {
        let context = try makeContext()
        addBook("The Salt Road", by: "Nadia Farouk", in: context)
        addBook("Rivers of the Deccan", by: "Jonah Salter", in: context)
        addBook("Nightjar", by: "D. K. Bhatt", in: context)
        try context.save()
        let viewModel = LibraryViewModel()
        try viewModel.load(using: context)

        viewModel.searchText = " SALT "
        #expect(viewModel.searchResults.titles.map(\.title) == ["The Salt Road"])
        #expect(viewModel.searchResults.authors.map(\.title) == ["Rivers of the Deccan"])
        viewModel.searchText = "ghazal"
        #expect(viewModel.isSearching && viewModel.searchResults.isEmpty)
        viewModel.searchText = "  "
        #expect(!viewModel.isSearching)
    }

    @Test func editsCollectionsAndReturnsToAllBooksWhenOneIsDeleted() throws {
        let context = try makeContext()
        let first = addBook("One", in: context)
        let second = addBook("Two", in: context)
        try context.save()
        let viewModel = LibraryViewModel()
        try viewModel.load(using: context)

        #expect(viewModel.createCollection(named: "   ", using: context) == nil)
        let collection = try #require(viewModel.createCollection(named: " Comics ", books: [first], using: context))
        #expect(collection.name == "Comics")
        viewModel.add([first, second], to: collection, using: context)
        #expect(viewModel.count(for: .collection(collection.id)) == 2)
        viewModel.removeBook(first, from: collection, using: context)
        #expect(!viewModel.isBook(first, in: collection))

        viewModel.shelf = .collection(collection.id)
        #expect(viewModel.books.map(\.title) == ["Two"])
        viewModel.deleteCollection(collection, using: context)
        #expect(viewModel.shelf == .all)
        #expect(viewModel.allBooks.count == 2)
    }

    @Test func aFailedDetailsSaveKeepsTheOldDetails() throws {
        let context = try makeContext()
        let book = addBook("Old", by: "Writer", in: context)
        try context.save()
        let viewModel = LibraryViewModel(saveChanges: { _ in throw CocoaError(.fileWriteNoPermission) })
        viewModel.updateDetails(of: book, title: "New", author: "", coverImageData: nil, using: context)
        #expect(book.title == "Old" && book.author == "Writer")
        #expect(viewModel.detailsError != nil)

        let saving = LibraryViewModel()
        saving.updateDetails(of: book, title: " New ", author: " ", coverImageData: nil, using: context)
        #expect(book.title == "New" && book.hasUnknownAuthor)
    }

    @Test func booksWithoutAnAuthorAreFiledLast() {
        #expect(LibrarySortKey.letter(for: LibrarySortKey.author(Book.unknownAuthor)) == "#")
        #expect(LibrarySortKey.letter(for: LibrarySortKey.author("")) == "#")
    }
}
