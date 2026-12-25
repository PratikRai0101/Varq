#if DEBUG
import CoreText
import SwiftData
import SwiftUI
import ZIPFoundation

/// Made-up books for looking at every screen without a real library. See `AppEnvironment.sampleLibrary`.
@MainActor
enum SampleLibrary {
    private struct Entry {
        let title: String
        let author: String
        let cover: UInt32?
        var progress: Double?
        var format = BookFormat.epub
        var isPrivate = false
        var isMissing = false
    }

    private static let entries: [Entry] = [
        Entry(title: "The Salt Road", author: "Nadia Farouk, translated by Leila Haddad", cover: 0x241F3D, progress: 0.62),
        Entry(title: "Notes on a Monsoon", author: "Ila Deshmukh", cover: 0x3C4A63, progress: 0.24, isPrivate: true),
        Entry(title: "The Compass and the Cartographer", author: "Tomás Ferreira", cover: 0xE4DCC8, progress: 0.41, format: .cbz),
        Entry(title: "Paper Lanterns", author: "Kenji Watanabe", cover: 0x241F3D, progress: 0.73),
        Entry(title: "The Weight of Water", author: "Amara Okonkwo", cover: 0x203C33, progress: 1),
        Entry(title: "Western Ghats Rainfall, 1901–2020", author: "S. Kulkarni and R. Iyer", cover: nil, progress: 0.12, format: .pdf),
        Entry(title: "Field Notes from a Cold Coast", author: "Ewan MacLeod", cover: 0x3C4A63, progress: 0.88),
        Entry(title: "A Grammar of Small Machines", author: "O. V. Lindqvist", cover: 0xE0A04C, progress: 0.33),
        Entry(title: "Jali", author: "Priya Raghunathan", cover: 0xB5502A),
        Entry(title: "Nightjar", author: "D. K. Bhatt", cover: 0x14121E, progress: 0.55, isPrivate: true),
        Entry(title: "Collected Weather", author: "Hana Suzuki", cover: 0x5E6E3A, progress: 0.09),
        Entry(title: "a scan 0042", author: Book.unknownAuthor, cover: nil, format: .pdf),
        Entry(title: "Atlas of Small Islands", author: "Clara Vos", cover: nil, progress: 0.3, isMissing: true),
        Entry(title: "The Ninth Gate of the Garden", author: "Reza Mirza", cover: 0x4A2040),
        Entry(title: "An Indigo Alphabet", author: "Meera Joshi", cover: 0xC87A6A, progress: 1),
    ]

    static func fill(_ context: ModelContext, libraryDirectory: URL) {
        guard AppEnvironment.sampleLibrary != "empty" else { return }
        do {
            try FileManager.default.createDirectory(at: libraryDirectory, withIntermediateDirectories: true)
            var all = entries
            if AppEnvironment.sampleLibrary == "many" {
                let subjects = ["Rivers", "Brine", "Arches", "Lanterns", "Orchards", "Bridges", "Dust", "Embers", "Fields", "Glass", "Harbours", "Islands", "Kites", "Maps", "Oars", "Quills", "Tides", "Umbrellas", "Valleys", "Winters", "Yarn"]
                all += (0..<240).map { index in
                    Entry(title: "\(subjects[index % subjects.count]) of the \(["North", "South", "East", "West"][index % 4]) \(index)",
                          author: "Writer \(index % 37)", cover: index % 3 == 0 ? nil : 0x3C4A63, isMissing: true)
                }
            }
            var books: [Book] = []
            for (index, entry) in all.enumerated() {
                let fileName = "sample-\(index).\(entry.format.rawValue)"
                if !entry.isMissing {
                    try file(for: entry, at: libraryDirectory.appendingPathComponent(fileName))
                }
                let book = Book(
                    title: entry.title, author: entry.author,
                    coverImageData: entry.cover.flatMap { image(size: CGSize(width: 400, height: 600), drawCover(entry, colour: $0)) },
                    libraryRelativePath: fileName, contentHash: fileName, format: entry.format,
                    dateAdded: Date.now.addingTimeInterval(Double(-index) * 86_400), isPrivate: entry.isPrivate
                )
                context.insert(book)
                books.append(book)
                if let progress = entry.progress {
                    try addProgress(progress, to: book, index: index, in: context)
                }
            }
            try addAnnotations(to: books[0], in: context)
            for (name, members) in [("Monsoon reading", [1, 5, 10]), ("Comics", [2]), ("Research", [5, 6, 7, 11])] {
                context.insert(BookCollection(name: name, books: members.map { books[$0] }))
            }
            try context.save()
            let evening = Calendar.current.date(bySettingHour: 23, minute: 4, second: 0, of: .now.addingTimeInterval(-86_400)) ?? .now
            for day in 0..<5 {
                ReadingGoalService().record(seconds: 3_024, on: evening.addingTimeInterval(Double(-day) * 86_400))
            }
        } catch {
            assertionFailure("The sample library could not be made: \(error)")
        }
    }

