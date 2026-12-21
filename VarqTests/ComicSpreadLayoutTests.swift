import Testing
@testable import Varq

@MainActor
struct ComicSpreadLayoutTests {
    @Test func keepsTheCoverOnItsOwnThenPairsPages() {
        let layout = ComicSpreadLayout(pageCount: 6, layout: .dualPage, direction: .leftToRight, coverOnItsOwn: true)
        #expect(layout.pages(containing: 0) == [0])
        #expect(layout.pages(containing: 1) == [1, 2])
        #expect(layout.pages(containing: 2) == [1, 2])
        #expect(layout.pages(containing: 5) == [5])
        #expect(layout.nextPage(after: 0) == 1)
        #expect(layout.nextPage(after: 1) == 3)
        #expect(layout.nextPage(after: 5) == nil)
        #expect(layout.previousPage(before: 5) == 3)
        #expect(layout.previousPage(before: 2) == 0)
        #expect(layout.previousPage(before: 0) == nil)
    }

    @Test func pairsFromTheFirstPage() {
        let layout = ComicSpreadLayout(pageCount: 4, layout: .dualPage, direction: .leftToRight, coverOnItsOwn: false)
        #expect(layout.pages(containing: 1) == [0, 1])
        #expect(layout.nextPage(after: 1) == 2)
    }

    @Test func putsTheFirstPageOnTheRightForManga() {
        let layout = ComicSpreadLayout(pageCount: 4, layout: .dualPage, direction: .rightToLeft, coverOnItsOwn: false)
        #expect(layout.pages(containing: 0) == [0, 1])
        #expect(layout.pagesOnScreen(containing: 0) == [1, 0])
    }

    @Test func singlePagesIgnoreTheCoverSetting() {
        let layout = ComicSpreadLayout(pageCount: 3, layout: .singlePage, direction: .leftToRight, coverOnItsOwn: true)
        #expect(layout.pages(containing: 1) == [1])
        #expect(layout.nextPage(after: 1) == 2)
        #expect(layout.pages(containing: 9) == [])
    }
}
