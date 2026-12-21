import Foundation

/// Text picked on the page, and where it is in the renderer's view from the top left.
struct ReaderSelection: Equatable {
    let anchor: TextHighlightAnchor
    let bounds: CGRect
}

@MainActor
protocol TextSelectionProviding: AnyObject {
    func selectedTextHighlightAnchor() async throws -> TextHighlightAnchor?
    /// Called with nil as soon as a selection starts to change, then with the finished one.
    func setSelectionHandler(_ handler: @escaping (ReaderSelection?) -> Void)
    func clearSelection() async
}
