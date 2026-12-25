import SwiftUI

/// A colour that can be handed to SwiftUI, AppKit and the EPUB page's CSS from one definition.
struct VarqColor: Equatable, Sendable {
    let hex: UInt32
    var opacity = 1.0

    init(_ hex: UInt32, opacity: Double = 1) {
        self.hex = hex
        self.opacity = opacity
    }

    var red: Double { Double((hex >> 16) & 0xFF) / 255 }
    var green: Double { Double((hex >> 8) & 0xFF) / 255 }
    var blue: Double { Double(hex & 0xFF) / 255 }

    var color: Color { Color(.sRGB, red: red, green: green, blue: blue, opacity: opacity) }
    var css: String {
        let hexString = String(format: "#%06X", hex)
        guard opacity < 1 else { return hexString }
        return "rgba(\((hex >> 16) & 0xFF), \((hex >> 8) & 0xFF), \(hex & 0xFF), \(opacity))"
    }
}

/// Semantic colours for the library, settings and sheets. Day in light mode, Blue hour in dark mode.
struct VarqPalette: Equatable, Sendable {
    let sky: Color
    let rail: Color
    let land: Color
    let raised: Color
    let ink: Color
    let inkSecondary: Color
    let inkTertiary: Color
    let rule: Color
    let hover: Color
    let selection: Color
    let pressed: Color
    let field: Color
    /// The one accent. A fill only: the current book and the primary action.
    let sun: Color
    let onSun: Color
    /// Accent-coloured text, dark enough to read on `land`.
    let accentInk: Color
    let danger: Color
    let isIncreasedContrast: Bool

    private init(
        sky: UInt32, rail: UInt32, land: UInt32, raised: UInt32,
        ink: UInt32, inkSecondary: UInt32, inkTertiary: UInt32,
        sun: UInt32, onSun: UInt32, accentInk: UInt32, danger: UInt32,
        rule: Double, selection: Double, field: Double,
        increasedContrast: Bool
    ) {
        self.sky = VarqColor(sky).color
        self.rail = VarqColor(rail).color
        self.land = VarqColor(land).color
        self.raised = VarqColor(raised).color
        self.ink = VarqColor(ink).color
        self.inkSecondary = VarqColor(increasedContrast ? ink : inkSecondary).color
        self.inkTertiary = VarqColor(increasedContrast ? inkSecondary : inkTertiary).color
        self.rule = VarqColor(ink, opacity: increasedContrast ? 0.6 : rule).color
        hover = VarqColor(ink, opacity: 0.05).color
        self.selection = VarqColor(ink, opacity: selection).color
        pressed = VarqColor(ink, opacity: 0.14).color
        self.field = VarqColor(ink, opacity: field).color
        self.sun = VarqColor(sun).color
        self.onSun = VarqColor(onSun).color
        self.accentInk = VarqColor(accentInk).color
        self.danger = VarqColor(danger).color
        isIncreasedContrast = increasedContrast
    }

    static func day(increasedContrast: Bool = false) -> VarqPalette {
        VarqPalette(
            sky: 0xDCE6F1, rail: 0xCFDBEA, land: 0xF4EFE4, raised: 0xFBF8F1,
            ink: 0x1C2348, inkSecondary: 0x3E4670, inkTertiary: 0x4C547D,
            sun: 0xF2B544, onSun: 0x1C2348, accentInk: 0x8C4A0B, danger: 0xA8321F,
            rule: 0.14, selection: 0.09, field: 0.06, increasedContrast: increasedContrast
        )
    }

