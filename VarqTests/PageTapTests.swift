import CoreGraphics
import Testing
@testable import Varq

@MainActor
struct PageTapTests {
    @Test func theSidesTurnThePageAndTheMiddleCallsTheBar() {
        #expect(PageTap(x: 20, width: 800) == .turn(.backward))
        #expect(PageTap(x: 780, width: 800) == .turn(.forward))
        #expect(PageTap(x: 400, width: 800) == .toggleBar)
    }

    @Test func theSidesStopGrowingOnAWidePage() {
        #expect(PageTap(x: 149, width: 1_400) == .turn(.backward))
        #expect(PageTap(x: 160, width: 1_400) == .toggleBar)
        #expect(PageTap(x: 1_240, width: 1_400) == .toggleBar)
    }
}
