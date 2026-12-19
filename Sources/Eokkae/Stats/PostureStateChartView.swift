import Charts
import PostureCore
import SwiftUI

/// Stacked bars of good / poor / absent / unmeasured time per hour or per day.
struct PostureStateChartView: View {
    private static let secondsPerMinute = 60.0
    private static let secondsPerHour = 3_600.0
    private static let minimumHeight: CGFloat = 140

    private struct Segment: Identifiable {
        let start: Date
        let state: PostureState
        let value: Double

        var id: String { "\(start.timeIntervalSinceReferenceDate)-\(state.title)" }
    }

    let report: PostureReport
    let component: Calendar.Component
    /// Visible x range; the timeline above passes its hours so both line up.
    let domain: ClosedRange<Date>
    let calendar: Calendar

    var body: some View {
        Chart(segments) { segment in
            BarMark(
                x: .value("시간", segment.start, unit: component),
                y: .value(unitName, segment.value)
            )
            .foregroundStyle(segment.state.color)
        }
        .chartXScale(domain: domain)
        .chartXAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisTick()
                if isHourly, let date = value.as(Date.self) {
                    AxisValueLabel(collisionResolution: .disabled) { Text(hourLabel(date)) }
                } else {
                    AxisValueLabel(collisionResolution: .disabled)
                }
            }
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel { Text(valueLabel(value.as(Double.self))) }
            }
        }
        .frame(minHeight: Self.minimumHeight)
    }

    private var isHourly: Bool { component == .hour }
    private var unitName: String { isHourly ? "분" : "시간" }
    private var unitSeconds: Double { isHourly ? Self.secondsPerMinute : Self.secondsPerHour }

    private var segments: [Segment] {
        report.buckets.filter { domain.contains($0.start) }.flatMap { bucket in
            let states = bucket.summary.states
            return PostureState.allCases.compactMap { state in
                let seconds = states.seconds(for: state)
                return seconds > 0 ? Segment(start: bucket.start, state: state, value: seconds / unitSeconds) : nil
            }
        }
    }

    private func hourLabel(_ date: Date) -> String {
        "\(calendar.component(.hour, from: date))시"
    }

    private func valueLabel(_ value: Double?) -> String {
        let number = (value ?? 0).formatted(.number.precision(.fractionLength(0...1)))
        return "\(number)\(unitName)"
    }
}
