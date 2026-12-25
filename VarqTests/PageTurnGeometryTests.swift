import CoreFoundation
import Testing
@testable import Varq

@MainActor
struct PageTurnGeometryTests {
    @Test func forwardTurnWipesFromTheRight() {
        let start = PageTurnGeometry(direction: .forward, width: 800, progress: 0, shadowWidth: 90)
        #expect(start.outgoingWidth == 800)
        #expect(start.shadowOrigin == 800)
        let middle = PageTurnGeometry(direction: .forward, width: 800, progress: 0.5, shadowWidth: 90)
        #expect(middle.outgoingOrigin == 0)
        #expect(middle.outgoingWidth == 400)
        #expect(middle.shadowOrigin == 400)
    }

    @Test func backwardTurnMirrorsTheEdge() {
        let middle = PageTurnGeometry(direction: .backward, width: 800, progress: 0.25, shadowWidth: 90)
        #expect(middle.outgoingOrigin == 200)
        #expect(middle.outgoingWidth == 600)
        #expect(middle.shadowOrigin == 110)
    }

    @Test func progressOutsideTheTurnIsClamped() {
        #expect(PageTurnGeometry(direction: .forward, width: 800, progress: 1.4).outgoingWidth == 0)
        #expect(PageTurnGeometry(direction: .backward, width: 800, progress: -1).outgoingWidth == 800)
    }

    @Test func aPageUnderTheFingerMovesTheWholeWay() {
        #expect(PageTurnGeometry(direction: .forward, width: 800, progress: 0.25).slide == -200)
        #expect(PageTurnGeometry(direction: .backward, width: 800, progress: 0.25).slide == 200)
    }
}
