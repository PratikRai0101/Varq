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
    /// The library's left and right inset, shared by the bar, the sky and the shelf.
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
    static let sunLarge: CGFloat = 42
    static let sunSmall: CGFloat = 32
    static let bar: CGFloat = 30
    static let segment: CGFloat = 24
    static let keyCap: CGFloat = 20
    static let radio: CGFloat = 14
    static let radioDot: CGFloat = 6
}

enum VarqLayout {
    static let coverGridMinimumWidth: CGFloat = 180
    static let bookCoverAspectRatio: CGFloat = 0.68
    static let bookCardProgressHeight: CGFloat = 6
    static let bookCardProgressCornerRadius: CGFloat = 3
    static let sidebarMinimumWidth: CGFloat = 220
    static let sidebarIdealWidth: CGFloat = 240
    static let sidebarMaximumWidth: CGFloat = 280
    static let pageTurnSwipeDistance: CGFloat = 48
    static let pageTurnEdgeWidth: CGFloat = 90
    static let noteEditorMinimumWidth: CGFloat = 360
    static let noteEditorMinimumHeight: CGFloat = 260
    static let readingAidPanelMinimumHeight: CGFloat = 340
    static let readingAssistantSidebarMinimumWidth: CGFloat = 320
    static let readingAssistantSidebarIdealWidth: CGFloat = 360
    static let readingAssistantSidebarMaximumWidth: CGFloat = 440
    static let settingsWindowWidth: CGFloat = 720
    static let settingsWindowHeight: CGFloat = 620
    static let settingsTabWidth: CGFloat = 96
    static let settingsTabHeight: CGFloat = 80
    static let settingsControlMaximumWidth: CGFloat = 240
    static let settingsContentMaximumWidth: CGFloat = 640
    static let settingsDividerHeight: CGFloat = 1
    static let collectionEditorWidth: CGFloat = 420
    static let collectionEditorHeight: CGFloat = 440
    static let collectionIconSize: CGFloat = 40
    static let collectionIconColumns = 5
    static let collectionIconBorderWidth: CGFloat = 1.5
    static let highlightEmptyStateMaximumWidth: CGFloat = 360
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
    static let pageTurnDuration = 0.42
    static let reducedMotionPageTurnDuration = 0.12
    /// How long a finished import list stays up when every file was added.
    static let importListLinger = 1.6
    static let focusDelayMilliseconds = 60
    /// Books that open faster than this never show the opening screen.
    static let openingDelayMilliseconds = 350
    static let selectionSettleMilliseconds = 40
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
    static let settingsTabBorder = 0.35
    static let settingsSecondaryText = 0.72
    static let settingsDividerLight = 0.24
    static let settingsDividerDark = 0.32
    static let libraryDropTarget = 0.85
    static let bookProgressTrack = 0.5
    static let privateBookBadgeBackground = 0.72
    static let selectedCollectionIcon = 0.2
    static let secondaryText = 0.72
}

enum VarqTypography {
    // New York: titles, authors and anything quoted from a book.
    static let wordmark = Font.system(size: 30, weight: .medium, design: .serif).italic()
    static let emptyTitle = Font.system(size: 76, weight: .regular, design: .serif)
    static let stateTitle = Font.system(size: 40, weight: .regular, design: .serif)
    static let reviewQuote = Font.system(size: 38, weight: .regular, design: .serif)
    static let noticeTitle = Font.system(size: 32, weight: .regular, design: .serif)
    static let dropTitle = Font.system(size: 26, weight: .regular, design: .serif)
    static let statValue = Font.system(size: 26, weight: .regular, design: .serif)
    static let sectionTitle = Font.system(size: 24, weight: .regular, design: .serif)
    static let sheetTitle = Font.system(size: 20, weight: .regular, design: .serif)
    static let heroAuthor = Font.system(size: 20, weight: .regular, design: .serif).italic()
    static let typesetTitle = Font.system(size: 17, weight: .medium, design: .serif)
    static let searchTitle = Font.system(size: 19, weight: .regular, design: .serif)
    static let stripTitle = Font.system(size: 16, weight: .regular, design: .serif)
    static let bookTitle = Font.system(size: 15, weight: .regular, design: .serif)
    static let quote = Font.system(size: 16, weight: .regular, design: .serif)
    static let toneSample = Font.system(size: 15, weight: .medium, design: .serif)
    static let sizeSmall = Font.system(size: 13, weight: .regular, design: .serif)
    static let sizeLarge = Font.system(size: 20, weight: .regular, design: .serif)
    static let sourceQuote = Font.system(size: 14, weight: .regular, design: .serif)

    // SF Pro: everything you operate.
    static let reviewNote = Font.system(size: 17)
    static let stateSymbol = Font.system(size: 34)
    static let path = Font.system(size: 12, design: .monospaced)
    static let lead = Font.system(size: 15)
    static let leadStrong = Font.system(size: 15, weight: .semibold)
    static let leadMedium = Font.system(size: 15, weight: .medium)
    static let row = Font.system(size: 14)
    static let rowStrong = Font.system(size: 14, weight: .semibold)
    static let control = Font.system(size: 13)
    static let controlMedium = Font.system(size: 13, weight: .medium)
    static let controlStrong = Font.system(size: 13, weight: .semibold)
    static let caption = Font.system(size: 12)
    static let captionMedium = Font.system(size: 12, weight: .medium)
    static let captionStrong = Font.system(size: 12, weight: .semibold)
    static let micro = Font.system(size: 11)
    static let microStrong = Font.system(size: 11, weight: .semibold)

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
    static func typefaceSample(_ family: ReadingFontFamily) -> Font {
        switch family {
        case .newYork: .system(size: 14, weight: .medium, design: .serif)
        case .georgia: .custom("Georgia", size: 14)
        }
    }

    static func ui(_ style: Font.TextStyle) -> Font {
        .system(style, design: .default, weight: .regular)
    }

    static func uiMedium(_ style: Font.TextStyle) -> Font {
        .system(style, design: .default, weight: .medium)
    }

    static func reading(size: CGFloat = defaultReadingSize) -> Font {
        .custom(readingFontName, size: size, relativeTo: .body)
    }
}

extension ReadingFontFamily {
    var sampleFont: Font { VarqTypography.typefaceSample(self) }
}
