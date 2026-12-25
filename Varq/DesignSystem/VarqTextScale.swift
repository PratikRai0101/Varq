import SwiftUI

/// How much bigger than drawn the interface is set, following the iPad's text size. The Mac has no such setting.
struct VarqTextScale: Equatable {
    /// 1 at the system's standard size and below, 2 at its largest.
    let factor: CGFloat
    /// One of the accessibility sizes, where layouts change instead of only growing.
    let isLarge: Bool

    init(_ size: DynamicTypeSize = .large, isTouch: Bool = VarqDevice.isTouch) {
        guard isTouch else {
            factor = 1
            isLarge = false
            return
        }
        isLarge = size.isAccessibilitySize
        factor = switch size {
        case .xLarge: 1.1
        case .xxLarge: 1.2
        case .xxxLarge: 1.3
        case .accessibility1: 1.4
        case .accessibility2: 1.55
        case .accessibility3: 1.7
        case .accessibility4: 1.85
        case .accessibility5: 2
        default: 1
        }
    }

    var isGrown: Bool { factor > 1 }

    /// Text you read or operate, and the rows made of it.
    func callAsFunction(_ value: CGFloat) -> CGFloat { value * factor }

    /// Display titles, which are big already, and controls, which have room around their label.
    func gently(_ value: CGFloat) -> CGFloat { value * (1 + (factor - 1) / 2) }

    /// Columns beside a page or a shelf, which keep their width until the text needs more.
    func column(_ value: CGFloat) -> CGFloat { value * (1 + max(factor - 1.4, 0) / 2) }
}

extension EnvironmentValues {
    var varqTextScale: VarqTextScale { VarqTextScale(dynamicTypeSize) }
}

/// A type style. It becomes a font at the size the reader has asked for.
struct VarqFont: Equatable {
    enum Growth {
        case full, gentle
        /// Display type that is large enough at every setting.
        case held
    }

    var size: CGFloat
    var weight = Font.Weight.regular
    var design = Font.Design.default
    var isItalic = false
    /// A typeface other than the system's.
    var family: String?
    var growth = Growth.full

    func font(_ scale: VarqTextScale) -> Font {
        let points = switch growth {
        case .full: scale(size)
        case .gentle: scale.gently(size)
        case .held: size
        }
        if let family { return .custom(family, fixedSize: points) }
        let font = Font.system(size: points, weight: weight, design: design)
        return isItalic ? font.italic() : font
    }
}

private struct VarqFontModifier: ViewModifier {
    @Environment(\.varqTextScale) private var scale
    let font: VarqFont

    func body(content: Content) -> some View { content.font(font.font(scale)) }
}

private struct ScaledFrame: ViewModifier {
    @Environment(\.varqTextScale) private var scale
    let width: CGFloat?
    let height: CGFloat?

    func body(content: Content) -> some View {
        content.frame(width: width.map(scale.gently), height: height.map(scale.gently))
    }
}

private struct ScaledMinimumHeight: ViewModifier {
    @Environment(\.varqTextScale) private var scale
    let height: CGFloat

    func body(content: Content) -> some View { content.frame(minHeight: scale.gently(height)) }
}

private struct ScrollsWithLargeText: ViewModifier {
    @Environment(\.varqTextScale) private var scale

    func body(content: Content) -> some View {
        if scale.isLarge {
            ScrollView { content }.scrollBounceBehavior(.basedOnSize)
        } else {
            content
        }
    }
}

extension View {
    func font(_ font: VarqFont) -> some View { modifier(VarqFontModifier(font: font)) }

    /// A control's frame, growing with the text inside it.
    func scaledFrame(width: CGFloat? = nil, height: CGFloat? = nil) -> some View {
        modifier(ScaledFrame(width: width, height: height))
    }

    func scaledFrame(minHeight: CGFloat) -> some View { modifier(ScaledMinimumHeight(height: minHeight)) }

    /// Bars keep one height, so their text stops at the first accessibility size. Holding a tool shows its name large.
    func varqBarTextSize() -> some View { dynamicTypeSize(...DynamicTypeSize.accessibility1) }

    /// Lets a sheet or popover scroll once large text makes it taller than the screen.
    func scrollsWithLargeText() -> some View { modifier(ScrollsWithLargeText()) }

    /// Text that belongs to a drawing, such as a cover or a badge, keeps the size it was drawn at.
    func varqFixedTextSize() -> some View { dynamicTypeSize(.large) }
}
