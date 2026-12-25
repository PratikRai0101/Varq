import SwiftUI

/// Measurements for the reader, taken from the Blue hour screens.
enum VarqReaderLayout {
    // Bar
    /// Room for the iPad's status bar.
    static let barTopMargin: CGFloat = VarqDevice.pick(mac: 0, pad: 30)
    static let barHeight: CGFloat = VarqDevice.pick(mac: 52, pad: 56)
    static let barPadding = EdgeInsets(top: 0, leading: VarqDevice.pick(mac: 78, pad: 18), bottom: 0, trailing: 18)
    static let toolMinimumWidth: CGFloat = VarqDevice.pick(mac: 34, pad: 44)
    static let toolHeight: CGFloat = VarqDevice.pick(mac: 30, pad: 40)
    static let toolSpacing: CGFloat = 4
    static let toolSeparatorHeight: CGFloat = 20
    static let titleMinimumGap: CGFloat = 16
    static let titleMinimumWidth: CGFloat = 90
    /// The pointer brings the bar back from anywhere in this band.
    static let barRevealHeight: CGFloat = 78

    static let assistantNameMinimumWidth: CGFloat = VarqDevice.pick(mac: 0, pad: 900)

    // Page
    static let pageTopPadding: CGFloat = 14
    static let pageBottomPadding: CGFloat = VarqDevice.pick(mac: 22, pad: 40)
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
    static let chipHeight: CGFloat = VarqDevice.pick(mac: 26, pad: 34)
    static let writingPreviewHeight: CGFloat = 96
    static let rowPadding: CGFloat = VarqDevice.pick(mac: 8, pad: 13)
    static let dot: CGFloat = 10
    static let currentDot: CGFloat = 6
    static let noteRule: CGFloat = 2
    static let quoteRule: CGFloat = 3
    static let contentsIndent: CGFloat = 18
    static let assistantButtonHeight: CGFloat = VarqDevice.pick(mac: 32, pad: 42)

    // Appearance popover
    static let popoverWidth: CGFloat = 330
    static let toneCircle: CGFloat = 40

    // Note sheet
    static let noteSheetWidth: CGFloat = 540
    static let noteTextHeight: CGFloat = 128
    static let swatchHeight: CGFloat = VarqDevice.pick(mac: 28, pad: 38)

    // Selection palette
    static let paletteDot: CGFloat = VarqDevice.pick(mac: 16, pad: 20)
    static let paletteCell: CGFloat = VarqDevice.pick(mac: 26, pad: 36)
    static let paletteHeight: CGFloat = VarqDevice.pick(mac: 36, pad: 44)
    static let paletteRadius: CGFloat = VarqDevice.pick(mac: VarqRadius.search, pad: 22)
    static let paletteDividerHeight: CGFloat = 18
    static let paletteGap: CGFloat = VarqDevice.pick(mac: 8, pad: 20)
    static let paletteMargin: CGFloat = VarqDevice.pick(mac: 0, pad: 16)

    // Review
    static let reviewWidth: CGFloat = 820
    static let reviewNoteWidth: CGFloat = 640
    static let reviewArrow: CGFloat = VarqDevice.pick(mac: 40, pad: 48)
    static let reviewDotWidth: CGFloat = 18
    static let reviewDotLimit = 24
    /// Half the width of the arrows and dots, which the key hints must not touch.
    static let reviewHintsClearance: CGFloat = 230

    // Comics
    static let comicPopoverWidth: CGFloat = 300
    static let comicStagePadding = EdgeInsets(top: 18, leading: 10, bottom: 10, trailing: 10)
    static let comicStripBottom: CGFloat = VarqDevice.pick(mac: 16, pad: 28)
    static let comicPageGap: CGFloat = 4
    static let comicThumb = VarqDevice.pick(mac: CGSize(width: 30, height: 45), pad: CGSize(width: 36, height: 54))
    static let comicThumbSpacing: CGFloat = 6
    static let comicThumbOpacity = 0.3
    static let comicStripWidth: CGFloat = 640
    static let pageGridThumb = CGSize(width: 92, height: 138)
    static let pageGridColumns = 4
    static let pageGridHeight: CGFloat = 520

    // PDFs
    static let pageColumnWidth: CGFloat = VarqDevice.pick(mac: 180, pad: 224)
    static let pageThumb = CGSize(width: 92, height: 120)
    static let pageFieldWidth: CGFloat = VarqDevice.pick(mac: 40, pad: 48)
    static let zoomValueWidth: CGFloat = 48
    static let pageMargin: CGFloat = 22
    static let pageBreakMargin: CGFloat = VarqDevice.pick(mac: pageMargin, pad: 0)

    // Note pages, in units of a page 768 wide
    static let notePaperSpacing: CGFloat = 32
    static let notePaperMark: CGFloat = 1
    static let notePageMaximumZoom: CGFloat = 4
    /// Lets the end of a page scroll clear of the system's pens.
    static let notePageToolRoom: CGFloat = 120

    // Opening and missing
    static let skeleton = CGSize(width: 300, height: 390)
    static let skeletonLine: CGFloat = 8
    static let skeletonLines = 15
    static let openingBar = CGSize(width: 360, height: 4)
    static let missingSymbol: CGFloat = 64
    static let stateTextWidth: CGFloat = 460
}
