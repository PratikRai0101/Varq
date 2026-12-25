import SwiftUI

/// The band over the page: the way back, the title and the reader's tools.
struct ReaderBar<Tools: View>: View {
    @Environment(\.varqPalette) private var palette
    let title: String
    var backTitle = "Library"
    let close: () -> Void
    @ViewBuilder let tools: Tools

    var body: some View {
        BarLayout(gap: VarqReaderLayout.titleMinimumGap) {
            ReaderBackButton(title: backTitle, action: close)
            Text(title)
                .font(VarqTypography.controlMedium)
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .help(title)
            HStack(spacing: VarqReaderLayout.toolSpacing) { tools }.fixedSize()
        }
        .padding(VarqReaderLayout.barPadding)
        .scaledFrame(height: VarqReaderLayout.barHeight)
        .padding(.top, VarqReaderLayout.barTopMargin)
        .environment(\.varqBarButtonHeight, VarqReaderLayout.toolHeight)
        .contentShape(Rectangle())
        .varqBarTextSize()
    }
}

/// Puts the title in the middle of the window, or of the space that is left when the tools need more than half.
private struct BarLayout: Layout {
    let gap: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let ideal = sizes.map(\.width).reduce(0, +) + gap * 2
        return CGSize(width: proposal.width ?? ideal, height: proposal.height ?? sizes.map(\.height).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let leading = subviews[0].sizeThatFits(.unspecified).width
        let trailing = subviews[2].sizeThatFits(.unspecified).width
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading, proposal: .unspecified)
        subviews[2].place(at: CGPoint(x: bounds.maxX, y: bounds.midY), anchor: .trailing, proposal: .unspecified)

        let space = (bounds.minX + leading + gap)...max(bounds.minX + leading + gap, bounds.maxX - trailing - gap)
        let ideal = subviews[1].sizeThatFits(.unspecified).width
        let width = min(ideal, space.upperBound - space.lowerBound)
        guard width >= min(ideal, VarqReaderLayout.titleMinimumWidth) else {
            // A few letters of a title say nothing, so it makes way for the tools.
            return subviews[1].place(at: CGPoint(x: bounds.minX, y: bounds.minY - bounds.height * 4), proposal: .zero)
        }
        let x = min(max(bounds.midX - width / 2, space.lowerBound), space.upperBound - width)
        subviews[1].place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: ProposedViewSize(width: width, height: nil))
    }
}

struct ReaderBackButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: VarqSpacing.snug) {
                Image(systemName: "chevron.left").font(VarqTypography.microStrong)
                Text(title)
            }
        }
        .buttonStyle(VarqBarButtonStyle())
        .fixedSize()
    }
}

/// A tool drawn as a symbol, with its name for VoiceOver and the tooltip.
struct ReaderToolButton: View {
    let title: String
    let symbol: String
    var isOn = false
    var help: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).frame(minWidth: VarqReaderLayout.toolMinimumWidth - VarqSpacing.roomy)
        }
        .buttonStyle(VarqBarButtonStyle(isOn: isOn))
        .accessibilityLabel(title)
        .accessibilityShowsLargeContentViewer { Label(title, systemImage: symbol) }
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .help(help ?? title)
    }
}

struct ReaderToolSeparator: View {
    @Environment(\.varqPalette) private var palette

    var body: some View {
        palette.rule
            .frame(width: VarqSpacing.hairline, height: VarqReaderLayout.toolSeparatorHeight)
            .padding(.horizontal, VarqSpacing.tight)
            .accessibilityHidden(true)
    }
}

struct ReaderAssistantButton: View {
    let screen: ReaderScreen

    var body: some View {
        Button { screen.toggleAssistant() } label: {
            HStack(spacing: VarqSpacing.compact) {
                Image(systemName: "text.bubble")
                if screen.namesAssistant { Text("Assistant") }
            }
        }
        .buttonStyle(VarqBarButtonStyle(isOn: screen.isAssistantShown))
        .accessibilityLabel("Assistant")
        .accessibilityShowsLargeContentViewer { Label("Assistant", systemImage: "text.bubble") }
        .accessibilityAddTraits(screen.isAssistantShown ? .isSelected : [])
        .help("Explain, simplify and summarize on this \(VarqDevice.name)")
    }
}

