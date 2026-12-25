import Foundation

enum ReaderPageTone: String, CaseIterable, Codable, Sendable {
    case light
    case dark
    case sepia
    case eink

    var displayName: String {
        switch self {
        case .light: "Paper"
        case .sepia: "Sepia"
        case .eink: "E-ink"
        case .dark: "Night"
        }
    }

    /// The order the tones are offered in, lightest first.
    static let displayOrder: [ReaderPageTone] = [.light, .sepia, .eink, .dark]
}

enum ComicReadingDirection: String, CaseIterable, Codable, Sendable {
    case leftToRight
    case rightToLeft

    var displayName: String {
        switch self {
        case .leftToRight: "Left to right"
        case .rightToLeft: "Right to left"
        }
    }
}

enum ComicPageLayout: String, CaseIterable, Codable, Sendable {
    case singlePage
    case dualPage

    var displayName: String {
        switch self {
        case .singlePage: "Single page"
        case .dualPage: "Two pages"
        }
    }
}

enum ComicPageFit: String, CaseIterable, Codable, Sendable {
    case fitWidth
    case fitHeight
    case actualSize

    var displayName: String {
        switch self {
        case .fitWidth: "Fit width"
        case .fitHeight: "Fit height"
        case .actualSize: "Actual size"
        }
    }
}

enum PDFPageFit: String, CaseIterable, Codable, Sendable {
    case fitWidth
    case fitPage

    var displayName: String {
        switch self {
        case .fitWidth: "Fit width"
        case .fitPage: "Fit page"
        }
    }
}

enum EpubPageLayout: String, CaseIterable, Codable, Sendable {
    case singlePage
    case twoPageSpread

    var displayName: String {
        switch self {
        case .singlePage: "Single page"
        case .twoPageSpread: "Two pages"
        }
    }
}

enum ReadingFontFamily: String, CaseIterable, Codable, Sendable {
    case georgia
    case newYork

    var displayName: String {
        switch self {
        case .georgia: "Georgia"
        case .newYork: "New York"
        }
    }

    /// The order the typefaces are offered in, the default first.
    static let displayOrder: [ReadingFontFamily] = [.newYork, .georgia]

    var cssFamily: String {
        switch self {
        case .georgia: "Georgia, serif"
        case .newYork: "ui-serif, 'New York', Georgia, serif"
        }
    }
}

/// A word for how wide the margins are.
enum ReadingMargin: CaseIterable {
    case narrow, medium, wide

    var displayName: String {
        switch self {
        case .narrow: "Narrow"
        case .medium: "Medium"
        case .wide: "Wide"
        }
    }

    static func nearest(to margin: Double) -> ReadingMargin {
        let range = ReadingAppearance.maximumHorizontalMargin - ReadingAppearance.minimumHorizontalMargin
        switch (margin - ReadingAppearance.minimumHorizontalMargin) / range {
        case ..<(1.0 / 3): return .narrow
        case ..<(2.0 / 3): return .medium
        default: return .wide
        }
    }
}

enum ReadingLineSpacing: String, CaseIterable, Sendable {
    case compact
    case comfortable
    case airy

    var displayName: String {
        switch self {
        case .compact: "Compact"
        case .comfortable: "Comfortable"
        case .airy: "Airy"
        }
    }

    var lineHeight: Double {
        switch self {
        case .compact: 1.45
        case .comfortable: 1.62
        case .airy: 1.8
        }
    }

    /// Maps line heights saved before the three named choices onto the closest one.
    static func nearest(to lineHeight: Double) -> ReadingLineSpacing {
        allCases.min { abs($0.lineHeight - lineHeight) < abs($1.lineHeight - lineHeight) } ?? .comfortable
    }
}

struct ReadingAppearance: Codable, Equatable, Sendable {
    static let defaultFontSize = 19.0
    static let minimumFontSize = 14.0
    static let maximumFontSize = 32.0
    static let fontSizeStep = 1.0
    static let defaultLineHeight = ReadingLineSpacing.comfortable.lineHeight
    static let defaultHorizontalMargin = 96.0
    static let minimumHorizontalMargin = 24.0
    static let maximumHorizontalMargin = 168.0
    static let horizontalMarginStep = 8.0

