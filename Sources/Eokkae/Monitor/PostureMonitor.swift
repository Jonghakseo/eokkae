import AVFoundation
import CoreVideo
import Foundation
import PostureCore

@MainActor
final class PostureMonitor {
    private(set) var snapshot: MonitorSnapshot {
        didSet { if snapshot != oldValue { observers.forEach { $0(snapshot) } } }
    }

    private(set) var settings: MonitorSettings {
        didSet {
            settingsStore.save(settings)
            evaluator = PostureEvaluator(settings: settings)
            if settings != oldValue { settingsObservers.forEach { $0(settings) } }
        }
    }

    private(set) var isRunning = false

    private var observers: [(MonitorSnapshot) -> Void] = []
    private var settingsObservers: [(MonitorSettings) -> Void] = []
    private var judgementResetObservers: [() -> Void] = []
    private var startTask: Task<Void, Never>?
    /// Bumped by every start and pause, so a start that `pause()` gave up on knows it is stale.
    private var startGeneration = 0
    private var frameAnalysisHandlers: [PreviewClient: (FrameAnalysis) -> Void] = [:]
    private let settingsStore: SettingsStore
    private let recorder: PostureRecorder
    private let camera: CameraFrameSource
    private nonisolated let analyzer = FrameAnalyzer(interval: CameraMode.active.profile.analysisInterval)
    private var evaluator: PostureEvaluator
    private var sustained = SustainedIssueDetector(onsetDelay: MonitorTiming.Detection.onsetDelay, releaseDelay: MonitorTiming.Detection.releaseDelay)
    private var calibrator = MetricsCalibrator(duration: MonitorTiming.Camera.calibrationDuration)
    private var deferredCalibration = DeferredCalibration()
    /// The name of the preset the calibration under way makes, nil when it replaces the selected one.
    private var newPresetName: String?
    /// Another app runs the camera in a format of its choosing, so posture is not judged until it is done.
    private var isCameraShared = false
    private var alerts: AlertCenter
    private var presence = PresenceTracker()
    private var detectionHold = LastValueHold<FrameDetection>(duration: MonitorTiming.Detection.hold)
    private var previewClients: Set<PreviewClient> = []
    private var isLowPower = false
    private var suspendedWhileRunning = false
    private(set) var cameraMode = CameraMode.active {
        didSet {
            guard cameraMode != oldValue else { return }
            camera.setMode(cameraMode)
            analyzer.interval = cameraMode.profile.analysisInterval
        }
    }

    init(settingsStore: SettingsStore, recorder: PostureRecorder) {
        self.settingsStore = settingsStore
        self.recorder = recorder
        let settings = settingsStore.load()
        self.settings = settings
        self.camera = CameraFrameSource(framing: settings.cameraFraming)
        self.evaluator = PostureEvaluator(settings: settings)
        self.alerts = AlertCenter(alertDelay: settings.alertDelay)
        self.snapshot = MonitorSnapshot(phase: .paused, isCalibrated: settings.isCalibrated)
        camera.onFrame = { [weak self] buffer, isShared in self?.process(buffer, isCameraShared: isShared) }
    }

    func observe(_ observer: @escaping (MonitorSnapshot) -> Void) {
        observers.append(observer)
        observer(snapshot)
    }

    /// Called with the settings now and after every change, whoever made it (a calibration saves a baseline too).
    func observeSettings(_ observer: @escaping (MonitorSettings) -> Void) {
        settingsObservers.append(observer)
        observer(settings)
    }

    /// Called when a settings change resets the posture judgement, before the next snapshot.
    func observeJudgementReset(_ observer: @escaping () -> Void) {
        judgementResetObservers.append(observer)
    }

    /// Starting twice at once (e.g. Calibrate while the camera permission prompt is up) is ignored.
    func start() {
        guard !isRunning, startTask == nil else { return }
        startGeneration += 1
        let generation = startGeneration
        defer { publish(phase: CameraFrameSource.isAwaitingPermission ? .awaitingCameraPermission : snapshot.phase) }
        startTask = Task {
            let result: Result<Void, Error>
            do {
                try await camera.start()
                result = .success(())
            } catch {
                result = .failure(error)
            }
            guard generation == startGeneration else {
                // `pause()` gave up on this start. Switch the camera back off only if no newer start wants it.
                if case .success = result, !isRunning, startTask == nil { camera.stop() }
                return
            }
            startTask = nil
            finishStart(with: result)
        }
    }

    private func finishStart(with result: Result<Void, Error>) {
        switch result {
        case .success:
            isRunning = true
            suspendedWhileRunning = false
            if deferredCalibration.cameraStarted() { calibrator.start(at: now) }
            publish(phase: .personNotVisible)
        case .failure(CameraFrameSource.CameraError.accessDenied):
            cancelCalibration()
            publish(phase: .cameraPermissionDenied)
        case .failure:
            cancelCalibration()
            publish(phase: .cameraUnavailable)
        }
    }

