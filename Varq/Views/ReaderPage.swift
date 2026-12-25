import SwiftUI

/// The book title and chapter over an EPUB page.
struct ReaderRunningHead: View {
    @Environment(\.varqPalette) private var palette
    let model: ReaderViewModel

    var body: some View {
        HStack(spacing: VarqSpacing.large) {
            Text(model.bookTitle)
            Spacer(minLength: 0)
            if let chapter = model.currentChapter { Text(chapter.title) }
        }
        .font(VarqTypography.furniture)
        .tracking(VarqTypography.furnitureTracking)
        .foregroundStyle(palette.inkSecondary)
        .lineLimit(1)
        .overlay(alignment: .trailing) {
            if model.bookmarks.isPageMarked {
                Image(systemName: "bookmark.fill").foregroundStyle(palette.sun).offset(x: VarqSpacing.large)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The place in the book: page, a line with the sun on it, and how long is left.
struct ReaderFooter: View {
    @Environment(\.varqPalette) private var palette
    let model: ReaderViewModel

    var body: some View {
        HStack(spacing: VarqSpacing.regular) {
            if let position = model.pagePosition { Text(position.label) }
            ReaderTrack(progress: model.progress)
            Text(model.progressLabel)
        }
        .font(VarqTypography.furniture)
        .monospacedDigit()
        .foregroundStyle(palette.inkSecondary)
        .lineLimit(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([model.pagePosition?.label, model.progressLabel].compactMap { $0 }.joined(separator: ", "))
    }
}

private struct ReaderTrack: View {
    @Environment(\.varqPalette) private var palette
    let progress: Double

    var body: some View {
        GeometryReader { geometry in
            let marker = VarqReaderLayout.trackMarker
            let start = (geometry.size.width - marker) * progress
            ZStack(alignment: .leading) {
                Capsule().fill(palette.rule).frame(height: VarqReaderLayout.trackHeight)
                Capsule().fill(palette.inkSecondary).frame(width: start + marker / 2, height: VarqReaderLayout.trackHeight)
                Circle()
                    .fill(palette.sun)
                    .overlay { if palette.isIncreasedContrast { Circle().strokeBorder(palette.ink) } }
                    .frame(width: marker, height: marker)
                    .background {
                        Circle().fill(palette.land).padding(-VarqReaderLayout.trackMarkerRing)
                    }
                    .offset(x: start)
            }
            .frame(maxHeight: .infinity)
        }
        .frame(height: VarqReaderLayout.trackMarker)
    }
}

/// Appears over selected text, and over a highlight that was just drawn or tapped.
struct ReaderSelectionBar: View {
    let model: ReaderViewModel
    let explain: () -> Void

    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    /// The highlight whose remaining choices were asked for.
    @State private var expanded: UUID?

    private var picked: ReaderAnnotation? { model.pickedAnnotation }
    /// A finger or the Pencil gets the choices it needs most, in a bar small enough to read around.
    private var isCompact: Bool { VarqDevice.isTouch && picked != nil && expanded != model.pickedHighlight?.id }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(HighlightColorTag.offered, id: \.self) { color in
                Button { Task { await model.mark(in: color) } } label: {
                    Circle()
                        .fill(color.varqColor)
                        .frame(width: VarqReaderLayout.paletteDot, height: VarqReaderLayout.paletteDot)
                        .overlay {
                            // The highlight's own color, or the one the Pencil draws in.
                            if VarqDevice.isTouch, color == (picked?.color ?? model.lastHighlightColor) {
                                Circle().strokeBorder(Color.varqOnSelectionBar, lineWidth: VarqStroke.focus).padding(-VarqSpacing.tight)
                            }
                        }
                        .scaledFrame(width: VarqReaderLayout.paletteCell, height: VarqReaderLayout.paletteCell)
                        .contentShape(Rectangle())
                }
                .buttonStyle(SelectionBarButtonStyle())
                .accessibilityLabel(picked == nil ? "Highlight in \(color.displayName.lowercased())" : "Change to \(color.displayName.lowercased())")
                .help("Highlight in \(color.displayName.lowercased())")
            }
            Color.varqOnSelectionBar.opacity(VarqOpacity.selectionBarDivider)
                .frame(width: VarqSpacing.hairline, height: VarqReaderLayout.paletteDividerHeight)
                .padding(.horizontal, VarqSpacing.snug)
            action(picked?.noteText == nil ? "Note" : "Edit note", "note.text") { Task { await model.noteOnMarkedText() } }
            if isCompact {
                action("More", "ellipsis") {
                    expanded = model.pickedHighlight?.id
                    model.keepChoicesOpen()
                }
            } else {
                if VarqDevice.isTouch { action("Explain", "text.bubble", perform: explain) }
                action("Copy", "doc.on.doc", perform: model.copyMarkedText)
                if !VarqDevice.isTouch { action("Explain", "text.bubble", perform: explain) }
                if picked != nil { action("Delete", "trash") { Task { await model.deletePickedHighlight() } } }
            }
        }
        .padding(.horizontal, VarqDevice.pick(mac: VarqSpacing.tight, pad: VarqSpacing.compact))
        .scaledFrame(height: VarqReaderLayout.paletteHeight)
        .foregroundStyle(Color.varqOnSelectionBar)
        .background(Color.varqSelectionBar, in: RoundedRectangle(cornerRadius: VarqReaderLayout.paletteRadius))
        .overlay { RoundedRectangle(cornerRadius: VarqReaderLayout.paletteRadius).strokeBorder(Color.varqOnSelectionBar.opacity(VarqOpacity.selectionBarEdge)) }
        .shadow(color: .varqCardShadow, radius: VarqSpacing.compact, y: VarqSpacing.tight)
        .varqBarTextSize()
        .fixedSize()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(picked == nil ? "Selected text" : "Highlight")
        .task(id: Lingering(highlight: model.pickedHighlight, color: picked?.color)) {
            guard let drawn = model.pickedHighlight, drawn.isJustDrawn, !isVoiceOverOn else { return }
            try? await Task.sleep(for: .seconds(VarqMotion.drawnHighlightChoicesLinger))
            guard !Task.isCancelled else { return }
            withAnimation(VarqMotion.chromeFade) { model.putAwayChoices(for: drawn) }
        }
    }

    /// Another highlight or another color starts the wait again.
    private struct Lingering: Equatable {
        let highlight: PickedHighlight?
        let color: HighlightColorTag?
    }

    private func action(_ title: String, _ symbol: String, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            HStack(spacing: VarqSpacing.snug) {
                Image(systemName: symbol).font(VarqTypography.micro)
                Text(title)
            }
            .font(VarqTypography.controlMedium)
            .padding(.horizontal, VarqSpacing.small)
            .scaledFrame(height: VarqReaderLayout.paletteCell)
            .contentShape(Rectangle())
        }
        .buttonStyle(SelectionBarButtonStyle())
    }
}

private struct SelectionBarButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Content(configuration: configuration) }