    var pageTone: ReaderPageTone
    var comicReadingDirection: ComicReadingDirection
    var comicPageLayout: ComicPageLayout
    var comicPageFit: ComicPageFit
    var comicCoverOnItsOwn: Bool
    var pdfPageFit: PDFPageFit
    var epubPageLayout: EpubPageLayout
    var fontFamily: ReadingFontFamily
    var fontSize: Double
    var lineHeight: Double
    var horizontalMargin: Double
    /// What Night looks like. It follows the app's dark style, so it is never saved with a book.
    var nightStyle: VarqDarkTheme
    /// The app's e-ink look covers every book, whatever tone the book has. It's never saved with one either.
    var isAppEink = false

    var isEink: Bool { isAppEink || pageTone == .eink }
    var palette: ReaderPalette { .palette(for: isAppEink ? .eink : pageTone, nightStyle: nightStyle) }
    var lineSpacing: ReadingLineSpacing { .nearest(to: lineHeight) }

    init(
        pageTone: ReaderPageTone = .sepia,
        comicReadingDirection: ComicReadingDirection = .leftToRight,
        comicPageLayout: ComicPageLayout = .singlePage,
        comicPageFit: ComicPageFit = .fitHeight,
        comicCoverOnItsOwn: Bool = true,
        pdfPageFit: PDFPageFit = .fitPage,
        epubPageLayout: EpubPageLayout = .twoPageSpread,
        fontFamily: ReadingFontFamily = .newYork,
        fontSize: Double = Self.defaultFontSize,
        lineHeight: Double = Self.defaultLineHeight,
        horizontalMargin: Double = Self.defaultHorizontalMargin,
        nightStyle: VarqDarkTheme = .indigo
    ) {
        self.pageTone = pageTone
        self.comicReadingDirection = comicReadingDirection
        self.comicPageLayout = comicPageLayout
        self.comicPageFit = comicPageFit
        self.comicCoverOnItsOwn = comicCoverOnItsOwn
        self.pdfPageFit = pdfPageFit
        self.epubPageLayout = epubPageLayout
        self.fontFamily = fontFamily
        self.fontSize = fontSize
        self.lineHeight = lineHeight
        self.horizontalMargin = horizontalMargin
        self.nightStyle = nightStyle
    }

    private enum CodingKeys: String, CodingKey {
        case pageTone, comicReadingDirection, comicPageLayout, comicPageFit, comicCoverOnItsOwn
        case pdfPageFit, epubPageLayout, fontFamily, fontSize, lineHeight, horizontalMargin
    }

    /// Settings added later fall back to their default instead of discarding what was saved.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = ReadingAppearance()
        pageTone = try values.decodeIfPresent(ReaderPageTone.self, forKey: .pageTone) ?? fallback.pageTone
        comicReadingDirection = try values.decodeIfPresent(ComicReadingDirection.self, forKey: .comicReadingDirection) ?? fallback.comicReadingDirection
        comicPageLayout = try values.decodeIfPresent(ComicPageLayout.self, forKey: .comicPageLayout) ?? fallback.comicPageLayout
        comicPageFit = try values.decodeIfPresent(ComicPageFit.self, forKey: .comicPageFit) ?? fallback.comicPageFit
        comicCoverOnItsOwn = try values.decodeIfPresent(Bool.self, forKey: .comicCoverOnItsOwn) ?? fallback.comicCoverOnItsOwn
        pdfPageFit = try values.decodeIfPresent(PDFPageFit.self, forKey: .pdfPageFit) ?? fallback.pdfPageFit
        epubPageLayout = try values.decodeIfPresent(EpubPageLayout.self, forKey: .epubPageLayout) ?? fallback.epubPageLayout
        fontFamily = try values.decodeIfPresent(ReadingFontFamily.self, forKey: .fontFamily) ?? fallback.fontFamily
        fontSize = try values.decodeIfPresent(Double.self, forKey: .fontSize) ?? fallback.fontSize
        lineHeight = try values.decodeIfPresent(Double.self, forKey: .lineHeight) ?? fallback.lineHeight
        horizontalMargin = try values.decodeIfPresent(Double.self, forKey: .horizontalMargin) ?? fallback.horizontalMargin
        nightStyle = fallback.nightStyle
    }
}
