import AppKit
import PostureCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let alertPreviewDuration: TimeInterval = 8

    private var monitor: PostureMonitor?
    private var statusBar: StatusBarController?
    private var alertBanner: AlertBannerController?
    private var soundAlert: SoundAlertController?
    private var cameraWindow: CameraWindowController?
    private var wasCalibrated = true
    private var powerObserver: SystemPowerObserver?
    #if !APP_STORE
    private var updates: UpdateController?
    #endif

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if !APP_STORE
        // Sparkle cannot update a copy run from the DMG or a translocated one, so that copy relaunches from the
        // Applications folder first.
        if AppMover.relaunchFromApplicationsIfNeeded() { return }
        #endif
        let settingsStore = SettingsStore.forCurrentRun()
        let historyStore = FileHistoryStore(directory: FileHistoryStore.defaultDirectory())
        let monitor = PostureMonitor(settingsStore: settingsStore, recorder: PostureRecorder(store: historyStore))
        let cameraWindow = CameraWindowController(monitor: monitor)
        let statsWindow = StatsWindowController(store: historyStore)
        #if APP_STORE
        statusBar = StatusBarController(monitor: monitor, statsWindow: statsWindow, cameraWindow: cameraWindow)
        #else
        let updates = UpdateController()
        self.updates = updates
        statusBar = StatusBarController(
            monitor: monitor,
            statsWindow: statsWindow,
            cameraWindow: cameraWindow,
            updates: updates
        )
        #endif
        let alertBanner = AlertBannerController(monitor: monitor)
        self.alertBanner = alertBanner
        statusBar?.onBannerSizeChange = { [weak alertBanner] in alertBanner?.applyBannerSize() }
        soundAlert = SoundAlertController(monitor: monitor)
        self.cameraWindow = cameraWindow
        powerObserver = makePowerObserver(for: monitor)
        self.monitor = monitor
        monitor.start()
        monitor.observe { [weak self] snapshot in self?.promptCalibrationIfNeeded(snapshot) }
        if CommandLine.arguments.contains(AlertBannerController.previewArgument) {
            alertBanner.showPreview(for: Self.alertPreviewDuration)
        }
    }

    /// The first calibration is the user's call: open the camera so they can set up and save a baseline,
    /// on first launch and whenever the current camera view has none.
    @MainActor
    private func promptCalibrationIfNeeded(_ snapshot: MonitorSnapshot) {
        defer { wasCalibrated = snapshot.isCalibrated }
        guard wasCalibrated, !snapshot.isCalibrated else { return }
        cameraWindow?.show()
    }

    @MainActor
    private func makePowerObserver(for monitor: PostureMonitor) -> SystemPowerObserver {
        let observer = SystemPowerObserver()
        observer.onScreenOff = { monitor.suspend() }
        observer.onScreenOn = { monitor.resume() }
        observer.onLowPowerModeChange = { monitor.setLowPowerMode($0) }
        monitor.setLowPowerMode(observer.isLowPowerModeEnabled)
        return observer
    }

    func applicationWillTerminate(_ notification: Notification) {
        monitor?.shutDown()
    }
}
