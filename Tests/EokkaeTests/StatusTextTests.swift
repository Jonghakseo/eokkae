import AppKit
import PostureCore
import Testing
@testable import Eokkae

@MainActor
struct StatusTextTests {
    @Test func calibrationPromptComesWithTheSittingTime() {
        let line = StatusText.line(for: MonitorSnapshot(phase: .awaitingCalibration, isCalibrated: false, sittingMinutes: 120))
        #expect(line == "보정을 눌러 시작하세요 · 앉은 지 120분")
    }

    @Test func waitingForCameraPermissionIsNotShownAsPaused() {
        let line = StatusText.line(for: MonitorSnapshot(phase: .awaitingCameraPermission, isCalibrated: true))
        #expect(line == "카메라 권한을 기다리는 중이에요")
    }

    @Test func deniedCameraPermissionSaysWhereToAllowIt() {
        let line = StatusText.line(for: MonitorSnapshot(phase: .cameraPermissionDenied, isCalibrated: false))
        #expect(line == "카메라 권한이 필요해요 · 개인정보 보호 및 보안 > 카메라")
    }

    @Test func cameraPermissionPhasesLeaveOutTheSittingTime() {
        let waiting = StatusText.line(for: MonitorSnapshot(phase: .awaitingCameraPermission, isCalibrated: true, sittingMinutes: 30))
        #expect(waiting == "카메라 권한을 기다리는 중이에요")
        let denied = StatusText.line(for: MonitorSnapshot(phase: .cameraPermissionDenied, isCalibrated: true, sittingMinutes: 30))
        #expect(denied == "카메라 권한이 필요해요 · 개인정보 보호 및 보안 > 카메라")
    }

    @Test func theUpdateDotKeepsTheIconSizeAndKind() {
        for key in [StatusIcon.Key.paused, .cameraUnavailable, .personNotVisible, .calibrating, .good, .issue] {
            let plain = StatusIcon.image(for: key)
            let badged = StatusIcon.image(for: key, badged: true)
            #expect(badged.isTemplate == plain.isTemplate)
            #expect(badged.size.width >= 18 && badged.size.height >= 18)
            #expect(StatusIcon.image(for: key, badged: false).size == plain.size)
        }
    }

    @Test func cameraPermissionPhasesUseTheCameraIcon() {
        #expect(StatusIcon.key(for: MonitorSnapshot(phase: .awaitingCameraPermission, isCalibrated: true)) == .cameraUnavailable)
        #expect(StatusIcon.key(for: MonitorSnapshot(phase: .cameraPermissionDenied, isCalibrated: true)) == .cameraUnavailable)
    }

    @Test func sharedCameraSaysJudgingRests() {
        let line = StatusText.line(for: MonitorSnapshot(phase: .cameraShared, isCalibrated: true, sittingMinutes: 120))
        #expect(line == "다른 앱이 카메라 사용 중 · 판정 쉬는 중 · 앉은 지 120분")
        #expect(StatusIcon.key(for: MonitorSnapshot(phase: .cameraShared, isCalibrated: true)) == .paused)
    }
}

