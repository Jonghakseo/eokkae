import AppKit
import AVFoundation
import Observation
import PostureCore

/// What the app window shows and what its controls do. The monitor owns the posture state and the settings;
/// this follows them, so a change from anywhere (a pause from the menu bar icon's menu, a calibration) shows in the
/// window too.
@MainActor
@Observable
final class AppWindowModel {
    private(set) var pane = AppPane.now
    private(set) var snapshot = MonitorSnapshot(phase: .paused, isCalibrated: false)
    private(set) var settings = MonitorSettings()
    /// The latest analysed frame while the "지금 자세" pane is on screen, nil otherwise.
    private(set) var analysis: FrameAnalysis?
    /// Whether the camera picture shows clearly. It starts blurred every time the picture comes on screen, so opening
    /// the window never puts the user's face up by surprise.
    private(set) var isCameraRevealed = false
    private(set) var launchesAtLogin = false
    #if !APP_STORE
    /// A new version a scheduled check found, waiting for the user.
    private(set) var pendingUpdateVersion: String?
    private(set) var checksForUpdatesAutomatically = false
    #endif

    /// Today's records, for the summary on the "지금 자세" pane.
    let today: StatsViewModel
    let stats: StatsViewModel

    /// A picture in place of the live camera. The app never sets it; it lets the window be drawn off screen.
    @ObservationIgnored var cameraStill: CGImage?
    /// Runs after a choice changed how the alert banner looks, so the banner can follow or show a sample.
    @ObservationIgnored var onBannerChange: (() -> Void)?

    @ObservationIgnored private let monitor: PostureMonitor
    @ObservationIgnored private var isWindowVisible = false
    @ObservationIgnored private var isUsingCamera = false
    #if !APP_STORE
    @ObservationIgnored private let updates: UpdateController
    #endif

    #if APP_STORE
    init(monitor: PostureMonitor, history: PostureHistoryStore, calendar: Calendar = .current) {
        self.monitor = monitor
        today = StatsViewModel(store: history, calendar: calendar)
        stats = StatsViewModel(store: history, calendar: calendar)
        follow(monitor)
    }
    #else
    init(monitor: PostureMonitor, history: PostureHistoryStore, updates: UpdateController, calendar: Calendar = .current) {
        self.monitor = monitor
        self.updates = updates
        today = StatsViewModel(store: history, calendar: calendar)
        stats = StatsViewModel(store: history, calendar: calendar)
        follow(monitor)
        updateChanged()
    }
    #endif

    private func follow(_ monitor: PostureMonitor) {
        monitor.observe { [weak self] in self?.show($0) }
        monitor.observeSettings { [weak self] in self?.show($0) }
    }

    // MARK: - What the monitor reports

    func show(_ snapshot: MonitorSnapshot) {
        self.snapshot = snapshot
        // A camera that is off sends no frames, so the last one would stay and read as the posture now.
        if !snapshot.isCameraOn { analysis = nil }
    }

    func show(_ settings: MonitorSettings) {
        self.settings = settings
    }

    func show(_ analysis: FrameAnalysis) {
        guard snapshot.isCameraOn else { return }
        self.analysis = analysis
    }

    /// Watching means the switch is on: the camera runs, or is about to (starting, or waiting for the
    /// permission prompt to be answered).
    var isWatching: Bool {
        snapshot.isCameraOn || snapshot.isStarting || snapshot.phase == .awaitingCameraPermission
    }

    /// The calibrated pose to draw behind the current one. In another app's camera format it would be misplaced.
    var baselinePose: BodyLandmarks? {
        analysis?.isCameraShared == true ? nil : settings.baselineLandmark
    }

    // MARK: - Navigation and visibility

    func open(_ pane: AppPane) {
        self.pane = pane
        refresh()
    }

    /// The window tells whether it is on screen and not covered; the camera preview runs only while it is.
    func windowVisibilityChanged(_ isVisible: Bool) {
        isWindowVisible = isVisible
        refresh()
    }

