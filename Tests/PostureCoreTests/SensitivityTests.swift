import Foundation
import Testing
@testable import PostureCore

struct SensitivityTests {
    @Test func strictPresetIsStandardThresholds() {
        #expect(Sensitivity.high.thresholds == PostureThresholds.standard)
    }

    @Test func presetsLoosenFromStrictToRelaxed() {
        let relaxed = Sensitivity.low.thresholds
        let normal = Sensitivity.medium.thresholds
        let strict = Sensitivity.high.thresholds
        for keyPath in Self.limits {
            #expect(relaxed[keyPath: keyPath] > normal[keyPath: keyPath])
            #expect(normal[keyPath: keyPath] > strict[keyPath: keyPath])
        }
    }

    @Test func defaultPresetIsLooserThanStandard() {
        let normal = MonitorSettings.defaultSensitivity.thresholds
        #expect(MonitorSettings.defaultSensitivity == .medium)
        for keyPath in Self.limits {
            #expect(normal[keyPath: keyPath] > PostureThresholds.standard[keyPath: keyPath])
        }
    }

    @Test func keepsStoredRawValues() throws {
        #expect(Sensitivity.low.rawValue == "low")
        #expect(Sensitivity.medium.rawValue == "medium")
        #expect(Sensitivity.high.rawValue == "high")
        let decoded = try JSONDecoder().decode([Sensitivity].self, from: Data(#"["low","medium","high"]"#.utf8))
        #expect(decoded == [.low, .medium, .high])
    }

    private static let limits: [KeyPath<PostureThresholds, Double>] = [
        \.shoulderTilt, \.headTilt, \.headDrop, \.leanInRatio, \.headScaleRatio, \.earLift,
    ]
}
