import Foundation
import Testing
@testable import Varq

@MainActor
struct ImportRowTests {
    private func item(_ name: String, _ state: ImportItem.State) -> ImportItem { ImportItem(fileName: name, state: state) }

    @Test func addedFilesFoldTogetherAndProblemsStandAlone() {
        let rows = ImportRow.Model.rows(for: [
            item("a.epub", .added), item("b.epub", .added), item("c.epub", .added),
            item("d.mobi", .skipped("no")), item("e.pdf", .added), item("f.cbz", .copying), item("g.cbz", .copying),
        ])
        #expect(rows.map(\.items.count) == [3, 1, 1, 1, 1])
        #expect(rows.map(\.title) == ["a.epub and 2 more", "d.mobi", "e.pdf", "f.cbz", "g.cbz"])
    }
}
