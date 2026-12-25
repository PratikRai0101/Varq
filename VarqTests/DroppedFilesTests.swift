import Foundation
import Testing
@testable import Varq

@MainActor
struct DroppedFilesTests {
    @Test func handsOverFilesInTheOrderTheyWereDropped() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let files = ["one.pdf", "two.pdf"].map(folder.appendingPathComponent)
        for file in files { try Data("book".utf8).write(to: file) }

        let dropped = DroppedFiles(files.compactMap { NSItemProvider(contentsOf: $0) })
        let urls = await dropped.urls()

        #expect(dropped.count == 2)
        #expect(urls.map(\.lastPathComponent) == ["one.pdf", "two.pdf"])
        #expect(try urls.map { try Data(contentsOf: $0) } == [Data("book".utf8), Data("book".utf8)])
        dropped.removeCopies()
        // Only copies may go. The reader's own files stay.
        #expect(files.allSatisfy { FileManager.default.fileExists(atPath: $0.path) })
    }

    @Test func leavesOutWhatIsNotAFile() async {
        let dropped = DroppedFiles([NSItemProvider(object: "just words" as NSString)])
        let urls = await dropped.urls()
        #expect(dropped.count == 1)
        #expect(urls.isEmpty)
    }
}
