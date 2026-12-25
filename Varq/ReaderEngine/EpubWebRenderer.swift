import Foundation
import WebKit

@MainActor
final class EpubWebRenderer: NSObject, BookRenderer, TextSelectionProviding, ChapterTextProviding, VisibleTextProviding, TableOfContentsProviding, ReaderAnnotationInteractionProviding, WKNavigationDelegate {
    /// How far a page note may sit from the current page, as a share of the chapter, and still belong to it.
    private static let pageNoteTolerance = 0.03

    private let webView: WKWebView
    private let publicationService: EpubPublicationService
    private let sessionStorage: ReaderSessionStorageService
    private var publication: EpubPublication?
    private var appearance = ReadingAppearance()
    private var navigationContinuation: CheckedContinuation<Void, Error>?
    private var pendingNavigation: WKNavigation?
    private var loadingChapters = 0 {
        didSet { showsText(loadingChapters == 0) }
    }
    private var storedHighlights: [Highlight] = []
    private var storedNotes: [ReadingNote] = []
    private(set) var pagination = EpubPagination()
    private var annotationActionHandler: ((ReaderAnnotationAction) -> Void)?
    private var noteActivationHandler: ((UUID) -> Void)?

    private(set) var currentLocator: BookLocator?
    var view: PlatformView { webView }
    let supportedFormat: BookFormat = .epub
    var readingProgressFraction: Double {
        guard let publication, let currentLocator, !publication.spine.isEmpty else {
            return 0
        }
        return publication.textMap.fraction(
            spineIndex: currentLocator.spineIndex,
            progression: currentLocator.progression
        )
    }
    var pagePosition: ReaderPagePosition? {
        guard let publication, let currentLocator else { return nil }
        let map = publication.textMap, spineIndex = currentLocator.spineIndex
        return ReaderPagePosition(
            firstPage: map.page(spineIndex: spineIndex, characterOffset: textOnScreen.lowerBound),
            lastPage: map.page(spineIndex: spineIndex, characterOffset: textOnScreen.upperBound),
            pageCount: map.pageCount
        )
    }
    /// The first and last character on screen. Page numbers count characters, for highlights and contents too.
    private var textOnScreen = 0...0

