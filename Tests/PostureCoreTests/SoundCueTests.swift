import Foundation
import Testing
@testable import PostureCore

struct SoundCueTests {
    @Test func playsOnceWhenTheAlertStarts() {
        var cue = SoundCue(repeatInterval: 60)
        #expect(cue.update(isActive: false, at: 0) == false)
        #expect(cue.update(isActive: true, at: 1) == true)
        #expect(cue.update(isActive: true, at: 2) == false)
        #expect(cue.update(isActive: true, at: 60) == false)
    }

    @Test func repeatsWhileTheAlertLasts() {
        var cue = SoundCue(repeatInterval: 60)
        _ = cue.update(isActive: true, at: 0)
        #expect(cue.update(isActive: true, at: 60) == true)
        #expect(cue.update(isActive: true, at: 90) == false)
        #expect(cue.update(isActive: true, at: 120) == true)
    }

    @Test func clearingTheAlertRearmsIt() {
        var cue = SoundCue(repeatInterval: 60)
        _ = cue.update(isActive: true, at: 0)
        _ = cue.update(isActive: false, at: 5)
        #expect(cue.update(isActive: true, at: 6) == true)
    }

    @Test func onlyTurtleNeckAlertsMakeASound() {
        #expect(SoundCue.isTurtleNeck(.posture([.headForward])))
        #expect(SoundCue.isTurtleNeck(.posture([.slouching, .leftShoulderRaised])))
        #expect(!SoundCue.isTurtleNeck(.posture([.headTiltedLeft])))
        #expect(!SoundCue.isTurtleNeck(.sittingTooLong(minutes: 50)))
        #expect(!SoundCue.isTurtleNeck(nil))
    }

    @Test func offHasNoSystemSound() {
        #expect(AlertSound.off.systemSoundName == nil)
        #expect(AlertSound.funk.systemSoundName == "Funk")
    }

    @Test func everySoundExistsOnThisMac() {
        for sound in AlertSound.allCases {
            guard let name = sound.systemSoundName else { continue }
            #expect(FileManager.default.fileExists(atPath: "/System/Library/Sounds/\(name).aiff"), "\(name)")
        }
    }
}
