import Foundation
import Testing
@testable import Varq

@MainActor
struct BookStatusTests {
    private func book(progress: Double?, read date: Date = .now) -> Book {
        let book = Book(title: "Book", author: "Author", libraryRelativePath: "b", contentHash: "b", format: .epub)
        if let progress {
            let reading = ReadingProgress(locatorData: Data(), lastReadDate: date, percentComplete: progress)
            reading.currentPage = 214
            reading.pageCount = 346
            reading.chapterTitle = "The harbour road"
            reading.secondsRead = 6_200
            reading.progressRead = 0.2
            book.readingProgress = reading
        }
        return book
    }

    @Test func describesEachReadingState() {
        #expect(BookStatus(book: book(progress: nil)).shortText == "New")
        #expect(BookStatus(book: book(progress: nil)).detailText == "New")
        #expect(BookStatus(book: book(progress: 1)).shortText == "Finished")
        #expect(BookStatus(book: book(progress: 1)).timeLeftText == nil)

        let status = BookStatus(book: book(progress: 0.629))
        #expect(status.shortText == "62%")
        #expect(status.detailText == "62% · page 214")
        #expect(status.pageText == "Page 214 of 346")
        #expect(status.continueTitle == "Continue on page 214")
        #expect(status.timeLeftText == "about 3 h 10 m left")
    }

    @Test func booksReadBeforePagesWereCountedStillMakeSense() {
        let old = book(progress: 0.4)
        old.readingProgress?.currentPage = nil
        old.readingProgress?.secondsRead = nil
        let status = BookStatus(book: old)
        #expect(status.detailText == "40%")
        #expect(status.pageText == nil)
        #expect(status.continueTitle == "Continue reading")
        #expect(status.timeLeftText == nil)
    }

    @Test func lastReadCountsCalendarDays() throws {
        let calendar = Calendar.current
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 7, day: 21, hour: 9)))
        func text(daysAgo: Int, hour: Int) throws -> String {
            let day = try #require(calendar.date(byAdding: .day, value: -daysAgo, to: now))
            let date = try #require(calendar.date(bySettingHour: hour, minute: 4, second: 0, of: day))
            return BookStatus(book: book(progress: 0.5, read: date), now: now).lastReadText
        }
        #expect(try text(daysAgo: 0, hour: 1).hasPrefix("Last read today at"))
        #expect(try text(daysAgo: 1, hour: 23).hasPrefix("Last read yesterday at"))
        #expect(try text(daysAgo: 3, hour: 8).hasPrefix("Last read on Saturday at"))
        #expect(try text(daysAgo: 40, hour: 8).contains("2026"))
    }
}
