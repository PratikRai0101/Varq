import SwiftUI

/// Everything that can be done to a book, on the shelf or in the sky.
struct BookMenu: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.openWindow) private var openWindow
    let book: Book

    var body: some View {
        let targets = window.targets(for: book)
        let isOne = targets.count == 1
        let isMissing = window.isMissing(book)

        if isOne {
            if isMissing {
                Button("Locate file…") { window.locateFile(for: book) }
            } else {
                Button("Open") { window.open(book) }
                Button("Open in new window") { openWindow(id: VarqWindowID.book, value: book.id) }
            }
            #if os(iOS)
            if !window.selection.contains(book.id) { Button("Select") { window.toggleSelection(of: book) } }
            #endif
            Divider()
        }
        Menu("Add to collection") {
            ForEach(window.library.collections) { collection in
                Button {
                    window.toggle(targets, in: collection)
                } label: {
                    if targets.allSatisfy({ window.library.isBook($0, in: collection) }) {
                        Label(collection.name, systemImage: "checkmark")
                    } else {
                        Text(collection.name)
                    }
                }
            }
            if !window.library.collections.isEmpty { Divider() }
            Button("New collection…") { window.sheet = .newCollection(targets) }
        }
        if isOne {
            if !isMissing {
                Button(book.isPrivate ? "Remove from Private…" : "Make private…") {
                    window.setPrivate(!book.isPrivate, for: book)
                }
            }
            if book.format != .cbz, !isMissing {
                Button("Refresh title and cover") { window.refreshDetails(of: book) }
                    .disabled(book.isPrivate)
            }
            Button("Edit title and author…") { window.sheet = .editDetails(book) }
            if !book.isPrivate, !(book.highlights.isEmpty && book.notes.isEmpty) {
                Button("Export highlights to Obsidian…") { window.sheet = .exportHighlights(book) }
            }
        }
        Divider()
        Button(isOne ? "Delete book…" : "Delete \(targets.count) books…", role: .destructive) { window.booksToDelete = targets }
    }
}

enum VarqWindowID {
    static let book = "book"
}