    func pause() {
        startGeneration += 1
        startTask = nil
        camera.stop()
        isRunning = false
        cancelCalibration()
        resetTrackers()
        isCameraShared = false
        recorder.flush()
        publish(phase: .paused)
    }

    func suspend() {
        guard isRunning else { return }
        pause()
        suspendedWhileRunning = true
    }

    func resume() {
        guard suspendedWhileRunning else { return }
        start()
    }

    func shutDown() {
        recorder.flush()
    }

    /// Before the camera runs (e.g. while the permission prompt is up) the calibration waits for it,
    /// so the five seconds are not spent on a camera that shows nothing yet.
    /// The result replaces the selected preset, or with a name becomes a new one once it is measured.
    func calibrate(asNewPreset name: String? = nil) {
        newPresetName = name
        // While another app has the camera the baseline would be measured in its format: wait until it is done.
        if deferredCalibration.request(cameraIsRunning: isRunning && !isCameraShared) {
            calibrator.start(at: now)
            return
        }
        start()
        publish(phase: snapshot.phase)
    }

    private func cancelCalibration() {
        calibrator.cancel()
        deferredCalibration.cancel()
        newPresetName = nil
    }

    func selectPreset(_ id: UUID) {
        updatePresets { $0.select(id) }
    }

    func renamePreset(_ id: UUID, to name: String) {
        updatePresets { $0.rename(id, to: name) }
    }

    func removePreset(_ id: UUID) {
        updatePresets { $0.remove(id) }
    }

    /// When another preset takes over, what was seen against the old one no longer counts.
    private func updatePresets(_ change: (inout PosturePresets) -> Void) {
        let previous = settings.presets.selected?.id
        change(&settings.presets)
        guard settings.presets.selected?.id != previous else { return }
        alerts.resetPosture()
        if case .posture = snapshot.alert { snapshot.alert = nil }
        resetJudgement()
    }

    func setSensitivity(_ sensitivity: Sensitivity) {
        settings.sensitivity = sensitivity
        resetJudgement()
    }

    func setAlertDelay(_ delay: AlertDelay) {
        guard delay != settings.alertDelay else { return }
        settings.alertDelay = delay
        alerts.rebuildPosture(for: delay)
        if case .posture = snapshot.alert { snapshot.alert = nil }
    }

    func setAlertSound(_ sound: AlertSound) {
        settings.alertSound = sound
    }

    func setBannerSize(_ size: BannerSize) {
        settings.bannerSize = size
    }

    func setBannerShowsCamera(_ showsCamera: Bool) {
        settings.bannerShowsCamera = showsCamera
    }

    func setWindowShowsCamera(_ showsCamera: Bool) {
        settings.windowShowsCamera = showsCamera
    }

    func setCameraFraming(_ framing: CameraFraming) {
        guard framing != settings.cameraFraming else { return }
        settings.cameraFraming = framing
        resetJudgement()
        camera.setFraming(framing)
        publish(phase: snapshot.phase)
    }

    func setPreviewing(_ previewing: Bool, for client: PreviewClient) {
        if previewing {
            previewClients.insert(client)
        } else {
            previewClients.remove(client)
        }
        updateCameraMode(at: now)
    }

    /// Live analysis of every analysed frame, for screens that draw the camera. Pass nil to stop.
    func setFrameAnalysisHandler(_ handler: ((FrameAnalysis) -> Void)?, for client: PreviewClient) {
        frameAnalysisHandlers[client] = handler
    }

    func setLowPowerMode(_ enabled: Bool) {
        isLowPower = enabled
        updateCameraMode(at: now)
    }

    func makePreviewLayer() -> AVCaptureVideoPreviewLayer {
        camera.preview()
    }

    /// A second, independent layer on the same camera session, for showing video in two places at once.
    /// Nil until the camera has been set up, because a layer made earlier would miss its mirroring setup.
    func makeAdditionalPreviewLayer() -> AVCaptureVideoPreviewLayer? {
        camera.makeAdditionalPreviewLayer()
    }

    func snoozeAlert() {
        guard let alert = snapshot.alert else { return }
        alerts.snooze(alert, at: now)
        snapshot.alert = nil
    }

    private func resetJudgement() {
        sustained.reset()
        judgementResetObservers.forEach { $0() }
    }

    private var now: TimeInterval {
        ProcessInfo.processInfo.systemUptime
    }

    nonisolated private func process(_ buffer: CVPixelBuffer, isCameraShared: Bool) {
        guard let frame = analyzer.analyze(buffer) else { return }
        Task { @MainActor in self.handle(frame.detection, frameSize: frame.frameSize, isCameraShared: isCameraShared) }
    }

