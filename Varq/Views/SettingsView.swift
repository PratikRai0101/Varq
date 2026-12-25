import SwiftUI

/// The Settings window (⌘,).
struct SettingsView: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.varqDarkTheme) private var nightStyle
    #if os(iOS)
    @Environment(\.dismiss) private var dismiss
    #endif
    @State private var model = SettingsViewModel()
    @State private var isRestoreConfirmed = false

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: VarqSpacing.roomy) {
                    switch model.selectedTab {
                    case .general: general
                    case .reading: reading
                    case .library: library
                    case .advanced: advanced
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(VarqSettingsLayout.bodyPadding)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .ignoresSafeArea(edges: .top)
        .frame(width: VarqSettingsLayout.width, height: VarqSettingsLayout.height)
        .background(palette.land)
        #if os(macOS)
        // The band draws its own title over the rail colour.
        .toolbar(removing: .title)
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        #else
        .presentationSizing(.fitted)
        .presentationBackground {
            // The sheet is a little taller than its content, so the bar's color carries on above it.
            VStack(spacing: 0) {
                palette.rail.frame(height: VarqControlSize.bar)
                palette.land
            }
        }
        #endif
        .alert("Restore the default settings?", isPresented: $isRestoreConfirmed) {
            Button("Restore defaults", role: .destructive, action: model.restoreDefaults)
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Appearance, reading defaults and library display go back to how they started. Your books, highlights and notes stay as they are.")
        }
    }

    private var header: some View {
        VStack(spacing: VarqSpacing.small) {
            Text(model.selectedTab.title).font(VarqTypography.controlStrong).accessibilityHidden(true)
                #if os(iOS)
                .frame(maxWidth: .infinity, minHeight: VarqControlSize.bar)
                .overlay(alignment: .trailing) {
                    Button("Done") { dismiss() }.buttonStyle(VarqBarButtonStyle(isFilled: true)).keyboardShortcut(.cancelAction)
                }
                #endif
            HStack(spacing: VarqSpacing.tight) {
                ForEach(SettingsViewModel.Tab.allCases) { tab in
                    Button { model.selectedTab = tab } label: {
                        VStack(spacing: VarqSpacing.snug) {
                            Image(systemName: tab.symbolName).font(VarqTypography.lead).scaledFrame(height: VarqSettingsLayout.tabSymbolHeight)
                            Text(tab.title)
                        }
                    }
                    .buttonStyle(SettingsTabStyle(isOn: tab == model.selectedTab))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(VarqSettingsLayout.headerPadding)
        .background(palette.rail)
        .varqDivider(.bottom)
    }

    // MARK: Tabs

    @ViewBuilder
    private var general: some View {
        SettingsGroup("Appearance") {
            SettingsRow("Look", detail: "Blue hour, Black and Monochrome keep Varq dark whatever your \(VarqDevice.name) does. E-ink turns everything gray and changes pages at once.") {
                SettingsPopup("Look", selection: Binding(get: { model.settings.appearance }, set: model.setAppearance), options: AppAppearance.allCases.map { ($0, $0.displayName) })
            }
        }
        SettingsGroup("Reading time") {
            SettingsRow("Daily goal", detail: "The sun in the library sets when you've read your week's worth.") {
                SettingsPopup(
                    "Daily goal", selection: Binding(get: { model.dailyGoalMinutes }, set: model.setDailyGoal),
                    options: choices(SettingsViewModel.goalChoices, including: model.dailyGoalMinutes).map { ($0, $0 == 0 ? "No goal" : Self.duration($0)) }
                )
            }
        }
        SettingsGroup("Private books") {
            SettingsRow("Lock again", detail: "After you leave Varq for another app.") {
                SettingsPopup(
                    "Lock again", selection: Binding(get: { model.settings.privateShelfLockMinutes }, set: model.setPrivateShelfLockMinutes),
                    options: choices(SettingsViewModel.lockChoices, including: model.settings.privateShelfLockMinutes)
                        .map { ($0, $0 == 0 ? "Right away" : "After \(Self.duration($0))") }
                )
            }
        }
    }

    @ViewBuilder
    private var reading: some View {
        SettingsGroup("Default page for new books") {
            SettingsRow("Page tone", detail: "Night follows your dark style.") {
                HStack(spacing: VarqSpacing.cozy) {
                    ForEach(ReaderPageTone.displayOrder, id: \.self) { tone in
                        Button { reading(\.pageTone).wrappedValue = tone } label: {
                            PageToneCircle(
                                tone: tone, nightStyle: nightStyle, size: VarqSettingsLayout.toneCircle,
                                isSelected: tone == model.settings.defaultReadingAppearance.pageTone
                            )
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(tone.displayName)
                        .accessibilityAddTraits(tone == model.settings.defaultReadingAppearance.pageTone ? .isSelected : [])
                        .help(tone.displayName)
                    }
                }
            }
            SettingsRow("Typeface") {
                SettingsPopup("Typeface", selection: reading(\.fontFamily), options: ReadingFontFamily.displayOrder.map { ($0, $0.displayName) })
            }
            SettingsRow("Text size") {
                HStack(spacing: VarqSpacing.compact) {
                    Text("A").font(VarqTypography.sizeSmall).accessibilityHidden(true)
                    Slider(value: reading(\.fontSize, step: ReadingAppearance.fontSizeStep), in: ReadingAppearance.minimumFontSize...ReadingAppearance.maximumFontSize) { Text("Text size") }
                        .labelsHidden()
                        .accessibilityValue("\(Int(model.settings.defaultReadingAppearance.fontSize)) points")
                    Text("A").font(VarqTypography.sizeLarge).accessibilityHidden(true)
                }
                .scaledFrame(width: VarqSettingsLayout.sliderWidth)
                .help("\(Int(model.settings.defaultReadingAppearance.fontSize)) pt")
            }
            SettingsRow("Line spacing") {
                segments("Line spacing", Binding(
                    get: { model.settings.defaultReadingAppearance.lineSpacing },
                    set: { reading(\.lineHeight).wrappedValue = $0.lineHeight }
                ), ReadingLineSpacing.allCases.map { ($0, $0.displayName) })
            }
            SettingsRow("Margins") {
                HStack(spacing: VarqSpacing.compact) {
                    Text("Narrow").accessibilityHidden(true)
                    Slider(
                        value: reading(\.horizontalMargin, step: ReadingAppearance.horizontalMarginStep),
                        in: ReadingAppearance.minimumHorizontalMargin...ReadingAppearance.maximumHorizontalMargin
                    ) { Text("Margins") }
                        .labelsHidden()
                        .accessibilityValue(ReadingMargin.nearest(to: model.settings.defaultReadingAppearance.horizontalMargin).displayName)
                    Text("Wide").accessibilityHidden(true)
                }
                .font(VarqTypography.caption)
                .foregroundStyle(palette.inkSecondary)
                .scaledFrame(width: VarqSettingsLayout.sliderWidth)
            }
            SettingsRow("Layout") {
                segments("Layout", reading(\.epubPageLayout), [(.singlePage, "Single page"), (.twoPageSpread, "Two-page spread")])
            }
        }
        SettingsGroup("Comics") {
            SettingsRow("Reading direction") {
                segments("Reading direction", reading(\.comicReadingDirection), ComicReadingDirection.allCases.map { ($0, $0.displayName) })
            }
            SettingsRow("Pages") {
                segments("Pages", reading(\.comicPageLayout), [(.singlePage, "Single"), (.dualPage, "Two-page spread")])
            }
            SettingsRow("Fit") {
                SettingsPopup("Fit", selection: reading(\.comicPageFit), options: ComicPageFit.allCases.map { ($0, $0.displayName) })
            }
        }
        SettingsGroup("PDFs") {
            SettingsRow("Fit") {
                SettingsPopup("Fit", selection: reading(\.pdfPageFit), options: PDFPageFit.allCases.map { ($0, $0.displayName) })
            }
        }
        Text("Books you've already changed keep their own page settings.")
            .font(VarqTypography.caption)
            .foregroundStyle(palette.inkSecondary)
    }

    private var library: some View {
        SettingsGroup("On the shelf") {
            SettingsRow("Show how far you've read") {
                toggle("Show how far you've read", Binding(get: { model.settings.showsReadingProgress }, set: model.setShowsReadingProgress))
            }
            SettingsRow("Mark private books with a lock") {
                toggle("Mark private books with a lock", Binding(get: { model.settings.showsPrivateBookBadges }, set: model.setShowsPrivateBookBadges))
            }
        }
    }

    @ViewBuilder
    private var advanced: some View {
        SettingsGroup("Defaults") {
            SettingsRow("Restore default settings", detail: "Your books, highlights and notes stay as they are.") {
                Button("Restore…") { isRestoreConfirmed = true }.buttonStyle(VarqOutlineButtonStyle())
            }
        }
        SettingsGroup("About") {
            SettingsRow("Formats", detail: "EPUB, PDF and CBZ.") { EmptyView() }
            SettingsRow("Privacy", detail: "Your library, highlights and notes stay on this \(VarqDevice.name).") { EmptyView() }
        }
    }

    // MARK: Controls

    private func segments<Value: Hashable>(_ title: String, _ selection: Binding<Value>, _ options: [(Value, String)]) -> some View {
        VarqSegmentedPicker(title: title, selection: selection, options: options.map { (value: $0.0, label: $0.1) }, labelPadding: VarqSpacing.small)
            .fixedSize()
    }

    private func toggle(_ title: String, _ isOn: Binding<Bool>) -> some View {
        Toggle(title, isOn: isOn).labelsHidden().toggleStyle(.switch).controlSize(VarqDevice.pick(mac: .small, pad: .regular))
    }

    private func reading<Value>(_ keyPath: WritableKeyPath<ReadingAppearance, Value>) -> Binding<Value> {
        Binding(
            get: { model.settings.defaultReadingAppearance[keyPath: keyPath] },
            set: { value in
                var appearance = model.settings.defaultReadingAppearance
                appearance[keyPath: keyPath] = value
                model.setDefaultReadingAppearance(appearance)
            }
        )
    }

    /// Sliders without tick marks still stop at whole steps.
    private func reading(_ keyPath: WritableKeyPath<ReadingAppearance, Double>, step: Double) -> Binding<Double> {
        let value = reading(keyPath)
        return Binding(get: { value.wrappedValue }, set: { value.wrappedValue = ($0 / step).rounded() * step })
    }

    /// A value set by an earlier version still shows in its list.
    private func choices(_ choices: [Int], including value: Int) -> [Int] {
        choices.contains(value) ? choices : (choices + [value]).sorted()
    }

    private static func duration(_ minutes: Int) -> String {
        minutes == 60 ? "1 hour" : minutes == 1 ? "1 minute" : "\(minutes) minutes"
    }
}

private struct SettingsTabStyle: ButtonStyle {
    @Environment(\.varqPalette) private var palette
    @State private var isHovered = false
    let isOn: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(isOn ? VarqTypography.captionStrong : VarqTypography.captionMedium)
            .foregroundStyle(isOn ? palette.ink : palette.inkSecondary)
            .padding(.vertical, VarqSpacing.snug)
            .scaledFrame(width: VarqSettingsLayout.tabWidth)
            .background(
                configuration.isPressed ? palette.pressed : isOn ? palette.selection : isHovered ? palette.hover : .clear,
                in: RoundedRectangle(cornerRadius: VarqRadius.control)
            )
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
            .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Rows that belong together, in one box.
private struct SettingsGroup<Content: View>: View {
    @Environment(\.varqPalette) private var palette
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: VarqSpacing.compact) {
            Text(title)
                .font(VarqTypography.controlStrong)
                .padding(.leading, VarqSpacing.micro)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                Group(subviews: content) { rows in
                    ForEach(rows) { row in
                        if row.id != rows.first?.id { palette.rule.frame(height: VarqSpacing.hairline) }
                        row
                    }
                }
            }
            .background(palette.raised, in: RoundedRectangle(cornerRadius: VarqRadius.panel))
            .overlay { RoundedRectangle(cornerRadius: VarqRadius.panel).strokeBorder(palette.rule) }
        }
    }
}

private struct SettingsRow<Control: View>: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.varqTextScale) private var textScale
    let title: String
    let detail: String?
    @ViewBuilder let control: Control

    init(_ title: String, detail: String? = nil, @ViewBuilder control: () -> Control) {
        self.title = title
        self.detail = detail
        self.control = control()
    }

    var body: some View {
        let layout = textScale.isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: VarqSpacing.small))
            : AnyLayout(HStackLayout(spacing: VarqSpacing.medium))
        return layout {
            VStack(alignment: .leading, spacing: VarqSpacing.micro) {
                Text(title).font(VarqTypography.control)
                if let detail {
                    Text(detail).font(VarqTypography.caption).foregroundStyle(palette.inkSecondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            control
        }
        .padding(.horizontal, VarqSpacing.medium)
        .padding(.vertical, VarqSpacing.compact)
        .frame(minHeight: VarqSettingsLayout.rowMinimumHeight)
    }
}

/// A pop-up button that shows the chosen value.
private struct SettingsPopup<Value: Hashable>: View {
    @Environment(\.varqPalette) private var palette
    let title: String
    @Binding var selection: Value
    let options: [(value: Value, label: String)]

    init(_ title: String, selection: Binding<Value>, options: [(Value, String)]) {
        self.title = title
        _selection = selection
        self.options = options.map { (value: $0.0, label: $0.1) }
    }

    var body: some View {
        Menu {
            Picker(title, selection: $selection) {
                ForEach(options, id: \.value) { Text($0.label).tag($0.value) }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: VarqSpacing.regular) {
                Text(options.first { $0.value == selection }?.label ?? "")
                Spacer(minLength: 0)
                Image(systemName: "chevron.up.chevron.down").font(VarqTypography.microStrong)
            }
            .frame(minWidth: VarqSettingsLayout.popupMinimumWidth)
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(VarqOutlineButtonStyle())
        .fixedSize()
        .accessibilityLabel(title)
        .accessibilityValue(options.first { $0.value == selection }?.label ?? "")
    }
}
