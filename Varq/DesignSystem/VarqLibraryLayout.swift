import SwiftUI

/// Measurements for the library window, taken from the Blue hour screens.
enum VarqLibraryLayout {
    static let windowWidth: CGFloat = 1280
    static let windowHeight: CGFloat = 860
    static let windowMinimumWidth: CGFloat = 900
    static let windowMinimumHeight: CGFloat = 600

    // Rail
    static let railWidth: CGFloat = 248
    static let railPadding = EdgeInsets(top: 52, leading: 14, bottom: 20, trailing: 14)
    static let railHeaderPadding = EdgeInsets(top: 26, leading: 10, bottom: 6, trailing: 10)
    static let railRowHeight: CGFloat = 32
    static let railRowSpacing: CGFloat = 9
    static let railSymbolWidth: CGFloat = 16
    static let railAddButton: CGFloat = 22
    static let weekArcAspectRatio: CGFloat = 200.0 / 64.0
    static let weekArcLineWidth: CGFloat = 2.5
    static let weekArcMarker: CGFloat = 14

    // Bar
    static let barHeight: CGFloat = 54
    static let barTrailingPadding: CGFloat = 22
    static let barControlHeight: CGFloat = 30
    static let searchWidth: CGFloat = 270
    static let searchMinimumWidth: CGFloat = 150
    static let clearButton: CGFloat = 16

    // Sky
    static let heroHeight: CGFloat = 386
    static let heroTopPadding: CGFloat = 14
    static let heroCopyWidth: CGFloat = 600
    static let heroCopyMinimumWidth: CGFloat = 260
    static let heroLineWidth: CGFloat = 470
    static let heroSun: CGFloat = 360
    static let heroSunTrailing: CGFloat = 150
    /// Where the sun's top edge starts, and how far it sinks over a whole book.
    static let heroSunHighest: CGFloat = 46
    static let heroSunTravel: CGFloat = 126
    static let heroCoverWidth: CGFloat = 164
    static let heroCoverTrailing: CGFloat = 248
    static let heroArtReferenceWidth: CGFloat = 1032
    static let heroArtMinimumScale: CGFloat = 0.62
    static let emptySkyHeight: CGFloat = 380
    static let emptySun: CGFloat = 300
    static let emptySunTrailing: CGFloat = 220

    // Shelf
    static let coverMinimumWidth: CGFloat = 120
    static let coverAspectRatio: CGFloat = 2.0 / 3.0
    static let shelfColumnSpacing: CGFloat = 26
    static let shelfRowSpacing: CGFloat = 28
    static let shelfHeaderTop: CGFloat = 22
    static let progressHeight: CGFloat = 3
    static let coverBadge: CGFloat = 24
    static let warningBadge: CGFloat = 34
    static let countBadge: CGFloat = 22
    static let hoverLift: CGFloat = 4
    static let missingCoverOpacity = 0.35
    static let progressTrackOpacity = 0.14
    /// Typeset covers are laid out at this width and scaled to the size shown.
    static let typesetReferenceWidth: CGFloat = 134
    static let typesetPadding = EdgeInsets(top: 14, leading: 12, bottom: 12, trailing: 12)
    static let letterIndexWidth: CGFloat = 22
    static let letterMarker: CGFloat = 18
    static let dragTilt: Double = 4
    static let dragCoverWidth: CGFloat = 72

    // Continue strip
    static let stripHeight: CGFloat = 52
    static let stripCoverWidth: CGFloat = 26

    // Search
    static let searchCoverWidth: CGFloat = 52
    static let searchMatchOpacity = 0.38
    static let sunsetGlyph = CGSize(width: 120, height: 60)
    static let lockedGlyph = CGSize(width: 190, height: 95)

    // First run
    static let dropZoneMinimumHeight: CGFloat = 190
    static let dropZoneLineWidth: CGFloat = 2
    static let dropTargetOpacity = 0.16

    // Import popover
    static let importWidth: CGFloat = 440
    static let importListMaximumHeight: CGFloat = 320
}

/// Measurements shared by the sheets.
enum VarqSheetLayout {
    static let width: CGFloat = 460
    static let wideWidth: CGFloat = 540
    static let fieldHeight: CGFloat = 28
    static let buttonHeight: CGFloat = 28
    static let bookListHeight: CGFloat = 190
    static let bookListCoverWidth: CGFloat = 24
    static let detailsCoverWidth: CGFloat = 96
    static let previewHeight: CGFloat = 170
    static let labelWidth: CGFloat = 80
    static let pickerHeight: CGFloat = 420
}
