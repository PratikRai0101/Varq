import Combine
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// The library window: the rail and the shelf, or the book that is open over them.
struct LibraryView: View {
    @Environment(\.varqPalette) private var palette
    @State private var window: LibraryWindowViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDropTargeted = false
    @State private var zoom = CoverZoom()
    @State private var size = CGSize.zero

    init(makeWindow: () -> LibraryWindowViewModel) {
        _window = State(initialValue: makeWindow())
    }

    var body: some View {
        ZStack {
            if window.protection.isRecoveryComplete {
                HStack(spacing: 0) {
                    LibraryRail()
                    LibraryMainView(isDropTargeted: isDropTargeted)
                }
                .opacity(1 - (1 - CoverZoomLayout.shelfOpacity) * zoom.lift)
                .disabled(window.openBook != nil)
                .accessibilityHidden(window.openBook != nil)
                CoverZoomView(zoom: zoom)
                if let open = window.openBook {
                    BookView(open: open, fileURL: window.url(for: open.book), keyCache: window.privateShelf.keyCache, close: window.closeBook)
                        .id(open.id)
                        .coverZoomReader(zoom, id: open.id)
                }
            } else {
                LibraryRecoveryView()
            }
        }
        .coordinateSpace(.named(CoverZoom.space))
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
        .onChange(of: window.openBook) { closed, opened in
            if let opened {
                zoom.open(opened, in: size, reduceMotion: reduceMotion)
            } else if let book = closed?.book, book.modelContext != nil, !book.isPrivate || window.privateShelf.isUnlocked {
                zoom.close(book, in: size, reduceMotion: reduceMotion)
            } else {
                zoom.cancel()
            }
        }
        .ignoresSafeArea(edges: .top)
        .frame(minWidth: VarqLibraryLayout.windowMinimumWidth, minHeight: VarqLibraryLayout.windowMinimumHeight)
        .background(palette.land)
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { window.addDropped($0) }
        .task { window.start() }
        .onChange(of: window.privateShelf.isUnlocked) { window.privateShelfChanged() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
            window.privateShelf.applicationDidResignActive()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            window.privateShelf.applicationDidBecomeActive()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in window.refreshWeek() }
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification).receive(on: RunLoop.main)) { _ in window.refreshWeek() }
        .modifier(LibrarySheets(window: window))
        .modifier(LibraryAlerts(window: window))
        .environment(window)
        .environment(zoom)
        .focusedSceneValue(\.libraryWindow, window)
    }
}

/// Everything right of the rail.
private struct LibraryMainView: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette
    let isDropTargeted: Bool

    private var library: LibraryViewModel { window.library }

    var body: some View {
        VStack(spacing: 0) {
            LibraryBar()
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(palette.land)
        .overlay {
            if isDropTargeted, !library.allBooks.isEmpty { LibraryDropOverlay() }
        }
    }

    @ViewBuilder
    private var content: some View {
        if library.allBooks.isEmpty {
            LibraryFirstRun(isDropTargeted: isDropTargeted)
        } else if library.isPrivateShelfLocked {
            LibraryLockedView()
        } else if library.isSearching {
            LibrarySearchView()
        } else if library.books.isEmpty {
            LibraryEmptyShelf()
        } else {
            VStack(spacing: 0) {
                if !library.showsHero, let book = library.currentBook { LibraryContinueStrip(book: book) }
                LibraryShelfScroller()
            }
        }
    }
}

