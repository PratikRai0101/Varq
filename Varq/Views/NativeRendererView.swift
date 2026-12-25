import SwiftUI

#if os(macOS)
import AppKit

struct NativeRendererView: NSViewRepresentable {
    let rendererView: NSView

    func makeNSView(context: Context) -> NSView {
        rendererView
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        // The renderer owns its native view and updates it through BookRenderer navigation.
    }
}
#else
import UIKit

/// The renderer's view with the ways to touch it: taps, swipes and the Pencil.
struct NativeRendererView: UIViewRepresentable {
    enum Touch {
        case tap(CGPoint, in: CGSize)
        case swipe(PageTurnDirection)
        /// The page follows this finger until it lets go.
        case drag(PageDrag, DragPhase)
        case pencil(PencilStroke)
    }

    enum DragPhase {
        /// How far down the page the finger took hold, from 0 to 1.
        case began(grip: CGFloat)
        case moved, ended, cancelled
    }

    let rendererView: UIView
    /// Selected text, whose handles must stay free to drag.
    let selection: CGRect?
    let ink: ReaderInk
    let isDarkPage: Bool
    let touched: @MainActor (Touch) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(touched: touched, ink: ink) }

    func makeUIView(context: Context) -> InkedPageView {
        let view = InkedPageView(page: rendererView, ink: ink)
        context.coordinator.selection = selection
        context.coordinator.listen(to: view)
        return view
    }

    func updateUIView(_ view: InkedPageView, context: Context) {
        context.coordinator.touched = touched
        context.coordinator.selection = selection
        context.coordinator.followWriting()
        view.update(isDarkPage: isDarkPage)
    }

    static func dismantleUIView(_ view: InkedPageView, coordinator: Coordinator) {
        coordinator.stopListening(to: view)
        view.stop()
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var touched: @MainActor (Touch) -> Void
        var selection: CGRect?
        private var pencil: UIPanGestureRecognizer?
        private var swipe: UIPanGestureRecognizer?
        private var room: PageSwipe.Room?
        /// Read before the drag begins, because its distance starts again from nothing then.
        private var setOut = PageTurnDirection.forward
        private var dragDirection: PageTurnDirection?
        private var hasTurned = false
        private var recognizers: [UIGestureRecognizer] = []
        private var pencilStart = CGPoint.zero
        private var touchBegan: TimeInterval = 0

        private let ink: ReaderInk

        init(touched: @escaping @MainActor (Touch) -> Void, ink: ReaderInk) {
            self.touched = touched
            self.ink = ink
        }

        /// While writing, the Pencil belongs to the canvas. Fingers still turn pages: one, or two while they write.
        func followWriting() {
            let touches = ink.isWriting && !ink.hasUsedPencil ? 2 : 1
            swipe?.maximumNumberOfTouches = touches
            swipe?.minimumNumberOfTouches = touches
            pencil?.isEnabled = !ink.isWriting
        }

        func listen(to view: UIView) {
            let finger = [NSNumber(value: UITouch.TouchType.direct.rawValue), NSNumber(value: UITouch.TouchType.indirectPointer.rawValue)]
            let tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
            tap.allowedTouchTypes = finger + [NSNumber(value: UITouch.TouchType.pencil.rawValue)]
            // The system's swipe recognizer only answers quick flicks, so slower ones went missing.
            let swipe = UIPanGestureRecognizer(target: self, action: #selector(swiped))
            swipe.allowedTouchTypes = finger
            swipe.allowedScrollTypesMask = .continuous
            swipe.maximumNumberOfTouches = 1
            self.swipe = swipe
            let pencil = UIPanGestureRecognizer(target: self, action: #selector(drawn))
            pencil.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.pencil.rawValue)]
            self.pencil = pencil
            recognizers = [tap, pencil, swipe]
            for recognizer in recognizers {
                recognizer.delegate = self
                view.addGestureRecognizer(recognizer)
            }
            tap.cancelsTouchesInView = false
        }

        func stopListening(to view: UIView) {
            recognizers.forEach(view.removeGestureRecognizer)
            recognizers = []
        }

        @objc private func tapped(_ recognizer: UITapGestureRecognizer) {
            guard !ink.isWriting else { return }
            // Lifting the finger after holding a word counts as a tap too, and would put the selection away again.
            guard let view = recognizer.view, ProcessInfo.processInfo.systemUptime - touchBegan < VarqMotion.longestTap else { return }
            touched(.tap(recognizer.location(ofTouch: 0, in: view), in: view.bounds.size))
        }

        @objc private func swiped(_ recognizer: UIPanGestureRecognizer) {
            guard let view = recognizer.view else { return }
            if recognizer.state == .began {
                hasTurned = false
                room = Self.room(in: view)
                dragDirection = room == nil ? setOut : nil
            }
            if let dragDirection { return dragged(recognizer, dragDirection, in: view) }
            guard !hasTurned, [.began, .changed, .ended].contains(recognizer.state) else { return }
            let speed = recognizer.state == .ended ? recognizer.velocity(in: view).x : 0
            guard let direction = PageSwipe(translation: recognizer.translation(in: view), speed: speed, room: room ?? .init()).turn else { return }
            hasTurned = true
            touched(.swipe(direction))
        }

        private func dragged(_ recognizer: UIPanGestureRecognizer, _ direction: PageTurnDirection, in view: UIView) {
            let phase: DragPhase
            switch recognizer.state {
            case .began: phase = .began(grip: recognizer.location(in: view).y / max(view.bounds.height, 1))
            case .changed: phase = .moved
            case .ended: phase = .ended
            default: phase = .cancelled
            }
            let speed = recognizer.state == .ended ? recognizer.velocity(in: view).x : 0
            touched(.drag(PageDrag(direction: direction, translation: recognizer.translation(in: view).x, speed: speed), phase))
        }

        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard recognizer === swipe, let swipe, let view = swipe.view else { return true }
            let moved = swipe.translation(in: view)
            // A trackpad scrolls without touching.
            let held = swipe.numberOfTouches == 0 ? 0 : ProcessInfo.processInfo.systemUptime - touchBegan
            let heading = PageSwipe.heading(translation: moved, velocity: swipe.velocity(in: view))
            guard PageSwipe.canBegin(heading: heading, heldFor: held) else { return false }
            setOut = PageDrag.direction(of: heading.x)
            let point = swipe.location(in: view)
            let start = CGPoint(x: point.x - moved.x, y: point.y - moved.y)
            let reach = -VarqLayout.selectionHandleReach
            return selection?.insetBy(dx: reach, dy: reach).contains(start) != true
        }

        @objc private func drawn(_ recognizer: UIPanGestureRecognizer) {
            guard let view = recognizer.view else { return }
            let point = recognizer.location(in: view)
            switch recognizer.state {
            case .began:
                let moved = recognizer.translation(in: view)
                pencilStart = CGPoint(x: point.x - moved.x, y: point.y - moved.y)
                touched(.pencil(PencilStroke(start: pencilStart, end: point, isFinished: false)))
            case .changed: touched(.pencil(PencilStroke(start: pencilStart, end: point, isFinished: false)))
            // A line the system interrupts still counts, or it would hang there half drawn.
            case .ended, .cancelled: touched(.pencil(PencilStroke(start: pencilStart, end: point, isFinished: true)))
            default: break
            }
        }

        /// Nil when the page fits, and has nothing to scroll sideways.
        private static func room(in view: UIView) -> PageSwipe.Room? {
            guard let scrollView = PageScroll.view(in: view), scrollView.contentSize.width > scrollView.bounds.width + 1 else { return nil }
            let offset = scrollView.contentOffset.x
            return PageSwipe.Room(
                left: offset > 1 - scrollView.adjustedContentInset.left,
                right: offset + scrollView.bounds.width < scrollView.contentSize.width + scrollView.adjustedContentInset.right - 1
            )
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            touchBegan = touch.timestamp
            if touch.type == .pencil { ink.pencilWasUsed() }
            return true
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            recognizer !== pencil && other !== pencil
        }

        /// The page's own scrolling and selecting wait until the Pencil has turned out not to be drawing.
        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            recognizer === pencil && !recognizers.contains(other)
        }
    }
}
#endif
