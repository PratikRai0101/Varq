import SwiftUI

/// Highlights one at a time, over the whole window.
struct ReaderReview: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let model: ReaderViewModel
    let screen: ReaderScreen

    var body: some View {
        let review = screen.reviewed(in: model.annotations)
        VStack(spacing: 0) {
            bar(count: review?.count ?? 0)
            chips
            if let review {
                ScrollView {
                    ReaderReviewCard(model: model, item: review.item) { goToPage(of: review.item) }
                        .frame(maxWidth: VarqReaderLayout.reviewWidth, alignment: .leading)
                        .padding(.horizontal, VarqSpacing.pageInset)
                        .padding(.vertical, VarqSpacing.large)
                        .frame(maxWidth: .infinity)
                        .containerRelativeFrame(.vertical, alignment: .center) { height, _ in height }
                }
                .scrollBounceBehavior(.basedOnSize)
                footer(index: review.index, count: review.count)
            } else {
                ReaderReviewEmpty().frame(maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.land)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private func goToPage(of item: ReaderAnnotation) {
        screen.endReview()
        Task { await model.navigate(to: item) }
    }

    private func bar(count: Int) -> some View {
        HStack(spacing: VarqReaderLayout.titleMinimumGap) {
            ReaderBackButton(title: "Back to reading", action: screen.endReview)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("Reviewing \(LibraryWindowViewModel.count(count, "highlight")) · \(model.bookTitle)")
                .font(VarqTypography.controlMedium)
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
            Button("Done", action: screen.endReview)
                .buttonStyle(VarqBarButtonStyle())
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(VarqReaderLayout.barPadding)
        .scaledFrame(height: VarqReaderLayout.barHeight)
    }

    private var chips: some View {
        FlowLayout(spacing: VarqSpacing.snug) {
            ReaderChip(label: "All \(model.annotations.highlights.count)", isOn: screen.filter == .all) { screen.filter = .all }
            ForEach(model.annotations.colorCounts, id: \.color) { item in
                ReaderChip(label: item.color.displayName, color: item.color, isOn: screen.filter == .color(item.color)) {
                    screen.filter = .color(item.color)
                }
            }
            let noted = model.annotations.highlights.count { $0.noteText != nil }
            if noted > 0 {
                ReaderChip(label: "With notes \(noted)", isOn: screen.filter == .withNotes) { screen.filter = .withNotes }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, VarqSpacing.medium)
        .padding(.horizontal, VarqSpacing.extraLarge)
    }

    private func footer(index: Int, count: Int) -> some View {
        HStack(spacing: VarqSpacing.extraLarge) {
            arrow("Previous highlight", "chevron.left", isEnabled: index > 0) { move(-1) }
            Text("\(index + 1) of \(count)").font(VarqTypography.leadMedium).monospacedDigit()
            arrow("Next highlight", "chevron.right", isEnabled: index + 1 < count) { move(1) }
            if count > 1, count <= VarqReaderLayout.reviewDotLimit { dots(index: index, count: count) }
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .trailing) {
            ViewThatFits(in: .horizontal) {
                ReviewKeyHints()
                Color.clear.frame(width: 0, height: 0)
            }
            .containerRelativeFrame(.horizontal, alignment: .trailing) { width, _ in
                max(width / 2 - VarqReaderLayout.reviewHintsClearance, 0)
            }
        }
        .padding(.horizontal, VarqSpacing.extraLarge)
        .padding(.bottom, VarqSpacing.extraLarge)
    }

    private func dots(index: Int, count: Int) -> some View {
        HStack(spacing: VarqSpacing.snug) {
            ForEach(0..<count, id: \.self) { dot in
                Capsule()
                    .fill(dot == index ? palette.sun : dot < index ? palette.inkSecondary : palette.rule)
                    .frame(width: dot == index ? VarqReaderLayout.reviewDotWidth : VarqReaderLayout.currentDot, height: VarqReaderLayout.currentDot)
            }
        }
        .accessibilityHidden(true)
    }

    private func move(_ step: Int) {
        withAnimation(reduceMotion ? nil : VarqMotion.direct) { screen.moveReview(by: step, in: model.annotations) }
    }

    private func arrow(_ title: String, _ symbol: String, isEnabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol) }
            .buttonStyle(ReviewArrowStyle())
            .disabled(!isEnabled)
            .accessibilityLabel(title)
            .help(title)
    }
}

private struct ReaderReviewCard: View {
    @Environment(\.varqPalette) private var palette
    let model: ReaderViewModel
    let item: ReaderAnnotation
    let goToPage: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: VarqSpacing.large) {
            HStack(spacing: VarqSpacing.cozy) {
                Circle().fill(item.color.varqColor).frame(width: VarqReaderLayout.dot, height: VarqReaderLayout.dot)
                Text([item.chapter?.title, item.locationLabel].compactMap { $0 }.joined(separator: " · "))
                    .font(VarqTypography.controlMedium)
                    .foregroundStyle(palette.inkSecondary)
            }
            Text(item.quote ?? "")
                .font(VarqTypography.reviewQuote)
                .tracking(VarqTypography.quoteTracking)
                .lineSpacing(VarqTypography.reviewLineSpacing)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, VarqSpacing.large)
                .overlay(alignment: .leading) { item.color.varqColor.frame(width: VarqReaderLayout.quoteRule) }
            VStack(alignment: .leading, spacing: VarqSpacing.large) {
                if let note = item.noteText {
                    VStack(alignment: .leading, spacing: VarqSpacing.compact) {
                        Text("Your note").font(VarqTypography.captionStrong).foregroundStyle(palette.inkSecondary)
                        Text(note)
                            .font(VarqTypography.reviewNote)
                            .lineSpacing(VarqTypography.reviewLineSpacing)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: VarqReaderLayout.reviewNoteWidth, alignment: .leading)
                    }
                }
                actions
            }
            .padding(.leading, VarqSpacing.large + VarqReaderLayout.quoteRule)
        }
    }

    private var actions: some View {
        HStack(spacing: VarqSpacing.compact) {
            Button(action: goToPage) { Label(item.page.map { "Go to page \($0)" } ?? "Go to page", systemImage: "book") }
                .buttonStyle(VarqOutlineButtonStyle())
            Button { model.editNote(of: item) } label: { Label(item.noteText == nil ? "Add note" : "Edit note", systemImage: "note.text") }
                .buttonStyle(VarqOutlineButtonStyle())
            Menu {
                ReaderColorPicker(model: model, item: item)
            } label: {
                HStack(spacing: VarqSpacing.snug) {
                    Text("Color")
                    Image(systemName: "chevron.down").font(VarqTypography.microStrong)
                }
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(VarqOutlineButtonStyle())
            .fixedSize()
            if let highlight = item.highlight {
                Button("Delete") { Task { _ = await model.deleteHighlight(highlight) } }
                    .buttonStyle(VarqOutlineButtonStyle(isDanger: true))
            }
        }
    }
}

