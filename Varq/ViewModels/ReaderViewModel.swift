import Foundation
import Observation
import SwiftData
#if os(iOS)
import UIKit
#endif

enum ReaderOpenState: Equatable {
    case opening
    case open
    /// Touch ID was cancelled, so there is nothing to show and nothing went wrong.
    case cancelled
    case failed(String)
}

struct GeneratedReadingAidResult: Identifiable, Equatable {
    let id = UUID()
    let kind: ReadingAidKind
    let text: String
    let noteAnchor: ReadingNoteAnchor

    /// The model is asked for plain text but still marks words as bold now and then.
    var plainText: String {
        text.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "__", with: "")
    }
}

/// A page turned by a finger that hasn't let go yet, and what to count if it stays turned.
private struct HeldTurn {
    let direction: PageTurnDirection
    let progress: Double
    let secondsOnPage: TimeInterval
}

/// Where the page under the finger is, before the book is there for good.
private struct HeldPage {
    let locator: BookLocator?
    let position: ReaderPagePosition?
    let progress: Double
}

private struct ReadingAidError: Error {
    let message: String
}

@MainActor
@Observable
final class ReaderViewModel: PageTurning {
    private let renderer: any BookRenderer
    private let book: Book
    private let bookURL: URL
    private let privateBookSessionService: PrivateBookSessionService
    private let aiAssistantService: AIAssistantService
    private let visiblePageOCRService: VisiblePageOCRService
    private let readingSessionService = ReadingSessionService()
    private let readingGoalService = ReadingGoalService()
    private let intelligenceConsentService: ReadingIntelligenceConsentService
    private var pendingReadingAidKind: ReadingAidKind?
    private var modelContext: ModelContext?
    private var pace = ReadingPace()
    private var pageShownAt = Date.now
    private var lastTurn: Task<Bool, Never>?
    private var heldTurn: HeldTurn?
    /// Goes up with every page the reader turns.
    private(set) var pagesTurned = 0

    private(set) var openState = ReaderOpenState.opening
    private(set) var currentLocator: BookLocator?
    private(set) var tableOfContents: [ReaderTableOfContentsEntry] = []
    private(set) var readingAppearance: ReadingAppearance
    private(set) var noteEditorState: NoteEditorState?
    private(set) var generatedReadingAid: GeneratedReadingAidResult?
    private(set) var intelligenceUnavailableReason: AIAssistantUnavailableReason?
    private(set) var isPrivateBookIntelligenceConsentPresented = false
    private(set) var isGeneratingReadingAid = false
    private(set) var readingAidInProgress: ReadingAidKind?
    /// Why the last reading aid produced nothing, shown in the assistant panel.
    private(set) var assistantMessage: String?
    private(set) var errorMessage: String? {
        didSet { if errorMessage == nil { failedAction = nil } }
    }
    private var failedAction: (() async -> Void)?
    /// Text picked on the page that can be highlighted, noted, copied or explained.
    private(set) var selection: ReaderSelection?
    private(set) var annotations = ReaderAnnotations()
    /// The highlight on the page whose choices are showing.
    private(set) var pickedHighlight: PickedHighlight?
    var pickedAnnotation: ReaderAnnotation? {
        pickedHighlight.flatMap { picked in annotations.highlights.first { $0.highlight?.id == picked.id } }
    }
    /// What the bar over the page belongs to: selected text, or a highlight.
    var markedBounds: CGRect? { selection?.bounds ?? (pickedAnnotation == nil ? nil : pickedHighlight?.bounds) }
    let ink: ReaderInk
    let notebook: ReaderNotebook
    let bookmarks: ReaderBookmarks
    private let pencilStrokes = PencilStrokeQueue()
    /// Pictures in this chapter that couldn't be shown, until the reader dismisses the notice.
    private(set) var missingImageCount = 0
    private var dismissedImagesSpineIndex: Int?
    /// How far in from the edge the text starts, so page furniture lines up with it.
    private(set) var pageInset: CGFloat = 0
    private var heldPage: HeldPage?
    @ObservationIgnored private var pageMarks: Task<Void, Never>?
    private var isDrawingHighlight = false
    /// The Pencil keeps using the color picked last.
    private(set) var lastHighlightColor = HighlightColorTag.highlightYellow
    /// Goes up each time the Go to page command wants the page field.
    private(set) var pageFieldRequests = 0
    private(set) var zoom = 1.0
    /// The reader picked a size, so the page no longer follows the window.
    private(set) var isZoomedByHand = false
    var rendererView: PlatformView { renderer.view }
    var supportsComicControls: Bool { renderer.supportedFormat == .cbz }
    var supportsEpubLayoutControls: Bool { renderer.supportedFormat == .epub }
    /// Comics have no page tone of their own, so only the app's look turns them gray.
    var isEink: Bool { supportsComicControls ? readingAppearance.isAppEink : readingAppearance.isEink }
    var isOnDarkGround: Bool { supportsComicControls ? !isEink : readingAppearance.palette.isDark }
    var readsRightToLeft: Bool { supportsComicControls && readingAppearance.comicReadingDirection == .rightToLeft }
    /// EPUB pages come and go with the text size, so only fixed pages can be counted on.
    var fixedPageCount: Int? { supportsEpubLayoutControls ? nil : pagePosition?.pageCount }
    /// False when the page may be wider than the window and swiping has to scroll it.
    var canSwipePages: Bool {
        supportsComicControls ? readingAppearance.comicPageFit != .actualSize : !isZoomedByHand
    }
    var supportsPageColumn: Bool { renderer.supportedFormat == .pdf }
    var supportsTextHighlights: Bool { renderer is any TextSelectionProviding }
    var supportsVisiblePageExplanation: Bool { renderer is any VisiblePageProviding || renderer is any VisibleTextProviding }
    var supportsChapterRecap: Bool { renderer is any ChapterTextProviding }
    var canRetry: Bool { failedAction != nil }
    private(set) var pagePosition: ReaderPagePosition?
    private(set) var progress = 0.0
    var bookTitle: String { book.title }
    /// The contents entry the current page belongs to.
    var currentChapterTitle: String? { currentContentsEntry?.title }
    var timeLeftLabel: String? { timeLeftLabel(at: progress) }
    var progressLabel: String { progressLabel(at: progress) }
    private func timeLeftLabel(at progress: Double) -> String? {
        pace.timeLeft(at: progress).map { ReadingDurationText.estimate(for: $0) + " left" }
    }
    private func progressLabel(at progress: Double) -> String {
        ["\(Int((progress * 100).rounded(.down)))%", timeLeftLabel(at: progress)].compactMap { $0 }.joined(separator: " · ")
    }
    /// The words and numbers around the page on screen, also while a finger is still holding it.
    var furniture: PageFurniture {
        let locator = heldPage?.locator ?? currentLocator
        let position = heldPage.map(\.position) ?? pagePosition
        let progress = heldPage?.progress ?? progress
        return PageFurniture(
            title: bookTitle, chapter: locator.flatMap { chapter(at: $0, page: contentsPage(of: position))?.title }, isMarked: bookmarks.isPageMarked,
            pageLabel: position?.label, progress: progress, progressLabel: progressLabel(at: progress)
        )
    }
    /// A numbered page of an EPUB can go on past the screen, and a chapter that starts there hasn't been reached yet.
    private func contentsPage(of position: ReaderPagePosition?) -> Int? {
        supportsEpubLayoutControls ? position?.firstPage : position?.lastPage
    }
    var currentContentsEntry: ReaderTableOfContentsEntry? {
        guard let page = contentsPage(of: pagePosition) else { return nil }
        return tableOfContents.last { ($0.page ?? .max) <= page && $0.locator.spineIndex <= (currentLocator?.spineIndex ?? 0) }
    }
    /// The chapter a place belongs to, ignoring the sections inside it.
    func chapter(at locator: BookLocator, page: Int?) -> ReaderTableOfContentsEntry? {
        chapter(spineIndex: locator.spineIndex, page: page)
    }
    private func chapter(spineIndex: Int, page: Int?) -> ReaderTableOfContentsEntry? {
        tableOfContents.last { entry in
            guard entry.depth == 0 else { return false }
            if entry.locator.spineIndex != spineIndex { return entry.locator.spineIndex < spineIndex }
            return (entry.page ?? 0) <= (page ?? .max)
        }
    }
    var currentChapter: ReaderTableOfContentsEntry? {
        currentLocator.flatMap { chapter(at: $0, page: contentsPage(of: pagePosition)) }
    }
    func isOnPage(_ annotation: ReaderAnnotation) -> Bool { annotation.page.map(isShowing(page:)) ?? false }
    func isShowing(page: Int) -> Bool {
        pagePosition.map { ($0.firstPage...$0.lastPage).contains(page) } ?? false
    }

