import Foundation

/// How the library describes where someone is in a book.
@MainActor
struct BookStatus {
    let book: Book
    var now = Date.now
    var calendar = Calendar.current

    var progress: Double { min(max(book.readingProgress?.percentComplete ?? 0, 0), 1) }
    var percentText: String { "\(Int((progress * 100).rounded(.down)))%" }

    /// Under a cover: "New", "24%" or "Finished".
    var shortText: String {
        switch book.readingState {
        case .notStarted: "New"
        case .reading: percentText
        case .finished: "Finished"
        }
    }

    /// In search results and the Continue strip: "62% · page 214".
    var detailText: String {
        guard book.readingState == .reading, let page = book.readingProgress?.currentPage else { return shortText }
        return "\(percentText) · page \(page)"
    }

    var chapterText: String? {
        guard let title = book.readingProgress?.chapterTitle, !title.isEmpty else { return nil }
        return title
    }

    var pageText: String? {
        guard let page = book.readingProgress?.currentPage, let count = book.readingProgress?.pageCount else { return nil }
        return "Page \(page) of \(count)"
    }

    var timeLeftText: String? {
        guard let progress = book.readingProgress, !book.isFinished else { return nil }
        let pace = ReadingPace(secondsRead: progress.secondsRead ?? 0, progressRead: progress.progressRead ?? 0)
        return pace.timeLeft(at: progress.percentComplete).map { "\(ReadingDurationText.estimate(for: $0)) left" }
    }

    var continueTitle: String {
        guard let page = book.readingProgress?.currentPage else { return "Continue reading" }
        return "Continue on page \(page)"
    }

    /// "Last read yesterday at 23:04"
    var lastReadText: String {
        guard book.readingProgress != nil else { return "Not started" }
        let date = book.lastReadDate
        let time = date.formatted(date: .omitted, time: .shortened)
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
        switch days {
        case ...0: return "Last read today at \(time)"
        case 1: return "Last read yesterday at \(time)"
        case 2...6: return "Last read on \(date.formatted(.dateTime.weekday(.wide))) at \(time)"
        default: return "Last read on \(date.formatted(date: .long, time: .omitted))"
        }
    }

    var accessibilityText: String {
        let state = switch book.readingState {
        case .notStarted: "not started"
        case .reading: "\(percentText) read"
        case .finished: "finished"
        }
        return [book.title, book.hasUnknownAuthor ? "unknown author" : book.author, state, book.isPrivate ? "private" : nil]
            .compactMap { $0 }.joined(separator: ", ")
    }
}
