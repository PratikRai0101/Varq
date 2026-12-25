import Foundation

/// The column geometry WebKit was asked to lay a chapter out with.
struct EpubPaginationLayout: Decodable, Equatable {
    let columnStride: Double
    let columnsPerPage: Int
    /// The space left of the first column, for lining the running head up with the text.
    var margin = 0.0
    var columnWidth = 0.0
}

/// Page arithmetic for one laid-out EPUB chapter, kept separate from WebKit so it can be tested.
struct EpubPagination: Equatable {
    static let preferredSpreadGap = 88.0
    /// The longest and shortest comfortable line, in multiples of the font size.
    static let maximumMeasure = 34.0
    static let minimumSpreadMeasure = 15.0
    /// Text rectangles can end a fraction of a point into the next column.
    private static let measurementTolerance = 1.0

    var layout = EpubPaginationLayout(columnStride: 1, columnsPerPage: 1)
    private(set) var pageCount = 1
    private(set) var pageIndex = 0

    var pageStride: Double { layout.columnStride * Double(max(layout.columnsPerPage, 1)) }
    var pageOffset: Double { Double(pageIndex) * pageStride }
    var progression: Double {
        pageCount > 1 ? Double(pageIndex) / Double(pageCount - 1) : 0
    }

    mutating func setContentWidth(_ contentWidth: Double) {
        let pages = ((contentWidth - Self.measurementTolerance) / max(pageStride, 1)).rounded(.up)
        pageCount = max(Int(pages), 1)
        pageIndex = min(pageIndex, pageCount - 1)
    }

    mutating func moveToPage(_ index: Int) {
        pageIndex = min(max(index, 0), pageCount - 1)
    }

    func pageIndex(forProgression progression: Double) -> Int {
        Int((min(max(progression, 0), 1) * Double(pageCount - 1)).rounded())
    }

    func pageIndex(containing horizontalPosition: Double) -> Int {
        min(max(Int(horizontalPosition / max(pageStride, 1)), 0), pageCount - 1)
    }
}
