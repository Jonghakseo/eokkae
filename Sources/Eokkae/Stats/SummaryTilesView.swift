import PostureCore
import SwiftUI

struct SummaryTilesView: View {
    private static let noDataText = "데이터 없음"
    private static let noIssueText = "없음"

    let summary: PostureSummary

    var body: some View {
        VStack(alignment: .leading, spacing: StatsLayout.itemSpacing) {
            HStack(alignment: .top, spacing: StatsLayout.sectionSpacing) {
                ForEach(PostureState.classified, id: \.self) { state in
                    SummaryTile(
                        title: state.title,
                        value: DurationText.format(states.seconds(for: state)),
                        detail: share(of: state),
                        tint: state.color
                    )
                }
                SummaryTile(title: "가장 잦은 문제 자세", value: summary.topIssue?.title ?? Self.noIssueText)
            }
            Text(footnote)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var states: PostureStateDurations {
        summary.states
    }

    private func share(of state: PostureState) -> String {
        states.fraction(for: state).map(PercentText.format) ?? Self.noDataText
    }

    private var footnote: String {
        var parts = [
            "부재중은 자리를 비웠거나 어깨가 화면에 안 보인 시간이에요.",
            "비율은 바른 자세·안 좋은 자세·부재중을 더한 시간 기준이에요.",
        ]
        if states.unmeasuredSeconds > 0 {
            parts.append("측정 못 함(보정 중 등) \(DurationText.format(states.unmeasuredSeconds))은 빼고 계산했어요.")
        }
        return parts.joined(separator: " ")
    }
}
