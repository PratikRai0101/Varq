import SwiftUI

/// Title sizes for the sky, biggest first. A title takes the first one that fits its width and line count.
struct HeroTitleStyle: Equatable {
    let size: CGFloat
    let tracking: CGFloat
    let lineLimit: Int
    /// Narrower than this, two lines at this size would push the text under them out of the sky.
    var minimumWidth: CGFloat = 0

    static let desk = [
        HeroTitleStyle(size: 92, tracking: -2.6, lineLimit: 1),
        HeroTitleStyle(size: 76, tracking: -2, lineLimit: 2, minimumWidth: 400),
        HeroTitleStyle(size: 56, tracking: -1.2, lineLimit: 2),
        HeroTitleStyle(size: 44, tracking: -0.8, lineLimit: 3),
    ]

    static func pad(first size: CGFloat) -> [HeroTitleStyle] {
        [
            HeroTitleStyle(size: size, tracking: -1.8, lineLimit: 1),
            HeroTitleStyle(size: 52, tracking: -1.2, lineLimit: 2),
            HeroTitleStyle(size: 42, tracking: -0.8, lineLimit: 3),
        ]
    }

    var font: Font { .system(size: size, design: .serif) }

    static func fitting(_ title: String, in width: CGFloat, steps: [HeroTitleStyle] = desk) -> HeroTitleStyle {
        steps.first { width >= $0.minimumWidth && $0.fits(title, in: width) } ?? steps[steps.count - 1]
    }

    private func fits(_ title: String, in width: CGFloat) -> Bool {
        let base = PlatformFont.systemFont(ofSize: size)
        let font = base.fontDescriptor.withDesign(.serif).flatMap { PlatformFont(descriptor: $0, size: size) } ?? base
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .kern: tracking]
        // A word wider than the column would be broken in the middle.
        let widestWord = title.split(separator: " ").map { NSAttributedString(string: String($0), attributes: attributes).size().width }.max() ?? 0
        guard widestWord <= width else { return false }
        let line = NSAttributedString(string: "X", attributes: attributes).size().height
        let bounds = NSAttributedString(string: title, attributes: attributes).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil
        )
        return bounds.height <= line * (CGFloat(lineLimit) + 0.5)
    }
}
