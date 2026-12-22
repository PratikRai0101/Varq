import SwiftUI

/// Sends highlights to an Obsidian vault as Markdown.
struct ExportSheet: View {
    @Environment(\.varqPalette) private var palette
    @Environment(\.varqTextScale) private var textScale
    @Environment(\.dismiss) private var dismiss
    @State private var model: ObsidianVaultExportViewModel

    init(book: Book?, library: [Book]) {
        _model = State(initialValue: ObsidianVaultExportViewModel(book: book, library: library))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: VarqSpacing.regular) {
            Text("Export highlights to Obsidian")
                .font(VarqTypography.leadStrong)
                .accessibilityAddTraits(.isHeader)
            row("Vault folder", topPadding: VarqSpacing.snug) { folder }
            row("Books") { scope }
            row("Preview", topPadding: VarqSpacing.compact) {
                VStack(alignment: .leading, spacing: VarqSpacing.small) {
                    preview
                    footnote
                }
            }
            HStack(spacing: VarqSpacing.compact) {
                Spacer()
                if model.report == nil {
                    Button("Cancel", role: .cancel) { dismiss() }
                        .buttonStyle(VarqSheetButtonStyle())
                        .keyboardShortcut(.cancelAction)
                    Button("Export \(ObsidianVaultExportViewModel.summary(of: model.books))", action: model.export)
                        .buttonStyle(VarqSheetButtonStyle(role: .primary))
                        .keyboardShortcut(.defaultAction)
                        .disabled(!model.canExport)
                } else {
                    Button("Done") { dismiss() }
                        .buttonStyle(VarqSheetButtonStyle(role: .primary))
                        .keyboardShortcut(.defaultAction)
                }
            }
        }
        .varqSheet(width: VarqSheetLayout.wideWidth)
    }

    private func row(_ label: String, topPadding: CGFloat = 0, @ViewBuilder content: () -> some View) -> some View {
        let layout = textScale.isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: VarqSpacing.snug))
            : AnyLayout(HStackLayout(alignment: .top, spacing: VarqSpacing.cozy))
        return layout {
            Text(label)
                .font(VarqTypography.control)
                .foregroundStyle(palette.inkSecondary)
                .padding(.top, textScale.isLarge ? 0 : topPadding)
                .frame(width: textScale.isLarge ? nil : textScale.gently(VarqSheetLayout.labelWidth), alignment: .trailing)
            content().frame(maxWidth: .infinity, alignment: .leading)
        }
        .disabled(model.report != nil)
    }

    private var folder: some View {
        HStack(spacing: VarqSpacing.compact) {
            Text(model.folderLabel ?? "Not chosen yet")
                .font(VarqTypography.control)
                .foregroundStyle(model.folder == nil ? palette.inkTertiary : palette.ink)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.horizontal, VarqSpacing.compact)
                .frame(maxWidth: .infinity, minHeight: textScale.gently(VarqSheetLayout.fieldHeight), alignment: .leading)
                .background(palette.field, in: RoundedRectangle(cornerRadius: VarqRadius.small))
                .overlay { RoundedRectangle(cornerRadius: VarqRadius.small).strokeBorder(palette.rule) }
            Button("Choose…") { Task { await model.chooseFolder() } }.buttonStyle(VarqSheetButtonStyle())
        }
    }

    private var scope: some View {
        VStack(alignment: .leading, spacing: VarqSpacing.compact) {
            if let book = model.book {
                VarqRadioButton(title: "\(book.title) · \(ObsidianVaultExportViewModel.summary(of: [book]))", isOn: model.scope == .book) { model.scope = .book }
            }
            VarqRadioButton(
                title: "All books · \(ObsidianVaultExportViewModel.summary(of: model.exportableLibrary))", isOn: model.scope == .library
            ) { model.scope = .library }
        }
    }

    private var preview: some View {
        ScrollView {
            Text(model.books.isEmpty ? "Nothing is marked yet. Highlight a passage while you read and it shows up here." : model.preview)
                .font(VarqTypography.path)
                .lineSpacing(VarqTypography.bodyLineSpacing)
                .foregroundStyle(palette.inkSecondary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(VarqSpacing.cozy)
        }
        .frame(height: VarqSheetLayout.previewHeight)
        .background(palette.field, in: RoundedRectangle(cornerRadius: VarqRadius.small))
        .overlay { RoundedRectangle(cornerRadius: VarqRadius.small).strokeBorder(palette.rule) }
        // A different set of books is a different text, so it starts at the top.
        .id(model.scope)
        .accessibilityLabel("Preview")
    }

    @ViewBuilder
    private var footnote: some View {
        Group {
            if let error = model.errorMessage {
                Text(error).foregroundStyle(palette.danger)
            } else if model.report != nil {
                Label("Exported to the Varq folder in your vault.", systemImage: "checkmark").foregroundStyle(palette.ink)
            } else if model.leavesOutPrivateBooks {
                Text("One file per book, updated in place next time. Private books are left out.")
            } else {
                Text("One file per book, updated in place next time.")
            }
        }
        .font(VarqTypography.caption)
        .foregroundStyle(palette.inkSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }
}
