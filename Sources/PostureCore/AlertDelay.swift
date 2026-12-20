import Foundation

public enum AlertDelay: String, CaseIterable, Codable {
    case off = "off"
    case thirtySeconds = "30s"
    case oneMinute = "1m"
    case twoMinutes = "2m"
    case fiveMinutes = "5m"

    public struct Schedule: Equatable {
        public static let windowToBadTimeRatio: Double = 3

        public let badTime: TimeInterval
        public let window: TimeInterval

        public init(badTime: TimeInterval, window: TimeInterval) {
            self.badTime = badTime
            self.window = window
        }

        public init(badTime: TimeInterval) {
            self.init(badTime: badTime, window: badTime * Self.windowToBadTimeRatio)
        }
    }

    public var isEnabled: Bool {
        self != .off
    }

    public var schedule: Schedule? {
        switch self {
        case .off: nil
        case .thirtySeconds: Schedule(badTime: 30)
        case .oneMinute: Schedule(badTime: 60)
        case .twoMinutes: Schedule(badTime: 120)
        case .fiveMinutes: Schedule(badTime: 300)
        }
    }

    /// When the alert comes, in a sentence: the bad time, and the window it has to add up in.
    public var summary: String {
        guard let schedule else { return "자세 알림을 보내지 않아요." }
        return "문제 자세가 \(Self.text(schedule.window)) 안에 \(Self.text(schedule.badTime)) 쌓이면 알려요."
    }

    private static func text(_ duration: TimeInterval) -> String {
        let seconds = Int(duration.rounded())
        let minutes = seconds / 60
        let rest = seconds % 60
        if minutes == 0 { return "\(rest)초" }
        return rest == 0 ? "\(minutes)분" : "\(minutes)분 \(rest)초"
    }

    public var title: String {
        switch self {
        case .off: "끄기"
        case .thirtySeconds: "30초"
        case .oneMinute: "1분"
        case .twoMinutes: "2분"
        case .fiveMinutes: "5분"
        }
    }
}
