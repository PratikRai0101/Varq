import Foundation

/// One line of an EPUB's own table of contents.
nonisolated struct EpubContentsItem: Equatable, Sendable {
    let title: String
    let href: String
    let depth: Int
}

/// Reads NCX and EPUB 3 navigation documents, keeping the nesting the author gave them.
nonisolated enum EpubNavigationParser {
    static func items(in data: Data, isNCX: Bool) -> [EpubContentsItem] {
        let delegate = isNCX ? NavigationDelegate(vocabulary: .ncx) : NavigationDelegate(vocabulary: .navigation)
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        // A malformed tail still leaves the entries read before it.
        parser.parse()
        return delegate.items
    }

    private enum Vocabulary { case ncx, navigation }

    private final class NavigationDelegate: NSObject, XMLParserDelegate {
        private(set) var items: [EpubContentsItem] = []
        private let vocabulary: Vocabulary
        private var depth = -1
        private var title = ""
        private var href: String?
        private var isReadingTitle = false
        private var isInsideContents: Bool
        private var hasFinishedContents = false

        init(vocabulary: Vocabulary) {
            self.vocabulary = vocabulary
            isInsideContents = vocabulary == .ncx
        }

        func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) {
            guard !hasFinishedContents else { return }
            switch (vocabulary, localName(elementName)) {
            case (.ncx, "navPoint"):
                depth += 1
                title = ""
            case (.ncx, "text"):
                isReadingTitle = depth >= 0
            case (.ncx, "content"):
                add(href: attributes["src"])
            case (.navigation, "nav"):
                let type = attributes["epub:type"] ?? attributes["type"]
                isInsideContents = type == nil || type?.contains("toc") == true
            case (.navigation, "ol") where isInsideContents:
                depth += 1
            case (.navigation, "a") where isInsideContents:
                title = ""
                href = attributes["href"]
                isReadingTitle = true
            default:
                break
            }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            if isReadingTitle { title += string }
        }

        func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName: String?) {
            switch (vocabulary, localName(elementName)) {
            case (.ncx, "navPoint"):
                depth -= 1
            case (.ncx, "text"):
                isReadingTitle = false
            case (.navigation, "ol") where isInsideContents:
                depth -= 1
            case (.navigation, "a") where isReadingTitle:
                isReadingTitle = false
                add(href: href)
            case (.navigation, "nav") where isInsideContents:
                isInsideContents = false
                // Landmarks and page lists follow the contents in the same file.
                hasFinishedContents = !items.isEmpty
            default:
                break
            }
        }

        private func add(href: String?) {
            let title = title.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            guard let href, !title.isEmpty else { return }
            items.append(EpubContentsItem(title: title, href: href, depth: max(depth, 0)))
        }

        private func localName(_ name: String) -> String {
            name.split(separator: ":").last.map(String.init) ?? name
        }
    }
}
