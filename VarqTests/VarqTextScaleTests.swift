import SwiftUI
import Testing
@testable import Varq

@MainActor
struct VarqTextScaleTests {
    @Test func leavesTheMacAsDrawn() {
        let scale = VarqTextScale(.accessibility5, isTouch: false)
        #expect(scale(14) == 14)
        #expect(scale.gently(36) == 36)
        #expect(scale.column(290) == 290)
        #expect(!scale.isLarge)
    }

    @Test func leavesTheStandardSizeAsDrawn() {
        let scale = VarqTextScale(.large, isTouch: true)
        #expect(scale(14) == 14)
        #expect(scale.gently(36) == 36)
        #expect(!scale.isLarge)
    }

    @Test func growsWithEverySizeUpToDouble() {
        let factors = DynamicTypeSize.allCases.map { VarqTextScale($0, isTouch: true).factor }
        #expect(factors == factors.sorted())
        #expect(Set(factors.suffix(9)).count == 9)
        #expect(factors.last == 2)
    }

    @Test func changesLayoutOnlyAtAccessibilitySizes() {
        #expect(!VarqTextScale(.xxxLarge, isTouch: true).isLarge)
        #expect(VarqTextScale(.accessibility1, isTouch: true).isLarge)
    }

    @Test func growsControlsLessThanTheirTextAndColumnsLast() {
        let first = VarqTextScale(.accessibility1, isTouch: true), last = VarqTextScale(.accessibility5, isTouch: true)
        #expect(last.gently(100) == 150)
        #expect(first.column(100) == 100)
        #expect(last.column(100) > 100)
    }
}
