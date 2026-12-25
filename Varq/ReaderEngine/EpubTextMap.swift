import Foundation

/// How much text each EPUB chapter holds.
///
/// EPUBs have no fixed pages, so page numbers come from the amount of text instead of the current
/// layout. They stay the same when the type size, margins or window change.
nonisolated struct EpubTextMap: Equatable, Sendable {
    struct Chapter: Equatable, Sendable {
        /// UTF-16 length of the body text, the same unit WebKit reports selections in.
        var length: Int
        /// Text offset of every element with an id, for contents entries that point inside a chapter.
        var anchors: [String: Int] = [:]
    }

    static let charactersPerPage = 1_500
    /// Covers and full-page images still take up a page.
    private static let minimumChapterLength = 300

    let chapters: [Chapter]
    private let starts: [Int]
    private let total: Int

    init(chapters: [Chapter]) {
        self.chapters = chapters
        var offset = 0
        starts = chapters.map { chapter in
            defer { offset += max(chapter.length, Self.minimumChapterLength) }
            return offset
        }
        total = offset
    }

    var pageCount: Int { max(Int((Double(total) / Double(Self.charactersPerPage)).rounded(.up)), 1) }

    /// Progress through the whole book, weighted by text instead of by the number of files.
    func fraction(spineIndex: Int, progression: Double) -> Double {
        guard total > 0 else { return 0 }
        return min(max(offset(spineIndex: spineIndex, progression: progression) / Double(total), 0), 1)
    }

    func page(spineIndex: Int, progression: Double) -> Int {
        let page = Int(offset(spineIndex: spineIndex, progression: progression) / Double(Self.charactersPerPage)) + 1
        return min(max(page, 1), pageCount)
    }

    func page(spineIndex: Int, characterOffset: Int) -> Int {
        page(spineIndex: spineIndex, progression: progression(spineIndex: spineIndex, characterOffset: characterOffset))
    }

    func progression(spineIndex: Int, characterOffset: Int) -> Double {
        guard chapters.indices.contains(spineIndex), chapters[spineIndex].length > 0 else { return 0 }
        return min(max(Double(characterOffset) / Double(chapters[spineIndex].length), 0), 1)
    }

    private func offset(spineIndex: Int, progression: Double) -> Double {
        guard chapters.indices.contains(spineIndex) else { return 0 }
        let length = max(chapters[spineIndex].length, Self.minimumChapterLength)
        return Double(starts[spineIndex]) + min(max(progression, 0), 1) * Double(length)
    }
}

extension EpubTextMap {
    /// Measures one chapter without building a document, so long books open quickly.
    nonisolated static func scan(_ markup: Data) -> Chapter {
        let bytes = [UInt8](markup)
        var chapter = Chapter(length: 0)
        var index = bodyStart(in: bytes)
        while index < bytes.count {
            switch bytes[index] {
            case UInt8(ascii: "<"):
                index = skipTag(in: bytes, at: index, chapter: &chapter)
            case UInt8(ascii: "&"):
                // An entity such as &amp; is one character.
                chapter.length += 1
                let limit = min(index + 12, bytes.count)
                if let end = bytes[index..<limit].firstIndex(of: UInt8(ascii: ";")) { index = end }
                index += 1
            case let byte:
                // Skip UTF-8 continuation bytes; four-byte characters are two UTF-16 units.
                if byte & 0xC0 != 0x80 { chapter.length += byte >= 0xF0 ? 2 : 1 }
                index += 1
            }
        }
        return chapter
    }

    nonisolated private static func bodyStart(in bytes: [UInt8]) -> Int {
        find("<body", in: bytes, from: 0) ?? 0
    }

    nonisolated private static func skipTag(in bytes: [UInt8], at start: Int, chapter: inout Chapter) -> Int {
        if matches("<!--", in: bytes, at: start) {
            return find("-->", in: bytes, from: start).map { $0 + 3 } ?? bytes.count
        }
        var index = start + 1
        var quote: UInt8?
        while index < bytes.count {
            let byte = bytes[index]
            if let open = quote {
                if byte == open { quote = nil }
            } else if byte == UInt8(ascii: "\"") || byte == UInt8(ascii: "'") {
                quote = byte
                if let id = identifier(in: bytes, quoteAt: index) { chapter.anchors[id] = chapter.length }
            } else if byte == UInt8(ascii: ">") {
                break
            }
            index += 1
        }
        index = min(index + 1, bytes.count)
        for name in ["script", "style"] where matches("<\(name)", in: bytes, at: start) && bytes[max(index - 2, 0)] != UInt8(ascii: "/") {
            return find("</\(name)", in: bytes, from: index) ?? bytes.count
        }
        return index
    }

    /// The value of an `id` attribute whose opening quote is at `quoteAt`.
    nonisolated private static func identifier(in bytes: [UInt8], quoteAt: Int) -> String? {
        guard quoteAt >= 4, matches("id=", in: bytes, at: quoteAt - 3),
              [UInt8(ascii: " "), UInt8(ascii: "\n"), UInt8(ascii: "\t"), UInt8(ascii: "\r")].contains(bytes[quoteAt - 4]),
              let end = bytes[(quoteAt + 1)...].firstIndex(of: bytes[quoteAt]) else { return nil }
        return String(bytes: bytes[(quoteAt + 1)..<end], encoding: .utf8)
    }

    nonisolated private static func find(_ text: String, in bytes: [UInt8], from start: Int) -> Int? {
        guard let first = text.utf8.first else { return nil }
        var index = start
        while index < bytes.count {
            if lowercased(bytes[index]) == first, matches(text, in: bytes, at: index) { return index }
            index += 1
        }
        return nil
    }

    nonisolated private static func matches(_ text: String, in bytes: [UInt8], at start: Int) -> Bool {
        var index = start
        for byte in text.utf8 {
            guard index < bytes.count, lowercased(bytes[index]) == byte else { return false }
            index += 1
        }
        return true
    }

    nonisolated private static func lowercased(_ byte: UInt8) -> UInt8 {
        (65...90).contains(byte) ? byte + 32 : byte
    }
}
