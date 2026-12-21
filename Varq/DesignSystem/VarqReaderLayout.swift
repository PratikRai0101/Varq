import SwiftUI

/// Measurements for the reader, taken from the Blue hour screens.
enum VarqReaderLayout {
    // Bar
    static let barHeight: CGFloat = 52
    static let barPadding = EdgeInsets(top: 0, leading: 78, bottom: 0, trailing: 18)
    static let toolMinimumWidth: CGFloat = 34
    static let toolSpacing: CGFloat = 4
    static let toolSeparatorHeight: CGFloat = 20
    static let titleMinimumGap: CGFloat = 16
    /// The pointer brings the bar back from anywhere in this band.
    static let barRevealHeight: CGFloat = 78

    // Page
    static let pageTopPadding: CGFloat = 14
    static let pageBottomPadding: CGFloat = 22
    static let runningHeadGap: CGFloat = 26
    static let footerGap: CGFloat = 18
    /// Used until the renderer reports where its text starts.
    static let furnitureMinimumInset: CGFloat = 24
    static let trackHeight: CGFloat = 2
    static let trackMarker: CGFloat = 10
    static let trackMarkerRing: CGFloat = 2

    // Side panels
    static let leftPanelWidth: CGFloat = 330
    static let rightPanelWidth: CGFloat = 360
    static let leftPanelNarrowWidth: CGFloat = 300
    static let rightPanelNarrowWidth: CGFloat = 340
    /// Below this the page would be a sliver between two panels, so only one is open at a time.
    static let bothPanelsMinimumWidth: CGFloat = 1120
    static let chipHeight: CGFloat = 26
    static let dot: CGFloat = 10
    static let currentDot: CGFloat = 6
    static let noteRule: CGFloat = 2
    static let quoteRule: CGFloat = 3
    static let contentsIndent: CGFloat = 18
    static let assistantButtonHeight: CGFloat = 32

    // Appearance popover
    static let popoverWidth: CGFloat = 330
    static let toneCircle: CGFloat = 40

    // Note sheet
    static let noteSheetWidth: CGFloat = 540
    static let noteTextHeight: CGFloat = 128
    static let swatchHeight: CGFloat = 28

    // Selection palette
    static let paletteDot: CGFloat = 16
    static let paletteCell: CGFloat = 26
    static let paletteHeight: CGFloat = 36
    static let paletteDividerHeight: CGFloat = 18
    static let paletteGap: CGFloat = 8

    // Review
    static let reviewWidth: CGFloat = 820
    static let reviewNoteWidth: CGFloat = 640
    static let reviewArrow: CGFloat = 40
    static let reviewDotWidth: CGFloat = 18
    static let reviewDotLimit = 24
    /// Half the width of the arrows and dots, which the key hints must not touch.
    static let reviewHintsClearance: CGFloat = 230

    // Comics
    static let comicPopoverWidth: CGFloat = 300
    static let comicStagePadding = EdgeInsets(top: 18, leading: 10, bottom: 10, trailing: 10)
    static let comicPageGap: CGFloat = 4
    static let comicThumb = CGSize(width: 30, height: 45)
    static let comicThumbSpacing: CGFloat = 6
    static let comicThumbOpacity = 0.3
    static let comicStripWidth: CGFloat = 640
    static let pageGridThumb = CGSize(width: 92, height: 138)
    static let pageGridColumns = 4
    static let pageGridHeight: CGFloat = 520

    // PDFs
    static let pageColumnWidth: CGFloat = 180
    static let pageThumb = CGSize(width: 92, height: 120)
    static let pageFieldWidth: CGFloat = 40
    static let zoomValueWidth: CGFloat = 48
    static let pageMargin: CGFloat = 22

    // Opening and missing
    static let skeleton = CGSize(width: 300, height: 390)
    static let skeletonLine: CGFloat = 8
    static let skeletonLines = 15
    static let openingBar = CGSize(width: 360, height: 4)
    static let missingSymbol: CGFloat = 64
    static let stateTextWidth: CGFloat = 460
}
