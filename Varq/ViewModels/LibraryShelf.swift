import Foundation

/// What the library is showing. Shelves are worked out from reading progress; collections belong to the reader.
enum LibraryShelf: Hashable {
    case all
    case reading
    case notStarted
    case finished
    case collection(UUID)
    case privateBooks

    static let automatic: [LibraryShelf] = [.all, .reading, .notStarted, .finished]

    var symbolName: String? {
        switch self {
        case .all: "book"
        case .reading: "clock"
        case .notStarted: "books.vertical"
        case .finished: "checkmark"
        case .privateBooks: "lock"
        case .collection: nil
        }
    }
}

/// Books filed under one letter when the shelf is sorted by title or author.
struct LibrarySection: Identifiable, Equatable {
    let letter: String
    let books: [Book]
    var id: String { letter }
}

struct LibrarySearchResults: Equatable {
    var titles: [Book] = []
    var authors: [Book] = []
    /// Matches in Private, counted but never named while it is locked.
    var hiddenPrivateCount = 0

    var books: [Book] { titles + authors }
    var isEmpty: Bool { titles.isEmpty && authors.isEmpty }
}

enum LibrarySortKey {
    /// Titles are filed without a leading article: The Salt Road goes under S.
    static func title(_ title: String) -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        for article in ["the ", "an ", "a "] where trimmed.lowercased().hasPrefix(article) {
            let rest = trimmed.dropFirst(article.count).trimmingCharacters(in: .whitespaces)
            return rest.isEmpty ? trimmed : rest
        }
        return trimmed
    }

    /// Authors are filed by the first author's surname.
    static func author(_ author: String) -> String {
        // Books without an author go to the end, not under U.
        guard !author.isEmpty, author.caseInsensitiveCompare(Book.unknownAuthor) != .orderedSame else { return "#" }
        let first = author.components(separatedBy: " and ").first ?? author
        let beforeComma = first.split(separator: ",", maxSplits: 1).first.map(String.init) ?? first
        let words = beforeComma.split(separator: " ")
        // "Iyer, R." already starts with the surname.
        guard words.count > 1, let surname = words.last else { return author }
        return "\(surname) \(author)"
    }

    static func letter(for key: String) -> String {
        guard let first = key.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current).first,
              first.isLetter else { return "#" }
        return String(first).uppercased()
    }
}
