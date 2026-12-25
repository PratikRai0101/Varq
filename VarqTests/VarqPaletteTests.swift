import AppKit
import SwiftUI
import Testing
@testable import Varq

@MainActor
struct VarqPaletteTests {
    private static let palettes: [(String, VarqPalette)] = [
        ("day", .day()), ("blue hour", .night(.indigo)), ("black", .night(.black)), ("monochrome", .night(.monochrome)), ("e-ink", .eink()),
    ]

    @Test func textMeetsReadableContrastOnEveryGround() throws {
        for (name, palette) in Self.palettes {
            for ground in [palette.sky, palette.rail, palette.land, palette.raised] {
                for ink in [palette.ink, palette.inkSecondary, palette.inkTertiary] {
                    #expect(try contrast(ink, ground) >= 4.5, "\(name)")
                }
            }
            #expect(try contrast(palette.accentInk, palette.land) >= 4.5, "\(name) accent text")
            #expect(try contrast(palette.danger, palette.land) >= 4.5, "\(name) danger text")
            #expect(try contrast(palette.onSun, palette.sun) >= 4.5, "\(name) primary button")
        }
    }

    @Test func increasedContrastStrengthensSecondaryText() throws {
        let normal = VarqPalette.day()
        let increased = VarqPalette.day(increasedContrast: true)
        #expect(try contrast(increased.inkTertiary, increased.land) > contrast(normal.inkTertiary, normal.land))
        #expect(increased.inkSecondary == increased.ink)
    }

    @Test func readingTonesStayReadableInEveryDarkStyle() throws {
        for tone in ReaderPageTone.allCases {
            for style in [VarqDarkTheme.indigo, .black, .monochrome] {
                let palette = ReaderPalette.palette(for: tone, nightStyle: style)
                #expect(try contrast(palette.ink.color, palette.page.color) >= 7)
                #expect(try contrast(palette.inkSecondary.color, palette.page.color) >= 4.5)
                #expect(try contrast(palette.inkSecondary.color, palette.raised.color) >= 4.5)
            }
        }
        #expect(ReaderPalette.palette(for: .dark, nightStyle: .black).page.css == "#000000")
    }

    @Test func readerControlsStayReadable() throws {
        var palettes = [VarqPalette.comic(.indigo), .comic(.black), .comic(.monochrome)]
        for tone in ReaderPageTone.allCases {
            for style in [VarqDarkTheme.indigo, .black, .monochrome] {
                palettes.append(.reader(.palette(for: tone, nightStyle: style)))
            }
        }
        for palette in palettes {
            for ground in [palette.sky, palette.land, palette.raised] {
                #expect(try contrast(palette.inkSecondary, ground) >= 4.5)
                #expect(try contrast(palette.inkTertiary, ground) >= 4.5)
            }
            #expect(try contrast(palette.danger, palette.raised) >= 4.5)
            #expect(try contrast(palette.onSun, palette.sun) >= 4.5)
        }
    }

    @Test func highlightedTextStaysReadableOnEveryPage() throws {
        for tone in ReaderPageTone.allCases {
            for style in [VarqDarkTheme.indigo, .black, .monochrome] {
                let palette = ReaderPalette.palette(for: tone, nightStyle: style)
                for tag in HighlightColorTag.allCases {
                    let ink = tag.ink(on: palette.highlightPaper)
                    let text = (ink.text ?? palette.ink).color
                    #expect(try contrast(text, blend(ink.fill, over: palette.page)) >= 4.5, "\(tag) on \(tone)")
                }
            }
        }
    }

    private func blend(_ fill: VarqColor, over page: VarqColor) -> Color {
        func mix(_ top: Double, _ bottom: Double) -> Double { top * fill.opacity + bottom * (1 - fill.opacity) }
        return Color(.sRGB, red: mix(fill.red, page.red), green: mix(fill.green, page.green), blue: mix(fill.blue, page.blue))
    }

    @Test func savedAppearancesSurviveNewSettings() throws {
        let saved = Data(#"{"pageTone":"dark","fontSize":22,"lineHeight":1.7}"#.utf8)
        let appearance = try JSONDecoder().decode(ReadingAppearance.self, from: saved)
        #expect(appearance.pageTone == .dark)
        #expect(appearance.fontSize == 22)
        #expect(appearance.lineSpacing == .comfortable)
        #expect(appearance.comicCoverOnItsOwn)
    }

    @Test func cssMatchesTheToken() {
        #expect(VarqColor(0xF0E6D2).css == "#F0E6D2")
        #expect(VarqColor(0x2E2717, opacity: 0.16).css == "rgba(46, 39, 23, 0.16)")
    }

    @Test func einkHasNoColorAndIsNeverPureWhite() {
        for style in [VarqDarkTheme.indigo, .black, .monochrome] {
            let page = ReaderPalette.palette(for: .eink, nightStyle: style)
            for color in [page.page, page.ink, page.inkSecondary, page.rule, page.raised, page.surround, page.sun, page.onSun] {
                #expect(color.red == color.green && color.green == color.blue)
                #expect(color.hex != 0xFFFFFF)
            }
        }
        // Two colors never turn into the same gray.
        #expect(Set(HighlightColorTag.allCases.map { $0.ink(on: .eink).fill.opacity }).count == HighlightColorTag.allCases.count)
    }

    @Test func appearanceChoosesTheDarkStyle() {
        #expect(AppAppearance.system.darkStyle == .indigo)
        #expect(AppAppearance.black.darkStyle == .black)
        #expect(AppAppearance.monochrome.darkStyle == .monochrome)
    }

    private func contrast(_ first: Color, _ second: Color) throws -> Double {
        let a = try luminance(first), b = try luminance(second)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    private func luminance(_ color: Color) throws -> Double {
        let rgb = try #require(NSColor(color).usingColorSpace(.sRGB))
        let channels = [rgb.redComponent, rgb.greenComponent, rgb.blueComponent].map { value -> Double in
            let value = Double(value)
            return value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]
    }
}
