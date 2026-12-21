import AppKit
import Foundation
import Testing
@testable import Varq

@MainActor
struct CBZBookRendererTests {
    @Test func rendererCloseReleasesItsOwnedExtractionWithoutTouchingAnotherReader() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let storage = ReaderSessionStorageService(rootDirectory: root)
        let firstPageView = FakeCBZPageView()
        let secondPageView = FakeCBZPageView()
        let first = CBZBookRenderer(pageView: firstPageView, sessionStorage: storage)
        let second = CBZBookRenderer(pageView: secondPageView, sessionStorage: storage)
        try await first.open(bookURL: fixtureURL)
        try await second.open(bookURL: fixtureURL)
        let firstPage = try #require(firstPageView.displayedURL)
        let secondPage = try #require(secondPageView.displayedURL)

        await first.close()
        try ReaderSessionStorageService(rootDirectory: root).cleanupStaleSessions()

        #expect(!FileManager.default.fileExists(atPath: firstPage.path))
        #expect(FileManager.default.fileExists(atPath: secondPage.path))
        await second.close()
        #expect(!FileManager.default.fileExists(atPath: secondPage.path))
    }

    @Test func displaysImagePagesAndNavigatesBySequence() async throws {
        let pageView = FakeCBZPageView()
        let renderer = CBZBookRenderer(pageView: pageView)

        try await renderer.open(bookURL: fixtureURL, at: nil)

        #expect(renderer.currentLocator?.format == .cbz)
        #expect(renderer.currentLocator?.spineIndex == 0)
        #expect(renderer.currentLocator?.resourceHref == "001.png")
        #expect(pageView.displayedURL?.lastPathComponent == "001.png")
        #expect(renderer.readingProgressFraction == 0)

        #expect(try await renderer.goForward())
        #expect(renderer.currentLocator?.spineIndex == 1)
        #expect(renderer.readingProgressFraction == 1)
        #expect(pageView.displayedURL?.lastPathComponent == "002.png")
        #expect(!(try await renderer.goForward()))

        #expect(try await renderer.goBackward())
        #expect(renderer.currentLocator?.spineIndex == 0)

        let thumbnail = try #require(await renderer.thumbnail(ofPage: 1, fitting: CGSize(width: 30, height: 45)))
        #expect(max(thumbnail.size.width, thumbnail.size.height) <= 45)
        #expect(await renderer.thumbnail(ofPage: 2, fitting: CGSize(width: 30, height: 45)) == nil)
    }

    @Test func suppliesTheCurrentComicPageForLocalOCR() async throws {
        let renderer = CBZBookRenderer(pageView: FakeCBZPageView())
        try await renderer.open(bookURL: fixtureURL, at: nil)

        #expect(try renderer.visiblePageImage() != nil)
    }

    @Test func appliesTheSelectedPageFit() async throws {
        let pageView = FakeCBZPageView()
        let renderer = CBZBookRenderer(pageView: pageView)
        try await renderer.open(bookURL: fixtureURL, at: nil)

        try await renderer.updateReadingAppearance(ReadingAppearance(comicPageFit: .actualSize))

        #expect(pageView.pageFit == .actualSize)
    }

    @Test func displaysTwoPagesForADualPageSpread() async throws {
        let pageView = FakeCBZPageView()
        let renderer = CBZBookRenderer(pageView: pageView)
        try await renderer.open(bookURL: fixtureURL, at: nil)

        try await renderer.updateReadingAppearance(ReadingAppearance(comicPageLayout: .dualPage, comicCoverOnItsOwn: false))

        #expect(pageView.displayedURLs.map(\.lastPathComponent) == ["001.png", "002.png"])
        #expect(!(try await renderer.goForward()))
    }

    @Test func showsTheCoverAloneThenMovesBySpread() async throws {
        let pageView = FakeCBZPageView()
        let renderer = CBZBookRenderer(pageView: pageView)
        try await renderer.open(bookURL: fixtureURL, at: nil)

        try await renderer.updateReadingAppearance(ReadingAppearance(comicPageLayout: .dualPage))

        #expect(pageView.displayedURLs.map(\.lastPathComponent) == ["001.png"])
        #expect(try await renderer.goForward())
        #expect(pageView.displayedURLs.map(\.lastPathComponent) == ["002.png"])
    }

    @Test func fitHeightPagesAreCentredInTheReader() throws {
        let pageView = CBZImageView(frame: NSRect(x: 0, y: 0, width: 400, height: 100))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).png")
        defer { try? FileManager.default.removeItem(at: url) }
        try solidImage(width: 50, height: 100).write(to: url)
        pageView.setPageFit(.fitHeight)
        try pageView.displayImages(at: [url])
        pageView.layoutSubtreeIfNeeded()

        let canvas = try #require(pageView.documentView)
        let bitmap = try #require(canvas.bitmapImageRepForCachingDisplay(in: canvas.bounds))
        canvas.cacheDisplay(in: canvas.bounds, to: bitmap)
        let scale = CGFloat(bitmap.pixelsWide) / canvas.bounds.width
        let row = bitmap.pixelsHigh / 2

        #expect((bitmap.colorAt(x: Int(200 * scale), y: row)?.alphaComponent ?? 0) > 0.9)
        #expect((bitmap.colorAt(x: Int(20 * scale), y: row)?.alphaComponent ?? 1) < 0.1)
        #expect((bitmap.colorAt(x: Int(380 * scale), y: row)?.alphaComponent ?? 1) < 0.1)
    }

    private func solidImage(width: Int, height: Int) throws -> Data {
        let representation = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0
        ))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: representation)
        NSColor.red.setFill()
        NSRect(x: 0, y: 0, width: width, height: height).fill()
        NSGraphicsContext.restoreGraphicsState()
        return try #require(representation.representation(using: .png, properties: [:]))
    }

    @Test func reversesNavigationForRightToLeftComics() async throws {
        let pageView = FakeCBZPageView()
        let renderer = CBZBookRenderer(pageView: pageView)
        let finalPage = try BookLocator(format: .cbz, spineIndex: 1, resourceHref: "002.png", progression: 0)
        try await renderer.open(bookURL: fixtureURL, at: finalPage)

        try await renderer.updateReadingAppearance(ReadingAppearance(comicReadingDirection: .rightToLeft))

        #expect(try await renderer.goForward())
        #expect(renderer.currentLocator?.spineIndex == 0)
        #expect(!(try await renderer.goForward()))
        #expect(try await renderer.goBackward())
        #expect(renderer.currentLocator?.spineIndex == 1)
    }

    @Test func restoresAPageFromItsCbzLocator() async throws {
        let pageView = FakeCBZPageView()
        let renderer = CBZBookRenderer(pageView: pageView)
        let locator = try BookLocator(format: .cbz, spineIndex: 1, resourceHref: "002.png", progression: 0)

        try await renderer.open(bookURL: fixtureURL, at: locator)

        #expect(renderer.currentLocator == locator)
        #expect(pageView.displayedURL?.lastPathComponent == "002.png")
    }

    private var fixtureURL: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/minimal.cbz")
    }
}

@MainActor
private final class FakeCBZPageView: CBZPageView {
    let renderedView = NSView()
    private(set) var displayedURL: URL?
    private(set) var displayedURLs: [URL] = []
    private(set) var pageFit: ComicPageFit?

    func displayImages(at fileURLs: [URL]) throws {
        displayedURLs = fileURLs
        displayedURL = fileURLs.last
    }

    func setPageFit(_ pageFit: ComicPageFit) {
        self.pageFit = pageFit
    }

    func clearImage() {
        displayedURL = nil
        displayedURLs = []
    }
}