private struct LibraryShelfScroller: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isFocused: Bool
    @State private var position = ScrollPosition(idType: String.self)

    private var library: LibraryViewModel { window.library }

    var body: some View {
        GeometryReader { geometry in
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        if library.showsHero, let book = library.currentBook {
                            LibraryHero(book: book, width: geometry.size.width)
                        }
                        LibraryShelfView(width: geometry.size.width)
                    }
                }
                .scrollPosition($position, anchor: .top)
                .background {
                    // Pulling past the top shows more sky, not land.
                    VStack(spacing: 0) {
                        library.showsHero ? palette.sky : palette.land
                        palette.land
                    }
                }
                .overlay(alignment: .trailing) {
                    if !library.sections.isEmpty {
                        LetterIndex(letters: library.sections.map(\.letter), current: position.viewID(type: String.self) ?? library.sections.first?.letter) { go(to: $0) }
                    }
                }
                .background { keyCatcher(columns: ShelfColumns(width: geometry.size.width).count, proxy: proxy) }
            }
        }
        // A new shelf or order starts at the top.
        .id("\(library.shelf)-\(library.sortOrder)")
    }

    /// Takes the keys for the shelf. It sits behind the books rather than around them, because everything inside
    /// a focused view reports itself as focused too.
    private func keyCatcher(columns: Int, proxy: ScrollViewProxy) -> some View {
        Color.clear
            .focusable()
            .focusEffectDisabled()
            .focused($isFocused)
            .task {
                // The window gives its first field the keyboard as it opens. The shelf takes it back.
                try? await Task.sleep(for: .milliseconds(VarqMotion.focusDelayMilliseconds))
                isFocused = true
            }
            .onMoveCommand { direction in
                switch direction {
                case .left: window.moveCursor(.left, columns: columns)
                case .right: window.moveCursor(.right, columns: columns)
                case .up: window.moveCursor(.up, columns: columns)
                case .down: window.moveCursor(.down, columns: columns)
                @unknown default: break
                }
                if let cursor = window.cursor { animate { proxy.scrollTo(cursor) } }
            }
            .onKeyPress(.return) {
                guard let book = window.cursorBook else { return .ignored }
                window.open(book)
                return .handled
            }
            .onDeleteCommand {
                if let book = window.cursorBook { window.booksToDelete = window.targets(for: book) }
            }
            .onExitCommand {
                if window.isImportListPresented { return window.closeImportList() }
                window.clearSelection()
                window.cursor = nil
            }
            .onKeyPress(characters: .letters) { press in
                guard press.modifiers.isSubset(of: .shift), window.moveCursor(toLetter: press.characters.uppercased()) else { return .ignored }
                if library.sections.isEmpty, let cursor = window.cursor {
                    animate { proxy.scrollTo(cursor) }
                } else {
                    go(to: press.characters.uppercased())
                }
                return .handled
            }
    }

    private func go(to letter: String) { animate { position.scrollTo(id: letter, anchor: .top) } }

    private func animate(_ change: () -> Void) {
        withAnimation(reduceMotion ? nil : VarqMotion.direct, change)
    }
}

/// The sheets a library or book window can show.
struct LibrarySheets: ViewModifier {
    @Bindable var window: LibraryWindowViewModel

    func body(content: Content) -> some View {
        content.sheet(item: $window.sheet) { sheet in
            Group {
                switch sheet {
                case let .newCollection(books):
                    CollectionEditor(collection: nil, books: books)
                case let .editCollection(collection):
                    CollectionEditor(
                        collection: collection,
                        books: (collection.books ?? []).filter { !$0.isPrivate || window.privateShelf.isUnlocked }
                    )
                case let .editDetails(book):
                    BookDetailsEditor(book: book, fileURL: window.url(for: book)) { details in
                        window.saveDetails(of: book, title: details.title, author: details.author, coverImageData: details.coverImageData)
                    }
                case let .exportHighlights(book):
                    ExportSheet(book: book, library: window.library.allBooks)
                }
            }
            .environment(window)
            .varqPalette()
        }
    }
}

private struct LibraryAlerts: ViewModifier {
    @Bindable var window: LibraryWindowViewModel

    func body(content: Content) -> some View {
        content
            .alert(window.deletionTitle, isPresented: isPresented({ !window.booksToDelete.isEmpty }) { window.booksToDelete = [] }) {
                Button(window.booksToDelete.count == 1 ? "Delete book" : "Delete books", role: .destructive, action: window.confirmDeletion)
                Button("Cancel", role: .cancel) { }
            } message: {
                Text(window.deletionMessage)
            }
            .alert(
                "Delete “\(window.collectionToDelete?.name ?? "")”?",
                isPresented: isPresented({ window.collectionToDelete != nil }) { window.collectionToDelete = nil }
            ) {
                Button("Delete collection", role: .destructive, action: window.confirmCollectionDeletion)
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("The books in it stay in your library.")
            }
            .alert("Something went wrong", isPresented: isPresented({ window.errorMessage != nil }, dismiss: window.clearError)) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(window.errorMessage ?? "")
            }
    }

    private func isPresented(_ value: @escaping () -> Bool, dismiss: @escaping () -> Void) -> Binding<Bool> {
        Binding(get: value, set: { if !$0 { dismiss() } })
    }
}
