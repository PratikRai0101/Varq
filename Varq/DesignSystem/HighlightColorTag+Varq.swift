import SwiftUI

extension HighlightColorTag {
    /// The colour itself: dots, rules beside quotes and swatches.
    var swatch: VarqColor {
        switch self {
        case .saffron: VarqColor(0xE6AA5A)
        case .terracotta: VarqColor(0xB5502A)
        case .maroon: VarqColor(0x7A2E1D)
        case .highlightGreen: VarqColor(0x92E66B)
        case .highlightYellow: VarqColor(0xF6E65C)
        case .highlightRed: VarqColor(0xFF6B6B)
        case .highlightPink: VarqColor(0xFF7EB6)
        }
    }

    var varqColor: Color { swatch.color }

    /// How a highlight looks on the page. Every fill keeps the text on it above 4.5:1.
    func ink(on paper: HighlightPaper) -> HighlightInk {
        if paper == .eink { return einkInk }
        let isDark = paper == .dark
        let fill: Double
        switch self {
        case .highlightYellow: fill = isDark ? 0.20 : 0.55
        case .saffron: fill = isDark ? 0.36 : 0.50
        case .highlightGreen: fill = isDark ? 0.22 : 0.45
        case .highlightPink: fill = isDark ? 0.28 : 0.38
        case .highlightRed: fill = isDark ? 0.30 : 0.38
        case .terracotta: fill = isDark ? 0.42 : 0.30
        case .maroon: fill = isDark ? 0.60 : 0.24
        }
        // Yellow turns muddy on a dark page, so its text brightens and a line carries the colour.
        let isUnderlined = isDark && self == .highlightYellow
        return HighlightInk(
            fill: VarqColor(swatch.hex, opacity: fill),
            text: isUnderlined ? VarqColor(0xFFF4BF) : nil,
            underline: isUnderlined ? VarqColor(swatch.hex, opacity: 0.70) : nil
        )
    }

    /// Every color its own gray, in the order the swatches turn gray in, over a line that shows the palest.
    private var einkInk: HighlightInk {
        let fill = switch self {
        case .highlightYellow: 0.10
        case .highlightGreen: 0.14
        case .saffron: 0.18
        case .highlightPink: 0.22
        case .highlightRed: 0.26
        case .terracotta: 0.30
        case .maroon: 0.34
        }
        return HighlightInk(fill: VarqColor(0x1A1A1A, opacity: fill), text: nil, underline: VarqColor(0x1A1A1A, opacity: 0.55))
    }
}

/// What a highlight is laid on.
enum HighlightPaper {
    case light
    case dark
    case eink
}

struct HighlightInk: Equatable {
    let fill: VarqColor
    /// Nil keeps the page's own ink.
    let text: VarqColor?
    let underline: VarqColor?
}
