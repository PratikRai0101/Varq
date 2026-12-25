import CoreGraphics
import Testing
@testable import Varq

@MainActor
struct PageSheetFrameTests {
    private let size = CGSize(width: 1000, height: 800)

    private func sheet(_ paper: [CGRect], half: Bool = false, boundRight: Bool = false, canvas: CGRect? = nil) -> CGRect {
        PageSheetFrame(paper: paper, isTurningHalf: half, isBoundRight: boundRight, size: size, canvas: canvas ?? CGRect(origin: .zero, size: size)).rect
    }

    @Test func aBookWithoutPaperOfItsOwnTurnsTheWholeScreen() {
        #expect(sheet([]) == CGRect(x: 0, y: 0, width: 1000, height: 800))
    }

    @Test func aPaperPageIsFoundWhereTheBookIsOnScreen() {
        let canvas = CGRect(x: 0, y: 60, width: 1000, height: 740)
        #expect(sheet([CGRect(x: 200, y: 20, width: 500, height: 700)], canvas: canvas) == CGRect(x: 200, y: 80, width: 500, height: 700))
    }

    @Test func aZoomedPageTurnsOnlyAsFarAsItShows() {
        let canvas = CGRect(x: 0, y: 60, width: 1000, height: 740)
        #expect(sheet([CGRect(x: -300, y: -200, width: 2000, height: 3000)], canvas: canvas) == canvas)
    }

    @Test func aSpreadTurnsTheHalfThatIsReadLast() {
        #expect(sheet([], half: true) == CGRect(x: 500, y: 0, width: 500, height: 800))
        #expect(sheet([], half: true, boundRight: true) == CGRect(x: 0, y: 0, width: 500, height: 800))
    }

    @Test func twoPagesAreBoundInTheMiddleOfTheirGap() {
        let left = CGRect(x: 100, y: 50, width: 300, height: 600), right = CGRect(x: 404, y: 50, width: 400, height: 600)
        // Comics that read from right to left list the right page first.
        #expect(sheet([right, left], half: true) == CGRect(x: 402, y: 50, width: 402, height: 600))
        #expect(sheet([right, left], half: true, boundRight: true) == CGRect(x: 100, y: 50, width: 302, height: 600))
    }
}
