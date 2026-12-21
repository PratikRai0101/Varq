import Foundation
import Testing
@testable import Varq

struct EpubNavigationParserTests {
    @Test func readsNestedNCXEntries() {
        let ncx = """
        <ncx xmlns="http://www.daisy.org/z3986/2005/ncx/"><docTitle><text>Book</text></docTitle><navMap>
        <navPoint id="a"><navLabel><text>Part one</text></navLabel><content src="a.xhtml"/>
          <navPoint id="b"><navLabel><text>A small
             room</text></navLabel><content src="a.xhtml#room"/></navPoint>
        </navPoint>
        <navPoint id="c"><navLabel><text>Part two</text></navLabel><content src="b.xhtml"/></navPoint>
        </navMap></ncx>
        """
        #expect(EpubNavigationParser.items(in: Data(ncx.utf8), isNCX: true) == [
            EpubContentsItem(title: "Part one", href: "a.xhtml", depth: 0),
            EpubContentsItem(title: "A small room", href: "a.xhtml#room", depth: 1),
            EpubContentsItem(title: "Part two", href: "b.xhtml", depth: 0),
        ])
    }

    @Test func readsTheContentsNavigationAndIgnoresLandmarks() {
        let nav = """
        <html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops"><body>
        <nav epub:type="toc"><h1>Contents</h1><ol><li><a href="a.xhtml"><span>One</span></a><ol><li><a href="a.xhtml#x">Inside</a></li></ol></li></ol></nav>
        <nav epub:type="landmarks"><ol><li><a href="cover.xhtml">Cover</a></li></ol></nav></body></html>
        """
        #expect(EpubNavigationParser.items(in: Data(nav.utf8), isNCX: false) == [
            EpubContentsItem(title: "One", href: "a.xhtml", depth: 0),
            EpubContentsItem(title: "Inside", href: "a.xhtml#x", depth: 1),
        ])
    }
}
