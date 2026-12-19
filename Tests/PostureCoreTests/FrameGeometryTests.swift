import CoreGraphics
import Testing
@testable import PostureCore

struct FrameGeometryTests {
    /// A pose in sensor pixels, with a tilted head and shoulders so every ratio is non-trivial.
    private let sensorPose: [CGPoint] = [
        CGPoint(x: 1500, y: 1100), // left shoulder
        CGPoint(x: 2500, y: 1160), // right shoulder
        CGPoint(x: 2010, y: 1700), // nose
        CGPoint(x: 1890, y: 1830), // left eye
        CGPoint(x: 2110, y: 1810), // right eye
        CGPoint(x: 1760, y: 1760), // left ear
        CGPoint(x: 2250, y: 1740), // right ear
    ]

    /// A camera format is a crop of the sensor scaled to its output size; landmarks come normalised to it.
    private func landmarks(inCrop crop: CGRect) -> BodyLandmarks {
        let points = sensorPose.map { CGPoint(x: ($0.x - crop.minX) / crop.width, y: ($0.y - crop.minY) / crop.height) }
        return BodyLandmarks(
            leftShoulder: points[0], rightShoulder: points[1], nose: points[2],
            leftEye: points[3], rightEye: points[4], leftEar: points[5], rightEar: points[6]
        )
    }

    // A portrait centre crop (the reference) and two other formats showing different parts of the sensor.
    // Pixels are square, so each crop has the shape of its output size.
    private let portraitCrop = CGRect(x: 875, y: 0, width: 3024.0 * 1328.0 / 1760.0, height: 3024)
    private let portraitSize = CGSize(width: 1328, height: 1760)
    private let wideCrop = CGRect(x: 0, y: 378, width: 4032, height: 2268)
    private let wideSize = CGSize(width: 1280, height: 720)
    private let squareCrop = CGRect(x: 600, y: 200, width: 2700, height: 2700)
    private let squareSize = CGSize(width: 1552, height: 1552)

    private func expectSameRatios(_ first: PostureMetrics, _ second: PostureMetrics, tolerance: Double = 1e-9) throws {
        #expect(abs(first.shoulderTilt - second.shoulderTilt) < tolerance)
        #expect(abs(try #require(first.headHeight) - (try #require(second.headHeight))) < tolerance)
        #expect(abs(try #require(first.headTilt) - (try #require(second.headTilt))) < tolerance)
        #expect(abs(try #require(first.headScale) - (try #require(second.headScale))) < tolerance)
        #expect(abs(try #require(first.earLift) - (try #require(second.earLift))) < tolerance)
    }

    @Test func reprojectedFramesOfAnyFormatMeasureLikeTheReference() throws {
        let reference = try #require(PostureMetrics(landmarks: landmarks(inCrop: portraitCrop)))
        for (crop, size) in [(wideCrop, wideSize), (squareCrop, squareSize)] {
            let actual = FrameGeometry.reprojected(landmarks(inCrop: crop), from: size, to: portraitSize)
            try expectSameRatios(try #require(PostureMetrics(landmarks: actual)), reference)
        }
    }

    @Test func withoutReprojectionAWideFrameMeasuresDifferently() throws {
        let reference = try #require(PostureMetrics(landmarks: landmarks(inCrop: portraitCrop)))
        let raw = try #require(PostureMetrics(landmarks: landmarks(inCrop: wideCrop)))
        // The head height comes out far off in the wrong aspect ratio: the case the reprojection fixes.
        #expect(abs(try #require(raw.headHeight) - (try #require(reference.headHeight))) > 0.1)
    }

    @Test func sameShapeIsLeftUntouched() {
        let original = landmarks(inCrop: portraitCrop)
        #expect(FrameGeometry.reprojected(original, from: portraitSize, to: portraitSize) == original)
        #expect(FrameGeometry.reprojected(original, from: CGSize(width: 664, height: 880), to: portraitSize) == original)
    }

    @Test func degenerateSizesAreLeftUntouched() {
        let original = landmarks(inCrop: portraitCrop)
        #expect(FrameGeometry.reprojected(original, from: .zero, to: portraitSize) == original)
        #expect(FrameGeometry.reprojected(original, from: wideSize, to: .zero) == original)
    }

    @Test func shoulderWidthIsComparedOnlyInFramesOfTheBaselineSize() {
        #expect(FrameGeometry.isScaleComparable(frameSize: portraitSize, baselineFrameSize: portraitSize, referenceSize: portraitSize))
        #expect(!FrameGeometry.isScaleComparable(frameSize: wideSize, baselineFrameSize: portraitSize, referenceSize: portraitSize))
        // A baseline saved while a call ran in the wide format compares in that format only.
        #expect(FrameGeometry.isScaleComparable(frameSize: wideSize, baselineFrameSize: wideSize, referenceSize: portraitSize))
        #expect(!FrameGeometry.isScaleComparable(frameSize: portraitSize, baselineFrameSize: wideSize, referenceSize: portraitSize))
    }

    @Test func legacyBaselinesCountAsTakenInTheReferenceFormat() {
        #expect(FrameGeometry.isScaleComparable(frameSize: portraitSize, baselineFrameSize: nil, referenceSize: portraitSize))
        #expect(!FrameGeometry.isScaleComparable(frameSize: wideSize, baselineFrameSize: nil, referenceSize: portraitSize))
    }
}
