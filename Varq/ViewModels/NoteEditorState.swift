import Foundation

struct NoteEditorState: Identifiable {
    let id: UUID
    let anchor: ReadingNoteAnchor
    let selectedText: String?
    let existingNote: ReadingNote?
    /// Set when editing a note that was saved on the highlight itself, before notes had their own record.
    let highlightWithNote: Highlight?
    let initialBody: String
    let initialColor: HighlightColorTag

    init(anchor: ReadingNoteAnchor, initialBody: String = "", color: HighlightColorTag = .highlightYellow, highlightWithNote: Highlight? = nil) {
        id = UUID()
        self.anchor = anchor
        selectedText = anchor.selectedText
        existingNote = nil
        self.highlightWithNote = highlightWithNote
        self.initialBody = initialBody
        initialColor = color
    }

    init(note: ReadingNote, anchor: ReadingNoteAnchor) {
        id = note.id
        self.anchor = anchor
        selectedText = note.selectedText
        existingNote = note
        highlightWithNote = nil
        initialBody = note.body
        initialColor = HighlightColorTag(rawValue: note.colorTag) ?? .saffron
    }

    var isSaved: Bool { existingNote != nil || highlightWithNote != nil }
}
