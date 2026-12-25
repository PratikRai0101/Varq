import Foundation
import Testing
@testable import Varq

@MainActor
struct BookDetailsViewModelTests {
    private var fixture: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/minimal.epub")
    }

    private func book(isPrivate: Bool = false) -> Book {
        Book(title: "My title", author: Book.unknownAuthor, libraryRelativePath: "b", contentHash: "b", format: .epub, isPrivate: isPrivate)
    }

    @Test func anUnknownAuthorStartsEmptyAndATitleIsRequired() {
        let details = BookDetailsViewModel(book: book(), fileURL: fixture)
        #expect(details.author.isEmpty)
        #expect(details.canSave)
        details.title = "  "
        #expect(!details.canSave)
    }

    @Test func resetsToWhatTheFileSays() async throws {
        let details = BookDetailsViewModel(book: book(), fileURL: fixture)
        details.resetToFileDetails()
        #expect(details.title == "My title")

        await details.loadFileDetails()
        let file = try #require(details.fileDetails)
        #expect(try #require(details.fileDetailsText).contains(file.title))
        details.resetToFileDetails()
        #expect(details.title == file.title)
    }

    @Test func neverReadsAPrivateBooksEncryptedFile() async {
        let details = BookDetailsViewModel(book: book(isPrivate: true), fileURL: fixture)
        await details.loadFileDetails()
        #expect(details.fileDetails == nil)
    }
}
