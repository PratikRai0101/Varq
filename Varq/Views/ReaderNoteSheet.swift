import SwiftUI

/// Writing or changing a note, with the passage it belongs to.
struct ReaderNoteSheet: View {
    @Environment(\.varqPalette) private var palette
    let model: ReaderViewModel
    let state: NoteEditorState
    @State private var text: String
    @State private var color: HighlightColorTag
    @FocusState private var isFocused: Bool

    init(model: ReaderViewModel, state: NoteEditorState) {
        self.model = model
        self.state = state
        _text = State(initialValue: state.initialBody)
        _color = State(initialValue: state.initialColor)
    }

    var body: some View {
        let place = model.place(of: state.anchor)
        VStack(alignment: .leading, spacing: VarqSpacing.medium) {
            HStack(alignment: .firstTextBaseline, spacing: VarqSpacing.small) {
                Text(place.page.map { "Note on page \($0)" } ?? "Note").font(VarqTypography.leadStrong)
                if let chapter = place.chapter {
                    Text(chapter).font(VarqTypography.control).foregroundStyle(palette.inkSecondary).lineLimit(1)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            if let quote = state.selectedText {
                Text(quote)
                    .font(VarqTypography.quote)
                    .lineSpacing(VarqTypography.quoteLineSpacing)
                    .lineLimit(4)
                    .padding(.leading, VarqSpacing.cozy)
                    .overlay(alignment: .leading) { color.varqColor.frame(width: VarqReaderLayout.quoteRule) }
            }

            HStack(spacing: VarqSpacing.compact) {
                ForEach(offeredColors, id: \.self) { swatch($0) }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Color")

            TextEditor(text: $text)
                .font(VarqTypography.row)
                .lineSpacing(VarqTypography.bodyLineSpacing)
                .focused($isFocused)
                .scrollContentBackground(.hidden)
                .padding(VarqSpacing.compact)
                .scaledFrame(height: VarqReaderLayout.noteTextHeight)
                .background(palette.land, in: RoundedRectangle(cornerRadius: VarqRadius.control))
                .overlay {
                    RoundedRectangle(cornerRadius: VarqRadius.control)
                        .strokeBorder(isFocused ? palette.ink : palette.rule, lineWidth: isFocused ? VarqStroke.focus : VarqSpacing.hairline)
                }
                .onKeyPress(keys: [.return]) { press in
                    // Shift-Return starts a new line.
                    guard press.modifiers.isEmpty else { return .ignored }
                    save()
                    return .handled
                }
                .accessibilityLabel("Note")
                .help("Shift-Return starts a new line")

            HStack(spacing: VarqSpacing.compact) {
                if state.isSaved {
                    Button("Delete note") { Task { await model.deleteEditedNote() } }
                        .buttonStyle(VarqGhostButtonStyle(isDanger: true, font: VarqTypography.controlMedium))
                        .padding(.leading, VarqSpacing.small)
                }
                Spacer()
                Button("Cancel", action: model.cancelNoteEditing)
                    .buttonStyle(VarqSheetButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Button(action: save) {
                    HStack(spacing: VarqSpacing.snug) {
                        Text("Save")
                        Image(systemName: "return").font(VarqTypography.micro).accessibilityHidden(true)
                    }
                }
                .buttonStyle(VarqSheetButtonStyle(role: .primary))
                .disabled(trimmed.isEmpty)
            }
        }
        .varqSheet(width: VarqReaderLayout.noteSheetWidth)
        .onAppear { isFocused = true }
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// A colour that's no longer offered stays on the note until another one is picked.
    private var offeredColors: [HighlightColorTag] {
        HighlightColorTag.offered + (HighlightColorTag.offered.contains(state.initialColor) ? [] : [state.initialColor])
    }

    private func save() {
        guard !trimmed.isEmpty else { return }
        Task { await model.saveNote(body: text, color: color) }
    }

    private func swatch(_ option: HighlightColorTag) -> some View {
        Button { color = option } label: {
            HStack(spacing: VarqSpacing.snug) {
                Circle().fill(option.varqColor).frame(width: VarqReaderLayout.dot, height: VarqReaderLayout.dot)
                Text(option.displayName).font(option == color ? VarqTypography.captionStrong : VarqTypography.captionMedium)
            }
            .padding(.horizontal, VarqSpacing.small)
            .scaledFrame(height: VarqReaderLayout.swatchHeight)
            .background(option == color ? palette.selection : .clear, in: Capsule())
            .overlay { Capsule().strokeBorder(option == color ? palette.ink : palette.rule, lineWidth: option == color ? VarqStroke.weekTrack : VarqSpacing.hairline) }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(option == color ? .isSelected : [])
    }
}
