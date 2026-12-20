import AppKit
import SwiftUI

/// The one window of the app, opened from the menu bar icon. Closing it only hides it; Eokkae keeps watching.
@MainActor
final class AppWindowController: NSObject, NSWindowDelegate {
    private static let title = "Eokkae"
    private static let frameName = "EokkaeAppWindow"
    private static let styleMask: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]

    private let model: AppWindowModel
    private var window: NSWindow?

    init(model: AppWindowModel) {
        self.model = model
    }

    /// Brings the window to the front, on `pane` when one is given and on the pane it was left on otherwise.
    func show(_ pane: AppPane? = nil) {
        let window = window ?? makeWindow()
        self.window = window
        if let pane { model.open(pane) }
        // A menu bar app is never frontmost on its own, so the window would open behind the others.
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        reportVisibility()
    }

    /// On screen, whether in front or behind other windows.
    var isOpen: Bool {
        window?.isVisible ?? false
    }

    /// A click on the menu bar icon: opens the window, or closes it when it is already the one in front.
    func toggle() {
        if let window, window.isVisible, window.isKeyWindow, NSApp.isActive {
            window.performClose(nil)
        } else {
            show()
        }
    }

    func windowDidChangeOcclusionState(_ notification: Notification) {
        reportVisibility()
    }

    func windowWillClose(_ notification: Notification) {
        model.windowVisibilityChanged(false)
    }

    /// A window that is closed, minimized or fully covered shows nothing, so it does not keep the camera fast.
    private func reportVisibility() {
        guard let window else { return }
        model.windowVisibilityChanged(Self.showsContent(isVisible: window.isVisible, occlusion: window.occlusionState))
    }

    /// A window shows its content when it is on screen and at least a part of it can be seen.
    static func showsContent(isVisible: Bool, occlusion: NSWindow.OcclusionState) -> Bool {
        isVisible && occlusion.contains(.visible)
    }

    private func makeWindow() -> NSWindow {
        let size = NSSize(width: AppWindowLayout.width, height: AppWindowLayout.minimumHeight)
        let window = ClosableWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: Self.styleMask, backing: .buffered, defer: false)
        window.title = Self.title
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: AppWindowView(model: model))
        // The window's limits are set here; SwiftUI's own would let the fixed width go.
        host.sizingOptions = []
        window.contentView = host
        window.contentMinSize = size
        window.contentMaxSize = NSSize(width: AppWindowLayout.width, height: AppWindowLayout.maximumHeight)
        window.delegate = self
        window.center()
        window.setFrameAutosaveName(Self.frameName)
        return window
    }
}
