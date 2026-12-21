import SwiftUI

/// The library before its first book: an empty sky with the sun coming up.
struct LibraryFirstRun: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette
    let isDropTargeted: Bool

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                palette.sky
                SunView(
                    diameter: VarqLibraryLayout.emptySun,
                    top: VarqLibraryLayout.emptySkyHeight - VarqLibraryLayout.emptySun / 2
                )
                .padding(.trailing, VarqLibraryLayout.emptySunTrailing)
            }
            .overlay(alignment: .topLeading) { copy }
            .frame(height: VarqLibraryLayout.emptySkyHeight)
            .clipped()
            .overlay(alignment: .bottom) { HorizonLine() }
            dropZone
        }
    }

    private var copy: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("An empty library").font(VarqTypography.row).foregroundStyle(palette.inkTertiary)
            Text("Start with one book.")
                .font(VarqTypography.emptyTitle)
                .tracking(VarqTypography.emptyTitleTracking)
                .lineSpacing(-VarqSpacing.cozy)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, VarqSpacing.cozy)
                .accessibilityAddTraits(.isHeader)
            Text("Add EPUB, PDF or CBZ files. Varq copies them into its own library, so the originals stay exactly where they are.")
                .font(VarqTypography.lead)
                .lineSpacing(VarqSpacing.snug)
                .foregroundStyle(palette.inkSecondary)
                .frame(maxWidth: VarqLibraryLayout.heroLineWidth, alignment: .leading)
            HStack(spacing: VarqSpacing.large) {
                Button("Add books…") { window.addBooks() }.buttonStyle(VarqSunButtonStyle())
                Button("Add a folder…") { window.addFolder() }.buttonStyle(VarqGhostButtonStyle())
            }
            .padding(.top, VarqSpacing.large)
        }
        .frame(maxWidth: VarqLibraryLayout.heroCopyWidth, alignment: .leading)
        .padding(.leading, VarqSpacing.pageInset)
        .padding(.top, VarqLibraryLayout.heroTopPadding)
    }

    private var dropZone: some View {
        VStack(spacing: VarqSpacing.compact) {
            Text(isDropTargeted ? "Drop to add" : "Or drop files here")
                .font(VarqTypography.dropTitle)
            Text("EPUB, PDF or CBZ, one at a time or a whole folder")
                .font(VarqTypography.row)
                .foregroundStyle(palette.inkTertiary)
        }
        .frame(maxWidth: .infinity, minHeight: VarqLibraryLayout.dropZoneMinimumHeight, maxHeight: .infinity)
        .varqDropZone(isTargeted: isDropTargeted)
        .padding(.horizontal, VarqSpacing.pageInset)
        .padding(.vertical, VarqSpacing.large)
        .accessibilityElement(children: .combine)
    }
}

private struct DropZone: ViewModifier {
    @Environment(\.varqPalette) private var palette
    let isTargeted: Bool

    func body(content: Content) -> some View {
        content
            .background(isTargeted ? palette.sun.opacity(VarqLibraryLayout.dropTargetOpacity) : .clear, in: RoundedRectangle(cornerRadius: VarqRadius.dropZone))
            .overlay {
                RoundedRectangle(cornerRadius: VarqRadius.dropZone).strokeBorder(
                    isTargeted ? palette.ink : palette.inkTertiary.opacity(VarqOpacity.horizon),
                    style: StrokeStyle(lineWidth: VarqLibraryLayout.dropZoneLineWidth, dash: isTargeted ? [] : [VarqSpacing.snug, VarqSpacing.snug])
                )
            }
    }
}

extension View {
    func varqDropZone(isTargeted: Bool) -> some View { modifier(DropZone(isTargeted: isTargeted)) }
}

/// Files held over a library that already has books.
struct LibraryDropOverlay: View {
    @Environment(\.varqPalette) private var palette

    var body: some View {
        Text("Drop to add to your library")
            .font(VarqTypography.dropTitle)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .varqDropZone(isTargeted: true)
            .padding(VarqSpacing.large)
            .background(palette.land.opacity(VarqOpacity.libraryDropTarget))
            .allowsHitTesting(false)
    }
}

