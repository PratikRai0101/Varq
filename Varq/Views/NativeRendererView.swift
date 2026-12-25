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
        case pencil(PencilStroke)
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
        private var room = PageSwipe.Room()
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
            }
            guard !hasTurned, [.began, .changed, .ended].contains(recognizer.state) else { return }
            let speed = recognizer.state == .ended ? recognizer.velocity(in: view).x : 0
            guard let direction = PageSwipe(translation: recognizer.translation(in: view), speed: speed, room: room).turn else { return }
            hasTurned = true
            touched(.swipe(direction))
        }

        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard recognizer === swipe, let swipe, let view = swipe.view else { return true }
            let moved = swipe.translation(in: view)
            // A trackpad scrolls without touching.
            let held = swipe.numberOfTouches == 0 ? 0 : ProcessInfo.processInfo.systemUptime - touchBegan
            guard PageSwipe.canBegin(translation: moved, heldFor: held) else { return false }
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

        private static func room(in view: UIView) -> PageSwipe.Room {
            guard let scrollView = PageScroll.view(in: view), scrollView.contentSize.width > scrollView.bounds.width + 1 else { return .init() }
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
