import Foundation
import Observation
import PencilKit
import SwiftData

/// The blank pages a reader adds to a book, and the one that is open.
@MainActor
@Observable
final class ReaderNotebook {
    private static let paperKey = "varq.notePaper"

    private(set) var openPage: NotePage?
    private(set) var errorMessage: String?
    let history = InkHistory()

    private let book: Book
    private let defaults: UserDefaults
    private var modelContext: ModelContext?

    init(book: Book, defaults: UserDefaults = AppEnvironment.defaults) {
        self.book = book
        self.defaults = defaults
    }

    func configurePersistence(using modelContext: ModelContext) { self.modelContext = modelContext }

    /// Oldest first, like a notebook that is filled from the front.
    var pages: [NotePage] {
        book.notePages.filter { !$0.isDeleted }.sorted { $0.dateCreated < $1.dateCreated }
    }

    func number(of page: NotePage) -> Int? { pages.firstIndex { $0.id == page.id }.map { $0 + 1 } }

    /// A second blank page behind a blank one would only be in the way.
    var canAddPage: Bool { openPage.map { !isBlank($0) } ?? true }

    /// New pages use the paper picked last.
    func addPage(spineIndex: Int, textOffset: Int) {
        guard let modelContext, canAddPage else { return }
        let paper = defaults.string(forKey: Self.paperKey).flatMap(NotePaper.init) ?? .lined
        let page = NotePage(paper: paper, spineIndex: spineIndex, textOffset: textOffset, book: book)
        modelContext.insert(page)
        save(orSay: "Varq couldn't add a note page.")
        show(page)
    }

    func open(_ page: NotePage) {
        let left = openPage
        show(page)
        if let left, left.id != page.id { discardIfBlank(left) }
    }

    func close() {
        let left = openPage
        openPage = nil
        if let left { discardIfBlank(left) }
    }

    func canStep(by step: Int) -> Bool { page(by: step) != nil }

    func step(by step: Int) {
        if let page = page(by: step) { open(page) }
    }

    /// Deleting the open page shows the one before it, or the next, or closes the notebook.
    func delete(_ page: NotePage) {
        if page.id == openPage?.id {
            if let next = self.page(by: -1) ?? self.page(by: 1) { show(next) } else { openPage = nil }
        }
        modelContext?.delete(page)
        save(orSay: "Varq couldn't delete that note page.")
    }

    func setPaper(_ paper: NotePaper) {
        openPage?.paper = paper
        defaults.set(paper.rawValue, forKey: Self.paperKey)
        save(orSay: "Varq couldn't change the paper.")
    }

    func drawing(on page: NotePage) -> PKDrawing { (try? PKDrawing(data: page.drawingData)) ?? PKDrawing() }

    func save(_ drawing: PKDrawing, on id: UUID) {
        history.update()
        // The last stroke can arrive just after its page was left.
        guard let page = pages.first(where: { $0.id == id }) else { return }
        page.drawingData = drawing.strokes.isEmpty ? Data() : drawing.dataRepresentation()
        page.dateModified = .now
        save(orSay: "Varq couldn't save your writing.")
    }

    func dismissError() { errorMessage = nil }

    private func show(_ page: NotePage) {
        openPage = page
        history.clear()
    }

    private func page(by step: Int) -> NotePage? {
        guard let openPage, let number = number(of: openPage) else { return nil }
        let index = number - 1 + step
        return pages.indices.contains(index) ? pages[index] : nil
    }

    private func isBlank(_ page: NotePage) -> Bool { page.drawingData.isEmpty }

    private func discardIfBlank(_ page: NotePage) {
        guard isBlank(page), !page.isDeleted else { return }
        delete(page)
    }

    private func save(orSay message: String) {
        do {
            try modelContext?.save()
            errorMessage = nil
        } catch {
            errorMessage = message
        }
    }
}
