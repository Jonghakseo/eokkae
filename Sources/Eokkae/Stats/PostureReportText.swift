import Foundation
import PostureCore

enum PostureReportText {
    struct Input {
        let range: StatsRange
        let report: PostureReport
        let generatedAt: Date
        let calendar: Calendar
        let appVersion: String
    }

    private static let minutesFormat = "%.1f"
    private static let noValueText = "없음"
    private static let issueSeparator = "; "

    private static func dayFormat(_ calendar: Calendar) -> Date.FormatStyle {
        Date.FormatStyle(locale: .korean, calendar: calendar, timeZone: calendar.timeZone).day().month(.abbreviated).year()
    }

    private static func hourFormat(_ calendar: Calendar) -> Date.FormatStyle {
        dayFormat(calendar).hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)
    }

    static func markdown(_ input: Input) -> String {
        [
            header(input),
            totals(input.report.summary),
            issueTable(input.report.summary),
            bucketTable(input),
        ].joined(separator: "\n\n")
    }

    private static func header(_ input: Input) -> String {
        let calendar = input.calendar
        let interval = input.report.interval
        return """
        # 자세 리포트 (\(input.range.title))

        생성: \(input.generatedAt.formatted(hourFormat(calendar))), Eokkae (\(input.appVersion)). 웹캠 영상에서 Apple Vision으로 자세를 읽는 macOS 앱이에요.
        기간: \(interval.start.formatted(dayFormat(calendar))) ~ \(interval.end.addingTimeInterval(-1).formatted(dayFormat(calendar)))

        읽는 법: "측정 시간"은 앱이 어깨를 볼 수 있었던 시간이에요. "바른 자세"는 측정 시간 중 문제 자세가 없었던 시간이고, "안 좋은 자세"는 측정 시간 중 문제 자세가 하나라도 있었던 시간이에요. "부재중"은 앱이 실행 중일 때 자리를 비웠거나 어깨가 화면에 안 보인 시간이에요(앱은 이 둘을 구분하지 못해요). "측정 못 함"은 어깨는 보였지만 자세를 판정하지 않은 시간이에요(보정 중 등). 부재중을 따로 기록하기 전의 기록에서는 부재중 시간도 "측정 못 함"에 들어 있어요. 비율은 바른 자세·안 좋은 자세·부재중을 더한 시간 기준이에요. 앱이 꺼져 있거나 화면이 잠긴 시간은 기록되지 않아요. 문제 자세는 \(Int(MonitorTiming.Detection.onsetDelay))초 이상 이어져야 집계돼요. 여러 문제 자세가 겹칠 수 있어서 문제 자세 시간의 합이 측정 시간보다 길 수 있어요. 왼쪽·오른쪽은 사용자 본인 몸 기준이에요. 시간 단위는 분이에요.
        """
    }

    private static func totals(_ summary: PostureSummary) -> String {
        let states = summary.states
        return """
        ## 합계

        - 바른 자세: \(minutes(states.goodSeconds))분 (\(percent(states.fraction(for: .good))))
        - 안 좋은 자세: \(minutes(states.poorSeconds))분 (\(percent(states.fraction(for: .poor))))
        - 부재중: \(minutes(states.absentSeconds))분 (\(percent(states.fraction(for: .absent))))
        - 측정 못 함: \(minutes(states.unmeasuredSeconds))분
        - 측정 시간: \(minutes(summary.monitoredSeconds))분 (그중 바른 자세 \(percent(summary.goodFraction)))
        """
    }

    private static func issueTable(_ summary: PostureSummary) -> String {
        let title = "## 문제 자세별 시간"
        guard !summary.rankedIssues.isEmpty else { return "\(title)\n\n기록된 문제 자세가 없어요." }
        let rows = summary.rankedIssues.map { issue in
            let seconds = summary.seconds(for: issue)
            let share = summary.monitoredSeconds > 0 ? seconds / summary.monitoredSeconds : nil
            return [issue.title, minutes(seconds), percent(share)]
        }
        let table = MarkdownTable(
            columns: [.init("문제 자세"), .init("분", alignment: .trailing), .init("측정 시간 대비 비율", alignment: .trailing)],
            rows: rows
        )
        return "\(title)\n\n\(table.text)"
    }

    private static func bucketTable(_ input: Input) -> String {
        let format = input.range.bucketComponent == .hour ? hourFormat(input.calendar) : dayFormat(input.calendar)
        let rows = input.report.buckets.filter { $0.summary.trackedSeconds > 0 }.map { bucket in
            let summary = bucket.summary
            let issues = summary.rankedIssues.map { "\($0.title) \(minutes(summary.seconds(for: $0)))" }.joined(separator: issueSeparator)
            let states = summary.states
            return [
                bucket.start.formatted(format),
                minutes(states.goodSeconds),
                minutes(states.poorSeconds),
                minutes(states.absentSeconds),
                minutes(states.unmeasuredSeconds),
                percent(summary.goodFraction),
                issues,
            ]
        }
        let table = MarkdownTable(
            columns: [
                .init("시작"),
                .init("바른 자세(분)", alignment: .trailing),
                .init("안 좋은 자세(분)", alignment: .trailing),
                .init("부재중(분)", alignment: .trailing),
                .init("측정 못 함(분)", alignment: .trailing),
                .init("측정 시간 중 바른 자세", alignment: .trailing),
                .init("문제 자세(분)"),
            ],
            rows: rows
        )
        return "## \(input.range.reportBucketTitle)\n\n\(table.text)"
    }

    private static func minutes(_ seconds: Double) -> String {
        String(format: minutesFormat, seconds / TimeInterval.secondsPerMinute)
    }

    private static func percent(_ fraction: Double?) -> String {
        fraction.map(PercentText.plain) ?? noValueText
    }
}
