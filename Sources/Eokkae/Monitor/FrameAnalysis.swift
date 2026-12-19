import CoreGraphics
import PostureCore

struct FrameDetection: Equatable {
    let landmarks: BodyLandmarks
    let metrics: PostureMetrics
}

struct FrameAnalysis: Equatable {
    var frameSize: CGSize
    var landmarks: BodyLandmarks?
    var deviations: PostureDeviations?
    var thresholds: PostureThresholds
    var instantIssues: Set<PostureIssue>
    /// Another app runs the camera: posture is not judged, and the saved pose, measured in Eokkae's own format,
    /// would be drawn in the wrong place.
    var isCameraShared = false

    static func empty(frameSize: CGSize, thresholds: PostureThresholds) -> FrameAnalysis {
        FrameAnalysis(frameSize: frameSize, landmarks: nil, deviations: nil, thresholds: thresholds, instantIssues: [])
    }
}
