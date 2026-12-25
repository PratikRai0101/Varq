import Foundation
import Testing
@testable import Varq

@MainActor
struct ReaderAnnotationsTests {
    @Test func matchesNotesToTheirHighlights() throws {
        let highlighted = try anchor(spine: 1, 10, 20)
        let highlight = try highlight(highlighted, .highlightYellow)
        let attached = try note("Attached", ReadingNoteAnchor(textSelection: highlighted))
        let pageNote = try note("On the page", ReadingNoteAnchor(pageLocator: locator(spine: 0)))
        let annotations = annotations([highlight], [attached, pageNote])

        #expect(annotations.highlights.count == 1)
        #expect(annotations.highlights.first?.noteText == "Attached")
        #expect(annotations.notes.map(\.noteText) == ["Attached", "On the page"])
        #expect(annotations.notes.last?.highlight == nil)
    }

    @Test func keepsNotesSavedOnTheHighlightItself() throws {
        let old = try highlight(anchor(spine: 0, 1, 5), .maroon)
        old.note = "From before notes had their own record"
        #expect(annotations([old], []).notes.map(\.noteText) == [old.note])
    }

    @Test func groupsByChapterWithTheLatestPlaceFirst() throws {
        let highlights = [
            try highlight(anchor(spine: 0, 5, 9), .saffron),
            try highlight(anchor(spine: 1, 5, 9), .highlightYellow),
            try highlight(anchor(spine: 1, 40, 49), .highlightYellow),
        ]
        let annotations = annotations(highlights, [])
        let groups = ReaderAnnotations.groups(of: annotations.highlights)

        #expect(groups.map { $0.chapter?.title } == ["Chapter 1", "Chapter 0"])
        #expect(groups.first?.items.map(\.id) == [highlights[2].id, highlights[1].id])
        #expect(annotations.colorCounts.map(\.color) == [.highlightYellow, .saffron])
        #expect(annotations.colorCounts.map(\.count) == [2, 1])
    }

    @Test func overlapNeedsTheSameChapterAndSharedText() throws {
        #expect(try anchor(spine: 0, 0, 10).overlaps(anchor(spine: 0, 9, 12)))
        #expect(try !anchor(spine: 0, 0, 10).overlaps(anchor(spine: 0, 10, 12)))
        #expect(try !anchor(spine: 0, 0, 10).overlaps(anchor(spine: 1, 0, 10)))
    }

    @Test func datesReadAsPeopleSayThem() throws {
        let calendar = Calendar(identifier: .gregorian)
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 21, minute: 31)))
        #expect(ReaderAnnotation.dateLabel(now, now: now, calendar: calendar).hasPrefix("Today, "))
        let lastYear = try #require(calendar.date(byAdding: .year, value: -1, to: now))
        #expect(ReaderAnnotation.dateLabel(lastYear, now: now, calendar: calendar).contains("2025"))
        let lastWeek = try #require(calendar.date(byAdding: .day, value: -7, to: now))
        #expect(!ReaderAnnotation.dateLabel(lastWeek, now: now, calendar: calendar).contains("2026"))
    }

    private func annotations(_ highlights: [Highlight], _ notes: [ReadingNote]) -> ReaderAnnotations {
        ReaderAnnotations(highlights: highlights, notes: notes, page: { $0.locator.spineIndex * 10 + 1 }) { locator, _ in
            ReaderTableOfContentsEntry(id: locator.spineIndex, title: "Chapter \(locator.spineIndex)", locator: locator)
        }
    }

    private func locator(spine: Int) throws -> BookLocator {
        try BookLocator(format: .epub, spineIndex: spine, resourceHref: "\(spine).xhtml", progression: 0)
    }

    private func anchor(spine: Int, _ start: Int, _ end: Int) throws -> TextHighlightAnchor {
        try TextHighlightAnchor(locator: locator(spine: spine), startOffset: start, endOffset: end, quote: TextQuoteSelector(exact: "text"))
    }

    private func highlight(_ anchor: TextHighlightAnchor, _ color: HighlightColorTag) throws -> Highlight {
        Highlight(locatorData: try JSONEncoder().encode(anchor), selectedText: "text", colorTag: color.rawValue)
    }

    private func note(_ body: String, _ anchor: ReadingNoteAnchor) throws -> ReadingNote {
        ReadingNote(anchorData: try JSONEncoder().encode(anchor), selectedText: anchor.selectedText, body: body, colorTag: "saffron")
    }
}
