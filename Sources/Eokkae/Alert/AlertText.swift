import Foundation
import PostureCore
import EokkaeArt

struct AlertText: Equatable {
    let message: String
    let hint: String
    let pose: PostureFigure.Pose

    /// Shown for a moment after the user fixed their posture.
    static let praise = AlertText(message: "잘하셨어요! 바른 자세예요 👍", hint: "이대로 유지해 볼까요?", pose: .upright)

    static func text(for alert: MonitorAlert) -> AlertText {
        switch alert {
        case .posture(let issues):
            AlertText(message: "자세를 바로 해 주세요: " + issues.joinedTitles.lowercasedFirst(), hint: hint(snooze: MonitorTiming.Alert.snooze), pose: .turtle)
        case .sittingTooLong(let minutes):
            AlertText(message: "\(minutes)분째 앉아 있어요. 일어나서 움직여 주세요", hint: hint(snooze: MonitorTiming.Sitting.snooze), pose: .upright)
        }
    }

    private static func hint(snooze: TimeInterval) -> String {
        "클릭하면 \(Int(snooze / TimeInterval.secondsPerMinute))분간 알림을 끕니다"
    }
}

private extension String {
    func lowercasedFirst() -> String {
        prefix(1).lowercased() + dropFirst()
    }
}