    convenience init(book: Book, bookURL: URL, renderer: some BookRenderer, keyCache: PrivateBookKeyCache? = nil) {
        self.init(
            book: book,
            bookURL: bookURL,
            renderer: renderer,
            settingsStore: UserDefaultsAppSettingsStore(),
            privateBookSessionService: PrivateBookSessionService(keyCache: keyCache),
            aiAssistantService: AIAssistantService(),
            visiblePageOCRService: VisiblePageOCRService(),
            intelligenceConsentService: ReadingIntelligenceConsentService()
        )
    }

    convenience init(
        book: Book,
        bookURL: URL,
        renderer: some BookRenderer,
        settingsStore: any AppSettingsStoring,
        privateBookSessionService: PrivateBookSessionService,
        aiAssistantService: AIAssistantService = AIAssistantService(),
        visiblePageOCRService: VisiblePageOCRService = VisiblePageOCRService(),
        intelligenceConsentService: ReadingIntelligenceConsentService? = nil
    ) {
        self.init(
            book: book,
            bookURL: bookURL,
            renderer: renderer,
            initialReadingAppearance: settingsStore.load().defaultReadingAppearance,
            privateBookSessionService: privateBookSessionService,
            aiAssistantService: aiAssistantService,
            visiblePageOCRService: visiblePageOCRService,
            intelligenceConsentService: intelligenceConsentService ?? ReadingIntelligenceConsentService()
        )
    }

    init(
        book: Book,
        bookURL: URL,
        renderer: some BookRenderer,
        initialReadingAppearance: ReadingAppearance,
        privateBookSessionService: PrivateBookSessionService,
        aiAssistantService: AIAssistantService = AIAssistantService(),
        visiblePageOCRService: VisiblePageOCRService = VisiblePageOCRService(),
        intelligenceConsentService: ReadingIntelligenceConsentService? = nil
    ) {
        self.book = book
        self.bookURL = bookURL
        self.renderer = renderer
        ink = ReaderInk(book: book, provider: renderer as? any InkPageProviding)
        notebook = ReaderNotebook(book: book)
        bookmarks = ReaderBookmarks(book: book, provider: renderer as? any PagePlaceProviding)
        self.readingAppearance = Self.savedAppearance(for: book) ?? initialReadingAppearance
        self.privateBookSessionService = privateBookSessionService
        self.aiAssistantService = aiAssistantService
        self.visiblePageOCRService = visiblePageOCRService
        self.intelligenceConsentService = intelligenceConsentService ?? ReadingIntelligenceConsentService()

        if let interactionRenderer = renderer as? any ReaderAnnotationInteractionProviding {
            interactionRenderer.setAnnotationActionHandler { [weak self] action in
                self?.handleAnnotationAction(action)
            }
            interactionRenderer.setNoteActivationHandler { [weak self] noteID in
                self?.openNote(id: noteID)
            }
        }
        (renderer as? any TextSelectionProviding)?.setSelectionHandler { [weak self] selection in
            guard let self, !isDrawingHighlight else { return }
            self.selection = selection
            if selection != nil { pickedHighlight = nil }
        }
        (renderer as? any PageZoomProviding)?.setZoomHandler { [weak self] zoom in
            self?.zoom = zoom
            self?.isZoomedByHand = true
            self?.pickedHighlight = nil
        }
    }

