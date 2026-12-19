import Testing
@testable import PostureCore

struct CameraModeTests {
    private func resolve(window: Bool = false, banner: Bool = false, lowPower: Bool = false, absentFor: Double? = nil) -> CameraMode {
        CameraMode.resolve(isCameraWindowOpen: window, isBannerShowing: banner, isLowPower: lowPower, absentFor: absentFor)
    }

    @Test func cameraWindowWinsOverEverything() {
        #expect(resolve(window: true, banner: true, lowPower: true, absentFor: 600) == .preview)
        #expect(resolve(window: true) == .preview)
    }

    @Test func bannerWinsOverAbsence() {
        #expect(resolve(banner: true, absentFor: 600) == .bannerPreview(lowPower: false))
    }

    @Test func bannerSlowsDownInLowPowerMode() {
        #expect(resolve(banner: true, lowPower: true) == .bannerPreview(lowPower: true))
        #expect(resolve(banner: true, lowPower: true, absentFor: 600) == .bannerPreview(lowPower: true))
    }

    @Test func bannerAnalysesLessOftenThanTheCameraWindow() {
        let window = CameraMode.preview.profile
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
