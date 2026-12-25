import SwiftUI

/// Contents, highlights and notes beside the page. PDFs also get their pages.
struct ReaderSidebar: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.varqTextScale) private var textScale
    let model: ReaderViewModel
    @Bindable var screen: ReaderScreen

    var body: some View {
        VStack(spacing: 0) {
            tabBar
            switch screen.sidebarTab {
            case .pages: PDFPageColumn(model: model)
            case .contents: ReaderContentsTab(model: model, screen: screen)
            case .highlights: ReaderHighlightsTab(model: model, screen: screen)
            case .notes: ReaderNotesTab(model: model)
            case .writing: ReaderWritingTab(model: model)
            }
        }
        .frame(width: textScale.column(width))
        .frame(maxHeight: .infinity, alignment: .top)
        .background(palette.raised)
        .overlay(alignment: .trailing) { palette.rule.frame(width: VarqSpacing.hairline) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Sidebar")
    }

    private var width: CGFloat {
        if screen.sidebarTab == .pages { return VarqReaderLayout.pageColumnWidth }
        return screen.isAssistantShown ? VarqReaderLayout.leftPanelNarrowWidth : VarqReaderLayout.leftPanelWidth
    }

    private struct Tab {
        let tab: ReaderScreen.SidebarTab
        let title: String
        let symbol: String
    }

    private var tabs: [Tab] {
        let writing = VarqDevice.isTouch ? [Tab(tab: .writing, title: label("Writing", model.ink.writtenPages.count), symbol: "pencil.tip.crop.circle")] : []
        if model.supportsComicControls { return [Tab(tab: .contents, title: "Bookmarks", symbol: "bookmark")] + writing }
        let pages = model.supportsPageColumn ? [Tab(tab: .pages, title: "Pages", symbol: "rectangle.portrait.on.rectangle.portrait")] : []
        return pages + [
            Tab(tab: .contents, title: "Contents", symbol: "list.bullet"),
            Tab(tab: .highlights, title: label("Highlights", model.annotations.highlights.count), symbol: "highlighter"),
            Tab(tab: .notes, title: label("Notes", model.annotations.notes.count), symbol: "note.text"),
        ] + writing
    }

    @ViewBuilder
    private var tabBar: some View {
        if tabs.count == 1 {
            Text(tabs[0].title)
                .font(VarqTypography.controlStrong)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(VarqSpacing.regular)
                .accessibilityAddTraits(.isHeader)
        } else if model.supportsPageColumn {
            // The pages column is too narrow for words.
            iconTabs
        } else {
            ViewThatFits(in: .horizontal) {
                wordTabs
                iconTabs
            }
        }
    }

    private var wordTabs: some View {
        VarqSegmentedPicker(
            title: "Sidebar", selection: $screen.sidebarTab,
            options: tabs.map { (value: $0.tab, label: $0.title) },
            track: palette.rule, selected: palette.land, labelPadding: VarqSpacing.tight
        )
        .padding(EdgeInsets(top: VarqSpacing.medium, leading: VarqSpacing.regular, bottom: VarqSpacing.cozy, trailing: VarqSpacing.regular))
    }

    private var iconTabs: some View {
        HStack(spacing: 0) {
            ForEach(tabs, id: \.tab) { tab in
                ReaderToolButton(title: tab.title, symbol: tab.symbol, isOn: screen.sidebarTab == tab.tab) { screen.sidebarTab = tab.tab }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, VarqSpacing.compact)
        .varqDivider(.bottom)
    }

    /// Four words fill the panel, so counts only show when there is room for them.
    private func label(_ title: String, _ count: Int) -> String { count > 0 && (!VarqDevice.isTouch || model.supportsPageColumn) ? "\(title) \(count)" : title }
}

/// The chapters, or the pages marked by hand once there are any. Comics only have those.
private struct ReaderContentsTab: View {
    let model: ReaderViewModel
    @Bindable var screen: ReaderScreen

    var body: some View {
        let bookmarks = model.bookmarks.all
        if model.supportsComicControls {
            ReaderBookmarkList(model: model, bookmarks: bookmarks)
        } else {
            if !bookmarks.isEmpty {
                HStack(spacing: VarqSpacing.snug) {
                    ReaderChip(label: "Chapters", isOn: !screen.isShowingBookmarks) { screen.isShowingBookmarks = false }
                    ReaderChip(label: "Bookmarks \(bookmarks.count)", isOn: screen.isShowingBookmarks) { screen.isShowingBookmarks = true }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, VarqSpacing.regular)
                .padding(.vertical, model.supportsPageColumn ? VarqSpacing.compact : 0)
                .padding(.bottom, VarqSpacing.compact)
            }
            if screen.isShowingBookmarks, !bookmarks.isEmpty {
                ReaderBookmarkList(model: model, bookmarks: bookmarks)
            } else {
                ReaderContentsList(model: model)
            }
        }
    }
}

private struct ReaderBookmarkList: View {
    let model: ReaderViewModel
    let bookmarks: [Bookmark]

    var body: some View {
        if bookmarks.isEmpty {
            ReaderPanelMessage(title: "No bookmarks yet", message: "Use the bookmark in the bar to find a page again.")
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(bookmarks) { ReaderBookmarkRow(model: model, bookmark: $0) }
                }
                .padding(.bottom, VarqSpacing.regular)
            }
        }
    }
}

