import Foundation
import Testing
@testable import Varq

struct EpubTextMapTests {
    @Test func countsOnlyReadableBodyText() {
        let markup = """
        <html><head><title>Not counted</title></head><body class="a > b"><script>var x = "no";</script>\
        <p id="one">Caf\u{00E9} &amp; tea</p><!-- hidden --><p><a href="#x" id='two'/>\u{1F319}</p><style>p{}</style></body></html>
        """
        let chapter = EpubTextMap.scan(Data(markup.utf8))
        // "Café & tea" is ten units and the moon is two, as in JavaScript.
        #expect(chapter.length == 12)
        #expect(chapter.anchors == ["one": 0, "two": 10])
    }

    @Test func numbersPagesByTextAndWeighsChaptersByLength() {
        let map = EpubTextMap(chapters: [.init(length: 0), .init(length: 14_700), .init(length: 1_500)])
        #expect(map.pageCount == 11)
        #expect(map.page(spineIndex: 0, progression: 0) == 1)
        #expect(map.page(spineIndex: 1, characterOffset: 7_350) == 6)
        #expect(map.page(spineIndex: 2, progression: 1) == 11)
        #expect(map.fraction(spineIndex: 2, progression: 1) == 1)
        #expect(map.fraction(spineIndex: 1, progression: 0.5) < 0.5)
        #expect(map.fraction(spineIndex: 9, progression: 0) == 0)
    }

    @Test func anEmptyBookStillHasOnePage() {
        #expect(EpubTextMap(chapters: []).pageCount == 1)
    }
}
