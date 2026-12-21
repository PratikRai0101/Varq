import SwiftUI

/// Names a collection and says what's in it.
struct CollectionEditor: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    let collection: BookCollection?
    @State private var name: String
    @State private var books: [Book]
    @State private var isPickingBooks = false
    @FocusState private var isNameFocused: Bool

    init(collection: BookCollection?, books: [Book]) {
        self.collection = collection
        _name = State(initialValue: collection?.name ?? "")
        _books = State(initialValue: books)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: VarqSpacing.regular) {
            Text(collection == nil ? "New collection" : "Edit collection")
                .font(VarqTypography.leadStrong)
                .accessibilityAddTraits(.isHeader)
            TextField("Name", text: $name, prompt: Text("Name").foregroundStyle(palette.inkTertiary))
                .varqField()
                .focused($isNameFocused)
                .onSubmit(save)
            HStack {
                Text(LibraryWindowViewModel.count(books.count, "book")).font(VarqTypography.controlStrong)
                Spacer()
                Button("Add books…") { isPickingBooks = true }
                    .buttonStyle(VarqSheetButtonStyle())
                    .popover(isPresented: $isPickingBooks, arrowEdge: .trailing) {
                        BookPicker(books: window.library.allBooks.filter { !$0.isPrivate || window.privateShelf.isUnlocked }, chosen: $books)
                            .varqPalette()
                    }
            }
            bookList
            HStack(spacing: VarqSpacing.compact) {
                if let collection {
                    Button("Delete collection…") {
                        dismiss()
                        window.collectionToDelete = collection
                    }
                    .buttonStyle(VarqGhostButtonStyle(isDanger: true, font: VarqTypography.controlMedium))
                }
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .buttonStyle(VarqSheetButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Button(collection == nil ? "Create" : "Save", action: save)
                    .buttonStyle(VarqSheetButtonStyle(role: .primary))
                    .keyboardShortcut(.defaultAction)
                    .disabled(trimmedName.isEmpty)
            }
        }
        .varqSheet()
        .onAppear { isNameFocused = true }
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func save() {
        guard !trimmedName.isEmpty else { return }
        window.saveCollection(collection, name: trimmedName, books: books)
        dismiss()
    }

    private var bookList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(books) { book in
                    HStack(spacing: VarqSpacing.cozy) {
                        BookCoverImage(book: book, width: VarqSheetLayout.bookListCoverWidth)
                        Text(verbatim: book.title).font(VarqTypography.control).lineLimit(1)
                        Spacer(minLength: 0)
                        Button("Take \(book.title) out", systemImage: "xmark") { books.removeAll { $0.id == book.id } }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.plain)
                            .font(VarqTypography.microStrong)
                            .foregroundStyle(palette.inkTertiary)
                    }
                    .padding(.horizontal, VarqSpacing.cozy)
                    .padding(.vertical, VarqSpacing.snug)
                }
            }
            .padding(.vertical, VarqSpacing.tight)
        }
        .frame(height: VarqSheetLayout.bookListHeight)
        .background(palette.field, in: RoundedRectangle(cornerRadius: VarqRadius.control))
        .overlay {
            if books.isEmpty {
                Text("Add books here, or drag them onto the collection later.")
                    .font(VarqTypography.control)
                    .foregroundStyle(palette.inkTertiary)
            }
        }
    }
}

/// A checklist of the library, filtered as you type.
private struct BookPicker: View {
    @Environment(\.varqPalette) private var palette
    let books: [Book]
    @Binding var chosen: [Book]
    @State private var query = ""

    var body: some View {
        VStack(spacing: VarqSpacing.small) {
            TextField("Search titles and authors", text: $query).varqField()
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(matches) { book in
                        let isChosen = chosen.contains { $0.id == book.id }
                        Button {
                            if isChosen { chosen.removeAll { $0.id == book.id } } else { chosen.append(book) }
                        } label: {
                            HStack(spacing: VarqSpacing.small) {
                                Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                                BookCoverImage(book: book, width: VarqSheetLayout.bookListCoverWidth)
                                Text(verbatim: book.title).font(VarqTypography.control).lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .padding(.vertical, VarqSpacing.tight)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isChosen ? .isSelected : [])
                    }
                }
            }
        }
        .padding(VarqSpacing.cozy)
        .frame(width: VarqLayout.noteEditorMinimumWidth, height: VarqSheetLayout.pickerHeight)
        .background(palette.raised)
    }

    private var matches: [Book] {
        let query = query.trimmingCharacters(in: .whitespaces)
        let sorted = books.sorted { LibrarySortKey.title($0.title).localizedStandardCompare(LibrarySortKey.title($1.title)) == .orderedAscending }
        guard !query.isEmpty else { return sorted }
        return sorted.filter { $0.title.localizedStandardContains(query) || $0.author.localizedStandardContains(query) }
    }
}
