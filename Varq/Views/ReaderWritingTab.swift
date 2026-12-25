import SwiftUI

/// The book's notebook, then every page with handwriting on it in reading order.
struct ReaderWritingTab: View {
    @Environment(\.varqPalette) private var palette
    let model: ReaderViewModel

    var body: some View {
        let pages = model.ink.writtenPages
        let notePages = model.notebook.pages
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                Button { Task { await model.addNotePage() } } label: {
                    Label("New note page", systemImage: "plus").frame(maxWidth: .infinity)
                }
                .buttonStyle(VarqGhostButtonStyle(font: VarqTypography.controlMedium))
                .padding(.horizontal, VarqSpacing.regular)
                .padding(.vertical, VarqSpacing.compact)
                if !notePages.isEmpty { heading("Note pages") }
                ForEach(Array(notePages.enumerated()), id: \.element.id) { index, page in
                    let place = model.place(spineIndex: page.spineIndex, textOffset: page.textOffset)
                    ReaderWritingRow(
                        drawing: page.drawingData, title: "Note page \(index + 1)",
                        details: [place.page.map { "Added on page \($0)" }, ReaderAnnotation.dateLabel(page.dateModified)],
                        isCurrent: false, deleteTitle: "Delete note page",
                        open: { model.notebook.open(page) }, delete: { model.notebook.delete(page) }
                    )
                }
                if !pages.isEmpty { heading("In the book") }
                ForEach(pages) { page in
                    let place = model.place(spineIndex: page.spineIndex, textOffset: page.textOffset)
                    ReaderWritingRow(
                        drawing: page.drawingData, title: place.chapter,
                        details: [place.page.map { "Page \($0)" }, ReaderAnnotation.dateLabel(page.dateModified)],
                        isCurrent: model.ink.isOnScreen(page), deleteTitle: "Delete writing",
                        open: { Task { await model.show(spineIndex: page.spineIndex, textOffset: page.textOffset) } },
                        delete: { Task { await model.ink.delete(page) } }
                    )
                }
                if pages.isEmpty, notePages.isEmpty {
                    ReaderPanelMessage(title: "No writing yet", message: "Tap the pencil in the bar to write on the book's page, or add a note page of your own.")
                }
            }
            .padding(.bottom, VarqSpacing.regular)
        }
    }

    private func heading(_ title: String) -> some View {
        Text(title)
            .font(VarqTypography.captionStrong)
            .foregroundStyle(palette.inkSecondary)
            .padding(EdgeInsets(top: VarqSpacing.cozy, leading: VarqSpacing.regular, bottom: VarqSpacing.tight, trailing: VarqSpacing.regular))
            .accessibilityAddTraits(.isHeader)
    }
}

private struct ReaderWritingRow: View {
    @Environment(\.varqPalette) private var palette
    let drawing: Data
    let title: String?
    let details: [String?]
    let isCurrent: Bool
    let deleteTitle: String
    let open: () -> Void
    let delete: () -> Void

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: VarqSpacing.snug) {
                InkPreview(data: drawing)
                    .frame(maxWidth: .infinity)
                    .frame(height: VarqReaderLayout.writingPreviewHeight)
                    .background(palette.land, in: RoundedRectangle(cornerRadius: VarqRadius.small))
                    .overlay { RoundedRectangle(cornerRadius: VarqRadius.small).strokeBorder(palette.rule) }
                if let title { Text(title).font(VarqTypography.controlMedium).lineLimit(1) }
                Text(details.compactMap { $0 }.joined(separator: " · "))
                    .font(VarqTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
            }
            .padding(.horizontal, VarqSpacing.regular)
            .padding(.vertical, VarqSpacing.small)
            .background(isCurrent ? palette.selection : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu { Button(deleteTitle, role: .destructive, action: delete) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .accessibilityAction(named: deleteTitle, delete)
    }
}

/// Handwriting without its page, as large as fits.
struct InkPreview: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var image: PlatformImage?
    let data: Data

    var body: some View {
        ZStack {
            if let image { Image(platformImage: image).resizable().scaledToFit().padding(VarqSpacing.compact) }
        }
        .task(id: [data.hashValue, colorScheme.hashValue]) {
            image = PageInkService().preview(of: data, isOnDark: colorScheme == .dark)
        }
        .accessibilityHidden(true)
    }
}
