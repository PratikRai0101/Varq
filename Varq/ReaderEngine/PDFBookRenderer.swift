import CoreText
import PDFKit
import SwiftUI

struct PDFTextSelection {
    let text: String
    let bounds: CGRect
    let lineBounds: [CGRect]
}

@MainActor
protocol PDFNavigationView: AnyObject {
    var renderedView: PlatformView { get }
    var document: PDFDocument? { get set }

    func selectedTextSelection(on page: PDFPage) -> PDFTextSelection?
    func go(to page: PDFPage)
    func setPalette(_ palette: ReaderPalette)
}

extension PDFView: PDFNavigationView {
    var renderedView: PlatformView { self }

    func selectedTextSelection(on page: PDFPage) -> PDFTextSelection? {
        currentSelection.flatMap { PDFTextSelection($0, on: page) }
    }

    func setPalette(_ palette: ReaderPalette) {
        backgroundColor = PlatformColor(palette.surround.color)
    }
}

extension PDFSelection {
    /// The words this touches, from the first letter to the last. Nil when it touches none.
    func wholeWords(on page: PDFPage) -> PDFSelection? {
        let count = numberOfTextRanges(on: page)
        guard let text = page.string as NSString?, count > 0 else { return nil }
        let last = range(at: count - 1, on: page)
        guard let words = PDFWords.range(touching: NSUnionRange(range(at: 0, on: page), last), in: text) else { return nil }
        return page.selection(for: words)
    }
}

enum PDFWords {
    static func range(touching range: NSRange, in text: NSString) -> NSRange? {
        let isLetter = { (index: Int) in
            guard index >= 0, index < text.length else { return false }
            return UnicodeScalar(text.character(at: index)).map { !CharacterSet.whitespacesAndNewlines.contains($0) } ?? true
        }
        var start = range.location, end = min(NSMaxRange(range), text.length)
        while start < end, !isLetter(start) { start += 1 }
        while end > start, !isLetter(end - 1) { end -= 1 }
        guard start < end else { return nil }
        while isLetter(start - 1) { start -= 1 }
        while isLetter(end) { end += 1 }
        return NSRange(location: start, length: end - start)
    }
}

extension PDFTextSelection {
    /// Nil unless the selection has text, all of it on this page.
    init?(_ selection: PDFSelection, on page: PDFPage) {
        guard selection.pages.count == 1,
              selection.pages.first === page,
              let text = selection.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else {
            return nil
        }

        let bounds = selection.bounds(for: page)
        guard !bounds.isNull, !bounds.isEmpty else {
            return nil
        }
        let lineBounds = selection.selectionsByLine().compactMap { lineSelection -> CGRect? in
            let lineBounds = lineSelection.bounds(for: page)
            return lineBounds.isNull || lineBounds.isEmpty ? nil : lineBounds
        }
        self.init(text: text, bounds: bounds, lineBounds: lineBounds.isEmpty ? [bounds] : lineBounds)
    }
}

@MainActor
final class PDFBookRenderer: BookRenderer, TextSelectionProviding, ReaderAnnotationInteractionProviding, VisiblePageProviding, TableOfContentsProviding, PageThumbnailProviding, PageZoomProviding {
    private let navigationView: any PDFNavigationView
    private var annotationActionHandler: ((ReaderAnnotationAction) -> Void)?
    private var noteActivationHandler: ((UUID) -> Void)?
    private(set) var currentLocator: BookLocator?
    private struct ShownHighlight {
        let page: PDFPage
        let annotation: PDFAnnotation
        let colorTag: String
    }
    private var shownHighlights: [UUID: ShownHighlight] = [:]
    private var isEink = false
    /// Nil once the reader picks a size of their own.
    private var pageFit: PDFPageFit? = .fitPage
    private var isFittingPage = false

    var view: PlatformView { navigationView.renderedView }
    let supportedFormat: BookFormat = .pdf
    var readingProgressFraction: Double {
        guard let document = navigationView.document,
              let currentLocator,
              document.pageCount > 1 else {
            return 0
        }
        return min(max(Double(currentLocator.spineIndex) / Double(document.pageCount - 1), 0), 1)
    }

