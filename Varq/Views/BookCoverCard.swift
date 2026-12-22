import SwiftUI

/// A book on the shelf.
struct BookCoverCard: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.varqTextScale) private var textScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(AppSettingsKey.showsReadingProgress, store: AppEnvironment.defaults) private var showsReadingProgress = true
    @AppStorage(AppSettingsKey.showsPrivateBookBadges, store: AppEnvironment.defaults) private var showsPrivateBookBadges = true
    @State private var isHovered = false

    let book: Book
    let width: CGFloat
    /// The text stands beside the cover instead of under it.
    var isListed = false
    var isMissing = false
    var isSelected = false
    var hasCursor = false
    var addDetails: () -> Void = {}

    var body: some View {
        Group {
            if isListed {
                HStack(alignment: .top, spacing: VarqSpacing.regular) {
                    cover
                    VStack(alignment: .leading, spacing: VarqSpacing.compact) {
                        progressBar.padding(.top, VarqSpacing.tight)
                        details
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: VarqSpacing.compact) {
                    cover
                    progressBar
                    details
                }
            }
        }
        .multilineTextAlignment(.leading)
        .frame(width: width, alignment: .leading)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .animation(reduceMotion ? nil : VarqMotion.direct, value: isHovered)
        .help(book.title)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isMissing ? "\(status.accessibilityText), file missing" : status.accessibilityText)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private var coverWidth: CGFloat { isListed ? VarqLibraryLayout.listCoverWidth : width }

    private var details: some View {
        VStack(alignment: .leading, spacing: VarqSpacing.tight) {
            Text(verbatim: book.title)
                .font(VarqTypography.bookTitle)
                .foregroundStyle(palette.ink)
                .lineLimit(textScale.isGrown ? 3 : 2)
            author
            Text(isMissing ? "Locate…" : showsReadingProgress ? status.shortText : " ")
                .font(isNew ? VarqTypography.captionStrong : VarqTypography.captionMedium)
                .foregroundStyle(isNew ? palette.accentInk : palette.inkSecondary)
        }
    }

    private var status: BookStatus { BookStatus(book: book) }
    private var isNew: Bool { book.readingState == .notStarted && !isMissing }
    private var isRaised: Bool { isHovered || isSelected || hasCursor }

    @ViewBuilder
    private var author: some View {
        if book.hasUnknownAuthor {
            HStack(spacing: VarqSpacing.tight) {
                Text("No author ·")
                Button("Add details", action: addDetails)
                    .buttonStyle(.plain)
                    .underline()
            }
            .font(VarqTypography.caption)
            .foregroundStyle(palette.inkTertiary)
            .lineLimit(1)
        } else {
            Text(verbatim: book.author)
                .font(VarqTypography.caption)
                .foregroundStyle(palette.inkTertiary)
                .lineLimit(1)
        }
    }

    private var cover: some View {
        BookCoverImage(book: book, width: coverWidth)
            .coverZoomSource(book)
            .opacity(isMissing ? VarqLibraryLayout.missingCoverOpacity : 1)
            .saturation(isMissing ? 0 : 1)
            .overlay {
                if isMissing {
                    VStack(spacing: VarqSpacing.compact) {
                        Image(systemName: "exclamationmark")
                            .font(VarqTypography.leadStrong)
                            .foregroundStyle(Color.varqOnDestructive)
                            .frame(width: VarqLibraryLayout.warningBadge, height: VarqLibraryLayout.warningBadge)
                            .background(Color.varqErrorIcon, in: Circle())
                        Text("File missing")
                            .font(VarqTypography.captionStrong)
                            .foregroundStyle(palette.ink)
                    }
                }
            }
            .overlay(alignment: .topTrailing) {
                if book.isPrivate, showsPrivateBookBadges {
                    Image(systemName: "lock")
                        .font(VarqTypography.microStrong)
                        .foregroundStyle(Color.varqOnCoverBadge)
                        .frame(width: VarqLibraryLayout.coverBadge, height: VarqLibraryLayout.coverBadge)
                        .background(Color.varqCoverBadge, in: Circle())
                        .padding(VarqSpacing.snug)
                }
            }
            .varqFixedTextSize()
            .varqFocusRing(isRaised, radius: VarqRadius.cover)
            .background {
                if isRaised {
                    RoundedRectangle(cornerRadius: VarqRadius.cover)
                        .fill(palette.land)
                        .shadow(color: .varqCardShadow, radius: VarqSpacing.cozy, y: VarqSpacing.compact)
                }
            }
            .offset(y: isRaised && !reduceMotion ? -VarqLibraryLayout.hoverLift : 0)
    }

    private var progressBar: some View {
        Capsule()
            .fill(palette.ink.opacity(VarqLibraryLayout.progressTrackOpacity))
            .overlay(alignment: .leading) {
                GeometryReader { track in
                    Capsule()
                        .fill(palette.isIncreasedContrast ? palette.ink : palette.sun)
                        .frame(width: track.size.width * status.progress)
                }
            }
            .frame(height: VarqLibraryLayout.progressHeight)
            .opacity(showsReadingProgress && book.readingProgress != nil && !isMissing ? 1 : 0)
    }
}
