import Foundation

/// Groups comic pages into the pages shown together, in reading order.
struct ComicSpreadLayout: Equatable, Sendable {
    let pageCount: Int
    let layout: ComicPageLayout
    let direction: ComicReadingDirection
    let coverOnItsOwn: Bool

    private var pairs: Bool { layout == .dualPage }
    private var leadingSinglePages: Int { pairs && coverOnItsOwn ? 1 : 0 }

    /// Page indexes shown with `pageIndex`, in reading order.
    func pages(containing pageIndex: Int) -> [Int] {
        guard (0..<pageCount).contains(pageIndex) else { return [] }
        guard pairs, pageIndex >= leadingSinglePages else { return [pageIndex] }
        let first = pageIndex - (pageIndex - leadingSinglePages) % 2
        return [first, first + 1].filter { $0 < pageCount }
    }

    /// Page indexes from left to right on screen.
    func pagesOnScreen(containing pageIndex: Int) -> [Int] {
        let pages = pages(containing: pageIndex)
        return direction == .rightToLeft ? pages.reversed() : pages
    }

    func nextPage(after pageIndex: Int) -> Int? {
        guard let last = pages(containing: pageIndex).last, last + 1 < pageCount else { return nil }
        return last + 1
    }

    func previousPage(before pageIndex: Int) -> Int? {
        guard let first = pages(containing: pageIndex).first, first > 0 else { return nil }
        return pages(containing: first - 1).first
    }
}
