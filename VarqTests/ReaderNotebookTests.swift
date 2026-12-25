import Foundation
import PencilKit
import SwiftData
import Testing
@testable import Varq

@MainActor
struct ReaderNotebookTests {
    private struct Desk {
        let notebook: ReaderNotebook, book: Book, context: ModelContext, defaults: UserDefaults
    }

    private func desk() throws -> Desk {
        let context = ModelContext(try ModelContainer(for: Book.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        let book = Book(title: "Book", author: "Writer", libraryRelativePath: "b.epub", contentHash: "b", format: .epub)
        context.insert(book)
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let notebook = ReaderNotebook(book: book, defaults: defaults)
        notebook.configurePersistence(using: context)
        return Desk(notebook: notebook, book: book, context: context, defaults: defaults)
    }

    private var writing: PKDrawing { PKDrawing(strokes: [line(from: CGPoint(x: 100, y: 100), to: CGPoint(x: 200, y: 100))]) }

    /// Adds a page and writes on it.
    private func writtenPage(in desk: Desk, on spineIndex: Int = 0) throws -> NotePage {
        desk.notebook.addPage(spineIndex: spineIndex, textOffset: 7)
        let page = try #require(desk.notebook.openPage)
        desk.notebook.save(writing, on: page.id)
        return page
    }

    @Test func aWrittenPageIsKeptWithThePlaceItWasAddedFrom() throws {
        let desk = try desk()
        let page = try writtenPage(in: desk, on: 3)
        desk.notebook.close()
        #expect(desk.notebook.openPage == nil)
        #expect(desk.notebook.pages.map(\.id) == [page.id])
        #expect(page.spineIndex == 3 && page.textOffset == 7)
        #expect(desk.notebook.drawing(on: page).strokes.count == 1)
    }

    @Test func aPageLeftBlankIsNotKept() throws {
        let desk = try desk()
        desk.notebook.addPage(spineIndex: 0, textOffset: 0)
        #expect(!desk.notebook.canAddPage)
        desk.notebook.addPage(spineIndex: 0, textOffset: 0)
        #expect(desk.notebook.pages.count == 1)
        desk.notebook.close()
        #expect(try desk.context.fetchCount(FetchDescriptor<NotePage>()) == 0)

        let written = try writtenPage(in: desk)
        desk.notebook.addPage(spineIndex: 0, textOffset: 0)
        desk.notebook.step(by: -1)
        #expect(desk.notebook.openPage?.id == written.id)
        #expect(desk.notebook.pages.count == 1)
    }

    @Test func pagesAreTurnedInTheOrderTheyWereAdded() throws {
        let desk = try desk()
        let first = try writtenPage(in: desk)
        let second = try writtenPage(in: desk)
        #expect(desk.notebook.number(of: second) == 2)
        #expect(!desk.notebook.canStep(by: 1))
        desk.notebook.step(by: -1)
        #expect(desk.notebook.openPage?.id == first.id)
        #expect(!desk.notebook.canStep(by: -1))
    }

    @Test func deletingTheOpenPageShowsAnotherOrCloses() throws {
        let desk = try desk()
        let first = try writtenPage(in: desk)
        let second = try writtenPage(in: desk)
        desk.notebook.delete(second)
        #expect(desk.notebook.openPage?.id == first.id)
        desk.notebook.delete(first)
        #expect(desk.notebook.openPage == nil)
        #expect(desk.notebook.pages.isEmpty)
        // The canvas may still report a stroke for the page that has gone.
        desk.notebook.save(writing, on: first.id)
        #expect(desk.notebook.pages.isEmpty)
    }

    @Test func newPagesUseThePaperPickedLast() throws {
        let desk = try desk()
        #expect(try writtenPage(in: desk).paper == .lined)
        desk.notebook.setPaper(.dotted)
        #expect(desk.notebook.openPage?.paper == .dotted)
        #expect(try writtenPage(in: desk).paper == .dotted)
    }

    @Test func deletingTheBookDeletesItsNotebook() throws {
        let desk = try desk()
        _ = try writtenPage(in: desk)
        desk.context.delete(desk.book)
        try desk.context.save()
        #expect(try desk.context.fetchCount(FetchDescriptor<NotePage>()) == 0)
    }

    @Test func eachPaperHasItsOwnMarksInsideThePage() {
        let page = CGRect(x: 0, y: 0, width: NotePaper.pageSize.width * 2, height: NotePaper.pageSize.height * 2)
        #expect(NotePaper.plain.pattern(spacing: 32, mark: 1, scale: 2).isEmpty)
        for paper in [NotePaper.lined, .dotted, .grid] {
            let marks = paper.pattern(spacing: 32, mark: 1, scale: 2)
            #expect(!marks.isEmpty && page.contains(marks.boundingBox))
        }
    }
}
