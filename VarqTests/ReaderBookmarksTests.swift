import Foundation
import SwiftData
import Testing
@testable import Varq

@MainActor
struct ReaderBookmarksTests {
    private final class Pages: PagePlaceProviding {
        var places = [PagePlace(spineIndex: 0)]
        func placesOnScreen() async -> [PagePlace] { places }
        func go(toSpineIndex spineIndex: Int, textOffset: Int) async throws {}
        func pageNumber(spineIndex: Int, textOffset: Int) -> Int? { spineIndex + 1 }
    }

    private struct Desk {
        let bookmarks: ReaderBookmarks, pages: Pages, book: Book, context: ModelContext
    }

    private func desk() throws -> Desk {
        let context = ModelContext(try ModelContainer(for: Book.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        let book = Book(title: "Book", author: "Writer", libraryRelativePath: "b.epub", contentHash: "b", format: .epub)
        context.insert(book)
        let pages = Pages()
        let bookmarks = ReaderBookmarks(book: book, provider: pages)
        bookmarks.configurePersistence(using: context)
        return Desk(bookmarks: bookmarks, pages: pages, book: book, context: context)
    }

    @Test func markingAPageTwiceTakesTheBookmarkAway() async throws {
        let desk = try desk()
        try await desk.bookmarks.toggle(pageText: "You're late, she said.")
        #expect(desk.bookmarks.isPageMarked)
        #expect(desk.bookmarks.all.first?.snippet == "You're late, she said.")
        try await desk.bookmarks.toggle(pageText: nil)
        #expect(!desk.bookmarks.isPageMarked)
        #expect(desk.bookmarks.all.isEmpty)
    }

    @Test func onlyTheMarkedPageShowsItsBookmark() async throws {
        let desk = try desk()
        desk.pages.places = [PagePlace(spineIndex: 2, start: 100, end: 200)]
        try await desk.bookmarks.toggle(pageText: nil)
        desk.bookmarks.hide()
        #expect(!desk.bookmarks.isPageMarked)
        desk.pages.places = [PagePlace(spineIndex: 2, start: 200, end: 300)]
        await desk.bookmarks.refresh()
        #expect(!desk.bookmarks.isPageMarked)
        // Larger text moves the same words to a page that starts elsewhere.
        desk.pages.places = [PagePlace(spineIndex: 2, start: 60, end: 120)]
        await desk.bookmarks.refresh()
        #expect(desk.bookmarks.isPageMarked)
    }

    @Test func aSpreadWithABookmarkOnEitherPageIsMarked() async throws {
        let desk = try desk()
        desk.pages.places = [PagePlace(spineIndex: 3)]
        try await desk.bookmarks.toggle(pageText: nil)
        desk.pages.places = [PagePlace(spineIndex: 2), PagePlace(spineIndex: 3)]
        await desk.bookmarks.refresh()
        #expect(desk.bookmarks.isPageMarked)
        try await desk.bookmarks.toggle(pageText: nil)
        #expect(desk.bookmarks.all.isEmpty)
    }

    @Test func bookmarksAreListedInReadingOrderAndGoWithTheBook() async throws {
        let desk = try desk()
        for page in [4, 1] {
            desk.pages.places = [PagePlace(spineIndex: page)]
            try await desk.bookmarks.toggle(pageText: nil)
        }
        #expect(desk.bookmarks.all.map(\.spineIndex) == [1, 4])
        try desk.bookmarks.delete(try #require(desk.bookmarks.all.first))
        #expect(desk.bookmarks.all.map(\.spineIndex) == [4])
        desk.context.delete(desk.book)
        try desk.context.save()
        #expect(try desk.context.fetchCount(FetchDescriptor<Bookmark>()) == 0)
    }

    @Test func longPagesAreCutBetweenWords() throws {
        #expect(ReaderBookmarks.snippet(of: " \n ") == nil)
        #expect(ReaderBookmarks.snippet(of: "One\n two") == "One two")
        let long = try #require(ReaderBookmarks.snippet(of: String(repeating: "harbour ", count: 40)))
        #expect(long.hasSuffix("harbour…") && long.count <= 91)
    }
}
