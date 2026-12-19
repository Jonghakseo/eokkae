import Charts
import PostureCore
import SwiftUI

/// Day × time-of-day strip: each cell is the state that filled most of its slot; empty means no record.
struct PostureTimelineView: View {
    private static let singleRowHeight: CGFloat = 36
    private static let multiRowHeight: CGFloat = 14
    private static let axisHeight: CGFloat = 24
    private static let rowGapRatio = 0.15
    private static let tickStepCandidates = [1, 2, 3, 4, 6]
    private static let maximumTickCount = 8
    private static let everyDayLabelLimit = 14
    private static let sparseDayLabelStep = 5

    let timeline: PostureTimeline
    let calendar: Calendar

    var body: some View {
        VStack(alignment: .leading, spacing: StatsLayout.itemSpacing) {
            chart
            PostureStateLegend(states: PostureState.allCases, showsNoRecord: true)
        }
    }

    private var chart: some View {
        Chart {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, day in
                ForEach(day.slots, id: \.startMinute) { slot in
                    RectangleMark(
                        xStart: .value("시작", hours(slot.startMinute)),
                        xEnd: .value("끝", hours(slot.startMinute + timeline.slotMinutes)),
                        yStart: .value("날짜", Double(index) + Self.rowGapRatio),
                        yEnd: .value("날짜", Double(index + 1) - Self.rowGapRatio)
                    )
                    .foregroundStyle(slot.state.color)
                }
            }
        }
        .chartXScale(domain: Double(visibleHours.lowerBound)...Double(visibleHours.upperBound))
        .chartXAxis {
            AxisMarks(values: hourTicks) { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel { Text(hourLabel(value.as(Double.self))) }
            }
        }
        .chartYScale(domain: 0...Double(rowCount))
        .chartYAxis {
            if isMultiDay {
                AxisMarks(position: .leading, values: dayLabelPositions) { value in
                    AxisValueLabel { Text(dayLabel(value.as(Double.self))) }
                }
            } else {
                AxisMarks(values: [Double]()) { _ in }
            }
        }
        .chartPlotStyle { plot in
            plot.background(.fill.quaternary)
        }
        .frame(height: CGFloat(rowCount) * rowHeight + Self.axisHeight)
    }

    /// Single-day ranges keep their one row; longer ranges start at the first recorded day.
    private var rows: [PostureTimeline.Day] { timeline.daysSinceFirstRecord }
    private var rowCount: Int { max(rows.count, 1) }
    private var isMultiDay: Bool { timeline.days.count > 1 }
    private var rowHeight: CGFloat { isMultiDay ? Self.multiRowHeight : Self.singleRowHeight }
    private var visibleHours: ClosedRange<Int> { timeline.visibleHours }

    private var hourTicks: [Double] {
        let span = visibleHours.upperBound - visibleHours.lowerBound
        let step = Self.tickStepCandidates.first { span / $0 <= Self.maximumTickCount } ?? Self.tickStepCandidates.last ?? 1
        let first = (visibleHours.lowerBound + step - 1) / step * step
        return stride(from: first, through: visibleHours.upperBound, by: step).map(Double.init)
    }

    /// Long ranges label every few days so the labels do not overlap.
    private var dayLabelPositions: [Double] {
        let step = rows.count > Self.everyDayLabelLimit ? Self.sparseDayLabelStep : 1
        return stride(from: 0, to: rows.count, by: step).map { Double($0) + 0.5 }
    }

    private func hours(_ minuteOfDay: Int) -> Double {
        Double(minuteOfDay) / Double(PostureTimeline.minutesPerHour)
    }

    private func hourLabel(_ hour: Double?) -> String {
        "\(Int(hour ?? 0))시"
    }

    private func dayLabel(_ position: Double?) -> String {
        guard let position, rows.indices.contains(Int(position)) else { return "" }
        let day = rows[Int(position)].start
        return day.formatted(Date.FormatStyle(locale: .korean, calendar: calendar, timeZone: calendar.timeZone).month(.defaultDigits).day().weekday(.abbreviated))
    }
}
