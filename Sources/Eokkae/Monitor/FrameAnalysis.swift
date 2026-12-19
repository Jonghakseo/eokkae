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
    /// False while another app runs the camera in a format other than the baseline's: the saved pose, in that
    /// format's coordinates, would be drawn in the wrong place.
    var isBaselineFrame = true

    static func empty(frameSize: CGSize, thresholds: PostureThresholds) -> FrameAnalysis {
        FrameAnalysis(frameSize: frameSize, landmarks: nil, deviations: nil, thresholds: thresholds, instantIssues: [])
    }
}