private struct ReaderReviewEmpty: View {
    @Environment(\.varqPalette) private var palette

    var body: some View {
        VStack(spacing: VarqSpacing.medium) {
            Text("Nothing here").font(VarqTypography.noticeTitle).accessibilityAddTraits(.isHeader)
            Text("No highlights match this filter.").font(VarqTypography.lead).foregroundStyle(palette.inkSecondary)
        }
    }
}

private struct ReviewKeyHints: View {
    @Environment(\.varqPalette) private var palette

    var body: some View {
        HStack(spacing: VarqSpacing.snug) {
            key("arrow.left"); key("arrow.right"); Text("move")
            Text("E").modifier(KeyCap()); Text("edit note")
            key("return"); Text("go to page")
            key("delete.left"); Text("delete")
        }
        .font(VarqTypography.caption)
        .foregroundStyle(palette.inkSecondary)
        .fixedSize()
        .accessibilityHidden(true)
    }

    private func key(_ symbol: String) -> some View { Image(systemName: symbol).font(VarqTypography.micro).modifier(KeyCap()) }
}

private struct KeyCap: ViewModifier {
    @Environment(\.varqPalette) private var palette

    func body(content: Content) -> some View {
        content
            .frame(minWidth: VarqControlSize.keyCap, minHeight: VarqControlSize.keyCap)
            .overlay { RoundedRectangle(cornerRadius: VarqSpacing.tight).strokeBorder(palette.rule) }
    }
}

private struct ReviewArrowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { Content(configuration: configuration) }

    private struct Content: View {
        @Environment(\.varqPalette) private var palette
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.isFocused) private var isFocused
        @State private var isHovered = false
        let configuration: Configuration

        var body: some View {
            configuration.label
                .font(VarqTypography.controlStrong)
                .foregroundStyle(isEnabled ? palette.ink : palette.inkTertiary.opacity(VarqOpacity.disabledArrow))
                .scaledFrame(width: VarqReaderLayout.reviewArrow, height: VarqReaderLayout.reviewArrow)
                .background(configuration.isPressed ? palette.pressed : isHovered && isEnabled ? palette.hover : .clear, in: Circle())
                .overlay { Circle().strokeBorder(palette.rule) }
                .varqFocusRing(isFocused, radius: VarqReaderLayout.reviewArrow / 2)
                .contentShape(Circle())
                .onHover { isHovered = $0 }
        }
    }
}
