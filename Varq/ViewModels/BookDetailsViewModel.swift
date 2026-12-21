import AppKit
import Foundation
import Observation
import UniformTypeIdentifiers

/// Edits to one book's title, author and cover, held until Save.
@MainActor
@Observable
final class BookDetailsViewModel {
    let book: Book
    private let fileURL: URL
    private let metadataService: BookMetadataService

    var title: String
    var author: String
    private(set) var coverImageData: Data?
    private(set) var fileDetails: BookFileDetails?

    init(book: Book, fileURL: URL, metadataService: BookMetadataService = BookMetadataService()) {
        self.book = book
        self.fileURL = fileURL
        self.metadataService = metadataService
        title = book.title
        author = book.hasUnknownAuthor ? "" : book.author
        coverImageData = book.coverImageData
    }

    var canSave: Bool { !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// "The file's own details: The Salt Road, Nadia Farouk"
    var fileDetailsText: String? {
        guard let fileDetails else { return nil }
        let hasAuthor = !fileDetails.author.isEmpty && fileDetails.author.caseInsensitiveCompare(Book.unknownAuthor) != .orderedSame
        return "The file's own details: \(fileDetails.title)\(hasAuthor ? ", \(fileDetails.author)" : ", no author")"
    }

    /// A private book's file is encrypted and a comic carries no details, so there is nothing to offer for those.
    func loadFileDetails() async {
        guard !book.isPrivate else { return }
        fileDetails = try? await metadataService.details(for: book.format, at: fileURL, fallbackTitle: book.title)
    }

    func resetToFileDetails() {
        guard let fileDetails else { return }
        title = fileDetails.title
        author = fileDetails.author.caseInsensitiveCompare(Book.unknownAuthor) == .orderedSame ? "" : fileDetails.author
        coverImageData = fileDetails.coverImageData
    }

    func chooseCover() {
        let panel = NSOpenPanel()
        panel.message = "Choose a cover image."
        panel.allowedContentTypes = [.image]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url), NSImage(data: data) != nil else { return }
        coverImageData = data
    }
}