    var pagePosition: ReaderPagePosition? {
        guard let document = navigationView.document, let currentLocator else { return nil }
        return ReaderPagePosition(firstPage: currentLocator.spineIndex + 1, pageCount: document.pageCount)
    }

    init() {
        let pdfView = ReaderPDFView()
        pdfView.displayMode = .singlePage
        // The iPad's PDF view centers the page first and then adds these margins, which pushes it off center.
        let margin = VarqReaderLayout.pageBreakMargin
        pdfView.pageBreakMargins = PlatformEdgeInsets(top: margin, left: margin, bottom: margin, right: margin)
        pdfView.minScaleFactor = PageZoom.range.lowerBound
        pdfView.maxScaleFactor = PageZoom.range.upperBound
        pdfView.displayDirection = .horizontal
        navigationView = pdfView
        configureContextMenu()
    }

    init(navigationView: any PDFNavigationView) {
        self.navigationView = navigationView
        configureContextMenu()
    }

    func open(bookURL: URL, at locator: BookLocator? = nil) async throws {
        guard let document = PDFDocument(url: bookURL), document.pageCount > 0 else {
            throw BookRendererError.cannotOpenDocument
        }

        navigationView.document = document
        let initialLocator = try locator ?? BookLocator(
            format: .pdf,
            spineIndex: 0,
            progression: 0
        )
        try await go(to: initialLocator)
    }

    func pageNumber(for locator: BookLocator) -> Int? { locator.spineIndex + 1 }

    func tableOfContents() async throws -> [ReaderTableOfContentsEntry] {
        guard let document = navigationView.document, let root = document.outlineRoot else { return [] }
        var entries: [ReaderTableOfContentsEntry] = []
        func append(_ parent: PDFOutline, depth: Int) throws {
            for index in 0..<parent.numberOfChildren {
                guard let child = parent.child(at: index) else { continue }
                let title = child.label?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if let page = child.destination?.page, !title.isEmpty {
                    let pageIndex = document.index(for: page)
                    if pageIndex != NSNotFound {
                        entries.append(ReaderTableOfContentsEntry(
                            id: entries.count,
                            title: title,
                            locator: try BookLocator(format: .pdf, spineIndex: pageIndex, progression: 0),
                            depth: depth,
                            page: pageIndex + 1
                        ))
                    }
                }
                try append(child, depth: depth + 1)
            }
        }
        try append(root, depth: 0)
        return entries
    }

    func setAnnotationActionHandler(_ handler: @escaping (ReaderAnnotationAction) -> Void) {
        annotationActionHandler = handler
    }

    func setNoteActivationHandler(_ handler: @escaping (UUID) -> Void) {
        noteActivationHandler = handler
    }

    private func configureContextMenu() {
        guard let pdfView = navigationView.renderedView as? ReaderPDFView else { return }
        #if os(macOS)
        pdfView.varqContextMenuItemsProvider = { [weak self] in
            self?.annotationContextMenuItems() ?? []
        }
        #endif
        pdfView.noteMarkerHandler = { [weak self] noteID in
            self?.noteActivationHandler?(noteID)
        }
    }

    #if os(iOS)
    func hasTapTarget(at point: CGPoint) async -> Bool {
        guard let note = (navigationView.renderedView as? ReaderPDFView)?.note(at: point) else { return false }
        noteActivationHandler?(note)
        return true
    }

    func highlight(at point: CGPoint) async -> PickedHighlight? {
        guard let pdfView = navigationView.renderedView as? PDFView, let page = pdfView.page(for: point, nearest: false) else { return nil }
        let place = pdfView.convert(point, to: page)
        for annotation in page.annotations.reversed() where annotation.bounds.contains(place) {
            guard let name = annotation.userName, name.hasPrefix("varq-highlight:"),
                  let id = UUID(uuidString: String(name.dropFirst("varq-highlight:".count))) else { continue }
            return PickedHighlight(id: id, bounds: pdfView.convert(annotation.bounds, from: page))
        }
        return nil
    }

