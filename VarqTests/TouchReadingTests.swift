import CoreGraphics
import Testing
@testable import Varq

@MainActor
struct PageSwipeTests {
    @Test func slowLongSwipesAndShortFlicksBothTurnThePage() {
        #expect(PageSwipe(translation: CGPoint(x: -60, y: 20)).turn == .forward)
        #expect(PageSwipe(translation: CGPoint(x: 60, y: -20)).turn == .backward)
        #expect(PageSwipe(translation: CGPoint(x: -20, y: 5), speed: -500).turn == .forward)
        #expect(PageSwipe(translation: CGPoint(x: -20, y: 5), speed: -100).turn == nil)
    }

    @Test func aFingerThatTurnsBackDoesNotCountAsAFlick() {
        #expect(PageSwipe(translation: CGPoint(x: -20, y: 0), speed: 500).turn == nil)
    }

    @Test func scrollingAndHoldingDoNotTurnThePage() {
        #expect(PageSwipe(translation: CGPoint(x: -60, y: 80)).turn == nil)
        #expect(!PageSwipe.canBegin(translation: CGPoint(x: 4, y: 12), heldFor: 0))
        #expect(!PageSwipe.canBegin(translation: CGPoint(x: 12, y: 2), heldFor: 1))
        #expect(PageSwipe.canBegin(translation: CGPoint(x: 12, y: 2), heldFor: 0.1))
    }

    @Test func aZoomedPageTurnsOnlyFromItsEdge() {
        let room = PageSwipe.Room(left: true, right: false)
        #expect(PageSwipe(translation: CGPoint(x: -60, y: 0), room: room).turn == .forward)
        #expect(PageSwipe(translation: CGPoint(x: 60, y: 0), room: room).turn == nil)
    }
}

@MainActor
struct PencilStrokeTests {
    private func stroke(_ x: CGFloat, _ y: CGFloat = 0, isFinished: Bool = false) -> PencilStroke {
        PencilStroke(start: .zero, end: CGPoint(x: x, y: y), isFinished: isFinished)
    }

    @Test func aSmallWobbleStaysOnItsLine() {
        #expect(stroke(100, 9).straightened.end == CGPoint(x: 100, y: 0))
        #expect(stroke(100, 30).straightened.end == CGPoint(x: 100, y: 30))
    }

    @Test func everyLineIsFinishedInOrder() async {
        let queue = PencilStrokeQueue()
        var drawn: [PencilStroke] = []
        await queue.add(stroke(1)) { first in
            drawn.append(first)
            guard first == stroke(1) else { return }
            // These arrive while the first is still being drawn.
            for next in [stroke(2), stroke(3), stroke(4, isFinished: true), stroke(5), stroke(6, isFinished: true)] {
                await queue.add(next) { drawn.append($0) }
            }
        }
        #expect(drawn == [stroke(1), stroke(4, isFinished: true), stroke(6, isFinished: true)])
    }
}
