import SwiftUI

/// Page tone, type and layout for the open book.
struct ReaderAppearancePopover: View {
    @Environment(\.varqPalette) private var palette
    let model: ReaderViewModel
    @State private var fontSize: Double
    @State private var margin: Double

    init(model: ReaderViewModel) {
        self.model = model
        _fontSize = State(initialValue: model.readingAppearance.fontSize)
        _margin = State(initialValue: model.readingAppearance.horizontalMargin)
    }

    @Environment(\.varqTextScale) private var textScale

    private var appearance: ReadingAppearance { model.readingAppearance }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ReaderOptionLabel("Page", isFirst: true)
            if appearance.isAppEink {
                Text("E-ink is on for all of Varq. Change the look in Settings › General.")
                    .font(VarqTypography.control)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                HStack(alignment: .top, spacing: VarqSpacing.medium) {
                    ForEach(ReaderPageTone.displayOrder, id: \.self) { tone in
                        PageToneButton(tone: tone, nightStyle: appearance.nightStyle, isSelected: tone == appearance.pageTone) {
                            Task { await model.setPageTone(tone) }
                        }
                    }
                }
            }

            ReaderOptionLabel("Typeface")
            picker("Typeface", appearance.fontFamily, ReadingFontFamily.displayOrder.map { ($0, $0.displayName) }, font: \.sampleFont) {
                await model.setFontFamily($0)
            }

            ReaderOptionLabel("Size", value: "\(Int(fontSize)) pt")
            HStack(spacing: VarqSpacing.compact) {
                Text("A").font(VarqTypography.sizeSmall).accessibilityHidden(true)
                Slider(value: $fontSize, in: ReadingAppearance.minimumFontSize...ReadingAppearance.maximumFontSize) { Text("Size") }
                    .labelsHidden()
                    .accessibilityValue("\(Int(fontSize)) points")
                Text("A").font(VarqTypography.sizeLarge).accessibilityHidden(true)
            }

            ReaderOptionLabel("Line spacing")
            picker("Line spacing", appearance.lineSpacing, ReadingLineSpacing.allCases.map { ($0, $0.displayName) }) {
                await model.setLineSpacing($0)
            }

            ReaderOptionLabel("Margins", value: ReadingMargin.nearest(to: margin).displayName)
            HStack(spacing: VarqSpacing.compact) {
                Text("Narrow").accessibilityHidden(true)
                Slider(value: $margin, in: ReadingAppearance.minimumHorizontalMargin...ReadingAppearance.maximumHorizontalMargin) { Text("Margins") }
                    .labelsHidden()
                    .accessibilityValue(ReadingMargin.nearest(to: margin).displayName)
                Text("Wide").accessibilityHidden(true)
            }
            .font(VarqTypography.caption)

            ReaderOptionLabel("Layout")
            picker("Layout", appearance.epubPageLayout, [(.singlePage, "Single page"), (.twoPageSpread, "Two-page spread")]) {
                await model.setEpubPageLayout($0)
            }

            Text("Changes apply to this book as you make them. Defaults live in Settings › Reading.")
                .font(VarqTypography.caption)
                .foregroundStyle(palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, VarqSpacing.cozy)
                .varqDivider(.top)
                .padding(.top, VarqSpacing.medium)
        }
        .padding(VarqSpacing.regular)
        .scrollsWithLargeText()
        .frame(width: textScale.gently(VarqReaderLayout.popoverWidth))
        .background(palette.raised)
        // The page reflows once the slider rests, not at every step of the way.
        .task(id: fontSize) {
            guard await rests(), fontSize.rounded() != appearance.fontSize else { return }
            await model.setFontSize(fontSize.rounded())
        }
        .task(id: margin) {
            let step = ReadingAppearance.horizontalMarginStep
            let value = (margin / step).rounded() * step
            guard await rests(), value != appearance.horizontalMargin else { return }
            await model.setHorizontalMargin(value)
        }
    }

    private func rests() async -> Bool {
        try? await Task.sleep(for: .milliseconds(VarqMotion.readerViewportReflowDebounceMilliseconds))
        return !Task.isCancelled
    }

    private func picker<Value: Hashable>(
        _ title: String, _ value: Value, _ options: [(Value, String)], font: ((Value) -> VarqFont)? = nil,
        set: @escaping (Value) async -> Void
    ) -> some View {
        VarqSegmentedPicker(
            title: title,
            selection: Binding(get: { value }, set: { value in Task { await set(value) } }),
            options: options.map { (value: $0.0, label: $0.1) },
            track: palette.rule,
            selected: palette.land,
            font: font
        )
    }
}

/// The name over an option, with its current value at the far end.
struct ReaderOptionLabel: View {
    @Environment(\.varqPalette) private var palette
    let title: String
    let value: String?
    let isFirst: Bool

    init(_ title: String, value: String? = nil, isFirst: Bool = false) {
        self.title = title
        self.value = value
        self.isFirst = isFirst
    }

    var body: some View {
        HStack {
            Text(title).font(VarqTypography.captionStrong)
            Spacer()
            if let value { Text(value).font(VarqTypography.caption).monospacedDigit() }
        }
        .foregroundStyle(palette.inkSecondary)
        .padding(.top, isFirst ? 0 : VarqSpacing.medium)
        .padding(.bottom, VarqSpacing.compact)
    }
}

private struct PageToneButton: View {
    @Environment(\.varqPalette) private var palette
    let tone: ReaderPageTone
    let nightStyle: VarqDarkTheme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: VarqSpacing.compact) {
                PageToneCircle(tone: tone, nightStyle: nightStyle, size: VarqReaderLayout.toneCircle, isSelected: isSelected)
                    .overlay {
                        Text("Aa")
                            .font(VarqTypography.toneSample)
                            .varqFixedTextSize()
                            .foregroundStyle(ReaderPalette.palette(for: tone, nightStyle: nightStyle).ink.color)
                    }
                Text(tone.displayName).font(VarqTypography.caption).foregroundStyle(palette.ink)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tone.displayName)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A page tone's own colour, ringed in ink when it's the one in use.
struct PageToneCircle: View {
    @Environment(\.varqPalette) private var palette
    let tone: ReaderPageTone
    let nightStyle: VarqDarkTheme
    let size: CGFloat
    let isSelected: Bool

    var body: some View {
        Circle()
            .fill(ReaderPalette.palette(for: tone, nightStyle: nightStyle).page.color)
            .overlay { Circle().strokeBorder(palette.rule) }
            .frame(width: size, height: size)
            .overlay {
                if isSelected {
                    Circle()
                        .strokeBorder(palette.ink, lineWidth: VarqStroke.focus)
                        .padding(-(VarqStroke.focus + VarqStroke.focusGap))
                }
            }
    }
}
