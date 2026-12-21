import SwiftUI

enum VarqWebColor {
    static let indigo = "#241F3D"
    static let black = "#000000"
    static let blackSurface = "#121212"
    static let monochromeSurface = "#1C1C1E"
    static let monochromeInk = "#F5F5F7"
    static let parchment = "#F5EFE3"
    static let sepia = "#F0E6D2"
    static let inkLight = "#2E2717"
    static let inkDark = "#EDE4D0"
    static let saffron = "#E6AA5A"
    static let terracotta = "#B5502A"
    static let maroon = "#7A2E1D"
    static let highlightGreen = "#92E66B"
    static let highlightYellow = "#F6E65C"
    static let highlightRed = "#FF6B6B"
    static let highlightPink = "#FF7EB6"
}

extension Color {
    static let varqTurnShadowDeep = Color(red: 110.0 / 255.0, green: 60.0 / 255.0, blue: 30.0 / 255.0).opacity(0.30)
    static let varqTurnShadowSoft = varqTerracotta.opacity(0.16)
    static let varqIndigo = Color(red: 36.0 / 255.0, green: 31.0 / 255.0, blue: 61.0 / 255.0)
    static let varqIndigoLight = Color(red: 58.0 / 255.0, green: 49.0 / 255.0, blue: 96.0 / 255.0)
    static let varqErrorSurface = VarqColor(0xF7DCD3).color
    static let varqErrorInk = VarqColor(0x5E1F12).color
    static let varqErrorButton = VarqColor(0xFBF1EC).color
    static let varqErrorIcon = VarqColor(0x8E2A17).color
    static let varqDestructive = VarqColor(0xB23A2B).color
    static let varqOnDestructive = VarqColor(0xFBF1EC).color
    static let varqCountBadge = VarqColor(0xC4342B).color
    static let varqCoverBadge = VarqColor(0x141834, opacity: 0.78).color
    static let varqOnCoverBadge = VarqColor(0xF6F1E7).color
    static let varqComicStage = VarqColor(0x141936).color
    static let varqComicRaised = VarqColor(0x2A3466).color
    static let varqComicInk = VarqColor(0xF6F1E7).color
    static let varqSelectionBar = VarqColor(0x2E2717).color
    static let varqOnSelectionBar = VarqColor(0xF8F1E3).color
    static let varqCardShadow = VarqColor(0x1C2348, opacity: 0.45).color
    /// Backgrounds for covers set in type when a book has no cover art.
    static let varqTypesetCovers = [VarqColor(0x3C4A63).color, VarqColor(0x5A4A3C).color, VarqColor(0x2F4A48).color]
    static let varqTypesetUnknownCover = VarqColor(0x565A6C).color
    static let varqTypesetInk = VarqColor(0xEDEBE2).color
    static let varqBlack = Color.black
    static let varqBlackSurface = Color(red: 18.0 / 255.0, green: 18.0 / 255.0, blue: 18.0 / 255.0)
    static let varqMonochromeSurface = Color(red: 28.0 / 255.0, green: 28.0 / 255.0, blue: 30.0 / 255.0)
    static let varqMonochromeInk = Color(red: 245.0 / 255.0, green: 245.0 / 255.0, blue: 247.0 / 255.0)
    static let varqParchment = Color(red: 245.0 / 255.0, green: 239.0 / 255.0, blue: 227.0 / 255.0)
    static let varqParchmentDeep = Color(red: 237.0 / 255.0, green: 228.0 / 255.0, blue: 208.0 / 255.0)
    static let varqSepia = Color(red: 240.0 / 255.0, green: 230.0 / 255.0, blue: 210.0 / 255.0)
    static let varqSaffron = Color(red: 230.0 / 255.0, green: 170.0 / 255.0, blue: 90.0 / 255.0)
    static let varqTerracotta = Color(red: 181.0 / 255.0, green: 80.0 / 255.0, blue: 42.0 / 255.0)
    static let varqMaroon = Color(red: 122.0 / 255.0, green: 46.0 / 255.0, blue: 29.0 / 255.0)
    static let varqHighlightGreen = Color(red: 146.0 / 255.0, green: 230.0 / 255.0, blue: 107.0 / 255.0)
    static let varqHighlightYellow = Color(red: 246.0 / 255.0, green: 230.0 / 255.0, blue: 92.0 / 255.0)
    static let varqHighlightRed = Color(red: 255.0 / 255.0, green: 107.0 / 255.0, blue: 107.0 / 255.0)
    static let varqHighlightPink = Color(red: 255.0 / 255.0, green: 126.0 / 255.0, blue: 182.0 / 255.0)
    static let varqInkLight = Color(red: 46.0 / 255.0, green: 39.0 / 255.0, blue: 23.0 / 255.0)
    static let varqInkDark = Color(red: 237.0 / 255.0, green: 228.0 / 255.0, blue: 208.0 / 255.0)
}
