import Foundation
import PostureCore
import Testing
@testable import Eokkae

struct PostureReportTextTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.locale = Locale(identifier: "ko_KR")
        return calendar
    }()

    @Test func totalsAndHourlyRowsIncludeGoodPoorAndAbsentTime() throws {
        let day = try #require(calendar.dateInterval(of: .day, for: Date(timeIntervalSince1970: 1_794_564_000)))
        let nine = day.start.addingTimeInterval(9 * 3_600)
        let records = [
            PostureMinuteRecord(minute: nine, monitoredSeconds: 60, goodSeconds: 60),
            PostureMinuteRecord(minute: nine.addingTimeInterval(60), monitoredSeconds: 60, goodSeconds: 30, issueSeconds: [.slouching: 30]),
            PostureMinuteRecord(minute: nine.addingTimeInterval(120), absentSeconds: 90),
            PostureMinuteRecord(minute: nine.addingTimeInterval(180), unmeasuredSeconds: 12),
        ]
        let report = PostureReport(records: records, component: .hour, interval: day, calendar: calendar)

        let text = PostureReportText.markdown(.init(range: .today, report: report, generatedAt: day.start, calendar: calendar, appVersion: "test"))

        #expect(text.contains("- 바른 자세: 1.5분 (43%)"))
        #expect(text.contains("- 안 좋은 자세: 0.5분 (14%)"))
        #expect(text.contains("- 부재중: 1.5분 (43%)"))
        #expect(text.contains("- 측정 못 함: 0.2분"))
        #expect(text.contains("| 바른 자세(분) | 안 좋은 자세(분) | 부재중(분) | 측정 못 함(분) |"))
        #expect(text.contains("| 1.5 | 0.5 | 1.5 | 0.2 | 75% | 구부정함 (머리 처짐) 0.5 |"))
    }

    @Test func datesAreKoreanWhateverTheCalendarLocale() throws {
        var english = calendar
        english.locale = Locale(identifier: "en_US")
        let day = try #require(english.dateInterval(of: .day, for: Date(timeIntervalSince1970: 1_794_564_000)))
        let report = PostureReport(records: [PostureMinuteRecord(minute: day.start, monitoredSeconds: 60, goodSeconds: 60)], component: .hour, interval: day, calendar: english)

        let text = PostureReportText.markdown(.init(range: .today, report: report, generatedAt: day.start, calendar: english, appVersion: "test"))

        #expect(text.contains("기간: 2026년 11월"))
    }

    @Test func absentTimeIsDescribedAsAwayOrShouldersOutOfView() throws {
        let day = try #require(calendar.dateInterval(of: .day, for: Date(timeIntervalSince1970: 1_794_564_000)))
        let report = PostureReport(records: [], component: .hour, interval: day, calendar: calendar)

        let text = PostureReportText.markdown(.init(range: .today, report: report, generatedAt: day.start, calendar: calendar, appVersion: "test"))

        #expect(text.contains("자리를 비웠거나 어깨가 화면에 안 보인 시간"))
    }
}
