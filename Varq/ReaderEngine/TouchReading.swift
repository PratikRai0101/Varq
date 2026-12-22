import CoreGraphics

/// A page that has something of its own to tap, such as a note's number, where a tap must not turn the page.
@MainActor
protocol TapTargetProviding: AnyObject {
    func hasTapTarget(at point: CGPoint) async -> Bool
}

/// Text that can be picked by drawing along it.
@MainActor
protocol TextStrokeSelecting: AnyObject {
    /// Selects whole words between two points in the renderer's view.
    func selectText(from start: CGPoint, to end: CGPoint) async
}

/// What a tap on the page does, by where it lands.
enum PageTap: Equatable {
    case turn(PageTurnDirection)
    case toggleBar

    init(x: CGFloat, width: CGFloat) {
        let edge = min(width * VarqLayout.tapZoneFraction, VarqLayout.tapZoneMaximum)
        if x < edge {
            self = .turn(.backward)
        } else if x > width - edge {
            self = .turn(.forward)
        } else {
            self = .toggleBar
        }
    }
}
