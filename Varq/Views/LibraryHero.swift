import SwiftUI

/// The book being read, standing on the horizon in front of its sun. The sun sinks as the book gets read.
struct LibraryHero: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette
    @Environment(\.libraryArrangement) private var arrangement
    @Environment(\.varqTextScale) private var textScale
    @State private var copyHeight: CGFloat = 0
    let book: Book
    let width: CGFloat

    private var status: BookStatus { BookStatus(book: book) }
    private var layout: HeroLayout { arrangement.hero.holding(copyHeight: copyHeight) }
    private var scale: CGFloat { layout.scale(in: width) }
    private var copyWidth: CGFloat { layout.copyWidth(in: width, inset: arrangement.inset) }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            palette.sky
            SunView(
                diameter: layout.sun * scale,
                top: layout.sunTop(progress: status.progress, scale: scale)
            )
            .padding(.trailing, layout.sunTrailing * scale)
            BookCoverImage(book: book, width: layout.cover * scale)
                .coverZoomSource(book)
                .padding(.trailing, layout.coverTrailing * scale)
                .onTapGesture { window.open(book) }
        }
        .overlay(alignment: .topLeading) { copy }
        .frame(height: layout.height)
        .clipped()
        .overlay(alignment: .bottom) { HorizonLine() }
        .contextMenu { BookMenu(book: book) }
    }

    private var copy: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(status.lastReadText)
                .font(VarqTypography.row)
                .foregroundStyle(palette.inkTertiary)
            HeroTitle(title: book.title, width: copyWidth, steps: layout.titles)
                .padding(.top, VarqSpacing.medium)
                .padding(.bottom, VarqSpacing.cozy)
            if !book.hasUnknownAuthor {
                Text(verbatim: book.author)
                    .font(VarqTypography.heroAuthor)
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(arrangement.isLargeText ? 2 : 1)
                    .fixedSize(horizontal: false, vertical: true)
            }
            line
                .fixedSize(horizontal: false, vertical: true)
                .font(VarqTypography.lead)
                .lineSpacing(VarqSpacing.snug)
                .foregroundStyle(palette.inkSecondary)
                .frame(maxWidth: layout.lineWidth, alignment: .leading)
                .padding(.top, VarqSpacing.roomy)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: VarqSpacing.large) { buttons }.fixedSize()
                VStack(alignment: .leading, spacing: VarqSpacing.cozy) { buttons }
            }
            .padding(.top, VarqSpacing.large)
        }
        .frame(width: copyWidth, alignment: .leading)
        .padding(.leading, arrangement.inset)
        .padding(.top, layout.topPadding)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { copyHeight = $0 }
    }

    @ViewBuilder
    private var buttons: some View {
        Button { window.open(book) } label: { Label(status.continueTitle, systemImage: "book") }
            .buttonStyle(VarqSunButtonStyle())
        if book.format != .cbz {
            Button("Contents") { window.open(book, showingContents: true) }
                .buttonStyle(VarqGhostButtonStyle())
        }
    }

    private var line: Text {
        let chapter = status.chapterText.map { Text(verbatim: "\($0). ") } ?? Text(verbatim: "")
        let page = status.pageText.map { Text(verbatim: "\($0), ").font(VarqTypography.leadStrong.font(textScale)).foregroundStyle(palette.ink) } ?? Text(verbatim: "")
        // Kept together, so a line never ends between "40" and "m".
        let timeLeft = status.timeLeftText?.replacingOccurrences(of: " ", with: "\u{00A0}")
        let rest = ["\(status.percentText) read", timeLeft].compactMap { $0 }.joined(separator: ", ")
        return Text("\(chapter)\(page)\(Text(verbatim: "\(rest)."))")
    }
}

/// Long titles step down in size, so the button under them stays put.
struct HeroTitle: View {
    let title: String
    let width: CGFloat
    let steps: [HeroTitleStyle]

    var body: some View {
        let style = HeroTitleStyle.fitting(title, in: width, steps: steps)
        Text(verbatim: title)
            .font(style.font)
            .tracking(style.tracking)
            .lineSpacing(-style.size * VarqTypography.heroLineTightening)
            .lineLimit(style.lineLimit)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The sun, placed by the distance of its top edge from the top of the sky.
struct SunView: View {
    @Environment(\.varqPalette) private var palette
    let diameter: CGFloat
    let top: CGFloat

    var body: some View {
        Circle()
            .fill(palette.skySun)
            .frame(width: diameter, height: diameter)
            .frame(maxHeight: .infinity, alignment: .top)
            .offset(y: top)
            .accessibilityHidden(true)
    }
}

struct HorizonLine: View {
    @Environment(\.varqPalette) private var palette

    var body: some View {
        palette.inkTertiary
            .opacity(palette.isIncreasedContrast ? 1 : VarqOpacity.horizon)
            .frame(height: VarqSpacing.hairline)
            .accessibilityHidden(true)
    }
}

/// One line for the current book when the shelf needs the room.
struct LibraryContinueStrip: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette
    @Environment(\.libraryArrangement) private var arrangement
    let book: Book

    var body: some View {
        let status = BookStatus(book: book)
        HStack(spacing: VarqSpacing.cozy) {
            BookCoverImage(book: book, width: VarqLibraryLayout.stripCoverWidth).coverZoomSource(book)
            Text(verbatim: book.title).font(VarqTypography.stripTitle)
            Text([status.chapterText, status.detailText].compactMap { $0 }.joined(separator: " · "))
                .font(VarqTypography.control)
                .foregroundStyle(palette.inkTertiary)
            Spacer(minLength: VarqSpacing.small)
            Button("Continue") { window.open(book) }
                .buttonStyle(VarqSunButtonStyle(size: .small))
        }
        .lineLimit(1)
        .padding(.leading, arrangement.inset)
        .padding(.trailing, VarqLibraryLayout.barTrailingPadding)
        .scaledFrame(height: VarqLibraryLayout.stripHeight)
        .background(palette.sky)
        .overlay(alignment: .bottom) { HorizonLine() }
        .contextMenu { BookMenu(book: book) }
    }
}
