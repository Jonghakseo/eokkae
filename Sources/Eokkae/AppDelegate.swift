import AppKit
import PostureCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let alertPreviewDuration: TimeInterval = 8

    private var monitor: PostureMonitor?
    private var statusBar: StatusBarController?
    private var alertBanner: AlertBannerController?
    private var soundAlert: SoundAlertController?
    private var appWindow: AppWindowController?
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
        KeyMenu.install()
        let settingsStore = SettingsStore.forCurrentRun()
        let historyStore = FileHistoryStore(directory: FileHistoryStore.defaultDirectory())
        let monitor = PostureMonitor(settingsStore: settingsStore, recorder: PostureRecorder(store: historyStore))
        #if APP_STORE
        let model = AppWindowModel(monitor: monitor, history: historyStore)
        let appWindow = AppWindowController(model: model)
        statusBar = StatusBarController(monitor: monitor, window: appWindow)
        #else
        let updates = UpdateController()
        self.updates = updates
        let model = AppWindowModel(monitor: monitor, history: historyStore, updates: updates)
        let appWindow = AppWindowController(model: model)
        let statusBar = StatusBarController(monitor: monitor, window: appWindow, updates: updates)
        self.statusBar = statusBar
        updates.onReminderChange = { [weak statusBar, weak model] in
            statusBar?.updateReminderChanged()
            model?.updateChanged()
        }
        #endif
        self.appWindow = appWindow
        let alertBanner = AlertBannerController(monitor: monitor)
        self.alertBanner = alertBanner
        model.onBannerChange = { [weak alertBanner] in alertBanner?.applyBannerSettings() }
        soundAlert = SoundAlertController(monitor: monitor)
        powerObserver = makePowerObserver(for: monitor)
        self.monitor = monitor
        monitor.start()
        monitor.observe { [weak self] snapshot in self?.promptCalibrationIfNeeded(snapshot) }
        if CommandLine.arguments.contains(AlertBannerController.previewArgument) {
            alertBanner.showPreview(for: Self.alertPreviewDuration)
        }
    }

    /// The first calibration is the user's call: the window opens on the camera so they can set up and save a
    /// baseline, on first launch and whenever the current camera view has none. A window already open stays on
    /// its pane (the user is in the middle of something there); the pane says a calibration is due.
    @MainActor
    private func promptCalibrationIfNeeded(_ snapshot: MonitorSnapshot) {
        defer { wasCalibrated = snapshot.isCalibrated }
        guard wasCalibrated, !snapshot.isCalibrated, appWindow?.isOpen == false else { return }
        appWindow?.show(.now)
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

    /// Opening Eokkae again while it runs (Spotlight, the Applications folder) brings up its window, since a menu
    /// bar app has no Dock icon to click.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        MainActor.assumeIsolated { appWindow?.show() }
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        monitor?.shutDown()
    }
}
