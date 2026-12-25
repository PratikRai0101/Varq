import SwiftUI

/// Measurements for the library window, taken from the Blue hour screens.
enum VarqLibraryLayout {
    static let windowWidth: CGFloat = 1280
    static let windowHeight: CGFloat = 860
    static let windowMinimumWidth: CGFloat? = VarqDevice.pick(mac: 900, pad: nil)
    static let windowMinimumHeight: CGFloat? = VarqDevice.pick(mac: 600, pad: nil)
    /// The library's left and right inset, shared by the bar, the sky and the shelf.
    static let pageInset: CGFloat = VarqDevice.pick(mac: VarqSpacing.pageInset, pad: 40)

    /// The edges the app draws to. On iPad the ground runs under the status bar, the home indicator and the keyboard,
    /// so a page never reflows because someone is typing.
    static let windowEdges: Edge.Set = VarqDevice.pick(mac: .top, pad: .all)

    // Rail
    static let railWidth: CGFloat = VarqDevice.pick(mac: 248, pad: 290)
    /// An iPad window narrower than this puts the rail away.
    static let railWindowMinimumWidth: CGFloat = 1000
    static let railPadding = EdgeInsets(top: VarqDevice.pick(mac: 52, pad: 50), leading: 14, bottom: 20, trailing: 14)
    static let railHeaderPadding = EdgeInsets(top: 26, leading: 10, bottom: 6, trailing: 10)
    static let railRowHeight: CGFloat = VarqDevice.pick(mac: 32, pad: 44)
    static let railRowSpacing: CGFloat = 9
    static let railSymbolWidth: CGFloat = VarqDevice.pick(mac: 16, pad: 20)
    static let railAddButton: CGFloat = VarqDevice.pick(mac: 22, pad: 36)
    static let weekArcAspectRatio: CGFloat = 200.0 / 64.0
    static let weekArcLineWidth: CGFloat = 2.5
    static let weekArcMarker: CGFloat = 14

    // Bar
    /// Room for the iPad's status bar.
    static let barTopMargin: CGFloat = VarqDevice.pick(mac: 0, pad: 24)
    static let barHeight: CGFloat = VarqDevice.pick(mac: 54, pad: 56)
    static let barTrailingPadding: CGFloat = 22
    static let barControlHeight: CGFloat = VarqDevice.pick(mac: 30, pad: 36)
    static let searchWidth: CGFloat = VarqDevice.pick(mac: 270, pad: 230)
    static let searchMinimumWidth: CGFloat = 150

    // Sky
    static let heroCopyMinimumWidth: CGFloat = 260
    static let heroArtMinimumScale: CGFloat = 0.62
    static let stateLineWidth: CGFloat = 470
    static let emptyCopyWidth: CGFloat = 600
    static let emptyCopyTopPadding: CGFloat = 14
    static let emptySkyHeight: CGFloat = 380
    /// Kept clear under the text: to the horizon, or upright to the sun.
    static let emptyCopyBottom: CGFloat = 32
    static let emptySun: CGFloat = 300
    static let emptySunTrailing: CGFloat = VarqDevice.pick(mac: 220, pad: 40)
    /// Upright, the sun comes up under the text instead of beside it.
    static let emptySkyHeightUpright: CGFloat = 500
    static let emptySunTrailingUpright: CGFloat = 60

    // Shelf
    static let coverMinimumWidth: CGFloat = VarqDevice.pick(mac: 120, pad: 130)
    static let coverAspectRatio: CGFloat = 2.0 / 3.0
    static let shelfColumnSpacing: CGFloat = VarqDevice.pick(mac: 26, pad: 20)
    static let shelfRowSpacing: CGFloat = VarqDevice.pick(mac: 28, pad: 26)
    /// At accessibility text sizes: a small cover with its text beside it.
    static let listCoverWidth: CGFloat = 84
    static let listTextMinimumWidth: CGFloat = 104
    static let listColumnSpacing: CGFloat = 34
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
    static let letterIndexWidth: CGFloat = VarqDevice.pick(mac: 22, pad: 32)
    static let letterMarker: CGFloat = VarqDevice.pick(mac: 18, pad: 22)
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
    static let fieldHeight: CGFloat = VarqDevice.pick(mac: 28, pad: 38)
    static let buttonHeight: CGFloat = VarqDevice.pick(mac: 28, pad: 38)
    static let bookListHeight: CGFloat = 190
    static let bookListCoverWidth: CGFloat = 24
    static let detailsCoverWidth: CGFloat = 96
    static let previewHeight: CGFloat = 170
    static let labelWidth: CGFloat = 80
    static let pickerHeight: CGFloat = 420
}
