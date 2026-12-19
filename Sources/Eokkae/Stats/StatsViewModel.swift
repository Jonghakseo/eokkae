import AppKit
import Foundation
import Observation
import PostureCore

@MainActor
@Observable
final class StatsViewModel {
    var range: StatsRange = .today
    var isConfirmingReset = false
    private(set) var report = PostureReport.empty
    private(set) var timeline = PostureTimeline(records: [], in: DateInterval(), calendar: .current)

    @ObservationIgnored private let store: PostureHistoryStore
    @ObservationIgnored let calendar: Calendar

    init(store: PostureHistoryStore, calendar: Calendar = .current) {
        self.store = store
        self.calendar = calendar
    }

    var hasData: Bool {
        report.hasData
    }

    /// Hourly charts cover the same hours as the timeline; daily charts cover the whole range.
    var chartDomain: ClosedRange<Date> {
        let interval = report.interval
        guard range.bucketComponent == .hour else { return interval.start...interval.end }
        let hours = timeline.visibleHours
        let start = calendar.date(byAdding: .hour, value: hours.lowerBound, to: interval.start) ?? interval.start
        let end = calendar.date(byAdding: .hour, value: hours.upperBound, to: interval.start) ?? interval.end
        return start...end
    }

    func resetHistory() {
        try? store.deleteAll()
        load()
    }

    func copyReport(now: Date = Date()) {
        let input = PostureReportText.Input(
            range: range,
            report: report,
            generatedAt: now,
            calendar: calendar,
            appVersion: AppVersion.label
        )
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(PostureReportText.markdown(input), forType: .string)
    }

    func load(now: Date = Date()) {
        let interval = range.interval(endingAt: now, calendar: calendar)
        let records = records(in: interval)
        report = PostureReport(records: records, component: range.bucketComponent, interval: interval, calendar: calendar)
        timeline = PostureTimeline(records: records, in: interval, calendar: calendar)
    }

    private func records(in interval: DateInterval) -> [PostureMinuteRecord] {
        (try? store.records(in: interval)) ?? []
    }
}
