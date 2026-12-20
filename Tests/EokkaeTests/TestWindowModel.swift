import Foundation
import PostureCore
@testable import Eokkae

/// The app window's model on a monitor that never starts its camera, with settings kept apart from the user's.
/// Built the way each variant of the app builds it: the App Store one has no updater.
@MainActor
struct TestWindowModel {
    let model: AppWindowModel
    let monitor: PostureMonitor
    let store: SettingsStore

    init(defaultsSuite: String, history: PostureHistoryStore, calendar: Calendar = .current) throws {
        guard let defaults = UserDefaults(suiteName: defaultsSuite) else {
            throw ScreenshotError(description: "no defaults suite \(defaultsSuite)")
        }
        defaults.removePersistentDomain(forName: defaultsSuite)
        store = SettingsStore(defaults: defaults)
        monitor = PostureMonitor(settingsStore: store, recorder: PostureRecorder(store: history))
        #if APP_STORE
        model = AppWindowModel(monitor: monitor, history: history, calendar: calendar)
        #else
        model = AppWindowModel(monitor: monitor, history: history, updates: UpdateController(), calendar: calendar)
        #endif
    }
}
