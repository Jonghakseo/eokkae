import AppKit
import PostureCore
@testable import Eokkae

/// The real alert banner, filled with the virtual camera frame and the analysis the app would make of it.
@MainActor
enum ScreenshotBanners {
    static let thresholds = MonitorSettings.defaultSensitivity.thresholds
    private static let metrics = BannerMetrics.large

    struct Frame {
        let image: CGImage
        let analysis: FrameAnalysis
    }

    /// The calibrated pose is the upright drawing.
    static var baseline: BodyLandmarks { VirtualCameraFrame(pose: .upright).landmarks }

    /// The picture and the analysis `PostureMonitor` would make of it, judged against the upright baseline
    /// by the app's own metrics and evaluator.
    static func frame(_ pose: VirtualCameraFrame.Pose) throws -> Frame {
        let drawing = VirtualCameraFrame(pose: pose)
        let landmarks = drawing.landmarks
        let baselineMetrics = try require(PostureMetrics(landmarks: baseline))
        let metrics = try require(PostureMetrics(landmarks: landmarks))
        let evaluator = PostureEvaluator(baseline: baselineMetrics, thresholds: thresholds)
        let analysis = FrameAnalysis(
            frameSize: VirtualCameraFrame.size,
            landmarks: landmarks,
            deviations: evaluator.deviations(of: metrics),
            thresholds: thresholds,
            instantIssues: evaluator.evaluate(metrics)
        )
        return Frame(image: try require(drawing.render()), analysis: analysis)
    }

    /// The turtle neck alert, as `AlertBannerController` shows it.
    static func alert(scale: CGFloat) throws -> CGImage {
        let frame = try frame(.turtle)
        let deviations = try require(frame.analysis.deviations)
        let panel = AlertBannerPanel(metrics: metrics)
        panel.prepare(AlertText.text(for: .posture(frame.analysis.instantIssues)), showsCamera: true)
        panel.camera.showStill(frame.image)
        panel.setAdvice(PostureAdvice.lines(for: frame.analysis.instantIssues, deviations: deviations, thresholds: thresholds))
        return try render(panel, frame: frame, forceGood: false, scale: scale)
    }

    /// The praise after the posture was fixed, as `AlertBannerController` shows it.
    static func praise(scale: CGFloat) throws -> CGImage {
        let frame = try frame(.upright)
        let panel = AlertBannerPanel(metrics: metrics)
        panel.prepare(.praise, showsCamera: true, tint: .good)
        panel.camera.showStill(frame.image)
        panel.setAdvice([])
        return try render(panel, frame: frame, forceGood: true, scale: scale)
    }

    private static func render(_ panel: AlertBannerPanel, frame: Frame, forceGood: Bool, scale: CGFloat) throws -> CGImage {
        let view = panel.contentView
        view.window?.setContentSize(panel.contentSize)
        view.layoutSubtreeIfNeeded()
        panel.camera.render(frame.analysis, baseline: baseline, forceGood: forceGood)
        return try require(OffscreenRenderer.layerImage(of: view, scale: scale))
    }
}

struct ScreenshotError: Error, CustomStringConvertible {
    let description: String
}

func require<T>(_ value: T?, _ what: String = #function, line: Int = #line) throws -> T {
    guard let value else { throw ScreenshotError(description: "missing \(what) at line \(line)") }
    return value
}
