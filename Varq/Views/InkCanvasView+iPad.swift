#if os(iOS)
import PencilKit
import UIKit

/// The canvas over the page. It keeps its own undo history, so undoing never reaches past the writing.
final class InkCanvasView: PKCanvasView {
    private let history = UndoManager()
    override var undoManager: UndoManager? { history }
}

/// The page with the writing on top of it. Both stay in step while the page is zoomed and moved.
final class InkedPageView: UIView, PKCanvasViewDelegate {
    private let page: UIView
    private let ink: ReaderInk
    private let canvas = InkCanvasView()
    private let toolPicker = PKToolPicker()
    private var shownSheet: Int?
    private var isWriting = false
    private var scrolling: [NSKeyValueObservation] = []
    private weak var scrollView: UIScrollView?

    init(page: UIView, ink: ReaderInk) {
        self.page = page
        self.ink = ink
        super.init(frame: .zero)
        canvas.delegate = self
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.isScrollEnabled = false
        canvas.contentInsetAdjustmentBehavior = .never
        canvas.isUserInteractionEnabled = false
        canvas.isHidden = true
        ink.history = canvas.undoManager
        toolPicker.stateAutosaveName = "varq.reader"
        toolPicker.showsDrawingPolicyControls = false
        toolPicker.addObserver(canvas)
        addSubview(page)
        addSubview(canvas)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Varq makes this view in code.") }

    func update(isDarkPage: Bool) {
        // PencilKit swaps black and white ink with this, so writing stays readable on every page tone.
        let style: UIUserInterfaceStyle = isDarkPage ? .dark : .light
        canvas.overrideUserInterfaceStyle = style
        toolPicker.colorUserInterfaceStyle = style
        canvas.drawingPolicy = ink.hasUsedPencil ? .pencilOnly : .anyInput
        if shownSheet != ink.sheet?.number {
            shownSheet = ink.sheet?.number
            canvas.drawing = ink.sheet?.drawing ?? PKDrawing()
            canvas.undoManager?.removeAllActions()
            follow(PageScroll.view(in: page))
        }
        canvas.isHidden = ink.sheet == nil
        canvas.isUserInteractionEnabled = ink.isWriting && ink.sheet != nil
        place()
        if isWriting != ink.isWriting { setWriting(ink.isWriting) }
        else if isWriting { shareScrolling() }
    }

    func stop() {
        setWriting(false)
        scrolling = []
        ink.history = nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        page.frame = bounds
        canvas.frame = bounds
        place()
    }

    private func setWriting(_ isWriting: Bool) {
        self.isWriting = isWriting
        toolPicker.setVisible(isWriting, forFirstResponder: canvas)
        if isWriting {
            shareScrolling()
            canvas.becomeFirstResponder()
        } else {
            canvas.resignFirstResponder()
            returnScrolling()
        }
    }

    // MARK: Staying in step

    private func place() {
        guard ink.sheet != nil, bounds.width > 0, let placement = PageInkService.Placement(frames: ink.frames) else { return }
        if abs(canvas.zoomScale - placement.scale) > 0.0001 {
            canvas.minimumZoomScale = min(placement.scale, canvas.minimumZoomScale)
            canvas.maximumZoomScale = max(placement.scale, canvas.maximumZoomScale)
            canvas.zoomScale = placement.scale
            canvas.minimumZoomScale = placement.scale
            canvas.maximumZoomScale = placement.scale
        }
        let size = CGSize(width: placement.canvas.width * placement.scale, height: placement.canvas.height * placement.scale)
        if canvas.contentSize != size { canvas.contentSize = size }
        let offset = CGPoint(x: placement.origin.x * placement.scale, y: placement.origin.y * placement.scale)
        if canvas.contentOffset != offset { canvas.contentOffset = offset }
    }

    private func follow(_ scrollView: UIScrollView?) {
        guard scrollView !== self.scrollView || scrolling.isEmpty else { return }
        self.scrollView = scrollView
        guard let scrollView else { return scrolling = [] }
        scrolling = [
            scrollView.observe(\.contentOffset) { [weak self] _, _ in MainActor.assumeIsolated { self?.place() } },
            scrollView.observe(\.contentSize) { [weak self] _, _ in MainActor.assumeIsolated { self?.place() } },
        ]
    }

    /// The canvas covers the page while writing, so the page borrows this view to hear fingers move and pinch it.
    private func shareScrolling() {
        guard let scrollView else { return }
        scrollView.panGestureRecognizer.minimumNumberOfTouches = ink.hasUsedPencil ? 1 : 2
        scrollView.panGestureRecognizer.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.direct.rawValue)]
        for recognizer in [scrollView.panGestureRecognizer, scrollView.pinchGestureRecognizer].compactMap({ $0 }) where recognizer.view !== self {
            addGestureRecognizer(recognizer)
        }
    }

    private func returnScrolling() {
        guard let scrollView else { return }
        scrollView.panGestureRecognizer.minimumNumberOfTouches = 1
        for recognizer in [scrollView.panGestureRecognizer, scrollView.pinchGestureRecognizer].compactMap({ $0 }) where recognizer.view === self {
            scrollView.addGestureRecognizer(recognizer)
        }
    }

    // MARK: PKCanvasViewDelegate

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        guard let shownSheet, isWriting else { return }
        ink.save(canvasView.drawing, onSheet: shownSheet)
    }
}

/// The view that moves the page around once it's zoomed in. EPUB pages never move.
@MainActor
enum PageScroll {
    static func view(in view: UIView) -> UIScrollView? {
        if view is PKCanvasView { return nil }
        if let scrollView = view as? UIScrollView, scrollView.isScrollEnabled { return scrollView }
        return view.subviews.lazy.compactMap(Self.view(in:)).first
    }
}
#endif
