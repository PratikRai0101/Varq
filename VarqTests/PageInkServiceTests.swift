import CoreGraphics
import Foundation
import PencilKit
import Testing
@testable import Varq

@MainActor
struct PageInkServiceTests {
    private let service = PageInkService()

    @Test func theCanvasFollowsThePage() throws {
        let placement = try #require(PageInkService.Placement(frames: [CGRect(x: 100, y: 50, width: 384, height: 500)]))
        #expect(placement.scale == 0.5)
        // The page's corner is `margin` in, and sits 100 points from the view's edge.
        #expect((PageInkService.margin - placement.origin.x) * placement.scale == 100)
        #expect((PageInkService.margin - placement.origin.y) * placement.scale == 50)
        #expect(PageInkService.Placement(frames: []) == nil)
        #expect(PageInkService.Placement(frames: [.zero]) == nil)
    }

    @Test func strokesGoToTheirOwnPageAndComeBackInPlace() throws {
        let frames = [CGRect(x: 40, y: 0, width: 400, height: 700), CGRect(x: 500, y: 0, width: 400, height: 700)]
        let left = PKDrawing(strokes: [line(from: CGPoint(x: 100, y: 200), to: CGPoint(x: 300, y: 200))])
        let right = PKDrawing(strokes: [line(from: CGPoint(x: 400, y: 500), to: CGPoint(x: 700, y: 520))])
        let canvas = service.canvas(of: [left, right], in: frames)
        #expect(canvas.strokes.count == 2)

        let pages = service.pages(of: canvas, in: frames)
        #expect(pages.map(\.strokes.count) == [1, 1])
        for (page, original) in zip(pages, [left, right]) {
            #expect(abs(page.bounds.midX - original.bounds.midX) < 1)
            #expect(abs(page.bounds.midY - original.bounds.midY) < 1)
        }
    }

    @Test func writingKeepsItsPlaceWhenThePageGetsBigger() {
        let page = PKDrawing(strokes: [line(from: CGPoint(x: 100, y: 200), to: CGPoint(x: 300, y: 200))])
        let small = [CGRect(x: 0, y: 0, width: 300, height: 400)], large = [CGRect(x: -50, y: 20, width: 900, height: 1200)]
        let moved = service.pages(of: service.canvas(of: service.pages(of: service.canvas(of: [page], in: small), in: small), in: large), in: large)
        #expect(abs(moved[0].bounds.midX - page.bounds.midX) < 1)
    }
}

func line(from start: CGPoint, to end: CGPoint) -> PKStroke {
    let points = (0...10).map { step -> PKStrokePoint in
        let share = CGFloat(step) / 10
        return PKStrokePoint(
            location: CGPoint(x: start.x + (end.x - start.x) * share, y: start.y + (end.y - start.y) * share),
            timeOffset: Double(step) / 60, size: CGSize(width: 4, height: 4), opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2
        )
    }
    return PKStroke(ink: PKInk(.pen, color: .black), path: PKStrokePath(controlPoints: points, creationDate: .now))
}
