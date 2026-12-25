import Foundation

/// How fast one book is being read, measured only from pages turned forward.
///
/// Jumps through the contents don't count as reading, and neither does a page left open over lunch.
nonisolated struct ReadingPace: Equatable, Sendable {
    /// A page that stays up longer than this was probably left open.
    static let longestPage: TimeInterval = 600
    private static let minimumSeconds: TimeInterval = 60
    private static let minimumProgress = 0.002

    private(set) var secondsRead: TimeInterval
    private(set) var progressRead: Double

    init(secondsRead: TimeInterval = 0, progressRead: Double = 0) {
        self.secondsRead = max(secondsRead, 0)
        self.progressRead = max(progressRead, 0)
    }

    mutating func turnedPage(after seconds: TimeInterval, progress: Double) {
        guard progress > 0, seconds > 0, seconds <= Self.longestPage else { return }
        secondsRead += seconds
        progressRead += progress
    }

    /// Nil until there is enough reading to base an estimate on.
    func timeLeft(at progress: Double) -> TimeInterval? {
        guard secondsRead >= Self.minimumSeconds, progressRead >= Self.minimumProgress, progress < 1 else { return nil }
        return secondsRead / progressRead * (1 - min(max(progress, 0), 1))
    }
}

/// Reading durations in the short form used across the app: "3 h 40 m", "9 min".
nonisolated enum ReadingDurationText {
    static func text(for seconds: TimeInterval) -> String {
        let minutes = max(Int((seconds / 60).rounded()), 1)
        guard minutes >= 60 else { return "\(minutes) min" }
        return minutes % 60 == 0 ? "\(minutes / 60) h" : "\(minutes / 60) h \(minutes % 60) m"
    }

    /// An estimate, rounded so it doesn't claim more precision than it has.
    static func estimate(for seconds: TimeInterval) -> String {
        let minutes = seconds / 60
        let step = minutes < 20 ? 1.0 : minutes < 60 ? 5 : 10
        return "about \(text(for: max((minutes / step).rounded() * step, 1) * 60))"
    }
}
