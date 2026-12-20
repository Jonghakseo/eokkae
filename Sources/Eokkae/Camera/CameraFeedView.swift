import AppKit
import AVFoundation
import PostureCore

/// The camera picture with the pose drawn over it. The picture is the live preview, or a still for drawings
/// made off screen.
class CameraFeedView: NSView {
    let overlay: PoseOverlay
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var stillLayer: CALayer?
    /// What the overlay shows, kept so it can be drawn again when the view changes size.
    private var pose: Pose?

    private struct Pose {
        let analysis: FrameAnalysis
        let baseline: BodyLandmarks?
        let forceGood: Bool
    }

    init(issueColor: NSColor) {
        overlay = PoseOverlay(issueColor: issueColor)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.masksToBounds = true
        layer?.addSublayer(overlay)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    var hasPreview: Bool {
        previewLayer != nil
    }

    func attach(_ preview: AVCaptureVideoPreviewLayer) {
        guard preview !== previewLayer else { return }
        previewLayer?.removeFromSuperlayer()
        previewLayer = preview
        layer?.insertSublayer(preview, below: overlay)
        needsLayout = true
    }

    /// Shows a still picture, laid out as the camera's (mirrored) preview would be, in place of the live preview.
    /// The app never calls it; it lets the view be drawn off screen, e.g. for the App Store screenshots.
    func showStill(_ image: CGImage) {
        let still = stillLayer ?? CALayer()
        still.contents = image
        still.contentsGravity = .resizeAspect
        if stillLayer == nil {
            layer?.insertSublayer(still, below: overlay)
            stillLayer = still
        }
        needsLayout = true
    }

    func render(_ analysis: FrameAnalysis, baseline: BodyLandmarks?, forceGood: Bool = false) {
        pose = Pose(analysis: analysis, baseline: baseline, forceGood: forceGood)
        drawPose()
    }

    func clear() {
        pose = nil
        drawPose()
    }

    private func drawPose() {
        let mirrored = previewLayer?.connection?.isVideoMirrored ?? true
        guard let pose else {
            overlay.render(.empty(frameSize: .zero, thresholds: .standard), baseline: nil, mirrored: mirrored)
            return
        }
        overlay.render(pose.analysis, baseline: pose.baseline, mirrored: mirrored, forceGood: pose.forceGood)
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        previewLayer?.frame = bounds
        stillLayer?.frame = bounds
        overlay.frame = bounds
        CATransaction.commit()
        drawPose()
    }
}
