import Foundation
import Observation

/// The export sheet: which highlights go out, where to, and what the files will say.
@MainActor
@Observable
final class ObsidianVaultExportViewModel {
    enum Scope {
        case book, library
    }

    /// The book the sheet was opened for, unless it is private or has nothing marked.
    let book: Book?
    private let library: [Book]
    private let destinationService: any ObsidianVaultFolderSelecting & ObsidianVaultBookmarkStoring
    private let exportService: ObsidianVaultExportService

    var scope: Scope { didSet { errorMessage = nil } }
    private(set) var folder: URL?
    private(set) var report: ObsidianVaultExportReport?
    private(set) var errorMessage: String?

    /// The preview is for checking the shape of the files, not for reading a whole library.
    static let previewLimit = 4_000

    init(
        book: Book?,
        library: [Book],
        destinationService: (any ObsidianVaultFolderSelecting & ObsidianVaultBookmarkStoring)? = nil,
        exportService: ObsidianVaultExportService? = nil
    ) {
        let book = book.flatMap { Self.canExport($0) ? $0 : nil }
        self.book = book
        self.library = library
        self.destinationService = destinationService ?? ObsidianVaultDestinationService()
        self.exportService = exportService ?? ObsidianVaultExportService()
        scope = book == nil ? .library : .book
        do {
            folder = try self.destinationService.resolve()
        } catch {
            errorMessage = "Varq can't reach the vault it used last time. Choose the folder again."
        }
    }

    // MARK: What goes out

    var books: [Book] {
        switch scope {
        case .book: book.map { [$0] } ?? []
        case .library: exportableLibrary
        }
    }

    var exportableLibrary: [Book] { library.filter(Self.canExport) }

    /// Private books never leave the app this way, and the sheet says so when it leaves one out.
    var leavesOutPrivateBooks: Bool {
        scope == .library && library.contains { $0.isPrivate && Self.hasMarks($0) }
    }

    var preview: String {
        var text = ""
        for book in books {
            text += (text.isEmpty ? "" : "\n\n") + HighlightMarkdown.text(for: book)
            if text.count > Self.previewLimit { return String(text.prefix(Self.previewLimit)) + "…" }
        }
        return text
    }

    /// "9 highlights", or the notes when nothing is highlighted.
    static func summary(of books: [Book]) -> String {
        let highlights = books.reduce(0) { $0 + $1.highlights.count }
        guard highlights == 0 else { return LibraryWindowViewModel.count(highlights, "highlight") }
        return LibraryWindowViewModel.count(books.reduce(0) { $0 + $1.notes.count }, "note")
    }

    private static func canExport(_ book: Book) -> Bool { !book.isPrivate && hasMarks(book) }
    private static func hasMarks(_ book: Book) -> Bool { !book.highlights.isEmpty || !book.notes.isEmpty }

    // MARK: Where to

    /// The way people write it, with ~ for their home folder.
    var folderLabel: String? { folder.map { Self.label(for: $0) } }

    static func label(for folder: URL) -> String {
        let parts = folder.standardizedFileURL.pathComponents
        // The sandbox has a home folder of its own, so the system can't shorten the real one.
        guard parts.count > 2, parts[1] == "Users" else { return folder.path }
        return (["~"] + parts.dropFirst(3)).joined(separator: "/")
    }

    func chooseFolder() async {
        guard let url = await destinationService.selectFolder() else { return }
        folder = url
        errorMessage = nil
    }

    // MARK: Exporting

    var canExport: Bool { folder != nil && !books.isEmpty }

    func export() {
        guard let folder, canExport else { return }
        guard folder.startAccessingSecurityScopedResource() else {
            errorMessage = "Varq needs permission to use this folder. Choose it again."
            return
        }
        defer { folder.stopAccessingSecurityScopedResource() }
        do {
            report = try exportService.export(books: books, among: library, to: folder)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
