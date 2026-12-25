import AppKit
import Foundation
import PDFKit
import Testing
@testable import Varq

@MainActor
struct PDFBookRendererTests {
    @Test func opensAndNavigatesThePdfFixtureUsingBookLocators() async throws {
        let renderer = PDFBookRenderer(navigationView: FakePDFNavigationView())

        try await renderer.open(bookURL: pdfFixtureURL, at: nil)
        #expect(renderer.currentLocator?.spineIndex == 0)
        #expect(try await renderer.goBackward() == false)
        #expect(try await renderer.goForward() == false)

        let firstPageLocator = try BookLocator(format: .pdf, spineIndex: 0, progression: 0)
        try await renderer.go(to: firstPageLocator)
        #expect(renderer.currentLocator == firstPageLocator)
    }

    @Test func fitsThePageUntilTheReaderPicksASize() async throws {
        let renderer = PDFBookRenderer()
        renderer.view.setFrameSize(NSSize(width: 1_000, height: 800))
        let bookURL = try makeLetterSizedPDF()
        defer { try? FileManager.default.removeItem(at: bookURL) }
        try await renderer.open(bookURL: bookURL, at: nil)
        try await renderer.updateReadingAppearance(ReadingAppearance(pdfPageFit: .fitPage))
        let page = renderer.zoom
        renderer.setPageFit(.fitWidth)
        #expect(renderer.zoom > page)

        renderer.setZoom(1.25)
        renderer.view.setFrameSize(NSSize(width: 700, height: 800))
        try await renderer.updateViewport()
        try await renderer.updateReadingAppearance(ReadingAppearance(pageTone: .dark, pdfPageFit: .fitWidth))
        #expect(abs(renderer.zoom - 1.25) < 0.001)

        renderer.setPageFit(.fitPage)
        #expect(renderer.zoom < 1.25)
        #expect(await renderer.thumbnail(ofPage: 0, fitting: CGSize(width: 92, height: 120)) != nil)
        #expect(await renderer.thumbnail(ofPage: 9_999, fitting: CGSize(width: 92, height: 120)) == nil)
    }

