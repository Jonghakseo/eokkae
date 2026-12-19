import AppKit
import AVFoundation
import PostureCore

/// The live camera thumbnail on a posture alert, sized to the camera's frame shape at the banner size's width.
final class AlertCameraView: NSView {
    private static let placeholderAlpha: CGFloat = 0.25

    private let overlay = AlertLandmarkOverlay()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var metrics: BannerMetrics
    private var frameSize = CGSize.zero
    private lazy var widthConstraint = widthAnchor.constraint(equalToConstant: 0)
    private lazy var heightConstraint = heightAnchor.constraint(equalToConstant: 0)

    init(metrics: BannerMetrics) {
        self.metrics = metrics
        super.init(frame: .zero)
        wantsLayer = true
        layer?.masksToBounds = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(Self.placeholderAlpha).cgColor
        layer?.addSublayer(overlay)
        translatesAutoresizingMaskIntoConstraints = false
        setContentHuggingPriority(.required, for: .horizontal)
        NSLayoutConstraint.activate([widthConstraint, heightConstraint])
        apply(metrics)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    var hasPreview: Bool {
        previewLayer != nil
    }

    func apply(_ metrics: BannerMetrics) {
        self.metrics = metrics
        layer?.cornerRadius = metrics.cameraCornerRadius
        overlay.scale = metrics.overlayScale
        updateSize()
    }

    func attach(_ preview: AVCaptureVideoPreviewLayer) {
        previewLayer?.removeFromSuperlayer()
        previewLayer = preview
        layer?.insertSublayer(preview, below: overlay)
        needsLayout = true
    }

    /// Returns true when the thumbnail changed size, so the banner can refit.
    @discardableResult
    func fit(to size: CGSize) -> Bool {
        guard size != frameSize, size.width > 0, size.height > 0 else { return false }
        frameSize = size
        updateSize()
        return true
    }

    func render(_ analysis: FrameAnalysis, baseline: BodyLandmarks?, forceGood: Bool) {
        overlay.render(analysis, baseline: baseline, mirrored: previewLayer?.connection?.isVideoMirrored ?? true, forceGood: forceGood)
    }

    func clear() {
        overlay.render(.empty(frameSize: frameSize, thresholds: .standard), baseline: nil, mirrored: true)
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        previewLayer?.frame = bounds
        overlay.frame = bounds
        CATransaction.commit()
    }

    private func updateSize() {
        let size = metrics.cameraSize(for: frameSize)
        widthConstraint.constant = size.width
        heightConstraint.constant = size.height
    }
}
