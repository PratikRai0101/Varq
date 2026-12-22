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
        case pencil(from: CGPoint, to: CGPoint, isFinished: Bool)
    }

    let rendererView: UIView
    let touched: @MainActor (Touch) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(touched: touched) }

    func makeUIView(context: Context) -> UIView {
        context.coordinator.listen(to: rendererView)
        return rendererView
    }

    func updateUIView(_ view: UIView, context: Context) { context.coordinator.touched = touched }

    static func dismantleUIView(_ view: UIView, coordinator: Coordinator) { coordinator.stopListening(to: view) }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var touched: @MainActor (Touch) -> Void
        private var recognizers: [UIGestureRecognizer] = []
        private var pencilStart = CGPoint.zero
        private var touchBegan: TimeInterval = 0

        init(touched: @escaping @MainActor (Touch) -> Void) { self.touched = touched }

        func listen(to view: UIView) {
            let finger = [NSNumber(value: UITouch.TouchType.direct.rawValue), NSNumber(value: UITouch.TouchType.indirectPointer.rawValue)]
            let tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
            tap.allowedTouchTypes = finger + [NSNumber(value: UITouch.TouchType.pencil.rawValue)]
            let swipes = [UISwipeGestureRecognizer.Direction.left, .right].map { direction in
                let swipe = UISwipeGestureRecognizer(target: self, action: #selector(swiped))
                swipe.direction = direction
                swipe.allowedTouchTypes = finger
                return swipe
            }
            let pencil = UIPanGestureRecognizer(target: self, action: #selector(drawn))
            pencil.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.pencil.rawValue)]
            recognizers = [tap, pencil] + swipes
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
            // Lifting the finger after holding a word counts as a tap too, and would put the selection away again.
            guard let view = recognizer.view, ProcessInfo.processInfo.systemUptime - touchBegan < VarqMotion.longestTap else { return }
            touched(.tap(recognizer.location(ofTouch: 0, in: view).inVisibleArea(of: view), in: view.bounds.size))
        }

        @objc private func swiped(_ recognizer: UISwipeGestureRecognizer) {
            guard let view = recognizer.view, !Self.scrollsSideways(view) else { return }
            touched(.swipe(recognizer.direction == .left ? .forward : .backward))
        }

        @objc private func drawn(_ recognizer: UIPanGestureRecognizer) {
            guard let view = recognizer.view else { return }
            let point = recognizer.location(in: view).inVisibleArea(of: view)
            switch recognizer.state {
            case .began:
                let moved = recognizer.translation(in: view)
                pencilStart = CGPoint(x: point.x - moved.x, y: point.y - moved.y)
                touched(.pencil(from: pencilStart, to: point, isFinished: false))
            case .changed: touched(.pencil(from: pencilStart, to: point, isFinished: false))
            case .ended: touched(.pencil(from: pencilStart, to: point, isFinished: true))
            default: break
            }
        }

        /// A page zoomed wider than the screen has to be dragged around, so a swipe on it can't also turn it.
        private static func scrollsSideways(_ view: UIView) -> Bool {
            guard let scrollView = view as? UIScrollView else { return false }
            return scrollView.contentSize.width > scrollView.bounds.width + 1
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            touchBegan = touch.timestamp
            return true
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}

private extension CGPoint {
    /// A scroll view's own coordinates move with its content.
    func inVisibleArea(of view: UIView) -> CGPoint { CGPoint(x: x - view.bounds.minX, y: y - view.bounds.minY) }
}
#endif