    private static func addProgress(_ value: Double, to book: Book, index: Int, in context: ModelContext) throws {
        let chapter = min(Int(value * 6), 5)
        let locator = try BookLocator(
            format: book.format,
            spineIndex: book.format == .epub ? chapter : 4,
            resourceHref: book.format == .epub ? "chapter\(chapter).xhtml" : nil,
            progression: book.format == .epub ? value * 6 - Double(chapter) : 0
        )
        let evening = Calendar.current.date(bySettingHour: 23, minute: 4, second: 0, of: .now.addingTimeInterval(-86_400)) ?? .now
        let progress = ReadingProgress(
            locatorData: try JSONEncoder().encode(locator),
            lastReadDate: evening.addingTimeInterval(Double(-index) * 40_000),
            percentComplete: value,
            book: book
        )
        progress.currentPage = Int(value * 346)
        progress.pageCount = 346
        progress.chapterTitle = "\(chapter + 1) · The harbour road"
        progress.secondsRead = 21_600
        progress.progressRead = 0.62
        context.insert(progress)
    }

    private static func addAnnotations(to book: Book, in context: ModelContext) throws {
        let quotes: [(String, HighlightColorTag, String?)] = [
            ("the boats were coming in on the evening tide, their sails the colour of weak tea.", .highlightYellow, "Tea-coloured sails again, the same image as the prologue."),
            ("A woman sat on the step shelling peas into her lap.", .saffron, nil),
            ("he folded the sentence small and kept it, to open later", .highlightGreen, nil),
            ("The salt came by sea this year.", .highlightPink, "Counting as ritual. Compare with Okonkwo, ch. 4."),
        ]
        for (chapter, items) in [(3, quotes), (2, Array(quotes.prefix(2)))] {
            // Positions count every character of the page, the heading included.
            let text = chapterTitles[chapter] + chapterText.joined()
            for (offset, quote) in items.enumerated() {
                guard let range = text.range(of: quote.0) else { continue }
                let start = text.utf16.distance(from: text.startIndex, to: range.lowerBound)
                let anchor = try TextHighlightAnchor(
                    locator: BookLocator(format: .epub, spineIndex: chapter, resourceHref: "chapter\(chapter).xhtml", progression: 0.1),
                    startOffset: start, endOffset: start + quote.0.utf16.count,
                    quote: TextQuoteSelector(exact: quote.0)
                )
                let date = Date.now.addingTimeInterval(Double(-offset - chapter) * 90_000)
                context.insert(Highlight(locatorData: try JSONEncoder().encode(anchor), selectedText: quote.0, colorTag: quote.1.rawValue, dateCreated: date, book: book))
                if let note = quote.2, chapter == 3 {
                    context.insert(ReadingNote(
                        anchorData: try JSONEncoder().encode(ReadingNoteAnchor(textSelection: anchor)),
                        selectedText: quote.0, body: note, colorTag: quote.1.rawValue, dateCreated: date, book: book
                    ))
                }
            }
        }
    }

    // MARK: Files

    private static let chapterTitles = ["The ledger", "A borrowed direction", "Customs", "The harbour road", "What the tide keeps", "Salt and sugar"]

