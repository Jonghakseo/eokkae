import AppKit

/// A window of an app without a menu bar of its own: the keys its menus would give work here.
/// Escape and ⌘W close the window, ⌘Q quits.
final class ClosableWindow: NSWindow {
    private static let closeKey = "w"
    private static let quitKey = "q"

    override func cancelOperation(_ sender: Any?) {
        performClose(sender)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command else {
            return super.performKeyEquivalent(with: event)
        }
        switch event.charactersIgnoringModifiers {
        case Self.closeKey: performClose(nil)
        case Self.quitKey: NSApp.terminate(nil)
        default: return super.performKeyEquivalent(with: event)
        }
        return true
    }
}
