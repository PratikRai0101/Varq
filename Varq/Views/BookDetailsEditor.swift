import SwiftUI

/// Title, author and cover, with a way back to what the file says.
struct BookDetailsEditor: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var details: BookDetailsViewModel
    let save: (BookDetailsViewModel) -> Void

    init(book: Book, fileURL: URL, save: @escaping (BookDetailsViewModel) -> Void) {
        _details = State(initialValue: BookDetailsViewModel(book: book, fileURL: fileURL))
        self.save = save
    }

    var body: some View {
        VStack(alignment: .leading, spacing: VarqSpacing.regular) {
            Text("Edit details").font(VarqTypography.leadStrong).accessibilityAddTraits(.isHeader)
            HStack(alignment: .top, spacing: VarqSpacing.roomy) {
                VStack(spacing: VarqSpacing.small) {
                    CoverPreview(data: details.coverImageData, book: details.book)
                    Button("Change…") { Task { await details.chooseCover() } }.buttonStyle(VarqSheetButtonStyle())
                }
                VStack(alignment: .leading, spacing: VarqSpacing.snug) {
                    label("Title")
                    TextField("Title", text: $details.title).varqField()
                    label("Author").padding(.top, VarqSpacing.compact)
                    TextField("Author", text: $details.author, prompt: Text("Unknown author").foregroundStyle(palette.inkTertiary)).varqField()
                    if let text = details.fileDetailsText {
                        Text(verbatim: text)
                            .font(VarqTypography.caption)
                            .foregroundStyle(palette.inkTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, VarqSpacing.compact)
                        Button("Reset to file's details") { details.resetToFileDetails() }
                            .buttonStyle(.plain)
                            .underline()
                            .font(VarqTypography.captionMedium)
                    }
                }
            }
            HStack(spacing: VarqSpacing.compact) {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .buttonStyle(VarqSheetButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    save(details)
                    dismiss()
                }
                .buttonStyle(VarqSheetButtonStyle(role: .primary))
                .keyboardShortcut(.defaultAction)
                .disabled(!details.canSave)
            }
        }
        .varqSheet()
        .task { await details.loadFileDetails() }
    }

    private func label(_ text: String) -> some View {
        Text(text).font(VarqTypography.captionStrong).foregroundStyle(palette.inkTertiary)
    }
}

private struct CoverPreview: View {
    @Environment(\.displayScale) private var displayScale
    let data: Data?
    let book: Book
    @State private var image: CGImage?

    var body: some View {
        let size = CGSize(width: VarqSheetLayout.detailsCoverWidth, height: VarqSheetLayout.detailsCoverWidth / VarqLibraryLayout.coverAspectRatio)
        Group {
            if let image, data != nil {
                Image(decorative: image, scale: displayScale).resizable().scaledToFill()
            } else {
                BookCoverImage(book: book, width: size.width)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: VarqRadius.cover))
        .task(id: data) {
            guard let data else { return }
            // A cover that isn't saved yet has no book to be cached under.
            image = await CoverThumbnailService.shared.thumbnail(for: UUID(), data: data, maximumPixels: Int(size.height * displayScale))
        }
        .accessibilityHidden(true)
    }
}
