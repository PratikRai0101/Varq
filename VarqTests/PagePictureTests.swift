import AppKit
import Testing
@testable import Varq

/// On the Mac, a turning PDF or comic page has to be cut out exactly where its paper is, the right way up.
@MainActor
struct PagePictureTests {
    private let size = CGSize(width: 800, height: 600)

    /// A page whose top quarter is red.
    private func paint(_ context: CGContext, _ page: CGRect) {
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(page)
        context.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: page.height * 0.75, width: page.width, height: page.height * 0.25))
    }

    /// The picture is flat, so the kind of color at a point says which part of the page is there.
    private func color(in image: NSImage, at point: CGPoint) throws -> String {
        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height), bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        image.draw(in: CGRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()
        let color = try #require(bitmap.colorAt(x: Int(point.x), y: Int(point.y)))
        if color.alphaComponent < 0.1 { return "clear" }
        if color.redComponent > 0.8, color.greenComponent < 0.4 { return "red" }
        return color.redComponent > 0.95 && color.blueComponent > 0.95 ? "white" : "other"
    }

    private func expectPage(in image: NSImage, at paper: CGRect) throws {
        #expect(try color(in: image, at: CGPoint(x: paper.minX + 4, y: paper.minY + 4)) == "red")
        #expect(try color(in: image, at: CGPoint(x: paper.maxX - 4, y: paper.minY + paper.height * 0.2)) == "red")
        #expect(try color(in: image, at: CGPoint(x: paper.minX + 4, y: paper.minY + paper.height * 0.3)) == "white")
        #expect(try color(in: image, at: CGPoint(x: paper.maxX - 4, y: paper.maxY - 4)) == "white")
        #expect(try color(in: image, at: CGPoint(x: paper.minX - 6, y: paper.midY)) != "white")
        #expect(try color(in: image, at: CGPoint(x: paper.maxX + 6, y: paper.midY)) != "white")
    }

    private func window(showing view: NSView) -> NSWindow {
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view
        view.layoutSubtreeIfNeeded()
        return window
    }

    @Test func aPDFPageIsPicturedWhereItLies() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: url) }
        var page = CGRect(x: 0, y: 0, width: 612, height: 792)
        let context = try #require(CGContext(url as CFURL, mediaBox: &page, nil))
        context.beginPDFPage(nil)
        paint(context, page)
        context.endPDFPage()
        context.closePDF()

        let renderer = PDFBookRenderer()
        let window = window(showing: renderer.view)
        defer { window.close() }
        try await renderer.open(bookURL: url, at: nil)
        try await renderer.updateReadingAppearance(ReadingAppearance(pdfPageFit: .fitPage))
        window.contentView?.layoutSubtreeIfNeeded()
        let paper = try #require(renderer.inkFrames.first)
        #expect(CGRect(origin: .zero, size: size).contains(paper))
        #expect(abs(paper.width / paper.height - 612.0 / 792) < 0.02)
        try expectPage(in: try #require(renderer.drawnPage()), at: paper)
        try expectPage(in: try #require(await PageSnapshot.capture(renderer.view)), at: paper)
    }

    @Test func aComicPageIsPicturedWhereItLies() async throws {
        let bitmap = try #require(CGContext(
            data: nil, width: 300, height: 450, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        paint(bitmap, CGRect(x: 0, y: 0, width: 300, height: 450))
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).png")
        defer { try? FileManager.default.removeItem(at: url) }
        let image = try #require(bitmap.makeImage())
        try #require(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])).write(to: url)

        let view = CBZImageView(frame: CGRect(origin: .zero, size: size))
        let window = window(showing: view)
        defer { window.close() }
        view.setPageFit(.fitHeight)
        try view.displayImages(at: [url])
        view.layoutSubtreeIfNeeded()
        let paper = try #require(view.pageFrames.first)
        #expect(abs(paper.midX - size.width / 2) < 1 && paper.height > 500)
        try expectPage(in: try #require(await PageSnapshot.capture(view)), at: paper)
    }
}