/// Private, before Touch ID.
struct LibraryLockedView: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette

    var body: some View {
        let count = window.library.count(for: .privateBooks)
        VStack(spacing: VarqSpacing.medium) {
            SunsetGlyph(size: VarqLibraryLayout.lockedGlyph)
                .overlay {
                    Image(systemName: "lock")
                        .font(VarqTypography.sectionTitle)
                        .foregroundStyle(palette.onSun)
                        .accessibilityHidden(true)
                }
                .padding(.bottom, VarqSpacing.compact)
            Text("Private books are locked")
                .font(VarqTypography.stateTitle)
                .tracking(VarqTypography.titleTracking)
                .accessibilityAddTraits(.isHeader)
            Text(message(for: count))
                .font(VarqTypography.lead)
                .lineSpacing(VarqSpacing.snug)
                .foregroundStyle(palette.inkSecondary)
                .frame(maxWidth: VarqLibraryLayout.heroLineWidth)
            Button(PrivateShelfViewModel.unlockTitle) { window.unlockPrivateShelf() }
                .buttonStyle(VarqSunButtonStyle())
                .disabled(window.privateShelf.isAuthenticating)
                .padding(.top, VarqSpacing.compact)
        }
        .multilineTextAlignment(.center)
        .padding(VarqSpacing.pageInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.sky)
    }

    private func message(for count: Int) -> String {
        guard count > 0 else {
            return "Nothing is in here yet. Right-click a book and choose Make private to keep it behind \(PrivateShelfViewModel.methodName)."
        }
        return "\(LibraryWindowViewModel.count(count, "book")) \(count == 1 ? "is" : "are") in here. \(count == 1 ? "It's" : "They're") also hidden from All books, search, the sky and Recently read until you open \(count == 1 ? "it" : "them") with \(PrivateShelfViewModel.methodName)."
    }
}

/// A shelf or collection with nothing on it.
struct LibraryEmptyShelf: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette

    var body: some View {
        VStack(spacing: VarqSpacing.medium) {
            SunsetGlyph(size: VarqLibraryLayout.sunsetGlyph)
            Text(title).font(VarqTypography.noticeTitle).accessibilityAddTraits(.isHeader)
            Text(message)
                .font(VarqTypography.lead)
                .foregroundStyle(palette.inkSecondary)
                .frame(maxWidth: VarqLibraryLayout.heroLineWidth)
        }
        .multilineTextAlignment(.center)
        .padding(VarqSpacing.pageInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var title: String {
        switch window.library.shelf {
        case .all: "Your books are in Private"
        case .reading: "Nothing on the go"
        case .notStarted: "Nothing waiting"
        case .finished: "Nothing finished yet"
        case .privateBooks: "Nothing private"
        case .collection: "\(window.library.title(for: window.library.shelf)) is empty"
        }
    }

    private var message: String {
        switch window.library.shelf {
        case .all: "Open Private in the rail to see them."
        case .reading: "Books you've started show up here until you finish them."
        case .notStarted: "Every book in your library has been opened."
        case .finished: "Books move here when you reach the last page."
        case .privateBooks: "Right-click a book and choose Make private to keep it behind \(PrivateShelfViewModel.methodName)."
        case .collection: "Drag books here from the shelf, or right-click one and choose Add to collection."
        }
    }
}

/// Shown while Varq can't safely open the library.
struct LibraryRecoveryView: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette

    var body: some View {
        VStack(spacing: VarqSpacing.medium) {
            SunsetGlyph(size: VarqLibraryLayout.sunsetGlyph)
            Text("Your library needs a moment").font(VarqTypography.noticeTitle).accessibilityAddTraits(.isHeader)
            Text(window.protection.errorMessage ?? "Varq is finishing a change that was interrupted. Your books are safe.")
                .font(VarqTypography.lead)
                .foregroundStyle(palette.inkSecondary)
                .frame(maxWidth: VarqLibraryLayout.heroLineWidth)
            Button("Try again") { window.start() }.buttonStyle(VarqSunButtonStyle())
        }
        .multilineTextAlignment(.center)
        .padding(VarqSpacing.pageInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.sky)
    }
}
