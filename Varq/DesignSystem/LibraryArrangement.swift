import SwiftUI

/// How the library is laid out for the window it has. An iPad held upright puts the rail away and lets the sun
/// stand under the text instead of beside it.
struct LibraryArrangement: Equatable {
    var isUpright = false
    /// At accessibility text sizes the shelf lists its books, so titles have room.
    var isLargeText = false

    init(isUpright: Bool = false, isLargeText: Bool = false) {
        self.isUpright = isUpright
        self.isLargeText = isLargeText
    }

    init(window size: CGSize, isLargeText: Bool = false, isTouch: Bool = VarqDevice.isTouch) {
        self.isLargeText = isTouch && isLargeText
        // Nothing has been measured yet.
        guard size.width > 0 else { return }
        isUpright = isTouch && (size.width < size.height || size.width < VarqLibraryLayout.railWindowMinimumWidth)
    }

    var inset: CGFloat { isUpright ? VarqSpacing.extraLarge : VarqLibraryLayout.pageInset }
    var barLeadingPadding: CGFloat { isUpright ? VarqSpacing.large : inset }
    var hero: HeroLayout {
        #if os(macOS)
        .desk
        #else
        switch (isUpright, isLargeText) {
        case (false, false): .padWide
        case (false, true): .padWideLargeText
        case (true, false): .padUpright
        case (true, true): .padUprightLargeText
        }
        #endif
    }
}

extension EnvironmentValues {
    @Entry var libraryArrangement = LibraryArrangement()
}

/// The sky's measurements: where the text, the sun and the cover stand.
struct HeroLayout: Equatable {
    var height: CGFloat
    var topPadding: CGFloat
    var copyWidth: CGFloat
    var lineWidth: CGFloat
    var sun: CGFloat
    var sunTrailing: CGFloat
    /// Where the sun's top edge starts, and how far it sinks over a whole book.
    var sunHighest: CGFloat
    var sunTravel: CGFloat
    var cover: CGFloat
    var coverTrailing: CGFloat
    /// The width all of this was drawn for. The art shrinks in anything narrower.
    var referenceWidth: CGFloat
    /// The text stands over the art instead of beside it.
    var isStacked = false
    /// How tall the text may be before the sky grows to hold it. The Mac's text never changes size.
    var copyRoom = CGFloat.infinity
    var titles: [HeroTitleStyle]

    static let desk = HeroLayout(
        height: 386, topPadding: 14, copyWidth: 600, lineWidth: 470,
        sun: 360, sunTrailing: 150, sunHighest: 46, sunTravel: 126, cover: 164, coverTrailing: 248,
        referenceWidth: 1032, titles: HeroTitleStyle.desk
    )
    static let padWide = HeroLayout(
        height: 400, topPadding: 16, copyWidth: 440, lineWidth: 400,
        sun: 290, sunTrailing: 40, sunHighest: 82, sunTravel: 110, cover: 124, coverTrailing: 123,
        referenceWidth: 890, copyRoom: 376, titles: HeroTitleStyle.pad(first: 68)
    )
    static let padWideLargeText = HeroLayout(
        height: 360, topPadding: 16, copyWidth: 560, lineWidth: 520,
        sun: 230, sunTrailing: 40, sunHighest: 110, sunTravel: 80, cover: 100, coverTrailing: 105,
        referenceWidth: 890, copyRoom: 332, titles: HeroTitleStyle.pad(first: 64)
    )
    static let padUpright = HeroLayout(
        height: 560, topPadding: 10, copyWidth: 560, lineWidth: 400,
        sun: 300, sunTrailing: 60, sunHighest: 262, sunTravel: 110, cover: 128, coverTrailing: 146,
        referenceWidth: 820, isStacked: true, copyRoom: 360, titles: HeroTitleStyle.pad(first: 64)
    )
    /// The sun's top may stand beside the buttons, never beside the sentence.
    static let padUprightLargeText = HeroLayout(
        height: 510, topPadding: 10, copyWidth: 756, lineWidth: 640,
        sun: 230, sunTrailing: 60, sunHighest: 260, sunTravel: 80, cover: 100, coverTrailing: 125,
        referenceWidth: 820, isStacked: true, copyRoom: 340, titles: HeroTitleStyle.pad(first: 64)
    )

    /// The same sky with its horizon lowered until the text fits. The sun and the cover stay on it.
    func holding(copyHeight: CGFloat) -> HeroLayout {
        let growth = max(copyHeight - copyRoom, 0)
        var layout = self
        layout.height += growth
        layout.sunHighest += growth
        return layout
    }

    func scale(in width: CGFloat) -> CGFloat {
        min(max(width / referenceWidth, VarqLibraryLayout.heroArtMinimumScale), 1)
    }

    /// The sun's top edge, measured from the top of the sky. It keeps its place on the horizon as the art shrinks.
    func sunTop(progress: Double, scale: CGFloat) -> CGFloat {
        height - (height - sunHighest - sunTravel * progress) * scale
    }

    func copyWidth(in width: CGFloat, inset: CGFloat) -> CGFloat {
        let art = isStacked ? inset : (sun + sunTrailing) * scale(in: width) + VarqSpacing.regular
        return min(max(width - inset - art, VarqLibraryLayout.heroCopyMinimumWidth), copyWidth)
    }
}
