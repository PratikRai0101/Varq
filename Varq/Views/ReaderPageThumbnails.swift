import SwiftUI

/// One page as a small picture, drawn when it scrolls into view.
struct ReaderPageThumbnail: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.displayScale) private var displayScale
    let model: ReaderViewModel
    let index: Int
    let size: CGSize
    @State private var image: PlatformImage?

    var body: some View {
        ZStack {
            if let image {
                Image(platformImage: image).resizable().scaledToFit()
            } else {
                palette.field
            }
        }
        .frame(width: size.width, height: size.height)
        .einkPaper(model.isEink)
        .task(id: index) {
            image = await model.thumbnail(ofPage: index, fitting: CGSize(width: size.width * displayScale, height: size.height * displayScale))
        }
    }
}

/// A PDF's pages, one under the other.
struct PDFPageColumn: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let model: ReaderViewModel

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: VarqSpacing.medium) {
                    ForEach(0..<(model.pagePosition?.pageCount ?? 0), id: \.self) { index in page(index).id(index) }
                }
                .padding(.vertical, VarqSpacing.medium)
                .frame(maxWidth: .infinity)
            }
            .onAppear { proxy.scrollTo(current, anchor: .center) }
            .onChange(of: current) {
                withAnimation(reduceMotion ? nil : VarqMotion.direct) { proxy.scrollTo(current, anchor: .center) }
            }
        }
    }

    private var current: Int { (model.pagePosition?.firstPage ?? 1) - 1 }

    private func page(_ index: Int) -> some View {
        let isCurrent = index == current
        return Button { Task { await model.goToPage(index + 1) } } label: {
            VStack(spacing: VarqSpacing.compact) {
                ReaderPageThumbnail(model: model, index: index, size: VarqReaderLayout.pageThumb)
                    .overlay {
                        if isCurrent {
                            Rectangle()
                                .strokeBorder(palette.ink, lineWidth: VarqStroke.focus)
                                .padding(-(VarqStroke.focus + VarqStroke.focusGap))
                        }
                    }
                Text("\(index + 1)")
                    .font(isCurrent ? VarqTypography.captionStrong : VarqTypography.caption)
                    .monospacedDigit()
                    .foregroundStyle(isCurrent ? palette.ink : palette.inkSecondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \(index + 1)")
        .accessibilityAddTraits(isCurrent ? [.isButton, .isSelected] : .isButton)
    }
}
