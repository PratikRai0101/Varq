import Foundation

struct NoteEditorState: Identifiable {
    let id: UUID
    let anchor: ReadingNoteAnchor
    let selectedText: String?
    let existingNote: ReadingNote?
    let initialBody: String
    let initialColor: HighlightColorTag

    init(anchor: ReadingNoteAnchor, initialBody: String = "", color: HighlightColorTag = .highlightYellow) {
        id = UUID()
        self.anchor = anchor
        selectedText = anchor.selectedText
        existingNote = nil
        self.initialBody = initialBody
        initialColor = color
    }

    init(note: ReadingNote, anchor: ReadingNoteAnchor) {
        id = note.id
        self.anchor = anchor
        selectedText = note.selectedText
        existingNote = note
        initialBody = note.body
        initialColor = HighlightColorTag(rawValue: note.colorTag) ?? .saffron
    }
}
