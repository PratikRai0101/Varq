import AppKit
import SwiftUI

/// What happened to each file that was added, under the Add button.
struct ImportListView: View {
    @Environment(\.varqPalette) private var palette
    let importer: ImportViewModel
    let hide: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: VarqSpacing.tight) {
                Text(title).font(VarqTypography.leadStrong).accessibilityAddTraits(.isHeader)
                if !importer.summary.isEmpty {
                    Text(importer.summary).font(VarqTypography.control).foregroundStyle(palette.inkTertiary)
                }
            }
            .padding(VarqSpacing.regular)
            .frame(maxWidth: .infinity, alignment: .leading)
            .varqDivider(.bottom)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(rows) { ImportRow(row: $0) }
                }
                .padding(.vertical, VarqSpacing.compact)
            }
            .frame(maxHeight: VarqLibraryLayout.importListMaximumHeight)
            .fixedSize(horizontal: false, vertical: true)

            HStack {
                Text("Originals stay where they are.").font(VarqTypography.caption).foregroundStyle(palette.inkTertiary)
                Spacer()
                Button(importer.isImporting ? "Hide" : "Done") {
                    if !importer.isImporting { importer.dismissImportErrors() }
                    hide()
                }
                .buttonStyle(VarqSheetButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
            .padding(VarqSpacing.cozy)
            .varqDivider(.top)
        }
        .frame(width: VarqLibraryLayout.importWidth)
        .background(palette.raised)
    }

    private var title: String {
        let count = importer.items.count
        guard count > 0 else { return importer.isImporting ? "Looking for books…" : "Nothing to add" }
        return importer.isImporting ? "Adding \(LibraryWindowViewModel.count(count, "file"))" : "Added \(importer.addedCount) of \(LibraryWindowViewModel.count(count, "file"))"
    }

    private var rows: [ImportRow.Model] { ImportRow.Model.rows(for: importer.items) }
}

struct ImportRow: View {
    struct Model: Identifiable, Equatable {
        let items: [ImportItem]
        var id: UUID { items[0].id }

        /// Files added one after another fold into one line, so problems stay in view.
        static func rows(for items: [ImportItem]) -> [Model] {
            var rows: [Model] = []
            for item in items {
                if item.state == .added, let last = rows.last, last.items[0].state == .added {
                    rows[rows.count - 1] = Model(items: last.items + [item])
                } else {
                    rows.append(Model(items: [item]))
                }
            }
            return rows
        }

        var title: String {
            guard items.count > 2 else { return items.map(\.fileName).joined(separator: ", ") }
            return "\(items[0].fileName) and \(items.count - 1) more"
        }
    }

    @Environment(\.varqPalette) private var palette
    let row: Model

    var body: some View {
        HStack(alignment: .top, spacing: VarqSpacing.cozy) {
            icon.frame(width: VarqLibraryLayout.railAddButton, height: VarqLibraryLayout.railAddButton)
            VStack(alignment: .leading, spacing: VarqSpacing.micro) {
                Text(verbatim: row.title)
                    .font(VarqTypography.controlMedium)
                    .lineLimit(2)
                    .truncationMode(.middle)
                if let detail {
                    Text(verbatim: detail)
                        .font(VarqTypography.caption)
                        .foregroundStyle(palette.inkTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if case .damaged = row.items[0].state, let url = row.items[0].url {
                    Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
                        .buttonStyle(.plain)
                        .underline()
                        .font(VarqTypography.captionMedium)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, VarqSpacing.regular)
        .padding(.vertical, VarqSpacing.compact)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var icon: some View {
        switch row.items[0].state {
        case .waiting:
            Image(systemName: "circle.dotted").foregroundStyle(palette.inkTertiary).accessibilityLabel("Waiting")
        case .copying:
            ProgressView().controlSize(.small)
        case .added:
            Image(systemName: "checkmark").font(VarqTypography.controlStrong).accessibilityLabel("Added")
        case .damaged:
            Image(systemName: "exclamationmark.circle.fill").foregroundStyle(palette.danger).accessibilityLabel("Couldn't be added")
        case .skipped:
            Image(systemName: "xmark").font(VarqTypography.controlStrong).foregroundStyle(palette.inkTertiary).accessibilityLabel("Skipped")
        }
    }

    private var detail: String? {
        let item = row.items[0]
        let size = item.byteCount.map { ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .file) }
        return switch item.state {
        case .waiting: size
        case .copying: ["Copying into your library…", size].compactMap { $0 }.joined(separator: " ")
        case .added: nil
        case let .damaged(message), let .skipped(message): message
        }
    }
}
