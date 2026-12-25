import Foundation

nonisolated struct ReadingGoalProgress: Equatable, Sendable {
    let dailyGoalMinutes: Int
    let todayMinutes: Int
    let currentStreak: Int

    var isGoalMet: Bool { todayMinutes >= dailyGoalMinutes }
}

/// The last seven days of reading.
nonisolated struct ReadingWeek: Equatable, Sendable {
    let seconds: TimeInterval
    /// How full the week's arc is: against the weekly goal, or by days read when there is no goal.
    let fraction: Double
    /// "mostly after 9:00 PM", when one part of the day clearly dominates.
    let habit: String?
}

/// Stores optional, local-only daily reading goals and streak history.
struct ReadingGoalService {
    private let defaults: UserDefaults
    private let calendar: Calendar
    private let locale: Locale
    private let goalKey = "readingGoalMinutes"
    private let historyKey = "readingGoalDailySeconds"
    private let hourlyKey = "readingHourlySeconds"

    init(defaults: UserDefaults = AppEnvironment.defaults, calendar: Calendar = .current, locale: Locale = .current) {
        self.defaults = defaults
        self.calendar = calendar
        self.locale = locale
    }

    func progress(on date: Date = .now) -> ReadingGoalProgress {
        let goal = max(defaults.integer(forKey: goalKey), 0)
        let history = defaults.dictionary(forKey: historyKey) as? [String: Double] ?? [:]
        let today = Int((history[dayKey(for: date)] ?? 0) / 60)
        return ReadingGoalProgress(dailyGoalMinutes: goal, todayMinutes: today, currentStreak: streak(in: history, ending: date, goal: goal))
    }

    func setDailyGoal(minutes: Int) { defaults.set(max(minutes, 0), forKey: goalKey) }

    func record(seconds: TimeInterval, on date: Date = .now) {
        guard seconds > 0 else { return }
        var history = defaults.dictionary(forKey: historyKey) as? [String: Double] ?? [:]
        let key = dayKey(for: date)
        history[key, default: 0] += seconds
        defaults.set(history, forKey: historyKey)
        recordHours(seconds: seconds, endingAt: date)
    }

    func week(endingOn date: Date = .now) -> ReadingWeek {
        let history = defaults.dictionary(forKey: historyKey) as? [String: Double] ?? [:]
        let hourly = defaults.dictionary(forKey: hourlyKey) as? [String: [Double]] ?? [:]
        let keys = recentDayKeys(endingOn: date)
        let days = keys.map { history[$0] ?? 0 }
        let total = days.reduce(0, +)
        let weeklyGoal = Double(max(defaults.integer(forKey: goalKey), 0) * 60 * 7)
        let fraction = weeklyGoal > 0 ? total / weeklyGoal : Double(days.filter { $0 > 0 }.count) / 7
        let hours = keys.compactMap { hourly[$0] }.reduce(into: Array(repeating: 0.0, count: 24)) { sums, day in
            for (hour, seconds) in day.enumerated() where hour < 24 { sums[hour] += seconds }
        }
        return ReadingWeek(seconds: total, fraction: min(max(fraction, 0), 1), habit: habit(in: hours))
    }

    /// The latest evening hour, or earliest morning hour, that still holds most of the reading.
    func habit(in hours: [Double]) -> String? {
        let total = hours.reduce(0, +)
        guard total > 0, hours.count == 24 else { return nil }
        for hour in stride(from: 22, through: 17, by: -1) where hours[hour...].reduce(0, +) > total * 0.6 {
            return "mostly after \(clockText(hour))"
        }
        for hour in 8...12 where hours[..<hour].reduce(0, +) > total * 0.6 {
            return "mostly before \(clockText(hour))"
        }
        return nil
    }

    /// "10:00 PM" or "22:00", as the Mac shows the time.
    private func clockText(_ hour: Int) -> String {
        guard let date = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: hour)) else { return "\(hour):00" }
        var style = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, calendar: calendar)
        style.timeZone = calendar.timeZone
        return date.formatted(style)
    }

    private func recordHours(seconds: TimeInterval, endingAt date: Date) {
        var hourly = defaults.dictionary(forKey: hourlyKey) as? [String: [Double]] ?? [:]
        var remaining = min(seconds, 24 * 3_600)
        var end = date
        while remaining > 0 {
            guard let hour = calendar.dateInterval(of: .hour, for: end.addingTimeInterval(-0.001)) else { break }
            let slice = min(remaining, max(end.timeIntervalSince(hour.start), 0.001))
            let key = dayKey(for: hour.start)
            var day = hourly[key] ?? Array(repeating: 0, count: 24)
            let index = calendar.component(.hour, from: hour.start)
            if day.indices.contains(index) { day[index] += slice }
            hourly[key] = day
            remaining -= slice
            end = hour.start
        }
        // Day keys sort by date, so older days can be dropped by comparing them.
        let oldest = recentDayKeys(endingOn: date).min() ?? ""
        defaults.set(hourly.filter { $0.key >= oldest }, forKey: hourlyKey)
    }

    private func recentDayKeys(endingOn date: Date) -> [String] {
        (0..<7).compactMap { calendar.date(byAdding: .day, value: -$0, to: date) }.map(dayKey(for:))
    }

    private func streak(in history: [String: Double], ending date: Date, goal: Int) -> Int {
        guard goal > 0 else { return 0 }
        var cursor = calendar.startOfDay(for: date)
        var streak = 0
        while Int((history[dayKey(for: cursor)] ?? 0) / 60) >= goal {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    private func dayKey(for date: Date) -> String { ISO8601DateFormatter().string(from: calendar.startOfDay(for: date)).prefix(10).description }
}
