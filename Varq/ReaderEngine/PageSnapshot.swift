import WebKit

#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Captures the page on screen so a page turn can bend it like paper.
@MainActor
enum PageSnapshot {
    /// `isNew` waits for a page that was only just turned to.
    static func capture(_ view: PlatformView, isNew: Bool = false) async -> PlatformImage? {
        guard view.bounds.width > 0, view.bounds.height > 0 else { return nil }
        if let webView = webView(in: view) {
            // WebKit draws in another process, so the system's own view caching returns blank pages.
            // It may also answer with the page before, until the new one has been drawn.
            if isNew { await webView.waitUntilDrawn() }
            return try? await webView.takeSnapshot(configuration: nil)
        }
        #if os(macOS)
        guard let representation = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return nil }
        view.cacheDisplay(in: view.bounds, to: representation)
        let image = NSImage(size: view.bounds.size)
        image.addRepresentation(representation)
        return image
        #else
        return UIGraphicsImageRenderer(bounds: view.bounds).image { _ in view.drawHierarchy(in: view.bounds, afterScreenUpdates: isNew) }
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

extension WKWebView {
    /// Waits until the last change to the page has been through a frame. Hidden windows have no frames, so this never
    /// takes longer than a tenth of a second.
    func waitUntilDrawn() async {
        let script = """
            await Promise.race([
                new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done))),
                new Promise(done => setTimeout(done, 100))
            ]);
            """
        _ = try? await callAsyncJavaScript(script, contentWorld: .defaultClient)
    }
}