    /// Saving the place moves the book to the front of the shelf. That waits while the cover is still
    /// on its way from there, or the shelf would rearrange itself behind it.
    var isSavingHeld = false {
        didSet { if oldValue, !isSavingHeld { persistCurrentLocator() } }
    }

    func configurePersistence(using modelContext: ModelContext) {
        self.modelContext = modelContext
        ink.configurePersistence(using: modelContext)
        notebook.configurePersistence(using: modelContext)
        bookmarks.configurePersistence(using: modelContext)
    }

    func open(at locator: BookLocator? = nil) async {
        openState = .opening
        do {
            let initialLocator = locator ?? storedLocator()
            let readerURL = try privateBookSessionService.readerURL(for: book, managedFileURL: bookURL)
            do {
                try await renderer.open(bookURL: readerURL, at: initialLocator)
            } catch BookRendererError.invalidLocator where initialLocator != nil {
                // The file was replaced by another edition, so the saved place means nothing in it.
                try await renderer.open(bookURL: readerURL, at: nil)
            }
            try await renderer.updateReadingAppearance(readingAppearance)
            currentLocator = renderer.currentLocator
            if let saved = book.readingProgress {
                pace = ReadingPace(secondsRead: saved.secondsRead ?? 0, progressRead: saved.progressRead ?? 0)
            }
            pageShownAt = .now
            readingSessionService.begin()
            persistCurrentLocator()
            await renderer.renderHighlights(book.highlights)
            await renderer.renderNotes(book.notes)
            errorMessage = nil
            openState = .open
            await loadTableOfContents()
            reloadAnnotations()
            await refreshPageMarks()
        } catch PrivateBookKeyStoreError.authenticationCancelled {
            openState = .cancelled
        } catch {
            openState = .failed(error.localizedDescription)
            errorMessage = error.localizedDescription
        }
    }

    func loadTableOfContents() async {
        guard let contentsProvider = renderer as? any TableOfContentsProviding else {
            return
        }
        do {
            tableOfContents = try await contentsProvider.tableOfContents()
            if openState == .open { persistCurrentLocator() }
        } catch {
            fail("Varq couldn't load this book's contents.") { [weak self] in
                await self?.loadTableOfContents()
                self?.reloadAnnotations()
            }
        }
    }

