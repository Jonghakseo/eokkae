import AppKit
import AVFoundation
import PostureCore

/// The live camera thumbnail on a posture alert, sized to the camera's frame shape.
final class AlertCameraView: NSView {
    static let width: CGFloat = 200
    private static let cornerRadius: CGFloat = 8
    private static let placeholderAlpha: CGFloat = 0.25

    private let overlay = AlertLandmarkOverlay()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var heightConstraint: NSLayoutConstraint?
    private var frameSize = CGSize.zero

    init(aspectRatio: CGFloat) {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = Self.cornerRadius
        layer?.masksToBounds = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(Self.placeholderAlpha).cgColor
        layer?.addSublayer(overlay)
        translatesAutoresizingMaskIntoConstraints = false
        setContentHuggingPriority(.required, for: .horizontal)
        widthAnchor.constraint(equalToConstant: Self.width).isActive = true
        heightConstraint = heightAnchor.constraint(equalToConstant: Self.width * aspectRatio)
        heightConstraint?.isActive = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    var hasPreview: Bool {
        previewLayer != nil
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
        heightConstraint?.constant = (Self.width * size.height / size.width).rounded()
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
}
