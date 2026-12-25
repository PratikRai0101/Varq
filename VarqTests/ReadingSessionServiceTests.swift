import Foundation
import Testing
@testable import Varq

private final class ObservationChangeCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0

    func increment() {
        lock.lock()
        count += 1
        lock.unlock()
    }

    var value: Int {
        lock.lock()
        defer { lock.unlock() }
        return count
    }
}

struct ReadingSessionServiceTests {
    @MainActor
    @Test func formattingTheSessionTimeDoesNotMutateObservedSessionState() {
        let service = ReadingSessionService()
        service.begin(at: Date(timeIntervalSince1970: 100))
        let changeCounter = ObservationChangeCounter()

        withObservationTracking {
            _ = service.elapsedSeconds
        } onChange: {
            changeCounter.increment()
        }

        _ = service.formattedElapsed(at: Date(timeIntervalSince1970: 160))

        #expect(changeCounter.value == 0)
    }

    @Test func estimatesTimeLeftFromPagesActuallyRead() throws {
        // Reopened at 60%: only the pages read since count, not the whole book so far.
        var pace = ReadingPace()
        for _ in 0..<10 { pace.turnedPage(after: 60, progress: 0.01) }
        #expect(pace.secondsRead == 600)
        let left = try #require(pace.timeLeft(at: 0.7))
        #expect(abs(left - 1_800) < 1)
        #expect(ReadingDurationText.estimate(for: left) == "about 30 min")
    }

    @Test func ignoresIdlePagesBackwardTurnsAndTooLittleReading() {
        var pace = ReadingPace()
        pace.turnedPage(after: 3_600, progress: 0.01)
        pace.turnedPage(after: 30, progress: -0.01)
        #expect(pace == ReadingPace())
        pace.turnedPage(after: 30, progress: 0.01)
        #expect(pace.timeLeft(at: 0.5) == nil)
    }

    @Test(arguments: [(20.0, "1 min"), (540, "9 min"), (3_600, "1 h"), (15_120, "4 h 12 m")])
    func writesDurationsInTheShortForm(seconds: Double, text: String) {
        #expect(ReadingDurationText.text(for: seconds) == text)
    }

    @Test func addsUpTheLastSevenDaysAndNoticesEveningReading() throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Asia/Kolkata"))
        let service = ReadingGoalService(defaults: defaults, calendar: calendar, locale: Locale(identifier: "en_GB"))
        let tonight = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 22, minute: 30)))
        service.record(seconds: 3_600, on: tonight)
        service.record(seconds: 1_800, on: try #require(calendar.date(byAdding: .day, value: -6, to: tonight)))
        service.record(seconds: 9_999, on: try #require(calendar.date(byAdding: .day, value: -7, to: tonight)))

        let week = service.week(endingOn: tonight)
        #expect(week.seconds == 5_400)
        #expect(abs(week.fraction - 2.0 / 7) < 0.001)
        #expect(week.habit == "mostly after 22:00")
        let american = ReadingGoalService(defaults: defaults, calendar: calendar, locale: Locale(identifier: "en_US"))
        #expect(american.week(endingOn: tonight).habit?.replacingOccurrences(of: "\u{202F}", with: " ") == "mostly after 10:00 PM")

        service.setDailyGoal(minutes: 30)
        #expect(abs(service.week(endingOn: tonight).fraction - 5_400.0 / 12_600) < 0.001)
        #expect(service.habit(in: Array(repeating: 1, count: 24)) == nil)
    }

    @Test func tracksAConsecutiveDailyGoalStreak() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let calendar = Calendar(identifier: .gregorian)
        let service = ReadingGoalService(defaults: defaults, calendar: calendar)
        let today = Date(timeIntervalSince1970: 1_728_000_000)
        service.setDailyGoal(minutes: 10)
        service.record(seconds: 600, on: today)
        service.record(seconds: 600, on: calendar.date(byAdding: .day, value: -1, to: today)!)

        #expect(service.progress(on: today).currentStreak == 2)
    }
}
