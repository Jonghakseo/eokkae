import CoreGraphics
import Foundation
import Testing
@testable import PostureCore

struct MonitorSettingsTests {
    private let metrics = PostureMetrics(shoulderTilt: 0.01, shoulderWidth: 0.4)
    private let landmarks = BodyLandmarks(
        leftShoulder: CGPoint(x: 0.3, y: 0.2),
        rightShoulder: CGPoint(x: 0.7, y: 0.21),
        nose: CGPoint(x: 0.5, y: 0.6),
        leftEye: CGPoint(x: 0.47, y: 0.65),
        rightEye: CGPoint(x: 0.53, y: 0.65),
        rightEar: CGPoint(x: 0.58, y: 0.62)
    )

    @Test func keepsOneBaselinePerCameraView() {
        var settings = MonitorSettings(cameraFraming: .portrait)
        settings.baseline = metrics
        settings.cameraFraming = .landscape
        #expect(settings.baseline == nil)
        settings.cameraFraming = .portrait
        #expect(settings.baseline == metrics)
    }

    @Test func roundTripsThroughJSON() throws {
        var settings = MonitorSettings(sensitivity: .high, alertDelay: .fiveMinutes, cameraFraming: .landscape, alertSound: .glass, bannerSize: .small)
        settings.baseline = metrics
        settings.baselineLandmark = landmarks
        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(MonitorSettings.self, from: data)
        #expect(decoded == settings)
    }

    @Test func decodesLegacySingleBaseline() throws {
        let legacy = Data(#"{"sensitivity":"low","baseline":{"shoulderTilt":0.01,"shoulderWidth":0.4}}"#.utf8)
        let decoded = try JSONDecoder().decode(MonitorSettings.self, from: legacy)
        #expect(decoded.cameraFraming == .portrait)
        #expect(decoded.baseline == metrics)
        #expect(decoded.sensitivity == .low)
        #expect(decoded.alertDelay == .oneMinute)
        #expect(decoded.alertSound == MonitorSettings.defaultAlertSound)
        #expect(decoded.bannerSize == MonitorSettings.defaultBannerSize)
    }

    @Test func keepsOneBaselinePosePerCameraView() {
        var settings = MonitorSettings(cameraFraming: .portrait)
        settings.baselineLandmark = landmarks
        settings.cameraFraming = .landscape
        #expect(settings.baselineLandmark == nil)
        settings.cameraFraming = .portrait
        #expect(settings.baselineLandmark == landmarks)
    }

    @Test func decodesSettingsSavedBeforeBaselinePoses() throws {
        let saved = Data(#"{"alertDelay":"1m","sensitivity":"medium","baselines":["portrait",{"shoulderTilt":0.01,"shoulderWidth":0.4}],"alertSound":"Funk","cameraFraming":"portrait"}"#.utf8)
        let decoded = try JSONDecoder().decode(MonitorSettings.self, from: saved)
        #expect(decoded.baseline == metrics)
        #expect(decoded.isCalibrated)
        #expect(decoded.baselineLandmarks.isEmpty)
        #expect(decoded.baselineLandmark == nil)
        #expect(decoded.bannerSize == .medium)
    }

    @Test func keepsTheBaselineFrameSizePerCameraViewAndRoundTrips() throws {
        var settings = MonitorSettings(cameraFraming: .portrait)
        settings.baselineFrameSize = CGSize(width: 1280, height: 720)
        settings.cameraFraming = .landscape
        #expect(settings.baselineFrameSize == nil)
        settings.cameraFraming = .portrait
        let decoded = try JSONDecoder().decode(MonitorSettings.self, from: JSONEncoder().encode(settings))
        #expect(decoded.baselineFrameSize == CGSize(width: 1280, height: 720))
        #expect(decoded == settings)
    }

    @Test func settingsSavedBeforeFrameSizesHaveNone() throws {
        let saved = Data(#"{"alertDelay":"1m","sensitivity":"medium","baselines":["portrait",{"shoulderTilt":0.01,"shoulderWidth":0.4}],"cameraFraming":"portrait"}"#.utf8)
        let decoded = try JSONDecoder().decode(MonitorSettings.self, from: saved)
        #expect(decoded.baselineFrameSizes.isEmpty)
        #expect(decoded.isCalibrated)
    }
}

