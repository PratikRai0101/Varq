import SwiftUI
import Testing
@testable import Varq

@MainActor
struct LibraryArrangementTests {
    @Test func putsTheRailAwayOnlyOnATouchScreenHeldUpright() {
        let upright = CGSize(width: 820, height: 1180), sideways = CGSize(width: 1180, height: 820)
        #expect(LibraryArrangement(window: upright, isTouch: true).isUpright)
        #expect(!LibraryArrangement(window: sideways, isTouch: true).isUpright)
        // A tall Mac window keeps its rail.
        #expect(!LibraryArrangement(window: upright, isTouch: false).isUpright)
    }

    @Test func putsTheRailAwayInANarrowWindow() {
        let narrow = CGSize(width: VarqLibraryLayout.railWindowMinimumWidth - 1, height: 600)
        #expect(LibraryArrangement(window: narrow, isTouch: true).isUpright)
    }

    @Test func keepsTheRailUntilTheWindowIsMeasured() {
        #expect(!LibraryArrangement(window: .zero, isTouch: true).isUpright)
    }

    @Test(arguments: [HeroLayout.desk, .padWide, .padUpright, .padWideLargeText, .padUprightLargeText])
    func keepsTheSunOnTheHorizonAsTheArtShrinks(_ layout: HeroLayout) {
        for scale in [1, 0.8, 0.6] as [CGFloat] {
            let shown = layout.height - layout.sunTop(progress: 0, scale: scale)
            #expect(abs(shown - (layout.height - layout.sunHighest) * scale) < 0.001)
            #expect(layout.sunTop(progress: 1, scale: scale) > layout.sunTop(progress: 0, scale: scale))
            #expect(layout.sunTop(progress: 1, scale: scale) < layout.height)
        }
    }

    @Test func listsTheShelfOnlyForLargeTextOnATouchScreen() {
        let window = CGSize(width: 1210, height: 834)
        #expect(LibraryArrangement(window: window, isLargeText: true, isTouch: true).isLargeText)
        #expect(!LibraryArrangement(window: window, isLargeText: true, isTouch: false).isLargeText)
    }

    @Test func lowersTheHorizonForTallText() {
        let layout = HeroLayout.padWideLargeText
        #expect(layout.holding(copyHeight: layout.copyRoom) == layout)
        let grown = layout.holding(copyHeight: layout.copyRoom + 50)
        #expect(grown.height == layout.height + 50)
        // The sun keeps its height over the horizon.
        #expect(grown.height - grown.sunTop(progress: 0.5, scale: 1) == layout.height - layout.sunTop(progress: 0.5, scale: 1))
        #expect(HeroLayout.desk.holding(copyHeight: 5000) == .desk)
    }

    @Test func listsBooksInFewerColumnsAsTextGrows() {
        let large = LibraryArrangement(isLargeText: true)
        func columns(_ size: DynamicTypeSize, width: CGFloat) -> ShelfColumns {
            ShelfColumns(width: width, arrangement: large, textScale: VarqTextScale(size, isTouch: true))
        }
        let inset = large.inset * 2
        #expect(columns(.accessibility1, width: 810 + inset).count == 3)
        #expect(columns(.accessibility5, width: 810 + inset).count == 2)
        #expect(columns(.accessibility5, width: 200).count == 1)
        let three = columns(.accessibility1, width: 810 + inset)
        #expect(three.cardWidth * 3 + three.spacing * 2 <= 810)
    }

    @Test func neverDrawsTheArtLargerThanDesigned() {
        #expect(HeroLayout.padWide.scale(in: 5000) == 1)
        #expect(HeroLayout.padWide.scale(in: 1) == VarqLibraryLayout.heroArtMinimumScale)
    }

    @Test func keepsTheTextClearOfTheSunBesideIt() {
        let layout = HeroLayout.padWide, width: CGFloat = 890, inset: CGFloat = 40
        #expect(inset + layout.copyWidth(in: width, inset: inset) <= width - (layout.sun + layout.sunTrailing))
        // Upright, the sun is below the text, which can use the full width.
        #expect(HeroLayout.padUpright.copyWidth(in: 820, inset: 32) == HeroLayout.padUpright.copyWidth)
    }
}
