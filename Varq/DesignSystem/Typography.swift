import SwiftUI

enum VarqSpacing {
    static let hairline: CGFloat = 1
    static let micro: CGFloat = 2
    static let tight: CGFloat = 4
    static let snug: CGFloat = 6
    static let compact: CGFloat = 8
    static let small: CGFloat = 10
    static let cozy: CGFloat = 12
    static let medium: CGFloat = 14
    static let regular: CGFloat = 16
    static let roomy: CGFloat = 20
    static let large: CGFloat = 24
    static let extraLarge: CGFloat = 32
    /// Around a page that holds one thing, and on both sides of the library.
    static let pageInset: CGFloat = 48
}

enum VarqRadius {
    static let cover: CGFloat = 3
    static let small: CGFloat = 6
    static let control: CGFloat = 8
    static let search: CGFloat = 10
    static let panel: CGFloat = 12
    static let dropZone: CGFloat = 16
}

enum VarqStroke {
    static let focus: CGFloat = 2
    static let strongFocus: CGFloat = 3
    static let focusGap: CGFloat = 2
    static let weekTrack: CGFloat = 1.5
    static let weekDash: CGFloat = 2
    static let weekGap: CGFloat = 5
}

enum VarqControlSize {
    /// Popovers hang below their button. The Mac names the button's edge, the iPad the popover's own.
    static let popoverEdge: Edge = VarqDevice.pick(mac: .bottom, pad: .top)
    static let sunLarge: CGFloat = VarqDevice.pick(mac: 42, pad: 48)
    static let sunSmall: CGFloat = VarqDevice.pick(mac: 32, pad: 36)
    static let bar: CGFloat = VarqDevice.pick(mac: 30, pad: 36)
    /// How far a control answers beyond its edge, so a finger always has 44 points to hit.
    static let touchOutset: CGFloat = VarqDevice.pick(mac: 0, pad: 4)
    static let segment: CGFloat = VarqDevice.pick(mac: 24, pad: 34)
    static let keyCap: CGFloat = 20
    static let radio: CGFloat = 14
    static let radioDot: CGFloat = 6
}

enum VarqLayout {
    static let pageTurnSwipeDistance: CGFloat = 48
    /// A flick this fast, in points a second, turns the page however short it was.
    static let pageTurnFlickSpeed: CGFloat = 350
    /// Around selected text a finger is moving one of its handles.
    static let selectionHandleReach: CGFloat = 44
    /// A Pencil line that drifts less than this up or down was meant for one line of text.
    static let pencilLineDrift: CGFloat = 16
    /// How far above and below the Pencil to look for a line of text when it's between two, and how closely.
    static let pencilSearchReach: CGFloat = 48
    static let pencilSearchStep: CGFloat = 4
    /// Taps this close to a side of the page turn it.
    static let tapZoneFraction: CGFloat = 0.18
    static let tapZoneMaximum: CGFloat = 150
    static let comicMaximumZoom: CGFloat = 4
    /// The width of the roll a turning page makes, as a share of the page's shorter side.
    static let pageTurnRoll: CGFloat = 0.1
    /// How far a page leans, in radians, when it's taken by a corner.
    static let pageTurnLean: CGFloat = 0.3
    /// Without a finger on it the page comes up near its bottom corner. 0 is the top and 1 the bottom.
    static let pageTurnRestingGrip: CGFloat = 0.9
    /// Where a page coming back first shows at the edge.
    static let pageTurnEntry: CGFloat = 0.92
    static let noteEditorMinimumWidth: CGFloat = 360
}

enum VarqMotion {
    /// Hover lifts, selection and other small direct responses.
    static let direct = Animation.spring(response: 0.2, dampingFraction: 0.86)
    /// A cover coming off the shelf.
    static let lift = Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.14)
    /// Time for the shelf to be laid out before a cover returns to it.
    static let shelfSettleMilliseconds = 40
    /// A cover growing into its page and back.
    static let open = Animation.spring(response: 0.42, dampingFraction: 0.86)
    static let reducedMotionOpen = Animation.easeInOut(duration: 0.18)
    static let settle = Animation.easeOut(duration: 0.12)
    static let chromeFade = Animation.easeInOut(duration: 0.24)
    static let pageTurn = Animation.timingCurve(0.32, 0.08, 0.24, 1, duration: 0.6)
    static let reducedMotionPageTurnDuration = 0.12
    /// A page that is already moving when the next one is asked for.
    static let pageHurry = Animation.easeOut(duration: 0.18)
    /// Time for a sheet of paper to be put in place before it moves.
    static let pageTurnSetMilliseconds = 20
    /// Smooths the steps between a finger's positions without falling behind it.
    static let pageFollow = Animation.interactiveSpring(response: 0.12, dampingFraction: 0.9)
    /// A page let go of, on its way over or back.
    static let pageSettle = Animation.spring(response: 0.42, dampingFraction: 1)
    /// How long a finished import list stays up when every file was added.
    static let importListLinger = 1.6
    static let focusDelayMilliseconds = 60
    /// Books that open faster than this never show the opening screen.
    static let openingDelayMilliseconds = 350
    static let selectionSettleMilliseconds = 40
    /// The Pencil's ink stays this long over a new PDF highlight, until the page has drawn it.
    static let pdfInkHandoverMilliseconds = 250
    /// How long the choices for a highlight just drawn stay up when nobody uses them.
    static let drawnHighlightChoicesLinger = 4.0
    /// How long a selection made by touch must rest before its bar appears.
    static let touchSelectionRestMilliseconds = 180
    /// A finger that stays longer than this is holding text, not tapping.
    static let longestTap: TimeInterval = 0.35
    static let readerViewportReflowDebounceMilliseconds = 100
}

