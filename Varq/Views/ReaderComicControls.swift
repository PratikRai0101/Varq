import SwiftUI

/// The bar's tools for a comic: its pages, how they sit side by side, and their size.
struct ReaderComicTools: View {
    let model: ReaderViewModel
    @Bindable var screen: ReaderScreen

    private var appearance: ReadingAppearance { model.readingAppearance }

    var body: some View {
        ReaderToolButton(
            title: VarqDevice.isTouch ? "Bookmarks and writing" : "Bookmarks", symbol: "sidebar.left",
            isOn: screen.isSidebarShown, action: screen.toggleSidebar
        )
        ReaderToolButton(title: "All pages", symbol: "square.grid.2x2", isOn: screen.isPageGridShown) { screen.isPageGridShown.toggle() }
            .popover(isPresented: $screen.isPageGridShown, arrowEdge: VarqControlSize.popoverEdge) {
                ComicPageGrid(model: model) { screen.isPageGridShown = false }.readerPalette(for: model)
            }
        Button { screen.isComicLayoutShown.toggle() } label: {
            label("\(appearance.comicPageLayout == .dualPage ? "Spread" : "Single page") · \(appearance.comicReadingDirection.displayName)")
        }
        .buttonStyle(VarqBarButtonStyle(isOn: screen.isComicLayoutShown))
        .help("Pages and reading direction")
        .popover(isPresented: $screen.isComicLayoutShown, arrowEdge: VarqControlSize.popoverEdge) {
            ComicLayoutPopover(model: model).readerPalette(for: model)
        }
        ReaderToolSeparator()
        Menu {
            Picker("Page size", selection: Binding(get: { appearance.comicPageFit }, set: { fit in Task { await model.setComicPageFit(fit) } })) {
                ForEach([ComicPageFit.fitHeight, .fitWidth, .actualSize], id: \.self) { Text($0.displayName).tag($0) }
            }
            .pickerStyle(.inline)
        } label: {
            label(appearance.comicPageFit.displayName)
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(VarqBarButtonStyle())
        .help("Page size")
        ReaderToolSeparator()
        ReaderBookmarkButton(model: model)
        ReaderWriteButton(model: model)
        ReaderAssistantButton(screen: screen)
    }

    private func label(_ title: String) -> some View {
        HStack(spacing: VarqSpacing.snug) {
            Text(title)
            Image(systemName: "chevron.down").font(VarqTypography.microStrong)
        }
    }
}

private struct ComicLayoutPopover: View {
    @Environment(\.varqTextScale) private var textScale
    @Environment(\.varqPalette) private var palette
    let model: ReaderViewModel

    var body: some View {
        let appearance = model.readingAppearance
        VStack(alignment: .leading, spacing: 0) {
            ReaderOptionLabel("Pages", isFirst: true)
            picker("Pages", appearance.comicPageLayout, [(.singlePage, "Single"), (.dualPage, "Two-page spread")]) {
                await model.setComicPageLayout($0)
            }
            ReaderOptionLabel("Reading direction")
            picker("Reading direction", appearance.comicReadingDirection, ComicReadingDirection.allCases.map { ($0, $0.displayName) }) {
                await model.setComicReadingDirection($0)
            }
            ReaderOptionLabel("Cover")
            picker("Cover", appearance.comicCoverOnItsOwn, [(true, "Cover on its own"), (false, "Pair from page 1")]) {
                await model.setComicCoverOnItsOwn($0)
            }
            .disabled(appearance.comicPageLayout == .singlePage)
            .opacity(appearance.comicPageLayout == .singlePage ? VarqOpacity.disabledArrow : 1)
            Text("Saved for this comic. Manga and right-to-left books remember their direction.")
                .font(VarqTypography.caption)
                .lineSpacing(VarqTypography.quoteLineSpacing)
                .foregroundStyle(palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, VarqSpacing.medium)
        }
        .padding(VarqSpacing.medium)
        .scrollsWithLargeText()
        .frame(width: textScale.gently(VarqReaderLayout.comicPopoverWidth))
        .background(palette.raised)
    }

