import Foundation

/// The pages on screen, numbered from one.
struct ReaderPagePosition: Equatable, Sendable {
    let firstPage: Int
    let lastPage: Int
    let pageCount: Int

    init(firstPage: Int, lastPage: Int? = nil, pageCount: Int) {
        self.firstPage = firstPage
        self.lastPage = max(lastPage ?? firstPage, firstPage)
        self.pageCount = max(pageCount, self.lastPage)
    }

    var label: String {
        firstPage == lastPage ? "Page \(firstPage) of \(pageCount)" : "Pages \(firstPage)–\(lastPage) of \(pageCount)"
    }
}
