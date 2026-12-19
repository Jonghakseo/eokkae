import AppKit
import PostureCore
import SwiftUI
@testable import Eokkae

/// The real statistics window, filled with a made-up week: no one's actual records.
@MainActor
enum ScreenshotStats {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = .korean
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul") ?? .current
        return calendar
    }()

    /// A weekday evening, after the made-up working day.
    static let now: Date = calendar.date(from: DateComponents(year: 2026, month: 6, day: 10, hour: 18, minute: 20)) ?? Date()

    /// The window's usual width, just tall enough for the day's content without scrolling.
    private static let windowSize = CGSize(width: StatsLayout.initialSize.width, height: 632)

    /// The window with its title bar, as the theme frame draws it.
    static func window(scale: CGFloat) throws -> CGImage {
        let store = MemoryHistoryStore(records: FakeWeek.records(endingOn: now, calendar: calendar))
        let model = StatsViewModel(store: store, calendar: calendar)
        model.range = .today
        model.load(now: now)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: windowSize),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "자세 통계"
        window.appearance = NSAppearance(named: .aqua)
        window.contentViewController = NSHostingController(rootView: StatsView(model: model))
        window.setContentSize(windowSize)
        let frameView = try require(window.contentView?.superview)
        return try require(OffscreenRenderer.viewImage(of: frameView, scale: scale))
    }
}

final class MemoryHistoryStore: PostureHistoryStore {
    private var stored: [PostureMinuteRecord]

    init(records: [PostureMinuteRecord]) {
        stored = records
    }

    func append(_ record: PostureMinuteRecord) throws {
        stored.append(record)
    }

    func records(in interval: DateInterval) throws -> [PostureMinuteRecord] {
        stored.filter { interval.contains($0.minute) }
    }

    func deleteAll() throws {
        stored.removeAll()
    }
}

/// Seven made-up working days: mostly sitting well, away at lunch and for breaks, and slumping more in the afternoon.
enum FakeWeek {
    private enum Activity {
        case good
        case away
        case poor(Set<PostureIssue>)
    }

    /// Minute-of-day ranges for "today"; earlier days shift and trim them a little.
    private static let today: [(ClosedRange<Int>, Activity)] = [
        (hm(8, 52)...hm(10, 4), .good),
        (hm(10, 5)...hm(10, 13), .away),
        (hm(10, 14)...hm(10, 34), .good),
        (hm(10, 35)...hm(10, 44), .poor([.leftShoulderRaised])),
        (hm(10, 45)...hm(11, 59), .good),
        (hm(12, 0)...hm(12, 58), .away),
        (hm(12, 59)...hm(14, 9), .good),
        (hm(14, 10)...hm(14, 31), .poor([.headForward])),
        (hm(14, 32)...hm(15, 4), .good),
        (hm(15, 5)...hm(15, 16), .away),
        (hm(15, 17)...hm(15, 34), .good),
        (hm(15, 35)...hm(15, 52), .poor([.headForward, .slouching])),
        (hm(15, 53)...hm(16, 39), .good),
        (hm(16, 40)...hm(17, 2), .poor([.headForward, .leaningIn])),
        (hm(17, 3)...hm(17, 29), .good),
        (hm(17, 30)...hm(17, 39), .poor([.slouching])),
        (hm(17, 40)...hm(18, 4), .good),
    ]

    /// Days before today, with no records on the weekend.
    private static let pastDayShifts: [Int?] = [nil, 7, -12, 18, nil, nil, -5]

    static func records(endingOn now: Date, calendar: Calendar) -> [PostureMinuteRecord] {
        let startOfToday = calendar.startOfDay(for: now)
        var records = day(startingAt: startOfToday, shift: 0, calendar: calendar)
        for (back, shift) in pastDayShifts.enumerated() {
            guard let shift, let start = calendar.date(byAdding: .day, value: -back, to: startOfToday), back > 0 else { continue }
            records += day(startingAt: start, shift: shift, calendar: calendar)
        }
        return records.sorted { $0.minute < $1.minute }
    }

    private static func day(startingAt start: Date, shift: Int, calendar: Calendar) -> [PostureMinuteRecord] {
        today.flatMap { range, activity in
            range.compactMap { minuteOfDay -> PostureMinuteRecord? in
                guard let minute = calendar.date(byAdding: .minute, value: minuteOfDay + shift, to: start) else { return nil }
                return record(at: minute, activity: activity, flicker: (minuteOfDay + shift) % 7 == 0)
            }
        }
    }

    /// `flicker` lets a minute of a slump be fine, as real slumps come and go.
    private static func record(at minute: Date, activity: Activity, flicker: Bool) -> PostureMinuteRecord {
        switch activity {
        case .good:
            PostureMinuteRecord(minute: minute, monitoredSeconds: 60, goodSeconds: 60)
        case .away:
            PostureMinuteRecord(minute: minute, absentSeconds: 60)
        case .poor(let issues) where flicker:
            PostureMinuteRecord(minute: minute, monitoredSeconds: 60, goodSeconds: 40, issueSeconds: Dictionary(uniqueKeysWithValues: issues.map { ($0, 20) }))
        case .poor(let issues):
            PostureMinuteRecord(minute: minute, monitoredSeconds: 60, issueSeconds: Dictionary(uniqueKeysWithValues: issues.map { ($0, 60) }))
        }
    }

    private static func hm(_ hour: Int, _ minute: Int) -> Int {
        hour * 60 + minute
    }
}
