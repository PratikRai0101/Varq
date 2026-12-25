#if os(iOS)
import UIKit

@MainActor
final class CBZImageView: UIScrollView, CBZPageView, UIScrollViewDelegate {
    private static let maximumImageCount = 2
    private let canvas = UIView()
    private var pages: [UIImageView] = []
    private var pageFit = ComicPageFit.fitWidth
    private var laidOut: ComicCanvasLayout?

    var renderedView: UIView { self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }

    private func configure() {
        delegate = self
        backgroundColor = .clear
        contentInsetAdjustmentBehavior = .never
        minimumZoomScale = 1
        maximumZoomScale = VarqLayout.comicMaximumZoom
        addSubview(canvas)
    }

    func displayImages(at fileURLs: [URL]) throws {
        guard !fileURLs.isEmpty, fileURLs.count <= Self.maximumImageCount else { throw BookRendererError.invalidLocator }
        let images = try fileURLs.map { url -> UIImage in
            guard let image = UIImage(contentsOfFile: url.path) else { throw BookRendererError.cannotOpenDocument }
            return image
        }
        show(images)
    }

    func setPageFit(_ pageFit: ComicPageFit) {
        self.pageFit = pageFit
        place()
    }

    func clearImage() { show([]) }

    var pageFrames: [CGRect] {
        pages.map { convert($0.bounds, from: $0).offsetBy(dx: -bounds.minX, dy: -bounds.minY) }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if layout != laidOut { place() }
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { canvas }

    private var layout: ComicCanvasLayout {
        ComicCanvasLayout(pages: pages.compactMap(\.image?.size), fit: pageFit, viewport: bounds.size)
    }

    private func show(_ images: [UIImage]) {
        pages.forEach { $0.removeFromSuperview() }
        pages = images.map { UIImageView(image: $0) }
        pages.forEach(canvas.addSubview)
        place()
        contentOffset = .zero
    }

    private func place() {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let layout = layout
        laidOut = layout
        zoomScale = 1
        canvas.frame = CGRect(origin: .zero, size: layout.canvas)
        contentSize = layout.canvas
        for (page, frame) in zip(pages, layout.frames) { page.frame = frame }
    }
}
#endif
