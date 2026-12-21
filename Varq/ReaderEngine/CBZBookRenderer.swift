import AppKit
import Foundation
import ImageIO

@MainActor
protocol CBZPageView: AnyObject {
    var renderedView: NSView { get }

    func displayImages(at fileURLs: [URL]) throws
    func setPageFit(_ pageFit: ComicPageFit)
    func clearImage()
}

@MainActor
final class CBZImageView: NSScrollView, CBZPageView {
    private let canvasView = ComicImageCanvasView()

    var renderedView: NSView { self }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        configureScrollView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configureScrollView()
    }

    override func layout() {
        super.layout()
        canvasView.updateViewportSize(contentView.bounds.size)
    }

    func displayImages(at fileURLs: [URL]) throws {
        guard !fileURLs.isEmpty, fileURLs.count <= ComicImageCanvasView.maximumImageCount else {
            throw BookRendererError.invalidLocator
        }
        let images = try fileURLs.map { fileURL -> NSImage in
            guard let image = NSImage(contentsOf: fileURL) else {
                throw BookRendererError.cannotOpenDocument
            }
            return image
        }
        canvasView.images = images
        contentView.scroll(to: .zero)
        reflectScrolledClipView(contentView)
    }

    func setPageFit(_ pageFit: ComicPageFit) {
        canvasView.pageFit = pageFit
    }

    func clearImage() {
        canvasView.images = []
    }

    private func configureScrollView() {
        drawsBackground = false
        hasHorizontalScroller = true
        hasVerticalScroller = true
        autohidesScrollers = true
        documentView = canvasView
    }
}

@MainActor
private final class ComicImageCanvasView: NSView {
    static let maximumImageCount = 2

    var images: [NSImage] = [] {
        didSet { updateCanvasSize() }
    }
    var pageFit: ComicPageFit = .fitWidth {
        didSet { updateCanvasSize() }
    }

    private var viewportSize = NSSize(width: 1, height: 1)

    override var isFlipped: Bool { true }
    private var gaps: CGFloat { VarqReaderLayout.comicPageGap * CGFloat(max(images.count - 1, 0)) }

    func updateViewportSize(_ viewportSize: NSSize) {
        guard self.viewportSize != viewportSize else {
            return
        }
        self.viewportSize = viewportSize
        updateCanvasSize()
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let pageSizes = images.map(renderedSize(for:))
        var horizontalOrigin = max((bounds.width - pageSizes.reduce(gaps) { $0 + $1.width }) / 2, 0)
        for (image, pageSize) in zip(images, pageSizes) {
            let verticalOrigin = max((bounds.height - pageSize.height) / 2, 0)
            image.draw(
                in: NSRect(origin: NSPoint(x: horizontalOrigin, y: verticalOrigin), size: pageSize),
                from: .zero,
                operation: .sourceOver,
                fraction: 1,
                respectFlipped: true,
                hints: nil
            )
            horizontalOrigin += pageSize.width + VarqReaderLayout.comicPageGap
        }
    }

    private func updateCanvasSize() {
        let sizes = images.map(renderedSize(for:))
        let width = max(sizes.reduce(gaps) { $0 + $1.width }, viewportSize.width)
        let height = max(sizes.map(\.height).max() ?? 0, viewportSize.height)
        frame = NSRect(origin: .zero, size: NSSize(width: width, height: height))
        needsDisplay = true
    }

    private func renderedSize(for image: NSImage) -> NSSize {
        let imageSize = image.size
        guard imageSize.width > 0, imageSize.height > 0 else {
            return .zero
        }

        switch pageFit {
        case .fitWidth:
            let pageWidth = (viewportSize.width - gaps) / CGFloat(max(images.count, 1))
            return NSSize(width: pageWidth, height: imageSize.height * (pageWidth / imageSize.width))
        case .fitHeight:
            let pageHeight = viewportSize.height
            return NSSize(width: imageSize.width * (pageHeight / imageSize.height), height: pageHeight)
        case .actualSize:
            return imageSize
        }
    }
}

@MainActor
final class CBZBookRenderer: BookRenderer, VisiblePageProviding, PageThumbnailProviding {
    private let pageView: any CBZPageView
    private let publicationService: CbzPublicationService
    private let sessionStorage: ReaderSessionStorageService
    private var publication: CbzPublication?
    private var readingDirection: ComicReadingDirection = .leftToRight
    private var pageLayout: ComicPageLayout = .singlePage
    private var coverOnItsOwn = true
    private var currentPageURLs: [URL] = []
    private(set) var currentLocator: BookLocator?

    var view: NSView { pageView.renderedView }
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
        pageView = CBZImageView()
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

    func thumbnail(ofPage index: Int, fitting size: CGSize) async -> NSImage? {
        guard let publication, publication.pages.indices.contains(index) else { return nil }
        let url = publication.pages[index].fileURL
        // Scans are large, so they are read and shrunk away from the main thread.
        let image = await Task.detached(priority: .utility) { Self.thumbnail(at: url, longestSide: max(size.width, size.height)) }.value
        return image.map { NSImage(cgImage: $0, size: .zero) }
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
        guard let pageURL = currentPageURLs.first,
              let image = NSImage(contentsOf: pageURL) else {
            return nil
        }
        return image.cgImage(forProposedRect: nil, context: nil, hints: nil)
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
