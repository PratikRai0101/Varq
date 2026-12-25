#if os(iOS)
import SwiftUI

/// The open note page, over the whole window.
struct ReaderNotePage: View {
    @Environment(\.varqPalette) private var palette
    @State private var isDeleting = false
    let model: ReaderViewModel
    let page: NotePage

    private var notebook: ReaderNotebook { model.notebook }

    var body: some View {
        VStack(spacing: 0) {
            ReaderBar(title: title, backTitle: "Back to reading", close: notebook.close) { tools }
                .background(palette.raised)
                .varqDivider(.bottom)
            NotePageCanvas(notebook: notebook, page: page, isPencilOnly: model.ink.hasUsedPencil)
                .overlay(alignment: .top) {
                    if let message = notebook.errorMessage {
                        ReaderBanner(message: message, retry: nil, dismiss: notebook.dismissError).padding(VarqSpacing.regular)
                    }
                }
        }
        .background(palette.land)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private var title: String {
        let count = notebook.pages.count
        return count > 1 ? "Note page \(notebook.number(of: page) ?? count) of \(count)" : "Note page"
    }

    @ViewBuilder
    private var tools: some View {
        ReaderToolButton(title: "Previous note page", symbol: "chevron.up") { notebook.step(by: -1) }.disabled(!notebook.canStep(by: -1))
        ReaderToolButton(title: "Next note page", symbol: "chevron.down") { notebook.step(by: 1) }.disabled(!notebook.canStep(by: 1))
        ReaderToolSeparator()
        ReaderHistoryButtons(history: notebook.history)
        ReaderToolSeparator()
        Menu {
            Picker("Paper", selection: Binding(get: { page.paper }, set: notebook.setPaper)) {
                ForEach(NotePaper.allCases, id: \.self) { Text($0.displayName).tag($0) }
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: VarqSpacing.snug) {
                Text(page.paper.displayName)
                Image(systemName: "chevron.down").font(VarqTypography.microStrong)
            }
        }
        .buttonStyle(VarqBarButtonStyle())
        .accessibilityLabel("Paper, \(page.paper.displayName.lowercased())")
        ReaderToolButton(title: "New note page", symbol: "plus") { Task { await model.addNotePage() } }.disabled(!notebook.canAddPage)
        ReaderToolButton(title: "Delete this page", symbol: "trash") { isDeleting = true }
            .confirmationDialog("Delete this note page?", isPresented: $isDeleting, titleVisibility: .visible) {
                Button("Delete page", role: .destructive) { notebook.delete(page) }
            } message: {
                Text("Its writing can't be brought back.")
            }
    }
}
#endif
