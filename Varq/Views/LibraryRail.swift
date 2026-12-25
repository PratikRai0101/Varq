import SwiftUI

/// Shelves, collections and the week's reading, down the left side of the library.
struct LibraryRail: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette
    @Environment(\.varqTextScale) private var textScale

    private var library: LibraryViewModel { window.library }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Varq")
                    .font(VarqTypography.wordmark)
                    .padding(.leading, VarqSpacing.small)
                    .accessibilityAddTraits(.isHeader)
                #if os(iOS)
                Spacer()
                Button("Settings", systemImage: "gearshape") { window.sheet = .settings }
                    .labelStyle(.iconOnly)
                    .buttonStyle(VarqBarButtonStyle())
                #endif
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header("Shelves")
                    ForEach(LibraryShelf.automatic, id: \.self) { RailRow(shelf: $0) }
                    collectionsHeader
                    if library.collections.isEmpty {
                        Text("No collections yet")
                            .font(VarqTypography.control)
                            .foregroundStyle(palette.inkTertiary)
                            .padding(.horizontal, VarqSpacing.small)
                            .frame(height: textScale(VarqLibraryLayout.railRowHeight))
                    }
                    ForEach(library.collections) { collection in
                        RailRow(shelf: .collection(collection.id))
                            .contextMenu {
                                Button("Edit collection…") { window.sheet = .editCollection(collection) }
                                Divider()
                                Button("Delete collection…", role: .destructive) { window.collectionToDelete = collection }
                            }
                    }
                    RailRow(shelf: .privateBooks)
                        .contextMenu {
                            if window.privateShelf.isUnlocked {
                                Button("Lock now") { window.privateShelf.lock() }
                            }
                        }
                    // Bigger text leaves no room for it under the list.
                    if textScale.isGrown { week.padding(.top, VarqSpacing.large) }
                }
            }
            .scrollIndicators(.never)
            if !textScale.isGrown { week }
        }
        .padding(VarqLibraryLayout.railPadding)
        .frame(width: textScale.column(VarqLibraryLayout.railWidth))
        .frame(maxHeight: .infinity)
        .background(palette.rail)
        .overlay(alignment: .trailing) {
            if palette.isIncreasedContrast { palette.ink.frame(width: VarqSpacing.hairline) }
        }
    }

    @ViewBuilder
    private var week: some View {
        if !library.allBooks.isEmpty {
            ReadingWeekView(week: window.week).padding(.horizontal, VarqSpacing.small)
        }
    }

    private func header(_ title: String) -> some View {
        Text(title)
            .font(VarqTypography.captionStrong)
            .foregroundStyle(palette.inkTertiary)
            .padding(VarqLibraryLayout.railHeaderPadding)
            .accessibilityAddTraits(.isHeader)
    }

    private var collectionsHeader: some View {
        HStack {
            header("Collections")
            Spacer()
            Button("New collection", systemImage: "plus") { window.sheet = .newCollection([]) }
                .labelStyle(.iconOnly)
                .font(VarqTypography.captionStrong)
                .buttonStyle(.plain)
                .foregroundStyle(palette.inkTertiary)
                .scaledFrame(width: VarqLibraryLayout.railAddButton, height: VarqLibraryLayout.railAddButton)
                .contentShape(Rectangle())
                .padding(.top, VarqSpacing.roomy)
                .padding(.trailing, VarqSpacing.snug)
                .help("New collection (⌥⌘N)")
        }
    }
}

