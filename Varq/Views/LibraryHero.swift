import SwiftUI

/// The book being read, standing on the horizon in front of its sun. The sun sinks as the book gets read.
struct LibraryHero: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette
    let book: Book
    let width: CGFloat

    private var status: BookStatus { BookStatus(book: book) }
    private var scale: CGFloat {
        min(max(width / VarqLibraryLayout.heroArtReferenceWidth, VarqLibraryLayout.heroArtMinimumScale), 1)
    }
    private var coverWidth: CGFloat { VarqLibraryLayout.heroCoverWidth * scale }
    private var copyWidth: CGFloat {
        let artWidth = (VarqLibraryLayout.heroSun + VarqLibraryLayout.heroSunTrailing) * scale
        let room = width - VarqSpacing.pageInset - artWidth - VarqSpacing.regular
        return min(max(room, VarqLibraryLayout.heroCopyMinimumWidth), VarqLibraryLayout.heroCopyWidth)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            palette.sky
            SunView(
                diameter: VarqLibraryLayout.heroSun * scale,
                top: VarqLibraryLayout.heroHeight
                    - (VarqLibraryLayout.heroHeight - VarqLibraryLayout.heroSunHighest - VarqLibraryLayout.heroSunTravel * status.progress) * scale
            )
            .padding(.trailing, VarqLibraryLayout.heroSunTrailing * scale)
            BookCoverImage(book: book, width: coverWidth)
                .coverZoomSource(book)
                .padding(.trailing, VarqLibraryLayout.heroCoverTrailing * scale)
                .onTapGesture { window.open(book) }
        }
        .overlay(alignment: .topLeading) { copy }
        .frame(height: VarqLibraryLayout.heroHeight)
        .clipped()
        .overlay(alignment: .bottom) { HorizonLine() }
        .contextMenu { BookMenu(book: book) }
    }

    private var copy: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(status.lastReadText)
                .font(VarqTypography.row)
                .foregroundStyle(palette.inkTertiary)
            HeroTitle(title: book.title, width: copyWidth)
                .padding(.top, VarqSpacing.medium)
                .padding(.bottom, VarqSpacing.cozy)
            if !book.hasUnknownAuthor {
                Text(verbatim: book.author)
                    .font(VarqTypography.heroAuthor)
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
            }
            line
                .font(VarqTypography.lead)
                .lineSpacing(VarqSpacing.snug)
                .foregroundStyle(palette.inkSecondary)
                .frame(maxWidth: VarqLibraryLayout.heroLineWidth, alignment: .leading)
                .padding(.top, VarqSpacing.roomy)
            HStack(spacing: VarqSpacing.large) {
                Button { window.open(book) } label: { Label(status.continueTitle, systemImage: "book") }
                    .buttonStyle(VarqSunButtonStyle())
                if book.format != .cbz {
                    Button("Contents") { window.open(book, showingContents: true) }
                        .buttonStyle(VarqGhostButtonStyle())
                }
            }
            .fixedSize()
            .padding(.top, VarqSpacing.large)
        }
        .frame(width: copyWidth, alignment: .leading)
        .padding(.leading, VarqSpacing.pageInset)
        .padding(.top, VarqLibraryLayout.heroTopPadding)
    }

    private var line: Text {
        let chapter = status.chapterText.map { Text(verbatim: "\($0). ") } ?? Text(verbatim: "")
        let page = status.pageText.map { Text(verbatim: "\($0), ").font(VarqTypography.leadStrong).foregroundStyle(palette.ink) } ?? Text(verbatim: "")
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

    var body: some View {
        let style = HeroTitleStyle.fitting(title, in: width)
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
            .fill(palette.sun)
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
        .padding(.leading, VarqSpacing.pageInset)
        .padding(.trailing, VarqLibraryLayout.barTrailingPadding)
        .frame(height: VarqLibraryLayout.stripHeight)
        .background(palette.sky)
        .overlay(alignment: .bottom) { HorizonLine() }
        .contextMenu { BookMenu(book: book) }
    }
}
