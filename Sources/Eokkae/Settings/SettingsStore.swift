import Foundation
import PostureCore

final class SettingsStore {
    private static let key = "monitorSettings"
    /// Where a check run (one with its own history folder) keeps its settings, away from the user's.
    static let checkSuiteName = "dev.nookpi.eokkae.check"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// The check suite when the app runs against another history folder, nil for the app's own defaults.
    static func suiteName(environment: [String: String] = ProcessInfo.processInfo.environment) -> String? {
        FileHistoryStore.hasDirectoryOverride(environment: environment) ? checkSuiteName : nil
    }

    /// The store for this run: a check run never reads or writes the user's real settings.
    static func forCurrentRun(environment: [String: String] = ProcessInfo.processInfo.environment) -> SettingsStore {
        guard let suiteName = suiteName(environment: environment), let defaults = UserDefaults(suiteName: suiteName) else {
            return SettingsStore()
        }
        return SettingsStore(defaults: defaults)
    }

    func load() -> MonitorSettings {
        guard let data = defaults.data(forKey: Self.key),
              let settings = try? JSONDecoder().decode(MonitorSettings.self, from: data) else {
            return MonitorSettings()
        }
        return settings
    }

    func importIfEmpty(from legacy: UserDefaults) {
        guard defaults.data(forKey: Self.key) == nil, let data = legacy.data(forKey: Self.key) else { return }
        defaults.set(data, forKey: Self.key)
    }

    func save(_ settings: MonitorSettings) {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: Self.key)
    }
}
