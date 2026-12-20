import AppKit
import PostureCore

/// The live camera thumbnail on a posture alert, sized to the camera's frame shape at the banner size's width.
final class AlertCameraView: CameraFeedView {
    private static let placeholderAlpha: CGFloat = 0.25

    private var metrics: BannerMetrics
    private var frameSize = CGSize.zero
    private lazy var widthConstraint = widthAnchor.constraint(equalToConstant: 0)
    private lazy var heightConstraint = heightAnchor.constraint(equalToConstant: 0)

    init(metrics: BannerMetrics) {
        self.metrics = metrics
        // Red stands out from the orange banner around the thumbnail.
        super.init(issueColor: .systemRed)
        layer?.backgroundColor = NSColor.black.withAlphaComponent(Self.placeholderAlpha).cgColor
        translatesAutoresizingMaskIntoConstraints = false
        setContentHuggingPriority(.required, for: .horizontal)
        NSLayoutConstraint.activate([widthConstraint, heightConstraint])
        apply(metrics)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func apply(_ metrics: BannerMetrics) {
        self.metrics = metrics
        layer?.cornerRadius = metrics.cameraCornerRadius
        overlay.scale = metrics.overlayScale
        updateSize()
    }

    override func showStill(_ image: CGImage) {
        super.showStill(image)
        fit(to: CGSize(width: image.width, height: image.height))
    }

    /// Returns true when the thumbnail changed size, so the banner can refit.
    @discardableResult
    func fit(to size: CGSize) -> Bool {
        guard size != frameSize, size.width > 0, size.height > 0 else { return false }
        frameSize = size
        updateSize()
        return true
    }

    private func updateSize() {
        let size = metrics.cameraSize(for: frameSize)
        widthConstraint.constant = size.width
        heightConstraint.constant = size.height
    }
}
