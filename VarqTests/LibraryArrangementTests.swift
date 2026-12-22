import CoreGraphics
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

    @Test(arguments: [HeroLayout.desk, .padWide, .padUpright])
    func keepsTheSunOnTheHorizonAsTheArtShrinks(_ layout: HeroLayout) {
        for scale in [1, 0.8, 0.6] as [CGFloat] {
            let shown = layout.height - layout.sunTop(progress: 0, scale: scale)
            #expect(abs(shown - (layout.height - layout.sunHighest) * scale) < 0.001)
            #expect(layout.sunTop(progress: 1, scale: scale) > layout.sunTop(progress: 0, scale: scale))
            #expect(layout.sunTop(progress: 1, scale: scale) < layout.height)
        }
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
