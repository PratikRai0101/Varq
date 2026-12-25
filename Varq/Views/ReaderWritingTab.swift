import SwiftUI

/// Every page with handwriting on it, in reading order.
struct ReaderWritingTab: View {
    let model: ReaderViewModel

    var body: some View {
        let pages = model.ink.writtenPages
        if pages.isEmpty {
            ReaderPanelMessage(title: "No writing yet", message: "Tap the pencil in the bar to write on a page.")
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(pages) { page in
                        ReaderWritingRow(
                            drawing: page.drawingData, place: model.place(spineIndex: page.spineIndex, textOffset: page.textOffset),
                            date: page.dateModified, isCurrent: model.ink.isOnScreen(page),
                            open: { Task { await model.show(spineIndex: page.spineIndex, textOffset: page.textOffset) } },
                            delete: { Task { await model.ink.delete(page) } }
                        )
                    }
                }
                .padding(.bottom, VarqSpacing.regular)
            }
        }
    }
}

private struct ReaderWritingRow: View {
    @Environment(\.varqPalette) private var palette
    let drawing: Data
    let place: (page: Int?, chapter: String?)
    let date: Date
    let isCurrent: Bool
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
                if let chapter = place.chapter { Text(chapter).font(VarqTypography.controlMedium).lineLimit(1) }
                Text([place.page.map { "Page \($0)" }, ReaderAnnotation.dateLabel(date)].compactMap { $0 }.joined(separator: " · "))
                    .font(VarqTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
            }
            .padding(.horizontal, VarqSpacing.regular)
            .padding(.vertical, VarqSpacing.small)
            .background(isCurrent ? palette.selection : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu { Button("Delete writing", role: .destructive, action: delete) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .accessibilityAction(named: "Delete writing", delete)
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
