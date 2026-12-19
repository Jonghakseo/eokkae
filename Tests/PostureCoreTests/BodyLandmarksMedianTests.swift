import CoreGraphics
import Testing
@testable import PostureCore

struct BodyLandmarksMedianTests {
    private func landmarks(_ offset: CGFloat, nose: Bool = true) -> BodyLandmarks {
        BodyLandmarks(
            leftShoulder: CGPoint(x: 0.3 + offset, y: 0.2),
            rightShoulder: CGPoint(x: 0.7, y: 0.2 + offset),
            nose: nose ? CGPoint(x: 0.5, y: 0.6 + offset) : nil
        )
    }

    @Test func emptySamplesHaveNoMedian() {
        #expect(BodyLandmarks.median(of: []) == nil)
    }

    @Test func takesThePerPointMedianIgnoringOutliers() throws {
        let median = try #require(BodyLandmarks.median(of: [landmarks(0), landmarks(0.5), landmarks(0.02)]))
        #expect(abs(median.leftShoulder.x - 0.32) < 1e-9)
        #expect(abs(median.rightShoulder.y - 0.22) < 1e-9)
        #expect(abs((median.nose?.y ?? 0) - 0.62) < 1e-9)
        #expect(median.leftEar == nil)
    }

    @Test func optionalPointUsesOnlyFramesThatSawIt() throws {
        let median = try #require(BodyLandmarks.median(of: [landmarks(0, nose: false), landmarks(0.1), landmarks(0.3)]))
        #expect(abs((median.nose?.y ?? 0) - 0.8) < 1e-9)
    }

    @Test func calibratorReturnsMedianLandmarksWithTheMetrics() throws {
        var calibrator = MetricsCalibrator(duration: 1, minimumSamples: 3)
        calibrator.start(at: 0)
        let metrics = PostureMetrics(shoulderTilt: 0, shoulderWidth: 0.4)
        #expect(calibrator.add(metrics, landmarks: landmarks(0), at: 0) == nil)
        #expect(calibrator.add(metrics, landmarks: landmarks(0.5), at: 0.5) == nil)
        let finished = calibrator.add(metrics, landmarks: landmarks(0.02), at: 1)
        let result = try #require(finished)
        #expect(result.metrics == metrics)
        #expect(abs((result.landmarks?.leftShoulder.x ?? 0) - 0.32) < 1e-9)
    }

    @Test func calibratorWithoutLandmarksReturnsNone() throws {
        var calibrator = MetricsCalibrator(duration: 0, minimumSamples: 1)
        calibrator.start(at: 0)
        let finished = calibrator.add(PostureMetrics(shoulderTilt: 0, shoulderWidth: 0.4), landmarks: nil, at: 0)
        let result = try #require(finished)
        #expect(result.landmarks == nil)
    }
}
