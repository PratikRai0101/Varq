import SwiftUI

/// While a book is being unpacked or unlocked. Most open before this has a chance to show.
struct ReaderOpeningView: View {
    @Environment(\.varqPalette) private var palette
    let book: Book
    let cancel: () -> Void

    var body: some View {
        VStack(spacing: VarqSpacing.medium) {
            skeleton.padding(.bottom, VarqSpacing.large)
            Text("Opening \(book.title)")
                .font(VarqTypography.noticeTitle)
                .lineLimit(2)
                .accessibilityAddTraits(.isHeader)
            if !book.hasUnknownAuthor {
                Text(book.author).font(VarqTypography.row).foregroundStyle(palette.inkSecondary)
            }
            ProgressView()
                .progressViewStyle(.linear)
                .tint(palette.sun)
                .frame(width: VarqReaderLayout.openingBar.width)
                .accessibilityLabel("Opening")
            Text("Large scans take a moment the first time.")
                .font(VarqTypography.control)
                .foregroundStyle(palette.inkSecondary)
            Button("Cancel", action: cancel)
                .buttonStyle(VarqGhostButtonStyle())
                .keyboardShortcut(.cancelAction)
        }
        .multilineTextAlignment(.center)
        .padding(VarqSpacing.pageInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.land)
    }

    private var skeleton: some View {
        VStack(alignment: .leading, spacing: VarqSpacing.medium) {
            ForEach(0..<VarqReaderLayout.skeletonLines, id: \.self) { line in
                Capsule()
                    .fill(palette.rule)
                    .frame(height: VarqReaderLayout.skeletonLine)
                    // Every few lines a paragraph ends early.
                    .padding(.trailing, line % 5 == 4 ? VarqSpacing.pageInset * 2 : 0)
            }
            Spacer(minLength: 0)
        }
        .padding(VarqSpacing.extraLarge)
        .frame(width: VarqReaderLayout.skeleton.width)
        .frame(maxHeight: VarqReaderLayout.skeleton.height)
        .background(palette.raised, in: RoundedRectangle(cornerRadius: VarqRadius.cover))
        .overlay { RoundedRectangle(cornerRadius: VarqRadius.cover).strokeBorder(palette.rule) }
        .accessibilityHidden(true)
    }
}

/// A book that can't be shown: why, what is safe, and what to do about it.
struct ReaderProblemView<Actions: View>: View {
    @Environment(\.varqPalette) private var palette
    let title: String
    let message: Text
    var detail: String?
    @ViewBuilder let actions: Actions

    var body: some View {
        VStack(spacing: VarqSpacing.regular) {
            Image(systemName: "exclamationmark.triangle")
                .font(VarqTypography.sectionTitle)
                .frame(width: VarqReaderLayout.missingSymbol, height: VarqReaderLayout.missingSymbol)
                .foregroundStyle(palette.danger)
                .background(palette.danger.opacity(VarqOpacity.dangerTint), in: Circle())
                .accessibilityHidden(true)
            Text(title)
                .font(VarqTypography.stateTitle)
                .tracking(VarqTypography.titleTracking)
                .accessibilityAddTraits(.isHeader)
            message
                .font(VarqTypography.lead)
                .lineSpacing(VarqTypography.bodyLineSpacing)
                .foregroundStyle(palette.inkSecondary)
                .frame(maxWidth: VarqReaderLayout.stateTextWidth)
            if let detail {
                Text(detail)
                    .font(VarqTypography.path)
                    .foregroundStyle(palette.inkSecondary)
                    .textSelection(.enabled)
                    .lineLimit(2)
                    .truncationMode(.middle)
                    .padding(.horizontal, VarqSpacing.cozy)
                    .padding(.vertical, VarqSpacing.snug)
                    .background(palette.field, in: RoundedRectangle(cornerRadius: VarqRadius.small))
                    .frame(maxWidth: VarqReaderLayout.stateTextWidth)
            }
            HStack(spacing: VarqSpacing.large) { actions }.padding(.top, VarqSpacing.compact)
        }
        .multilineTextAlignment(.center)
        .padding(VarqSpacing.pageInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.land)
    }
}

/// A book whose file has gone from the library folder.
struct BookMissingView: View {
    @Environment(LibraryWindowViewModel.self) private var window
    let book: Book
    let close: () -> Void

    var body: some View {
        ReaderProblemView(
            title: "Varq can't find this book's file",
            message: message,
            detail: "Last seen at \((window.url(for: book).path as NSString).abbreviatingWithTildeInPath)"
        ) {
            Button("Locate file…") { window.locateFile(for: book) }.buttonStyle(VarqSunButtonStyle())
            Button("Remove from library…") { window.booksToDelete = [book] }.buttonStyle(VarqGhostButtonStyle())
        }
        .overlay(alignment: .top) { ReaderBar(title: book.title, close: close) {} }
    }

    private var message: Text {
        let start = Text("It may have been moved or deleted outside Varq.")
        guard let marks = window.annotationSummary(for: [book]) else { return start }
        return start + Text(" Your ") + Text("\(marks.text) \(marks.isOne ? "is" : "are") safe").bold()
            + Text(marks.isOne ? "; it comes back as soon as the file does." : "; they come back as soon as the file does.")
    }
}
