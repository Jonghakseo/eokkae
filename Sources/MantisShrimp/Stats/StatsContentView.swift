import SwiftUI

struct StatsContentView: View {
    let model: StatsViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: StatsLayout.sectionSpacing) {
            StatsSection(title: model.range.timelineTitle) {
                PostureTimelineView(timeline: model.timeline, calendar: model.calendar)
            }
            SummaryTilesView(summary: model.report.summary)
            StatsSection(title: model.range.chartTitle) {
                PostureStateChartView(report: model.report, component: model.range.bucketComponent, domain: model.chartDomain, calendar: model.calendar)
            }
            StatsSection(title: "문제 자세별 시간") {
                IssueBreakdownView(summary: model.report.summary)
            }
        }
    }
}
