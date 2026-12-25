import Foundation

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

/// A finger dragged across the page.
struct PageSwipe {
    /// Which ways the page itself can still move, when it is wider than the screen.
    struct Room: Equatable {
        var left = false
        var right = false
    }

    let translation: CGPoint
    var speed: CGFloat = 0
    /// The page scrolls until its edge shows, and only a swipe from there turns it.
    var room = Room()

    /// Up and down belongs to the page, and holding first selects text.
    static func canBegin(translation: CGPoint, heldFor: TimeInterval) -> Bool {
        abs(translation.x) > abs(translation.y) && heldFor < VarqMotion.longestTap
    }

    /// Nil until the finger has gone far enough, or left the screen fast enough.
    var turn: PageTurnDirection? {
        let isFlick = abs(speed) >= VarqLayout.pageTurnFlickSpeed && speed * translation.x > 0
        guard abs(translation.x) > abs(translation.y), abs(translation.x) >= VarqLayout.pageTurnSwipeDistance || isFlick else { return nil }
        if translation.x < 0 { return room.right ? nil : .forward }
        return room.left ? nil : .backward
    }
}
