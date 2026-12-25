import CoreGraphics

/// What stands around the text of an EPUB page.
struct PageFurniture: Equatable {
    var title = ""
    var chapter: String?
    var isMarked = false
    var pageLabel: String?
    var progress = 0.0
    var progressLabel = ""
}

/// A page as it looked at one moment, so it can be turned like a sheet of paper.
struct PageFace {
    let image: PlatformImage
    /// Where the paper is in the image. Empty when the whole screen is the page.
    var paper: [CGRect] = []
    var isSpread = false
    var furniture = PageFurniture()
}
