import Foundation
import PostureCore

enum LegacyDataMigration {
    private struct LegacyApp {
        let bundleID: String
        let folderName: String
    }

    private static let legacyApps = [
        LegacyApp(bundleID: "dev.veelenga.mantisshrimp", folderName: "MantisShrimp"),
        LegacyApp(bundleID: "dev.veelenga.shrimp", folderName: "Shrimp"),
        LegacyApp(bundleID: "dev.veelenga.posturewatch", folderName: "PostureWatch"),
    ]

    private static let historyFolderName = "history"

    static func run(settingsStore: SettingsStore) {
        // A run pointed at another history folder is a check: it must leave the user's data where it is.
        // Its settings live in their own suite (see `SettingsStore.forCurrentRun`), so nothing is imported either.
        guard !FileHistoryStore.hasDirectoryOverride() else { return }
        for app in legacyApps {
            if let legacyDefaults = UserDefaults(suiteName: app.bundleID) {
                settingsStore.importIfEmpty(from: legacyDefaults)
            }
            moveHistoryIfMissing(from: app.folderName)
        }
    }

    private static func moveHistoryIfMissing(from folderName: String) {
        let fileManager = FileManager.default
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        // Move only the history folder: the instance lock has already created the new root folder by now.
        let legacy = support.appendingPathComponent(folderName, isDirectory: true)
            .appendingPathComponent(historyFolderName, isDirectory: true)
        let currentRoot = FileHistoryStore.rootDirectory
        let current = currentRoot.appendingPathComponent(historyFolderName, isDirectory: true)
        guard fileManager.fileExists(atPath: legacy.path), !fileManager.fileExists(atPath: current.path) else { return }
        try? fileManager.createDirectory(at: currentRoot, withIntermediateDirectories: true)
        try? fileManager.moveItem(at: legacy, to: current)
    }
}
