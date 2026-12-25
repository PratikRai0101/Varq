import CoreGraphics
import PencilKit
#if os(iOS)
import UIKit
#endif

/// Turns drawings stored page by page into one canvas over everything on screen, and back.
/// A stored page is always `pageWidth` wide, so writing keeps its place at every size and zoom.
struct PageInkService {
    static let pageWidth: CGFloat = 768
    /// Room around the pages, because people write in the margins too.
    static let margin: CGFloat = 768
    /// The longest side of a list's picture, in pixels.
    private static let previewSide: CGFloat = 640

    /// How the canvas lies over the view.
    struct Placement: Equatable {
        let scale: CGFloat
        /// The canvas point in the view's top left corner, in canvas units.
        let origin: CGPoint
        let canvas: CGSize

        init?(frames: [CGRect]) {
            guard let first = frames.first, first.width > 0, first.height > 0 else { return nil }
            scale = first.width / PageInkService.pageWidth
            origin = CGPoint(x: PageInkService.margin - first.minX / scale, y: PageInkService.margin - first.minY / scale)
            let pages = frames.dropFirst().reduce(first) { $0.union($1) }
            canvas = CGSize(width: pages.width / scale + PageInkService.margin * 2, height: pages.height / scale + PageInkService.margin * 2)
        }
    }

    func canvas(of pages: [PKDrawing], in frames: [CGRect]) -> PKDrawing {
        zip(pages, transforms(for: frames)).reduce(into: PKDrawing()) { canvas, page in
            canvas.append(page.0.transformed(using: page.1))
        }
    }

    /// Each stroke goes to the page it is nearest to.
    func pages(of canvas: PKDrawing, in frames: [CGRect]) -> [PKDrawing] {
        let transforms = transforms(for: frames)
        guard !transforms.isEmpty else { return [] }
        var strokes = Array(repeating: [PKStroke](), count: transforms.count)
        let middles = transforms.map { CGPoint(x: Self.pageWidth / 2, y: 0).applying($0).x }
        for stroke in canvas.strokes {
            let x = stroke.renderBounds.midX
            let nearest = middles.indices.min { abs(middles[$0] - x) < abs(middles[$1] - x) } ?? 0
            strokes[nearest].append(stroke)
        }
        return zip(strokes, transforms).map { PKDrawing(strokes: $0).transformed(using: $1.inverted()) }
    }

    /// A small picture of the strokes alone, for lists.
    func preview(of data: Data, isOnDark: Bool) -> PlatformImage? {
        guard let drawing = try? PKDrawing(data: data), !drawing.strokes.isEmpty else { return nil }
        let area = drawing.bounds
        let scale = min(Self.previewSide / max(area.width, area.height, 1), 2)
        #if os(macOS)
        return drawing.image(from: area, scale: scale)
        #else
        var image: UIImage?
        // Black ink turns white on dark ground.
        UITraitCollection(userInterfaceStyle: isOnDark ? .dark : .light).performAsCurrent {
            image = drawing.image(from: area, scale: scale)
        }
        return image
        #endif
    }

    /// From each page's own units to the canvas.
    private func transforms(for frames: [CGRect]) -> [CGAffineTransform] {
        guard let first = frames.first, let placement = Placement(frames: frames) else { return [] }
        return frames.map { frame in
            CGAffineTransform(
                translationX: Self.margin + (frame.minX - first.minX) / placement.scale,
                y: Self.margin + (frame.minY - first.minY) / placement.scale
            ).scaledBy(x: frame.width / first.width, y: frame.width / first.width)
        }
    }
}
