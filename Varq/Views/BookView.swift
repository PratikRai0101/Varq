import SwiftData
import SwiftUI

/// Picks the right renderer for a book and fills the window with its reader.
struct BookView: View {
    @Environment(LibraryWindowViewModel.self) private var window
    let open: LibraryWindowViewModel.OpenBook
    let fileURL: URL
    let keyCache: PrivateBookKeyCache
    let close: () -> Void

    @ViewBuilder
    var body: some View {
        if window.isMissing(open.book) {
            BookMissingView(book: open.book, close: close)
        } else {
            reader
        }
    }

    @ViewBuilder
    private var reader: some View {
        switch open.book.format {
        case .epub: reader(EpubWebRenderer())
        case .pdf: reader(PDFBookRenderer())
        // CBR can't be imported, so no book has it.
        case .cbz, .cbr: reader(CBZBookRenderer())
        }
    }

    private func reader(_ renderer: some BookRenderer) -> some View {
        ReaderView(
            book: open.book, bookURL: fileURL, renderer: renderer, keyCache: keyCache,
            showsContents: open.showsContents, close: close
        )
    }
}

/// A book in a window of its own.
struct BookWindow: View {
    @Environment(\.dismiss) private var dismiss
    @State private var window: LibraryWindowViewModel
    let bookID: UUID?

    init(bookID: UUID?, makeWindow: () -> LibraryWindowViewModel) {
        self.bookID = bookID
        _window = State(initialValue: makeWindow())
    }

    var body: some View {
        ZStack {
            if let open = window.openBook {
                BookView(open: open, fileURL: window.url(for: open.book), keyCache: window.privateShelf.keyCache) { dismiss() }
                    .id(open.id)
            }
        }
        .ignoresSafeArea(edges: VarqLibraryLayout.windowEdges)
        .frame(minWidth: VarqLibraryLayout.windowMinimumWidth, minHeight: VarqLibraryLayout.windowMinimumHeight)
        .navigationTitle(window.openBook?.book.title ?? "Varq")
        .task {
            window.reload()
            guard let book = window.library.allBooks.first(where: { $0.id == bookID }) else { return dismiss() }
            window.open(book)
        }
        .onChange(of: window.privateShelf.isUnlocked) { _, isUnlocked in
            if !isUnlocked, window.openBook?.book.isPrivate == true { dismiss() }
        }
        .modifier(LibrarySheets(window: window))
        .environment(window)
        .focusedSceneValue(\.bookWindow, window)
    }
}
