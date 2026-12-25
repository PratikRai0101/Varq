import CoreGraphics
import Testing
@testable import Varq

struct ComicCanvasLayoutTests {
    private let page = CGSize(width: 600, height: 900)
    private let viewport = CGSize(width: 1000, height: 600)

    @Test func fittingTheHeightCentersThePage() {
        let layout = ComicCanvasLayout(pages: [page], fit: .fitHeight, viewport: viewport)
        #expect(layout.canvas == viewport)
        #expect(layout.frames == [CGRect(x: 300, y: 0, width: 400, height: 600)])
    }

    @Test func fittingTheWidthLetsTheCanvasGrowDown() {
        let layout = ComicCanvasLayout(pages: [page], fit: .fitWidth, viewport: viewport)
        #expect(layout.canvas == CGSize(width: 1000, height: 1500))
    }

    @Test func aSpreadSharesTheWidthAroundItsGap() {
        let layout = ComicCanvasLayout(pages: [page, page], fit: .fitWidth, viewport: viewport, gap: 10)
        #expect(layout.frames.map(\.width) == [495, 495])
        #expect(layout.frames[1].minX == 505)
    }

    @Test func actualSizeKeepsThePagesOwnSize() {
        let layout = ComicCanvasLayout(pages: [page], fit: .actualSize, viewport: CGSize(width: 300, height: 300))
        #expect(layout.canvas == page)
        #expect(layout.frames == [CGRect(origin: .zero, size: page)])
    }

    @Test func aDamagedPageTakesNoSpace() {
        #expect(ComicCanvasLayout(pages: [.zero], fit: .fitHeight, viewport: viewport).frames[0].size == .zero)
        #expect(ComicCanvasLayout(pages: [], fit: .fitWidth, viewport: viewport).canvas == viewport)
    }
}
