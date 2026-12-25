import AppKit
import Testing
@testable import Varq

@MainActor
struct PageTurnerTests {
    /// A book of ten pages that is open in the middle.
    private final class Pages: PageTurning {
        var page = 5
        var last = 9
        var readsRightToLeft = false
        var isSpread = false
        /// What is on screen at the moment the book moves underneath.
        var willMove: () -> Void = {}
        private var held: Int?

        func pageFace(isNew: Bool) async -> PageFace? {
            PageFace(image: PlatformImage(size: CGSize(width: 8, height: 8)), isSpread: isSpread, furniture: PageFurniture(pageLabel: "\(page)"))
        }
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
            willMove()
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
        #expect(turner.sheet?.front.furniture.pageLabel == "5" && turner.sheet?.back == nil && pages.page == 6)
        turner.moveDrag(to: 400)
        #expect(turner.progress == 0.5)
        turner.endDrag(isKept: true)
        try await wait { !turner.isShowing }
        #expect(pages.page == 6)
    }

    @Test func aPageLetGoTooEarlyComesBack() async throws {
        let pages = Pages(), turner = turner(pages)
        turner.beginDrag(.backward)
        turner.moveDrag(to: 30)
        try await wait { turner.sheet != nil }
        turner.endDrag(isKept: false)
        try await wait { !turner.isShowing }
        #expect(pages.page == 5)
    }

    @Test func aSwipeFasterThanTheNextPageStillTurnsIt() async throws {
        let pages = Pages(), turner = turner(pages)
        turner.beginDrag(.forward)
        turner.endDrag(isKept: true)
        try await wait { pages.page == 6 && !turner.isShowing }
        turner.beginDrag(.forward)
        turner.endDrag(isKept: true)
        try await wait { pages.page == 7 && !turner.isShowing }
    }

    @Test func swipesInQuickSuccessionAllCount() async throws {
        let pages = Pages(), turner = turner(pages)
        for _ in 0..<3 {
            turner.beginDrag(.forward)
            turner.endDrag(isKept: true)
        }
        try await wait { pages.page == 8 }
    }

    @Test func turnsAskedForInAHurryAllCount() async throws {
        let pages = Pages(), turner = turner(pages)
        for _ in 0..<4 { turner.turn(.forward) }
        turner.turn(.backward)
        try await wait { pages.page == 8 && !turner.isShowing }
        // Past the end it stops on the last page.
        for _ in 0..<4 { turner.turn(.forward) }
        try await wait { pages.page == 9 && !turner.isShowing }
    }

    @Test func aFingerThatComesDownEarlyTakesHoldOfTheNextPage() async throws {
        let pages = Pages(), turner = turner(pages)
        turner.turn(.forward)
        turner.beginDrag(.forward)
        turner.moveDrag(to: 200)
        try await wait { pages.page == 7 && turner.progress == 0.25 }
        turner.moveDrag(to: 400)
        #expect(turner.progress == 0.5 && turner.sheet?.front.furniture.pageLabel == "6")
        turner.endDrag(isKept: false)
        try await wait { pages.page == 6 && !turner.isShowing }
    }

    @Test func aTurnWaitsForThePageThatIsGoingBack() async throws {
        let pages = Pages(), turner = turner(pages)
        turner.beginDrag(.forward)
        turner.moveDrag(to: 30)
        try await wait { turner.progress > 0 }
        turner.endDrag(isKept: false)
        turner.turn(.forward)
        try await wait { pages.page == 6 && !turner.isShowing }
    }

    @Test func nothingMovesPastTheLastPage() async throws {
        let pages = Pages(), turner = turner(pages)
        pages.page = 9
        turner.beginDrag(.forward)
        turner.moveDrag(to: 300)
        try await Task.sleep(for: .milliseconds(50))
        #expect(!turner.isShowing && turner.progress == 0)
        turner.endDrag(isKept: true)
        turner.turn(.backward)
        try await wait { pages.page == 8 }
    }

    @Test func withReducedMotionThePageWaitsForTheFingerToLetGo() async throws {
        let pages = Pages(), turner = turner(pages)
        turner.reducesMotion = true
        turner.beginDrag(.forward)
        turner.moveDrag(to: 300)
        #expect(!turner.isShowing && pages.page == 5)
        turner.endDrag(isKept: true)
        try await wait { pages.page == 6 }
    }

    @Test func readingBackLaysThePageBeforeDownAgain() async throws {
        let pages = Pages(), turner = turner(pages)
        turner.beginDrag(.backward)
        turner.moveDrag(to: 400)
        try await wait { turner.sheet != nil && turner.progress < 0.5 }
        #expect(turner.sheet?.front.furniture.pageLabel == "4" && turner.cover?.furniture.pageLabel == "5")
        turner.moveDrag(to: 800)
        #expect(turner.progress == 0)
        turner.endDrag(isKept: true)
        try await wait { !turner.isShowing }
        #expect(pages.page == 4)
    }

    @Test func aSheetInASpreadHasTheNextPageOnItsBack() async throws {
        let pages = Pages(), turner = turner(pages)
        pages.isSpread = true
        turner.beginDrag(.forward)
        turner.moveDrag(to: 100)
        try await wait { turner.progress > 0 }
        #expect(turner.sheet?.front.furniture.pageLabel == "5" && turner.sheet?.back?.furniture.pageLabel == "6")
        turner.endDrag(isKept: true)
        try await wait { !turner.isShowing }

        turner.beginDrag(.backward)
        turner.moveDrag(to: 100)
        try await wait { turner.sheet != nil }
        #expect(turner.sheet?.front.furniture.pageLabel == "5" && turner.sheet?.back?.furniture.pageLabel == "6")
    }

    @Test func aBookReadFromRightToLeftTurnsTheOtherWay() async throws {
        let pages = Pages(), turner = turner(pages)
        pages.readsRightToLeft = true
        // The page from the left comes next here, so this one is lifted off it.
        turner.beginDrag(.backward)
        turner.moveDrag(to: 200)
        try await wait { turner.progress == 0.25 }
        #expect(turner.sheet?.isBoundRight == true && turner.sheet?.front.furniture.pageLabel == "5" && turner.cover == nil)
    }

    @Test func takingHoldHighUpLeansThePageTheOtherWay() async throws {
        for (grip, isPositive) in [(0.1, false), (0.9, true)] {
            let turner = turner(Pages())
            turner.beginDrag(.forward, grip: grip)
            try await wait { turner.sheet != nil }
            #expect(((turner.sheet?.lean ?? 0) > 0) == isPositive)
        }
    }

    @Test func withReducedMotionThePageFadesInsteadOfTurning() async throws {
        let pages = Pages(), turner = turner(pages)
        turner.reducesMotion = true
        var fading: String?
        pages.willMove = {
            #expect(turner.sheet == nil)
            fading = turner.cover?.furniture.pageLabel
        }
        turner.turn(.forward)
        try await wait { pages.page == 6 && !turner.isShowing }
        #expect(fading == "5")
    }
}

private extension PageTurner {
    var isShowing: Bool { sheet != nil || cover != nil }
}
