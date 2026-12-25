import SwiftData
import SwiftUI

/// An open book, filling its window.
struct ReaderView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.varqDarkTheme) private var darkTheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isReaderSettled) private var isSettled
    @Environment(\.varqTextScale) private var textScale
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @State private var model: ReaderViewModel
    @State private var screen: ReaderScreen
    @State private var turner: PageTurner
    @State private var isOpeningShown = false
    private let book: Book
    private let close: () -> Void
    private let assistantCompletionService = ReadingAssistantCompletionService()

    init(
        book: Book, bookURL: URL, renderer: some BookRenderer, keyCache: PrivateBookKeyCache,
        showsContents: Bool, close: @escaping () -> Void
    ) {
        let model = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer, keyCache: keyCache)
        _model = State(initialValue: model)
        _turner = State(initialValue: PageTurner(book: model))
        _screen = State(initialValue: ReaderScreen(format: book.format, showsContents: showsContents))
        self.book = book
        self.close = close
    }

    var body: some View {
        ZStack {
            ReaderGround()
            if case let .failed(message) = model.openState {
                ReaderProblemView(title: "Varq couldn't open this book", message: Text(message)) {
                    Button("Try again") { Task { await model.open() } }.buttonStyle(VarqSunButtonStyle())
                    Button("Back to library", action: close).buttonStyle(VarqGhostButtonStyle())
                }
            } else {
                ReaderDesk(model: model, screen: screen, turner: turner, isBarShown: screen.isBarShown || isVoiceOverOn || model.ink.isWriting, close: close)
                    .disabled(isCovered || model.openState != .open)
                    .accessibilityHidden(isCovered)
                if screen.isReviewing { ReaderReview(model: model, screen: screen) }
                #if os(iOS)
                if let page = model.notebook.openPage { ReaderNotePage(model: model, page: page) }
                #endif
                if isOpeningShown, model.openState == .opening {
                    ReaderOpeningView(book: book, cancel: close)
                }
            }
        }
        .background {
            #if os(macOS)
            ReaderKeys(allowsSwipes: !screen.isReviewing && model.canSwipePages, perform: perform)
            #else
            if model.noteEditorState == nil, model.notebook.openPage == nil { ReaderKeys(isReviewing: screen.isReviewing, perform: perform) }
            #endif
        }
        .onContinuousHover { phase in
            if case let .active(point) = phase { screen.pointerMoved(to: point.y) }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { screen.width = $0 }
        .onChange(of: textScale, initial: true) { screen.textScale = textScale }
        .sheet(item: Binding(get: { model.noteEditorState }, set: { if $0 == nil { model.cancelNoteEditing() } })) { state in
            ReaderNoteSheet(model: model, state: state).readerPalette(for: model)
        }
        .alert("Use the assistant with this private book?", isPresented: Binding(
            get: { model.isPrivateBookIntelligenceConsentPresented },
            set: { if !$0 { model.cancelPrivateBookIntelligenceConsent() } }
        )) {
            Button("Not now", role: .cancel, action: model.cancelPrivateBookIntelligenceConsent)
            Button("Continue") { Task { await model.grantPrivateBookIntelligenceConsent() } }
        } message: {
            Text("Varq will read the selected text or this page on your \(VarqDevice.name). Nothing leaves the device, and this applies to this book only.")
        }
        .readerPalette(for: model)
        #if os(iOS)
        // The status bar keeps the system's colour, which can't be read on every page tone.
        .statusBarHidden(!(screen.isBarShown || model.ink.isWriting || model.notebook.openPage != nil) || isGroundDark != (colorScheme == .dark))
        #endif
        .focusedSceneValue(\.openReader, OpenReader(model: model, screen: screen, close: close))
        .task {
            model.configurePersistence(using: modelContext)
            await model.followAppearance(isDark: colorScheme == .dark, nightStyle: darkTheme)
            await model.open()
            if model.openState == .cancelled { close() }
        }
        .task {
            // A book that opens at once shouldn't flash a progress screen first.
            try? await Task.sleep(for: .milliseconds(VarqMotion.openingDelayMilliseconds))
            isOpeningShown = true
        }
        .onChange(of: isSettled, initial: true) { model.isSavingHeld = !isSettled }
        .onChange(of: colorScheme) { followAppearance() }
        // Pages turned while writing would have put the bar away the moment Done was tapped.
        .onChange(of: model.ink.isWriting) { screen.revealBar() }
        .onChange(of: darkTheme) { followAppearance() }
        .onChange(of: model.readingAidInProgress) { _, kind in if kind != nil { screen.showAssistant() } }
        .onChange(of: model.generatedReadingAid) { _, aid in
            if let aid { assistantCompletionService.announceCompletion(title: "\(aid.kind.displayName) is ready") }
        }
        .onDisappear { Task { await model.close() } }
    }

    private var isCovered: Bool { screen.isReviewing || model.notebook.openPage != nil }

    #if os(iOS)
    private var isGroundDark: Bool { model.supportsComicControls || model.readingAppearance.palette.isDark }
    #endif

    private func followAppearance() {
        Task { await model.followAppearance(isDark: colorScheme == .dark, nightStyle: darkTheme) }
    }

    private func perform(_ key: ReaderKey) -> Bool {
        guard model.openState == .open else { return false }
        if key == .escape, screen.closePopover() { return true }
        if screen.isReviewing { return performInReview(key) }
        switch key {
        case .left: screen.turn(.backward)
        case .right: screen.turn(.forward)
        case .next: screen.turn(model.readsRightToLeft ? .backward : .forward)
        case .previous: screen.turn(model.readsRightToLeft ? .forward : .backward)
        case .first, .last:
            guard let count = model.fixedPageCount else { return false }
            Task { await model.goToPage(key == .first ? 1 : count) }
        case .escape:
            if model.selection != nil { Task { await model.clearSelection() } } else { screen.revealBar() }
        case .enter, .delete, .editNote: return false
        }
        return true
    }

    private func performInReview(_ key: ReaderKey) -> Bool {
        guard let item = screen.reviewed(in: model.annotations)?.item else {
            guard key == .escape else { return false }
            screen.endReview()
            return true
        }
        switch key {
        case .left, .previous: screen.moveReview(by: -1, in: model.annotations)
        case .right, .next: screen.moveReview(by: 1, in: model.annotations)
        case .escape: screen.endReview()
        case .editNote: model.editNote(of: item)
        case .enter:
            screen.endReview()
            Task { await model.navigate(to: item) }
        case .delete: if let highlight = item.highlight { Task { _ = await model.deleteHighlight(highlight) } }
        case .first, .last: return false
        }
        return true
    }
}

