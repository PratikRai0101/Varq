import Testing
@testable import Varq

struct EpubPaginationTests {
    @Test func countsPartialSpreadsAsWholePages() {
        var pagination = EpubPagination()
        pagination.layout = EpubPaginationLayout(columnStride: 448, columnsPerPage: 2)
        // Three 400-point columns with 48-point gaps need two spreads.
        pagination.setContentWidth(3 * 400 + 2 * 48)
        #expect(pagination.pageCount == 2)
        pagination.moveToPage(1)
        #expect(pagination.pageOffset == 896)
        #expect(pagination.progression == 1)
    }

    @Test func ignoresSubpointOverflowAndClampsPages() {
        var pagination = EpubPagination()
        pagination.layout = EpubPaginationLayout(columnStride: 500, columnsPerPage: 1)
        pagination.setContentWidth(1_000.4)
        #expect(pagination.pageCount == 2)
        pagination.moveToPage(9)
        #expect(pagination.pageIndex == 1)
        pagination.setContentWidth(0)
        #expect(pagination.pageCount == 1)
        #expect(pagination.pageIndex == 0)
        #expect(pagination.progression == 0)
    }

    @Test func mapsProgressionAndPositionToPages() {
        var pagination = EpubPagination()
        pagination.layout = EpubPaginationLayout(columnStride: 500, columnsPerPage: 1)
        pagination.setContentWidth(2_400)
        #expect(pagination.pageCount == 5)
        #expect(pagination.pageIndex(forProgression: 0.5) == 2)
        #expect(pagination.pageIndex(containing: 1_499) == 2)
        #expect(pagination.pageIndex(containing: 9_000) == 4)
    }
}