enum VarqOpacity {
    /// The disc behind a warning symbol.
    static let dangerTint = 0.14
    static let selectionBarDivider = 0.24
    static let selectionBarEdge = 0.14
    static let selectionBarHover = 0.12
    static let selectionBarPressed = 0.22
    static let bannerEdge = 0.25
    static let disabledArrow = 0.45
    static let segmentShadow = 0.35
    static let weekArcTrack = 0.5
    static let typesetAuthor = 0.85
    static let typesetFormat = 0.8
    static let horizon = 0.5
    static let libraryDropTarget = 0.85
}

enum VarqTypography {
    // New York: titles, authors and anything quoted from a book.
    static let wordmark = VarqFont(size: 30, weight: .medium, design: .serif, isItalic: true, growth: .gentle)
    static let emptyTitle = VarqFont(size: 76, design: .serif, growth: .held)
    static let stateTitle = VarqFont(size: 40, design: .serif, growth: .gentle)
    static let reviewQuote = VarqFont(size: 38, design: .serif, growth: .gentle)
    static let noticeTitle = VarqFont(size: 32, design: .serif, growth: .gentle)
    static let dropTitle = VarqFont(size: 26, design: .serif, growth: .gentle)
    static let statValue = VarqFont(size: 26, design: .serif, growth: .gentle)
    static let sectionTitle = VarqFont(size: 24, design: .serif, growth: .gentle)
    static let sheetTitle = VarqFont(size: 20, design: .serif)
    static let heroAuthor = VarqFont(size: 20, design: .serif, isItalic: true, growth: .gentle)
    static let typesetTitle = VarqFont(size: 17, weight: .medium, design: .serif)
    static let searchTitle = VarqFont(size: 19, design: .serif)
    static let stripTitle = VarqFont(size: 16, design: .serif)
    static let bookTitle = VarqFont(size: 15, design: .serif)
    static let quote = VarqFont(size: 16, design: .serif)
    static let toneSample = VarqFont(size: 15, weight: .medium, design: .serif)
    static let sizeSmall = VarqFont(size: 13, design: .serif)
    static let sizeLarge = VarqFont(size: 20, design: .serif)
    static let sourceQuote = VarqFont(size: 14, design: .serif)

    // SF Pro: everything you operate.
    static let reviewNote = VarqFont(size: 17)
    static let path = VarqFont(size: 12, design: .monospaced)
    static let lead = VarqFont(size: 15)
    static let leadStrong = VarqFont(size: 15, weight: .semibold)
    static let leadMedium = VarqFont(size: 15, weight: .medium)
    static let row = VarqFont(size: 14)
    static let rowStrong = VarqFont(size: 14, weight: .semibold)
    static let control = VarqFont(size: 13)
    static let railRow = VarqDevice.pick(mac: row, pad: VarqFont(size: 16))
    static let railRowStrong = VarqDevice.pick(mac: rowStrong, pad: VarqFont(size: 16, weight: .semibold))
    static let railCount = VarqDevice.pick(mac: control, pad: row)
    static let controlMedium = VarqFont(size: 13, weight: .medium)
    static let controlStrong = VarqFont(size: 13, weight: .semibold)
    static let caption = VarqFont(size: 12)
    static let captionMedium = VarqFont(size: 12, weight: .medium)
    static let captionStrong = VarqFont(size: 12, weight: .semibold)
    /// Around the page, where the margins set the room.
    static let furniture = VarqFont(size: 12, weight: .medium, growth: .gentle)
    static let micro = VarqFont(size: 11)
    static let microStrong = VarqFont(size: 11, weight: .semibold)

    /// New York's own leading is loose at display sizes.
    static let heroLineTightening: CGFloat = 0.18
    static let emptyTitleTracking: CGFloat = -2
    static let titleTracking: CGFloat = -0.4
    static let formatTracking: CGFloat = 0.6
    static let furnitureTracking: CGFloat = 0.2
    static let quoteTracking: CGFloat = -0.5
    /// Extra leading for running text in SF Pro and for quotes in New York.
    static let bodyLineSpacing: CGFloat = 5
    static let quoteLineSpacing: CGFloat = 3
    static let reviewLineSpacing: CGFloat = 8

    static let readingFontName = "Georgia"
    static let defaultReadingSize: CGFloat = 17

    /// A typeface's name set in itself.
    static func typefaceSample(_ family: ReadingFontFamily) -> VarqFont {
        switch family {
        case .newYork: VarqFont(size: 14, weight: .medium, design: .serif)
        case .georgia: VarqFont(size: 14, family: "Georgia")
        }
    }

    static func ui(_ style: Font.TextStyle) -> Font {
        .system(style, design: .default, weight: .regular)
    }

    static func reading(size: CGFloat = defaultReadingSize) -> Font {
        .custom(readingFontName, size: size, relativeTo: .body)
    }
}

extension ReadingFontFamily {
    var sampleFont: VarqFont { VarqTypography.typefaceSample(self) }
}
