import PostureCore

enum StatusText {
    static func line(for snapshot: MonitorSnapshot) -> String {
        var parts = [phrase(for: snapshot.phase)]
        if snapshot.sittingMinutes > 0, showsSittingTime(snapshot.phase) {
            parts.append("앉은 지 \(snapshot.sittingMinutes)분")
        }
        if !snapshot.isCalibrated, showsCalibrationState(snapshot.phase) {
            parts.append("보정 안 됨")
        }
        return parts.joined(separator: " · ")
    }

    /// Without the camera there is nothing to time, and the permission hints need the whole line.
    private static func showsSittingTime(_ phase: MonitorPhase) -> Bool {
        switch phase {
        case .awaitingCameraPermission, .cameraPermissionDenied: false
        default: true
        }
    }

    /// The calibration prompt already says it, and the denied-permission hint needs the whole line.
    private static func showsCalibrationState(_ phase: MonitorPhase) -> Bool {
        switch phase {
        case .awaitingCalibration, .cameraPermissionDenied: false
        default: true
        }
    }

    private static func phrase(for phase: MonitorPhase) -> String {
        switch phase {
        case .paused: "일시정지됨"
        case .awaitingCameraPermission: "카메라 권한을 기다리는 중이에요"
        case .cameraPermissionDenied: "카메라 권한이 필요해요 · 개인정보 보호 및 보안 > 카메라"
        case .cameraUnavailable: "카메라를 쓸 수 없어요"
        case .personNotVisible: "어깨가 화면에 안 보여요"
        case .awaitingCalibration: "보정을 눌러 시작하세요"
        case .calibrating: "보정 중… 바른 자세를 유지해 주세요"
        case .cameraShared: "다른 앱이 카메라 사용 중 · 판정 쉬는 중"
        case .posture(_, let instant): instant.isEmpty ? "바른 자세" : instant.joinedTitles
        }
    }
}
