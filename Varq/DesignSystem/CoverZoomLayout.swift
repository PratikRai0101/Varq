import CoreGraphics

/// How a cover grows into its page, from the Blue hour motion prototype.
enum CoverZoomLayout {
    /// Part of the way over which something fades.
    struct Fade {
        let start: Double
        let end: Double

        func amount(at progress: Double) -> Double { min(max((progress - start) / (end - start), 0), 1) }
    }

    static let liftOffset = CGSize(width: -8, height: -16)
    static let liftDegrees = -4.0
    static let liftScale = 1.06
    static let shadowRadius: CGFloat = 20
    static let shadowOffset = CGSize(width: 12, height: 18)
    /// How much of the shelf stays visible behind a lifted cover.
    static let shelfOpacity = 0.35
    static let coverFade = Fade(start: 0.25, end: 0.7)
    static let pageFade = Fade(start: 0.8, end: 1)

    static func frame(from start: CGRect, to size: CGSize, progress: Double) -> CGRect {
        CGRect(
            x: start.minX * (1 - progress), y: start.minY * (1 - progress),
            width: max(start.width + (size.width - start.width) * progress, 0),
            height: max(start.height + (size.height - start.height) * progress, 0)
        )
    }
}
