import AppKit
import Foundation
import Testing
import WebKit
@testable import Varq

@MainActor
struct EpubWebRendererTests {
    @Test func reflowsPaginationWhenViewportChanges() async throws {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .init(x: 0, y: 0, width: 900, height: 700), configuration: config)
        webView.autoresizingMask = [.width, .height]
        let window = NSWindow(
            contentRect: .init(x: 0, y: 0, width: 900, height: 700),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        // Otherwise closing releases the window once more than ARC expects.
        window.isReleasedWhenClosed = false
        window.contentView = webView
        window.orderFrontRegardless()
        defer { window.close() }

        let renderer = EpubWebRenderer(
            webView: webView,
            publicationService: EpubPublicationService(),
            sessionRootDirectory: FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
        )
        defer { Task { await renderer.close() } }

        try await renderer.open(bookURL: epubFixtureURL)
        window.setContentSize(.init(width: 520, height: 700))
        window.contentView?.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(50))

        try await renderer.updateViewport()

        let viewportWidth = try await browserNumber("window.innerWidth", in: webView)
        let paginationWidth = try await browserNumber(
            "Number.parseFloat(getComputedStyle(document.documentElement).width)",
            in: webView
        )
        let viewportHeight = try await browserNumber("window.innerHeight", in: webView)
        let paginationHeight = try await browserNumber(
            "Number.parseFloat(getComputedStyle(document.body).height)",
            in: webView
        )

