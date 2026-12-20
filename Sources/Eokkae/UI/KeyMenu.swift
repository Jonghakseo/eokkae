import AppKit

/// The menu a menu bar app never shows, kept for its keys: ⌘Q quits, ⌘W closes and ⌘M minimizes whatever
/// window is in front (the app window, a sheet over it, the updater's window).
@MainActor
enum KeyMenu {
    static func install() {
        let app = NSMenu()
        app.addItem(withTitle: "Eokkae 종료", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let window = NSMenu(title: "윈도우")
        window.addItem(withTitle: "닫기", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        window.addItem(withTitle: "최소화", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")

        let main = NSMenu()
        for submenu in [app, window] {
            let item = NSMenuItem()
            item.submenu = submenu
            main.addItem(item)
        }
        NSApp.mainMenu = main
    }
}
