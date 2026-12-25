#if os(iOS)
import PencilKit
import SwiftUI
import UIKit

/// One note page to write on. It fits the width of the screen and can be pinched larger.
struct NotePageCanvas: UIViewRepresentable {
    @Environment(\.varqPalette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    let notebook: ReaderNotebook
    let page: NotePage
    let isPencilOnly: Bool

    func makeUIView(context: Context) -> NotePageView { NotePageView(notebook: notebook) }

    func updateUIView(_ view: NotePageView, context: Context) {
        view.update(
            page: page, paper: page.paper, isPencilOnly: isPencilOnly, isDark: colorScheme == .dark,
            paperColor: UIColor(palette.raised), markColor: UIColor(page.paper == .dotted ? palette.inkTertiary : palette.rule)
        )
    }

    static func dismantleUIView(_ view: NotePageView, coordinator: ()) { view.stop() }
}

final class NotePageView: UIView, PKCanvasViewDelegate {
    private let notebook: ReaderNotebook
    private let canvas = InkCanvasView()
    private let toolPicker = PKToolPicker()
    private let sheet = UIView()
    private let marks = CAShapeLayer()
    private var pageID: UUID?
    private var paper = NotePaper.plain
    private var fittedWidth: CGFloat = 0
    private var isLoading = false

    init(notebook: ReaderNotebook) {
        self.notebook = notebook
        super.init(frame: .zero)
        canvas.delegate = self
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.alwaysBounceVertical = true
        canvas.contentInsetAdjustmentBehavior = .never
        sheet.isUserInteractionEnabled = false
        sheet.layer.addSublayer(marks)
        canvas.insertSubview(sheet, at: 0)
        addSubview(canvas)
        notebook.history.manager = canvas.undoManager
        toolPicker.stateAutosaveName = "varq.reader"
        toolPicker.showsDrawingPolicyControls = false
        toolPicker.addObserver(canvas)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Varq makes this view in code.") }

    func update(page: NotePage, paper: NotePaper, isPencilOnly: Bool, isDark: Bool, paperColor: UIColor, markColor: UIColor) {
        // PencilKit swaps black and white ink with this, so writing stays readable on dark paper.
        let style: UIUserInterfaceStyle = isDark ? .dark : .light
        canvas.overrideUserInterfaceStyle = style
        toolPicker.colorUserInterfaceStyle = style
        canvas.drawingPolicy = isPencilOnly ? .pencilOnly : .anyInput
        sheet.backgroundColor = paperColor
        marks.fillColor = markColor.cgColor
        self.paper = paper
        if pageID != page.id {
            isLoading = true
            pageID = page.id
            canvas.drawing = notebook.drawing(on: page)
            notebook.history.clear()
            isLoading = false
            fittedWidth = 0
            setNeedsLayout()
        }
        layPaper()
    }

    func stop() {
        toolPicker.setVisible(false, forFirstResponder: canvas)
        canvas.resignFirstResponder()
        notebook.history.manager = nil
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else { return }
        toolPicker.setVisible(true, forFirstResponder: canvas)
        canvas.becomeFirstResponder()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        canvas.frame = bounds
        guard bounds.width > 0, bounds.width != fittedWidth else { return }
        fittedWidth = bounds.width
        let scale = bounds.width / NotePaper.pageSize.width
        canvas.minimumZoomScale = scale
        canvas.maximumZoomScale = scale * VarqReaderLayout.notePageMaximumZoom
        canvas.zoomScale = scale
        canvas.contentOffset = .zero
        layPaper()
    }

    private func layPaper() {
        let scale = canvas.zoomScale
        let size = CGSize(width: NotePaper.pageSize.width * scale, height: NotePaper.pageSize.height * scale)
        if canvas.contentSize != size { canvas.contentSize = size }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        sheet.frame = CGRect(origin: .zero, size: size)
        marks.path = paper.pattern(spacing: VarqReaderLayout.notePaperSpacing, mark: VarqReaderLayout.notePaperMark, scale: scale)
        CATransaction.commit()
        canvas.sendSubviewToBack(sheet)
        canvas.contentInset.bottom = VarqReaderLayout.notePageToolRoom
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) { layPaper() }

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        guard let pageID, !isLoading else { return }
        notebook.save(canvasView.drawing, on: pageID)
    }
}
#endif
