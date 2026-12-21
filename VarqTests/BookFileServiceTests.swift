import Foundation
import Testing
@testable import Varq

@MainActor
struct BookFileServiceTests {
    @Test func findsMissingFilesAndRestoresOnlyTheSameBook() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let library = root.appendingPathComponent("Library")
        try FileManager.default.createDirectory(at: library, withIntermediateDirectories: true)
        let original = root.appendingPathComponent("original.epub")
        try Data("the book".utf8).write(to: original)
        let other = root.appendingPathComponent("other.epub")
        try Data("another edition".utf8).write(to: other)
        let hash = try await ContentHashService().hash(of: original)
        let book = Book(title: "Book", author: "A", libraryRelativePath: "managed.epub", contentHash: hash, format: .epub)
        let service = BookFileService()

        #expect(service.missingBookIDs(among: [book], in: library) == [book.id])
        await #expect(throws: BookFileError.differentFile) { try await service.restore(book, from: other, in: library) }
        #expect(service.missingBookIDs(among: [book], in: library) == [book.id])

        try await service.restore(book, from: original, in: library)
        #expect(service.missingBookIDs(among: [book], in: library).isEmpty)
        #expect(FileManager.default.fileExists(atPath: original.path))

        book.isPrivate = true
        await #expect(throws: BookFileError.privateBook) { try await service.restore(book, from: original, in: library) }
    }
}
