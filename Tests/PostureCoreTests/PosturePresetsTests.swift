import Foundation
import Testing
@testable import PostureCore

struct PosturePresetsTests {
    private static func result(_ width: Double) -> CalibrationResult {
        CalibrationResult(metrics: PostureMetrics(shoulderTilt: 0, shoulderWidth: width), landmarks: nil)
    }

    private static func make() -> PosturePresets {
        var presets = PosturePresets()
        presets.save(result(0.1))
        presets.save(result(0.2), asNew: "회사")
        return presets
    }

    @Test func theFirstCalibrationMakesAPresetAndTheNextOneReplacesIt() {
        var presets = PosturePresets()
        #expect(presets.selected == nil)
        presets.save(Self.result(0.1))
        presets.save(Self.result(0.3))
        #expect(presets.all.map(\.name) == [PosturePresets.firstName])
        #expect(presets.selected?.metrics.shoulderWidth == 0.3)
    }

    @Test func aNamedCalibrationIsAddedAndSelected() {
        let presets = Self.make()
        #expect(presets.all.map(\.name) == [PosturePresets.firstName, "회사"])
        #expect(presets.selected?.name == "회사")
    }

    @Test func recalibratingChangesOnlyTheSelectedPreset() {
        var presets = Self.make()
        presets.select(presets.all[0].id)
        presets.save(Self.result(0.5))
        #expect(presets.all.map(\.metrics.shoulderWidth) == [0.5, 0.2])
    }

    @Test func anUnknownPresetIsNotSelected() {
        var presets = Self.make()
        presets.select(UUID())
        #expect(presets.selected?.name == "회사")
    }

    @Test func aBlankNameIsNotTaken() {
        var presets = Self.make()
        presets.rename(presets.all[1].id, to: "  ")
        #expect(presets.all[1].name == "회사")
        presets.rename(presets.all[1].id, to: " 집 ")
        #expect(presets.all[1].name == "집")
    }

    @Test func removingTheSelectedPresetSelectsAnotherAndTheLastOneStays() {
        var presets = Self.make()
        presets.remove(presets.all[1].id)
        #expect(presets.selected?.name == PosturePresets.firstName)
        #expect(!presets.canRemove)
        presets.remove(presets.all[0].id)
        #expect(presets.all.count == 1)
    }

    @Test func theSuggestedNameIsNotTaken() {
        var presets = Self.make()
        #expect(presets.suggestedName == "프리셋 3")
        presets.save(Self.result(0.3), asNew: "프리셋 4")
        #expect(presets.suggestedName == "프리셋 5")
    }
}
