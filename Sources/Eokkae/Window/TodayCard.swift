import PostureCore
import SwiftUI

/// Today so far: the share of good posture, the day as a strip, and the time in each state.
struct TodayCard: View {
    let model: StatsViewModel
    let onShowStats: () -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("오늘").font(.system(size: 13, weight: .semibold))
                    Spacer()
                    if model.hasData {
                        Button(action: onShowStats) {
                            HStack(spacing: 2) {
                                Text("통계 보기")
                                Image(systemName: "chevron.right").font(.system(size: 9, weight: .semibold))
                            }
                            .font(.system(size: 12))
                        }
                        .buttonStyle(.link)
                    }
                }
                if model.hasData {
                    summary
                } else {
                    empty
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    private var summary: some View {
        let states = model.report.summary.states
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text(PercentText.plain(states.fraction(for: .good) ?? 0))
                    .font(.system(size: 30, weight: .bold).monospacedDigit())
                    .foregroundStyle(PostureTint.good.swiftUIColor)
                Text("바른 자세로 보냈어요").font(.system(size: 12)).foregroundStyle(.secondary)
            }
            DayStrip(timeline: model.timeline)
            HStack(spacing: 0) {
                ForEach(PostureState.classified, id: \.self) { state in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Circle().fill(state.color).frame(width: 6, height: 6)
                            Text(state.title).font(.system(size: 10)).foregroundStyle(.secondary)
                        }
                        Text(DurationText.format(states.seconds(for: state))).font(.system(size: 12, weight: .semibold).monospacedDigit())
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 6) {
            Image(systemName: "chart.bar").font(.system(size: 24)).foregroundStyle(.tertiary)
            Text("아직 기록이 없어요").font(.system(size: 13, weight: .medium))
            Text("보정하고 몇 분 지나면 여기에 보여요").font(.system(size: 11)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 90, maxHeight: .infinity)
    }
}

/// Today's five-minute slots as one strip, over the hours the statistics timeline shows.
struct DayStrip: View {
    private static let height: CGFloat = 16
    private static let cornerRadius: CGFloat = 4
    private static let minutesPerHour = 60.0

    let timeline: PostureTimeline

    var body: some View {
        let hours = timeline.visibleHours
        let span = Double(hours.upperBound - hours.lowerBound)
        VStack(spacing: 3) {
            GeometryReader { proxy in
                ZStack(alignment: .topLeading) {
                    Color.primary.opacity(0.06)
                    ForEach(timeline.days.last?.slots ?? [], id: \.startMinute) { slot in
                        let start = (Double(slot.startMinute) / Self.minutesPerHour - Double(hours.lowerBound)) / span
                        let width = Double(timeline.slotMinutes) / Self.minutesPerHour / span
                        // Half a point of overlap hides the seams between neighbours.
                        Rectangle().fill(slot.state.color)
                            .frame(width: proxy.size.width * width + 0.5, height: proxy.size.height)
                            .offset(x: proxy.size.width * start)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius))
            }
            .frame(height: Self.height)
            HStack {
                Text("\(hours.lowerBound)시")
                Spacer()
                Text("\((hours.lowerBound + hours.upperBound) / 2)시")
                Spacer()
                Text("\(hours.upperBound)시")
            }
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
        }
        .accessibilityHidden(true)
    }
}
