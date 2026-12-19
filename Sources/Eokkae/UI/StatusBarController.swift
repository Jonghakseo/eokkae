import AppKit
import PostureCore

@MainActor
final class StatusBarController: NSObject, NSMenuDelegate, NSMenuItemValidation {
    /// Wide enough for the denied-permission hint on one line (see StatusTextTests).
    static let menuWidth: CGFloat = 376

    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let monitor: PostureMonitor
    private let statsWindow: StatsWindowController
    private let cameraWindow: CameraWindowController
    private let statusLine = NSMenuItem()
    private let pauseItem = NSMenuItem()
    private let launchAtLoginItem = NSMenuItem()
    #if !APP_STORE
    private let updates: UpdateController
    private let installUpdateItem = NSMenuItem()
    private let checkForUpdatesItem = NSMenuItem()
    private let automaticUpdatesItem = NSMenuItem()
    #endif
    private lazy var sensitivityMenu = OptionSubmenu<Sensitivity>(
        title: "판정 기준",
        optionTitle: { $0.title },
        onSelect: { [weak self] sensitivity in
            guard let self else { return }
            monitor.setSensitivity(sensitivity)
            renderOptions(monitor.snapshot)
        }
    )
    private lazy var alertDelayMenu = OptionSubmenu<AlertDelay>(
        title: "알림까지",
        optionTitle: { $0.title },
        separatorAfter: .off,
        onSelect: { [weak self] delay in self?.monitor.setAlertDelay(delay) }
    )
    private lazy var framingMenu = OptionSubmenu<CameraFraming>(
        title: "카메라 화면",
        optionTitle: { $0.title },
        onSelect: { [weak self] framing in
            guard let self else { return }
            monitor.setCameraFraming(framing)
            renderOptions(monitor.snapshot)
        }
    )
    private lazy var alertSoundMenu = OptionSubmenu<AlertSound>(
        title: "거북목 알림음",
        optionTitle: { $0.title },
        separatorAfter: .off,
        onSelect: { [weak self] sound in
            guard let self else { return }
            monitor.setAlertSound(sound)
            SoundAlertController.play(sound)
            renderOptions(monitor.snapshot)
        }
    )
    private lazy var bannerSizeMenu = OptionSubmenu<BannerSize>(
        title: "배너 크기",
        optionTitle: { $0.title },
        onSelect: { [weak self] size in
            guard let self else { return }
            monitor.setBannerSize(size)
            onBannerSizeChange?()
            renderOptions(monitor.snapshot)
        }
    )
    /// Runs after the user picks a banner size, so the banner can resize or show a sample.
    var onBannerSizeChange: (() -> Void)?
    private var isMenuOpen = false
    private var statusLineWidth: CGFloat = 0
    private var iconKey: StatusIcon.Key?
    private var iconBadged = false

    #if APP_STORE
    init(monitor: PostureMonitor, statsWindow: StatsWindowController, cameraWindow: CameraWindowController) {
        self.monitor = monitor
        self.statsWindow = statsWindow
        self.cameraWindow = cameraWindow
        super.init()
        setUp()
    }
    #else
    init(
        monitor: PostureMonitor,
        statsWindow: StatsWindowController,
        cameraWindow: CameraWindowController,
        updates: UpdateController
    ) {
        self.monitor = monitor
        self.statsWindow = statsWindow
        self.cameraWindow = cameraWindow
        self.updates = updates
        super.init()
        setUp()
    }
    #endif

