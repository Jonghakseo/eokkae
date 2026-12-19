import AppKit
import PostureCore
import Testing
@testable import Eokkae

struct StatusTextTests {
    /// Room left for the status line in the 360pt menu once its insets are taken off.
    private static let statusLineWidth: CGFloat = 310

    @Test func calibrationPromptFitsTheMenuWithTheSittingTime() {
        let line = StatusText.line(for: MonitorSnapshot(phase: .awaitingCalibration, isCalibrated: false, sittingMinutes: 120))
        #expect(line == "보정을 눌러 시작하세요 · 앉은 지 120분")
        #expect(TailTruncation.measuredWidth(of: line, font: .menuFont(ofSize: 0)) <= Self.statusLineWidth)
    }

    @Test func waitingForCameraPermissionIsNotShownAsPaused() {
        let line = StatusText.line(for: MonitorSnapshot(phase: .awaitingCameraPermission, isCalibrated: true))
        #expect(line == "카메라 권한을 기다리는 중이에요")
    }

    @Test func deniedCameraPermissionSaysWhereToAllowIt() {
        let line = StatusText.line(for: MonitorSnapshot(phase: .cameraPermissionDenied, isCalibrated: false))
        #expect(line == "카메라 권한이 필요해요 · 개인정보 보호 및 보안 > 카메라")
        #expect(TailTruncation.measuredWidth(of: line, font: .menuFont(ofSize: 0)) <= Self.statusLineWidth)
    }

    @Test func cameraPermissionPhasesUseTheCameraIcon() {
        #expect(StatusIcon.key(for: MonitorSnapshot(phase: .awaitingCameraPermission, isCalibrated: true)) == .cameraUnavailable)
        #expect(StatusIcon.key(for: MonitorSnapshot(phase: .cameraPermissionDenied, isCalibrated: true)) == .cameraUnavailable)
    }
}