    /// Reads what the pane on screen shows from outside the monitor, and takes or gives up the fast camera preview.
    func refresh() {
        useCamera(isWindowVisible && pane == .now)
        guard isWindowVisible else { return }
        switch pane {
        case .now: today.load()
        case .stats: stats.load()
        case .alerts: break
        case .settings: readSystemSettings()
        }
    }

    private func useCamera(_ use: Bool) {
        guard use != isUsingCamera else { return }
        isUsingCamera = use
        monitor.setFrameAnalysisHandler(use ? { [weak self] in self?.show($0) } : nil, for: .appWindow)
        monitor.setPreviewing(use, for: .appWindow)
        if !use {
            analysis = nil
            isCameraRevealed = false
        }
    }

    private func readSystemSettings() {
        launchesAtLogin = LaunchAtLogin.isEnabled
        #if !APP_STORE
        checksForUpdatesAutomatically = updates.automaticallyChecksForUpdates
        #endif
    }

    func makePreviewLayer() -> AVCaptureVideoPreviewLayer {
        monitor.makePreviewLayer()
    }

    // MARK: - Controls

    func setWatching(_ watching: Bool) {
        if watching { monitor.start() } else { monitor.pause() }
    }

    func setCameraRevealed(_ revealed: Bool) {
        isCameraRevealed = revealed
    }

    func calibrate() {
        monitor.calibrate()
    }

    /// Calibrates now and keeps the result as a new preset, which is selected once it is measured.
    func addPreset(named name: String) {
        guard let name = PosturePresets.cleanName(name) else { return }
        monitor.calibrate(asNewPreset: name)
    }

    func selectPreset(_ id: UUID) {
        monitor.selectPreset(id)
    }

    func renamePreset(_ id: UUID, to name: String) {
        monitor.renamePreset(id, to: name)
    }

    func removePreset(_ id: UUID) {
        monitor.removePreset(id)
    }

    /// Not during a calibration, whose result goes to the preset it was started for.
    var canChangePresets: Bool {
        snapshot.phase != .calibrating && !snapshot.isCalibrationPending
    }

    /// A new preset is measured right away, so it needs the camera on and the person in the picture.
    var canAddPreset: Bool {
        canChangePresets && snapshot.isCameraOn && snapshot.phase != .personNotVisible
    }

    func select(_ sensitivity: Sensitivity) {
        monitor.setSensitivity(sensitivity)
    }

    func select(_ delay: AlertDelay) {
        monitor.setAlertDelay(delay)
    }

    /// Picking a sound plays it, so sounds can be compared one after another.
    func select(_ sound: AlertSound) {
        monitor.setAlertSound(sound)
        SoundAlertController.play(sound)
    }

    func select(_ size: BannerSize) {
        monitor.setBannerSize(size)
        onBannerChange?()
    }

    func setBannerShowsCamera(_ showsCamera: Bool) {
        monitor.setBannerShowsCamera(showsCamera)
        onBannerChange?()
    }

    func select(_ framing: CameraFraming) {
        monitor.setCameraFraming(framing)
    }

    func setLaunchesAtLogin(_ enabled: Bool) {
        try? LaunchAtLogin.setEnabled(enabled)
        launchesAtLogin = LaunchAtLogin.isEnabled
    }

    func openCameraPrivacySettings() {
        NSWorkspace.shared.open(AppLinks.cameraPrivacySettings)
    }

    func quit() {
        NSApp.terminate(nil)
    }

    // MARK: - Updates

    #if !APP_STORE
    /// False in a build without an update feed (see UpdateController).
    var canUpdate: Bool { updates.isAvailable }

    func updateChanged() {
        pendingUpdateVersion = updates.reminder.version
    }

    func checkForUpdates() {
        updates.checkForUpdates()
    }

    func installPendingUpdate() {
        updates.showPendingUpdate()
    }

    func setChecksForUpdatesAutomatically(_ enabled: Bool) {
        updates.automaticallyChecksForUpdates = enabled
        checksForUpdatesAutomatically = updates.automaticallyChecksForUpdates
    }
    #endif
}
