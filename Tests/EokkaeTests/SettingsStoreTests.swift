import Foundation
import PostureCore
import Testing
@testable import Eokkae

struct SettingsStoreTests {
    private static let checkEnvironment = [FileHistoryStore.directoryOverrideKey: "/tmp/eokkae-check-history"]

    @Test func aCheckRunUsesItsOwnSuite() {
        #expect(SettingsStore.suiteName(environment: Self.checkEnvironment) == "dev.nookpi.eokkae.check")
    }

    @Test func aNormalRunUsesTheAppDefaults() {
        #expect(SettingsStore.suiteName(environment: [:]) == nil)
        #expect(SettingsStore.suiteName(environment: [FileHistoryStore.directoryOverrideKey: ""]) == nil)
    }

    @Test func aCheckRunSavesIntoTheCheckSuite() throws {
        let suite = try #require(UserDefaults(suiteName: SettingsStore.checkSuiteName))
        let saved = suite.data(forKey: "monitorSettings")
        defer { suite.set(saved, forKey: "monitorSettings") }
        var settings = MonitorSettings()
        settings.sensitivity = .high
        SettingsStore.forCurrentRun(environment: Self.checkEnvironment).save(settings)
        #expect(SettingsStore(defaults: suite).load().sensitivity == .high)
    }
}
