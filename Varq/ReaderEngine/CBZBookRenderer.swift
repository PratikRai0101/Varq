import Foundation
import ImageIO

@MainActor
protocol CBZPageView: AnyObject {
    var renderedView: PlatformView { get }

    func displayImages(at fileURLs: [URL]) throws
    func setPageFit(_ pageFit: ComicPageFit)
    func clearImage()
    /// Where the images are on screen, from the view's top left.
    var pageFrames: [CGRect] { get }
}

extension CBZPageView {
    var pageFrames: [CGRect] { [] }
}

@MainActor
final class CBZBookRenderer: BookRenderer, VisiblePageProviding, PageThumbnailProviding, InkPageProviding {
    private let pageView: any CBZPageView
    private let publicationService: CbzPublicationService
    private let sessionStorage: ReaderSessionStorageService
    private var publication: CbzPublication?
    private var readingDirection: ComicReadingDirection = .leftToRight
    private var pageLayout: ComicPageLayout = .singlePage
    private var coverOnItsOwn = true
    private var currentPageURLs: [URL] = []
    private(set) var currentLocator: BookLocator?

    var view: PlatformView { pageView.renderedView }
    let supportedFormat: BookFormat = .cbz
    var readingProgressFraction: Double {
        guard let publication, let currentLocator, publication.pages.count > 1 else {
            return 0
        }
        let lastVisiblePage = spreadLayout(for: publication).pages(containing: currentLocator.spineIndex).last
            ?? currentLocator.spineIndex
        return min(max(Double(lastVisiblePage) / Double(publication.pages.count - 1), 0), 1)
    }

    var pagePosition: ReaderPagePosition? {
        guard let publication, let currentLocator else { return nil }
        let pages = spreadLayout(for: publication).pages(containing: currentLocator.spineIndex)
        return ReaderPagePosition(
            firstPage: (pages.first ?? currentLocator.spineIndex) + 1,
            lastPage: pages.last.map { $0 + 1 },
            pageCount: publication.pages.count
        )
    }

    init() {
        pageView = CBZImageView(frame: .zero)
        publicationService = CbzPublicationService()
        sessionStorage = .shared
    }

    init(
        pageView: any CBZPageView,
        publicationService: CbzPublicationService = CbzPublicationService(),
        sessionStorage: ReaderSessionStorageService? = nil
    ) {
        self.pageView = pageView
        self.publicationService = publicationService
        self.sessionStorage = sessionStorage ?? .shared
    }

    func open(bookURL: URL, at locator: BookLocator? = nil) async throws {
        await close()

        let rootDirectory = try sessionStorage.makeDirectory()
        let publication: CbzPublication
        do {
            publication = try await publicationService.extract(at: bookURL, into: rootDirectory)
        } catch {
            try? sessionStorage.removeDirectory(rootDirectory)
            throw error
        }
        self.publication = publication

        let initialLocator = try locator ?? BookLocator(
            format: .cbz,
            spineIndex: 0,
            progression: 0
        )
        do {
            try await go(to: initialLocator)
        } catch {
            await close()
            throw error
        }
    }

    func updateReadingAppearance(_ appearance: ReadingAppearance) async throws {
        readingDirection = appearance.comicReadingDirection
        pageLayout = appearance.comicPageLayout
        coverOnItsOwn = appearance.comicCoverOnItsOwn
        pageView.setPageFit(appearance.comicPageFit)
        if let currentLocator {
            try await go(to: currentLocator)
        }
    }

    func pageNumber(for locator: BookLocator) -> Int? { locator.spineIndex + 1 }

    func close() async {
        if let publication {
            // Failed removal stays tracked and is retried before new allocation.
            try? sessionStorage.removeDirectory(publication.rootDirectory)
        }
        publication = nil
        currentPageURLs = []
        currentLocator = nil
        pageView.clearImage()
    }

    func thumbnail(ofPage index: Int, fitting size: CGSize) async -> PlatformImage? {
        guard let publication, publication.pages.indices.contains(index) else { return nil }
        let url = publication.pages[index].fileURL
        // Scans are large, so they are read and shrunk away from the main thread.
        let image = await Task.detached(priority: .utility) { Self.thumbnail(at: url, longestSide: max(size.width, size.height)) }.value
        return image.map { PlatformImage.image(from: $0) }
    }

    nonisolated private static func thumbnail(at url: URL, longestSide: CGFloat) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(longestSide),
        ] as CFDictionary)
    }

    func visiblePageImage() throws -> CGImage? {
        guard let pageURL = currentPageURLs.first, let source = CGImageSourceCreateWithURL(pageURL as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    func goForward() async throws -> Bool {
        try await navigate(towardsEnd: readingDirection == .leftToRight)
    }

    func goBackward() async throws -> Bool {
        try await navigate(towardsEnd: readingDirection == .rightToLeft)
    }

    func go(to locator: BookLocator) async throws {
        guard locator.format == supportedFormat else {
            throw BookRendererError.incompatibleLocatorFormat(locator.format)
        }
        guard let publication,
              publication.pages.indices.contains(locator.spineIndex) else {
            throw BookRendererError.invalidLocator
        }

        let page = publication.pages[locator.spineIndex]
        guard locator.resourceHref == nil || locator.resourceHref == page.archivePath else {
            throw BookRendererError.invalidLocator
        }
        let pageURLs = visiblePageURLs(startingAt: locator.spineIndex, in: publication)
        try pageView.displayImages(at: pageURLs)
        currentPageURLs = pageURLs
        currentLocator = try pageLocator(for: locator.spineIndex, in: publication)
    }

    private func navigate(towardsEnd: Bool) async throws -> Bool {
        guard let currentLocator, let publication else {
            return false
        }
        let spreads = spreadLayout(for: publication)
        let destination = towardsEnd
            ? spreads.nextPage(after: currentLocator.spineIndex)
            : spreads.previousPage(before: currentLocator.spineIndex)
        guard let destination else { return false }
        try await go(to: pageLocator(for: destination, in: publication))
        return true
    }

    func placesOnScreen() async -> [PagePlace] {
        guard let publication, let currentLocator else { return [] }
        return spreadLayout(for: publication).pagesOnScreen(containing: currentLocator.spineIndex).map { PagePlace(spineIndex: $0) }
    }

    var inkFrames: [CGRect] { pageView.pageFrames }

    private func spreadLayout(for publication: CbzPublication) -> ComicSpreadLayout {
        ComicSpreadLayout(
            pageCount: publication.pages.count,
            layout: pageLayout,
            direction: readingDirection,
            coverOnItsOwn: coverOnItsOwn
        )
    }

    private func visiblePageURLs(startingAt pageIndex: Int, in publication: CbzPublication) -> [URL] {
        spreadLayout(for: publication)
            .pagesOnScreen(containing: pageIndex)
            .map { publication.pages[$0].fileURL }
    }

    private func pageLocator(for pageIndex: Int, in publication: CbzPublication) throws -> BookLocator {
        try BookLocator(
            format: .cbz,
            spineIndex: pageIndex,
            resourceHref: publication.pages[pageIndex].archivePath,
            progression: 0
        )
    }
}
