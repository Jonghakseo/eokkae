import PostureCore
import SwiftUI

struct SummaryTilesView: View {
    private static let noDataText = "데이터 없음"
    private static let noIssueText = "없음"

    let summary: PostureSummary

    var body: some View {
        HStack(spacing: StatsLayout.sectionSpacing) {
            SummaryTile(title: "측정 시간", value: DurationText.format(summary.monitoredSeconds))
            SummaryTile(title: "바른 자세", value: goodPostureText)
            SummaryTile(title: "가장 잦은 문제 자세", value: summary.topIssue?.title ?? Self.noIssueText)
            SummaryTile(title: "측정 못 함", value: unmeasuredText)
        }
    }

    private var unmeasuredText: String {
        guard let fraction = summary.unmeasuredFraction else { return Self.noDataText }
        return "\(DurationText.format(summary.unmeasuredSeconds)) (\(PercentText.format(fraction)))"
    }

    private var goodPostureText: String {
        guard let fraction = summary.goodFraction else { return Self.noDataText }
        return PercentText.format(fraction)
    }
}
