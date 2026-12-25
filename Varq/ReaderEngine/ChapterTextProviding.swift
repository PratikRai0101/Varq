import Foundation

@MainActor
protocol ChapterTextProviding: AnyObject {
    func currentChapterText() async throws -> String?
}

/// Supplies the text on screen, for books whose pages are text rather than pictures.
@MainActor
protocol VisibleTextProviding: AnyObject {
    func visibleText() async throws -> String?
}
