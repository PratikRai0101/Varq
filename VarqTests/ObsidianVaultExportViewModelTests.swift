import Foundation
import Testing
@testable import Varq

@MainActor
struct ObsidianVaultExportViewModelTests {
    private final class StubDestination: ObsidianVaultFolderSelecting, ObsidianVaultBookmarkStoring {
        var saved: URL?
        var picked: URL?
        var isBroken = false
        func selectFolder() -> URL? { picked }
        func save(_ url: URL) throws { saved = url }
        func resolve() throws -> URL? {
            if isBroken { throw CocoaError(.fileNoSuchFile) }
            return saved
        }
    }

    @Test func startsWithTheOpenBookAndCountsBothChoices() {
        let marked = book("Marked", highlights: 2)
        let model = ObsidianVaultExportViewModel(
            book: marked, library: [marked, book("Other", highlights: 3), book("Plain")], destinationService: StubDestination()
        )
        #expect(model.scope == .book)
        #expect(model.books.map(\.title) == ["Marked"])
        #expect(ObsidianVaultExportViewModel.summary(of: model.books) == "2 highlights")
        model.scope = .library
        #expect(model.books.map(\.title) == ["Marked", "Other"])
        #expect(ObsidianVaultExportViewModel.summary(of: model.books) == "5 highlights")
        #expect(!model.canExport, "No folder has been chosen.")
    }

    @Test func leavesPrivateBooksOutAndSaysSo() {
        let secret = book("Secret", highlights: 1, isPrivate: true)
        let model = ObsidianVaultExportViewModel(book: secret, library: [secret, book("Open", highlights: 1)], destinationService: StubDestination())
        #expect(model.book == nil)
        #expect(model.scope == .library)
        #expect(model.books.map(\.title) == ["Open"])
        #expect(model.leavesOutPrivateBooks)
        #expect(!model.preview.contains("Secret"))
    }

    @Test func aVaultThatHasGoneAsksForAnother() async {
        let destination = StubDestination()
        destination.isBroken = true
        let model = ObsidianVaultExportViewModel(book: nil, library: [book("A", highlights: 1)], destinationService: destination)
        #expect(model.errorMessage != nil)
        destination.picked = URL(fileURLWithPath: "/Users/someone/Notes/Reading")
        await model.chooseFolder()
        #expect(model.errorMessage == nil)
        #expect(model.folderLabel == "~/Notes/Reading")
        #expect(model.canExport)
    }

    @Test func cancellingThePanelKeepsTheFolder() async {
        let destination = StubDestination()
        destination.saved = URL(fileURLWithPath: "/Volumes/Notes")
        let model = ObsidianVaultExportViewModel(book: nil, library: [], destinationService: destination)
        await model.chooseFolder()
        #expect(model.folderLabel == "/Volumes/Notes")
        #expect(!model.canExport, "Nothing is marked.")
    }

    @Test func aLongPreviewIsCutShort() {
        let long = book("Long")
        long.highlights = [Highlight(locatorData: Data(), selectedText: String(repeating: "a", count: 9_000), colorTag: "saffron")]
        let model = ObsidianVaultExportViewModel(book: long, library: [long], destinationService: StubDestination())
        #expect(model.preview.count == ObsidianVaultExportViewModel.previewLimit + 1)
    }

    private func book(_ title: String, highlights: Int = 0, isPrivate: Bool = false) -> Book {
        let book = Book(title: title, author: "A", libraryRelativePath: title, contentHash: title, format: .epub, isPrivate: isPrivate)
        book.highlights = (0..<highlights).map { Highlight(locatorData: Data(), selectedText: "\(title) \($0)", colorTag: "saffron") }
        return book
    }
}
