import Foundation

enum StatsRange: CaseIterable, Identifiable {
    private static let daysInWeek = 7
    private static let daysInThirtyDayRange = 30

    case today
    case lastSevenDays
    case lastThirtyDays

    var id: Self { self }

    var title: String {
        switch self {
        case .today: "오늘"
        case .lastSevenDays: "7일"
        case .lastThirtyDays: "30일"
        }
    }

    var bucketComponent: Calendar.Component {
        switch self {
        case .today: .hour
        case .lastSevenDays, .lastThirtyDays: .day
        }
    }

    var bucketUnitName: String {
        switch bucketComponent {
        case .hour: "시간"
        default: "일"
        }
    }

    var chartTitle: String {
        "\(bucketUnitName)별 자세 시간"
    }

    var timelineTitle: String {
        switch self {
        case .today: "오늘 하루"
        case .lastSevenDays, .lastThirtyDays: "날짜별 하루"
        }
    }

    var reportBucketTitle: String {
        "\(bucketUnitName)별"
    }

    func interval(endingAt now: Date, calendar: Calendar) -> DateInterval {
        let startOfToday = calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? now
        let start = calendar.date(byAdding: .day, value: 1 - dayCount, to: startOfToday) ?? startOfToday
        return DateInterval(start: start, end: end)
    }

    private var dayCount: Int {
        switch self {
        case .today: 1
        case .lastSevenDays: Self.daysInWeek
        case .lastThirtyDays: Self.daysInThirtyDayRange
        }
    }
}
