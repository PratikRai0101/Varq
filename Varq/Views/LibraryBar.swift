import SwiftUI

/// The band across the top: where you are, search, order and Add.
struct LibraryBar: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.libraryArrangement) private var arrangement
    @Environment(\.varqPalette) private var palette
    @Environment(\.varqTextScale) private var textScale

    private var library: LibraryViewModel { window.library }

    var body: some View {
        HStack(spacing: VarqSpacing.small) {
            if arrangement.isUpright {
                Button("Shelves", systemImage: "sidebar.left") { window.isRailOpen = true }
                    .labelStyle(.iconOnly)
                    .buttonStyle(VarqBarButtonStyle())
            }
            if VarqDevice.isTouch, !window.selection.isEmpty { selection } else { crumb }
            Spacer(minLength: VarqSpacing.small)
            if !library.isPrivateShelfLocked, !library.allBooks.isEmpty {
                LibrarySearchField()
                if !library.isSearching { sortMenu }
            }
            addMenu
        }
        .padding(.leading, arrangement.barLeadingPadding)
        .padding(.trailing, VarqLibraryLayout.barTrailingPadding)
        .scaledFrame(height: VarqLibraryLayout.barHeight)
        .padding(.top, VarqLibraryLayout.barTopMargin)
        .background(palette.sky)
        .varqBarTextSize()
        .contentShape(Rectangle())
    }

    /// Esc ends a selection on the Mac. A finger needs something to tap.
    private var selection: some View {
        HStack(spacing: VarqSpacing.compact) {
            Text("\(window.selection.count) selected").font(VarqTypography.rowStrong).lineLimit(1).fixedSize()
            Button("Done", action: window.clearSelection).buttonStyle(VarqBarButtonStyle(isFilled: true))
        }
    }

    private var crumb: some View {
        HStack(spacing: VarqSpacing.compact) {
            if library.isPrivateShelfLocked { Image(systemName: "lock").font(VarqTypography.control).accessibilityHidden(true) }
            Text(library.isSearching ? "Search" : library.title(for: library.shelf)).font(VarqTypography.rowStrong)
            Text("\(library.isSearching ? library.searchResults.books.count : library.count(for: library.shelf))")
                .font(VarqTypography.row)
                .foregroundStyle(palette.inkTertiary)
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var sortMenu: some View {
        Menu {
            Picker("Sort by", selection: Bindable(library).sortOrder) {
                ForEach(LibraryViewModel.SortOrder.allCases, id: \.self) { Text($0.displayName).tag($0) }
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: VarqSpacing.snug) {
                Image(systemName: "arrow.up.arrow.down").font(VarqTypography.micro)
                // The upright bar has no room for the order's name in large text.
                if !(textScale.isLarge && arrangement.isUpright) { Text(library.sortOrder.displayName) }
            }
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(VarqBarButtonStyle())
        .fixedSize()
        .accessibilityLabel("Sort by, \(library.sortOrder.displayName)")
        .help("Sort books")
    }

    private var addMenu: some View {
        Menu {
            Button("Books…", systemImage: "book") { window.addBooks() }
            Button("Folder…", systemImage: "folder") { window.addFolder() }
        } label: {
            HStack(spacing: VarqSpacing.snug) {
                Image(systemName: "plus")
                Text("Add")
                Image(systemName: "chevron.down").font(VarqTypography.microStrong)
            }
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(VarqBarButtonStyle(isFilled: true))
        .fixedSize()
        .popover(isPresented: Bindable(window).isImportListPresented, arrowEdge: VarqControlSize.popoverEdge) {
            ImportListView(importer: window.importer) { window.closeImportList() }
                .varqPalette()
        }
    }
}

private struct LibrarySearchField: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette
    @Environment(\.varqTextScale) private var textScale
    @FocusState private var isFocused: Bool

    var body: some View {
        @Bindable var library = window.library
        HStack(spacing: VarqSpacing.compact) {
            Image(systemName: "magnifyingglass").foregroundStyle(palette.inkTertiary).accessibilityHidden(true)
            TextField("Search titles and authors", text: $library.searchText, prompt: Text("Search titles and authors").foregroundStyle(palette.inkTertiary))
                .textFieldStyle(.plain)
                .focused($isFocused)
                .onKeyPress(.downArrow) { moveCursor(by: 1) }
                .onKeyPress(.upArrow) { moveCursor(by: -1) }
                .onSubmit(window.openSearchCursor)
                .onEscapeKey {
                    library.searchText = ""
                    isFocused = false
                }
            if library.isSearching {
                Button("Clear search", systemImage: "xmark.circle.fill") { library.searchText = "" }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .foregroundStyle(palette.inkTertiary)
            }
        }
        .font(VarqTypography.control)
        .padding(.horizontal, VarqSpacing.small)
        .scaledFrame(height: VarqLibraryLayout.barControlHeight)
        .frame(minWidth: VarqLibraryLayout.searchMinimumWidth, maxWidth: textScale.gently(VarqLibraryLayout.searchWidth))
        .background(isFocused ? palette.raised : palette.field, in: RoundedRectangle(cornerRadius: VarqRadius.control))
        .overlay {
            RoundedRectangle(cornerRadius: VarqRadius.control)
                .strokeBorder(isFocused ? palette.inkTertiary : palette.isIncreasedContrast ? palette.ink : .clear)
        }
        .background {
            if isFocused {
                RoundedRectangle(cornerRadius: VarqRadius.panel).fill(palette.selection).padding(-VarqSpacing.tight)
            }
        }
        .onChange(of: library.searchText) { window.searchChanged() }
        .onChange(of: window.isSearchFieldRequested) { _, isRequested in
            guard isRequested else { return }
            isFocused = true
            window.isSearchFieldRequested = false
        }
    }

    private func moveCursor(by step: Int) -> KeyPress.Result {
        guard window.library.isSearching else { return .ignored }
        window.moveSearchCursor(by: step)
        return .handled
    }
}
