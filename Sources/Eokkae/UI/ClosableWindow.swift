import AppKit

/// A window that Escape closes, like ⌘W (which the app's key menu gives every window).
final class ClosableWindow: NSWindow {
    override func cancelOperation(_ sender: Any?) {
        performClose(sender)
    }
}
