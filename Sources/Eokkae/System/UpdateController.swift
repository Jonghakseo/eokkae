// The App Store updates the App Store build, and App Review forbids an app updating itself (guideline 2.4.5),
// so that build (APP_STORE, see scripts/bundle.sh) leaves Sparkle out entirely.
#if !APP_STORE
import AppKit
import Sparkle

/// Checks the GitHub appcast for new versions through Sparkle and asks before installing one.
///
/// An update a scheduled check finds while Eokkae is not in front waits in `reminder` instead of popping up.
///
/// Sparkle reads its settings from Info.plist (`SUFeedURL`, `SUPublicEDKey`, the daily schedule), which
/// scripts/bundle.sh writes. A run without them (`swift run`, or a build with an empty `SPARKLE_FEED_URL`)
/// leaves the updater off and the update menu items disabled, instead of failing at launch.
@MainActor
final class UpdateController: NSObject {
    private static let feedURLKey = "SUFeedURL"
    private static let publicKeyKey = "SUPublicEDKey"

    private var controller: SPUStandardUpdaterController?

    /// A new version waiting for the user, found by a scheduled check that Sparkle did not show.
    private(set) var reminder = UpdateReminder()
    /// Runs when `reminder` changes, so the menu and the icon can follow.
    var onReminderChange: (() -> Void)?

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

    /// Brings up the update the reminder stands for. A check the user starts is one Sparkle shows in front, so the
    /// app comes forward first.
    func showPendingUpdate() {
        NSApp.activate(ignoringOtherApps: true)
        checkForUpdates()
    }

    private func changeReminder(_ change: (inout UpdateReminder) -> Void) {
        var next = reminder
        change(&next)
        guard next != reminder else { return }
        reminder = next
        onReminderChange?()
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

    /// A scheduled check runs while the user works in another app. Showing the alert there, or pulling Eokkae to
    /// the front for it, would let a Return meant for that app install the update, so Sparkle shows it only when
    /// it would come up in focus anyway, and otherwise leaves it to the menu and the icon's dot.
    nonisolated func standardUserDriverShouldHandleShowingScheduledUpdate(
        _ update: SUAppcastItem,
        andInImmediateFocus immediateFocus: Bool
    ) -> Bool {
        immediateFocus
    }

    nonisolated func standardUserDriverWillHandleShowingUpdate(
        _ handleShowingUpdate: Bool,
        forUpdate update: SUAppcastItem,
        state: SPUUserUpdateState
    ) {
        let version = update.displayVersionString
        let userInitiated = state.userInitiated
        MainActor.assumeIsolated {
            changeReminder {
                $0.updateWillShow(version: version, userInitiated: userInitiated, shownBySparkle: handleShowingUpdate)
            }
        }
    }

    nonisolated func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        MainActor.assumeIsolated {
            changeReminder { $0.userDidAttend() }
        }
    }

    nonisolated func standardUserDriverWillFinishUpdateSession() {
        MainActor.assumeIsolated {
            changeReminder { $0.sessionWillFinish() }
        }
    }
}
#endif
