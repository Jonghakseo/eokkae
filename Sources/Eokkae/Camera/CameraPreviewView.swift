import AppKit
import AVFoundation
import PostureCore

final class CameraPreviewView: NSView {
    private static let readoutHeight = CameraWindowSizing.readoutHeight
    private static let readoutInset: CGFloat = 14
    private static let buttonMargin: CGFloat = 12
    private static let calibrateTitle = "보정"
    private static let calibratingTitle = "보정 중…"
    private static let pendingTitle = "보정 대기 중…"

    var onCalibrate: (() -> Void)?

    private let previewLayer: AVCaptureVideoPreviewLayer
    private let overlay = LandmarkOverlay()
    private let readout = MetricsReadoutView()
    private let calibrateButton = VideoOverlayButton(title: calibrateTitle)
    private let guide = CalibrationGuideView()

    init(previewLayer: AVCaptureVideoPreviewLayer) {
        self.previewLayer = previewLayer
        super.init(frame: .zero)
        wantsLayer = true
        addLayers()
        configureCalibrateButton()
    }

    private func addLayers() {
        layer?.addSublayer(previewLayer)
        layer?.addSublayer(overlay)
        addSubview(readout)
    }

    private func configureCalibrateButton() {
        calibrateButton.onPress = { [weak self] in self?.onCalibrate?() }
        addSubview(calibrateButton)
        guide.isHidden = true
        addSubview(guide)
    }

    func setNeedsCalibration(_ needsCalibration: Bool) {
        guide.isHidden = !needsCalibration
        needsLayout = true
    }

    /// `isPending` means calibration was asked for and waits for the camera, e.g. for the permission prompt.
    func setCalibrating(_ isCalibrating: Bool, isPending: Bool) {
        calibrateButton.title = isCalibrating ? Self.calibratingTitle : isPending ? Self.pendingTitle : Self.calibrateTitle
        calibrateButton.isEnabled = !isCalibrating && !isPending
        needsLayout = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
    }

    override func layout() {
        super.layout()
        let readoutFrame = NSRect(x: 0, y: 0, width: bounds.width, height: Self.readoutHeight)
        readout.frame = readoutFrame.insetBy(dx: Self.readoutInset, dy: Self.readoutInset)
        let videoFrame = NSRect(x: 0, y: Self.readoutHeight, width: bounds.width, height: bounds.height - Self.readoutHeight)
        let buttonSize = calibrateButton.fittingSize
        calibrateButton.frame = NSRect(
            x: videoFrame.maxX - Self.buttonMargin - buttonSize.width,
            y: videoFrame.maxY - Self.buttonMargin - buttonSize.height,
            width: buttonSize.width,
            height: buttonSize.height
        )
        let guideSize = guide.fittingSize(forWidth: max(0, calibrateButton.frame.minX - Self.buttonMargin * 2))
        guide.frame = NSRect(
            x: videoFrame.minX + Self.buttonMargin,
            y: videoFrame.maxY - Self.buttonMargin - guideSize.height,
            width: guideSize.width,
            height: guideSize.height
        )
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        previewLayer.frame = videoFrame
        overlay.frame = videoFrame
        CATransaction.commit()
    }

    func render(_ analysis: FrameAnalysis) {
        overlay.render(analysis, mirrored: previewLayer.connection?.isVideoMirrored ?? false)
        readout.render(rows: MetricsText.rows(for: analysis), issuesLine: MetricsText.issuesLine(for: analysis))
    }
}
