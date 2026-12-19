import AppKit
import PostureCore

@MainActor
final class AlertBannerController {
    /// Launch argument that shows a sample turtle neck banner, then the praise for fixing it, for checking how they look.
    static let previewArgument = "--preview-alert"
    private static let previewAlert = MonitorAlert.posture([.headForward])
    private static let praiseDuration: TimeInterval = 2.5
    private static let sizeSampleDuration: TimeInterval = 3
    private static let praiseSound = AlertSound.glass
    private static let goodPostureAdvice = "지금 자세 좋아요 · 이대로 유지하세요"

    private enum Preview {
        case off
        case alert
        case praise
        /// The banner at a newly picked size, with the live camera.
        case sizeSample
    }

    private let monitor: PostureMonitor
    private let panel: AlertBannerPanel
    private var state = AlertBannerState()
    private var snapshot: MonitorSnapshot?
    private var preview = Preview.off
    private var previewTimer: Timer?
    private var previewGhost: BodyLandmarks?
    private var praiseTimer: Timer?
    private var isWatchingCamera = false

    init(monitor: PostureMonitor) {
        self.monitor = monitor
        panel = AlertBannerPanel(metrics: monitor.settings.bannerSize.metrics)
        panel.onClick = { [weak self] in self?.clicked() }
        monitor.observe { [weak self] snapshot in
            self?.snapshot = snapshot
            self?.update()
        }
        monitor.observeJudgementReset { [weak self] in self?.state.judgementReset() }
    }

    /// Shows the turtle neck banner whatever the posture is, then praises it as if it had been fixed, silently.
    func showPreview(for duration: TimeInterval) {
        preview = .alert
        previewTimer?.invalidate()
        previewTimer = Timer.scheduledInCommonModes(withTimeInterval: duration, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.praisePreview() }
        }
        update()
    }

    /// Applies the banner size from the settings. A banner on screen changes size at once; with none showing,
    /// a sample shows for a moment so the user sees the size they picked.
    func applyBannerSize() {
        let size = monitor.settings.bannerSize
        panel.apply(size.metrics)
        switch preview {
        case .sizeSample: showSizeSample(size)
        case .off where state.display == .hidden: showSizeSample(size)
        default: break
        }
    }

    private func showSizeSample(_ size: BannerSize) {
        preview = .sizeSample
        panel.show(.sizeSample(size), showsCamera: true)
        startCamera()
        previewTimer?.invalidate()
        previewTimer = Timer.scheduledInCommonModes(withTimeInterval: Self.sizeSampleDuration, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.finishSizeSample() }
        }
    }

    private func finishSizeSample() {
        previewTimer = nil
        guard preview == .sizeSample else { return }
        preview = .off
        previewGhost = nil
        panel.fadeOut { [weak self] in
            guard let self else { return }
            if state.display == .hidden { stopCamera() }
            update()
        }
    }

    private var postureIsGood: Bool {
        guard case .posture(let sustained, _) = snapshot?.phase else { return false }
        return sustained.isEmpty
    }

    private func update() {
        switch preview {
        case .off: apply { $0.update(alert: snapshot?.alert, postureIsGood: postureIsGood) }
        case .alert: apply { $0.update(alert: Self.previewAlert, postureIsGood: false) }
        // The real posture must not cut the sample praise short.
        case .praise: break
        case .sizeSample:
            // A real alert takes over from the size sample at once.
            guard snapshot?.alert != nil else { return }
            stopPreview()
            apply { $0.update(alert: snapshot?.alert, postureIsGood: postureIsGood) }
        }
    }

    private func apply(playsSound: Bool = true, _ change: (inout AlertBannerState) -> Void) {
        let previous = state.display
        change(&state)
        guard state.display != previous else { return }
        switch state.display {
        case .hidden:
            cancelPraise()
            stopCamera()
            panel.hide()
        case .alert(let alert):
            cancelPraise()
            let showsCamera = if case .posture = alert { true } else { false }
            panel.show(AlertText.text(for: alert), showsCamera: showsCamera)
            if showsCamera {
                startCamera()
            } else {
                stopCamera()
            }
        case .praise:
            startPraise(playsSound: playsSound)
        }
    }

    private func startPraise(playsSound: Bool) {
        panel.show(.praise, showsCamera: true, tint: .good)
        panel.setAdvice([])
        startCamera()
        if playsSound, monitor.settings.alertSound != .off {
            SoundAlertController.play(Self.praiseSound)
        }
        praiseTimer?.invalidate()
        praiseTimer = Timer.scheduledInCommonModes(withTimeInterval: Self.praiseDuration, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.finishPraise() }
        }
    }

    private func finishPraise() {
        praiseTimer = nil
        guard state.display == .praise else { return }
        state.finishPraise()
        preview = .off
        previewGhost = nil
        panel.fadeOut { [weak self] in
            self?.stopCamera()
            // Catches up with an alert that started while the sample praise ignored the real posture.
            self?.update()
        }
    }

    private func cancelPraise() {
        praiseTimer?.invalidate()
        praiseTimer = nil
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
        let isPraising = state.display == .praise
        let resized = panel.camera.fit(to: analysis.frameSize)
        panel.camera.render(analysis, baseline: ghost(for: analysis), forceGood: isPraising)
        panel.setAdvice(isPraising ? [] : adviceLines(for: analysis))
        if resized { panel.refit() }
    }

    private func ghost(for analysis: FrameAnalysis) -> BodyLandmarks? {
        if let saved = monitor.settings.baselineLandmark { return analysis.isBaselineFrame ? saved : nil }
        // Calibrations made before poses were saved have no ghost. The preview borrows the first pose it sees
        // so the drawing can still be checked; it is never saved.
        guard preview != .off else { return nil }
        if previewGhost == nil { previewGhost = analysis.landmarks }
        return previewGhost
    }

    /// What is wrong right now, or a word of encouragement once it is fixed and the alert has yet to catch up.
    private func adviceLines(for analysis: FrameAnalysis) -> [String] {
        guard let deviations = analysis.deviations, monitor.settings.isCalibrated else { return [] }
        guard !analysis.instantIssues.isEmpty else { return [Self.goodPostureAdvice] }
        return PostureAdvice.lines(for: analysis.instantIssues, deviations: deviations, thresholds: analysis.thresholds)
    }

    private func praisePreview() {
        previewTimer = nil
        guard preview == .alert else { return }
        preview = .praise
        apply(playsSound: false) { $0.update(alert: nil, postureIsGood: true) }
        if state.display != .praise { preview = .off }
    }

    private func stopPreview() {
        previewTimer?.invalidate()
        previewTimer = nil
        previewGhost = nil
        preview = .off
    }

    private func clicked() {
        if preview == .sizeSample {
            stopPreview()
            panel.hide()
            stopCamera()
            return
        }
        stopPreview()
        apply { $0.dismiss() }
        monitor.snoozeAlert()
    }
}
