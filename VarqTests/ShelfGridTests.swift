import Foundation
import Testing
@testable import Varq

struct ShelfGridTests {
    private let ids = (0..<8).map { _ in UUID() }

    @Test func movesAcrossAndBetweenRows() {
        // 0 1 2 / 3 4
        let grid = ShelfGrid(groups: [Array(ids[0..<5])], columns: 3)
        #expect(grid.book(.right, from: nil) == ids[0])
        #expect(grid.book(.right, from: ids[2]) == ids[3])
        #expect(grid.book(.left, from: ids[3]) == ids[2])
        #expect(grid.book(.down, from: ids[2]) == ids[4])
        #expect(grid.book(.up, from: ids[4]) == ids[1])
    }

    @Test func staysPutAtTheEdges() {
        let grid = ShelfGrid(groups: [Array(ids[0..<5])], columns: 3)
        #expect(grid.book(.left, from: ids[0]) == ids[0])
        #expect(grid.book(.up, from: ids[1]) == ids[1])
        #expect(grid.book(.down, from: ids[4]) == ids[4])
        #expect(grid.book(.right, from: ids[4]) == ids[4])
        #expect(ShelfGrid(groups: [], columns: 0).book(.down, from: nil) == nil)
    }

    @Test func everyGroupStartsANewRow() {
        // 0 1 / 2 3 4
        let grid = ShelfGrid(groups: [Array(ids[0..<2]), Array(ids[2..<5])], columns: 4)
        #expect(grid.book(.down, from: ids[1]) == ids[3])
        #expect(grid.book(.right, from: ids[1]) == ids[2])
    }
}
