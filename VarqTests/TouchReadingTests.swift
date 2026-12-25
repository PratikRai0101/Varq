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
