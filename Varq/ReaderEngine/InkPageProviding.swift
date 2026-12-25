import CoreGraphics

@MainActor
protocol InkPageProviding: PagePlaceProviding {
    /// Where the pages from `placesOnScreen` are in the renderer's view from the top left, right now.
    var inkFrames: [CGRect] { get }
}
