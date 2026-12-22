import WebKit

#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Captures the page on screen so a page turn can wipe it away over the next one.
@MainActor
enum PageSnapshot {
    static func capture(_ view: PlatformView) async -> PlatformImage? {
        guard view.bounds.width > 0, view.bounds.height > 0 else { return nil }
        if let webView = webView(in: view) {
            // WebKit draws in another process, so the system's own view caching returns blank pages.
            return try? await webView.takeSnapshot(configuration: nil)
        }
        #if os(macOS)
        guard let representation = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return nil }
        view.cacheDisplay(in: view.bounds, to: representation)
        let image = NSImage(size: view.bounds.size)
        image.addRepresentation(representation)
        return image
        #else
        return UIGraphicsImageRenderer(bounds: view.bounds).image { _ in view.drawHierarchy(in: view.bounds, afterScreenUpdates: false) }
        #endif
    }

    private static func webView(in view: PlatformView) -> WKWebView? {
        if let webView = view as? WKWebView { return webView }
        for subview in view.subviews {
            if let match = webView(in: subview) { return match }
        }
        return nil
    }
}
