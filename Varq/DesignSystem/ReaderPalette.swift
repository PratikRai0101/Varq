import SwiftUI

/// Colours for one page tone. The same values reach SwiftUI, PDFKit and the EPUB stylesheet.
struct ReaderPalette: Equatable, Sendable {
    let page: VarqColor
    let ink: VarqColor
    let inkSecondary: VarqColor
    let rule: VarqColor
    let raised: VarqColor
    /// What shows around a PDF's own white pages.
    let surround: VarqColor
    /// Marks the place in the book and fills the primary button.
    let sun: VarqColor
    let onSun: VarqColor
    let isDark: Bool
    var highlightPaper = HighlightPaper.light

    static func palette(for tone: ReaderPageTone, nightStyle: VarqDarkTheme) -> ReaderPalette {
        var palette = colors(for: tone, nightStyle: nightStyle)
        palette.highlightPaper = tone == .eink ? .eink : palette.isDark ? .dark : .light
        return palette
    }

    private static func colors(for tone: ReaderPageTone, nightStyle: VarqDarkTheme) -> ReaderPalette {
        switch tone {
        case .light:
            make(page: 0xF5EFE3, ink: 0x2E2717, secondary: 0x6B5C42, raised: 0xFBF8F1, surround: 0xE6DDCB, rule: 0.14, isDark: false)
        case .sepia:
            make(page: 0xF0E6D2, ink: 0x2E2717, secondary: 0x6E5A35, raised: 0xF8F1E3, surround: 0xE0D3B8, rule: 0.16, isDark: false)
        case .eink:
            make(page: 0xE6E6E6, ink: 0x1A1A1A, secondary: 0x4D4D4D, raised: 0xF0F0F0, surround: 0xD4D4D4, rule: 0.24, isDark: false, sun: 0x2B2B2B, onSun: 0xF0F0F0)
        case .dark:
            switch nightStyle {
            case .indigo:
                make(page: 0x1B2246, ink: 0xE9E4D8, secondary: 0xBAC0DC, raised: 0x252D57, surround: 0x141936, rule: 0.14, isDark: true)
            case .black:
                make(page: 0x000000, ink: 0xDAD5C9, secondary: 0xA5A198, raised: 0x17181C, surround: 0x000000, rule: 0.18, isDark: true)
            case .monochrome:
                make(page: 0x000000, ink: 0xE4E4E7, secondary: 0xA3A3A7, raised: 0x1C1C1E, surround: 0x000000, rule: 0.18, isDark: true, sun: 0xF5F5F7, onSun: 0x141414)
            }
        }
    }

    private static func make(
        page: UInt32, ink: UInt32, secondary: UInt32, raised: UInt32, surround: UInt32, rule: Double, isDark: Bool,
        sun: UInt32 = 0xF2B544, onSun: UInt32 = 0x1C2348
    ) -> ReaderPalette {
        ReaderPalette(
            page: VarqColor(page),
            ink: VarqColor(ink),
            inkSecondary: VarqColor(secondary),
            rule: VarqColor(ink, opacity: rule),
            raised: VarqColor(raised),
            surround: VarqColor(surround),
            sun: VarqColor(sun),
            onSun: VarqColor(onSun),
            isDark: isDark
        )
    }
}
