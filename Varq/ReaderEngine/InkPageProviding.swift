import CoreGraphics

@MainActor
protocol InkPageProviding: PagePlaceProviding {
    /// Where the pages from `placesOnScreen` are in the renderer's view from the top left, right now.
    var inkFrames: [CGRect] { get }
}

/// Draws the page that was just turned to, when the renderer's view can't show it at once.
@MainActor
protocol PagePicturing: AnyObject {
    func drawnPage() -> PlatformImage?
}
