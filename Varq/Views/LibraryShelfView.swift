import SwiftUI

#if os(macOS)
import AppKit
#endif

/// The rows of covers under the sky, with letters down the side when the order has them.
struct LibraryShelfView: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.libraryArrangement) private var arrangement
    @Environment(\.varqPalette) private var palette
    @Environment(\.varqTextScale) private var textScale
    let width: CGFloat

    private var library: LibraryViewModel { window.library }

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            if library.sections.isEmpty {
                header(library.showsHero ? "On the shelf" : library.title(for: library.shelf),
                       detail: library.showsHero ? "\(library.shelfBooks.count) more" : nil)
                grid(library.shelfBooks)
            } else {
                ForEach(library.sections) { section in
                    header(section.letter, detail: LibraryWindowViewModel.count(section.books.count, "book"))
                        .id(section.id)
                    grid(section.books)
                }
            }
        }
        .padding(.horizontal, arrangement.inset)
        .padding(.bottom, VarqSpacing.pageInset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.land)
    }

    private func header(_ title: String, detail: String?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: VarqSpacing.cozy) {
            Text(title).font(VarqTypography.sectionTitle).accessibilityAddTraits(.isHeader)
            if let detail {
                Text(detail).font(VarqTypography.control).foregroundStyle(palette.inkTertiary)
            }
        }
        .padding(.top, VarqLibraryLayout.shelfHeaderTop)
        .padding(.bottom, VarqSpacing.regular)
    }

    private func grid(_ books: [Book]) -> some View {
        let layout = ShelfColumns(width: width, arrangement: arrangement, textScale: textScale)
        return LazyVGrid(
            columns: Array(repeating: GridItem(.fixed(layout.cardWidth), spacing: layout.spacing, alignment: .top), count: layout.count),
            alignment: .leading,
            spacing: VarqLibraryLayout.shelfRowSpacing
        ) {
            ForEach(books) { ShelfCard(book: $0, width: layout.cardWidth).id($0.id) }
        }
    }
}

/// How many covers fit across, and how wide that makes each one.
struct ShelfColumns: Equatable {
    let count: Int
    let cardWidth: CGFloat
    let spacing: CGFloat

    init(width: CGFloat, arrangement: LibraryArrangement, textScale: VarqTextScale) {
        let minimum = arrangement.isLargeText
            ? VarqLibraryLayout.listCoverWidth + VarqSpacing.regular + textScale(VarqLibraryLayout.listTextMinimumWidth)
            : VarqLibraryLayout.coverMinimumWidth
        let available = max(width - arrangement.inset * 2, minimum)
        spacing = arrangement.isLargeText ? VarqLibraryLayout.listColumnSpacing : VarqLibraryLayout.shelfColumnSpacing
        count = max(Int((available + spacing) / (minimum + spacing)), 1)
        cardWidth = ((available - spacing * CGFloat(count - 1)) / CGFloat(count)).rounded(.down)
    }
}

private struct ShelfCard: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.libraryArrangement) private var arrangement
    let book: Book
    let width: CGFloat

    var body: some View {
        BookCoverCard(
            book: book,
            width: width,
            isListed: arrangement.isLargeText,
            isMissing: window.isMissing(book),
            isSelected: window.selection.contains(book.id),
            hasCursor: window.cursor == book.id,
            addDetails: { window.sheet = .editDetails(book) }
        )
        .onTapGesture(perform: choose)
        .accessibilityAction { choose() }
        .draggable(BookDragItem(bookIDs: window.targets(for: book).map(\.id))) {
            DragPreview(book: book, width: arrangement.isLargeText ? VarqLibraryLayout.listCoverWidth : width, count: window.targets(for: book).count, isTilted: !reduceMotion)
        }
        .contextMenu { BookMenu(book: book) }
    }
}

private extension ShelfCard {
    func choose() {
        if picksForSelection {
            window.toggleSelection(of: book)
        } else {
            window.open(book)
        }
    }

    /// ⌘-click on the Mac. On iPad, choosing Select in a book's menu makes the next taps pick more books.
    var picksForSelection: Bool {
        #if os(macOS)
        NSEvent.modifierFlags.contains(.command)
        #else
        !window.selection.isEmpty
        #endif
    }
}

private struct DragPreview: View {
    let book: Book
    let width: CGFloat
    let count: Int
    let isTilted: Bool

    var body: some View {
        // Drawn at the shelf's size, whose art is already loaded: a drag image can't wait for any other.
        let previewWidth = VarqLibraryLayout.dragCoverWidth
        BookCoverImage(book: book, width: width)
            .scaleEffect(previewWidth / width)
            .frame(width: previewWidth, height: previewWidth / VarqLibraryLayout.coverAspectRatio)
            .rotationEffect(.degrees(isTilted ? VarqLibraryLayout.dragTilt : 0))
            .overlay(alignment: .topTrailing) {
                CountBadge(count: count).offset(x: VarqSpacing.compact, y: -VarqSpacing.compact)
            }
            .padding(VarqSpacing.regular)
    }
}

struct CountBadge: View {
    let count: Int

    var body: some View {
        Text("\(count)")
            .font(VarqTypography.captionStrong)
            .foregroundStyle(Color.varqOnDestructive)
            .padding(.horizontal, VarqSpacing.snug)
            .frame(minWidth: VarqLibraryLayout.countBadge, minHeight: VarqLibraryLayout.countBadge)
            .background(Color.varqCountBadge, in: Capsule())
            .varqFixedTextSize()
    }
}

/// A to Z down the right edge. Click a letter, or type it with the shelf focused.
struct LetterIndex: View {
    @Environment(\.varqPalette) private var palette
    let letters: [String]
    let current: String?
    let select: (String) -> Void

    private static let all = (UnicodeScalar("A").value...UnicodeScalar("Z").value)
        .compactMap { UnicodeScalar($0).map { String(Character($0)) } } + ["#"]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Self.all, id: \.self) { letter in
                let hasBooks = letters.contains(letter)
                Button { select(letter) } label: {
                    Text(letter)
                        .font(VarqTypography.microStrong)
                        .foregroundStyle(letter == current ? palette.onSun : hasBooks ? palette.inkSecondary : palette.inkTertiary.opacity(VarqOpacity.horizon))
                        .frame(width: VarqLibraryLayout.letterMarker, height: VarqLibraryLayout.letterMarker)
                        .background { if letter == current { Circle().fill(palette.sun) } }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!hasBooks)
            }
        }
        .varqFixedTextSize()
        .frame(width: VarqLibraryLayout.letterIndexWidth)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Letters")
    }
}
