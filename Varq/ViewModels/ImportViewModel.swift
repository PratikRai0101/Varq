import AppKit
import Observation
import SwiftData
import UniformTypeIdentifiers

struct ImportFileError: Identifiable, Equatable {
    let id = UUID()
    let fileName: String
    let message: String
}

/// One file on its way into the library.
struct ImportItem: Identifiable, Equatable {
    enum State: Equatable {
        case waiting
        case copying
        case added
        /// The file can't be read. Offers to show it in Finder.
        case damaged(String)
        /// Nothing is wrong with the file, but it wasn't added.
        case skipped(String)
    }

    let id = UUID()
    let url: URL?
    let fileName: String
    let byteCount: Int?
    var state: State

    init(url: URL, state: State = .waiting) {
        self.url = url
        fileName = url.lastPathComponent
        byteCount = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize
        self.state = state
    }

    init(fileName: String, state: State) {
        url = nil
        self.fileName = fileName
        byteCount = nil
        self.state = state
    }
}

private enum ImportViewModelError: LocalizedError {
    case duplicateBook
    case busy
    var errorDescription: String? {
        switch self {
        case .duplicateBook: "This book is already in your library."
        case .busy: "Another import is already in progress. Try again when it finishes."
        }
    }
}

@MainActor
@Observable
final class ImportViewModel {
    static let supportedContentTypes = [UTType.pdf] + ["epub", "cbz"].compactMap { UTType(filenameExtension: $0) }
    static let supportedContentTypeIdentifiers = supportedContentTypes.map(\.identifier)

    /// The files of the latest batch, in the order they were added.
    private(set) var items: [ImportItem] = []
    private(set) var importErrors: [ImportFileError] = []
    private(set) var isImporting = false
    private(set) var recoveryError: String?
    var isImportRecoveryRequired: Bool { recoveryError != nil }
    private let importer: ImportService
    private let duplicateDetectionService: DuplicateDetectionService
    private let folderImportService: FolderImportService
    private let saveChanges: (ModelContext) throws -> Void
    private let onRecoveryRequired: (String) -> Void

    init(
        importer: ImportService,
        duplicateDetectionService: DuplicateDetectionService? = nil,
        folderImportService: FolderImportService? = nil,
        saveChanges: @escaping (ModelContext) throws -> Void = { try $0.save() },
        onRecoveryRequired: @escaping (String) -> Void = { _ in }
    ) {
        self.importer = importer
        self.duplicateDetectionService = duplicateDetectionService ?? DuplicateDetectionService()
        self.folderImportService = folderImportService ?? FolderImportService()
        self.saveChanges = saveChanges
        self.onRecoveryRequired = onRecoveryRequired
    }

    var addedCount: Int { items.count { $0.state == .added } }
    var failedCount: Int { importErrors.count }

    /// "3 added · 1 copying · 2 couldn't be added"
    var summary: String {
        let remaining = items.count { $0.state == .waiting || $0.state == .copying }
        return [
            addedCount > 0 ? "\(addedCount) added" : nil,
            remaining > 0 ? "\(remaining) copying" : nil,
            failedCount > 0 ? "\(failedCount) couldn't be added" : nil,
        ].compactMap { $0 }.joined(separator: " · ")
    }

    func dismissImportErrors() {
        importErrors = []
        if !isImporting { items = [] }
    }

    private func report(_ message: String, for url: URL) {
        importErrors.append(ImportFileError(fileName: url.lastPathComponent, message: message))
        let isReadable = Self.supportedExtensions.contains(url.pathExtension.lowercased())
        let isDuplicate = message == ImportViewModelError.duplicateBook.localizedDescription
        setState(isReadable && !isDuplicate ? .damaged(message) : .skipped(message), for: url)
    }

    private func reportBatch(_ message: String, fileName: String = "Import") {
        importErrors.append(ImportFileError(fileName: fileName, message: message))
        items.append(ImportItem(fileName: fileName, state: .skipped(message)))
    }

    private func setState(_ state: ImportItem.State, for url: URL) {
        if let index = items.lastIndex(where: { $0.url == url && $0.state != .added }) {
            items[index].state = state
        } else {
            items.append(ImportItem(url: url, state: state))
        }
    }

    private static let supportedExtensions = [BookFormat.epub, .pdf, .cbz].map(\.rawValue)

    /// Parser errors describe the file format. People need to know what to do with the file.
    private func message(for error: any Error, at url: URL) -> String {
        let fileExtension = url.pathExtension.lowercased()
        guard Self.supportedExtensions.contains(fileExtension) else {
            let format = fileExtension.isEmpty ? "This kind of file" : fileExtension.uppercased()
            return "\(format) isn't supported. Varq reads EPUB, PDF and CBZ."
        }
        if !(error is ImportServiceError), error is any LocalizedError || error is CocoaError {
            return error.localizedDescription
        }
        return "This file is damaged, so Varq couldn't read it. Try downloading it again."
    }

    func chooseFiles(allowDirectories: Bool = false) -> [URL] {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = !allowDirectories
        panel.canChooseFiles = !allowDirectories
        panel.canChooseDirectories = allowDirectories
        panel.allowedContentTypes = allowDirectories ? [.folder] : Self.supportedContentTypes
        return panel.runModal() == .OK ? panel.urls : []
    }