    private static let chapterText = [
        "By the time the carts reached the harbour road the salt had begun to sing. Ilyas heard it first: a dry whisper under the canvas, like sand poured slowly from one palm into another. His grandmother had told him that salt remembered the sea it came from and grew restless near water, and he had laughed, because he was nine and everything she said sounded like a story.",
        "He was not laughing now. The road ran along the cliff for a mile before it dropped to the quay, and the wind off the water pushed at the carts until the mules leaned into it with their ears flat. Below, the boats were coming in on the evening tide, their sails the colour of weak tea.",
        "“Keep to the inside,” his uncle said, without turning. He had not spoken since the well at Tamra, and his voice came out rough, as if it had been folded and put away too long.",
        "Ilyas did not know what that meant, so he did what he always did with things he did not understand: he folded the sentence small and kept it, to open later, when he was older and the world had explained itself.",
        "The harbour master’s house stood at the bottom of the hill, whitewashed, with a blue door that had been painted so many times it had lost its corners. A woman sat on the step shelling peas into her lap. She looked at the carts, and then at the sky, and then at Ilyas, as if the three of them were part of the same sum.",
        "“You’re late,” she said. “The salt came by sea this year.”",
        "His uncle stopped the first cart. For a long moment nobody moved, not the mules, not the men, not the woman with her peas, and Ilyas understood that something had ended on this road that had been going on for longer than anyone could remember, and that he had been there to see it.",
        "The sea, unbothered, went on bringing in the boats.",
    ]

    private static func file(for entry: Entry, at url: URL) throws {
        switch entry.format {
        case .epub: try epub(title: entry.title, author: entry.author, at: url)
        case .pdf: try pdf(title: entry.title, at: url)
        case .cbz, .cbr: try comic(at: url)
        }
    }

    private static func add(_ data: Data, as path: String, to archive: Archive) throws {
        try archive.addEntry(with: path, type: .file, uncompressedSize: Int64(data.count)) { position, size in
            data.subdata(in: Int(position)..<Int(position) + size)
        }
    }

