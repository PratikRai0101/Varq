import Foundation

struct ReaderTableOfContentsEntry: Identifiable, Equatable {
    let id: Int
    let title: String
    let locator: BookLocator
    var depth = 0
    var page: Int?
    /// An element id inside the chapter, when the entry points past its start.
    var fragment: String?
}

@MainActor
protocol TableOfContentsProviding: AnyObject {
    func tableOfContents() async throws -> [ReaderTableOfContentsEntry]
    func go(to entry: ReaderTableOfContentsEntry) async throws
}

extension TableOfContentsProviding where Self: BookRenderer {
    func go(to entry: ReaderTableOfContentsEntry) async throws {
        try await go(to: entry.locator)
    }
}