    private struct Content: View {
        @State private var isHovered = false
        let configuration: Configuration

        var body: some View {
            configuration.label
                .background(
                    Color.varqOnSelectionBar.opacity(configuration.isPressed ? VarqOpacity.selectionBarPressed : isHovered ? VarqOpacity.selectionBarHover : 0),
                    in: RoundedRectangle(cornerRadius: VarqRadius.small)
                )
                .onHover { isHovered = $0 }
        }
    }
}

/// Keeps the selection bar over the selected text and inside the page.
struct ReaderSelectionBarPlacement<Bar: View>: View {
    let selection: CGRect
    let size: CGSize
    @ViewBuilder let bar: Bar
    @State private var width: CGFloat = 0
    @State private var height: CGFloat = 0

    var body: some View {
        let half = max(height, VarqReaderLayout.paletteHeight) / 2
        let margin = VarqReaderLayout.paletteMargin
        let above = selection.minY - VarqReaderLayout.paletteGap - half
        let below = selection.maxY + VarqReaderLayout.paletteGap + half
        let y = above >= half ? above : min(below, size.height - half)
        let x = min(max(selection.midX, width / 2 + margin), max(size.width - width / 2 - margin, width / 2 + margin))
        bar
            .onGeometryChange(for: CGSize.self) { $0.size } action: { (width, height) = ($0.width, $0.height) }
            .position(x: x, y: y)
    }
}

/// Something went wrong, but the book is still there to read.
struct ReaderBanner: View {
    let message: String
    let retry: (() -> Void)?
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: VarqSpacing.small) {
            Image(systemName: "exclamationmark.triangle").foregroundStyle(Color.varqErrorIcon).accessibilityHidden(true)
            Text(message).font(VarqTypography.control).lineSpacing(VarqSpacing.micro).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: VarqSpacing.regular)
            if let retry {
                Button("Try again", action: retry)
                    .buttonStyle(.plain)
                    .font(VarqTypography.controlStrong)
                    .padding(.horizontal, VarqSpacing.cozy)
                    .scaledFrame(height: VarqSheetLayout.buttonHeight)
                    .background(Color.varqErrorButton, in: RoundedRectangle(cornerRadius: VarqRadius.small))
            }
            Button(action: dismiss) {
                Image(systemName: "xmark").font(VarqTypography.microStrong)
                    .scaledFrame(width: VarqSheetLayout.buttonHeight, height: VarqSheetLayout.buttonHeight)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss")
        }
        .foregroundStyle(Color.varqErrorInk)
        .padding(.vertical, VarqSpacing.small)
        .padding(.horizontal, VarqSpacing.cozy)
        .background(Color.varqErrorSurface, in: RoundedRectangle(cornerRadius: VarqRadius.search))
        .overlay { RoundedRectangle(cornerRadius: VarqRadius.search).strokeBorder(Color.varqErrorIcon.opacity(VarqOpacity.bannerEdge)) }
        .accessibilityElement(children: .contain)
    }
}