    func drawStroke(from start: CGPoint, to end: CGPoint, in color: HighlightColorTag) async {
        guard let pdfView = navigationView.renderedView as? PDFView, let currentLocator,
              let page = pdfView.document?.page(at: currentLocator.spineIndex) else { return }
        let first = pdfView.convert(start, to: page), last = pdfView.convert(end, to: page)
        guard let selection = page.selection(from: first, to: last)?.wholeWords(on: page) else {
            pdfView.highlightedSelections = nil
            return
        }
        // Setting the same words again can leave them unmarked for a frame.
        if let shown = pdfView.highlightedSelections?.first, shown.string == selection.string, shown.bounds(for: page) == selection.bounds(for: page) { return }
        selection.color = annotationColor(for: color.rawValue)
        pdfView.highlightedSelections = [selection]
    }

    func drawnPassage() async -> ReaderSelection? {
        guard let pdfView = navigationView.renderedView as? PDFView, let currentLocator,
              let page = pdfView.document?.page(at: currentLocator.spineIndex),
              let drawn = pdfView.highlightedSelections?.first.flatMap({ PDFTextSelection($0, on: page) }),
              let anchor = try? anchor(for: drawn, on: page, at: currentLocator) else { return nil }
        return ReaderSelection(anchor: anchor, bounds: pdfView.convert(drawn.bounds, from: page))
    }

    func removeStroke() async {
        (navigationView.renderedView as? PDFView)?.highlightedSelections = nil
    }
    #endif

    #if os(macOS)
    private func annotationContextMenuItems() -> [NSMenuItem] {
        ReaderAnnotationContextMenu.items(
            target: self,
            highlightAction: #selector(createHighlightFromContextMenu(_:)),
            removeHighlightAction: #selector(removeHighlightFromContextMenu(_:)),
            noteAction: #selector(createNoteFromContextMenu(_:)),
            removeNoteAction: #selector(removeNoteFromContextMenu(_:)),
            pageNoteAction: #selector(createPageNoteFromContextMenu(_:)),
            removePageNoteAction: #selector(removePageNoteFromContextMenu(_:))
        )
    }

    @objc private func createHighlightFromContextMenu(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String,
              let color = HighlightColorTag(rawValue: rawValue) else {
            return
        }
        Task { @MainActor [weak self] in
            guard let self else {
                return
            }
            do {
                guard let anchor = try await self.selectedTextHighlightAnchor() else {
                    return
                }
                self.annotationActionHandler?(.createHighlight(anchor: anchor, color: color))
            } catch {
                return
            }
        }
    }

    @objc private func removeHighlightFromContextMenu(_ sender: NSMenuItem) {
        Task { @MainActor [weak self] in
            guard let self else {
                return
            }
            do {
                guard let anchor = try await self.selectedTextHighlightAnchor() else {
                    return
                }
                self.annotationActionHandler?(.removeHighlight(anchor: anchor))
            } catch {
                return
            }
        }
    }

    @objc private func createNoteFromContextMenu(_ sender: NSMenuItem) {
        Task { @MainActor [weak self] in
            guard let self else {
                return
            }
            do {
                guard let anchor = try await self.selectedTextHighlightAnchor() else {
                    return
                }
                self.annotationActionHandler?(.createNote(anchor: anchor))
            } catch {
                return
            }
        }
    }

    @objc private func removeNoteFromContextMenu(_ sender: NSMenuItem) {
        Task { @MainActor [weak self] in
            guard let self else {
                return
            }
            do {
                guard let anchor = try await self.selectedTextHighlightAnchor() else {
                    return
                }
                self.annotationActionHandler?(.removeNote(anchor: anchor))
            } catch {
                return
            }
        }
    }

    @objc private func createPageNoteFromContextMenu(_ sender: NSMenuItem) {
        guard let currentLocator else {
            return
        }
        annotationActionHandler?(.createPageNote(locator: currentLocator))
    }

    @objc private func removePageNoteFromContextMenu(_ sender: NSMenuItem) {
        guard let currentLocator else {
            return
        }
        annotationActionHandler?(.removePageNote(locator: currentLocator))
    }
    #endif

    func selectedTextHighlightAnchor() async throws -> TextHighlightAnchor? {
        guard let currentLocator,
              let document = navigationView.document,
              let page = document.page(at: currentLocator.spineIndex),
              let selection = navigationView.selectedTextSelection(on: page) else {
            return nil
        }
        return try anchor(for: selection, on: page, at: currentLocator)
    }

