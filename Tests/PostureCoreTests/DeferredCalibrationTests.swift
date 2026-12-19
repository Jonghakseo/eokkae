import Testing
@testable import PostureCore

struct DeferredCalibrationTests {
    @Test func startsAtOnceWhileTheCameraRuns() {
        var calibration = DeferredCalibration()
        let startsNow = calibration.request(cameraIsRunning: true)
        #expect(startsNow)
        #expect(!calibration.isPending)
        let startsAgain = calibration.cameraStarted()
        #expect(!startsAgain)
    }

    @Test func waitsForTheCameraWhenItIsNotRunning() {
        var calibration = DeferredCalibration()
        let startsNow = calibration.request(cameraIsRunning: false)
        #expect(!startsNow)
        #expect(calibration.isPending)
        let startsAfterCamera = calibration.cameraStarted()
        #expect(startsAfterCamera)
        #expect(!calibration.isPending)
    }

    @Test func startsOnlyOnceAfterTheCameraStarts() {
        var calibration = DeferredCalibration()
        _ = calibration.request(cameraIsRunning: false)
        _ = calibration.cameraStarted()
        let startsAgain = calibration.cameraStarted()
        #expect(!startsAgain)
    }

    @Test func aCameraStartWithoutARequestStartsNothing() {
        var calibration = DeferredCalibration()
        let startsAgain = calibration.cameraStarted()
        #expect(!startsAgain)
    }

    @Test func aPauseOrRefusalDropsTheWaitingCalibration() {
        var calibration = DeferredCalibration()
        _ = calibration.request(cameraIsRunning: false)
        calibration.cancel()
        #expect(!calibration.isPending)
        let startsAgain = calibration.cameraStarted()
        #expect(!startsAgain)
    }
}
