// The App Store updates the App Store build, and App Review forbids an app updating itself (guideline 2.4.5),
// so that build (APP_STORE, see scripts/bundle.sh) leaves Sparkle out entirely.
#if !APP_STORE
import AppKit
import Sparkle

/// Checks the GitHub appcast for new versions through Sparkle and asks before installing one.
///
/// Sparkle reads its settings from Info.plist (`SUFeedURL`, `SUPublicEDKey`, the daily schedule), which
/// scripts/bundle.sh writes. A run without them (`swift run`, or a build with an empty `SPARKLE_FEED_URL`)
/// leaves the updater off and the update menu items disabled, instead of failing at launch.
@MainActor
final class UpdateController: NSObject {
    private static let feedURLKey = "SUFeedURL"
    private static let publicKeyKey = "SUPublicEDKey"

    private var controller: SPUStandardUpdaterController?

    override init() {
        super.init()
        guard Self.isConfigured(Bundle.main) else { return }
        controller = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: self
        )
    }

    var isAvailable: Bool { controller != nil }

    var canCheckForUpdates: Bool { controller?.updater.canCheckForUpdates ?? false }

    var automaticallyChecksForUpdates: Bool {
        get { controller?.updater.automaticallyChecksForUpdates ?? false }
        set { controller?.updater.automaticallyChecksForUpdates = newValue }
    }

    func checkForUpdates() {
        controller?.checkForUpdates(nil)
    }

    private static func isConfigured(_ bundle: Bundle) -> Bool {
        [feedURLKey, publicKeyKey].allSatisfy { key in
            guard let value = bundle.object(forInfoDictionaryKey: key) as? String else { return false }
            return !value.isEmpty
        }
    }
}

extension UpdateController: SPUStandardUserDriverDelegate {
    nonisolated var supportsGentleScheduledUpdateReminders: Bool { true }

    /// Sparkle shows a scheduled update without activating the app, and a menu bar app has no window
    /// in front, so the alert would sit behind whatever the user is working in.
    nonisolated func standardUserDriverWillHandleShowingUpdate(
        _ handleShowingUpdate: Bool,
        forUpdate update: SUAppcastItem,
        state: SPUUserUpdateState
    ) {
        guard !state.userInitiated else { return }
        MainActor.assumeIsolated {
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
#endif