    private func anchor(for selection: PDFTextSelection, on page: PDFPage, at currentLocator: BookLocator) throws -> TextHighlightAnchor {
        let pageBounds = page.bounds(for: .mediaBox)
        let selectionRects = try selection.lineBounds.map {
            try NormalizedPDFRect(rect: $0, within: pageBounds)
        }
        return try TextHighlightAnchor(
            pdfLocator: currentLocator,
            selectionRects: selectionRects,
            quote: TextQuoteSelector(exact: selection.text)
        )
    }

    func setSelectionHandler(_ handler: @escaping (ReaderSelection?) -> Void) {
        guard let pdfView = navigationView.renderedView as? ReaderPDFView else { return }
        pdfView.selectionWillChange = { handler(nil) }
        pdfView.selectionDidChange = { [weak self] in
            Task { @MainActor in handler(try? await self?.currentSelection()) }
        }
    }

    func clearSelection() async {
        (navigationView.renderedView as? PDFView)?.clearSelection()
    }

    func currentSelection() async throws -> ReaderSelection? {
        guard let anchor = try await selectedTextHighlightAnchor(),
              let pdfView = navigationView.renderedView as? PDFView,
              let page = pdfView.document?.page(at: anchor.locator.spineIndex),
              let selection = pdfView.selectedTextSelection(on: page) else { return nil }
        var bounds = pdfView.convert(selection.bounds, from: page)
        #if os(macOS)
        if !pdfView.isFlipped { bounds.origin.y = pdfView.bounds.height - bounds.maxY }
        #endif
        return ReaderSelection(anchor: anchor, bounds: bounds)
    }

    func updateReadingAppearance(_ appearance: ReadingAppearance) async throws {
        // PDFKit renders embedded PDF typography, so only the native view's surrounding page tone changes.
        navigationView.setPalette(appearance.palette)
        if isEink != appearance.isEink {
            isEink = appearance.isEink
            // Forgetting how they look makes them be drawn again.
            for (id, shown) in shownHighlights {
                shown.page.removeAnnotation(shown.annotation)
                shownHighlights[id] = nil
            }
        }
        // A size picked by hand survives a change of tone.
        if pageFit != nil { setPageFit(appearance.pdfPageFit) }
    }

    func setPageFit(_ pageFit: PDFPageFit) {
        self.pageFit = pageFit
        applyPageFit()
    }

    func updateViewport() async throws { applyPageFit() }

    var zoom: Double { (navigationView.renderedView as? PDFView).map { Double($0.scaleFactor) } ?? 1 }

    func setZoomHandler(_ handler: @escaping (Double) -> Void) {
        #if os(iOS)
        guard let pdfView = navigationView.renderedView as? ReaderPDFView else { return }
        pdfView.scaleDidChange = { [weak self] in
            guard let self, !isFittingPage else { return }
            pageFit = nil
            handler(zoom)
        }
        #endif
    }

    func setZoom(_ zoom: Double) {
        pageFit = nil
        (navigationView.renderedView as? PDFView)?.scaleFactor = CGFloat(zoom)
    }

    private func applyPageFit() {
        guard let pageFit, let pdfView = navigationView.renderedView as? PDFView, let currentLocator,
              let page = pdfView.document?.page(at: currentLocator.spineIndex) else { return }
        var size = page.bounds(for: pdfView.displayBox).size
        if page.rotation % 180 != 0 { size = CGSize(width: size.height, height: size.width) }
        guard let scale = PageZoom.fitting(pageFit, page: size, in: pdfView.bounds.size, margin: VarqReaderLayout.pageMargin),
              abs(CGFloat(scale) - pdfView.scaleFactor) > 0.001 else { return }
        isFittingPage = true
        pdfView.scaleFactor = CGFloat(scale)
        isFittingPage = false
    }

    func thumbnail(ofPage index: Int, fitting size: CGSize) async -> PlatformImage? {
        navigationView.document?.page(at: index)?.thumbnail(of: size, for: .cropBox)
    }

    func visiblePageImage() throws -> CGImage? {
        guard let currentLocator,
              let page = navigationView.document?.page(at: currentLocator.spineIndex) else {
            return nil
        }
        let image = page.thumbnail(of: CGSize(width: 2_048, height: 2_048), for: .mediaBox)
        return image.pixels
    }