    private static func epub(title: String, author: String, at url: URL) throws {
        let archive = try Archive(url: url, accessMode: .create)
        try add(Data("application/epub+zip".utf8), as: "mimetype", to: archive)
        try add(Data(#"<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container" version="1.0"><rootfiles><rootfile full-path="OEBPS/book.opf" media-type="application/oebps-package+xml"/></rootfiles></container>"#.utf8), as: "META-INF/container.xml", to: archive)
        let items = chapterTitles.indices.map { "<item id=\"c\($0)\" href=\"chapter\($0).xhtml\" media-type=\"application/xhtml+xml\"/>" }.joined()
        let spine = chapterTitles.indices.map { "<itemref idref=\"c\($0)\"/>" }.joined()
        try add(Data("""
        <package xmlns="http://www.idpf.org/2007/opf" version="3.0"><metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>\(title)</dc:title><dc:creator>\(author)</dc:creator></metadata>\
        <manifest><item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>\(items)</manifest><spine>\(spine)</spine></package>
        """.utf8), as: "OEBPS/book.opf", to: archive)
        let points = chapterTitles.enumerated().map { index, name in
            let inner = index == 3 ? "<navPoint><navLabel><text>The blue door</text></navLabel><content src=\"chapter3.xhtml#later\"/></navPoint>" : ""
            return "<navPoint><navLabel><text>\(index + 1) · \(name)</text></navLabel><content src=\"chapter\(index).xhtml\"/>\(inner)</navPoint>"
        }.joined()
        try add(Data("<ncx xmlns=\"http://www.daisy.org/z3986/2005/ncx/\"><navMap>\(points)</navMap></ncx>".utf8), as: "OEBPS/toc.ncx", to: archive)
        for (index, name) in chapterTitles.enumerated() {
            let first = chapterText.map { "<p>\($0)</p>" }.joined()
            let body = first + "<h3 id=\"later\">Later</h3>" + (0..<3).map { _ in first }.joined()
            try add(Data("<html xmlns=\"http://www.w3.org/1999/xhtml\"><head><title>\(name)</title></head><body><h2>\(name)</h2>\(body)</body></html>".utf8), as: "OEBPS/chapter\(index).xhtml", to: archive)
        }
    }

    private static func pdf(title: String, at url: URL) throws {
        var box = CGRect(x: 0, y: 0, width: 612, height: 792)
        guard let context = CGContext(url as CFURL, mediaBox: &box, nil) else { throw CocoaError(.fileWriteUnknown) }
        for page in 1...24 {
            context.beginPDFPage(nil)
            draw("\(page). \(title)", font: .boldSystemFont(ofSize: 18), in: CGRect(x: 72, y: 680, width: 468, height: 50), of: context)
            draw(
                chapterText.prefix(5).joined(separator: "\n\n"), font: PlatformFont(name: "Georgia", size: 13) ?? .systemFont(ofSize: 13),
                in: CGRect(x: 72, y: 90, width: 468, height: 570), of: context
            )
            context.endPDFPage()
        }
        context.closePDF()
    }

    private static func comic(at url: URL) throws {
        let archive = try Archive(url: url, accessMode: .create)
        let colours: [UInt32] = [0xE4DCC8, 0x3C4A63, 0xE0A04C, 0x203C33, 0xC87A6A]
        for page in 1...14 {
            guard let data = image(size: CGSize(width: 600, height: 900), { context, bounds in
                fill(bounds, 0xF1E9D6, in: context)
                for panel in 0..<4 {
                    let rect = CGRect(x: 30 + CGFloat(panel % 2) * 275, y: 40 + CGFloat(panel / 2) * 420, width: 265, height: 400)
                    fill(rect, colours[(page + panel) % colours.count], in: context)
                    context.setFillColor(PlatformColor(VarqColor(0xF2B544).color).cgColor)
                    context.fillEllipse(in: CGRect(x: rect.midX - 50, y: rect.minY + CGFloat(page * 12), width: 100, height: 100))
                }
            }) else { continue }
            try add(data, as: String(format: "page-%02d.png", page), to: archive)
        }
    }

    private static func drawCover(_ entry: Entry, colour: UInt32) -> (CGContext, CGRect) -> Void {
        { context, bounds in
            let background = VarqColor(colour)
            let isLight = background.red + background.green > 1.2
            let ink = PlatformColor(VarqColor(isLight ? 0x2E2717 : 0xEDE4D0).color)
            fill(bounds, colour, in: context)
            context.setStrokeColor(ink.withAlphaComponent(0.35).cgColor)
            context.stroke(bounds.insetBy(dx: 14, dy: 14))
            context.setFillColor(PlatformColor(VarqColor(isLight ? 0x8C4A0B : 0xF2B544).color).cgColor)
            context.fillEllipse(in: CGRect(x: 120, y: 130, width: 160, height: 160))
            let serif = PlatformFont.systemFont(ofSize: 44, weight: .bold).fontDescriptor.withDesign(.serif).flatMap { PlatformFont(descriptor: $0, size: 44) }
            draw(entry.title, font: serif ?? .boldSystemFont(ofSize: 44), colour: ink, in: CGRect(x: 36, y: 340, width: 330, height: 220), of: context)
        }
    }

    private static func fill(_ rect: CGRect, _ colour: UInt32, in context: CGContext) {
        context.setFillColor(PlatformColor(VarqColor(colour).color).cgColor)
        context.fill(rect)
    }

    private static func draw(_ text: String, font: PlatformFont, colour: PlatformColor = .black, in rect: CGRect, of context: CGContext) {
        let setter = CTFramesetterCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: colour]))
        context.textMatrix = .identity
        CTFrameDraw(CTFramesetterCreateFrame(setter, CFRange(), CGPath(rect: rect, transform: nil), nil), context)
    }

    private static func image(size: CGSize, _ draw: (CGContext, CGRect) -> Void) -> Data? {
        guard let context = CGContext(
            data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        draw(context, CGRect(origin: .zero, size: size))
        return context.makeImage().flatMap { PlatformImage.image(from: $0).png }
    }
}
#endif