private struct RailRow: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette
    @Environment(\.varqTextScale) private var textScale
    @State private var isHovered = false
    @State private var isTargeted = false
    let shelf: LibraryShelf

    private var isSelected: Bool { window.library.shelf == shelf }
    private var collectionID: UUID? {
        if case let .collection(id) = shelf { id } else { nil }
    }

    var body: some View {
        Button {
            window.library.searchText = ""
            window.library.shelf = shelf
            window.isRailOpen = false
        } label: {
            HStack(spacing: VarqLibraryLayout.railRowSpacing) {
                if let symbolName = shelf == .privateBooks && window.privateShelf.isUnlocked ? "lock.open" : shelf.symbolName {
                    Image(systemName: symbolName)
                        .font(VarqTypography.control)
                        .scaledFrame(width: VarqLibraryLayout.railSymbolWidth)
                        .accessibilityHidden(true)
                }
                Text(window.library.title(for: shelf)).lineLimit(1)
                Spacer(minLength: 0)
                Text(isTargeted ? "+1" : "\(window.library.count(for: shelf))")
                    .font(isTargeted ? VarqTypography.controlStrong : VarqTypography.railCount)
                    .monospacedDigit()
            }
            .font(isSelected ? VarqTypography.railRowStrong : VarqTypography.railRow)
            .foregroundStyle(isSelected || isTargeted ? palette.ink : palette.inkSecondary)
            .padding(.horizontal, VarqSpacing.small)
            .frame(height: textScale(VarqLibraryLayout.railRowHeight))
            .background(background, in: RoundedRectangle(cornerRadius: VarqRadius.control))
            .overlay {
                if isTargeted || (isSelected && palette.isIncreasedContrast) {
                    RoundedRectangle(cornerRadius: VarqRadius.control)
                        .strokeBorder(palette.ink, lineWidth: isTargeted ? VarqStroke.focus : VarqSpacing.hairline)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .modifier(CollectionDrop(collectionID: collectionID, isTargeted: $isTargeted))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var background: Color {
        if isTargeted { return palette.sun.opacity(VarqLibraryLayout.searchMatchOpacity) }
        return isSelected ? palette.selection : isHovered ? palette.hover : .clear
    }
}

/// Only collections take books. Shelves fill themselves.
private struct CollectionDrop: ViewModifier {
    @Environment(LibraryWindowViewModel.self) private var window
    let collectionID: UUID?
    @Binding var isTargeted: Bool

    func body(content: Content) -> some View {
        if let collectionID {
            content.dropDestination(for: BookDragItem.self) { items, _ in
                window.file(items.flatMap(\.bookIDs), in: collectionID)
            } isTargeted: { isTargeted = $0 }
        } else {
            content
        }
    }
}

/// Seven days of reading as the sun's path. It reaches the horizon when the week's goal is met.
private struct ReadingWeekView: View {
    @Environment(\.varqPalette) private var palette
    let week: ReadingWeek

    var body: some View {
        VStack(alignment: .leading, spacing: VarqSpacing.tight) {
            arc.padding(.bottom, VarqSpacing.compact)
            Text(week.seconds > 0 ? ReadingDurationText.text(for: week.seconds) : "0 min")
                .font(VarqTypography.statValue)
            Text(["read this week", week.habit].compactMap { $0 }.joined(separator: ", "))
                .font(VarqTypography.control)
                .foregroundStyle(palette.inkTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var arc: some View {
        let fraction = min(max(week.fraction, 0), 1)
        return ZStack {
            SunPath().stroke(
                palette.inkTertiary.opacity(VarqOpacity.weekArcTrack),
                style: StrokeStyle(lineWidth: VarqStroke.weekTrack, lineCap: .round, dash: [VarqStroke.weekDash, VarqStroke.weekGap])
            )
            SunPath(fraction: fraction)
                .stroke(palette.sun, style: StrokeStyle(lineWidth: VarqLibraryLayout.weekArcLineWidth, lineCap: .round))
            GeometryReader { proxy in
                Circle()
                    .fill(palette.sun)
                    .frame(width: VarqLibraryLayout.weekArcMarker, height: VarqLibraryLayout.weekArcMarker)
                    .position(SunPath.point(at: fraction, in: proxy.size))
            }
        }
        .aspectRatio(VarqLibraryLayout.weekArcAspectRatio, contentMode: .fit)
        .overlay(alignment: .bottom) { palette.inkTertiary.frame(height: VarqSpacing.hairline) }
        .accessibilityHidden(true)
    }
}

private struct SunPath: Shape {
    var fraction = 1.0

    func path(in rect: CGRect) -> Path {
        Path { path in
            let steps = 64
            path.move(to: Self.point(at: 0, in: rect.size))
            for step in 1...steps { path.addLine(to: Self.point(at: fraction * Double(step) / Double(steps), in: rect.size)) }
        }
    }

    /// Half an ellipse from the left horizon to the right.
    static func point(at fraction: Double, in size: CGSize) -> CGPoint {
        let inset = VarqLibraryLayout.weekArcMarker / 2
        let angle = Double.pi * (1 - fraction)
        return CGPoint(
            x: size.width / 2 + CGFloat(cos(angle)) * (size.width / 2 - inset),
            y: size.height - CGFloat(sin(angle)) * (size.height - inset)
        )
    }
}