private struct ReaderGround: View {
    @Environment(\.varqPalette) private var palette
    var body: some View { palette.land.preference(key: ReaderGroundKey.self, value: palette.land) }
}

/// The bar, the panels and the page between them.
private struct ReaderDesk: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isReaderSettled) private var isSettled
    let model: ReaderViewModel
    let screen: ReaderScreen
    let turner: PageTurner
    let isBarShown: Bool
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ReaderBar(title: title, close: close) { tools }
                .background(barGround)
                .opacity(isBarShown ? 1 : 0)
                .animation(reduceMotion ? nil : VarqMotion.chromeFade, value: isBarShown)
                .opacity(isSettled ? 1 : 0)
            HStack(spacing: 0) {
                if screen.isSidebarShown { ReaderSidebar(model: model, screen: screen) }
                page.frame(maxWidth: .infinity, maxHeight: .infinity)
                if screen.isAssistantShown { ReaderAssistantPanel(model: model, screen: screen) }
            }
        }
    }

    private var title: String {
        model.supportsEpubLayoutControls ? [model.bookTitle, model.currentChapter?.title].compactMap { $0 }.joined(separator: " · ") : model.bookTitle
    }

    private var barGround: Color {
        if model.supportsComicControls { return palette.sky }
        return model.supportsPageColumn ? palette.raised : palette.land
    }

    @ViewBuilder
    private var tools: some View {
        if model.ink.isWriting {
            ReaderWritingTools(model: model)
        } else if model.supportsComicControls {
            ReaderComicTools(model: model, screen: screen)
        } else {
            ReaderTextTools(model: model, screen: screen) {
                if model.supportsPageColumn {
                    ReaderPDFTools(model: model)
                } else {
                    ReaderAppearanceButton(screen: screen, model: model)
                }
            }
        }
    }

    @ViewBuilder
    private var page: some View {
        let canvas = ReaderCanvas(model: model, screen: screen, turner: turner)
        if model.supportsComicControls {
            VStack(spacing: VarqSpacing.compact) {
                canvas.padding(VarqReaderLayout.comicStagePadding)
                ReaderComicStrip(model: model)
            }
        } else if model.supportsPageColumn {
            canvas
        } else {
            let inset = max(model.pageInset, VarqReaderLayout.furnitureMinimumInset)
            VStack(spacing: 0) {
                ReaderRunningHead(model: model)
                    .padding(.horizontal, inset)
                    .padding(.bottom, VarqReaderLayout.runningHeadGap)
                    .opacity(isSettled ? 1 : 0)
                    .turnsPages(with: turner)
                canvas
                ReaderFooter(model: model)
                    .padding(.horizontal, inset)
                    .padding(.top, VarqReaderLayout.footerGap)
                    .opacity(isSettled ? 1 : 0)
                    .padding(.bottom, VarqReaderLayout.pageBottomPadding)
                    .turnsPages(with: turner)
            }
            .padding(.top, VarqReaderLayout.pageTopPadding)
        }
    }
}

private extension View {
    /// Thumbs often swipe under the text, where the renderer's view has ended.
    @ViewBuilder
    func turnsPages(with turner: PageTurner) -> some View {
        #if os(iOS)
        modifier(PageDragModifier(turner: turner))
        #else
        self
        #endif
    }
}

#if os(iOS)
private struct PageDragModifier: ViewModifier {
    let turner: PageTurner
    @State private var direction: PageTurnDirection?
    /// Goes back to false when the system takes the finger away too, which never ends the gesture.
    @GestureState private var isDown = false

