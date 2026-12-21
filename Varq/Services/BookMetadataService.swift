import Foundation

struct BookFileDetails: Equatable, Sendable {
    let title: String
    let author: String
    let coverImageData: Data?
}

/// Reads what a book's own file says about it.
struct BookMetadataService {
    func details(for format: BookFormat, at fileURL: URL, fallbackTitle: String) async throws -> BookFileDetails {
        switch format {
        case .epub:
            let epub = try await EpubParserService().parse(at: fileURL, fallbackTitle: fallbackTitle)
            return BookFileDetails(title: epub.title, author: epub.author, coverImageData: epub.coverImageData)
        case .pdf:
            let pdf = try await PDFParserService().parse(at: fileURL, fallbackTitle: fallbackTitle)
            return BookFileDetails(title: pdf.title, author: pdf.author, coverImageData: pdf.coverImageData)
        case .cbz, .cbr:
            throw LibraryMetadataRefreshError.unsupportedFormat
        }
    }
}