    private func picker<Value: Hashable>(
        _ title: String, _ value: Value, _ options: [(Value, String)], set: @escaping (Value) async -> Void
    ) -> some View {
        let selection = Binding<Value>(get: { value }, set: { choice in Task { await set(choice) } })
        return VarqSegmentedPicker(
            title: title,
            selection: selection,
            options: options.map { (value: $0.0, label: $0.1) },
            track: palette.field,
            selected: palette.pressed
        )
    }
}

/// Every page of a comic, to jump to one.
private struct ComicPageGrid: View {
    @Environment(\.varqPalette) private var palette
    let model: ReaderViewModel
    let close: () -> Void

    var body: some View {
        let columns = Array(repeating: GridItem(.fixed(VarqReaderLayout.pageGridThumb.width), spacing: VarqSpacing.cozy), count: VarqReaderLayout.pageGridColumns)
        ScrollViewReader { proxy in
            ScrollView {
                LazyVGrid(columns: columns, spacing: VarqSpacing.cozy) {
                    ForEach(0..<(model.pagePosition?.pageCount ?? 0), id: \.self) { index in
                        Button {
                            close()
                            Task { await model.goToPage(index + 1) }
                        } label: {
                            VStack(spacing: VarqSpacing.snug) {
                                ReaderPageThumbnail(model: model, index: index, size: VarqReaderLayout.pageGridThumb)
                                    .overlay { if model.isShowing(page: index + 1) { Rectangle().strokeBorder(palette.sun, lineWidth: VarqStroke.strongFocus) } }
                                Text("\(index + 1)").font(VarqTypography.caption).monospacedDigit()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Page \(index + 1)")
                        .accessibilityAddTraits(model.isShowing(page: index + 1) ? .isSelected : [])
                        .id(index)
                    }
                }
                .padding(VarqSpacing.regular)
            }
            .onAppear { proxy.scrollTo((model.pagePosition?.firstPage ?? 1) - 1, anchor: .center) }
        }
        .environment(\.layoutDirection, model.readingAppearance.comicReadingDirection == .rightToLeft ? .rightToLeft : .leftToRight)
        .frame(height: VarqReaderLayout.pageGridHeight)
        .background(palette.raised)
    }
}

/// Where you are in a comic, with the pages around it.
struct ReaderComicStrip: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let model: ReaderViewModel

    var body: some View {
        HStack(spacing: VarqSpacing.large) {
            Text(model.pagePosition?.label ?? "").frame(maxWidth: .infinity, alignment: .leading)
            strip.frame(maxWidth: VarqReaderLayout.comicStripWidth)
            Text(model.progressLabel).frame(maxWidth: .infinity, alignment: .trailing)
        }
        .font(VarqTypography.captionMedium)
        .monospacedDigit()
        .foregroundStyle(palette.inkSecondary)
        .lineLimit(1)
        .varqBarTextSize()
        .padding(.horizontal, VarqSpacing.large)
        .padding(.bottom, VarqReaderLayout.comicStripBottom)
    }

    private var strip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: VarqReaderLayout.comicThumbSpacing) {
                    ForEach(0..<(model.pagePosition?.pageCount ?? 0), id: \.self) { index in thumb(index).id(index) }
                }
                .padding(.horizontal, VarqSpacing.tight)
            }
            .defaultScrollAnchor(.center, for: .alignment)
            .onAppear { proxy.scrollTo(current, anchor: .center) }
            .onChange(of: current) {
                withAnimation(reduceMotion ? nil : VarqMotion.direct) { proxy.scrollTo(current, anchor: .center) }
            }
        }
        .frame(height: VarqReaderLayout.comicThumb.height + VarqSpacing.compact)
        .environment(\.layoutDirection, model.readingAppearance.comicReadingDirection == .rightToLeft ? .rightToLeft : .leftToRight)
    }

    private var current: Int { (model.pagePosition?.firstPage ?? 1) - 1 }

    private func thumb(_ index: Int) -> some View {
        let isShown = model.isShowing(page: index + 1)
        return Button { Task { await model.goToPage(index + 1) } } label: {
            ReaderPageThumbnail(model: model, index: index, size: VarqReaderLayout.comicThumb)
                .opacity(isShown ? 1 : VarqReaderLayout.comicThumbOpacity)
                .overlay {
                    if isShown {
                        RoundedRectangle(cornerRadius: VarqSpacing.micro)
                            .strokeBorder(palette.sun, lineWidth: VarqStroke.focus)
                            .padding(-VarqStroke.focus)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Page \(index + 1)")
        .accessibilityAddTraits(isShown ? .isSelected : [])
        .help("Page \(index + 1)")
    }
}
