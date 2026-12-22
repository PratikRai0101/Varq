import SwiftUI

extension Color {
    static let varqParchment = Color(red: 245.0 / 255.0, green: 239.0 / 255.0, blue: 227.0 / 255.0)
    static let varqTurnShadowDeep = Color(red: 110.0 / 255.0, green: 60.0 / 255.0, blue: 30.0 / 255.0).opacity(0.30)
    static let varqTurnShadowSoft = varqTerracotta.opacity(0.16)
    static let varqErrorSurface = VarqColor(0xF7DCD3).color
    static let varqErrorInk = VarqColor(0x5E1F12).color
    static let varqErrorButton = VarqColor(0xFBF1EC).color
    static let varqErrorIcon = VarqColor(0x8E2A17).color
    static let varqDestructive = VarqColor(0xB23A2B).color
    static let varqOnDestructive = VarqColor(0xFBF1EC).color
    static let varqCountBadge = VarqColor(0xC4342B).color
    static let varqCoverBadge = VarqColor(0x141834, opacity: 0.78).color
    static let varqOnCoverBadge = VarqColor(0xF6F1E7).color
    static let varqSelectionBar = VarqColor(0x2E2717).color
    static let varqOnSelectionBar = VarqColor(0xF8F1E3).color
    /// Dims the shelf behind the iPad's rail.
    static let varqScrim = VarqColor(0x1C2348, opacity: 0.32).color
    static let varqCardShadow = VarqColor(0x1C2348, opacity: 0.45).color
    /// Backgrounds for covers set in type when a book has no cover art.
    static let varqTypesetCovers = [VarqColor(0x3C4A63).color, VarqColor(0x5A4A3C).color, VarqColor(0x2F4A48).color]
    static let varqTypesetUnknownCover = VarqColor(0x565A6C).color
    static let varqTypesetInk = VarqColor(0xEDEBE2).color
    static let varqTerracotta = Color(red: 181.0 / 255.0, green: 80.0 / 255.0, blue: 42.0 / 255.0)
}