        #expect(abs(paginationWidth - viewportWidth) < 1)
        #expect(abs(paginationHeight - viewportHeight) < 1)
    }

    @Test(arguments: [EpubPageLayout.singlePage, .twoPageSpread], [900.0, 1301.0])
    func everyPageKeepsItsTextInsideTheMargins(layout: EpubPageLayout, width: Double) async throws {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .init(x: 0, y: 0, width: width, height: 500), configuration: config)
        let renderer = EpubWebRenderer(
            webView: webView,
            publicationService: EpubPublicationService(),
            sessionRootDirectory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        )
        try await renderer.open(bookURL: paginationFixtureURL)
        try await renderer.updateReadingAppearance(ReadingAppearance(epubPageLayout: layout, horizontalMargin: 40))

        // A line is clipped when it straddles either margin of the visible page.
        let clippedLines = """
        (() => {
            const range = document.createRange();
            range.selectNodeContents(document.body);
            return [...document.querySelectorAll('p')].flatMap(p => {
                range.selectNodeContents(p);
                return [...range.getClientRects()];
            }).filter(r => r.right > 0 && r.left < window.innerWidth &&
                (r.left < 39 || r.right > window.innerWidth - 39)).length;
        })()
        """
        let visibleLines = clippedLines.replacingOccurrences(of: """
         &&
                (r.left < 39 || r.right > window.innerWidth - 39)
        """, with: "")
        var pages = 0
        repeat {
            pages += 1
            #expect(try await browserNumber(clippedLines, in: webView) == 0)
            #expect(try await browserNumber(visibleLines, in: webView) > 0)
        } while try await renderer.goForward()

        #expect(pages > 2)
        #expect(renderer.currentLocator?.progression == 1)
        var returned = 1
        while try await renderer.goBackward() { returned += 1 }
        #expect(returned == pages)
        // Only what's on the page is offered to the assistant, not the rest of the chapter.
        let visible = try #require(try await renderer.visibleText())
        let chapter = try #require(try await renderer.currentChapterText())
        #expect(!visible.isEmpty && visible.count < chapter.count)
        #expect(renderer.currentLocator?.progression == 0)
        await renderer.close()
    }

    @Test func resizingRepeatedlyKeepsTheSavedPlace() async throws {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .init(x: 0, y: 0, width: 900, height: 500), configuration: config)
        let renderer = EpubWebRenderer(
            webView: webView,
            publicationService: EpubPublicationService(),
            sessionRootDirectory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        )
        try await renderer.open(bookURL: paginationFixtureURL)
        #expect(try await renderer.goForward())
        let locator = renderer.currentLocator
        for width in [520.0, 1200, 640, 900] {
            webView.setFrameSize(.init(width: width, height: 500))
            try await renderer.updateViewport()
        }
        #expect(renderer.currentLocator == locator)
        await renderer.close()
    }

    @Test func contentsEntriesOpenTheirPlaceInsideAChapter() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let filler = (1...60).map { "<p>Paragraph \($0) with enough words in it to take up a line or two of the page.</p>" }.joined()
        let book = try makeIsolationEpub(in: root, chapter: """
        <html xmlns="http://www.w3.org/1999/xhtml"><head><title>Tides</title></head><body><h1>Tides</h1>\(filler)<h2 id="ebb">Ebb</h2>\(filler)</body></html>
        """, resources: ["OEBPS/toc.ncx": Data("""
        <ncx xmlns="http://www.daisy.org/z3986/2005/ncx/"><navMap><navPoint><navLabel><text>Tides</text></navLabel><content src="chapter.xhtml"/>
        <navPoint><navLabel><text>Ebb</text></navLabel><content src="chapter.xhtml#ebb"/></navPoint></navPoint></navMap></ncx>
        """.utf8)])
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .init(x: 0, y: 0, width: 900, height: 500), configuration: config)
        let renderer = EpubWebRenderer(webView: webView, publicationService: EpubPublicationService(), sessionRootDirectory: root)
        try await renderer.open(bookURL: book)

        let contents = try await renderer.tableOfContents()
        #expect(contents.map(\.title) == ["Tides", "Ebb"])
        #expect(contents.map(\.depth) == [0, 1])
        #expect(contents.first?.page == 1)
        let ebb = try #require(contents.last)
        #expect((ebb.page ?? 0) > 1)

        try await renderer.go(to: ebb)
        let left = try await browserNumber("document.getElementById('ebb').getBoundingClientRect().left", in: webView)
        #expect(left >= 0 && left < 900)
        let position = try #require(renderer.pagePosition)
        #expect(position.firstPage > 1 && position.firstPage <= position.pageCount)
        await renderer.close()
        #expect(renderer.pagePosition == nil)
    }

    @Test func thePageNumbersCoverEverythingOnScreen() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        // Short lines fill columns with little text, so counting columns gives a different number than counting text.
        let verse = (1...80).map { "<p>Line \($0)</p>" }.joined()
        let prose = "<p>" + (1...900).map { "word\($0)" }.joined(separator: " ") + "</p>"
        let book = try makeIsolationEpub(in: root, chapter: """
        <html xmlns="http://www.w3.org/1999/xhtml"><head><title>Tides</title></head><body>\(verse)\(prose)</body></html>
        """)
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .init(x: 0, y: 0, width: 900, height: 700), configuration: config)
        let renderer = EpubWebRenderer(webView: webView, publicationService: EpubPublicationService(), sessionRootDirectory: root)
        try await renderer.open(bookURL: book)

        var last = 0
        repeat {
            let position = try #require(renderer.pagePosition)
            let places = await renderer.placesOnScreen().filter { $0.start < .max - 1 }
            let start = try #require(places.first?.start), next = try #require(places.last?.end)
            #expect(position.firstPage == renderer.pageNumber(spineIndex: 0, textOffset: start))
            #expect(position.lastPage == renderer.pageNumber(spineIndex: 0, textOffset: next - 1))
            #expect(position.firstPage >= last)
            last = position.lastPage
        } while try await renderer.goForward()
        #expect(last == renderer.pagePosition?.pageCount)

        // Larger type shows less text at once, and the numbers follow it.
        try await renderer.updateReadingAppearance(ReadingAppearance(fontSize: 30))
        let start = try #require(await renderer.placesOnScreen().first?.start)
        #expect(renderer.pagePosition?.firstPage == renderer.pageNumber(spineIndex: 0, textOffset: start))
        await renderer.close()
    }

    @Test func aKeptPageIsFoundAgainWhenTheTextIsLarger() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        // One long paragraph, so every page starts in the middle of it.
        let filler = (1...900).map { "word\($0)" }.joined(separator: " ")
        let book = try makeIsolationEpub(in: root, chapter: """
        <html xmlns="http://www.w3.org/1999/xhtml"><head><title>Tides</title></head><body><p>\(filler)</p></body></html>
        """)
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .init(x: 0, y: 0, width: 600, height: 500), configuration: config)
        let renderer = EpubWebRenderer(webView: webView, publicationService: EpubPublicationService(), sessionRootDirectory: root)
        try await renderer.open(bookURL: book)
        #expect(try await renderer.goForward())
        #expect(try await renderer.goForward())
        let kept = try #require(await renderer.placesOnScreen().first)
        #expect(kept.start > 0)

        for fontSize in [18.0, 26] {
            try await renderer.updateReadingAppearance(ReadingAppearance(fontSize: fontSize))
            try await renderer.go(to: BookLocator(format: .epub, spineIndex: 0, resourceHref: renderer.currentLocator?.resourceHref, progression: 0))
            #expect(await renderer.placesOnScreen().first?.contains(spineIndex: 0, textOffset: kept.start) == false)
            try await renderer.go(toSpineIndex: 0, textOffset: kept.start)
            #expect(await renderer.placesOnScreen().contains { $0.contains(spineIndex: 0, textOffset: kept.start) })
        }
        await renderer.close()
    }

    @Test func bookAuthoredScriptsDoNotExecuteButReaderScriptsStillWork() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let book = try makeIsolationEpub(in: root, chapter: """
        <html xmlns="http://www.w3.org/1999/xhtml"><head><script>document.documentElement.setAttribute('data-book-script', 'ran');</script>
        <script src="evil.js"></script></head>
        <body onload="document.documentElement.setAttribute('data-book-event', 'ran')">
        <p>Safe readable chapter.</p>
        <a id="script-link" href="javascript:document.documentElement.setAttribute('data-book-url', 'ran')">Unsafe action</a>
        </body></html>
        """, resources: ["OEBPS/evil.js": Data("document.documentElement.setAttribute('data-book-external', 'ran');".utf8)])
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .init(x: 0, y: 0, width: 900, height: 700), configuration: config)
        let renderer = EpubWebRenderer(webView: webView, publicationService: EpubPublicationService(), sessionRootDirectory: root)
        try await renderer.open(bookURL: book)
        _ = try await browserNumber("document.getElementById('script-link').click(); 0", in: webView)

        let count = try await browserNumber("document.documentElement.getAttributeNames().filter(n => n.startsWith('data-book-')).length", in: webView)
        #expect(count == 0)
        #expect(try await renderer.currentChapterText()?.contains("Safe readable chapter.") == true)
        #expect(try await browserNumber("document.querySelectorAll('#varq-pagination-style').length", in: webView) == 1)
        let locator = try #require(renderer.currentLocator)
        let offset = Int(try await browserNumber("document.body.textContent.indexOf('Safe readable')", in: webView))
        let anchor = try TextHighlightAnchor(locator: locator, startOffset: offset, endOffset: offset + 4, quote: TextQuoteSelector(exact: "Safe"))
        await renderer.renderHighlights([Highlight(locatorData: try JSONEncoder().encode(anchor), selectedText: "Safe", colorTag: "saffron")])
        #expect(try await browserNumber("document.querySelectorAll('mark.varq-highlight').length", in: webView) == 1)
        _ = try await browserNumber("""
            (() => {
                const node = [...document.querySelector('p').childNodes].find(n => n.textContent.startsWith(' readable '));
                getSelection().setBaseAndExtent(node, 0, node, 10);
                return 0;
            })()
            """, in: webView)
        let selected = try #require(try await renderer.currentSelection()?.anchor)
        #expect(selected.quote.exact == "readable")
        #expect(selected.startOffset == offset + 5)
        #expect(selected.endOffset == offset + 13)
        // Holding the gap between paragraphs can pick a word on a page that isn't showing.
        _ = try await browserNumber("document.body.style.transform = 'translateX(-5000px)'; 0", in: webView)
        #expect(try await renderer.currentSelection() == nil)
        _ = try await browserNumber("document.body.style.transform = ''; 0", in: webView)
        let passage = ReadingNote(anchorData: try JSONEncoder().encode(ReadingNoteAnchor(textSelection: anchor)), body: "On a passage", colorTag: "saffron")
        let textLength = "document.body.textContent.length"
        let lengthBefore = try await browserNumber(textLength, in: webView)
        await renderer.renderNotes([passage])
        #expect(try await browserNumber("Number(document.querySelector('a.varq-note-marker').dataset.number)", in: webView) == 1)
        // The number has to stand out from the dot it sits in.
        #expect(try await browserNumber("(() => { const s = getComputedStyle(document.querySelector('a.varq-note-marker')); return s.color === s.backgroundColor ? 1 : 0; })()", in: webView) == 0)
        // Highlight positions are counted in book text, so a marker must not add any.
        #expect(try await browserNumber(textLength, in: webView) == lengthBefore)
        let note = ReadingNote(anchorData: try JSONEncoder().encode(ReadingNoteAnchor(pageLocator: locator)), body: "Local note", colorTag: "saffron")
        var activatedNote: UUID?
        renderer.setNoteActivationHandler { activatedNote = $0 }
        await renderer.renderNotes([note])
        _ = try await browserNumber("document.querySelector('a.varq-page-note-marker').click(); 0", in: webView)
        try await Task.sleep(for: .milliseconds(50))
        #expect(activatedNote == note.id)
        await renderer.close()
    }

    @Test func unhardenedWebViewExecutesAuthorScriptsAndLoadsProbeResources() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let chapter = root.appendingPathComponent("control.html")
        try Data("""
        <html><head><link rel="stylesheet" href="remoteprobe://assets/control.css"/>
        <script>document.documentElement.setAttribute('data-book-script', 'ran');</script>
        </head><body>Positive control.</body></html>
        """.utf8).write(to: chapter)
        let probe = EpubProbeSchemeHandler()
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.setURLSchemeHandler(probe, forURLScheme: "remoteprobe")
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.loadFileURL(chapter, allowingReadAccessTo: root)
        defer { webView.stopLoading() }
        for _ in 0..<100 {
            if !probe.requests.isEmpty && !webView.isLoading { break }
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(probe.requests.count == 1)
        #expect(try await browserNumber("document.documentElement.hasAttribute('data-book-script') ? 1 : 0", in: webView) == 1)
    }

    @Test func blocksNonlocalResourcesWhileKeepingLocalStylesAndImages() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let png = try #require(Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIHWP4z8DwHwAFgAI/ScLbtAAAAABJRU5ErkJggg=="))
        let book = try makeIsolationEpub(in: root, chapter: """
        <html xmlns="http://www.w3.org/1999/xhtml"><head>
        <link rel="stylesheet" href="local.css"/><link rel="stylesheet" href="remoteprobe://assets/remote.css"/>
        </head><body><p id="local-content">Offline chapter.</p><img id="local-image" src="local.png"/>
        <iframe src="remoteprobe://assets/frame.html"></iframe>
        <a id="remote-link" href="https://example.invalid/private-content">Remote link</a>
        <a id="outside-link" href="file:///etc/hosts">Outside file</a>
        <a id="window-link" href="chapter.xhtml" target="_blank">New window</a>
        <a id="unknown-note" href="varq-note://00000000-0000-0000-0000-000000000000">Unknown note</a>
        </body></html>
        """, resources: ["OEBPS/local.css": Data("#local-content {padding-left:17px;}".utf8), "OEBPS/local.png": png])
        let probe = EpubProbeSchemeHandler()
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.setURLSchemeHandler(probe, forURLScheme: "remoteprobe")
        let webView = WKWebView(frame: .init(x: 0, y: 0, width: 900, height: 700), configuration: config)
        let renderer = EpubWebRenderer(webView: webView, publicationService: EpubPublicationService(), sessionRootDirectory: root)
        try await renderer.open(bookURL: book)

        #expect(probe.requests.isEmpty)
        #expect(try await browserNumber("parseFloat(getComputedStyle(document.getElementById('local-content')).paddingLeft)", in: webView) == 17)
        #expect(try await browserNumber("document.getElementById('local-image').naturalWidth", in: webView) == 1)
        let originalURL = webView.url
        var activatedNote: UUID?
        renderer.setNoteActivationHandler { activatedNote = $0 }
        for id in ["remote-link", "outside-link", "window-link", "unknown-note"] {
            _ = try await browserNumber("document.getElementById('\(id)').click(); 0", in: webView)
            try await Task.sleep(for: .milliseconds(100))
            #expect(webView.url == originalURL)
        }
        #expect(activatedNote == nil)
        #expect(probe.requests.isEmpty)
        await renderer.close()
    }

    @Test func aStrokeInEitherDirectionTakesWholeWords() async throws {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .init(x: 0, y: 0, width: 700, height: 500), configuration: config)
        let renderer = EpubWebRenderer(
            webView: webView,
            publicationService: EpubPublicationService(),
            sessionRootDirectory: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        )
        try await renderer.open(bookURL: paginationFixtureURL)
        let line = "document.querySelector('p').getClientRects()[0]"
        let start = CGPoint(x: try await browserNumber("\(line).left + 60", in: webView), y: try await browserNumber("\(line).top + 8", in: webView))
        let end = CGPoint(x: start.x + 150, y: start.y)
        let words = try #require(try await renderer.currentChapterText()).split(whereSeparator: \.isWhitespace).map(String.init)

        await renderer.drawStroke(from: start, to: end, in: .highlightYellow)
        let forward = try #require(await renderer.drawnPassage()).anchor
        #expect(try await renderer.currentSelection() == nil)
        await renderer.drawStroke(from: end, to: start, in: .highlightYellow)
        let backward = try #require(await renderer.drawnPassage()).anchor

        // Starting in the gap after the first word doesn't take that word.
        let word = "(() => { const r = document.createRange(), n = document.createTreeWalker(document.querySelector('p'), NodeFilter.SHOW_TEXT).nextNode(), i = n.data.search(/\\S\\s+\\S/); r.setStart(n, i); r.setEnd(n, i + 1); return r.getBoundingClientRect(); })()"
        let gap = CGPoint(x: try await browserNumber("\(word).right + 1", in: webView), y: try await browserNumber("\(word).top + 8", in: webView))
        await renderer.drawStroke(from: gap, to: CGPoint(x: gap.x + 60, y: gap.y), in: .highlightYellow)
        let afterGap = try #require(await renderer.drawnPassage()).anchor.quote.exact

        // Between two paragraphs, and out in the margin, the nearest line counts instead of the whole chapter so far.
        let second = "document.querySelectorAll('p')[1].getClientRects()[0]"
        let between = CGPoint(x: start.x, y: try await browserNumber("\(second).top - 3", in: webView))
        await renderer.drawStroke(from: between, to: CGPoint(x: end.x, y: between.y + 12), in: .highlightYellow)
        let nearest = try #require(await renderer.drawnPassage()).anchor
        let margin = CGPoint(x: 2, y: start.y)
        await renderer.drawStroke(from: margin, to: end, in: .highlightYellow)
        let fromMargin = try #require(await renderer.drawnPassage()).anchor.quote.exact

        await renderer.removeStroke()
        #expect(await renderer.drawnPassage() == nil)
        await renderer.close()
        #expect(afterGap.hasPrefix("paragraph"))
        #expect(nearest.quote.exact == forward.quote.exact.replacingOccurrences(of: "1.", with: "2."))
        #expect(nearest.startOffset != forward.startOffset)
        #expect(fromMargin.hasPrefix("Fixture") && fromMargin.hasSuffix(forward.quote.exact))

        #expect(forward == backward)
        #expect(forward.quote.exact.count > 5)
        #expect(!forward.quote.exact.hasPrefix(" ") && !forward.quote.exact.hasSuffix(" "))
        #expect(forward.quote.exact.split(whereSeparator: \.isWhitespace).allSatisfy { words.contains(String($0)) })
    }

    private var epubFixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/minimal.epub")
    }

    private var paginationFixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/pagination.epub")
    }

    private func browserNumber(_ expression: String, in webView: WKWebView) async throws -> Double {
        try await withCheckedThrowingContinuation { continuation in
            webView.evaluateJavaScript(expression) { result, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if let number = result as? NSNumber {
                    continuation.resume(returning: number.doubleValue)
                } else {
                    continuation.resume(throwing: EpubWebRendererTestError.expectedNumber)
                }
            }
        }
    }
}

private enum EpubWebRendererTestError: Error {
    case expectedNumber
}
