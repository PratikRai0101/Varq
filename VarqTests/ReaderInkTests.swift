import Foundation
import PencilKit
import SwiftData
import Testing
@testable import Varq

@MainActor
struct ReaderInkTests {
    private final class Pages: InkPageProviding {
        var places = [PagePlace(spineIndex: 0)]
        var inkFrames = [CGRect(x: 0, y: 0, width: 384, height: 500)]
        func placesOnScreen() async -> [PagePlace] { places }
        func go(toSpineIndex spineIndex: Int, textOffset: Int) async throws {}
        func pageNumber(spineIndex: Int, textOffset: Int) -> Int? { spineIndex + 1 }
    }

    private struct Desk {
        let ink: ReaderInk, pages: Pages, book: Book, context: ModelContext
    }

    private func desk() throws -> Desk {
        let context = ModelContext(try ModelContainer(for: Book.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        let book = Book(title: "Book", author: "Writer", libraryRelativePath: "b.pdf", contentHash: "b", format: .pdf)
        context.insert(book)
        let pages = Pages()
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let ink = ReaderInk(book: book, provider: pages, defaults: defaults)
        ink.configurePersistence(using: context)
        return Desk(ink: ink, pages: pages, book: book, context: context)
    }

    private func writing(at x: CGFloat = 900) -> PKDrawing {
        PKDrawing(strokes: [line(from: CGPoint(x: x, y: 900), to: CGPoint(x: x + 100, y: 900))])
    }

    @Test func writingStaysOnItsPage() async throws {
        let desk = try desk()
        await desk.ink.refresh()
        #expect(desk.ink.sheet == nil)
        await desk.ink.startWriting()
        let first = try #require(desk.ink.sheet)
        desk.ink.save(writing(), onSheet: first.number)
        #expect(desk.book.drawings.count == 1)

        desk.pages.places = [PagePlace(spineIndex: 1)]
        await desk.ink.refresh()
        #expect(desk.ink.sheet?.drawing.strokes.isEmpty == true)
        // A stroke that finishes after its page was turned must not land on this one.
        desk.ink.save(writing(), onSheet: first.number)
        #expect(desk.book.drawings.map(\.spineIndex) == [0])

        desk.ink.stopWriting()
        desk.pages.places = [PagePlace(spineIndex: 0)]
        await desk.ink.refresh()
        #expect(desk.ink.sheet?.drawing.strokes.count == 1)
    }

    @Test func theListFollowsTheBookAndDeletingTakesTheWritingOffThePage() async throws {
        let desk = try desk()
        await desk.ink.startWriting()
        for page in [4, 1] {
            desk.pages.places = [PagePlace(spineIndex: page)]
            await desk.ink.refresh()
            desk.ink.save(writing(), onSheet: try #require(desk.ink.sheet).number)
        }
        #expect(desk.ink.writtenPages.map(\.spineIndex) == [1, 4])
        let shown = try #require(desk.ink.writtenPages.first)
        #expect(desk.ink.isOnScreen(shown))
        #expect(PageInkService().preview(of: shown.drawingData, isOnDark: false) != nil)

        await desk.ink.delete(shown)
        #expect(desk.ink.writtenPages.map(\.spineIndex) == [4])
        #expect(desk.ink.sheet?.drawing.strokes.isEmpty == true)
    }

    @Test func erasingEverythingLeavesNothingBehind() async throws {
        let desk = try desk()
        await desk.ink.startWriting()
        let sheet = try #require(desk.ink.sheet)
        desk.ink.save(writing(), onSheet: sheet.number)
        desk.ink.save(PKDrawing(), onSheet: sheet.number)
        #expect(try desk.context.fetchCount(FetchDescriptor<PageDrawing>()) == 0)
    }

    @Test func writingMovesWithItsTextWhenThePagesChange() async throws {
        let desk = try desk()
        desk.pages.places = [PagePlace(spineIndex: 2, start: 100, end: 200)]
        await desk.ink.startWriting()
        desk.ink.save(writing(), onSheet: try #require(desk.ink.sheet).number)

        desk.pages.places = [PagePlace(spineIndex: 2, start: 0, end: 80)]
        await desk.ink.refresh()
        #expect(desk.ink.sheet?.drawing.strokes.count == 0)
        desk.pages.places = [PagePlace(spineIndex: 2, start: 80, end: 300)]
        await desk.ink.refresh()
        #expect(desk.ink.sheet?.drawing.strokes.count == 1)
    }

    @Test func deletingTheBookDeletesItsWriting() async throws {
        let desk = try desk()
        await desk.ink.startWriting()
        desk.ink.save(writing(), onSheet: try #require(desk.ink.sheet).number)
        desk.context.delete(desk.book)
        try desk.context.save()
        #expect(try desk.context.fetchCount(FetchDescriptor<PageDrawing>()) == 0)
    }

    @Test func fingersStopWritingOnceAPencilIsUsed() throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let book = Book(title: "Book", author: "Writer", libraryRelativePath: "b.pdf", contentHash: "b", format: .pdf)
        let ink = ReaderInk(book: book, provider: nil, defaults: defaults)
        #expect(!ink.hasUsedPencil)
        ink.pencilWasUsed()
        #expect(ReaderInk(book: book, provider: nil, defaults: defaults).hasUsedPencil)
    }
}
