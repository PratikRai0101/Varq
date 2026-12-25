import Observation
import SwiftUI

enum PageTurnDirection {
    case forward
    case backward
}

/// What a page turn needs from the open book.
@MainActor
protocol PageTurning: AnyObject {
    /// Comics can read from right to left, and their pages are bound on the right.
    var readsRightToLeft: Bool { get }
    /// The page as it looks now. One that has only just been turned to may still have to be drawn.
    func pageFace(isNew: Bool) async -> PageFace?
    func goForward() async -> Bool
    func goBackward() async -> Bool
    /// Shows the next page while the finger is still down. False at either end of the book.
    func holdTurn(_ direction: PageTurnDirection) async -> Bool
    /// Keeps the page being held, or goes back to the one before.
    func endTurn(isKept: Bool) async
}

/// Turns the pages of a book like paper, on their own or under the reader's finger.
///
/// Reading on lifts the page off the next one. Reading back lays the page before down again, so the same sheet
/// moves the same way in reverse.
@MainActor
@Observable
final class PageTurner {
    /// The paper that moves.
    struct Sheet {
        var front: PageFace
        /// The page printed on the other side, when two pages are open and the sheet lands on the left one.
        var back: PageFace?
        let isBoundRight: Bool
        /// How far it leans at first. More than nothing brings the bottom corner up before the top one.
        let lean: CGFloat
    }

    private struct Drag {
        let direction: PageTurnDirection
        let grip: CGFloat
        var distance: CGFloat = 0
        /// The next page is there, so the sheet can move.
        var isHeld = false
        var isKept: Bool?
    }

    /// Something that waits for the page to stop moving.
    private struct Landing {
        let number: Int
        let target: CGFloat
        let continuation: CheckedContinuation<Void, Never>
        var isHurried = false
    }

    private(set) var sheet: Sheet?
    /// How far the sheet is turned: 0 is flat on its page, and 1 is out of the way.
    private(set) var progress: CGFloat = 0
    /// The page that was on screen before, for as long as the book's own view already shows another.
    private(set) var cover: PageFace?
    /// With Reduce Motion the old page fades instead of turning.
    private(set) var coverOpacity = 1.0
    @ObservationIgnored var width: CGFloat = 0
    @ObservationIgnored var reducesMotion = false

    private let book: any PageTurning
    @ObservationIgnored private var isLifting = true
    @ObservationIgnored private var isBusy = false
    @ObservationIgnored private var drag: Drag?
    /// A finger that came down while the last page was still moving. It takes hold of the next one.
    @ObservationIgnored private var lateDrag: Drag?
    /// Turns asked for while a page was still moving, forward less backward.
    @ObservationIgnored private var waitingPages = 0
    @ObservationIgnored private var landing: Landing?
    @ObservationIgnored private var landingCount = 0

    init(book: any PageTurning) { self.book = book }

    func turn(_ direction: PageTurnDirection) {
        guard !isBusy else {
            waitingPages += direction == .forward ? 1 : -1
            // The page under a finger comes first, in its own time.
            if drag == nil { hurry() }
            return
        }
        turn(direction, pages: 1)
    }

    /// Several pages go over as one sheet, so holding an arrow key keeps up.
    private func turn(_ direction: PageTurnDirection, pages: Int) {
        isBusy = true
        Task {
            if reducesMotion {
                await fade(direction, pages: pages)
            } else if await prepare(direction, grip: VarqLayout.pageTurnRestingGrip, turn: { await go(direction, pages: pages) }) {
                await animate(to: isLifting ? 1 : 0, with: VarqMotion.pageTurn)
            }
            finish()
        }
    }

    // MARK: Under the finger

    /// `grip` is how far down the page the finger took hold, from 0 to 1.
    func beginDrag(_ direction: PageTurnDirection, grip: CGFloat = VarqLayout.pageTurnRestingGrip) {
        guard !isBusy, !reducesMotion else {
            lateDrag = Drag(direction: direction, grip: grip)
            hurry()
            return
        }
        isBusy = true
        drag = Drag(direction: direction, grip: grip)
        Task {
            guard await prepare(direction, grip: grip, turn: { await book.holdTurn(direction) }) else {
                drag = nil
                return finish()
            }
            drag?.isHeld = true
            if drag?.isKept == nil { follow() } else { await settle() }
        }
    }

    func moveDrag(to distance: CGFloat) {
        if lateDrag != nil {
            lateDrag?.distance = max(distance, 0)
            return
        }
        guard drag?.isKept == nil else { return }
        drag?.distance = max(distance, 0)
        if drag?.isHeld == true { follow() }
    }

