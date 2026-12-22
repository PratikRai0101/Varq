import CoreGraphics

/// Small pictures of single pages, for formats with fixed pages.
@MainActor
protocol PageThumbnailProviding: AnyObject {
    func thumbnail(ofPage index: Int, fitting size: CGSize) async -> PlatformImage?
}

/// Pages that can be read larger or smaller than the window.
@MainActor
protocol PageZoomProviding: AnyObject {
    /// One is the page's own size.
    var zoom: Double { get }
    func setZoom(_ zoom: Double)
    /// Called when the reader pinches the page to another size.
    func setZoomHandler(_ handler: @escaping (Double) -> Void)
    /// Sizes the page to the window again and keeps it that way as the window changes.
    func setPageFit(_ pageFit: PDFPageFit)
}

enum PageZoom {
    static let range = 0.25...4.0
    private static let step = 0.25

    /// The next quarter up or down, so stepping always lands on round numbers.
    static func stepped(from zoom: Double, up: Bool) -> Double {
        let steps = zoom / step
        let next = up ? (steps + 0.01).rounded(.up) : (steps - 0.01).rounded(.down)
        return min(max(next * step, range.lowerBound), range.upperBound)
    }

    static func fitting(_ fit: PDFPageFit, page: CGSize, in view: CGSize, margin: CGFloat) -> Double? {
        let space = CGSize(width: view.width - margin * 2, height: view.height - margin * 2)
        guard page.width > 0, page.height > 0, space.width > 0, space.height > 0 else { return nil }
        let width = space.width / page.width
        let scale = Double(fit == .fitWidth ? width : min(width, space.height / page.height))
        return min(max(scale, range.lowerBound), range.upperBound)
    }
}
