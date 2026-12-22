import SwiftUI

/// A book's cover at any size, or its title set in type when it has none.
struct BookCoverImage: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.displayScale) private var displayScale
    let book: Book
    let width: CGFloat
    @State private var loaded: (byteCount: Int, image: CGImage?)?

    var body: some View {
        content
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: VarqRadius.cover))
            .overlay {
                if palette.isIncreasedContrast {
                    RoundedRectangle(cornerRadius: VarqRadius.cover).strokeBorder(palette.ink)
                }
            }
            .accessibilityHidden(true)
    }

    private var height: CGFloat { width / VarqLibraryLayout.coverAspectRatio }
    private var maximumPixels: Int { Int((height * displayScale).rounded(.up)) }

    @ViewBuilder
    private var content: some View {
        if let data = book.coverImageData {
            ZStack {
                if let image = image(for: data) {
                    Image(decorative: image, scale: displayScale)
                        .resizable()
                        .scaledToFill()
                } else if loaded?.byteCount == data.count {
                    // The file's cover can't be drawn.
                    TypesetCover(book: book, width: width)
                } else {
                    palette.field
                }
            }
            .task(id: data.count) {
                let image = await CoverThumbnailService.shared.thumbnail(for: book.id, data: data, maximumPixels: maximumPixels)
                guard !Task.isCancelled else { return }
                loaded = (data.count, image)
            }
        } else {
            TypesetCover(book: book, width: width)
        }
    }

    private func image(for data: Data) -> CGImage? {
        if let loaded, loaded.byteCount == data.count { return loaded.image }
        return CoverThumbnailService.shared.cachedThumbnail(for: book.id, data: data, maximumPixels: maximumPixels)
    }
}

/// Laid out once at the shelf's size and scaled, so a small copy matches the big one.
private struct TypesetCover: View {
    let book: Book
    let width: CGFloat

    var body: some View {
        let scale = width / VarqLibraryLayout.typesetReferenceWidth
        VStack(alignment: .leading, spacing: VarqSpacing.compact) {
            Text(verbatim: book.title)
                .font(VarqTypography.typesetTitle)
                .lineLimit(5)
                .minimumScaleFactor(0.8)
            if !book.hasUnknownAuthor {
                Text(verbatim: book.author)
                    .font(VarqTypography.micro)
                    .lineLimit(2)
                    .opacity(VarqOpacity.typesetAuthor)
            }
            Spacer(minLength: 0)
            Text(book.format.rawValue.uppercased())
                .font(VarqTypography.microStrong)
                .tracking(VarqTypography.formatTracking)
                .opacity(VarqOpacity.typesetFormat)
        }
        .varqFixedTextSize()
        .foregroundStyle(Color.varqTypesetInk)
        .multilineTextAlignment(.leading)
        .padding(VarqLibraryLayout.typesetPadding)
        .frame(
            width: VarqLibraryLayout.typesetReferenceWidth,
            height: VarqLibraryLayout.typesetReferenceWidth / VarqLibraryLayout.coverAspectRatio,
            alignment: .topLeading
        )
        .background(background)
        .scaleEffect(scale)
        .frame(width: width, height: width / VarqLibraryLayout.coverAspectRatio)
    }

    private var background: Color {
        guard !book.hasUnknownAuthor else { return .varqTypesetUnknownCover }
        // Stable between launches, unlike hashValue.
        let seed = book.title.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF }
        return Color.varqTypesetCovers[seed % Color.varqTypesetCovers.count]
    }
}
