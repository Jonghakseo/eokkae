import PostureCore

enum StatusText {
    static func line(for snapshot: MonitorSnapshot) -> String {
        var parts = [phrase(for: snapshot.phase)]
        if snapshot.sittingMinutes > 0 {
            parts.append("앉은 지 \(snapshot.sittingMinutes)분")
        }
        if !snapshot.isCalibrated, snapshot.phase != .awaitingCalibration {
            parts.append("보정 안 됨")
        }
        return parts.joined(separator: " · ")
    }

    private static func phrase(for phase: MonitorPhase) -> String {
        switch phase {
        case .paused: "일시정지됨"
        case .cameraUnavailable: "카메라를 쓸 수 없어요"
        case .personNotVisible: "어깨가 화면에 안 보여요"
        case .awaitingCalibration: "시작하려면 바른 자세로 앉아 보정을 눌러 주세요"
        case .calibrating: "보정 중… 바른 자세를 유지해 주세요"
        case .posture(_, let instant): instant.isEmpty ? "바른 자세" : instant.joinedTitles
        }
    }
}
