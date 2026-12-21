import AppKit
import Foundation

@MainActor
protocol BookRenderer: AnyObject {
    var view: NSView { get }
    var currentLocator: BookLocator? { get }
    var readingProgressFraction: Double { get }
    /// The pages on screen, or nil when nothing is open.
    var pagePosition: ReaderPagePosition? { get }
    var supportedFormat: BookFormat { get }
    /// The space between the edge of the view and the text, so page furniture can line up with it.
    var pageInset: CGFloat { get }
    /// Pictures on the open chapter that couldn't be loaded.
    var missingImageCount: Int { get }

    func open(bookURL: URL, at locator: BookLocator?) async throws
    func updateReadingAppearance(_ appearance: ReadingAppearance) async throws
    func updateViewport() async throws
    /// The page a saved place falls on, for contents, highlights and notes.
    func pageNumber(for locator: BookLocator) -> Int?
    func pageNumber(for anchor: TextHighlightAnchor) -> Int?
    func close() async
    func goForward() async throws -> Bool
    func goBackward() async throws -> Bool
    func go(to locator: BookLocator) async throws
    func navigate(to highlightAnchor: TextHighlightAnchor) async throws
    func renderHighlights(_ highlights: [Highlight]) async
    func renderNotes(_ notes: [ReadingNote]) async
}

extension BookRenderer {
    var readingProgressFraction: Double {
        currentLocator?.progression ?? 0
    }

    var pagePosition: ReaderPagePosition? { nil }

    var pageInset: CGFloat { 0 }

    var missingImageCount: Int { 0 }

    func pageNumber(for locator: BookLocator) -> Int? { nil }

    func pageNumber(for anchor: TextHighlightAnchor) -> Int? {
        pageNumber(for: anchor.locator)
    }

    func updateViewport() async throws {}

    func navigate(to highlightAnchor: TextHighlightAnchor) async throws {
        try await go(to: highlightAnchor.locator)
    }

    func renderHighlights(_ highlights: [Highlight]) async {}

    func renderNotes(_ notes: [ReadingNote]) async {}
}

enum BookRendererError: LocalizedError, Equatable {
    case cannotOpenDocument
    case incompatibleLocatorFormat(BookFormat)
    case invalidLocator

    var errorDescription: String? {
        switch self {
        case .cannotOpenDocument: "The file may be damaged or incomplete."
        case .incompatibleLocatorFormat, .invalidLocator: "That place isn't in this copy of the book."
        }
    }
}
