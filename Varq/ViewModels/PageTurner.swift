import Observation
import SwiftUI

/// What a page turn needs from the open book.
@MainActor
protocol PageTurning: AnyObject {
    func pageSnapshot() async -> PlatformImage?
    func goForward() async -> Bool
    func goBackward() async -> Bool
    /// Shows the next page while the finger is still down. False at either end of the book.
    func holdTurn(_ direction: PageTurnDirection) async -> Bool
    /// Keeps the page being held, or goes back to the one before.
    func endTurn(isKept: Bool) async
}

/// Moves the old page away over the next one, either on its own or under the reader's finger.
@MainActor
@Observable
final class PageTurner {
    private struct Drag {
        var distance: CGFloat = 0
        /// The next page is there, so the old one can move.
        var isHeld = false
        var isKept: Bool?
    }

    private(set) var direction = PageTurnDirection.forward
    /// How far the old page has gone, from 0 to 1.
    private(set) var progress: CGFloat = 0
    private(set) var outgoingPage: PlatformImage?
    /// The old page slides with the finger. Otherwise it's wiped away where it lies.
    private(set) var isFollowingFinger = false
    @ObservationIgnored var width: CGFloat = 0
    @ObservationIgnored var reducesMotion = false

    private let book: any PageTurning
    @ObservationIgnored private var isBusy = false
    @ObservationIgnored private var isGoingBack = false
    @ObservationIgnored private var drag: Drag?
    /// A finger that came down while the last page was still moving.
    @ObservationIgnored private var lateDrag: PageTurnDirection?
    @ObservationIgnored private var waitingTurns: [PageTurnDirection] = []

    init(book: any PageTurning) { self.book = book }

    func turn(_ direction: PageTurnDirection) {
        // The page under a finger, or on its way back, comes first.
        if drag != nil || isGoingBack {
            waitingTurns.append(direction)
            return
        }
        // Holding an arrow key moves at once instead of queueing one animation per page.
        guard !isBusy else {
            Task { await go(direction) }
            return
        }
        isBusy = true
        Task {
            let page = await book.pageSnapshot()
            show(page, going: direction, followingFinger: false)
            if await go(direction) {
                await animate(to: 1, with: reducesMotion
                    ? .easeInOut(duration: VarqMotion.reducedMotionPageTurnDuration)
                    : .timingCurve(0.45, 0.05, 0.25, 1, duration: VarqMotion.pageTurnDuration))
            }
            finish()
        }
    }

    // MARK: Under the finger

    func beginDrag(_ direction: PageTurnDirection) {
        guard !isBusy, !reducesMotion else {
            lateDrag = direction
            return
        }
        isBusy = true
        drag = Drag()
        Task {
            let page = await book.pageSnapshot()
            show(page, going: direction, followingFinger: true)
            guard await book.holdTurn(direction) else {
                drag = nil
                return finish()
            }
            drag?.isHeld = true
            if drag?.isKept == nil { follow() } else { await settle() }
        }
    }

    func moveDrag(to distance: CGFloat) {
        guard drag?.isKept == nil else { return }
        drag?.distance = max(distance, 0)
        if drag?.isHeld == true { follow() }
    }

    func endDrag(isKept: Bool) {
        if let late = lateDrag {
            lateDrag = nil
            if isKept { turn(late) }
            return
        }
        guard drag != nil, drag?.isKept == nil else { return }
        drag?.isKept = isKept
        // A quick swipe is over before the next page is there. It settles as soon as it is.
        if drag?.isHeld == true { Task { await settle() } }
    }

    private func follow() {
        guard let drag, width > 0 else { return }
        withAnimation(VarqMotion.pageFollow) { progress = min(drag.distance / width, 1) }
    }

    private func settle() async {
        let isKept = drag?.isKept == true
        drag = nil
        if isKept {
            async let ended: Void = book.endTurn(isKept: true)
            await animate(to: 1, with: VarqMotion.pageSettle)
            await ended
        } else {
            isGoingBack = true
            await animate(to: 0, with: VarqMotion.pageSettle)
            // The old page still covers everything while the book goes back to it.
            await book.endTurn(isKept: false)
            isGoingBack = false
        }
        finish()
    }

    // MARK: Showing it

    private func show(_ page: PlatformImage?, going direction: PageTurnDirection, followingFinger: Bool) {
        self.direction = direction
        isFollowingFinger = followingFinger
        progress = 0
        outgoingPage = page
    }

    private func animate(to end: CGFloat, with animation: Animation) async {
        await withCheckedContinuation { continuation in
            withAnimation(animation, completionCriteria: .logicallyComplete) { progress = end } completion: { continuation.resume() }
        }
    }

    private func finish() {
        outgoingPage = nil
        progress = 0
        isBusy = false
        let next = waitingTurns
        waitingTurns = []
        next.forEach(turn)
    }

    @discardableResult
    private func go(_ direction: PageTurnDirection) async -> Bool {
        switch direction {
        case .forward: await book.goForward()
        case .backward: await book.goBackward()
        }
    }
}
