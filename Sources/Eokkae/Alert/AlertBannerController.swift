import AppKit
import PostureCore

@MainActor
final class AlertBannerController {
    /// Launch argument that shows a sample turtle neck banner, then the praise for fixing it, for checking how they look.
    static let previewArgument = "--preview-alert"
    private static let previewAlert = MonitorAlert.posture([.headForward])
    private static let praiseDuration: TimeInterval = 2.5
    private static let sampleDuration: TimeInterval = 3
    private static let praiseSound = AlertSound.glass
    private static let goodPostureAdvice = "지금 자세 좋아요 · 이대로 유지하세요"

    private enum Preview {
        case off
        case alert
        case praise
        /// The banner as the settings just changed make it look.
        case sample
    }

    private let monitor: PostureMonitor
    private let panel: AlertBannerPanel
    private var state = AlertBannerState()
    private var snapshot: MonitorSnapshot?
    private var preview = Preview.off
    private var previewTimer: Timer?
    private var previewGhost: BodyLandmarks?
    private var praiseTimer: Timer?
    private var isFollowingFrames = false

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

    /// Applies how the banner looks from the settings: its size, and whether it carries the camera picture.
    /// A banner on screen changes at once; with none showing, a sample shows for a moment so the user sees
    /// what they picked.
    func applyBannerSettings() {
        panel.apply(monitor.settings.bannerSize.metrics)
        switch preview {
        case .sample: showSample()
        case .off where state.display == .hidden: showSample()
        default: present(state.display)
        }
    }

    private func showSample() {
        preview = .sample
        panel.show(.sample(monitor.settings.bannerSize), showsCamera: showsCamera)
        followFrames()
        previewTimer?.invalidate()
        previewTimer = Timer.scheduledInCommonModes(withTimeInterval: Self.sampleDuration, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.finishSample() }
        }
    }

    private func finishSample() {
        previewTimer = nil
        guard preview == .sample else { return }
        preview = .off
        previewGhost = nil
        panel.fadeOut { [weak self] in
            guard let self else { return }
            if state.display == .hidden { stopFollowingFrames() }
            update()
        }
    }

    /// The user's choice: the camera picture on the banner, or the posture icon in its place.
    private var showsCamera: Bool {
        monitor.settings.bannerShowsCamera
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
        case .sample:
            // A real alert takes over from the sample at once.
            guard snapshot?.alert != nil else { return }
            stopPreview()
            apply { $0.update(alert: snapshot?.alert, postureIsGood: postureIsGood) }
        }
    }

    private func apply(playsSound: Bool = true, _ change: (inout AlertBannerState) -> Void) {
        let previous = state.display
        change(&state)
        guard state.display != previous else { return }
        if state.display == .praise {
            startPraise(playsSound: playsSound)
        } else {
            cancelPraise()
            present(state.display)
        }
    }

    /// Puts what `display` says on screen, with the camera picture or without it as the settings say.
    /// A posture alert follows the live frames either way, for the line that says what to fix.
    private func present(_ display: AlertBannerDisplay) {
        switch display {
        case .hidden:
            stopFollowingFrames()
            panel.hide()
        case .alert(.posture(let issues)):
            panel.show(AlertText.text(for: .posture(issues)), showsCamera: showsCamera)
            followFrames()
        case .alert(let alert):
            panel.show(AlertText.text(for: alert), showsCamera: false)
            stopFollowingFrames()
        case .praise:
            panel.show(.praise, showsCamera: showsCamera, tint: .good)
            panel.setAdvice([])
            followFrames()
        }
    }

    private func startPraise(playsSound: Bool) {
        present(.praise)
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
            self?.stopFollowingFrames()
            // Catches up with an alert that started while the sample praise ignored the real posture.
            self?.update()
        }
    }

    private func cancelPraise() {
        praiseTimer?.invalidate()
        praiseTimer = nil
    }

    /// Follows the analysed frames for the advice line. With the camera picture on the banner, the camera also
    /// runs at preview speed and its picture is attached; without it the camera keeps its usual pace.
    private func followFrames() {
        if !isFollowingFrames {
            isFollowingFrames = true
            monitor.setFrameAnalysisHandler({ [weak self] analysis in self?.render(analysis) }, for: .alertBanner)
        }
        if showsCamera { attachPreviewIfNeeded() }
        monitor.setPreviewing(showsCamera, for: .alertBanner)
    }

    private func stopFollowingFrames() {
        guard isFollowingFrames else { return }
        isFollowingFrames = false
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
        let isPraising = state.display == .praise
        panel.setAdvice(isPraising ? [] : adviceLines(for: analysis))
        guard showsCamera else { return }
        attachPreviewIfNeeded()
        let resized = panel.camera.fit(to: analysis.frameSize)
        panel.camera.render(analysis, baseline: ghost(for: analysis), forceGood: isPraising)
        if resized { panel.refit() }
    }

    private func ghost(for analysis: FrameAnalysis) -> BodyLandmarks? {
        if let saved = monitor.settings.baselineLandmark { return analysis.isCameraShared ? nil : saved }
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
        if preview == .sample {
            stopPreview()
            panel.hide()
            stopFollowingFrames()
            return
        }
        stopPreview()
        apply { $0.dismiss() }
        monitor.snoozeAlert()
    }
}
