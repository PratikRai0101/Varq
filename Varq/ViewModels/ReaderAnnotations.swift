import Foundation

/// A passage or page the reader marked: its highlight, the note written about it, or both.
struct ReaderAnnotation: Identifiable {
    let id: UUID
    let highlight: Highlight?
    let note: ReadingNote?
    let anchor: ReadingNoteAnchor
    let page: Int?
    let chapter: ReaderTableOfContentsEntry?

    var quote: String? { highlight?.selectedText ?? note?.selectedText }
    /// Notes written before notes had their own record live on the highlight.
    var noteText: String? {
        [note?.body, highlight?.note].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }.first { !$0.isEmpty }
    }
    var color: HighlightColorTag { HighlightColorTag(rawValue: highlight?.colorTag ?? note?.colorTag ?? "") ?? .saffron }
    var date: Date { highlight?.dateCreated ?? note?.dateCreated ?? .distantPast }

    var locationLabel: String {
        [page.map { "Page \($0)" }, Self.dateLabel(date)].compactMap { $0 }.joined(separator: " · ")
    }

    static func dateLabel(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        if calendar.isDate(date, inSameDayAs: now) {
            return "Today, " + date.formatted(date: .omitted, time: .shortened)
        }
        let day = Date.FormatStyle.dateTime.day().month(.abbreviated)
        return calendar.isDate(date, equalTo: now, toGranularity: .year)
            ? date.formatted(day.weekday(.abbreviated))
            : date.formatted(day.year())
    }

    /// Reading order.
    static func isEarlier(_ first: ReaderAnnotation, than second: ReaderAnnotation) -> Bool { first.position < second.position }

    /// Where the annotation starts, for ordering: chapter, then page, then place on the page.
    fileprivate var position: (Int, Int, Double) {
        var offset = 0.0
        if let selection = anchor.textSelection {
            if let start = selection.startOffset {
                offset = Double(start)
            } else if let first = selection.pdfSelectionRects?.first {
                offset = 1 - first.y - first.height
            } else if let height = selection.approximatePosition {
                offset = 1 - height
            }
        }
        return (anchor.locator.spineIndex, page ?? 0, offset)
    }
}

/// Everything marked in one book, matched up and in the order the reader's panel shows it: latest place first.
struct ReaderAnnotations {
    struct Group: Identifiable {
        let chapter: ReaderTableOfContentsEntry?
        let items: [ReaderAnnotation]
        var id: Int { chapter?.id ?? -1 }
    }

    private(set) var highlights: [ReaderAnnotation] = []
    /// Highlights with a note, and notes that stand alone.
    private(set) var notes: [ReaderAnnotation] = []

    init() {}

    init(
        highlights: [Highlight],
        notes: [ReadingNote],
        page: (ReadingNoteAnchor) -> Int?,
        chapter: (BookLocator, Int?) -> ReaderTableOfContentsEntry?
    ) {
        let decoder = JSONDecoder()
        var unmatched = notes.compactMap { note in
            (try? decoder.decode(ReadingNoteAnchor.self, from: note.anchorData)).map { (note: note, anchor: $0) }
        }
        func annotation(_ id: UUID, _ highlight: Highlight?, _ note: ReadingNote?, _ anchor: ReadingNoteAnchor) -> ReaderAnnotation {
            let page = page(anchor)
            return ReaderAnnotation(
                id: id, highlight: highlight, note: note, anchor: anchor, page: page, chapter: chapter(anchor.locator, page)
            )
        }
        for highlight in highlights {
            guard let anchor = try? decoder.decode(TextHighlightAnchor.self, from: highlight.locatorData) else { continue }
            let match = unmatched.firstIndex { $0.anchor.textSelection == anchor }
                ?? unmatched.firstIndex { $0.anchor.textSelection?.overlaps(anchor) == true }
            let note = match.map { unmatched.remove(at: $0).note }
            self.highlights.append(annotation(highlight.id, highlight, note, ReadingNoteAnchor(textSelection: anchor)))
        }
        let latestFirst = { (first: ReaderAnnotation, second: ReaderAnnotation) in first.position > second.position }
        self.highlights.sort(by: latestFirst)
        self.notes = (self.highlights.filter { $0.noteText != nil } + unmatched.map { annotation($0.note.id, nil, $0.note, $0.anchor) })
            .sorted(by: latestFirst)
    }

    /// The colours in use, offered ones first, with how many highlights have each.
    var colorCounts: [(color: HighlightColorTag, count: Int)] {
        let counts = Dictionary(grouping: highlights, by: \.color).mapValues(\.count)
        let order = HighlightColorTag.offered + HighlightColorTag.allCases.filter { !HighlightColorTag.offered.contains($0) }
        return order.compactMap { color in counts[color].map { (color, $0) } }
    }

    static func groups(of items: [ReaderAnnotation]) -> [Group] {
        items.reduce(into: []) { groups, item in
            if let last = groups.last, last.chapter?.id == item.chapter?.id {
                groups[groups.count - 1] = Group(chapter: last.chapter, items: last.items + [item])
            } else {
                groups.append(Group(chapter: item.chapter, items: [item]))
            }
        }
    }
}
