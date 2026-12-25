import AppKit
import Testing
@testable import Varq

@MainActor
struct PageTurnerTests {
    /// A book of ten pages that is open in the middle.
    private final class Pages: PageTurning {
        var page = 5
        var last = 9
        private var held: Int?

        func pageSnapshot() async -> PlatformImage? { PlatformImage(size: CGSize(width: 8, height: 8)) }
        func goForward() async -> Bool { move(1) }
        func goBackward() async -> Bool { move(-1) }
        func holdTurn(_ direction: PageTurnDirection) async -> Bool {
            await Task.yield()
            let step = direction == .forward ? 1 : -1
            guard move(step) else { return false }
            held = step
            return true
        }
        func endTurn(isKept: Bool) async {
            if let held, !isKept { page -= held }
            held = nil
        }
        private func move(_ step: Int) -> Bool {
            guard (0...last).contains(page + step) else { return false }
            page += step
            return true
        }
    }

    private func turner(_ pages: Pages) -> PageTurner {
        let turner = PageTurner(book: pages)
        turner.width = 800
        return turner
    }

    /// Animations finish on their own time, so this waits for what they lead to.
    private func wait(until isDone: () -> Bool) async throws {
        for _ in 0..<300 where !isDone() { try await Task.sleep(for: .milliseconds(10)) }
        #expect(isDone())
    }

    @Test func thePageFollowsTheFingerAndStaysTurned() async throws {
        let pages = Pages(), turner = turner(pages)
        turner.beginDrag(.forward)
        turner.moveDrag(to: 200)
        try await wait { turner.progress == 0.25 }
        #expect(turner.isFollowingFinger && turner.outgoingPage != nil && pages.page == 6)
        turner.moveDrag(to: 400)
        #expect(turner.progress == 0.5)
        turner.endDrag(isKept: true)
        try await wait { turner.outgoingPage == nil }
        #expect(pages.page == 6)
    }

    @Test func aPageLetGoTooEarlyComesBack() async throws {
        let pages = Pages(), turner = turner(pages)
        turner.beginDrag(.backward)
        turner.moveDrag(to: 30)
        try await wait { turner.progress > 0 }
        turner.endDrag(isKept: false)
        try await wait { turner.outgoingPage == nil }
        #expect(pages.page == 5)
    }

    @Test func aSwipeFasterThanTheNextPageStillTurnsIt() async throws {
        let pages = Pages(), turner = turner(pages)
        turner.beginDrag(.forward)
        turner.endDrag(isKept: true)
        try await wait { pages.page == 6 && turner.outgoingPage == nil }
        turner.beginDrag(.forward)
        turner.endDrag(isKept: true)
        try await wait { pages.page == 7 && turner.outgoingPage == nil }
    }

    @Test func swipesInQuickSuccessionAllCount() async throws {
        let pages = Pages(), turner = turner(pages)
        for _ in 0..<3 {
            turner.beginDrag(.forward)
            turner.endDrag(isKept: true)
        }
        try await wait { pages.page == 8 }
    }

    @Test func aTurnWaitsForThePageThatIsGoingBack() async throws {
        let pages = Pages(), turner = turner(pages)
        turner.beginDrag(.forward)
        turner.moveDrag(to: 30)
        try await wait { turner.progress > 0 }
        turner.endDrag(isKept: false)
        turner.turn(.forward)
        try await wait { pages.page == 6 && turner.outgoingPage == nil }
    }

    @Test func nothingMovesPastTheLastPage() async throws {
        let pages = Pages(), turner = turner(pages)
        pages.page = 9
        turner.beginDrag(.forward)
        turner.moveDrag(to: 300)
        try await Task.sleep(for: .milliseconds(50))
        #expect(turner.outgoingPage == nil && turner.progress == 0)
        turner.endDrag(isKept: true)
        turner.turn(.backward)
        try await wait { pages.page == 8 }
    }

    @Test func withReducedMotionThePageWaitsForTheFingerToLetGo() async throws {
        let pages = Pages(), turner = turner(pages)
        turner.reducesMotion = true
        turner.beginDrag(.forward)
        turner.moveDrag(to: 300)
        #expect(turner.outgoingPage == nil && pages.page == 5)
        turner.endDrag(isKept: true)
        try await wait { pages.page == 6 }
    }
}
