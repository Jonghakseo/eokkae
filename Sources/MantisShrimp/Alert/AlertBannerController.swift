import AppKit
import PostureCore

@MainActor
final class AlertBannerController {
    /// Launch argument that shows a sample turtle neck banner, for checking how it looks.
    static let previewArgument = "--preview-alert"
    private static let previewAlert = MonitorAlert.posture([.headForward])

    private let monitor: PostureMonitor
    private let panel = AlertBannerPanel()
    private var snapshotAlert: MonitorAlert?
    private var isPreviewing = false
    private var previewTimer: Timer?
    private var previewGhost: BodyLandmarks?
    private var isWatchingCamera = false

    init(monitor: PostureMonitor) {
        self.monitor = monitor
        panel.onClick = { [weak self] in self?.clicked() }
        monitor.observe { [weak self] snapshot in
            self?.snapshotAlert = snapshot.alert
            self?.update()
        }
    }

    /// Shows the turtle neck banner whatever the posture is, silently, then goes back to normal.
    func showPreview(for duration: TimeInterval) {
        isPreviewing = true
        previewTimer?.invalidate()
        previewTimer = Timer.scheduledTimer(withTimeInterval: duration, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.endPreview() }
        }
        update()
    }

    private var currentAlert: MonitorAlert? {
        isPreviewing ? Self.previewAlert : snapshotAlert
    }

    private func update() {
        guard let alert = currentAlert else {
            stopCamera()
            panel.hide()
            return
        }
        let showsCamera = if case .posture = alert { true } else { false }
        panel.show(AlertText.text(for: alert), showsCamera: showsCamera)
        if showsCamera {
            startCamera()
        } else {
            stopCamera()
        }
    }

    private func startCamera() {
        guard !isWatchingCamera else { return }
        isWatchingCamera = true
        attachPreviewIfNeeded()
        monitor.setFrameAnalysisHandler({ [weak self] analysis in self?.render(analysis) }, for: .alertBanner)
        monitor.setPreviewing(true, for: .alertBanner)
    }

    private func stopCamera() {
        guard isWatchingCamera else { return }
        isWatchingCamera = false
        monitor.setPreviewing(false, for: .alertBanner)
        monitor.setFrameAnalysisHandler(nil, for: .alertBanner)
        panel.camera.clear()
        panel.setAdvice([])
    }

    private func attachPreviewIfNeeded() {
        guard !panel.camera.hasPreview, let layer = monitor.makeAdditionalPreviewLayer() else { return }
        panel.camera.attach(layer)
    }

    private func render(_ analysis: FrameAnalysis) {
        attachPreviewIfNeeded()
        let resized = panel.camera.fit(to: analysis.frameSize)
        panel.camera.render(analysis, baseline: ghost(for: analysis))
        panel.setAdvice(adviceLines(for: analysis))
        if resized { panel.refit() }
    }

    private func ghost(for analysis: FrameAnalysis) -> BodyLandmarks? {
        if let saved = monitor.settings.baselineLandmark { return saved }
        // Calibrations made before poses were saved have no ghost. The preview borrows the first pose it sees
        // so the drawing can still be checked; it is never saved.
        guard isPreviewing else { return nil }
        if previewGhost == nil { previewGhost = analysis.landmarks }
        return previewGhost
    }

    private func adviceLines(for analysis: FrameAnalysis) -> [String] {
        guard let deviations = analysis.deviations, monitor.settings.isCalibrated else { return [] }
        return PostureAdvice.lines(for: analysis.instantIssues, deviations: deviations, thresholds: analysis.thresholds)
    }

    private func endPreview() {
        previewTimer?.invalidate()
        previewTimer = nil
        previewGhost = nil
        guard isPreviewing else { return }
        isPreviewing = false
        update()
    }

    private func clicked() {
        endPreview()
        monitor.snoozeAlert()
    }
}
