#if os(macOS)
import AppKit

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

    var pageFrames: [CGRect] {
        let origin = contentView.bounds.origin
        return canvasView.pageFrames.map { $0.offsetBy(dx: canvasView.frame.minX - origin.x, dy: canvasView.frame.minY - origin.y) }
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
    private var layout: ComicCanvasLayout { ComicCanvasLayout(pages: images.map(\.size), fit: pageFit, viewport: viewportSize) }

    var pageFrames: [CGRect] { layout.frames }

    override var isFlipped: Bool { true }

    func updateViewportSize(_ viewportSize: NSSize) {
        guard self.viewportSize != viewportSize else {
            return
        }
        self.viewportSize = viewportSize
        updateCanvasSize()
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        for (image, frame) in zip(images, layout.frames) {
            image.draw(in: frame, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        }
    }

    private func updateCanvasSize() {
        frame = NSRect(origin: .zero, size: layout.canvas)
        needsDisplay = true
    }
}
#endif
