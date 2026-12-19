import SwiftUI

struct StatsContentView: View {
    let model: StatsViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: StatsLayout.sectionSpacing) {
            SummaryTilesView(summary: model.report.summary)
            StatsSection(title: model.range.chartTitle) {
                GoodPostureChartView(report: model.report, component: model.range.bucketComponent)
            }
            StatsSection(title: "문제 자세별 시간") {
                IssueBreakdownView(summary: model.report.summary)
            }
        }
    }
}
