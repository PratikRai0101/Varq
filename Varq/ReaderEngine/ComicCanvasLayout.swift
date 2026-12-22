import CoreGraphics

/// Where one or two comic pages go, and how large a canvas they need. The origin is the top left corner.
struct ComicCanvasLayout: Equatable {
    let canvas: CGSize
    let frames: [CGRect]

    init(pages: [CGSize], fit: ComicPageFit, viewport: CGSize, gap: CGFloat = VarqReaderLayout.comicPageGap) {
        let gaps = gap * CGFloat(max(pages.count - 1, 0))
        let sizes = pages.map { page -> CGSize in
            guard page.width > 0, page.height > 0 else { return .zero }
            switch fit {
            case .fitWidth:
                let width = (viewport.width - gaps) / CGFloat(pages.count)
                return CGSize(width: width, height: page.height * (width / page.width))
            case .fitHeight:
                return CGSize(width: page.width * (viewport.height / page.height), height: viewport.height)
            case .actualSize:
                return page
            }
        }
        let width = sizes.reduce(gaps) { $0 + $1.width }
        let canvas = CGSize(width: max(width, viewport.width), height: max(sizes.map(\.height).max() ?? 0, viewport.height))
        var x = max((canvas.width - width) / 2, 0)
        frames = sizes.map { size in
            defer { x += size.width + gap }
            return CGRect(origin: CGPoint(x: x, y: max((canvas.height - size.height) / 2, 0)), size: size)
        }
        self.canvas = canvas
    }
}