    func endDrag(isKept: Bool) {
        if let late = lateDrag {
            lateDrag = nil
            if isKept { turn(late.direction) }
            return
        }
        guard drag != nil, drag?.isKept == nil else { return }
        drag?.isKept = isKept
        // A quick swipe is over before the next page is there. It settles as soon as it is.
        if drag?.isHeld == true { Task { await settle() } }
    }

    private func follow() {
        guard let drag, width > 0 else { return }
        let share = min(drag.distance / width, 1)
        // A sheet coming back is already at the edge of the page when the finger starts to pull it.
        withAnimation(VarqMotion.pageFollow) { progress = isLifting ? share : VarqLayout.pageTurnEntry * (1 - share) }
    }

    private func settle() async {
        let isKept = drag?.isKept == true
        drag = nil
        if isKept {
            async let ended: Void = book.endTurn(isKept: true)
            await animate(to: isLifting ? 1 : 0, with: VarqMotion.pageSettle)
            await ended
        } else {
            await animate(to: isLifting ? 0 : 1, with: VarqMotion.pageSettle)
            // The old page still covers everything while the book goes back to it.
            await book.endTurn(isKept: false)
        }
        finish()
    }

    // MARK: Showing it

    /// Puts the right sheet of paper over the book and turns the book itself underneath. False when there's no such page.
    private func prepare(_ direction: PageTurnDirection, grip: CGFloat, turn: () async -> Bool) async -> Bool {
        let isBoundRight = book.readsRightToLeft
        isLifting = (direction == .forward) != isBoundRight
        let lean = (grip * 2 - 1) * VarqLayout.pageTurnLean
        let old = await book.pageFace(isNew: false)
        progress = 0
        if isLifting {
            sheet = old.map { Sheet(front: $0, isBoundRight: isBoundRight, lean: lean) }
        } else {
            cover = old
        }
        guard await turn() else { return false }
        guard !isLifting || old?.isSpread == true else { return true }
        guard let old, let new = await book.pageFace(isNew: true) else { return true }
        let isSpread = old.isSpread && new.isSpread
        if isLifting {
            if isSpread { sheet?.back = new }
        } else {
            progress = 1
            sheet = Sheet(front: new, back: isSpread ? old : nil, isBoundRight: isBoundRight, lean: lean)
            // It has to be on screen, out of the way, before it can move from there.
            try? await Task.sleep(for: .milliseconds(VarqMotion.pageTurnSetMilliseconds))
        }
        return true
    }

    private func fade(_ direction: PageTurnDirection, pages: Int) async {
        cover = await book.pageFace(isNew: false)
        guard await go(direction, pages: pages) else { return }
        await withCheckedContinuation { continuation in
            withAnimation(.easeInOut(duration: VarqMotion.reducedMotionPageTurnDuration), completionCriteria: .logicallyComplete) {
                coverOpacity = 0
            } completion: { continuation.resume() }
        }
    }

    private func animate(to target: CGFloat, with animation: Animation) async {
        landingCount += 1
        let number = landingCount
        await withCheckedContinuation { continuation in
            landing = Landing(number: number, target: target, continuation: continuation)
            withAnimation(animation, completionCriteria: .logicallyComplete) { progress = target } completion: { self.land(number) }
            if waitingPages != 0 || lateDrag != nil { hurry() }
        }
    }

    /// Someone is waiting for the next page, so this one gets out of the way.
    private func hurry() {
        guard let landing, !landing.isHurried else { return }
        self.landing?.isHurried = true
        // A new target, however close to the last one, is what makes SwiftUI take the new animation.
        let target = landing.target + (landing.target > 0.5 ? 0.001 : -0.001)
        withAnimation(VarqMotion.pageHurry, completionCriteria: .logicallyComplete) { progress = target } completion: { self.land(landing.number) }
    }

    /// Both animations of a hurried page end here, and the first one lets it go.
    private func land(_ number: Int) {
        guard let landing, landing.number == number else { return }
        self.landing = nil
        landing.continuation.resume()
    }

    private func finish() {
        sheet = nil
        cover = nil
        progress = 0
        coverOpacity = 1
        isBusy = false
        if waitingPages != 0 {
            let pages = waitingPages
            waitingPages = 0
            turn(pages > 0 ? .forward : .backward, pages: abs(pages))
        } else if let late = lateDrag, !reducesMotion {
            lateDrag = nil
            beginDrag(late.direction, grip: late.grip)
            moveDrag(to: late.distance)
        }
    }

    /// False when there was nowhere to go at all.
    private func go(_ direction: PageTurnDirection, pages: Int) async -> Bool {
        for page in 0..<pages {
            let hasMoved = switch direction {
            case .forward: await book.goForward()
            case .backward: await book.goBackward()
            }
            if !hasMoved { return page > 0 }
        }
        return true
    }
}
