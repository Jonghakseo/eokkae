import AppKit
import PostureCore
import Testing
@testable import Eokkae

@MainActor
struct StatusTextTests {
    /// Room the status line gets in a menu laid out like the real one (titles, key equivalents, submenus),
    /// at the real menu width, as measured by the same width lock.
    private static let statusLineWidth: CGFloat = {
        let menu = NSMenu()
        let statusLine = NSMenuItem()
        menu.addItem(statusLine)
        menu.addItem(NSMenuItem(title: "새 버전 10.10.10 설치…", action: nil, keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "보정 (5초간 바른 자세 유지)", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "일시정지", action: nil, keyEquivalent: ""))
        for title in ["판정 기준", "알림까지", "거북목 알림음", "배너 크기", "카메라 화면"] {
            let submenuItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            submenuItem.submenu = NSMenu()
            menu.addItem(submenuItem)
        }
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "카메라…", action: nil, keyEquivalent: "c"))
        menu.addItem(NSMenuItem(title: "통계…", action: nil, keyEquivalent: "s"))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Eokkae 정보", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "개인정보 처리방침", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "업데이트 확인…", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "업데이트 자동 확인", action: nil, keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "로그인 시 실행", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "종료", action: nil, keyEquivalent: "q"))
        return MenuWidthLock.lock(menu, to: StatusBarController.menuWidth, flexibleItem: statusLine)
    }()

    @Test func statusLineWidthComesFromTheMenuWidth() {
        #expect(Self.statusLineWidth > 0)
        #expect(Self.statusLineWidth < StatusBarController.menuWidth)
    }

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

    @Test func sharedCameraSaysJudgingRestsAndFitsWithTheSittingTime() {
        let line = StatusText.line(for: MonitorSnapshot(phase: .cameraShared, isCalibrated: true, sittingMinutes: 120))
        #expect(line == "다른 앱이 카메라 사용 중 · 판정 쉬는 중 · 앉은 지 120분")
        #expect(TailTruncation.measuredWidth(of: line, font: .menuFont(ofSize: 0)) <= Self.statusLineWidth)
        #expect(StatusIcon.key(for: MonitorSnapshot(phase: .cameraShared, isCalibrated: true)) == .paused)
    }
}

