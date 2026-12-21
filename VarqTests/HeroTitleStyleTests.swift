import CoreFoundation
import Testing
@testable import Varq

@MainActor
struct HeroTitleStyleTests {
    @Test func longerTitlesStepDown() {
        #expect(HeroTitleStyle.fitting("The Salt Road", in: 600).size == 92)
        #expect(HeroTitleStyle.fitting("The Weight of Water and Salt", in: 600).size == 76)
        let long = HeroTitleStyle.fitting("The Strange and Surprising Adventures of a Cartographer Who Went to Sea", in: 600)
        #expect(long.size == 44)
    }

    @Test func neverBreaksAWordToStayBig() {
        #expect(HeroTitleStyle.fitting("Incomprehensibilities", in: 400).size < 76)
    }
}
