import SwiftUI

/// Search results: titles first, then authors, with the match marked.
struct LibrarySearchView: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.libraryArrangement) private var arrangement
    @Environment(\.varqPalette) private var palette

    private var library: LibraryViewModel { window.library }
    private var results: LibrarySearchResults { library.searchResults }

    var body: some View {
        if results.isEmpty { emptyState } else { list }
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    group("Titles", books: results.titles)
                    group("Authors", books: results.authors)
                    hiddenMatches.padding(.top, VarqSpacing.large)
                }
                .padding(.horizontal, arrangement.inset - VarqSpacing.medium)
                .padding(.vertical, VarqSpacing.large)
            }
            .onChange(of: window.cursor) { _, cursor in
                if let cursor { proxy.scrollTo(cursor) }
            }
        }
    }

    @ViewBuilder
    private func group(_ title: String, books: [Book]) -> some View {
        if !books.isEmpty {
            Text("\(title) · \(books.count)")
                .font(VarqTypography.captionStrong)
                .foregroundStyle(palette.inkTertiary)
                .padding(.horizontal, VarqSpacing.medium)
                .padding(.vertical, VarqSpacing.compact)
                .accessibilityAddTraits(.isHeader)
            ForEach(books) { book in
                SearchRow(book: book, query: library.searchText, isSelected: window.cursor == book.id)
                    .id(book.id)
            }
        }
    }

    @ViewBuilder
    private var hiddenMatches: some View {
        if results.hiddenPrivateCount > 0 {
            let count = results.hiddenPrivateCount
            HStack(spacing: VarqSpacing.compact) {
                Image(systemName: "lock").accessibilityHidden(true)
                Text("\(count) \(count == 1 ? "match is" : "matches are") in Private and \(count == 1 ? "isn't" : "aren't") shown.")
                Button(PrivateShelfViewModel.unlockTitle) { window.unlockPrivateShelf() }
                    .buttonStyle(.plain)
                    .underline()
                    .foregroundStyle(palette.ink)
            }
            .font(VarqTypography.control)
            .foregroundStyle(palette.inkTertiary)
            .padding(.horizontal, VarqSpacing.medium)
        }
    }

    private var emptyState: some View {
        VStack(spacing: VarqSpacing.medium) {
            SunsetGlyph(size: VarqLibraryLayout.sunsetGlyph)
            Text("No books match “\(library.searchText.trimmingCharacters(in: .whitespaces))”")
                .font(VarqTypography.noticeTitle)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text("Search looks at titles and authors in your library. Check the spelling, or try an author's surname.")
                .font(VarqTypography.lead)
                .foregroundStyle(palette.inkSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: VarqLibraryLayout.stateLineWidth)
            hiddenMatches
            HStack(spacing: VarqSpacing.large) {
                Button("Clear search") { library.searchText = "" }.buttonStyle(VarqSunButtonStyle())
                Button("Add books…") { window.addBooks() }.buttonStyle(VarqGhostButtonStyle())
            }
            .padding(.top, VarqSpacing.compact)
        }
        .padding(VarqSpacing.pageInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct SearchRow: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette
    @State private var isHovered = false
    let book: Book
    let query: String
    let isSelected: Bool

    var body: some View {
        let status = BookStatus(book: book)
        Button { window.open(book) } label: {
            HStack(spacing: VarqSpacing.regular) {
                BookCoverImage(book: book, width: VarqLibraryLayout.searchCoverWidth).coverZoomSource(book)
                VStack(alignment: .leading, spacing: VarqSpacing.tight) {
                    marked(book.title).font(VarqTypography.searchTitle)
                    marked(book.hasUnknownAuthor ? "Unknown author" : book.author)
                        .font(VarqTypography.control)
                        .foregroundStyle(palette.inkSecondary)
                }
                .lineLimit(1)
                Spacer(minLength: VarqSpacing.regular)
                Text(window.isMissing(book) ? "File missing" : status.detailText)
                    .font(VarqTypography.controlMedium)
                    .foregroundStyle(book.readingState == .notStarted ? palette.accentInk : palette.inkSecondary)
            }
            .padding(.vertical, VarqSpacing.small)
            .padding(.horizontal, VarqSpacing.medium)
            .background(isSelected ? palette.selection : isHovered ? palette.hover : .clear, in: RoundedRectangle(cornerRadius: VarqRadius.search))
            .overlay {
                if isSelected, palette.isIncreasedContrast {
                    RoundedRectangle(cornerRadius: VarqRadius.search).strokeBorder(palette.ink)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .contextMenu { BookMenu(book: book) }
        .accessibilityLabel(status.accessibilityText)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func marked(_ text: String) -> Text {
        var string = AttributedString(text)
        let query = query.trimmingCharacters(in: .whitespaces)
        if let match = text.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]),
           let range = Range(match, in: string) {
            string[range].backgroundColor = palette.sun.opacity(VarqLibraryLayout.searchMatchOpacity)
        }
        return Text(string)
    }
}

/// Half a sun on the horizon, for quiet moments.
struct SunsetGlyph: View {
    @Environment(\.varqPalette) private var palette
    let size: CGSize

    var body: some View {
        Circle()
            .fill(palette.sun)
            .frame(width: size.width, height: size.width)
            .frame(width: size.width, height: size.height, alignment: .top)
            .clipped()
            .overlay(alignment: .bottom) {
                HorizonLine().padding(.horizontal, -size.width / 3)
            }
            .accessibilityHidden(true)
    }
}
