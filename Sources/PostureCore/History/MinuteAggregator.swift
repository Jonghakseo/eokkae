import Foundation

public struct MinuteAggregator {
    /// Longest stretch one sample may stand for. Twice the slowest analysis interval, so timing jitter on
    /// idle frames is still counted in full while a real stall (sleep, a frozen camera) is cut short.
    public static let maxGap: TimeInterval = CameraProfile.idle.analysisInterval * 2

    private let calendar: Calendar
    private var current: PostureMinuteRecord?
    private var lastSampleAt: Date?

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    public mutating func record(_ sample: PostureSample, at date: Date) -> PostureMinuteRecord? {
        defer { lastSampleAt = date }
        guard let last = lastSampleAt else { return nil }
        let elapsed = min(date.timeIntervalSince(last), Self.maxGap)
        guard elapsed > 0, let minute = calendar.dateInterval(of: .minute, for: date)?.start else { return nil }

        let completed = rollOver(to: minute)
        current?.add(elapsed, sample: sample)
        return completed
    }

    public mutating func markGap() {
        lastSampleAt = nil
    }

    public mutating func flush() -> PostureMinuteRecord? {
        defer { current = nil }
        markGap()
        return current
    }

    private mutating func rollOver(to minute: Date) -> PostureMinuteRecord? {
        guard current?.minute != minute else { return nil }
        defer { current = PostureMinuteRecord(minute: minute) }
        return current
    }
}
