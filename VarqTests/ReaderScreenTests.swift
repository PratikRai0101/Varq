import AppKit
import Foundation
import Testing
@testable import Varq

@MainActor
struct ReaderScreenTests {
    @Test func barLeavesWithThePageTurnAndReturnsWithThePointer() {
        let screen = ReaderScreen(format: .epub)
        #expect(screen.isBarShown)
        screen.pageTurned()
        #expect(!screen.isBarShown)
        screen.pointerMoved(to: 400)
        #expect(!screen.isBarShown)
        screen.pointerMoved(to: 10)
        #expect(screen.isBarShown)

        screen.pageTurned()
        screen.showAssistant()
        #expect(screen.isBarShown)
        let pdf = ReaderScreen(format: .pdf)
        pdf.toggleSidebar()
        pdf.pageTurned()
        #expect(pdf.isBarShown)
    }

    @Test func aTapInTheMiddleShowsAndHidesTheBar() {
        let screen = ReaderScreen(format: .epub)
        screen.toggleBar()
        #expect(!screen.isBarShown)
        screen.toggleBar()
        #expect(screen.isBarShown)
    }

    @Test func escapeClosesAPopoverFirst() {
        let screen = ReaderScreen(format: .cbz)
        #expect(!screen.closePopover())
        screen.isComicLayoutShown = true
        #expect(screen.closePopover())
        #expect(!screen.isComicLayoutShown)
        #expect(!screen.closePopover())
    }

    @Test func narrowWindowsShowOnePanelAtATime() {
        let screen = ReaderScreen(format: .epub, showsContents: true)
        screen.width = 900
        #expect(screen.isSidebarShown)
        screen.showAssistant()
        #expect(!screen.isSidebarShown)
        screen.showSidebar(.notes)
        #expect(!screen.isAssistantShown)

        screen.width = 1_400
        screen.showAssistant()
        #expect(screen.isSidebarShown)
        screen.width = 900
        #expect(!screen.isSidebarShown)
        #expect(screen.isAssistantShown)
    }

    @Test func reviewKeepsItsPlaceAsHighlightsGo() throws {
        let screen = ReaderScreen(format: .epub)
        let highlights = try (0..<3).map { try highlight(at: $0, $0 == 0 ? .saffron : .highlightYellow) }
        var annotations = annotations(highlights)
        #expect(screen.reviewed(in: annotations) == nil)

        screen.startReview()
        screen.moveReview(by: -1, in: annotations)
        #expect(screen.reviewed(in: annotations)?.index == 0)
        screen.moveReview(by: 5, in: annotations)
        #expect(screen.reviewed(in: annotations)?.item.id == highlights[0].id)

        annotations = self.annotations(Array(highlights.dropFirst()))
        #expect(screen.reviewed(in: annotations)?.item.id == highlights[1].id)

        screen.filter = .color(.saffron)
        #expect(screen.reviewed(in: annotations) == nil)
        #expect(screen.isReviewing)
        screen.filter = .withNotes
        screen.endReview()
        #expect(screen.filter == .all)
    }

    @Test func keysTurnPagesAndLeaveShortcutsAlone() {
        #expect(ReaderKey(keyCode: 124, modifiers: [.numericPad, .function]) == .right)
        #expect(ReaderKey(keyCode: 49, modifiers: []) == .next)
        #expect(ReaderKey(keyCode: 49, modifiers: .shift) == .previous)
        #expect(ReaderKey(keyCode: 124, modifiers: .shift) == nil)
        #expect(ReaderKey(keyCode: 124, modifiers: .command) == nil)
        #expect(ReaderKey(keyCode: 0, modifiers: []) == nil)
    }

    @Test func onlyLongSidewaysSwipesTurnPages() {
        #expect(ReaderSwipe(x: -80, y: 10).key == .right)
        #expect(ReaderSwipe(x: 80, y: 10).key == .left)
        #expect(ReaderSwipe(x: -20, y: 0).key == nil)
        #expect(ReaderSwipe(x: -80, y: 70).key == nil)
    }

    private func highlight(at spine: Int, _ color: HighlightColorTag) throws -> Highlight {
        let anchor = try TextHighlightAnchor(
            locator: BookLocator(format: .epub, spineIndex: spine, resourceHref: "\(spine).xhtml", progression: 0),
            startOffset: 0, endOffset: 4, quote: TextQuoteSelector(exact: "text")
        )
        return Highlight(locatorData: try JSONEncoder().encode(anchor), selectedText: "text", colorTag: color.rawValue, book: nil)
    }

    private func annotations(_ highlights: [Highlight]) -> ReaderAnnotations {
        ReaderAnnotations(highlights: highlights, notes: [], page: { _ in nil }, chapter: { _, _ in nil })
    }
}
