import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import Varq

@MainActor
struct CoverZoomTests {
    /// Runs each change at once and holds what comes after it.
    private final class Stage {
        private var pending: [() -> Void] = []

        func animate(_ animation: Animation, _ change: () -> Void, _ completion: @escaping () -> Void) {
            change()
            pending.append(completion)
        }

        func finish() {
            let completions = pending
            pending = []
            completions.forEach { $0() }
        }
    }

    private let size = CGSize(width: 1000, height: 800)
    private let source = UUID()

    @Test func goesFromTheCoverToTheWholeWindow() {
        let start = CGRect(x: 600, y: 100, width: 160, height: 240)
        #expect(CoverZoomLayout.frame(from: start, to: size, progress: 0) == start)
        #expect(CoverZoomLayout.frame(from: start, to: size, progress: 1) == CGRect(origin: .zero, size: size))
        #expect(CoverZoomLayout.coverFade.amount(at: 0) == 0)
        #expect(CoverZoomLayout.coverFade.amount(at: 1.01) == 1, "A spring goes a little past its end.")
        #expect(CoverZoomLayout.pageFade.start > CoverZoomLayout.coverFade.end, "The page waits for the cover to go.")
    }

    @Test func liftsTheCoverAndKeepsTheBarForLast() {
        let stage = Stage()
        let (zoom, open) = opened(at: CGRect(x: 600, y: 100, width: 160, height: 240), on: stage)
        #expect(zoom.isInFlight(open.book.id))
        #expect(zoom.readerID == open.id)
        #expect((zoom.lift, zoom.progress) == (1, 0))
        stage.finish()
        #expect(zoom.progress == 1)
        #expect(!zoom.isSettled)
        stage.finish()
        #expect(zoom.flight == nil)
        #expect(zoom.isSettled)
    }

    @Test func reduceMotionOnlyFades() {
        let stage = Stage()
        let (zoom, open) = opened(at: CGRect(x: 600, y: 100, width: 160, height: 240), reduceMotion: true, on: stage)
        #expect(zoom.flight == nil)
        #expect((zoom.lift, zoom.progress) == (0, 1))
        #expect(zoom.readerID == open.id)
        stage.finish()
        #expect(zoom.isSettled)
    }

    @Test func closingEarlyStopsTheOpening() {
        let stage = Stage()
        let (zoom, open) = opened(at: CGRect(x: 600, y: 100, width: 160, height: 240), on: stage)
        zoom.close(open.book, in: size, reduceMotion: false)
        stage.finish()
        #expect(zoom.readerID == nil)
        #expect(!zoom.isInFlight(open.book.id), "The lift that was cut short doesn't go on.")
    }

    @Test func aCoverThatIsScrolledAwayOnlyFades() {
        #expect(opened(at: CGRect(x: 600, y: 900, width: 160, height: 240)).zoom.flight == nil)
        #expect(opened(at: nil).zoom.flight == nil)
    }

    @Test func aCoverThatMovedKeepsItsNewPlace() {
        let zoom = CoverZoom(animate: Stage().animate)
        let open = LibraryWindowViewModel.OpenBook(book: book())
        zoom.place(open.book.id, at: CGRect(x: 0, y: 0, width: 100, height: 150), from: UUID())
        let hero = CGRect(x: 600, y: 100, width: 160, height: 240)
        let left = UUID()
        zoom.place(open.book.id, at: hero, from: source)
        zoom.remove(open.book.id, from: left)
        zoom.open(open, in: size, reduceMotion: false)
        #expect(zoom.flight?.frame == hero)
    }

    @Test func goesBackToTheShelfAndCanBeCutShort() async throws {
        let (zoom, open) = opened(at: CGRect(x: 600, y: 100, width: 160, height: 240))
        zoom.close(open.book, in: size, reduceMotion: false)
        #expect(zoom.readerID == nil)
        #expect(zoom.flight?.cover == nil, "The page's color holds the window first.")
        zoom.cancel()
        try await Task.sleep(for: .milliseconds(3 * VarqMotion.shelfSettleMilliseconds))
        #expect(zoom.flight == nil)
        #expect(zoom.progress == 0)
    }

    private func opened(at frame: CGRect?, reduceMotion: Bool = false, on stage: Stage = Stage()) -> (zoom: CoverZoom, open: LibraryWindowViewModel.OpenBook) {
        let zoom = CoverZoom(animate: stage.animate)
        let open = LibraryWindowViewModel.OpenBook(book: book())
        if let frame { zoom.place(open.book.id, at: frame, from: source) }
        zoom.open(open, in: size, reduceMotion: reduceMotion)
        return (zoom, open)
    }

    private func book() -> Book { Book(title: "A", author: "B", libraryRelativePath: "a", contentHash: "a", format: .epub) }
}
