import Foundation

/// Recorded time laid out on a day × time-of-day grid of fixed-length slots.
public struct PostureTimeline: Equatable {
    public static let defaultSlotMinutes = 5
    public static let minimumVisibleHours = 6
    public static let minutesPerHour = 60
    public static let hoursPerDay = 24

    public struct Slot: Equatable {
        /// Minutes since the start of the day.
        public let startMinute: Int
        public let state: PostureState
    }

    public struct Day: Equatable {
        public let start: Date
        /// Only slots with recorded time, ordered by `startMinute`; gaps mean the app was off or the Mac was locked.
        public let slots: [Slot]
    }

    public let slotMinutes: Int
    public let days: [Day]

    public init(records: [PostureMinuteRecord], in interval: DateInterval, calendar: Calendar, slotMinutes: Int = defaultSlotMinutes) {
        self.slotMinutes = slotMinutes
        var totalsByDay: [Date: [Int: PostureTotals]] = [:]
        for record in records where interval.contains(record.minute) {
            let day = calendar.startOfDay(for: record.minute)
            let parts = calendar.dateComponents([.hour, .minute], from: record.minute)
            let minuteOfDay = (parts.hour ?? 0) * Self.minutesPerHour + (parts.minute ?? 0)
            let slotStart = minuteOfDay / slotMinutes * slotMinutes
            var daySlots = totalsByDay[day] ?? [:]
            daySlots[slotStart] = (daySlots[slotStart] ?? .zero).merged(with: record.totals)
            totalsByDay[day] = daySlots
        }
        days = Self.dayStarts(in: interval, calendar: calendar).map { start in
            let slots = (totalsByDay[start] ?? [:])
                .compactMap { minute, totals in totals.stateDurations.dominantState.map { Slot(startMinute: minute, state: $0) } }
                .sorted { $0.startMinute < $1.startMinute }
            return Day(start: start, slots: slots)
        }
    }

    /// Days from the first one with a record onward, so a long range does not open with rows
    /// from before the app was used. Empty days after that stay, since a day off is worth seeing.
    public var daysSinceFirstRecord: [Day] {
        let trimmed = Array(days.drop { $0.slots.isEmpty })
        return trimmed.isEmpty ? days : trimmed
    }

    public var hasSlots: Bool {
        days.contains { !$0.slots.isEmpty }
    }

    /// Whole hours spanning every recorded slot across all days, widened to at least
    /// `minimumVisibleHours` so a short session does not stretch into a few giant cells.
    public var visibleHours: ClosedRange<Int> {
        let starts = days.flatMap { $0.slots.map(\.startMinute) }
        guard let first = starts.min(), let last = starts.max() else { return 0...Self.hoursPerDay }
        var lower = first / Self.minutesPerHour
        var upper = min((last + slotMinutes + Self.minutesPerHour - 1) / Self.minutesPerHour, Self.hoursPerDay)
        let missing = Self.minimumVisibleHours - (upper - lower)
        if missing > 0 {
            lower = max(lower - missing / 2, 0)
            upper = min(lower + Self.minimumVisibleHours, Self.hoursPerDay)
            lower = max(upper - Self.minimumVisibleHours, 0)
        }
        return lower...upper
    }

    private static func dayStarts(in interval: DateInterval, calendar: Calendar) -> [Date] {
        var starts: [Date] = []
        var day = calendar.startOfDay(for: interval.start)
        while day < interval.end {
            starts.append(day)
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return starts
    }
}