    func navigateToTableOfContentsEntry(_ entry: ReaderTableOfContentsEntry) async {
        do {
            guard let contentsProvider = renderer as? any TableOfContentsProviding else { return }
            hidePageMarks()
            defer { pageMarks = Task { await refreshPageMarks() } }
            try await contentsProvider.go(to: entry)
            currentLocator = renderer.currentLocator
            persistCurrentLocator()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: What is kept on the page

    private func hidePageMarks() {
        ink.hide()
        bookmarks.hide()
    }

    private func refreshPageMarks() async {
        await ink.refresh()
        await bookmarks.refresh()
    }

    func toggleBookmark() async {
        do {
            let text = try? await (renderer as? any VisibleTextProviding)?.visibleText()
            try await bookmarks.toggle(pageText: text)
        } catch {
            fail("Varq couldn't change this bookmark.") { [weak self] in await self?.toggleBookmark() }
        }
    }

    func deleteBookmark(_ bookmark: Bookmark) {
        do {
            try bookmarks.delete(bookmark)
        } catch {
            errorMessage = "Varq couldn't delete that bookmark."
        }
    }

    func requestPageField() { pageFieldRequests += 1 }

    /// Opens a page by number, for formats with fixed pages.
    func goToPage(_ number: Int) async {
        guard let pagePosition else { return }
        let index = min(max(number, 1), pagePosition.pageCount) - 1
        _ = await navigate {
            try await renderer.go(to: BookLocator(format: renderer.supportedFormat, spineIndex: index, progression: 0))
            return true
        }
    }

    /// Opens the page something was kept on.
    func show(spineIndex: Int, textOffset: Int) async {
        _ = await navigate {
            try await (renderer as? any PagePlaceProviding)?.go(toSpineIndex: spineIndex, textOffset: textOffset)
            return true
        }
    }

    func place(spineIndex: Int, textOffset: Int) -> (page: Int?, chapter: String?) {
        let page = (renderer as? any PagePlaceProviding)?.pageNumber(spineIndex: spineIndex, textOffset: textOffset)
        return (page, chapter(spineIndex: spineIndex, page: page)?.title)
    }

    /// Quick swipes wait for the page before them. Two turns at once could cancel a chapter that was still loading.
    private func inTurn(_ turn: @escaping () async -> Bool) async -> Bool {
        let previous = lastTurn
        let next = Task {
            _ = await previous?.value
            return await turn()
        }
        lastTurn = next
        return await next.value
    }

    func goForward() async -> Bool { await inTurn { [self] in await showNextPage() } }

    private func showNextPage() async -> Bool {
        let start = renderer.readingProgressFraction
        let secondsOnPage = Date.now.timeIntervalSince(pageShownAt)
        return await navigate {
            guard try await renderer.goForward() else { return false }
            pace.turnedPage(after: secondsOnPage, progress: renderer.readingProgressFraction - start)
            pagesTurned += 1
            return true
        }
    }

    func goBackward() async -> Bool {
        await inTurn { [self] in
            await navigate {
                guard try await renderer.goBackward() else { return false }
                pagesTurned += 1
                return true
            }
        }
    }

    /// Nothing is saved or counted until the finger lets go.
    func holdTurn(_ direction: PageTurnDirection) async -> Bool {
        await inTurn { [self] in
            if selection != nil { await clearSelection() }
            pickedHighlight = nil
            let start = renderer.readingProgressFraction
            let secondsOnPage = Date.now.timeIntervalSince(pageShownAt)
            hidePageMarks()
            do {
                if try await step(direction) {
                    heldTurn = HeldTurn(direction: direction, progress: start, secondsOnPage: secondsOnPage)
                    heldPage = HeldPage(locator: renderer.currentLocator, position: renderer.pagePosition, progress: renderer.readingProgressFraction)
                    await renderer.renderNotes(book.notes)
                    await refreshPageMarks()
                    return true
                }
            } catch {
                errorMessage = error.localizedDescription
            }
            await refreshPageMarks()
            return false
        }
    }

    func endTurn(isKept: Bool) async {
        _ = await inTurn { [self] in
            guard let held = heldTurn else { return false }
            heldTurn = nil
            defer { heldPage = nil }
            return await navigate {
                guard isKept else {
                    _ = try await step(held.direction == .forward ? .backward : .forward)
                    await renderer.renderNotes(book.notes)
                    return false
                }
                if held.direction == .forward {
                    pace.turnedPage(after: held.secondsOnPage, progress: renderer.readingProgressFraction - held.progress)
                }
                pagesTurned += 1
                return true
            }
        }
    }

    private func step(_ direction: PageTurnDirection) async throws -> Bool {
        switch direction {
        case .forward: try await renderer.goForward()
        case .backward: try await renderer.goBackward()
        }
    }

    func pageFace(isNew: Bool) async -> PageFace? {
        // The writing and the bookmark on a new page take a moment to be found.
        if isNew { await pageMarks?.value }
        let drawn = isNew ? (renderer as? any PagePicturing)?.drawnPage() : nil
        let captured = drawn == nil ? await PageSnapshot.capture(renderer.view, isNew: isNew) : nil
        guard var image = drawn ?? captured else { return nil }
        #if os(iOS)
        image = ink.drawn(on: image, size: renderer.view.bounds.size, isDarkPage: isInkOnDarkPage)
        #endif
        let pages = (renderer as? any InkPageProviding)?.inkFrames ?? []
        return PageFace(image: image, paper: supportsEpubLayoutControls ? [] : pages, isSpread: pages.count == 2, furniture: furniture)
    }

    /// PDFs and comics keep their own paper on every tone.
    var isInkOnDarkPage: Bool { supportsEpubLayoutControls && readingAppearance.palette.isDark }

    func startWriting() async {
        await clearSelection()
        pickedHighlight = nil
        await ink.startWriting()
    }

    /// The new page remembers which page of the book it was added from.
    func addNotePage() async {
        ink.stopWriting()
        let place = await (renderer as? any PagePlaceProviding)?.placesOnScreen().first
        notebook.addPage(spineIndex: place?.spineIndex ?? currentLocator?.spineIndex ?? 0, textOffset: place?.start ?? 0)
    }

    func updateReaderViewport() async {
        do {
            try await renderer.updateViewport()
            currentLocator = renderer.currentLocator
            persistCurrentLocator()
            await renderer.renderHighlights(book.highlights)
            await renderer.renderNotes(book.notes)
            await refreshSelection()
            errorMessage = nil
        } catch {
            fail(error.localizedDescription) { [weak self] in await self?.updateReaderViewport() }
        }
    }

    /// Text that is still selected has moved with the new layout.
    private func refreshSelection() async {
        pickedHighlight = nil
        await refreshPageMarks()
        guard selection != nil else { return }
        selection = try? await (renderer as? any TextSelectionProviding)?.currentSelection()
    }

    func setEpubPageLayout(_ pageLayout: EpubPageLayout) async {
        var appearance = readingAppearance
        appearance.epubPageLayout = pageLayout
        await updateReadingAppearance(appearance)
    }

    func setComicReadingDirection(_ readingDirection: ComicReadingDirection) async {
        var appearance = readingAppearance
        appearance.comicReadingDirection = readingDirection
        await updateReadingAppearance(appearance)
    }

    func setComicPageLayout(_ pageLayout: ComicPageLayout) async {
        var appearance = readingAppearance
        appearance.comicPageLayout = pageLayout
        await updateReadingAppearance(appearance)
    }

    func setComicPageFit(_ pageFit: ComicPageFit) async {
        var appearance = readingAppearance
        appearance.comicPageFit = pageFit
        await updateReadingAppearance(appearance)
    }

    func setPDFPageFit(_ pageFit: PDFPageFit) async {
        var appearance = readingAppearance
        appearance.pdfPageFit = pageFit
        isZoomedByHand = false
        (renderer as? any PageZoomProviding)?.setPageFit(pageFit)
        await updateReadingAppearance(appearance)
    }

    func stepZoom(up: Bool) { setZoom(PageZoom.stepped(from: zoom, up: up)) }

    func setZoom(_ zoom: Double) {
        guard let renderer = renderer as? any PageZoomProviding else { return }
        renderer.setZoom(zoom)
        self.zoom = renderer.zoom
        isZoomedByHand = true
    }

    func thumbnail(ofPage index: Int, fitting size: CGSize) async -> PlatformImage? {
        await (renderer as? any PageThumbnailProviding)?.thumbnail(ofPage: index, fitting: size)
    }

    func setPageTone(_ pageTone: ReaderPageTone) async {
        var appearance = readingAppearance
        appearance.pageTone = pageTone
        await updateReadingAppearance(appearance)
    }

    func setFontFamily(_ fontFamily: ReadingFontFamily) async {
        var appearance = readingAppearance
        appearance.fontFamily = fontFamily
        await updateReadingAppearance(appearance)
    }

    func setFontSize(_ fontSize: Double) async {
        var appearance = readingAppearance
        appearance.fontSize = min(max(fontSize, ReadingAppearance.minimumFontSize), ReadingAppearance.maximumFontSize)
        await updateReadingAppearance(appearance)
    }

    func setLineSpacing(_ lineSpacing: ReadingLineSpacing) async {
        var appearance = readingAppearance
        appearance.lineHeight = lineSpacing.lineHeight
        await updateReadingAppearance(appearance)
    }

    /// Follows the app's look without counting as a change to this book. PDFs have no page tones of their own,
    /// so what surrounds their pages turns light and dark with the app.
    func followAppearance(isDark: Bool, nightStyle: VarqDarkTheme, isEink: Bool = false) async {
        var appearance = readingAppearance
        appearance.nightStyle = nightStyle
        appearance.isAppEink = isEink
        if renderer.supportedFormat == .pdf { appearance.pageTone = isDark ? .dark : .light }
        guard appearance != readingAppearance else { return }
        guard openState == .open else {
            readingAppearance = appearance
            return
        }
        await updateReadingAppearance(appearance, savesToBook: false)
    }

    func setComicCoverOnItsOwn(_ coverOnItsOwn: Bool) async {
        var appearance = readingAppearance
        appearance.comicCoverOnItsOwn = coverOnItsOwn
        await updateReadingAppearance(appearance)
    }

    func setHorizontalMargin(_ horizontalMargin: Double) async {
        var appearance = readingAppearance
        appearance.horizontalMargin = min(
            max(horizontalMargin, ReadingAppearance.minimumHorizontalMargin),
            ReadingAppearance.maximumHorizontalMargin
        )
        await updateReadingAppearance(appearance)
    }

    func createHighlight(color: HighlightColorTag) async -> Highlight? {
        do {
            guard let anchor = try await selectedAnchor() else { return nil }
            let highlight = await createHighlight(anchor: anchor, color: color)
            lastHighlightColor = color
            await clearSelection()
            return highlight
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    // MARK: The bar over marked text

    /// Highlights the selected text and keeps its choices open, or recolors the highlight they belong to.
    func mark(in color: HighlightColorTag) async {
        if let pickedAnnotation {
            await setColor(color, of: pickedAnnotation)
            lastHighlightColor = color
        } else if let bounds = selection?.bounds, let highlight = await createHighlight(color: color), VarqDevice.isTouch {
            pickedHighlight = PickedHighlight(id: highlight.id, bounds: bounds)
        }
    }

    func noteOnMarkedText() async {
        guard let pickedAnnotation else { return await beginNote() }
        pickedHighlight = nil
        editNote(of: pickedAnnotation)
    }

    func copyMarkedText() {
        guard let pickedAnnotation else { return copySelectedText() }
        copy(pickedAnnotation.quote ?? "")
        pickedHighlight = nil
    }

    /// Puts the choices for a drawn highlight away, unless another highlight's have taken their place.
    func putAwayChoices(for picked: PickedHighlight) {
        if pickedHighlight == picked { pickedHighlight = nil }
    }

    /// The reader wants to see the rest of the choices, so they no longer leave by themselves.
    func keepChoicesOpen() {
        pickedHighlight?.isJustDrawn = false
    }

    func deletePickedHighlight() async {
        guard let highlight = pickedAnnotation?.highlight else { return }
        pickedHighlight = nil
        _ = await deleteHighlight(highlight)
    }

    /// A note on the selected text, or on the page when nothing is selected.
    func beginNote() async {
        guard let anchor = try? await selectedAnchor() else { return beginPageNote() }
        await clearSelection()
        beginNote(on: anchor)
    }

    // MARK: Touch

    /// True when the tap landed on something of the page's own, or only put a selection away.
    func handlesTap(at point: CGPoint) async -> Bool {
        if selection != nil {
            await clearSelection()
            return true
        }
        // Holding a word selects it, and lifting the finger afterwards counts as a tap.
        if await hasSelectedText() { return true }
        let wasPicked = pickedHighlight != nil
        pickedHighlight = nil
        if await (renderer as? any TapTargetProviding)?.hasTapTarget(at: point) == true { return true }
        pickedHighlight = await (renderer as? any HighlightHitTesting)?.highlight(at: point)
        return wasPicked || pickedHighlight != nil
    }

    /// A finger dragging the end of a selection moves sideways too, and must not turn the page.
    func hasSelectedText() async -> Bool {
        if selection != nil { return true }
        return (try? await (renderer as? any TextSelectionProviding)?.currentSelection()) != nil
    }

    /// Follows the Pencil along a line, and highlights what it passed over once it's lifted.
    func follow(_ stroke: PencilStroke) async {
        await pencilStrokes.add(stroke.straightened) { await drawHighlight(along: $0) }
    }

    private func drawHighlight(along stroke: PencilStroke) async {
        guard let renderer = renderer as? any TextStrokeDrawing else { return }
        isDrawingHighlight = true
        if selection != nil { await clearSelection() }
        pickedHighlight = nil
        await renderer.drawStroke(from: stroke.start, to: stroke.end, in: lastHighlightColor)
        guard stroke.isFinished else { return }
        defer { isDrawingHighlight = false }
        guard let drawn = await renderer.drawnPassage() else { return await renderer.removeStroke() }
        // Going over a highlight again picks it instead of laying a second one on top.
        let existing = annotations.highlights.first { annotation in
            annotation.anchor.textSelection?.contains(drawn.anchor) == true
        }?.highlight
        let created = existing == nil ? await createHighlight(anchor: drawn.anchor, color: lastHighlightColor) : nil
        if created == nil { await renderer.removeStroke() }
        if let highlight = existing ?? created { pickedHighlight = PickedHighlight(id: highlight.id, bounds: drawn.bounds, isJustDrawn: true) }
    }

    func copySelectedText() {
        if let text = selection?.anchor.quote.exact { copy(text) }
        selection = nil
    }

    func copy(_ text: String) {
        SystemPasteboard.copy(text)
    }

    func clearSelection() async {
        selection = nil
        await (renderer as? any TextSelectionProviding)?.clearSelection()
    }

    private func selectedAnchor() async throws -> TextHighlightAnchor? {
        if let selection { return selection.anchor }
        if let picked = pickedAnnotation?.anchor.textSelection { return picked }
        return try await (renderer as? any TextSelectionProviding)?.selectedTextHighlightAnchor()
    }

    var localIntelligenceAvailability: AIAssistantAvailability {
        aiAssistantService.availability
    }

    func requestReadingAid(_ kind: ReadingAidKind) async {
        guard case .allowed = intelligenceConsentService.access(for: book) else {
            pendingReadingAidKind = kind
            isPrivateBookIntelligenceConsentPresented = true
            return
        }
        await generateReadingAid(kind)
    }

    func grantPrivateBookIntelligenceConsent() async {
        guard let pendingReadingAidKind else { return }
        self.pendingReadingAidKind = nil
        isPrivateBookIntelligenceConsentPresented = false
        intelligenceConsentService.grantLocalIntelligenceConsent(for: book)
        await generateReadingAid(pendingReadingAidKind)
    }

    func cancelPrivateBookIntelligenceConsent() {
        pendingReadingAidKind = nil
        isPrivateBookIntelligenceConsentPresented = false
    }

    func saveGeneratedReadingAidAsNote() {
        guard let generatedReadingAid else {
            return
        }
        noteEditorState = NoteEditorState(
            anchor: generatedReadingAid.noteAnchor,
            initialBody: generatedReadingAid.plainText
        )
        self.generatedReadingAid = nil
    }

    func beginPageNote() {
        guard let locator = renderer.currentLocator else {
            return
        }
        noteEditorState = NoteEditorState(anchor: ReadingNoteAnchor(pageLocator: locator))
    }

    private func beginNote(on anchor: TextHighlightAnchor) {
        let color = annotations.highlights.first { $0.anchor.textSelection == anchor }?.color
        noteEditorState = NoteEditorState(anchor: ReadingNoteAnchor(textSelection: anchor), color: color ?? .highlightYellow)
    }

    /// Opens the note on a highlight, or starts one.
    func editNote(of annotation: ReaderAnnotation) {
        if let note = annotation.note {
            noteEditorState = NoteEditorState(note: note, anchor: annotation.anchor)
        } else {
            noteEditorState = NoteEditorState(
                anchor: annotation.anchor, initialBody: annotation.noteText ?? "", color: annotation.color,
                highlightWithNote: annotation.noteText == nil ? nil : annotation.highlight
            )
        }
    }

    func deleteEditedNote() async {
        guard let state = noteEditorState else { return }
        if let note = state.existingNote { return await deleteNote(note) }
        guard let modelContext, let highlight = state.highlightWithNote else { return }
        do {
            highlight.note = nil
            try modelContext.save()
            noteEditorState = nil
            reloadAnnotations()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func setColor(_ color: HighlightColorTag, of annotation: ReaderAnnotation) async {
        guard let modelContext else { return }
        do {
            annotation.highlight?.colorTag = color.rawValue
            annotation.note?.colorTag = color.rawValue
            try modelContext.save()
            reloadAnnotations()
            await renderer.renderHighlights(book.highlights)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func saveNote(body: String, color: HighlightColorTag) async {
        guard let noteEditorState,
              let modelContext else {
            return
        }
        let trimmedBody = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedBody.isEmpty else {
            errorMessage = "A note cannot be empty."
            return
        }

        do {
            if let note = noteEditorState.existingNote {
                note.body = trimmedBody
                note.colorTag = color.rawValue
                note.dateModified = .now
            } else {
                let note = ReadingNote(
                    anchorData: try JSONEncoder().encode(noteEditorState.anchor),
                    selectedText: noteEditorState.selectedText,
                    body: trimmedBody,
                    colorTag: color.rawValue,
                    book: book
                )
                modelContext.insert(note)
            }
            try colorPassage(of: noteEditorState, color, in: modelContext)
            try modelContext.save()
            self.noteEditorState = nil
            reloadAnnotations()
            await renderer.renderHighlights(book.highlights)
            await renderer.renderNotes(book.notes)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// A note about a passage marks the passage too, in the note's colour.
    private func colorPassage(of state: NoteEditorState, _ color: HighlightColorTag, in modelContext: ModelContext) throws {
        guard let anchor = state.anchor.textSelection else { return }
        state.highlightWithNote?.note = nil
        if let highlight = annotations.highlights.first(where: { $0.anchor.textSelection?.overlaps(anchor) == true })?.highlight {
            highlight.colorTag = color.rawValue
        } else if state.existingNote == nil {
            modelContext.insert(Highlight(
                locatorData: try JSONEncoder().encode(anchor), selectedText: anchor.quote.exact, colorTag: color.rawValue, book: book
            ))
        }
    }

    /// Where a note belongs, for the heading over it.
    func place(of anchor: ReadingNoteAnchor) -> (page: Int?, chapter: String?) {
        let page = pageNumber(of: anchor)
        return (page, chapter(at: anchor.locator, page: page)?.title)
    }

    private func pageNumber(of anchor: ReadingNoteAnchor) -> Int? {
        anchor.textSelection.map(renderer.pageNumber(for:)) ?? renderer.pageNumber(for: anchor.locator)
    }

    func cancelNoteEditing() {
        noteEditorState = nil
    }

    func deleteNote(_ note: ReadingNote) async {
        guard let modelContext else {
            return
        }
        let remainingNotes = book.notes.filter { $0.id != note.id }
        do {
            modelContext.delete(note)
            try modelContext.save()
            noteEditorState = nil
            reloadAnnotations(notes: remainingNotes)
            await renderer.renderNotes(remainingNotes)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteHighlight(_ highlight: Highlight) async -> Bool {
        guard let modelContext else {
            return false
        }
        let remainingHighlights = book.highlights.filter { $0.id != highlight.id }
        do {
            modelContext.delete(highlight)
            try modelContext.save()
            reloadAnnotations(highlights: remainingHighlights)
            await renderer.renderHighlights(remainingHighlights)
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func reloadAnnotations(highlights: [Highlight]? = nil, notes: [ReadingNote]? = nil) {
        annotations = ReaderAnnotations(
            highlights: highlights ?? book.highlights,
            notes: notes ?? book.notes,
            page: { [weak self] in self?.pageNumber(of: $0) },
            chapter: { [weak self] locator, page in self?.chapter(at: locator, page: page) }
        )
    }

    func navigate(to annotation: ReaderAnnotation) async {
        selection = nil
        pickedHighlight = nil
        hidePageMarks()
        defer { pageMarks = Task { await refreshPageMarks() } }
        do {
            if let anchor = annotation.anchor.textSelection {
                try await renderer.navigate(to: anchor)
            } else {
                try await renderer.go(to: annotation.anchor.locator)
            }
            currentLocator = renderer.currentLocator
            persistCurrentLocator()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func dismissError() { errorMessage = nil }

    func retry() async {
        let action = failedAction
        errorMessage = nil
        await action?()
    }

    private func fail(_ message: String, retry action: @escaping () async -> Void) {
        errorMessage = message
        failedAction = action
    }

    func dismissMissingImages() {
        dismissedImagesSpineIndex = currentLocator?.spineIndex
        missingImageCount = 0
    }

    func reloadPage() async {
        guard let currentLocator else { return }
        dismissedImagesSpineIndex = nil
        _ = await navigate {
            try await renderer.go(to: currentLocator)
            return true
        }
    }

    func close() async {
        noteEditorState = nil
        selection = nil
        isSavingHeld = false
        persistCurrentLocator()
        let sessionSeconds = readingSessionService.end()
        readingGoalService.record(seconds: sessionSeconds)
        await renderer.close()
        do {
            try privateBookSessionService.closeSession()
        } catch {
            errorMessage = error.localizedDescription
        }
        currentLocator = nil
    }

    private func generateReadingAid(_ kind: ReadingAidKind) async {
        guard !isGeneratingReadingAid else { return }
        assistantMessage = nil
        if case let .unavailable(reason) = localIntelligenceAvailability {
            intelligenceUnavailableReason = reason
            return
        }
        intelligenceUnavailableReason = nil
        generatedReadingAid = nil
        isGeneratingReadingAid = true
        readingAidInProgress = kind
        defer {
            isGeneratingReadingAid = false
            readingAidInProgress = nil
        }
        do {
            generatedReadingAid = try await readingAid(kind)
        } catch let AIAssistantServiceError.unavailable(reason) {
            intelligenceUnavailableReason = reason
        } catch let error as ReadingAidError {
            assistantMessage = error.message
        } catch is VisiblePageOCRError {
            assistantMessage = "There's no readable text on this page."
        } catch BoundedReadingContextError.exceedsMaximumLength {
            assistantMessage = "That passage is too long. Select a shorter one."
        } catch {
            assistantMessage = "That didn't work. Try again."
        }
    }

    private func readingAid(_ kind: ReadingAidKind) async throws -> GeneratedReadingAidResult {
        let aid: GeneratedReadingAid
        let anchor: ReadingNoteAnchor
        switch kind {
        case .chapterRecap:
            anchor = try currentPageAnchor()
            guard let text = try await (renderer as? any ChapterTextProviding)?.currentChapterText() else {
                throw ReadingAidError(message: "Varq couldn't read this chapter.")
            }
            aid = try await aiAssistantService.generateChapterRecap(from: text)
        case .visiblePageExplanation:
            anchor = try currentPageAnchor()
            aid = try await aiAssistantService.generateVisiblePageExplanation(using: visiblePageContext())
        case .explain, .simplify, .summarize, .discussionQuestions:
            guard let selected = try await selectedAnchor() else {
                throw ReadingAidError(message: "Select some text on the page first.")
            }
            anchor = ReadingNoteAnchor(textSelection: selected)
            aid = try await aiAssistantService.generate(kind, using: BoundedReadingContext(selectedText: selected.quote.exact))
        }
        return GeneratedReadingAidResult(kind: kind, text: aid.text, noteAnchor: anchor)
    }

    private func currentPageAnchor() throws -> ReadingNoteAnchor {
        guard let locator = renderer.currentLocator else { throw ReadingAidError(message: "Open a page first.") }
        return ReadingNoteAnchor(pageLocator: locator)
    }

    private func visiblePageContext() async throws -> BoundedReadingContext {
        if let text = try await (renderer as? any VisibleTextProviding)?.visibleText() {
            guard let context = try? BoundedReadingContext(selectedText: text) else {
                throw ReadingAidError(message: "There's no readable text on this page.")
            }
            return context
        }
        guard let image = try (renderer as? any VisiblePageProviding)?.visiblePageImage() else {
            throw ReadingAidError(message: "Varq couldn't read this page.")
        }
        return try await visiblePageOCRService.readingContext(for: VisiblePageImage(cgImage: image))
    }

    private func updateReadingAppearance(_ appearance: ReadingAppearance, savesToBook: Bool = true) async {
        let previous = readingAppearance
        // Set first, so a second change made while the page is still reflowing builds on this one.
        readingAppearance = appearance
        do {
            try await renderer.updateReadingAppearance(appearance)
            if savesToBook { book.readingAppearanceData = try JSONEncoder().encode(appearance) }
            currentLocator = renderer.currentLocator
            persistCurrentLocator()
            await renderer.renderHighlights(book.highlights)
            await renderer.renderNotes(book.notes)
            await refreshSelection()
            errorMessage = nil
        } catch {
            if readingAppearance == appearance { readingAppearance = previous }
            errorMessage = error.localizedDescription
        }
    }

    private func navigate(_ operation: () async throws -> Bool) async -> Bool {
        selection = nil
        pickedHighlight = nil
        hidePageMarks()
        defer { pageMarks = Task { await refreshPageMarks() } }
        do {
            let didNavigate = try await operation()
            currentLocator = renderer.currentLocator
            if didNavigate {
                pageShownAt = .now
                persistCurrentLocator()
                await renderer.renderNotes(book.notes)
            }
            errorMessage = nil
            return didNavigate
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func createHighlight(
        anchor: TextHighlightAnchor,
        color: HighlightColorTag
    ) async -> Highlight? {
        guard let modelContext else {
            return nil
        }
        do {
            let highlight = Highlight(
                locatorData: try JSONEncoder().encode(anchor),
                selectedText: anchor.quote.exact,
                colorTag: color.rawValue,
                book: book
            )
            modelContext.insert(highlight)
            try modelContext.save()
            reloadAnnotations()
            await renderer.renderHighlights(book.highlights)
            errorMessage = nil
            return highlight
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    private func handleAnnotationAction(_ action: ReaderAnnotationAction) {
        switch action {
        case let .createHighlight(anchor, color):
            Task { @MainActor [weak self] in
                guard let self else {
                    return
                }
                _ = await self.createHighlight(anchor: anchor, color: color)
            }
        case let .removeHighlight(anchor):
            Task { @MainActor [weak self] in
                await self?.removeHighlight(matching: anchor)
            }
        case let .createNote(anchor):
            beginNote(on: anchor)
        case let .removeNote(anchor):
            Task { @MainActor [weak self] in
                await self?.removeNote(matching: anchor)
            }
        case let .createPageNote(locator):
            noteEditorState = NoteEditorState(anchor: ReadingNoteAnchor(pageLocator: locator))
        case let .removePageNote(locator):
            Task { @MainActor [weak self] in
                await self?.removePageNote(at: locator)
            }
        }
    }

    private func removeNote(matching selection: TextHighlightAnchor) async {
        for note in book.notes {
            guard let noteAnchor = try? JSONDecoder().decode(ReadingNoteAnchor.self, from: note.anchorData),
                  let textSelection = noteAnchor.textSelection,
                  textSelection.overlaps(selection) else {
                continue
            }
            await deleteNote(note)
            return
        }
    }

    private func removePageNote(at locator: BookLocator) async {
        for note in book.notes {
            guard let noteAnchor = try? JSONDecoder().decode(ReadingNoteAnchor.self, from: note.anchorData),
                  noteAnchor.kind == .pageLocation,
                  sameReaderLocation(noteAnchor.locator, locator) else {
                continue
            }
            await deleteNote(note)
            return
        }
    }

    private func removeHighlight(matching selection: TextHighlightAnchor) async {
        for highlight in book.highlights {
            guard let anchor = try? JSONDecoder().decode(TextHighlightAnchor.self, from: highlight.locatorData),
                  anchor.overlaps(selection) else {
                continue
            }
            _ = await deleteHighlight(highlight)
            return
        }
    }

    private func sameReaderLocation(_ first: BookLocator, _ second: BookLocator) -> Bool {
        first.isInSameResource(as: second) && abs(first.progression - second.progression) < 0.03
    }

    private func openNote(id: UUID) {
        guard let note = book.notes.first(where: { $0.id == id }),
              let anchor = try? JSONDecoder().decode(ReadingNoteAnchor.self, from: note.anchorData) else {
            return
        }
        noteEditorState = NoteEditorState(note: note, anchor: anchor)
    }

    private static func savedAppearance(for book: Book) -> ReadingAppearance? {
        book.readingAppearanceData.flatMap { try? JSONDecoder().decode(ReadingAppearance.self, from: $0) }
    }

    private func storedLocator() -> BookLocator? {
        guard let locatorData = book.readingProgress?.locatorData,
              let locator = try? JSONDecoder().decode(BookLocator.self, from: locatorData),
              locator.format == renderer.supportedFormat else {
            return nil
        }
        return locator
    }

    private func persistCurrentLocator() {
        pagePosition = renderer.pagePosition
        progress = max(0, min(1, renderer.readingProgressFraction))
        pageInset = renderer.pageInset
        zoom = (renderer as? any PageZoomProviding)?.zoom ?? 1
        missingImageCount = currentLocator?.spineIndex == dismissedImagesSpineIndex ? 0 : renderer.missingImageCount
        guard !isSavingHeld, let currentLocator, let modelContext else {
            return
        }

        do {
            let locatorData = try JSONEncoder().encode(currentLocator)
            let readingProgress: ReadingProgress
            if let saved = book.readingProgress {
                readingProgress = saved
            } else {
                readingProgress = ReadingProgress(locatorData: locatorData, book: book)
                modelContext.insert(readingProgress)
            }
            readingProgress.locatorData = locatorData
            readingProgress.lastReadDate = .now
            readingProgress.percentComplete = progress
            readingProgress.currentPage = pagePosition?.firstPage
            readingProgress.pageCount = pagePosition?.pageCount
            if let currentChapterTitle { readingProgress.chapterTitle = currentChapterTitle }
            readingProgress.secondsRead = pace.secondsRead
            readingProgress.progressRead = pace.progressRead
            try modelContext.save()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