private struct ReaderBookmarkRow: View {
    @Environment(\.varqPalette) private var palette
    @State private var isHovered = false
    let model: ReaderViewModel
    let bookmark: Bookmark

    var body: some View {
        let place = model.place(spineIndex: bookmark.spineIndex, textOffset: bookmark.textOffset)
        let page = place.page.map { "Page \($0)" }
        let title = bookmark.snippet ?? place.chapter ?? page ?? "Bookmark"
        let isCurrent = model.bookmarks.isOnScreen(bookmark)
        Button { Task { await model.show(spineIndex: bookmark.spineIndex, textOffset: bookmark.textOffset) } } label: {
            HStack(alignment: .firstTextBaseline, spacing: VarqSpacing.small) {
                Image(systemName: "bookmark.fill").font(VarqTypography.micro).foregroundStyle(palette.inkSecondary).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: VarqSpacing.tight) {
                    Text(title).font(bookmark.snippet == nil ? VarqTypography.controlMedium : VarqTypography.row).lineLimit(2)
                    Text([bookmark.snippet == nil ? nil : place.chapter, page == title ? nil : page, ReaderAnnotation.dateLabel(bookmark.dateCreated)].compactMap { $0 }.joined(separator: " · "))
                        .font(VarqTypography.caption)
                        .foregroundStyle(palette.inkSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .multilineTextAlignment(.leading)
            .padding(.vertical, VarqReaderLayout.rowPadding)
            .padding(.horizontal, VarqSpacing.regular)
            .background(isCurrent ? palette.selection : isHovered ? palette.hover : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .contextMenu { Button("Delete bookmark", role: .destructive) { model.deleteBookmark(bookmark) } }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .accessibilityAction(named: "Delete bookmark") { model.deleteBookmark(bookmark) }
    }
}

private struct ReaderContentsList: View {
    let model: ReaderViewModel

    var body: some View {
        if model.tableOfContents.isEmpty {
            ReaderPanelMessage(title: "No contents", message: "This book doesn't list its chapters.")
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(model.tableOfContents) { entry in
                            ReaderContentsRow(entry: entry, isCurrent: entry.id == model.currentContentsEntry?.id) {
                                Task { await model.navigateToTableOfContentsEntry(entry) }
                            }
                            .id(entry.id)
                        }
                    }
                    .padding(.bottom, VarqSpacing.regular)
                }
                .onAppear { proxy.scrollTo(model.currentContentsEntry?.id, anchor: .center) }
            }
        }
    }
}

private struct ReaderContentsRow: View {
    @Environment(\.varqPalette) private var palette
    @State private var isHovered = false
    let entry: ReaderTableOfContentsEntry
    let isCurrent: Bool
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(alignment: .firstTextBaseline, spacing: VarqSpacing.cozy) {
                Text(entry.title)
                    .font(isCurrent ? (isChapter ? VarqTypography.rowStrong : VarqTypography.controlStrong) : isChapter ? VarqTypography.row : VarqTypography.control)
                    .foregroundStyle(isChapter || isCurrent ? palette.ink : palette.inkSecondary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let page = entry.page {
                    Text("\(page)").font(VarqTypography.caption).monospacedDigit().foregroundStyle(palette.inkSecondary)
                }
            }
            .padding(.vertical, VarqReaderLayout.rowPadding)
            .padding(.trailing, VarqSpacing.regular)
            .padding(.leading, VarqSpacing.regular + CGFloat(entry.depth) * VarqReaderLayout.contentsIndent)
            .background(isCurrent ? palette.selection : isHovered ? palette.hover : .clear)
            .overlay(alignment: .leading) {
                if isCurrent {
                    Circle()
                        .fill(palette.sun)
                        .overlay { Circle().strokeBorder(palette.inkSecondary, lineWidth: VarqStroke.weekTrack) }
                        .frame(width: VarqReaderLayout.dot, height: VarqReaderLayout.dot)
                        .padding(.leading, VarqSpacing.tight)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel([entry.title, entry.page.map { "page \($0)" }].compactMap { $0 }.joined(separator: ", "))
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private var isChapter: Bool { entry.depth == 0 }
}

private struct ReaderHighlightsTab: View {
    @Environment(\.varqPalette) private var palette
    let model: ReaderViewModel
    let screen: ReaderScreen

    var body: some View {
        if model.annotations.highlights.isEmpty {
            ReaderPanelMessage(title: "No highlights yet", message: "Select text on the page and pick a color.")
        } else {
            FlowLayout(spacing: VarqSpacing.snug) {
                ReaderChip(label: "All", isOn: screen.filter == .all) { screen.filter = .all }
                ForEach(model.annotations.colorCounts, id: \.color) { item in
                    ReaderChip(label: "\(item.color.displayName) \(item.count)", color: item.color, isOn: screen.filter == .color(item.color)) {
                        screen.filter = .color(item.color)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(EdgeInsets(top: 0, leading: VarqSpacing.regular, bottom: VarqSpacing.compact, trailing: VarqSpacing.regular))
            ReaderAnnotationList(model: model, items: screen.filtered(model.annotations))
            Button { screen.startReview() } label: {
                HStack(spacing: VarqSpacing.snug) {
                    Text("Review one at a time")
                    Image(systemName: "chevron.right").font(VarqTypography.microStrong)
                }
            }
            .buttonStyle(VarqGhostButtonStyle(font: VarqTypography.controlMedium))
            .disabled(screen.filtered(model.annotations).isEmpty)
            .padding(.vertical, VarqSpacing.snug)
            .frame(maxWidth: .infinity)
            .varqDivider(.top)
        }
    }
}

private struct ReaderNotesTab: View {
    let model: ReaderViewModel

    var body: some View {
        if model.annotations.notes.isEmpty {
            ReaderPanelMessage(title: "No notes yet", message: "Select text and choose Note, or add one to the whole page.")
        } else {
            ReaderAnnotationList(model: model, items: model.annotations.notes)
        }
    }
}

private struct ReaderAnnotationList: View {
    @Environment(\.varqPalette) private var palette
    let model: ReaderViewModel
    let items: [ReaderAnnotation]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(ReaderAnnotations.groups(of: items)) { group in
                    if let chapter = group.chapter {
                        Text("\(chapter.title)  \(group.items.count)")
                            .font(VarqTypography.captionStrong)
                            .foregroundStyle(chapter.id == model.currentChapter?.id ? palette.ink : palette.inkSecondary)
                            .padding(EdgeInsets(top: VarqSpacing.cozy, leading: VarqSpacing.regular, bottom: VarqSpacing.tight, trailing: VarqSpacing.regular))
                            .accessibilityAddTraits(.isHeader)
                    }
                    ForEach(group.items) { ReaderAnnotationRow(model: model, item: $0) }
                }
            }
            .padding(.bottom, VarqSpacing.regular)
        }
    }
}

private struct ReaderAnnotationRow: View {
    @Environment(\.varqPalette) private var palette
    @State private var isHovered = false
    let model: ReaderViewModel
    let item: ReaderAnnotation

    var body: some View {
        Button { Task { await model.navigate(to: item) } } label: {
            HStack(alignment: .firstTextBaseline, spacing: VarqSpacing.small) {
                Circle()
                    .fill(item.color.varqColor)
                    .overlay { Circle().strokeBorder(palette.rule) }
                    .frame(width: VarqReaderLayout.dot, height: VarqReaderLayout.dot)
                VStack(alignment: .leading, spacing: VarqSpacing.snug) {
                    if let quote = item.quote {
                        Text(quote)
                            .font(VarqTypography.bookTitle)
                            .lineSpacing(VarqTypography.quoteLineSpacing)
                            .lineLimit(3)
                    }
                    Text(item.locationLabel).font(VarqTypography.caption).foregroundStyle(palette.inkSecondary)
                    if let note = item.noteText {
                        Text(note)
                            .font(VarqTypography.control)
                            .lineSpacing(VarqTypography.quoteLineSpacing)
                            .padding(.leading, VarqSpacing.small)
                            .overlay(alignment: .leading) { palette.rule.frame(width: VarqReaderLayout.noteRule) }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .multilineTextAlignment(.leading)
            .padding(EdgeInsets(top: VarqSpacing.small, leading: VarqSpacing.regular, bottom: VarqSpacing.cozy, trailing: VarqSpacing.regular))
            .background(model.isOnPage(item) ? palette.selection : isHovered ? palette.hover : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .contextMenu { ReaderAnnotationMenu(model: model, item: item) }
        .accessibilityElement(children: .combine)
    }
}

/// Everything you can do to one highlight or note.
struct ReaderAnnotationMenu: View {
    let model: ReaderViewModel
    let item: ReaderAnnotation

    var body: some View {
        Button(item.noteText == nil ? "Add note…" : "Edit note…") { model.editNote(of: item) }
        if let quote = item.quote { Button("Copy text") { model.copy(quote) } }
        Menu("Color") { ReaderColorPicker(model: model, item: item) }
        Divider()
        if let note = item.note { Button("Delete note", role: .destructive) { Task { await model.deleteNote(note) } } }
        if let highlight = item.highlight {
            Button("Delete highlight", role: .destructive) { Task { _ = await model.deleteHighlight(highlight) } }
        }
    }
}

struct ReaderColorPicker: View {
    let model: ReaderViewModel
    let item: ReaderAnnotation

    var body: some View {
        Picker("Color", selection: Binding(get: { item.color }, set: { color in Task { await model.setColor(color, of: item) } })) {
            ForEach(HighlightColorTag.offered, id: \.self) { Text($0.displayName).tag($0) }
        }
        .pickerStyle(.inline)
        .labelsHidden()
    }
}

struct ReaderChip: View {
    @Environment(\.varqPalette) private var palette
    let label: String
    var color: HighlightColorTag?
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: VarqSpacing.snug) {
                if let color {
                    Circle().fill(color.varqColor).frame(width: VarqReaderLayout.dot, height: VarqReaderLayout.dot)
                }
                Text(label).font(VarqTypography.captionMedium).lineLimit(1)
            }
            .foregroundStyle(isOn ? palette.land : palette.ink)
            .padding(.horizontal, VarqSpacing.small)
            .scaledFrame(height: VarqReaderLayout.chipHeight)
            .background(isOn ? palette.ink : .clear, in: Capsule())
            .overlay { if !isOn { Capsule().strokeBorder(palette.rule) } }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// An empty panel says what would fill it.
struct ReaderPanelMessage: View {
    @Environment(\.varqPalette) private var palette
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: VarqSpacing.snug) {
            Text(title).font(VarqTypography.sheetTitle).accessibilityAddTraits(.isHeader)
            Text(message)
                .font(VarqTypography.control)
                .lineSpacing(VarqTypography.quoteLineSpacing)
                .foregroundStyle(palette.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(VarqSpacing.regular)
    }
}

/// Lays items out in rows, starting a new one when the next doesn't fit.
struct FlowLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let origins = origins(for: subviews, width: proposal.width ?? .infinity)
        let corners = zip(origins, subviews).map { origin, view in
            let size = view.sizeThatFits(.unspecified)
            return CGPoint(x: origin.x + size.width, y: origin.y + size.height)
        }
        return CGSize(width: corners.map(\.x).max() ?? 0, height: corners.map(\.y).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (origin, view) in zip(origins(for: subviews, width: bounds.width), subviews) {
            view.place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), proposal: .unspecified)
        }
    }

    private func origins(for subviews: Subviews, width: CGFloat) -> [CGPoint] {
        var next = CGPoint.zero
        var rowHeight: CGFloat = 0
        return subviews.map { view in
            let size = view.sizeThatFits(.unspecified)
            if next.x > 0, next.x + size.width > width {
                next = CGPoint(x: 0, y: next.y + rowHeight + spacing)
                rowHeight = 0
            }
            defer {
                next.x += size.width + spacing
                rowHeight = max(rowHeight, size.height)
            }
            return next
        }
    }
}
