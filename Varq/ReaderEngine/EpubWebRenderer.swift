import AppKit
import Foundation
import WebKit

@MainActor
final class EpubWebRenderer: NSObject, BookRenderer, TextSelectionProviding, ChapterTextProviding, TableOfContentsProviding, ReaderAnnotationInteractionProviding, WKNavigationDelegate {
    private let webView: WKWebView
    private let publicationService: EpubPublicationService
    private let sessionStorage: ReaderSessionStorageService
    private var publication: EpubPublication?
    private var appearance = ReadingAppearance()
    private var navigationContinuation: CheckedContinuation<Void, Error>?
    private var pendingNavigation: WKNavigation?
    private var storedHighlights: [Highlight] = []
    private var storedNotes: [ReadingNote] = []
    private var pagination = EpubPagination()
    private var annotationActionHandler: ((ReaderAnnotationAction) -> Void)?
    private var noteActivationHandler: ((UUID) -> Void)?

    private(set) var currentLocator: BookLocator?
    var view: NSView { webView }
    let supportedFormat: BookFormat = .epub
    var readingProgressFraction: Double {
        guard let publication, let currentLocator, !publication.spine.isEmpty else {
            return 0
        }
        return min(max((Double(currentLocator.spineIndex) + currentLocator.progression) / Double(publication.spine.count), 0), 1)
    }

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        webView = ReaderWebView(frame: .zero, configuration: configuration)
        publicationService = EpubPublicationService()
        sessionStorage = .shared
        super.init()
        webView.navigationDelegate = self
        configureContextMenu()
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
        configureContextMenu()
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
        guard let currentLocator else {
            return nil
        }
        let result = try await evaluate(script: """
        (() => {
            const selection = window.getSelection();
            if (!selection || selection.rangeCount === 0 || selection.isCollapsed) return null;
            const range = selection.getRangeAt(0);
            const rootRange = document.createRange();
            rootRange.selectNodeContents(document.body);
            rootRange.setEnd(range.startContainer, range.startOffset);
            const startOffset = rootRange.toString().length;
            rootRange.selectNodeContents(document.body);
            rootRange.setEnd(range.endContainer, range.endOffset);
            const endOffset = rootRange.toString().length;
            const content = document.body.textContent || '';
            return JSON.stringify({
                startOffset,
                endOffset,
                exact: selection.toString(),
                prefix: content.slice(Math.max(0, startOffset - 32), startOffset),
                suffix: content.slice(endOffset, endOffset + 32)
            });
        })();
        """)
        guard let json = result as? String,
              let data = json.data(using: .utf8) else {
            return nil
        }
        let selection = try JSONDecoder().decode(WebTextSelection.self, from: data)
        return try TextHighlightAnchor(
            locator: currentLocator,
            startOffset: selection.startOffset,
            endOffset: selection.endOffset,
            quote: TextQuoteSelector(exact: selection.exact, prefix: selection.prefix, suffix: selection.suffix)
        )
    }

    func tableOfContents() async throws -> [ReaderTableOfContentsEntry] {
        guard let publication else {
            return []
        }
        if let navigationURL = epubNavigationURL(in: publication.rootDirectory),
           let navigationMarkup = try? String(contentsOf: navigationURL, encoding: .utf8),
           let navigationEntries = authoredTableOfContents(
                navigationMarkup,
                navigationURL: navigationURL,
                publication: publication
           ),
           !navigationEntries.isEmpty {
            return navigationEntries
        }

        return publication.spine.enumerated().compactMap { index, resource in
            guard let locator = try? BookLocator(
                format: .epub,
                spineIndex: index,
                resourceHref: resource.href,
                progression: 0
            ) else {
                return nil
            }
            return ReaderTableOfContentsEntry(
                id: index,
                title: chapterTitle(for: resource, index: index),
                locator: locator
            )
        }
    }

    func currentChapterText() async throws -> String? {
        let result = try await evaluate(script: "document.body.innerText || ''")
        guard let text = result as? String else {
            return nil
        }
        return text
    }

    private func epubNavigationURL(in rootDirectory: URL) -> URL? {
        let enumerator = FileManager.default.enumerator(
            at: rootDirectory,
            includingPropertiesForKeys: nil
        )
        while let url = enumerator?.nextObject() as? URL {
            let name = url.lastPathComponent.lowercased()
            if name.hasSuffix(".ncx") || name == "nav.xhtml" || name == "nav.html" {
                return url
            }
        }
        return nil
    }

    private func authoredTableOfContents(
        _ markup: String,
        navigationURL: URL,
        publication: EpubPublication
    ) -> [ReaderTableOfContentsEntry]? {
        let pattern: String
        if navigationURL.pathExtension.lowercased() == "ncx" {
            pattern = "(?s)<navPoint\\b.*?<text[^>]*>(.*?)</text>.*?<content\\s+src=\\\"([^\\\"]+)\\\""
        } else {
            pattern = "(?s)<a[^>]+href=\\\"([^\\\"]+)\\\"[^>]*>(.*?)</a>"
        }
        guard let expression = try? NSRegularExpression(pattern: pattern) else { return nil }
        return expression.matches(in: markup, range: NSRange(markup.startIndex..., in: markup)).compactMap { match in
            let titleRange = navigationURL.pathExtension.lowercased() == "ncx" ? 1 : 2
            let hrefRange = navigationURL.pathExtension.lowercased() == "ncx" ? 2 : 1
            guard let title = Range(match.range(at: titleRange), in: markup),
                  let href = Range(match.range(at: hrefRange), in: markup) else { return nil }
            let target = String(markup[href]).split(separator: "#", maxSplits: 1).first.map(String.init) ?? ""
            let targetURL = navigationURL.deletingLastPathComponent().appendingPathComponent(target).standardizedFileURL
            guard let spineIndex = publication.spine.firstIndex(where: { $0.fileURL.standardizedFileURL == targetURL }),
                  let locator = try? BookLocator(format: .epub, spineIndex: spineIndex, resourceHref: publication.spine[spineIndex].href, progression: 0) else { return nil }
            let plainTitle = String(markup[title]).replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression).trimmingCharacters(in: .whitespacesAndNewlines)
            return plainTitle.isEmpty ? nil : ReaderTableOfContentsEntry(id: match.range.location, title: plainTitle, locator: locator)
        }
    }

    private func chapterTitle(for resource: EpubSpineResource, index: Int) -> String {
        if let markup = try? String(contentsOf: resource.fileURL, encoding: .utf8),
           let expression = try? NSRegularExpression(
                pattern: "<(?:title|h1)[^>]*>(.*?)</(?:title|h1)>",
                options: [.caseInsensitive, .dotMatchesLineSeparators]
           ),
           let match = expression.firstMatch(
                in: markup,
                range: NSRange(markup.startIndex..., in: markup)
           ),
           let range = Range(match.range(at: 1), in: markup) {
            let title = markup[range]
                .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !title.isEmpty {
                return title
            }
        }

        let filename = URL(fileURLWithPath: resource.href).deletingPathExtension().lastPathComponent
        let readableFilename = filename.replacingOccurrences(of: "-", with: " ")
        return readableFilename.isEmpty ? "Chapter \(index + 1)" : readableFilename
    }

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
                "start": start,
                "end": end,
                "color": highlight.colorTag
            ]
        }
        let colorMap = HighlightColorTag.allCases.map {
            "\($0.rawValue): '\($0.webHighlightColor)66'"
        }.joined(separator: ",\n                ")

        let js = """
        (() => {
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
                        mark.style.background = colorMap[highlight.color] || colorMap.saffron;
                        mark.style.color = 'inherit';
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

        let markers = notes.compactMap { note -> WebNoteMarker? in
            guard let anchor = try? JSONDecoder().decode(ReadingNoteAnchor.self, from: note.anchorData),
                  anchor.locator.format == currentLocator.format,
                  anchor.locator.spineIndex == currentLocator.spineIndex,
                  anchor.locator.resourceHref == currentLocator.resourceHref else {
                return nil
            }

            let summary = note.body.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !summary.isEmpty else {
                return nil
            }
            switch anchor.kind {
            case .textSelection:
                guard let textAnchor = anchor.textSelection,
                      textAnchor.precision == .exactTextRange,
                      let endOffset = textAnchor.endOffset else {
                    return nil
                }
                return WebNoteMarker(
                    id: note.id.uuidString,
                    kind: .textSelection,
                    endOffset: endOffset,
                    summary: String(summary.prefix(140)),
                    color: note.colorTag
                )
            case .pageLocation:
                guard abs(anchor.locator.progression - currentLocator.progression) < 0.03 else {
                    return nil
                }
                return WebNoteMarker(
                    id: note.id.uuidString,
                    kind: .pageLocation,
                    endOffset: nil,
                    summary: String(summary.prefix(140)),
                    color: note.colorTag
                )
            }
        }
        guard let markerData = try? JSONEncoder().encode(markers),
              let markerJSON = String(data: markerData, encoding: .utf8) else {
            return
        }
        let colorMap = HighlightColorTag.allCases.map {
            "\($0.rawValue): '\($0.webHighlightColor)'"
        }.joined(separator: ",\n                ")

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
                    display: inline-block;
                    box-sizing: border-box;
                    width: 0.72em;
                    height: 0.72em;
                    margin-left: 0.18em;
                    vertical-align: super;
                    border-radius: 50%;
                    background: var(--varq-note-color);
                    border: 1px solid currentColor;
                    cursor: pointer;
                    text-decoration: none !important;
                }
                .varq-page-note-marker {
                    position: fixed;
                    z-index: 10;
                    top: calc(1rem + var(--varq-note-index) * 1.5rem);
                    right: 1rem;
                    margin: 0;
                    vertical-align: baseline;
                }
            `;

            const colorMap = {
                \(colorMap)
            };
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
                marker.style.setProperty('--varq-note-color', colorMap[note.color] || colorMap.saffron);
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

    func navigate(to highlightAnchor: TextHighlightAnchor) async throws {
        try await go(to: highlightAnchor.locator)
        await scrollToHighlight(highlightAnchor)
    }

    private func scrollToHighlight(_ highlightAnchor: TextHighlightAnchor) async {
        guard highlightAnchor.precision == .exactTextRange,
              let start = highlightAnchor.startOffset else {
            return
        }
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
                range.collapse(true);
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
    }

    private func loadSpineResource(at spineIndex: Int, progression: Double) async throws {
        guard let publication, publication.spine.indices.contains(spineIndex) else {
            throw BookRendererError.invalidLocator
        }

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
        await renderHighlights(storedHighlights)
        await renderNotes(storedNotes)
    }

    private func load(_ resource: EpubSpineResource, allowingReadAccessTo directory: URL) async throws {
        resumeNavigation(throwing: CancellationError())
        try await withCheckedThrowingContinuation { continuation in
            navigationContinuation = continuation
            pendingNavigation = webView.loadFileURL(resource.fileURL, allowingReadAccessTo: directory)
            if pendingNavigation == nil { resumeNavigation(throwing: BookRendererError.invalidLocator) }
        }
    }

    private func applyPaginationStyle() async throws {
        let palette = appearance.palette
        let prefersSpread = appearance.epubPageLayout == .twoPageSpread
        let js = """
        (() => {
            const width = Math.max(window.innerWidth, 1);
            const height = Math.max(window.innerHeight, 1);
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
                a, a:link, a:visited, a:hover, a:active {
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
            return JSON.stringify({ columnStride: columnWidth + columnGap, columnsPerPage: columns });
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
    }

    private func movePage(to pageIndex: Int) async throws {
        pagination.moveToPage(pageIndex)
        _ = try await evaluate(script: """
        document.body.style.setProperty('transform', 'translateX(-\(pagination.pageOffset)px)', 'important'); true;
        """)
    }

    private func decode<Value: Decodable>(_ type: Value.Type, from result: Any) throws -> Value {
        guard let json = result as? String,
              let data = json.data(using: .utf8) else {
            throw BookRendererError.invalidLocator
        }
        return try JSONDecoder().decode(type, from: data)
    }

    private func serializeAnchors(_ anchors: [[String: Any]]) -> String {
        let items = anchors.compactMap { anchor -> WebHighlight? in
            guard let start = anchor["start"] as? Int,
                  let end = anchor["end"] as? Int,
                  let color = anchor["color"] as? String else {
                return nil
            }
            return WebHighlight(start: start, end: end, color: color)
        }
        guard let data = try? JSONEncoder().encode(items),
              let json = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return json
    }

    private func evaluate(script: String) async throws -> Any {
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

private struct WebTextSelection: Decodable {
    let startOffset: Int
    let endOffset: Int
    let exact: String
    let prefix: String?
    let suffix: String?
}

private struct WebHighlight: Encodable {
    let start: Int
    let end: Int
    let color: String
}

private struct WebNoteMarker: Encodable {
    let id: String
    let kind: ReadingNoteAnchorKind
    let endOffset: Int?
    let summary: String
    let color: String
}