    private func handle(_ fresh: FrameDetection?, frameSize: CGSize, isCameraShared shared: Bool) {
        guard isRunning else { return }
        let time = now
        updateCameraSharing(shared, at: time)
        let detection = detectionHold.update(fresh, at: time)
        trackPresence(detection != nil, at: time)
        guard let detection else {
            resetPostureTrackingIfAwayLong(at: time)
            recordUnmeasured(phase: .personNotVisible)
            publishFrameAnalysis(.empty(frameSize: frameSize, thresholds: evaluator.thresholds))
            return
        }
        if isCameraShared {
            recordUnmeasured(phase: .cameraShared)
            publishFrameAnalysis(FrameAnalysis(
                frameSize: frameSize,
                landmarks: detection.landmarks,
                deviations: nil,
                thresholds: evaluator.thresholds,
                instantIssues: [],
                isCameraShared: true
            ))
            return
        }
        let metrics = detection.metrics
        let instantIssues = evaluator.evaluate(metrics)
        publishFrameAnalysis(FrameAnalysis(
            frameSize: frameSize,
            landmarks: detection.landmarks,
            deviations: evaluator.deviations(of: metrics),
            thresholds: evaluator.thresholds,
            instantIssues: instantIssues
        ))
        if calibrator.isRunning, !finishCalibration(with: detection, at: time) {
            recordUnmeasured(phase: .calibrating)
            return
        }
        // Without the user's own baseline every judgement would be a guess, so nothing is evaluated yet.
        guard settings.isCalibrated else {
            recordUnmeasured(phase: .awaitingCalibration)
            return
        }
        let issues = sustained.update(instantIssues, at: time)
        recorder.record(.measured(issues))
        alerts.updatePosture(hasIssues: !issues.isEmpty, at: time)
        publish(phase: .posture(sustained: issues, instant: instantIssues))
    }

    /// In another app's format the numbers cannot be compared with the baseline (off by about the alert
    /// thresholds in measurements), so judging stops: no posture alert, and a running calibration waits.
    private func updateCameraSharing(_ shared: Bool, at time: TimeInterval) {
        guard shared != isCameraShared else { return }
        isCameraShared = shared
        if shared {
            sustained.reset()
            alerts.resetPosture()
            if calibrator.isRunning {
                calibrator.cancel()
                _ = deferredCalibration.request(cameraIsRunning: false)
            }
        } else if deferredCalibration.cameraStarted() {
            calibrator.start(at: time)
        }
    }

    private func publishFrameAnalysis(_ analysis: FrameAnalysis) {
        frameAnalysisHandlers.values.forEach { $0(analysis) }
    }

    private func recordUnmeasured(phase: MonitorPhase) {
        recorder.record(phase == .personNotVisible ? .absent : .unmeasured)
        publish(phase: phase)
    }

    private func resetPostureTrackingIfAwayLong(at time: TimeInterval) {
        guard let absence = presence.state.absence(at: time), absence >= MonitorTiming.Camera.resetAfterAbsence else { return }
        sustained.reset()
        alerts.resetPosture()
    }

    private func trackPresence(_ isPresent: Bool, at time: TimeInterval) {
        presence.update(isPresent: isPresent, at: time)
        alerts.updateSitting(duration: presence.state.sittingDuration, at: time)
        snapshot.sittingMinutes = presence.state.sittingMinutes
        updateCameraMode(at: time)
    }

    private func updateCameraMode(at time: TimeInterval) {
        cameraMode = CameraMode.resolve(
            isWindowShowingCamera: previewClients.contains(.appWindow),
            isBannerShowing: previewClients.contains(.alertBanner),
            isLowPower: isLowPower,
            absentFor: presence.state.absence(at: time)
        )
    }

    private func finishCalibration(with detection: FrameDetection, at time: TimeInterval) -> Bool {
        guard let result = calibrator.add(detection.metrics, landmarks: detection.landmarks, at: time) else { return false }
        settings.presets.save(result, asNew: newPresetName)
        newPresetName = nil
        sustained.reset()
        return true
    }

    private func resetTrackers() {
        sustained.reset()
        alerts.reset()
        presence.reset()
        detectionHold.reset()
    }

    private func publish(phase: MonitorPhase) {
        snapshot = MonitorSnapshot(
            phase: phase,
            isCalibrated: settings.isCalibrated,
            alert: currentAlert(for: phase),
            sittingMinutes: snapshot.sittingMinutes,
            isCalibrationPending: deferredCalibration.isPending,
            isStarting: startTask != nil
        )
    }

    private func currentAlert(for phase: MonitorPhase) -> MonitorAlert? {
        var issues: Set<PostureIssue> = []
        if case .posture(let sustained, _) = phase { issues = sustained }
        return alerts.currentAlert(for: issues, sittingMinutes: snapshot.sittingMinutes)
    }
}