    private func setUp() {
        let menu = buildMenu()
        menu.delegate = self
        item.menu = menu
        monitor.observe { [weak self] snapshot in self?.render(snapshot) }
        #if !APP_STORE
        renderUpdateReminder()
        updates.onReminderChange = { [weak self] in self?.renderUpdateReminder() }
        #endif
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        statusLine.isEnabled = false
        menu.addItem(statusLine)
        #if !APP_STORE
        menu.addItem(configure(installUpdateItem, action: #selector(installUpdate)))
        #endif
        menu.addItem(.separator())
        menu.addItem(action("보정 (5초간 바른 자세 유지)", #selector(calibrate)))
        menu.addItem(configure(pauseItem, action: #selector(togglePause)))
        menu.addItem(sensitivityMenu.menuItem)
        menu.addItem(alertDelayMenu.menuItem)
        menu.addItem(alertSoundMenu.menuItem)
        menu.addItem(bannerSizeMenu.menuItem)
        menu.addItem(framingMenu.menuItem)
        menu.addItem(.separator())
        menu.addItem(action("카메라…", #selector(showCamera), key: "c"))
        menu.addItem(action("통계…", #selector(showStats), key: "s"))
        menu.addItem(.separator())
        menu.addItem(action("Eokkae 정보", #selector(showAbout)))
        menu.addItem(action("개인정보 처리방침", #selector(openPrivacyPolicy)))
        #if !APP_STORE
        menu.addItem(configure(checkForUpdatesItem, title: "업데이트 확인…", action: #selector(checkForUpdates)))
        menu.addItem(configure(automaticUpdatesItem, title: "업데이트 자동 확인", action: #selector(toggleAutomaticUpdates)))
        #endif
        menu.addItem(.separator())
        menu.addItem(configure(launchAtLoginItem, title: "로그인 시 실행", action: #selector(toggleLaunchAtLogin)))
        menu.addItem(action("종료", #selector(quit), key: "q"))
        return menu
    }

    private func action(_ title: String, _ selector: Selector, key: String = "") -> NSMenuItem {
        configure(NSMenuItem(), title: title, action: selector, key: key)
    }

    private func configure(_ entry: NSMenuItem, title: String? = nil, action: Selector, key: String = "") -> NSMenuItem {
        if let title { entry.title = title }
        entry.action = action
        entry.keyEquivalent = key
        entry.target = self
        return entry
    }

    func menuWillOpen(_ menu: NSMenu) {
        isMenuOpen = true
        renderOptions(monitor.snapshot)
        statusLineWidth = MenuWidthLock.lock(menu, to: Self.menuWidth, flexibleItem: statusLine)
        renderStatusLine(monitor.snapshot, in: menu)
    }

    func menuDidClose(_ menu: NSMenu) {
        isMenuOpen = false
    }

    private func render(_ snapshot: MonitorSnapshot) {
        renderIcon(snapshot)
        if isMenuOpen, let menu = item.menu {
            renderStatusLine(snapshot, in: menu)
            renderOptions(snapshot)
        }
    }

    private func renderIcon(_ snapshot: MonitorSnapshot) {
        let key = StatusIcon.key(for: snapshot)
        #if APP_STORE
        let badged = false
        #else
        let badged = updates.reminder.isPending
        #endif
        guard key != iconKey || badged != iconBadged else { return }
        iconKey = key
        iconBadged = badged
        item.button?.image = StatusIcon.image(for: key, badged: badged)
    }

    #if !APP_STORE
    /// A new version a scheduled check found waits here quietly: an item at the top of the menu and a dot on the icon.
    private func renderUpdateReminder() {
        installUpdateItem.title = updates.reminder.menuTitle ?? ""
        installUpdateItem.isHidden = !updates.reminder.isPending
        renderIcon(monitor.snapshot)
    }
    #endif

    private func renderStatusLine(_ snapshot: MonitorSnapshot, in menu: NSMenu) {
        let line = StatusText.line(for: snapshot)
        let fitted = TailTruncation.fit(line, width: statusLineWidth, font: menu.font)
        statusLine.title = fitted
        statusLine.toolTip = fitted == line ? nil : line
    }

    private func renderOptions(_ snapshot: MonitorSnapshot) {
        pauseItem.title = monitor.isRunning ? "일시정지" : "다시 시작"
        launchAtLoginItem.state = LaunchAtLogin.isEnabled ? .on : .off
        #if !APP_STORE
        automaticUpdatesItem.state = updates.automaticallyChecksForUpdates ? .on : .off
        #endif
        sensitivityMenu.update(selected: monitor.settings.sensitivity)
        framingMenu.update(selected: monitor.settings.cameraFraming)
        alertDelayMenu.update(selected: monitor.settings.alertDelay)
        alertSoundMenu.update(selected: monitor.settings.alertSound)
        bannerSizeMenu.update(selected: monitor.settings.bannerSize)
    }

    /// While the permission prompt is up the camera is neither running nor pausable, so the toggle waits.
    /// The update items wait while a check is already running, and stay off in a build without an update feed.
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem {
        case pauseItem: monitor.snapshot.phase != .awaitingCameraPermission
        #if !APP_STORE
        case checkForUpdatesItem: updates.canCheckForUpdates
        case automaticUpdatesItem: updates.isAvailable
        #endif
        default: true
        }
    }

    @objc private func showCamera() {
        cameraWindow.show()
    }

    @objc private func showStats() {
        statsWindow.show()
    }

    @objc private func calibrate() {
        monitor.calibrate()
    }

    @objc private func togglePause() {
        if monitor.isRunning { monitor.pause() } else { monitor.start() }
    }

    @objc private func toggleLaunchAtLogin() {
        try? LaunchAtLogin.setEnabled(!LaunchAtLogin.isEnabled)
        renderOptions(monitor.snapshot)
    }

    @objc private func showAbout() {
        AboutPanel.show()
    }

    @objc private func openPrivacyPolicy() {
        NSWorkspace.shared.open(AppLinks.privacyPolicy)
    }

    #if !APP_STORE
    @objc private func installUpdate() {
        updates.showPendingUpdate()
    }

    @objc private func checkForUpdates() {
        updates.checkForUpdates()
    }

    @objc private func toggleAutomaticUpdates() {
        updates.automaticallyChecksForUpdates.toggle()
        renderOptions(monitor.snapshot)
    }
    #endif

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
