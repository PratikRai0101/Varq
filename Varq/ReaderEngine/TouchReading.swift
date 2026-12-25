import CoreGraphics
import Foundation

/// A page that has something of its own to tap, such as a note's number, where a tap must not turn the page.
@MainActor
protocol TapTargetProviding: AnyObject {
    func hasTapTarget(at point: CGPoint) async -> Bool
}

/// Text that can be highlighted by drawing along it.
@MainActor
protocol TextStrokeDrawing: AnyObject {
    /// Lays ink over whole words between two points in the renderer's view, in place of any earlier stroke.
    /// The next highlights to be rendered take the stroke's place.
    func drawStroke(from start: CGPoint, to end: CGPoint, in color: HighlightColorTag) async
    /// What the ink covers now.
    func drawnPassage() async -> ReaderSelection?
    func removeStroke() async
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

    /// Where a finger that has only just moved is going. The system may ask before it has counted any distance.
    static func heading(translation: CGPoint, velocity: CGPoint) -> CGPoint { translation == .zero ? velocity : translation }

    /// Up and down belongs to the page, and holding first selects text.
    static func canBegin(heading: CGPoint, heldFor: TimeInterval) -> Bool {
        abs(heading.x) > abs(heading.y) && heldFor < VarqMotion.longestTap
    }

    /// Nil until the finger has gone far enough, or left the screen fast enough.
    var turn: PageTurnDirection? {
        let isFlick = abs(speed) >= VarqLayout.pageTurnFlickSpeed && speed * translation.x > 0
        guard abs(translation.x) > abs(translation.y), abs(translation.x) >= VarqLayout.pageTurnSwipeDistance || isFlick else { return nil }
        if translation.x < 0 { return room.right ? nil : .forward }
        return room.left ? nil : .backward
    }
}

/// A page that moves with the finger that is turning it.
struct PageDrag: Equatable {
    let direction: PageTurnDirection
    /// How far the finger has gone the way it set out. Less than nothing once it's past its start.
    let distance: CGFloat
    let speed: CGFloat

    init(direction: PageTurnDirection, translation: CGFloat, speed: CGFloat = 0) {
        self.direction = direction
        distance = direction == .forward ? -translation : translation
        self.speed = direction == .forward ? -speed : speed
    }

    static func direction(of translation: CGFloat) -> PageTurnDirection { translation < 0 ? .forward : .backward }

    /// Letting go turns the page after the same short way as any swipe, unless the finger was flicking it back.
    var turnsPage: Bool {
        if speed <= -VarqLayout.pageTurnFlickSpeed { return false }
        return distance >= VarqLayout.pageTurnSwipeDistance || (distance > 0 && speed >= VarqLayout.pageTurnFlickSpeed)
    }
}

/// A highlight chosen on the page, by drawing it or tapping it, and where it is in the renderer's view.
struct PickedHighlight: Equatable {
    let id: UUID
    let bounds: CGRect
    /// Drawing one already did what the reader wanted, so its choices leave by themselves. A tap asked for them.
    var isJustDrawn = false
}

@MainActor
protocol HighlightHitTesting: AnyObject {
    func highlight(at point: CGPoint) async -> PickedHighlight?
}

/// The Pencil's way across the text so far.
struct PencilStroke: Equatable {
    let start: CGPoint
    let end: CGPoint
    let isFinished: Bool

    /// Hands wobble, and a line that slips a little shouldn't take the next line of text with it.
    var straightened: PencilStroke {
        guard abs(end.y - start.y) < VarqLayout.pencilLineDrift else { return self }
        return PencilStroke(start: start, end: CGPoint(x: end.x, y: start.y), isFinished: isFinished)
    }

    var bounds: CGRect {
        CGRect(x: min(start.x, end.x), y: min(start.y, end.y), width: abs(end.x - start.x), height: abs(end.y - start.y))
    }
}

/// Handles the Pencil's movements one after another. Positions it has already moved on from are skipped, but
/// the end of a line never is.
@MainActor
final class PencilStrokeQueue {
    private var waiting: [PencilStroke] = []
    private var isBusy = false

    func add(_ stroke: PencilStroke, draw: (PencilStroke) async -> Void) async {
        if waiting.last?.isFinished == false { waiting.removeLast() }
        waiting.append(stroke)
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        while !waiting.isEmpty { await draw(waiting.removeFirst()) }
    }
}