    func body(content: Content) -> some View {
        content.contentShape(Rectangle()).gesture(
            DragGesture()
                .updating($isDown) { _, isDown, _ in isDown = true }
                .onChanged { drag in
                    if let direction {
                        turner.moveDrag(to: PageDrag(direction: direction, translation: drag.translation.width).distance)
                    } else if abs(drag.translation.width) > abs(drag.translation.height) {
                        direction = PageDrag.direction(of: drag.translation.width)
                        turner.beginDrag(PageDrag.direction(of: drag.translation.width))
                    }
                }
                .onEnded { drag in
                    guard let direction else { return }
                    self.direction = nil
                    turner.endDrag(isKept: PageDrag(direction: direction, translation: drag.translation.width, speed: drag.velocity.width).turnsPage)
                }
        )
        .onChange(of: isDown) {
            guard !isDown, direction != nil else { return }
            direction = nil
            turner.endDrag(isKept: false)
        }
    }
}
#endif

/// The renderer's own view, with the turning page, the selection bar and any notice over it.
private struct ReaderCanvas: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let model: ReaderViewModel
    let screen: ReaderScreen
    let turner: PageTurner

    var body: some View {
        ZStack {
            #if os(macOS)
            NativeRendererView(rendererView: model.rendererView)
            #else
            NativeRendererView(rendererView: model.rendererView, selection: model.selection?.bounds, ink: model.ink, isDarkPage: model.isInkOnDarkPage, touched: touched)
            #endif
            if let outgoingPage = turner.outgoingPage {
                if reduceMotion {
                    Image(platformImage: outgoingPage)
                        .resizable()
                        .opacity(1 - turner.progress)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                } else {
                    PageTurnOverlay(
                        direction: turner.direction, outgoingPage: outgoingPage, progress: turner.progress, isSliding: turner.isFollowingFinger
                    )
                }
            }
        }
        .overlay {
            if let bounds = model.markedBounds {
                GeometryReader { geometry in
                    ReaderSelectionBarPlacement(selection: bounds, size: geometry.size) {
                        ReaderSelectionBar(model: model) {
                            screen.showAssistant()
                            Task { await model.requestReadingAid(.explain) }
                        }
                    }
                }
                .transition(.asymmetric(insertion: .identity, removal: .opacity))
            }
        }
        .overlay(alignment: .top) { banner.padding(.horizontal, max(model.pageInset, VarqReaderLayout.furnitureMinimumInset)) }
        .background {
            GeometryReader { proxy in
                Color.clear.task(id: proxy.size) {
                    guard proxy.size.width > 0, proxy.size.height > 0 else { return }
                    try? await Task.sleep(for: .milliseconds(VarqMotion.readerViewportReflowDebounceMilliseconds))
                    guard !Task.isCancelled else { return }
                    await model.updateReaderViewport()
                }
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { turner.width = $0 }
        .onChange(of: reduceMotion, initial: true) { turner.reducesMotion = reduceMotion }
        .onChange(of: screen.requestedTurn) { _, turn in if let turn { turner.turn(turn.direction) } }
        // The bar leaves with the page, but not while the page may still come back.
        .onChange(of: model.pagesTurned) { screen.pageTurned() }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Page")
    }

    @ViewBuilder
    private var banner: some View {
        if let message = model.ink.errorMessage {
            ReaderBanner(message: message, retry: nil, dismiss: model.ink.dismissError)
        } else if model.openState == .open, let message = model.errorMessage {
            ReaderBanner(message: message, retry: model.canRetry ? { Task { await model.retry() } } : nil, dismiss: model.dismissError)
        } else if model.missingImageCount > 0 {
            let images = LibraryWindowViewModel.count(model.missingImageCount, "image")
            ReaderBanner(
                message: "\(images) in this chapter couldn't be shown. The text is complete.",
                retry: { Task { await model.reloadPage() } }, dismiss: model.dismissMissingImages
            )
        }
    }

    #if os(iOS)
    private func touched(_ touch: NativeRendererView.Touch) {
        // A page under the finger can't wait for its turn in line.
        if case let .drag(drag, phase) = touch {
            switch phase {
            case .began:
                turner.beginDrag(drag.direction)
                turner.moveDrag(to: drag.distance)
            case .moved: turner.moveDrag(to: drag.distance)
            case .ended: turner.endDrag(isKept: drag.turnsPage)
            case .cancelled: turner.endDrag(isKept: false)
            }
            return
        }
        Task {
            switch touch {
            case let .tap(point, size):
                guard await !model.handlesTap(at: point) else { return }
                switch PageTap(x: point.x, width: size.width) {
                case let .turn(direction): if model.canSwipePages { screen.turn(direction) }
                case .toggleBar: screen.toggleBar()
                }
            case let .swipe(direction):
                screen.turn(direction)
                await model.clearSelection()
            case let .pencil(stroke): await model.follow(stroke)
            case .drag: break
            }
        }
    }
    #endif
}
