import Foundation
import Observation
import PencilKit
import SwiftData

/// Handwriting on the open pages: what is shown, whether the reader is writing, and saving it.
@MainActor
@Observable
final class ReaderInk {
    /// The canvas for the pages on screen. A new number means new pages, and the view loads them.
    struct Sheet {
        let number: Int
        let places: [PagePlace]
        let frames: [CGRect]
        var drawing: PKDrawing
    }

    private static let pencilKey = "varq.hasUsedPencil"

    private(set) var sheet: Sheet?
    private(set) var isWriting = false
    private(set) var canUndo = false
    private(set) var canRedo = false
    private(set) var errorMessage: String?
    /// Fingers write until a Pencil has been seen. From then on they turn pages.
    private(set) var hasUsedPencil: Bool
    @ObservationIgnored weak var history: UndoManager?

    private let book: Book
    private let provider: (any InkPageProviding)?
    private let service = PageInkService()
    private let defaults: UserDefaults
    private var modelContext: ModelContext?
    private var number = 0

    init(book: Book, provider: (any InkPageProviding)?, defaults: UserDefaults = .standard) {
        self.book = book
        self.provider = provider
        self.defaults = defaults
        hasUsedPencil = defaults.bool(forKey: Self.pencilKey)
    }

    func configurePersistence(using modelContext: ModelContext) { self.modelContext = modelContext }

    var frames: [CGRect] { provider?.inkFrames ?? [] }

    /// Pages with writing on them, in reading order.
    var writtenPages: [PageDrawing] {
        book.drawings.filter { !$0.isDeleted }.sorted { ($0.spineIndex, $0.textOffset) < ($1.spineIndex, $1.textOffset) }
    }

    func isOnScreen(_ drawing: PageDrawing) -> Bool {
        sheet?.places.contains { $0.contains(spineIndex: drawing.spineIndex, textOffset: drawing.textOffset) } == true
    }

    func delete(_ drawing: PageDrawing) async {
        guard let modelContext else { return }
        do {
            modelContext.delete(drawing)
            try modelContext.save()
            errorMessage = nil
        } catch {
            errorMessage = "Varq couldn't delete that writing."
        }
        await refresh()
    }

    func startWriting() async {
        isWriting = true
        if sheet == nil { await refresh() }
    }

    func stopWriting() {
        isWriting = false
        if sheet?.drawing.strokes.isEmpty == true { sheet = nil }
    }

    func pencilWasUsed() {
        guard !hasUsedPencil else { return }
        hasUsedPencil = true
        defaults.set(true, forKey: Self.pencilKey)
    }

    /// Takes the canvas away while the page changes, so nothing is written on the wrong one.
    func hide() {
        number += 1
        sheet = nil
        canUndo = false
        canRedo = false
    }

    /// Loads the pages on screen.
    func refresh() async {
        guard let provider, isWriting || !book.drawings.isEmpty else { return hide() }
        number += 1
        let requested = number
        let places = await provider.placesOnScreen()
        let frames = provider.inkFrames
        // A page turned in the meantime asks again.
        guard requested == number else { return }
        guard !places.isEmpty, places.count == frames.count else { return hide() }
        let pages = places.map { place in
            stored(in: place).reduce(into: PKDrawing()) { page, saved in
                if let drawing = try? PKDrawing(data: saved.drawingData) { page.append(drawing) }
            }
        }
        let drawing = service.canvas(of: pages, in: frames)
        guard isWriting || !drawing.strokes.isEmpty else { return hide() }
        sheet = Sheet(number: requested, places: places, frames: frames, drawing: drawing)
        canUndo = false
        canRedo = false
    }

    /// Saves the pages that changed. Strokes for a sheet that has gone are not put on the next one.
    func save(_ drawing: PKDrawing, onSheet number: Int) {
        updateHistory()
        guard let sheet, sheet.number == number, let modelContext else { return }
        let before = service.pages(of: sheet.drawing, in: sheet.frames)
        let after = service.pages(of: drawing, in: sheet.frames)
        self.sheet?.drawing = drawing
        do {
            for (place, pages) in zip(sheet.places, zip(before, after)) where pages.0 != pages.1 {
                let saved = stored(in: place)
                saved.dropFirst().forEach(modelContext.delete)
                if pages.1.strokes.isEmpty {
                    saved.first.map(modelContext.delete)
                } else if let first = saved.first {
                    first.drawingData = pages.1.dataRepresentation()
                    first.textOffset = place.start
                    first.dateModified = .now
                } else {
                    modelContext.insert(PageDrawing(
                        spineIndex: place.spineIndex, textOffset: place.start, drawingData: pages.1.dataRepresentation(), book: book
                    ))
                }
            }
            try modelContext.save()
            errorMessage = nil
        } catch {
            errorMessage = "Varq couldn't save your writing."
        }
    }

    func dismissError() { errorMessage = nil }

    func undo() {
        history?.undo()
        updateHistory()
    }

    func redo() {
        history?.redo()
        updateHistory()
    }

    private func updateHistory() {
        canUndo = history?.canUndo ?? false
        canRedo = history?.canRedo ?? false
    }

    private func stored(in place: PagePlace) -> [PageDrawing] {
        book.drawings
            .filter { !$0.isDeleted && place.contains(spineIndex: $0.spineIndex, textOffset: $0.textOffset) }
            .sorted { $0.textOffset < $1.textOffset }
    }
}

#if os(iOS)
import UIKit

extension ReaderInk {
    /// The page being turned takes its writing along.
    func drawn(on page: UIImage, size: CGSize, isDarkPage: Bool) -> UIImage {
        guard let drawing = sheet?.drawing, !drawing.strokes.isEmpty, let placement = PageInkService.Placement(frames: frames) else { return page }
        let area = CGRect(origin: placement.origin, size: CGSize(width: size.width / placement.scale, height: size.height / placement.scale))
        var writing = UIImage()
        UITraitCollection(userInterfaceStyle: isDarkPage ? .dark : .light).performAsCurrent {
            writing = drawing.image(from: area, scale: page.scale * placement.scale)
        }
        return UIGraphicsImageRenderer(size: size).image { _ in
            page.draw(in: CGRect(origin: .zero, size: size))
            writing.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
#endif
