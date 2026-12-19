import Foundation
import Testing
@testable import PostureCore

struct PostureTimelineTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    @Test func groupsMinutesIntoFiveMinuteSlotsByDominantState() throws {
        let day = try interval(days: 1)
        let records = [
            // 9:00–9:04: 3 good minutes, 2 poor minutes → good
            record(9, 0, good: 60), record(9, 1, good: 60), record(9, 2, good: 60),
            record(9, 3, poor: 60), record(9, 4, poor: 60),
            // 9:05–9:09: absent wins over a little good time
            record(9, 5, absent: 60), record(9, 6, absent: 60), record(9, 7, good: 30),
            // 9:10: an even split falls back to the tie-break order (poor first)
            record(9, 10, good: 30, poor: 30),
        ]

        let timeline = PostureTimeline(records: records, in: day, calendar: calendar)

        let slots = try #require(timeline.days.first).slots
        #expect(timeline.slotMinutes == 5)
        #expect(slots.map(\.startMinute) == [540, 545, 550])
        #expect(slots.map(\.state) == [.good, .absent, .poor])
    }

    @Test func slotsWithoutRecordsStayEmpty() throws {
        let day = try interval(days: 1)
        let records = [record(8, 0, good: 60), record(13, 30, poor: 60)]

        let timeline = PostureTimeline(records: records, in: day, calendar: calendar)

        #expect(timeline.days.count == 1)
        #expect(timeline.days[0].slots.map(\.startMinute) == [480, 810])
        #expect(timeline.hasSlots)
    }

    @Test func oneRowPerDayIncludingEmptyDays() throws {
        let week = try interval(days: 3)
        let records = [record(9, 0, good: 60), record(9, 0, day: 11, absent: 60)]

        let timeline = PostureTimeline(records: records, in: week, calendar: calendar)

        #expect(timeline.days.count == 3)
        #expect(timeline.days.map { $0.slots.count } == [1, 0, 1])
        #expect(timeline.days[2].slots.first?.state == .absent)
    }

    @Test func daysSinceFirstRecordDropsOnlyLeadingEmptyDays() throws {
        let range = try interval(days: 4)
        let records = [record(9, 0, day: 10, good: 60), record(9, 0, day: 12, poor: 60)]

        let timeline = PostureTimeline(records: records, in: range, calendar: calendar)

        #expect(timeline.days.count == 4)
        #expect(timeline.daysSinceFirstRecord.map { $0.slots.count } == [1, 0, 1])
        #expect(PostureTimeline(records: [], in: range, calendar: calendar).daysSinceFirstRecord.count == 4)
    }

    @Test func visibleHoursSpanRecordedSlotsRoundedToHours() throws {
        let day = try interval(days: 1)
        let records = [record(8, 20, good: 60), record(17, 55, poor: 60)]

        let timeline = PostureTimeline(records: records, in: day, calendar: calendar)

        #expect(timeline.visibleHours == 8...18)
    }

    @Test func shortSessionsWidenToTheMinimumVisibleSpan() throws {
        let day = try interval(days: 1)
        let morning = PostureTimeline(records: [record(9, 10, good: 60)], in: day, calendar: calendar)
        let lateNight = PostureTimeline(records: [record(23, 30, good: 60)], in: day, calendar: calendar)

        #expect(morning.visibleHours == 7...13)
        #expect(lateNight.visibleHours == 18...24)
    }

    @Test func emptyTimelineShowsTheWholeDay() throws {
        let timeline = PostureTimeline(records: [], in: try interval(days: 1), calendar: calendar)
        #expect(!timeline.hasSlots)
        #expect(timeline.visibleHours == 0...24)
    }

    private func interval(days: Int) throws -> DateInterval {
        let start = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 9)))
        return DateInterval(start: start, duration: TimeInterval(days) * 86_400)
    }

    private func record(_ hour: Int, _ minute: Int, day: Int = 9, good: Double = 0, poor: Double = 0, absent: Double = 0) -> PostureMinuteRecord {
        let date = calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute))!
        return PostureMinuteRecord(minute: date, monitoredSeconds: good + poor, goodSeconds: good, absentSeconds: absent, issueSeconds: poor > 0 ? [.slouching: poor] : [:])
    }
}
