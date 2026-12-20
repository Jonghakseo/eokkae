import Testing
@testable import PostureCore

struct CameraModeTests {
    private func resolve(window: Bool = false, banner: Bool = false, lowPower: Bool = false, absentFor: Double? = nil) -> CameraMode {
        CameraMode.resolve(isWindowShowingCamera: window, isBannerShowing: banner, isLowPower: lowPower, absentFor: absentFor)
    }

    @Test func theWindowShowingTheCameraWinsOverTheBannerAndIdling() {
        #expect(resolve(window: true) == .preview(lowPower: false))
        #expect(resolve(window: true, banner: true) == .preview(lowPower: false))
        #expect(resolve(window: true, absentFor: 59) == .preview(lowPower: false))
    }

    @Test func theWindowsPreviewSlowsDownInLowPowerModeOrWithNobodyThere() {
        #expect(resolve(window: true, lowPower: true) == .preview(lowPower: true))
        #expect(resolve(window: true, absentFor: MonitorTiming.Camera.idleAfter) == .preview(lowPower: true))
        #expect(resolve(window: true, banner: true, lowPower: true, absentFor: 600) == .preview(lowPower: true))
        let slow = CameraMode.preview(lowPower: true).profile
        #expect(slow.frameRate < CameraMode.preview(lowPower: false).profile.frameRate)
        #expect(slow.frameRate > CameraMode.idle.profile.frameRate)
    }

    @Test func bannerWinsOverAbsence() {
        #expect(resolve(banner: true, absentFor: 600) == .bannerPreview(lowPower: false))
    }

    @Test func bannerSlowsDownInLowPowerMode() {
        #expect(resolve(banner: true, lowPower: true) == .bannerPreview(lowPower: true))
        #expect(resolve(banner: true, lowPower: true, absentFor: 600) == .bannerPreview(lowPower: true))
    }

    @Test func bannerAnalysesLessOftenThanTheWindow() {
        let window = CameraMode.preview(lowPower: false).profile
        let banner = CameraMode.bannerPreview(lowPower: false).profile
        let bannerLowPower = CameraMode.bannerPreview(lowPower: true).profile
        #expect(banner.analysisInterval == 0.5)
        #expect(bannerLowPower.analysisInterval == 1.0)
        #expect(banner.analysisInterval > window.analysisInterval)
        #expect(banner.frameRate < window.frameRate)
        #expect(bannerLowPower.frameRate < banner.frameRate)
    }

    @Test func presentUserOnFullPowerIsActive() {
        #expect(resolve() == .active)
        #expect(resolve(absentFor: 59) == .active)
    }

    @Test func longAbsenceIsIdle() {
        #expect(resolve(absentFor: MonitorTiming.Camera.idleAfter) == .idle)
    }

    @Test func lowPowerIsIdle() {
        #expect(resolve(lowPower: true) == .idle)
    }

    @Test func profilesSlowDownWhenIdle() {
        #expect(CameraMode.idle.profile.frameRate < CameraMode.active.profile.frameRate)
        #expect(CameraMode.idle.profile.analysisInterval > CameraMode.active.profile.analysisInterval)
    }
}
