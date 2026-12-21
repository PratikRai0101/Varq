import Foundation

enum BookFileError: LocalizedError, Equatable {
    case differentFile
    case privateBook

    var errorDescription: String? {
        switch self {
        case .differentFile:
            "That isn't the same file. Choose the original copy of this book."
        case .privateBook:
            "Varq can't restore a private book's file, because its copy was encrypted. Remove the book, then add it again."
        }
    }
}

/// Finds and restores Varq's own copies of books.
struct BookFileService {
    private let fileManager: FileManager
    private let contentHashService: ContentHashService

    init(fileManager: FileManager = .default, contentHashService: ContentHashService = ContentHashService()) {
        self.fileManager = fileManager
        self.contentHashService = contentHashService
    }

    func missingBookIDs(among books: [Book], in libraryDirectory: URL) -> Set<UUID> {
        Set(books.filter {
            !fileManager.fileExists(atPath: libraryDirectory.appendingPathComponent($0.libraryRelativePath).path)
        }.map(\.id))
    }

    /// Copies the original back into the library. Highlights point into this exact file, so another edition won't do.
    func restore(_ book: Book, from sourceURL: URL, in libraryDirectory: URL) async throws {
        guard !book.isPrivate else { throw BookFileError.privateBook }
        let accessed = sourceURL.startAccessingSecurityScopedResource()
        defer { if accessed { sourceURL.stopAccessingSecurityScopedResource() } }
        guard try await contentHashService.hash(of: sourceURL) == book.contentHash else { throw BookFileError.differentFile }
        let destination = libraryDirectory.appendingPathComponent(book.libraryRelativePath)
        guard !fileManager.fileExists(atPath: destination.path) else { return }
        try fileManager.createDirectory(at: libraryDirectory, withIntermediateDirectories: true)
        try fileManager.copyItem(at: sourceURL, to: destination)
    }
}
