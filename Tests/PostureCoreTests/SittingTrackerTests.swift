import Testing
@testable import PostureCore

struct SittingTrackerTests {
    @Test func countsContinuousPresence() {
        var tracker = SittingTracker(breakDuration: 120)
        #expect(tracker.update(isPresent: true, at: 0) == 0)
        #expect(tracker.update(isPresent: true, at: 600) == 600)
    }

    @Test func shortAbsenceDoesNotResetTheClock() {
        var tracker = SittingTracker(breakDuration: 120)
        _ = tracker.update(isPresent: true, at: 0)
        #expect(tracker.update(isPresent: false, at: 100) == 100)
        #expect(tracker.update(isPresent: true, at: 200) == 200)
    }

    @Test func longAbsenceResetsAndRestartsOnReturn() {
        var tracker = SittingTracker(breakDuration: 120)
        _ = tracker.update(isPresent: true, at: 0)
        _ = tracker.update(isPresent: false, at: 1000)
        #expect(tracker.update(isPresent: false, at: 1120) == 0)
        #expect(tracker.update(isPresent: true, at: 1200) == 0)
        #expect(tracker.update(isPresent: true, at: 1260) == 60)
    }

    @Test func aBriefSightingDuringABreakDoesNotEndIt() {
        var tracker = SittingTracker(breakDuration: 30, returnConfirmation: 10)
        _ = tracker.update(isPresent: true, at: 0)
        _ = tracker.update(isPresent: false, at: 100)
        _ = tracker.update(isPresent: true, at: 115)
        _ = tracker.update(isPresent: true, at: 119)
        #expect(tracker.update(isPresent: false, at: 120) == 120)
        #expect(tracker.update(isPresent: false, at: 130) == 0)
    }

    @Test func aBriefSightingAfterABreakDoesNotStartTheClock() {
        var tracker = SittingTracker(breakDuration: 30, returnConfirmation: 10)
        _ = tracker.update(isPresent: true, at: 0)
        _ = tracker.update(isPresent: false, at: 100)
        #expect(tracker.update(isPresent: false, at: 130) == 0)
        #expect(tracker.update(isPresent: true, at: 200) == 0)
        #expect(tracker.update(isPresent: true, at: 205) == 0)
        _ = tracker.update(isPresent: false, at: 206)
        #expect(tracker.update(isPresent: true, at: 300) == 0)
    }

    @Test func aConfirmedReturnStartsTheClockFromTheFirstSighting() {
        var tracker = SittingTracker(breakDuration: 30, returnConfirmation: 10)
        _ = tracker.update(isPresent: true, at: 0)
        _ = tracker.update(isPresent: false, at: 100)
        _ = tracker.update(isPresent: false, at: 130)
        _ = tracker.update(isPresent: true, at: 200)
        #expect(tracker.update(isPresent: true, at: 210) == 10)
    }

    @Test func theFirstSightingNeedsNoConfirmation() {
        var tracker = SittingTracker(breakDuration: 30, returnConfirmation: 10)
        _ = tracker.update(isPresent: true, at: 0)
        #expect(tracker.update(isPresent: true, at: 5) == 5)
    }
}