    func close() async {
        navigationView.document = nil
        currentLocator = nil
        shownHighlights = [:]
    }

    func renderHighlights(_ highlights: [Highlight]) async {
        guard let document = navigationView.document else { return }

        // Taking a highlight off and putting it back leaves the page without it for a second or more, so only
        // the ones that changed are touched.
        let wanted = Dictionary(highlights.map { ($0.id, $0.colorTag) }, uniquingKeysWith: { first, _ in first })
        for (id, shown) in shownHighlights where shown.page.document !== document || wanted[id] != shown.colorTag {
            shown.page.removeAnnotation(shown.annotation)
            shownHighlights[id] = nil
        }

        for highlight in highlights where shownHighlights[highlight.id] == nil {
            guard let anchor = try? JSONDecoder().decode(TextHighlightAnchor.self, from: highlight.locatorData),
                  let page = document.page(at: anchor.locator.spineIndex) else {
                continue
            }

            switch anchor.precision {
            case .pdfSelectionGeometry:
                guard let normalizedRects = anchor.pdfSelectionRects else {
                    continue
                }
                let pageBounds = page.bounds(for: .mediaBox)
                addHighlightAnnotation(
                    for: normalizedRects.map { $0.rect(within: pageBounds) },
                    to: page,
                    colorTag: highlight.colorTag,
                    id: highlight.id
                )
            case .coarsePagePosition:
                guard let approximatePosition = anchor.approximatePosition else {
                    continue
                }
                addLegacyCoarseHighlight(
                    at: approximatePosition,
                    to: page,
                    colorTag: highlight.colorTag,
                    id: highlight.id
                )
            case .exactTextRange:
                continue
            }
        }
        #if os(iOS)
        replaceStroke()
        #endif
    }

