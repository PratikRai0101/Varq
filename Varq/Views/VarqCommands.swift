import SwiftUI

/// The reader in the front window, for the menu bar.
struct OpenReader {
    let model: ReaderViewModel
    let screen: ReaderScreen
    let close: () -> Void

    /// Nothing over the page is waiting for an answer.
    var isReady: Bool { model.openState == .open && !screen.isReviewing && model.noteEditorState == nil && model.notebook.openPage == nil }

    func turnPage(onwards: Bool) {
        screen.turn(onwards == model.readsRightToLeft ? .backward : .forward)
    }
}

extension FocusedValues {
    @Entry var libraryWindow: LibraryWindowViewModel?
    /// A window that holds one book and no shelf.
    @Entry var bookWindow: LibraryWindowViewModel?
    @Entry var openReader: OpenReader?
}

/// The menu bar. Each item acts on the front window and is dimmed when it has nothing to act on.
struct VarqCommands: Commands {
    var body: some Commands {
        #if os(iOS)
        CommandGroup(replacing: .appSettings) { SettingsMenuItem() }
        #endif
        CommandGroup(after: .newItem) { FileMenuItems() }
        CommandGroup(after: .textEditing) { FindMenuItem() }
        CommandGroup(before: .toolbar) { ViewMenuItems() }
        CommandMenu("Go") { GoMenuItems() }
    }
}

#if os(iOS)
private struct SettingsMenuItem: View {
    @FocusedValue(\.libraryWindow) private var library

    var body: some View {
        Button("Settings…") { library?.sheet = .settings }
            .keyboardShortcut(",")
            .disabled(library == nil || library?.sheet != nil)
    }
}
#endif

private struct FileMenuItems: View {
    @FocusedValue(\.libraryWindow) private var library
    @FocusedValue(\.bookWindow) private var bookWindow
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let isShelfInFront = library?.isShelfInFront == true
        let book = library?.bookForNewWindow
        let window = library ?? bookWindow

        Button("New collection…") { library?.sheet = .newCollection([]) }
            .keyboardShortcut("n", modifiers: [.command, .option])
            .disabled(!isShelfInFront)
        Divider()
        Button("Add books…") { library?.addBooks() }
            .keyboardShortcut("o")
            .disabled(!isShelfInFront)
        Button("Add a folder…") { library?.addFolder() }
            .keyboardShortcut("o", modifiers: [.command, .shift])
            .disabled(!isShelfInFront)
        Divider()
        Button("Open in new window") { if let book { openWindow(id: VarqWindowID.book, value: book.id) } }
            .keyboardShortcut(.return, modifiers: .option)
            .disabled(book == nil)
        Button("Export highlights to Obsidian…") { window?.exportHighlights() }
            .keyboardShortcut("e", modifiers: [.command, .shift])
            .disabled(window?.canExportHighlights != true)
    }
}

private struct FindMenuItem: View {
    @FocusedValue(\.libraryWindow) private var library

    var body: some View {
        Button("Find in library") { library?.isSearchFieldRequested = true }
            .keyboardShortcut("f")
            .disabled(library?.isShelfInFront != true || library?.library.allBooks.isEmpty != false)
    }
}

private struct ViewMenuItems: View {
    @FocusedValue(\.openReader) private var reader

    var body: some View {
        let isReady = reader?.isReady == true
        Button(reader?.screen.isSidebarShown == true ? "Hide sidebar" : "Show sidebar") { reader?.screen.toggleSidebar() }
            .keyboardShortcut("t")
            .disabled(!isReady)
        Button(reader?.screen.isAssistantShown == true ? "Hide assistant" : "Show assistant") { reader?.screen.toggleAssistant() }
            .disabled(!isReady)
        Divider()
        Button("Zoom in") { reader?.model.stepZoom(up: true) }
            .keyboardShortcut("+")
            .disabled(!isReady || reader?.model.supportsPageColumn != true)
        Button("Zoom out") { reader?.model.stepZoom(up: false) }
            .keyboardShortcut("-")
            .disabled(!isReady || reader?.model.supportsPageColumn != true)
        Divider()
    }
}

private struct GoMenuItems: View {
    @FocusedValue(\.openReader) private var reader

    var body: some View {
        let isReady = reader?.isReady == true
        // The arrow keys turn pages too. They aren't shown here because a menu would take them from text fields.
        Button("Next page") { reader?.turnPage(onwards: true) }
            .keyboardShortcut("]")
            .disabled(!isReady)
        Button("Previous page") { reader?.turnPage(onwards: false) }
            .keyboardShortcut("[")
            .disabled(!isReady)
        Button("Go to page…") { reader?.model.requestPageField() }
            .keyboardShortcut("g", modifiers: [.command, .option])
            .disabled(!isReady || reader?.model.supportsPageColumn != true)
        Divider()
        Button(reader?.model.bookmarks.isPageMarked == true ? "Remove bookmark" : "Bookmark this page") {
            Task { await reader?.model.toggleBookmark() }
        }
            .keyboardShortcut("d")
            .disabled(!isReady)
        Button("Review highlights") { reader?.screen.startReview() }
            .disabled(!isReady || reader?.model.annotations.highlights.isEmpty != false)
        Divider()
        Button("Back to library") { reader?.close() }
            .disabled(reader == nil)
    }
}
