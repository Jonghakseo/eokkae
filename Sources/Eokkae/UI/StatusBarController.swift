import AppKit
import PostureCore

/// The menu bar icon: it shows the posture, a click opens the app window, and a right click (or a control click)
/// opens a short menu with the few things worth doing without the window.
@MainActor
final class StatusBarController: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let monitor: PostureMonitor
    private let window: AppWindowController
    private let statusLine = NSMenuItem()
    private let pauseItem = NSMenuItem()
    private lazy var menu = buildMenu()
    #if !APP_STORE
    private let updates: UpdateController
    private let installUpdateItem = NSMenuItem()
    #endif
    private var isMenuOpen = false
    private var iconKey: StatusIcon.Key?
    private var iconBadged = false

    #if APP_STORE
    init(monitor: PostureMonitor, window: AppWindowController) {
        self.monitor = monitor
        self.window = window
        super.init()
        setUp()
    }
    #else
    init(monitor: PostureMonitor, window: AppWindowController, updates: UpdateController) {
        self.monitor = monitor
        self.window = window
        self.updates = updates
        super.init()
        setUp()
    }
    #endif

    private func setUp() {
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        item.button?.setAccessibilityLabel("Eokkae")
        monitor.observe { [weak self] snapshot in
            self?.renderIcon(snapshot)
            // The menu stays open as long as the user looks at it, and what it says can change meanwhile.
            if self?.isMenuOpen == true { self?.renderMenu() }
        }
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        statusLine.isEnabled = false
        menu.addItem(statusLine)
        #if !APP_STORE
        menu.addItem(configure(installUpdateItem, action: #selector(installUpdate)))
        #endif
        menu.addItem(.separator())
        menu.addItem(configure(NSMenuItem(), title: "Eokkae 열기", action: #selector(openWindow)))
        menu.addItem(configure(pauseItem, action: #selector(togglePause)))
        menu.addItem(.separator())
        menu.addItem(configure(NSMenuItem(), title: "종료", action: #selector(quit), key: "q"))
        return menu
    }

    private func configure(_ entry: NSMenuItem, title: String? = nil, action: Selector, key: String = "") -> NSMenuItem {
        if let title { entry.title = title }
        entry.action = action
        entry.keyEquivalent = key
        entry.target = self
        return entry
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else {
            window.toggle()
        }
    }

    /// The status item shows a menu only when it has one, and then every click opens it. So the menu is
    /// attached for this one click and taken off again.
    private func showMenu() {
        renderMenu()
        item.menu = menu
        item.button?.performClick(nil)
        item.menu = nil
    }

    func menuWillOpen(_ menu: NSMenu) {
        isMenuOpen = true
    }

    func menuDidClose(_ menu: NSMenu) {
        isMenuOpen = false
    }

    private func renderMenu() {
        statusLine.title = StatusText.line(for: monitor.snapshot)
        pauseItem.title = monitor.isRunning ? "일시정지" : "다시 시작"
        // While the permission prompt is up the camera is neither running nor pausable.
        pauseItem.isEnabled = monitor.snapshot.phase != .awaitingCameraPermission
        #if !APP_STORE
        installUpdateItem.title = updates.reminder.menuTitle ?? ""
        installUpdateItem.isHidden = !updates.reminder.isPending
        #endif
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
    /// A new version a scheduled check found waits quietly: a dot on the icon, and an item in the menu.
    func updateReminderChanged() {
        renderIcon(monitor.snapshot)
    }

    @objc private func installUpdate() {
        updates.showPendingUpdate()
    }
    #endif

    @objc private func openWindow() {
        window.show()
    }

    @objc private func togglePause() {
        if monitor.isRunning { monitor.pause() } else { monitor.start() }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