    #if os(iOS)
    /// PDFKit takes a moment to show a new highlight, and the page would blink if the ink left before it.
    private func replaceStroke() {
        guard let pdfView = navigationView.renderedView as? PDFView, let stroke = pdfView.highlightedSelections?.first else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(VarqMotion.pdfInkHandoverMilliseconds))
            if pdfView.highlightedSelections?.first === stroke { pdfView.highlightedSelections = nil }
        }
    }
    #endif

    func renderNotes(_ notes: [ReadingNote]) async {
        guard let document = navigationView.document else {
            return
        }

        for pageIndex in 0..<document.pageCount {
            guard let page = document.page(at: pageIndex) else {
                continue
            }
            for annotation in page.annotations where annotation.userName?.hasPrefix("varq-note:") == true {
                page.removeAnnotation(annotation)
            }
        }

        let anchored = notes.compactMap { note -> (note: ReadingNote, anchor: ReadingNoteAnchor)? in
            guard let anchor = try? JSONDecoder().decode(ReadingNoteAnchor.self, from: note.anchorData) else { return nil }
            return (note, anchor)
        }
        for (pageIndex, pageNotes) in Dictionary(grouping: anchored, by: \.anchor.locator.spineIndex) {
            guard let page = document.page(at: pageIndex) else { continue }
            let markers = pageNotes.compactMap { item in
                noteMarkerBounds(for: item.anchor, on: page).map { (note: item.note, bounds: $0) }
            }
            // Numbered down the page, like footnotes.
            for (index, marker) in markers.sorted(by: { $0.bounds.maxY > $1.bounds.maxY }).enumerated() {
                let annotation = NoteMarkerAnnotation(number: index + 1, bounds: marker.bounds)
                annotation.contents = String(marker.note.body.prefix(240))
                annotation.userName = "varq-note:\(marker.note.id.uuidString)"
                page.addAnnotation(annotation)
            }
        }
    }

    private func noteMarkerBounds(for anchor: ReadingNoteAnchor, on page: PDFPage) -> CGRect? {
        let pageBounds = page.bounds(for: .mediaBox)
        guard pageBounds.width > 0, pageBounds.height > 0 else {
            return nil
        }
        let size = min(VarqSpacing.regular, min(pageBounds.width, pageBounds.height) * 0.05)
        guard size > 0 else {
            return nil
        }

        switch anchor.kind {
        case .textSelection:
            guard let textAnchor = anchor.textSelection else {
                return nil
            }
            let selectedRect: CGRect?
            switch textAnchor.precision {
            case .pdfSelectionGeometry:
                selectedRect = textAnchor.pdfSelectionRects?.first?.rect(within: pageBounds)
            case .coarsePagePosition:
                guard let position = textAnchor.approximatePosition else {
                    return nil
                }
                selectedRect = CGRect(
                    x: pageBounds.midX,
                    y: pageBounds.minY + pageBounds.height * position,
                    width: 0,
                    height: 0
                )
            case .exactTextRange:
                selectedRect = nil
            }
            guard let selectedRect else {
                return nil
            }
            // The marker sits in the margin, level with the line the note starts on.
            return CGRect(
                x: min(max(selectedRect.minX - size * 2, pageBounds.minX + size / 2), pageBounds.maxX - size),
                y: min(max(selectedRect.maxY - size, pageBounds.minY), pageBounds.maxY - size),
                width: size,
                height: size
            )
        case .pageLocation:
            return CGRect(
                x: pageBounds.maxX - size * 1.5,
                y: pageBounds.maxY - size * 1.5,
                width: size,
                height: size
            )
        }
    }

    private func addHighlightAnnotation(for rects: [CGRect], to page: PDFPage, colorTag: String, id: UUID) {
        let nonEmptyRects = rects.filter { !$0.isNull && !$0.isEmpty }
        guard let bounds = nonEmptyRects.reduce(nil as CGRect?, { partialResult, rect in
            partialResult?.union(rect) ?? rect
        }) else {
            return
        }

        let annotation = PDFAnnotation(bounds: bounds, forType: .highlight, withProperties: nil)
        annotation.quadrilateralPoints = nonEmptyRects.flatMap { rect in
            let localRect = rect.offsetBy(dx: -bounds.minX, dy: -bounds.minY)
            return [
                NSValue.value(of: CGPoint(x: localRect.minX, y: localRect.maxY)),
                NSValue.value(of: CGPoint(x: localRect.maxX, y: localRect.maxY)),
                NSValue.value(of: CGPoint(x: localRect.minX, y: localRect.minY)),
                NSValue.value(of: CGPoint(x: localRect.maxX, y: localRect.minY))
            ]
        }
        annotation.color = annotationColor(for: colorTag)
        annotation.contents = "varq-highlight"
        annotation.userName = "varq-highlight:\(id.uuidString)"
        page.addAnnotation(annotation)
        shownHighlights[id] = ShownHighlight(page: page, annotation: annotation, colorTag: colorTag)
    }

    private func addLegacyCoarseHighlight(
        at approximatePosition: Double,
        to page: PDFPage,
        colorTag: String,
        id: UUID
    ) {
        let pageBounds = page.bounds(for: .mediaBox)
        guard pageBounds.width > 0, pageBounds.height > 0 else {
            return
        }
        let horizontalInset = min(VarqSpacing.regular, pageBounds.width / 4)
        let highlightHeight = min(VarqSpacing.regular, pageBounds.height * 0.04)
        let midpoint = pageBounds.minY + pageBounds.height * approximatePosition
        let y = min(
            max(midpoint - highlightHeight / 2, pageBounds.minY),
            pageBounds.maxY - highlightHeight
        )
        addHighlightAnnotation(
            for: [
                CGRect(
                    x: pageBounds.minX + horizontalInset,
                    y: y,
                    width: pageBounds.width - horizontalInset * 2,
                    height: highlightHeight
                )
            ],
            to: page,
            colorTag: colorTag,
            id: id
        )
    }

    /// The page keeps its own white paper on every reading tone.
    private func annotationColor(for colorTag: String) -> PlatformColor {
        PlatformColor((HighlightColorTag(rawValue: colorTag) ?? .saffron).ink(on: isEink ? .eink : .light).fill.color)
    }

    func goForward() async throws -> Bool {
        guard let currentLocator,
              let document = navigationView.document,
              currentLocator.spineIndex + 1 < document.pageCount else {
            return false
        }

        try await go(to: BookLocator(
            format: .pdf,
            spineIndex: currentLocator.spineIndex + 1,
            progression: 0
        ))
        return true
    }

    func goBackward() async throws -> Bool {
        guard let currentLocator, currentLocator.spineIndex > 0 else {
            return false
        }

        try await go(to: BookLocator(
            format: .pdf,
            spineIndex: currentLocator.spineIndex - 1,
            progression: 0
        ))
        return true
    }

    func go(to locator: BookLocator) async throws {
        guard locator.format == supportedFormat else {
            throw BookRendererError.incompatibleLocatorFormat(locator.format)
        }
        guard locator.resourceHref == nil,
              let document = navigationView.document,
              let page = document.page(at: locator.spineIndex) else {
            throw BookRendererError.invalidLocator
        }

        navigationView.go(to: page)
        currentLocator = locator
        applyPageFit()
    }
}