    func importDirectory(_ directoryURL: URL, into context: ModelContext) async {
        guard await beginBatch(using: context) else { return }
        defer { isImporting = false }
        await runImportFolder(directoryURL, into: context)
    }

    private func runImportFolder(_ directoryURL: URL, into context: ModelContext) async {
        do {
            try await folderImportService.withBooks(in: directoryURL) { discovery in
                await runImportFiles(discovery.files, into: context)
                for issue in discovery.issues { report(issue.message, for: issue.url) }
            }
        } catch {
            reportBatch(error.localizedDescription, fileName: directoryURL.lastPathComponent)
        }
    }

    func importDroppedFiles(_ providers: [NSItemProvider], into context: ModelContext) async {
        guard await beginBatch(using: context) else { return }
        defer { isImporting = false }
        var urls: [URL] = []
        for provider in providers {
            if let url = await provider.fileURL() { urls.append(url) }
        }
        let folders = urls.filter { $0.hasDirectoryPath }
        await runImportFiles(urls.filter { !$0.hasDirectoryPath }, into: context)
        for folder in folders { await runImportFolder(folder, into: context) }
    }

    func importFiles(_ urls: [URL], into context: ModelContext) async {
        guard await beginBatch(using: context) else { return }
        defer { isImporting = false }
        await runImportFiles(urls, into: context)
    }

    private func beginBatch(using context: ModelContext) async -> Bool {
        guard !isImporting else {
            reportBatch(ImportViewModelError.busy.localizedDescription)
            return false
        }
        isImporting = true
        importErrors = []
        items = []
        do {
            guard try await !importer.hasPendingImports() else { throw ImportRecoveryError.pendingChange }
            recoveryError = nil
            // Preserve edits before filesystem changes; never roll back the caller's context.
            if context.hasChanges { try saveChanges(context) }
            return true
        } catch {
            reportBatch(error.localizedDescription)
            await requireRecoveryIfPending(error.localizedDescription)
            isImporting = false
            return false
        }
    }

    private func runImportFiles(_ urls: [URL], into context: ModelContext) async {
        items.append(contentsOf: urls.map { ImportItem(url: $0) })
        for url in urls {
            var imported: ImportedBook?
            var committed = false
            setState(.copying, for: url)
            do {
                let copy = try await importFile(at: url)
                imported = copy
                let insertionContext = ModelContext(context.container)
                insertionContext.autosaveEnabled = false
                let books = try insertionContext.fetch(FetchDescriptor<Book>())
                guard !duplicateDetectionService.hasDuplicate(contentHash: copy.contentHash, among: books) else {
                    throw ImportViewModelError.duplicateBook
                }
                let book = Book(id: copy.id, title: copy.title, author: copy.author, coverImageData: copy.coverImageData,
                                libraryRelativePath: copy.libraryRelativePath, contentHash: copy.contentHash, format: copy.format)
                insertionContext.insert(book)
                try saveChanges(insertionContext)
                committed = true
                // Cleanup is outside persistence rollback: never abandon a committed copy.
                try await importer.completeImportedBook(copy)
                setState(.added, for: url)
            } catch {
                var message = message(for: error, at: url)
                if let imported, !committed {
                    do {
                        // A thrown save is not permission to delete a referenced file.
                        // Re-read committed state before abandoning any managed copy.
                        let persisted = ModelContext(context.container)
                        persisted.autosaveEnabled = false
                        let rows = try persisted.fetch(FetchDescriptor<Book>())
                        if rows.contains(where: { $0.id == imported.id || $0.libraryRelativePath == imported.libraryRelativePath }) {
                            message += " The committed database state must be reconciled before cleanup."
                        } else {
                            try await importer.discardImportedBook(at: imported.libraryRelativePath)
                        }
                    } catch { message += " Cleanup also failed: " + error.localizedDescription }
                } else if committed {
                    message = "The book was saved, but import cleanup is incomplete. " + message
                }
                report(message, for: url)
                await requireRecoveryIfPending(message)
                if isImportRecoveryRequired { break }
            }
        }
    }

    private func requireRecoveryIfPending(_ message: String) async {
        let pending: Bool
        do { pending = try await importer.hasPendingImports() }
        catch { pending = true }
        guard pending else { return }
        let diagnosis = "Library recovery is required. " + message
        recoveryError = diagnosis
        onRecoveryRequired(diagnosis)
    }

    private func importFile(at url: URL) async throws -> ImportedBook {
        switch url.pathExtension.lowercased() {
        case BookFormat.epub.rawValue: try await importer.importEpub(at: url)
        case BookFormat.pdf.rawValue: try await importer.importPDF(at: url)
        case BookFormat.cbz.rawValue: try await importer.importCBZ(at: url)
        default: throw ImportServiceError.unsupportedFormat
        }
    }
}

private extension NSItemProvider {
    func fileURL() async -> URL? {
        await withCheckedContinuation { continuation in
            loadObject(ofClass: NSURL.self) { object, _ in
                let url = (object as? NSURL).map { $0 as URL }
                continuation.resume(returning: url)
            }
        }
    }
}