    static func night(_ style: VarqDarkTheme, increasedContrast: Bool = false) -> VarqPalette {
        switch style {
        case .indigo:
            VarqPalette(
                sky: 0x2F3F7E, rail: 0x283673, land: 0x24316A, raised: 0x34458A,
                ink: 0xF6F1E7, inkSecondary: 0xD3D7EA, inkTertiary: 0xB3B9D9,
                sun: 0xF4BE4F, onSun: 0x1D2552, accentInk: 0xF4BE4F, danger: 0xF2A493,
                rule: 0.16, selection: 0.12, field: 0.08, increasedContrast: increasedContrast
            )
        case .black:
            VarqPalette(
                sky: 0x101116, rail: 0x0A0A0D, land: 0x000000, raised: 0x1B1C22,
                ink: 0xF6F1E7, inkSecondary: 0xD0CCC2, inkTertiary: 0xA5A198,
                sun: 0xF4BE4F, onSun: 0x17181C, accentInk: 0xF4BE4F, danger: 0xF2A493,
                rule: 0.18, selection: 0.14, field: 0.10, increasedContrast: increasedContrast
            )
        case .monochrome:
            VarqPalette(
                sky: 0x141414, rail: 0x0C0C0C, land: 0x000000, raised: 0x1F1F20,
                ink: 0xF5F5F7, inkSecondary: 0xCFCFD2, inkTertiary: 0xA3A3A7,
                sun: 0xF5F5F7, onSun: 0x141414, accentInk: 0xF5F5F7, danger: 0xF5F5F7,
                rule: 0.18, selection: 0.14, field: 0.10, increasedContrast: increasedContrast
            )
        }
    }
}

extension VarqPalette {
    /// The page's own colours, so the reader's bar, panels and sheets match the paper.
    static func reader(_ page: ReaderPalette, increasedContrast: Bool = false) -> VarqPalette {
        VarqPalette(
            sky: page.page.hex, rail: page.raised.hex, land: page.page.hex, raised: page.raised.hex,
            ink: page.ink.hex, inkSecondary: page.inkSecondary.hex, inkTertiary: page.inkSecondary.hex,
            sun: page.sun.hex, onSun: page.onSun.hex, accentInk: page.ink.hex, danger: page.isDark ? 0xF2A493 : 0xA8321F,
            rule: page.rule.opacity, selection: page.rule.opacity, field: page.rule.opacity,
            increasedContrast: increasedContrast
        )
    }

    /// Comics sit on a dark stage in both appearances, so the art is the brightest thing in the window.
    static func comic(_ style: VarqDarkTheme, increasedContrast: Bool = false) -> VarqPalette {
        switch style {
        case .indigo:
            VarqPalette(
                sky: 0x2F3F7E, rail: 0x2A3466, land: 0x141936, raised: 0x2A3466,
                ink: 0xF6F1E7, inkSecondary: 0xD3D7EA, inkTertiary: 0xB3B9D9,
                sun: 0xF4BE4F, onSun: 0x1D2552, accentInk: 0xF4BE4F, danger: 0xF2A493,
                rule: 0.16, selection: 0.14, field: 0.10, increasedContrast: increasedContrast
            )
        case .black, .monochrome:
            night(style, increasedContrast: increasedContrast)
        }
    }
}

private struct VarqPaletteKey: EnvironmentKey {
    static let defaultValue = VarqPalette.day()
}

extension EnvironmentValues {
    var varqPalette: VarqPalette {
        get { self[VarqPaletteKey.self] }
        set { self[VarqPaletteKey.self] = newValue }
    }
}

private struct VarqPaletteModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @AppStorage(AppSettingsKey.appearance, store: AppEnvironment.defaults) private var appearanceRawValue = AppAppearance.system.rawValue

    func body(content: Content) -> some View {
        let increased = contrast == .increased
        let style = AppAppearance(rawValue: appearanceRawValue)?.darkStyle ?? .indigo
        let palette = colorScheme == .dark
            ? VarqPalette.night(style, increasedContrast: increased)
            : VarqPalette.day(increasedContrast: increased)
        content
            .environment(\.varqPalette, palette)
            .environment(\.varqDarkTheme, style)
            .tint(palette.ink)
            .foregroundStyle(palette.ink)
    }
}

extension View {
    /// Resolves the palette from the system appearance, the chosen dark style and Increase Contrast.
    func varqPalette() -> some View {
        modifier(VarqPaletteModifier())
    }
}