#if os(iOS)
extension PDFBookRenderer: TapTargetProviding, TextStrokeDrawing, HighlightHitTesting { }
#endif

extension PDFBookRenderer: InkPageProviding {
    func placesOnScreen() async -> [PagePlace] { currentLocator.map { [PagePlace(spineIndex: $0.spineIndex)] } ?? [] }

    var inkFrames: [CGRect] {
        guard let pdfView = navigationView.renderedView as? PDFView, let currentLocator,
              let page = pdfView.document?.page(at: currentLocator.spineIndex) else { return [] }
        var frame = pdfView.convert(page.bounds(for: pdfView.displayBox), from: page)
        #if os(macOS)
        if !pdfView.isFlipped { frame.origin.y = pdfView.bounds.height - frame.maxY }
        #endif
        return [frame]
    }
}

extension PDFBookRenderer: PagePicturing {
    /// PDFKit fills a page in piece by piece after turning to it, so a picture of the view would show gaps.
    func drawnPage() -> PlatformImage? {
        guard let pdfView = navigationView.renderedView as? PDFView, let currentLocator, let frame = inkFrames.first,
              let page = pdfView.document?.page(at: currentLocator.spineIndex) else { return nil }
        let size = pdfView.bounds.size, box = pdfView.displayBox, scale = pdfView.scaleFactor
        guard size.width > 0, size.height > 0 else { return nil }
        func draw(in context: CGContext) {
            context.setFillColor(CGColor(gray: 1, alpha: 1))
            context.fill(frame)
            // PDF pages are drawn from the bottom up.
            context.translateBy(x: frame.minX, y: frame.maxY)
            context.scaleBy(x: scale, y: -scale)
            page.draw(with: box, to: context)
        }
        #if os(macOS)
        return NSImage(size: size, flipped: true) { _ in
            NSGraphicsContext.current.map { draw(in: $0.cgContext) }
            return true
        }
        #else
        return UIGraphicsImageRenderer(size: size).image { draw(in: $0.cgContext) }
        #endif
    }
}

/// An ink circle with the note's number, drawn on the page itself.
final class NoteMarkerAnnotation: PDFAnnotation {
    private let number: Int

    init(number: Int, bounds: CGRect) {
        self.number = number
        super.init(bounds: bounds, forType: .text, withProperties: nil)
        iconType = .comment
    }

    required init?(coder: NSCoder) {
        number = 0
        super.init(coder: coder)
    }

    override func draw(with box: PDFDisplayBox, in context: CGContext) {
        let paper = ReaderPalette.palette(for: .light, nightStyle: .indigo)
        context.saveGState()
        defer { context.restoreGState() }
        page?.transform(context, for: box)
        context.setFillColor(PlatformColor(paper.ink.color).cgColor)
        context.fillEllipse(in: bounds)
        let label = CTLineCreateWithAttributedString(NSAttributedString(string: "\(number)", attributes: [
            .font: PlatformFont.systemFont(ofSize: bounds.height * 0.6, weight: .bold),
            .foregroundColor: PlatformColor(paper.page.color),
        ]))
        let glyphs = CTLineGetBoundsWithOptions(label, .useGlyphPathBounds)
        context.textMatrix = .identity
        context.textPosition = CGPoint(x: bounds.midX - glyphs.midX, y: bounds.midY - glyphs.midY)
        CTLineDraw(label, context)
    }
}
