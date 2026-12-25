import CoreGraphics

/// The part of a book one drawing belongs to: a fixed page, or the text in one column of an EPUB chapter.
struct InkPlace: Equatable, Sendable {
    let spineIndex: Int
    var start = 0
    /// Where the next page's text starts.
    var end = Int.max

    func contains(spineIndex: Int, textOffset: Int) -> Bool {
        spineIndex == self.spineIndex && textOffset >= start && textOffset < end
    }
}

@MainActor
protocol InkPageProviding: AnyObject {
    /// The pages on screen, in the order of `inkFrames`.
    func inkPlaces() async -> [InkPlace]
    /// Where those pages are in the renderer's view from the top left, right now.
    var inkFrames: [CGRect] { get }
}
