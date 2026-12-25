import Foundation
import Observation
import SwiftData

/// The book's bookmarks, and whether the open page has one.
@MainActor
@Observable
final class ReaderBookmarks {
    private static let snippetLength = 90

    private let book: Book
    private let provider: (any PagePlaceProviding)?
    private var modelContext: ModelContext?
    private var places: [PagePlace] = []
    private var number = 0

    init(book: Book, provider: (any PagePlaceProviding)?) {
        self.book = book
        self.provider = provider
    }

    func configurePersistence(using modelContext: ModelContext) { self.modelContext = modelContext }

    /// In reading order.
    var all: [Bookmark] {
        book.bookmarks.filter { !$0.isDeleted }.sorted { ($0.spineIndex, $0.textOffset) < ($1.spineIndex, $1.textOffset) }
    }

    var isPageMarked: Bool { all.contains(where: isOnScreen) }

    func isOnScreen(_ bookmark: Bookmark) -> Bool {
        places.contains { $0.contains(spineIndex: bookmark.spineIndex, textOffset: bookmark.textOffset) }
    }

    /// The page is being turned, and its bookmark goes with it.
    func hide() {
        number += 1
        places = []
    }

    func refresh() async {
        // Finding an EPUB page's text takes a moment, so it's only done when there is something to look for.
        guard let provider, !book.bookmarks.isEmpty else { return hide() }
        number += 1
        let requested = number
        let places = await provider.placesOnScreen()
        // A page turned in the meantime asks again.
        if requested == number { self.places = places }
    }

    /// Marks the page on screen, or takes away every bookmark on it.
    func toggle(pageText: String?) async throws {
        guard let provider, let modelContext else { return }
        number += 1
        let requested = number
        let places = await provider.placesOnScreen()
        guard requested == number, let place = places.first else { return }
        self.places = places
        let marked = all.filter(isOnScreen)
        if marked.isEmpty {
            modelContext.insert(Bookmark(
                spineIndex: place.spineIndex, textOffset: place.start, snippet: pageText.flatMap(Self.snippet), book: book
            ))
        } else {
            marked.forEach(modelContext.delete)
        }
        try modelContext.save()
    }

    func delete(_ bookmark: Bookmark) throws {
        modelContext?.delete(bookmark)
        try modelContext?.save()
    }

    /// The first words, cut between two of them.
    static func snippet(of text: String) -> String? {
        let words = text.split(whereSeparator: \.isWhitespace)
        var snippet = ""
        for word in words {
            guard snippet.isEmpty || snippet.count + word.count < snippetLength else { return snippet + "…" }
            snippet += snippet.isEmpty ? String(word.prefix(snippetLength)) : " " + word
        }
        return snippet.isEmpty ? nil : snippet
    }
}