    private func makeLetterSizedPDF() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).pdf")
        var page = CGRect(x: 0, y: 0, width: 612, height: 792)
        let context = try #require(CGContext(url as CFURL, mediaBox: &page, nil))
        context.beginPDFPage(nil)
        context.endPDFPage()
        context.closePDF()
        return url
    }

    @Test func zoomStepsLandOnQuarters() {
        #expect(PageZoom.stepped(from: 1.13, up: true) == 1.25)
        #expect(PageZoom.stepped(from: 1.25, up: true) == 1.5)
        #expect(PageZoom.stepped(from: 1.13, up: false) == 1)
        #expect(PageZoom.stepped(from: 0.25, up: false) == 0.25)
        #expect(PageZoom.stepped(from: 4, up: true) == 4)
        #expect(PageZoom.fitting(.fitWidth, page: .zero, in: CGSize(width: 10, height: 10), margin: 1) == nil)
    }

    @Test func suppliesTheCurrentPdfPageForLocalOCR() async throws {
        let renderer = PDFBookRenderer(navigationView: FakePDFNavigationView())
        try await renderer.open(bookURL: pdfFixtureURL, at: nil)

        #expect(try renderer.visiblePageImage() != nil)
    }

    @Test func createsAGeometricHighlightAnchorFromSelectedPdfText() async throws {
        let navigationView = FakePDFNavigationView()
        let renderer = PDFBookRenderer(navigationView: navigationView)
        try await renderer.open(bookURL: pdfFixtureURL, at: nil)
        let page = try #require(navigationView.document?.page(at: 0))
        let pageBounds = page.bounds(for: .mediaBox)
        let selectionBounds = CGRect(
            x: pageBounds.minX + pageBounds.width * 0.2,
            y: pageBounds.minY + pageBounds.height * 0.7,
            width: pageBounds.width * 0.5,
            height: pageBounds.height * 0.05
        )
        navigationView.textSelection = PDFTextSelection(
            text: "Selected PDF passage",
            bounds: selectionBounds,
            lineBounds: [selectionBounds]
        )

        let anchor = try #require(try await renderer.selectedTextHighlightAnchor())

        #expect(anchor.precision == .pdfSelectionGeometry)
        #expect(anchor.quote.exact == "Selected PDF passage")
        let restoredBounds = try #require(anchor.pdfSelectionRects?.first).rect(within: pageBounds)
        #expect(abs(restoredBounds.minX - selectionBounds.minX) < 0.001)
        #expect(abs(restoredBounds.minY - selectionBounds.minY) < 0.001)
        #expect(abs(restoredBounds.width - selectionBounds.width) < 0.001)
        #expect(abs(restoredBounds.height - selectionBounds.height) < 0.001)
    }

    @Test func preservesGeometryForEachSelectedPdfLine() async throws {
        let navigationView = FakePDFNavigationView()
        let renderer = PDFBookRenderer(navigationView: navigationView)
        try await renderer.open(bookURL: pdfFixtureURL, at: nil)
        let page = try #require(navigationView.document?.page(at: 0))
        let pageBounds = page.bounds(for: .mediaBox)
        let firstLine = CGRect(
            x: pageBounds.minX + pageBounds.width * 0.2,
            y: pageBounds.minY + pageBounds.height * 0.25,
            width: pageBounds.width * 0.5,
            height: pageBounds.height * 0.05
        )
        let secondLine = CGRect(
            x: pageBounds.minX + pageBounds.width * 0.2,
            y: pageBounds.minY + pageBounds.height * 0.35,
            width: pageBounds.width * 0.4,
            height: pageBounds.height * 0.05
        )
        navigationView.textSelection = PDFTextSelection(
            text: "A multi-line PDF passage",
            bounds: firstLine.union(secondLine),
            lineBounds: [firstLine, secondLine]
        )

        let anchor = try #require(try await renderer.selectedTextHighlightAnchor())

        #expect(anchor.pdfSelectionRects?.count == 2)
    }

    @Test func restoresPdfHighlightsUsingTheirSavedSelectionGeometry() async throws {
        let navigationView = FakePDFNavigationView()
        let renderer = PDFBookRenderer(navigationView: navigationView)
        try await renderer.open(bookURL: pdfFixtureURL, at: nil)
        let page = try #require(navigationView.document?.page(at: 0))
        let pageBounds = page.bounds(for: .mediaBox)
        let selectionBounds = CGRect(
            x: pageBounds.minX + pageBounds.width * 0.2,
            y: pageBounds.minY + pageBounds.height * 0.25,
            width: pageBounds.width * 0.5,
            height: pageBounds.height * 0.1
        )
        let anchor = try TextHighlightAnchor(
            pdfLocator: BookLocator(format: .pdf, spineIndex: 0, progression: 0),
            selectionRects: [try NormalizedPDFRect(rect: selectionBounds, within: pageBounds)],
            quote: TextQuoteSelector(exact: "Saved PDF passage")
        )
        let highlight = Highlight(
            locatorData: try JSONEncoder().encode(anchor),
            selectedText: anchor.quote.exact,
            colorTag: HighlightColorTag.saffron.rawValue
        )

        await renderer.renderHighlights([highlight])

        let annotation = try #require(page.annotations.first { $0.contents == "varq-highlight" })
        #expect(abs(annotation.bounds.minX - selectionBounds.minX) < 0.001)
        #expect(abs(annotation.bounds.minY - selectionBounds.minY) < 0.001)
        #expect(abs(annotation.bounds.width - selectionBounds.width) < 0.001)
        #expect(abs(annotation.bounds.height - selectionBounds.height) < 0.001)
        #expect(annotation.quadrilateralPoints?.count == 4)

        // Another highlight leaves this one where it is, or the page would show without it for a moment.
        let second = Highlight(locatorData: highlight.locatorData, selectedText: "", colorTag: HighlightColorTag.saffron.rawValue)
        await renderer.renderHighlights([highlight, second])
        #expect(page.annotations.contains { $0 === annotation })
        #expect(page.annotations.count { $0.contents == "varq-highlight" } == 2)

        second.colorTag = HighlightColorTag.highlightPink.rawValue
        await renderer.renderHighlights([highlight, second])
        #expect(page.annotations.contains { $0 === annotation })
        #expect(page.annotations.count { $0.contents == "varq-highlight" } == 2)

        await renderer.renderHighlights([second])
        #expect(!page.annotations.contains { $0 === annotation })
        await renderer.renderHighlights([])
        #expect(!page.annotations.contains { $0.contents == "varq-highlight" })
    }

    @Test func aStrokeAcrossAPdfTakesWholeWords() {
        let text = "He was not laughing now. The road" as NSString
        func words(_ location: Int, _ length: Int) -> String? {
            PDFWords.range(touching: NSRange(location: location, length: length), in: text).map(text.substring)
        }
        #expect(words(4, 5) == "was not")
        #expect(words(19, 3) == "now.")
        #expect(words(0, 1) == "He")
        #expect(words(30, 99) == "road")
        #expect(words(6, 1) == nil)
        #expect(words(40, 0) == nil)
    }

    @Test func rendersClickablePdfNoteMarkers() async throws {
        let navigationView = FakePDFNavigationView()
        let renderer = PDFBookRenderer(navigationView: navigationView)
        try await renderer.open(bookURL: pdfFixtureURL, at: nil)
        let page = try #require(navigationView.document?.page(at: 0))
        let locator = try BookLocator(format: .pdf, spineIndex: 0, progression: 0)
        let note = ReadingNote(
            anchorData: try JSONEncoder().encode(ReadingNoteAnchor(pageLocator: locator)),
            body: "A personal PDF note",
            colorTag: HighlightColorTag.highlightPink.rawValue
        )

        await renderer.renderNotes([note])

        let annotation = try #require(page.annotations.first {
            $0.userName == "varq-note:\(note.id.uuidString)"
        })
        #expect(annotation.contents == "A personal PDF note")
        #expect(annotation is NoteMarkerAnnotation)
    }

    @Test func appliesTheSelectedPageToneToThePdfView() async throws {
        let navigationView = FakePDFNavigationView()
        let renderer = PDFBookRenderer(navigationView: navigationView)

        try await renderer.updateReadingAppearance(ReadingAppearance(pageTone: .dark))

        #expect(navigationView.palette == .palette(for: .dark, nightStyle: .indigo))
    }

    @Test func rejectsAnEpubLocator() async throws {
        let renderer = PDFBookRenderer(navigationView: FakePDFNavigationView())
        try await renderer.open(bookURL: pdfFixtureURL, at: nil)
        let epubLocator = try BookLocator(
            format: .epub,
            spineIndex: 0,
            resourceHref: "chapter.xhtml",
            progression: 0
        )

        await #expect(throws: BookRendererError.incompatibleLocatorFormat(.epub)) {
            try await renderer.go(to: epubLocator)
        }
    }

    private var pdfFixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/minimal.pdf")
    }
}

@MainActor
private final class FakePDFNavigationView: NSView, PDFNavigationView {
    var document: PDFDocument?
    var textSelection: PDFTextSelection?
    private(set) var displayedPage: PDFPage?
    private(set) var palette: ReaderPalette?

    var renderedView: NSView { self }

    func selectedTextSelection(on page: PDFPage) -> PDFTextSelection? {
        textSelection
    }

    func go(to page: PDFPage) {
        displayedPage = page
    }

    func setPalette(_ palette: ReaderPalette) {
        self.palette = palette
    }
}