/// The tools every book with text has. PDFs put their page and zoom controls in between.
struct ReaderTextTools<Middle: View>: View {
    let model: ReaderViewModel
    let screen: ReaderScreen
    @ViewBuilder let middle: Middle

    var body: some View {
        ReaderToolButton(
            title: "Contents, highlights and notes", symbol: "sidebar.left", isOn: screen.isSidebarShown,
            help: "Contents, highlights and notes (⌘T)", action: screen.toggleSidebar
        )
        middle
        ReaderBookmarkButton(model: model)
        ReaderToolButton(title: "Add a note", symbol: "square.and.pencil", help: "Add a note to the selected text or this page") {
            Task { await model.beginNote() }
        }
        ReaderWriteButton(model: model)
        ReaderAssistantButton(screen: screen)
    }
}

struct ReaderBookmarkButton: View {
    let model: ReaderViewModel

    var body: some View {
        let isMarked = model.bookmarks.isPageMarked
        ReaderToolButton(
            title: isMarked ? "Remove bookmark" : "Bookmark this page", symbol: isMarked ? "bookmark.fill" : "bookmark",
            help: isMarked ? "Remove bookmark (⌘D)" : "Bookmark this page (⌘D)"
        ) { Task { await model.toggleBookmark() } }
    }
}

/// Turns the page into paper. Only the iPad has something to write with.
struct ReaderWriteButton: View {
    let model: ReaderViewModel

    var body: some View {
        if VarqDevice.isTouch {
            ReaderToolButton(title: "Write on the page", symbol: "pencil.tip.crop.circle") { Task { await model.startWriting() } }
        }
    }
}

/// Replaces the other tools while writing. Pens and the eraser are in the system's own palette.
struct ReaderWritingTools: View {
    let model: ReaderViewModel

    var body: some View {
        ReaderToolButton(title: "New note page", symbol: "doc.badge.plus") { Task { await model.addNotePage() } }
        ReaderToolSeparator()
        ReaderHistoryButtons(history: model.ink.history)
        ReaderToolSeparator()
        Button("Done", action: model.ink.stopWriting).buttonStyle(VarqBarButtonStyle(isOn: true))
    }
}

struct ReaderHistoryButtons: View {
    let history: InkHistory

    var body: some View {
        ReaderToolButton(title: "Undo", symbol: "arrow.uturn.backward", action: history.undo).disabled(!history.canUndo)
        ReaderToolButton(title: "Redo", symbol: "arrow.uturn.forward", action: history.redo).disabled(!history.canRedo)
    }
}

struct ReaderAppearanceButton: View {
    @Bindable var screen: ReaderScreen
    let model: ReaderViewModel

    var body: some View {
        Button { screen.isAppearanceShown.toggle() } label: {
            Text("Aa").font(VarqTypography.toneSample)
        }
        .buttonStyle(VarqBarButtonStyle(isOn: screen.isAppearanceShown))
        .accessibilityLabel("Page and text")
        .help("Page and text")
        .popover(isPresented: $screen.isAppearanceShown, arrowEdge: VarqControlSize.popoverEdge) {
            ReaderAppearancePopover(model: model).readerPalette(for: model)
        }
    }
}

private struct ReaderPaletteModifier: ViewModifier {
    @Environment(\.varqDarkTheme) private var nightStyle
    @Environment(\.colorSchemeContrast) private var contrast
    let model: ReaderViewModel

    func body(content: Content) -> some View {
        let isIncreased = contrast == .increased
        let page = model.readingAppearance.palette
        let palette = model.supportsComicControls && !model.isEink
            ? VarqPalette.comic(nightStyle, increasedContrast: isIncreased)
            : VarqPalette.reader(page, increasedContrast: isIncreased)
        content
            .environment(\.varqPalette, palette)
            .environment(\.colorScheme, model.isOnDarkGround ? .dark : .light)
            .tint(palette.ink)
            .foregroundStyle(palette.ink)
            .einkScreen(model.isEink)
    }
}

extension View {
    /// Everything around a page takes its colours from the page. Comics sit on a dark stage.
    func readerPalette(for model: ReaderViewModel) -> some View { modifier(ReaderPaletteModifier(model: model)) }
}