    var pageInset: CGFloat { pagination.layout.margin }
    private(set) var missingImageCount = 0

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        // Its button would sit on top of Varq's own selection bar.
        configuration.writingToolsBehavior = .none
        webView = ReaderWebView(frame: .zero, configuration: configuration)
        publicationService = EpubPublicationService()
        sessionStorage = .shared
        super.init()
        webView.navigationDelegate = self
        #if os(macOS)
        configureContextMenu()
        #endif
    }

    init(
        webView: WKWebView,
        publicationService: EpubPublicationService,
        sessionRootDirectory: URL
    ) {
        self.webView = webView
        self.publicationService = publicationService
        self.sessionStorage = ReaderSessionStorageService(
            rootDirectory: sessionRootDirectory.appendingPathComponent("ReaderSessions", isDirectory: true)
        )
        super.init()
        webView.navigationDelegate = self
        #if os(macOS)
        configureContextMenu()
        #endif
    }

    func open(bookURL: URL, at locator: BookLocator? = nil) async throws {
        await close()
        try await EpubWebIsolationService.shared.prepare(webView)

        let extractionDirectory = try sessionStorage.makeDirectory()
        let publication: EpubPublication
        do {
            publication = try await publicationService.extract(at: bookURL, into: extractionDirectory)
        } catch {
            // Failed releases remain tracked by storage for retry/startup cleanup.
            try? sessionStorage.removeDirectory(extractionDirectory)
            throw error
        }
        self.publication = publication

        do {
            let initialLocator = try locator ?? BookLocator(
                format: .epub,
                spineIndex: 0,
                resourceHref: publication.spine[0].href,
                progression: 0
            )
            try await go(to: initialLocator)
        } catch {
            await close()
            throw error
        }
    }

    func updateReadingAppearance(_ appearance: ReadingAppearance) async throws {
        self.appearance = appearance
        try await reflowPagination()
    }

    func updateViewport() async throws {
        try await reflowPagination()
    }

    func setAnnotationActionHandler(_ handler: @escaping (ReaderAnnotationAction) -> Void) {
        annotationActionHandler = handler
    }

    func setNoteActivationHandler(_ handler: @escaping (UUID) -> Void) {
        noteActivationHandler = handler
    }

    func selectedTextHighlightAnchor() async throws -> TextHighlightAnchor? {
        try await currentSelection()?.anchor
    }

    func setSelectionHandler(_ handler: @escaping (ReaderSelection?) -> Void) {
        guard let webView = webView as? ReaderWebView else { return }
        webView.selectionWillChange = { handler(nil) }
        webView.selectionDidChange = { [weak self] in
            Task { @MainActor in
                // WebKit applies the click in its own process before the selection can be read.
                try? await Task.sleep(for: .milliseconds(VarqMotion.selectionSettleMilliseconds))
                handler(try? await self?.currentSelection())
            }
        }
    }

    func clearSelection() async {
        _ = try? await evaluate(script: "window.getSelection().removeAllRanges(); true;")
    }

    func currentSelection() async throws -> ReaderSelection? {
        guard let currentLocator else {
            return nil
        }
        return try await passage(readBy: """
        const selection = window.getSelection();
        if (!selection || selection.rangeCount === 0 || selection.isCollapsed) return null;
        return describe(selection.getRangeAt(0), selection.toString());
        """, at: currentLocator)
    }

    /// The script picks a range and returns what `describe` says about it.
    private func passage(readBy script: String, at currentLocator: BookLocator) async throws -> ReaderSelection? {
        let result = try await evaluate(script: """
        (() => {
            const describe = (range, exact) => {
                const rootRange = document.createRange();
                rootRange.selectNodeContents(document.body);
                rootRange.setEnd(range.startContainer, range.startOffset);
                let startOffset = rootRange.toString().length;
                rootRange.selectNodeContents(document.body);
                rootRange.setEnd(range.endContainer, range.endOffset);
                let endOffset = rootRange.toString().length;
                const content = document.body.textContent || '';
                // Dragging over a word often catches the space beside it.
                const picked = content.slice(startOffset, endOffset);
                if (!picked.trim()) return null;
                startOffset += picked.length - picked.trimStart().length;
                endOffset -= picked.length - picked.trimEnd().length;
                // Only the part in the first column counts: text that runs on starts again higher up.
                const lines = [];
                for (const line of range.getClientRects()) {
                    if (line.width < 1) continue;
                    if (lines.length && line.top < lines[lines.length - 1].top - 4) break;
                    lines.push(line);
                }
                const x = Math.min(...lines.map(line => line.left)), y = Math.min(...lines.map(line => line.top));
                // Holding the gap between two paragraphs can pick a word on another page, which nobody meant.
                const right = Math.max(...lines.map(line => line.right));
                if (lines.length && (right <= 0 || x >= window.innerWidth)) return null;
                return JSON.stringify({
                    x, y,
                    width: right - x,
                    height: Math.max(...lines.map(line => line.bottom)) - y,
                    startOffset,
                    endOffset,
                    exact: exact.trim(),
                    prefix: content.slice(Math.max(0, startOffset - 32), startOffset),
                    suffix: content.slice(endOffset, endOffset + 32)
                });
            };
            \(script)
        })();
        """)
        guard let json = result as? String,
              let data = json.data(using: .utf8) else {
            return nil
        }
        let selection = try JSONDecoder().decode(WebTextSelection.self, from: data)
        let anchor = try TextHighlightAnchor(
            locator: currentLocator,
            startOffset: selection.startOffset,
            endOffset: selection.endOffset,
            quote: TextQuoteSelector(exact: selection.exact, prefix: selection.prefix, suffix: selection.suffix)
        )
        // JSON has no infinity, so a selection without visible lines arrives without a position.
        let bounds = CGRect(x: selection.x ?? 0, y: selection.y ?? 0, width: selection.width ?? 0, height: selection.height ?? 0)
        return ReaderSelection(anchor: anchor, bounds: bounds)
    }

    func tableOfContents() async throws -> [ReaderTableOfContentsEntry] {
        guard let publication else {
            return []
        }
        return try publication.contents.enumerated().map { index, entry in
            ReaderTableOfContentsEntry(
                id: index,
                title: entry.title,
                locator: try BookLocator(
                    format: .epub,
                    spineIndex: entry.spineIndex,
                    resourceHref: publication.spine[entry.spineIndex].href,
                    progression: entry.progression
                ),
                depth: entry.depth,
                page: publication.textMap.page(spineIndex: entry.spineIndex, progression: entry.progression),
                fragment: entry.fragment
            )
        }
    }

    func go(to entry: ReaderTableOfContentsEntry) async throws {
        guard let fragment = entry.fragment else {
            try await go(to: entry.locator)
            return
        }
        try await loadSpineResource(at: entry.locator.spineIndex, progression: 0)
        guard let argument = String(data: try JSONEncoder().encode(fragment), encoding: .utf8) else { return }
        let position = try await evaluate(script: """
        (() => {
            const target = document.getElementById(\(argument));
            return target ? target.getBoundingClientRect().left - document.body.getBoundingClientRect().left : null;
        })();
        """)
        guard let position = position as? NSNumber else { return }
        try await showPage(pagination.pageIndex(containing: position.doubleValue))
        await renderNotes(storedNotes)
    }

    func pageNumber(for locator: BookLocator) -> Int? {
        publication?.textMap.page(spineIndex: locator.spineIndex, progression: locator.progression)
    }

    func pageNumber(for anchor: TextHighlightAnchor) -> Int? {
        guard let offset = anchor.startOffset else { return pageNumber(for: anchor.locator) }
        return publication?.textMap.page(spineIndex: anchor.locator.spineIndex, characterOffset: offset)
    }

    func currentChapterText() async throws -> String? {
        let result = try await evaluate(script: "document.body.innerText || ''")
        guard let text = result as? String else {
            return nil
        }
        return text
    }

    func visibleText() async throws -> String? {
        try await evaluate(script: """
        (() => {
            const range = document.createRange();
            const isVisible = () => [...range.getClientRects()].some(r => r.width > 0 && r.right > 0 && r.left < window.innerWidth);
            const isCut = () => [...range.getClientRects()].some(r => r.width > 0 && (r.right <= 0 || r.left >= window.innerWidth));
            const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
            let text = '', block = null;
            while (walker.nextNode()) {
                const node = walker.currentNode;
                range.selectNodeContents(node);
                if (!isVisible()) continue;
                const parent = node.parentElement.closest('p, li, h1, h2, h3, h4, h5, h6, blockquote, div, td');
                if (block && parent !== block) text += '\\n';
                block = parent;
                if (!isCut()) { text += node.data; continue; }
                for (const word of node.data.matchAll(/\\S+\\s*/g)) {
                    range.setStart(node, word.index);
                    range.setEnd(node, word.index + word[0].length);
                    if (isVisible()) text += word[0];
                }
            }
            return text;
        })();
        """) as? String
    }

    #if os(iOS)
    func hasTapTarget(at point: CGPoint) async -> Bool {
        let result = try? await evaluate(script: "document.elementFromPoint(\(point.x), \(point.y))?.closest('a[href^=\"varq-note:\"]') != null;")
        return (result as? NSNumber)?.boolValue ?? false
    }
    #endif

    func highlight(at point: CGPoint) async -> PickedHighlight? {
        let result = try? await evaluate(script: """
        (() => {
            const id = document.elementFromPoint(\(point.x), \(point.y))?.closest('mark.varq-highlight')?.dataset.id;
            if (!id) return null;
            const lines = [...document.querySelectorAll('mark.varq-highlight')].filter(mark => mark.dataset.id === id)
                .flatMap(mark => [...mark.getClientRects()]).filter(line => line.right > 0 && line.left < window.innerWidth);
            const x = Math.min(...lines.map(line => line.left)), y = Math.min(...lines.map(line => line.top));
            const width = Math.max(...lines.map(line => line.right)) - x, height = Math.max(...lines.map(line => line.bottom)) - y;
            return JSON.stringify({ id, x, y, width, height });
        })();
        """)
        guard let result, let mark = try? decode(WebPickedHighlight.self, from: result), let id = UUID(uuidString: mark.id) else { return nil }
        return PickedHighlight(id: id, bounds: CGRect(x: mark.x, y: mark.y, width: mark.width, height: mark.height))
    }

    func drawStroke(from start: CGPoint, to end: CGPoint, in color: HighlightColorTag) async {
        let ink = color.ink(onDarkPage: appearance.palette.isDark)
        _ = try? await evaluate(script: """
        (() => {
            let from = { x: \(start.x), y: \(start.y) }, to = { x: \(end.x), y: \(end.y) };
            const box = (node, index) => {
                const letter = document.createRange();
                letter.setStart(node, index);
                letter.setEnd(node, index + 1);
                return letter.getBoundingClientRect();
            };
            // Between paragraphs and in the margins WebKit answers with text from somewhere else, so look for the nearest line.
            const step = \(VarqLayout.pencilSearchStep), inward = x => Math.sign(window.innerWidth / 2 - x) * step;
            const isBeside = ({ startContainer: node, startOffset: offset }, y) => {
                if (node.nodeType !== Node.TEXT_NODE || !node.data.trim()) return false;
                const letter = box(node, Math.min(offset, node.length - 1)), before = box(node, Math.max(offset - 1, 0));
                return [letter, before].some(({ top, bottom, right, left, height }) =>
                    height > 0 && right > 0 && left < window.innerWidth && Math.abs(y - (top + bottom) / 2) <= height);
            };
            const caret = ({ x, y }) => {
                for (let across = 0; across * step < window.innerWidth / 2; across++) {
                    for (let rows = 0; rows * step <= \(VarqLayout.pencilSearchReach); rows++) {
                        for (const down of rows ? [rows, -rows] : [0]) {
                            const found = document.caretRangeFromPoint(x + across * inward(x), y + down * step);
                            if (found && isBeside(found, y + down * step)) return found;
                        }
                    }
                }
                return null;
            };
            let first = caret(from), last = caret(to);
            if (!first || !last) return false;
            if (first.compareBoundaryPoints(Range.START_TO_START, last) > 0) [first, last, from, to] = [last, first, to, from];
            const opening = first.startContainer, closing = last.startContainer;
            let begin = first.startOffset, finish = last.startOffset;
            const isLetter = (node, index) => node.nodeType === Node.TEXT_NODE && index >= 0 && index < node.length && /\\S/.test(node.data[index]);
            // The Pencil takes every word it touched, but not the one beside the gap it started or stopped in.
            const startsPastWord = isLetter(opening, begin - 1) && !isLetter(opening, begin) && from.x > box(opening, begin - 1).right;
            const stopsShortOfWord = isLetter(closing, finish) && !isLetter(closing, finish - 1) && to.x < box(closing, finish).left;
            if (!startsPastWord) while (isLetter(opening, begin - 1)) begin--;
            if (!stopsShortOfWord) while (isLetter(closing, finish)) finish++;
            const range = document.createRange();
            range.setStart(opening, begin);
            range.setEnd(closing, finish);
            if (range.collapsed || !range.toString().trim()) {
                CSS.highlights.delete('varq-stroke');
                return false;
            }
            let style = document.getElementById('varq-stroke-style');
            if (!style) {
                style = document.createElement('style');
                style.id = 'varq-stroke-style';
                document.head.appendChild(style);
            }
            const rule = '::highlight(varq-stroke) { background-color: \(ink.fill.css); color: \(ink.text?.css ?? "inherit"); }';
            if (style.textContent !== rule) style.textContent = rule;
            CSS.highlights.set('varq-stroke', new Highlight(range));
            return true;
        })();
        """)
    }

    func drawnPassage() async -> ReaderSelection? {
        guard let currentLocator else { return nil }
        return try? await passage(readBy: """
        const stroke = CSS.highlights.get('varq-stroke');
        if (!stroke) return null;
        const [range] = stroke;
        // Only a selection reads its text with the breaks between paragraphs. It's gone before anything is drawn.
        const selection = window.getSelection();
        selection.removeAllRanges();
        selection.addRange(range.cloneRange());
        const exact = selection.toString();
        selection.removeAllRanges();
        return describe(range, exact);
        """, at: currentLocator)
    }

    func removeStroke() async {
        _ = try? await evaluate(script: "CSS.highlights.delete('varq-stroke'); true;")
    }

    #if os(macOS)
    private func configureContextMenu() {
        guard let webView = webView as? ReaderWebView else {
            return
        }
        webView.varqContextMenuItemsProvider = { [weak self] in
            self?.annotationContextMenuItems() ?? []
        }
    }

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

    func renderHighlights(_ highlights: [Highlight]) async {
        storedHighlights = highlights
        let anchors: [[String: Any]] = highlights.compactMap { highlight in
            guard let anchor = try? JSONDecoder().decode(TextHighlightAnchor.self, from: highlight.locatorData),
                  anchor.precision == .exactTextRange,
                  let start = anchor.startOffset,
                  let end = anchor.endOffset,
                  anchor.locator.spineIndex == currentLocator?.spineIndex else {
                return nil
            }
            return [
                "id": highlight.id.uuidString,
                "start": start,
                "end": end,
                "color": highlight.colorTag
            ]
        }
        let isDark = appearance.palette.isDark
        let colorMap = HighlightColorTag.allCases.map { tag in
            let ink = tag.ink(onDarkPage: isDark)
            let underline = ink.underline.map { "inset 0 -2px 0 \($0.css)" } ?? "none"
            return "\(tag.rawValue): ['\(ink.fill.css)', '\(ink.text?.css ?? "inherit")', '\(underline)']"
        }.joined(separator: ",\n                ")

        let js = """
        (() => {
            CSS.highlights.delete('varq-stroke');
            document.querySelectorAll('mark.varq-highlight').forEach(el => {
                const parent = el.parentNode;
                while (el.firstChild) parent.insertBefore(el.firstChild, el);
                parent.removeChild(el);
                parent.normalize();
            });

            const colorMap = {
                \(colorMap)
            };
            const highlights = \(serializeAnchors(anchors));

            function createTextWalker() {
                const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
                let offset = 0;
                const nodes = [];
                let node;
                while (node = walker.nextNode()) {
                    nodes.push({ node, start: offset, end: offset + node.textContent.length });
                    offset += node.textContent.length;
                }
                return nodes;
            }

            for (const highlight of highlights) {
                const nodes = createTextWalker();
                for (const info of nodes.reverse()) {
                    const start = Math.max(highlight.start, info.start);
                    const end = Math.min(highlight.end, info.end);
                    if (start >= end) continue;
                    try {
                        const range = document.createRange();
                        range.setStart(info.node, start - info.start);
                        range.setEnd(info.node, end - info.start);
                        const mark = document.createElement('mark');
                        mark.className = 'varq-highlight';
                        mark.dataset.id = highlight.id;
                        const [fill, text, underline] = colorMap[highlight.color] || colorMap.saffron;
                        mark.style.background = fill;
                        mark.style.color = text;
                        mark.style.boxShadow = underline;
                        mark.style.borderRadius = '2px';
                        range.surroundContents(mark);
                    } catch (error) {}
                }
            }
        })();
        """
        _ = try? await evaluate(script: js)
    }

    func renderNotes(_ notes: [ReadingNote]) async {
        storedNotes = notes
        guard let currentLocator else {
            return
        }

        let markers = chapterNotes(from: notes, at: currentLocator).enumerated().compactMap { index, item -> WebNoteMarker? in
            let (note, anchor) = item
            let endOffset = anchor.textSelection?.endOffset
            // A page note shows only on its own page; the others keep their numbers.
            if endOffset == nil, abs(anchor.locator.progression - currentLocator.progression) >= Self.pageNoteTolerance { return nil }
            return WebNoteMarker(
                id: note.id.uuidString,
                number: index + 1,
                kind: anchor.kind,
                endOffset: endOffset,
                summary: String(note.body.trimmingCharacters(in: .whitespacesAndNewlines).prefix(140))
            )
        }
        guard let markerData = try? JSONEncoder().encode(markers),
              let markerJSON = String(data: markerData, encoding: .utf8) else {
            return
        }
        let palette = appearance.palette

        let js = """
        (() => {
            document.querySelectorAll('a.varq-note-marker, a.varq-page-note-marker').forEach(el => el.remove());

            const styleID = 'varq-note-marker-style';
            let style = document.getElementById(styleID);
            if (!style) {
                style = document.createElement('style');
                style.id = styleID;
                document.head.appendChild(style);
            }
            style.textContent = `
                .varq-note-marker, .varq-page-note-marker {
                    display: inline-grid;
                    place-items: center;
                    box-sizing: border-box;
                    width: 0.95em;
                    height: 0.95em;
                    margin-left: 0.12em;
                    vertical-align: 0.15em;
                    border-radius: 50%;
                    background: \(palette.ink.css) !important;
                    color: \(palette.page.css) !important;
                    font-size: 1em;
                    line-height: 1;
                    text-indent: 0;
                    cursor: pointer;
                    text-decoration: none !important;
                }
                /* Drawn by CSS, so the digit never counts as book text in highlight positions. */
                .varq-note-marker::before, .varq-page-note-marker::before {
                    content: attr(data-number);
                    font: 700 0.58em/1 -apple-system, sans-serif;
                }
                .varq-page-note-marker {
                    position: fixed;
                    z-index: 10;
                    top: calc(0.4em + var(--varq-note-index) * 1.4em);
                    right: max(8px, calc(var(--varq-margin, 48px) / 2 - 0.5em));
                    margin: 0;
                    font-size: \(appearance.fontSize)px;
                }
            `;

            const notes = \(markerJSON);

            function createTextWalker() {
                const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
                let offset = 0;
                const nodes = [];
                let node;
                while (node = walker.nextNode()) {
                    nodes.push({ node, start: offset, end: offset + node.textContent.length });
                    offset += node.textContent.length;
                }
                return nodes;
            }

            function markerFor(note, pageIndex) {
                const marker = document.createElement('a');
                marker.href = 'varq-note://' + note.id;
                marker.className = note.kind === 'pageLocation' ? 'varq-page-note-marker' : 'varq-note-marker';
                marker.title = note.summary;
                marker.setAttribute('aria-label', 'Open note: ' + note.summary);
                marker.dataset.number = note.number;
                marker.style.setProperty('--varq-note-index', pageIndex);
                return marker;
            }

            let pageMarkerIndex = 0;
            for (const note of notes) {
                if (note.kind === 'pageLocation') {
                    // The body is translated to turn pages, so a fixed marker must live outside it.
                    document.documentElement.appendChild(markerFor(note, pageMarkerIndex));
                    pageMarkerIndex += 1;
                    continue;
                }
                const nodes = createTextWalker();
                const info = nodes.find(node => note.endOffset >= node.start && note.endOffset <= node.end);
                if (!info) continue;
                try {
                    const range = document.createRange();
                    range.setStart(info.node, note.endOffset - info.start);
                    range.collapse(true);
                    range.insertNode(markerFor(note, 0));
                } catch (error) {}
            }
        })();
        """
        _ = try? await evaluate(script: js)
        // Inline markers can move the last lines of a chapter onto another page.
        try? await measurePagination()
    }

    /// This chapter's notes in reading order: the ones on a passage, then the ones on a whole page.
    private func chapterNotes(from notes: [ReadingNote], at locator: BookLocator) -> [(ReadingNote, ReadingNoteAnchor)] {
        notes.compactMap { note -> (ReadingNote, ReadingNoteAnchor)? in
            guard let anchor = try? JSONDecoder().decode(ReadingNoteAnchor.self, from: note.anchorData),
                  anchor.locator.format == locator.format,
                  anchor.locator.spineIndex == locator.spineIndex,
                  anchor.locator.resourceHref == locator.resourceHref,
                  anchor.kind == .pageLocation || anchor.textSelection?.endOffset != nil,
                  !note.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return nil
            }
            return (note, anchor)
        }
        .sorted { first, second in
            let a = (first.1.textSelection?.endOffset ?? .max, first.1.locator.progression, first.0.dateCreated)
            let b = (second.1.textSelection?.endOffset ?? .max, second.1.locator.progression, second.0.dateCreated)
            return a < b
        }
    }

    func navigate(to highlightAnchor: TextHighlightAnchor) async throws {
        try await go(to: highlightAnchor.locator)
        await scrollToHighlight(highlightAnchor)
    }

    private func scrollToHighlight(_ highlightAnchor: TextHighlightAnchor) async {
        guard highlightAnchor.precision == .exactTextRange,
              let start = highlightAnchor.startOffset else {
            return
        }
        await showPage(withTextAt: start)
    }

    func go(toSpineIndex spineIndex: Int, textOffset: Int) async throws {
        guard let publication else { throw BookRendererError.invalidLocator }
        try await loadSpineResource(
            at: spineIndex, progression: publication.textMap.progression(spineIndex: spineIndex, characterOffset: textOffset)
        )
        await showPage(withTextAt: textOffset)
    }

    func pageNumber(spineIndex: Int, textOffset: Int) -> Int? {
        publication?.textMap.page(spineIndex: spineIndex, characterOffset: textOffset)
    }

    private func showPage(withTextAt start: Int) async {
        let js = """
        (() => {
            function createTextWalker() {
                const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
                let offset = 0;
                const nodes = [];
                let node;
                while (node = walker.nextNode()) {
                    nodes.push({ node, start: offset, end: offset + node.textContent.length });
                    offset += node.textContent.length;
                }
                return nodes;
            }
            function findOffset(nodes, target) {
                for (const n of nodes) {
                    if (target >= n.start && target < n.end) {
                        return { node: n.node, offset: target - n.start };
                    }
                }
                return null;
            }
            const nodes = createTextWalker();
            const info = findOffset(nodes, \(start));
            if (info) {
                const range = document.createRange();
                range.setStart(info.node, info.offset);
                // An empty range where a line wraps can count as the end of the line before, on another page.
                range.setEnd(info.node, info.offset + 1);
                return document.body.getBoundingClientRect().left * -1 + range.getBoundingClientRect().left;
            }
            return null;
        })();
        """
        guard let horizontalPosition = try? await evaluate(script: js) as? NSNumber else {
            return
        }
        let pageIndex = pagination.pageIndex(containing: horizontalPosition.doubleValue)
        guard pageIndex != pagination.pageIndex else { return }
        try? await showPage(pageIndex)
        await renderNotes(storedNotes)
    }

    func close() async {
        resumeNavigation(throwing: CancellationError())
        webView.stopLoading()
        if let publication {
            // BookRenderer.close is nonthrowing; storage retains failed removals
            // and blocks further cache allocation until cleanup can succeed.
            try? sessionStorage.removeDirectory(publication.rootDirectory)
        }
        publication = nil
        currentLocator = nil
        pagination = EpubPagination()
        webView.loadHTMLString("", baseURL: nil)
    }

    func goForward() async throws -> Bool {
        guard let currentLocator, let publication else {
            return false
        }

        if pagination.pageIndex + 1 < pagination.pageCount {
            try await showPage(pagination.pageIndex + 1)
            await renderNotes(storedNotes)
            return true
        }

        let nextSpineIndex = currentLocator.spineIndex + 1
        guard publication.spine.indices.contains(nextSpineIndex) else {
            return false
        }
        try await loadSpineResource(at: nextSpineIndex, progression: 0)
        return true
    }

    func goBackward() async throws -> Bool {
        guard let currentLocator, let publication else {
            return false
        }

        if pagination.pageIndex > 0 {
            try await showPage(pagination.pageIndex - 1)
            await renderNotes(storedNotes)
            return true
        }

        let previousSpineIndex = currentLocator.spineIndex - 1
        guard publication.spine.indices.contains(previousSpineIndex) else {
            return false
        }
        try await loadSpineResource(at: previousSpineIndex, progression: 1)
        return true
    }

    func go(to locator: BookLocator) async throws {
        guard locator.format == supportedFormat else {
            throw BookRendererError.incompatibleLocatorFormat(locator.format)
        }
        guard let publication,
              publication.spine.indices.contains(locator.spineIndex),
              publication.spine[locator.spineIndex].href == locator.resourceHref else {
            throw BookRendererError.invalidLocator
        }

        try await loadSpineResource(at: locator.spineIndex, progression: locator.progression)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let navigation, let pendingNavigation, navigation === pendingNavigation else { return }
        navigationContinuation?.resume()
        navigationContinuation = nil
        self.pendingNavigation = nil
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        preferences: WKWebpagePreferences,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy, WKWebpagePreferences) -> Void
    ) {
        preferences.allowsContentJavaScript = false
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel, preferences)
            return
        }
        if url.scheme == "varq-note" {
            if navigationAction.targetFrame?.isMainFrame == true,
               let host = url.host, let noteID = UUID(uuidString: host),
               storedNotes.contains(where: { $0.id == noteID }) {
                noteActivationHandler?(noteID)
            }
            decisionHandler(.cancel, preferences)
            return
        }
        // The app may clear the view while closing, but book navigation must
        // remain in a main-frame spine document inside the extracted root.
        let clearing = publication == nil && url.absoluteString == "about:blank"
        let insideRoot = publication.map {
            url.resolvingSymlinksInPath().standardizedFileURL.path.hasPrefix(
                $0.rootDirectory.resolvingSymlinksInPath().standardizedFileURL.path + "/"
            )
        } ?? false
        let localSpine = navigationAction.targetFrame?.isMainFrame == true && url.isFileURL && insideRoot &&
            publication?.spine.contains(where: {
                $0.fileURL.standardizedFileURL.path == url.standardizedFileURL.path
            }) == true
        decisionHandler(clearing || localSpine ? .allow : .cancel, preferences)
    }

    func webView(
        _ webView: WKWebView,
        didFail navigation: WKNavigation!,
        withError error: Error
    ) {
        guard let navigation, let pendingNavigation, navigation === pendingNavigation else { return }
        resumeNavigation(throwing: error)
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        guard let navigation, let pendingNavigation, navigation === pendingNavigation else { return }
        resumeNavigation(throwing: error)
    }

    private func updateCurrentLocator(progression: Double) throws {
        guard let currentLocator else {
            throw BookRendererError.invalidLocator
        }
        self.currentLocator = try BookLocator(
            format: .epub,
            spineIndex: currentLocator.spineIndex,
            resourceHref: currentLocator.resourceHref,
            progression: progression
        )
    }

    private func reflowPagination() async throws {
        guard let currentLocator else {
            return
        }
        try await applyPaginationStyle()
        try await measurePagination()
        // Keep the saved progression, so repeated resizing cannot drift away from the reader's place.
        try await movePage(to: pagination.pageIndex(forProgression: currentLocator.progression))
        await measureTextOnScreen()
    }

    private func loadSpineResource(at spineIndex: Int, progression: Double) async throws {
        guard let publication, publication.spine.indices.contains(spineIndex) else {
            throw BookRendererError.invalidLocator
        }

        // A chapter comes in with its own type and colors, and none of the reader's yet. Quick turns can start loading
        // the next one before the last is ready.
        loadingChapters += 1
        defer { loadingChapters -= 1 }
        let resource = publication.spine[spineIndex]
        try await load(resource, allowingReadAccessTo: publication.rootDirectory)
        try await applyPaginationStyle()
        try await measurePagination()
        try await movePage(to: pagination.pageIndex(forProgression: progression))
        currentLocator = try BookLocator(
            format: .epub,
            spineIndex: spineIndex,
            resourceHref: resource.href,
            progression: pagination.progression
        )
        let missingImages = try? await evaluate(script: "[...document.images].filter(image => image.complete && !image.naturalWidth).length")
        missingImageCount = (missingImages as? NSNumber)?.intValue ?? 0
        await renderHighlights(storedHighlights)
        await renderNotes(storedNotes)
        await measureTextOnScreen()
        await webView.waitUntilDrawn()
    }

    private func showsText(_ isShown: Bool) {
        #if os(macOS)
        webView.alphaValue = isShown ? 1 : 0
        #else
        // The view itself stays, or a finger that comes down meanwhile would miss it.
        webView.scrollView.alpha = isShown ? 1 : 0
        #endif
    }

    private func load(_ resource: EpubSpineResource, allowingReadAccessTo directory: URL) async throws {
        resumeNavigation(throwing: CancellationError())
        try await withCheckedThrowingContinuation { continuation in
            navigationContinuation = continuation
            pendingNavigation = webView.loadFileURL(resource.fileURL, allowingReadAccessTo: directory)
            if pendingNavigation == nil { resumeNavigation(throwing: BookRendererError.invalidLocator) }
        }
    }

    /// Without this an iPad lays a page out as wide as a desktop window and then shrinks it.
    private var viewportScript: String {
        guard VarqDevice.isTouch else { return "" }
        return """
        document.querySelectorAll('meta[name=viewport]').forEach(meta => meta.remove());
        const viewport = document.createElement('meta');
        viewport.name = 'viewport';
        viewport.content = 'width=device-width, initial-scale=1, minimum-scale=1, maximum-scale=1, user-scalable=no, shrink-to-fit=no';
        document.head.appendChild(viewport);
        """
    }

    private func applyPaginationStyle() async throws {
        let palette = appearance.palette
        // On iPad the way it is held decides: one page upright, two on its side.
        let hasRoomForSpread = !VarqDevice.isTouch || webView.bounds.width > webView.bounds.height
        let prefersSpread = appearance.epubPageLayout == .twoPageSpread && hasRoomForSpread
        let js = """
        (() => {
            \(viewportScript)
            const width = Math.max(\(VarqDevice.isTouch ? "\(webView.bounds.width)" : "window.innerWidth"), 1);
            const height = Math.max(\(VarqDevice.isTouch ? "\(webView.bounds.height)" : "window.innerHeight"), 1);
            const fontSize = \(appearance.fontSize);
            // Narrow windows give up margin before they give up text.
            const minimumMargin = Math.min(\(appearance.horizontalMargin), Math.floor(width * 0.14));
            // Two pages need room for two readable columns; otherwise show one.
            const spreadGap = \(EpubPagination.preferredSpreadGap);
            const minimumColumn = \(EpubPagination.minimumSpreadMeasure) * fontSize;
            const columns = \(prefersSpread) && width - 2 * minimumMargin - spreadGap >= 2 * minimumColumn ? 2 : 1;
            // Lines stop growing at a comfortable measure, and the page stays centred.
            const measure = \(EpubPagination.maximumMeasure) * fontSize;
            const innerGap = columns > 1 ? spreadGap : 0;
            const fittingColumn = (width - 2 * minimumMargin - innerGap) / columns;
            const columnWidth = Math.max(Math.floor(Math.min(measure, fittingColumn)), 1);
            // The gap is never narrower than the margin, so a neighbouring page cannot show at the edge.
            const spare = width - columns * columnWidth;
            const columnGap = columns > 1 ? Math.max(spreadGap, Math.ceil(spare / 3)) : Math.max(spare, 1);
            const margin = Math.max(Math.floor((spare - (columns - 1) * columnGap) / 2), 0);
            const bodyWidth = columns * columnWidth + (columns - 1) * columnGap;
            const existingStyle = document.getElementById('varq-pagination-style');
            const style = existingStyle || document.createElement('style');
            if (!existingStyle) {
                style.id = 'varq-pagination-style';
                document.head.appendChild(style);
            }
            style.textContent = `
                html {
                    width: ${width}px !important;
                    height: ${height}px !important;
                    margin: 0 !important;
                    padding: 0 !important;
                    overflow: hidden !important;
                    background: \(palette.page.css) !important;
                }
                body {
                    box-sizing: content-box !important;
                    width: ${bodyWidth}px !important;
                    min-width: 0 !important;
                    max-width: none !important;
                    height: ${height}px !important;
                    min-height: 0 !important;
                    margin: 0 ${margin}px !important;
                    padding: 0 !important;
                    border: 0 !important;
                    overflow: visible !important;
                    transform-origin: 0 0 !important;
                    column-width: ${columnWidth}px !important;
                    column-gap: ${columnGap}px !important;
                    column-fill: auto !important;
                    background: \(palette.page.css) !important;
                    color: \(palette.ink.css) !important;
                    font-family: \(appearance.fontFamily.cssFamily) !important;
                    font-size: \(appearance.fontSize)px !important;
                    line-height: \(appearance.lineHeight) !important;
                    text-align: left !important;
                    -webkit-hyphens: auto !important;
                    -webkit-text-size-adjust: 100% !important;
                    orphans: 2 !important;
                    widows: 2 !important;
                }
                /* Colours set by the book can vanish on another page tone. */
                body *:not(mark):not(.varq-note-marker) {
                    color: inherit !important;
                    background-color: transparent !important;
                }
                /* Only reset elements that commonly break columns; keep relative positioning intact */
                body > *, body section > *, body article > *, body div > * {
                    max-width: 100% !important;
                    white-space: normal !important;
                }
                p, li, blockquote, dd, td, th, figcaption {
                    overflow-wrap: break-word !important;
                    text-align: left !important;
                }
                img, svg, video, canvas, figure {
                    max-width: 100% !important;
                    max-height: 80vh !important;
                    height: auto !important;
                    display: block !important;
                    margin: 0.5em auto !important;
                    float: none !important;
                    clear: both !important;
                }
                h1, h2, h3, h4, h5, h6 {
                    break-inside: avoid !important;
                    page-break-inside: avoid !important;
                    -webkit-column-break-inside: avoid !important;
                    text-align: left !important;
                }
                a:not([href^="varq-note:"]) {
                    color: inherit !important;
                    text-decoration: none !important;
                    border-bottom: none !important;
                }
                ::-webkit-scrollbar,
                *::-webkit-scrollbar,
                * *::-webkit-scrollbar {
                    display: none !important;
                    width: 0 !important;
                    height: 0 !important;
                }
                * {
                    scrollbar-width: none !important;
                }
            `;
            document.documentElement.style.setProperty('--varq-margin', margin + 'px');
            return JSON.stringify({ columnStride: columnWidth + columnGap, columnsPerPage: columns, margin, columnWidth });
        })();
        """
        let layout = try await evaluate(script: js)
        pagination.layout = try decode(EpubPaginationLayout.self, from: layout)
    }

    /// Counts pages from the laid-out text. `clientWidth` and `scrollWidth` describe the window
    /// rather than the body in quirks-mode books, which used to clip every page after the first.
    private func measurePagination() async throws {
        let contentWidth = try await evaluate(script: """
        (() => {
            const range = document.createRange();
            range.selectNodeContents(document.body);
            const right = range.getBoundingClientRect().right;
            return Math.max(right - document.body.getBoundingClientRect().left, 0);
        })();
        """)
        pagination.setContentWidth((contentWidth as? NSNumber)?.doubleValue ?? 0)
    }

    private func showPage(_ pageIndex: Int) async throws {
        try await movePage(to: pageIndex)
        try updateCurrentLocator(progression: pagination.progression)
        await measureTextOnScreen()
    }

    private func measureTextOnScreen() async {
        // The empty half after a chapter's last page holds no text.
        let places = await placesOnScreen().filter { $0.start < .max - 1 }
        guard let first = places.first, let last = places.last else { return }
        textOnScreen = first.start...max(last.end - 1, first.start)
    }

    private func movePage(to pageIndex: Int) async throws {
        pagination.moveToPage(pageIndex)
        _ = try await evaluate(script: """
        document.body.style.setProperty('transform', 'translateX(-\(pagination.pageOffset)px)', 'important'); true;
        """)
    }

    func decode<Value: Decodable>(_ type: Value.Type, from result: Any) throws -> Value {
        guard let json = result as? String,
              let data = json.data(using: .utf8) else {
            throw BookRendererError.invalidLocator
        }
        return try JSONDecoder().decode(type, from: data)
    }

    private func serializeAnchors(_ anchors: [[String: Any]]) -> String {
        let items = anchors.compactMap { anchor -> WebHighlight? in
            guard let id = anchor["id"] as? String,
                  let start = anchor["start"] as? Int,
                  let end = anchor["end"] as? Int,
                  let color = anchor["color"] as? String else {
                return nil
            }
            return WebHighlight(id: id, start: start, end: end, color: color)
        }
        guard let data = try? JSONEncoder().encode(items),
              let json = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return json
    }

    func evaluate(script: String) async throws -> Any {
        try await withCheckedThrowingContinuation { continuation in
            webView.evaluateJavaScript(script, in: nil, in: .defaultClient) { result in
                continuation.resume(with: result)
            }
        }
    }

    private func resumeNavigation(throwing error: Error) {
        navigationContinuation?.resume(throwing: error)
        navigationContinuation = nil
        pendingNavigation = nil
    }
}

extension EpubWebRenderer: TextStrokeDrawing, HighlightHitTesting { }
#if os(iOS)
extension EpubWebRenderer: TapTargetProviding { }
#endif

private struct WebTextSelection: Decodable {
    let x: Double?
    let y: Double?
    let width: Double?
    let height: Double?
    let startOffset: Int
    let endOffset: Int
    let exact: String
    let prefix: String?
    let suffix: String?
}

private struct WebPickedHighlight: Decodable {
    let id: String
    let x, y, width, height: Double
}

private struct WebHighlight: Encodable {
    let id: String
    let start: Int
    let end: Int
    let color: String
}

private struct WebNoteMarker: Encodable {
    let id: String
    let number: Int
    let kind: ReadingNoteAnchorKind
    let endOffset: Int?
    let summary: String
}
