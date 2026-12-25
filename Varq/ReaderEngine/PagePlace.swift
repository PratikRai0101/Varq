/// One page as something can be kept on it: a fixed page, or the text in one column of an EPUB chapter.
struct PagePlace: Equatable, Sendable {
    let spineIndex: Int
    var start = 0
    /// Where the next page's text starts.
    var end = Int.max

    func contains(spineIndex: Int, textOffset: Int) -> Bool {
        spineIndex == self.spineIndex && textOffset >= start && textOffset < end
    }
}

@MainActor
protocol PagePlaceProviding: AnyObject {
    func placesOnScreen() async -> [PagePlace]
    /// Opens the page that holds this text now. Fixed pages have no text offset.
    func go(toSpineIndex spineIndex: Int, textOffset: Int) async throws
    func pageNumber(spineIndex: Int, textOffset: Int) -> Int?
}

extension PagePlaceProviding where Self: BookRenderer {
    func go(toSpineIndex spineIndex: Int, textOffset: Int) async throws {
        try await go(to: BookLocator(format: supportedFormat, spineIndex: spineIndex, progression: 0))
    }

    func pageNumber(spineIndex: Int, textOffset: Int) -> Int? { spineIndex + 1 }
}
