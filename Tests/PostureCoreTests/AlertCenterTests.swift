import Foundation
import Testing
@testable import PostureCore

struct AlertCenterTests {
    private let issues: Set<PostureIssue> = [.slouching]

    private func feedPostureIssues(_ center: inout AlertCenter, until end: Int) {
        for second in 0...end {
            center.updatePosture(hasIssues: true, at: Double(second))
        }
    }

    @Test func postureAlertAppearsAfterDelay() {
        var center = AlertCenter(alertDelay: .thirtySeconds)
        feedPostureIssues(&center, until: 10)
        #expect(center.currentAlert(for: issues, sittingMinutes: 0) == nil)
        feedPostureIssues(&center, until: 40)
        #expect(center.currentAlert(for: issues, sittingMinutes: 0) == .posture(issues))
    }

    @Test func postureAlertNeedsIssuesInPhase() {
        var center = AlertCenter(alertDelay: .thirtySeconds)
        feedPostureIssues(&center, until: 40)
        #expect(center.currentAlert(for: [], sittingMinutes: 0) == nil)
    }

    @Test func sittingAlertAppearsAtLimit() {
        var center = AlertCenter(alertDelay: .off)
        center.updateSitting(duration: MonitorTiming.Sitting.limit, at: 0)
        #expect(center.currentAlert(for: [], sittingMinutes: 50) == .sittingTooLong(minutes: 50))
    }

    @Test func snoozeSilencesOnlyThatAlert() {
        var center = AlertCenter(alertDelay: .thirtySeconds)
        feedPostureIssues(&center, until: 40)
        center.updateSitting(duration: MonitorTiming.Sitting.limit, at: 30)
        center.snooze(.posture(issues), at: 40)
        #expect(center.currentAlert(for: issues, sittingMinutes: 50) == .sittingTooLong(minutes: 50))
        center.updatePosture(hasIssues: true, at: 41)
        #expect(center.currentAlert(for: issues, sittingMinutes: 50) == .sittingTooLong(minutes: 50))
    }

    @Test func resetPostureKeepsSittingAlert() {
        var center = AlertCenter(alertDelay: .thirtySeconds)
        feedPostureIssues(&center, until: 40)
        center.updateSitting(duration: MonitorTiming.Sitting.limit, at: 30)
        center.resetPosture()
        #expect(center.currentAlert(for: issues, sittingMinutes: 50) == .sittingTooLong(minutes: 50))
        center.reset()
        #expect(center.currentAlert(for: issues, sittingMinutes: 50) == nil)
    }

    @Test func rebuildAppliesNewDelay() {
        var center = AlertCenter(alertDelay: .fiveMinutes)
        center.updatePosture(hasIssues: true, at: 0)
        center.rebuildPosture(for: .off)
        center.updatePosture(hasIssues: true, at: 600)
        #expect(center.currentAlert(for: issues, sittingMinutes: 0) == nil)
    }

    /// The sitting banner goes once the user has been away for the break, even if the camera briefly sees someone.
    @Test func sittingAlertClearsAfterABreakAway() {
        var presence = PresenceTracker()
        var center = AlertCenter(alertDelay: .oneMinute)
        func alert(present: Bool, at time: TimeInterval) -> MonitorAlert? {
            presence.update(isPresent: present, at: time)
            center.updateSitting(duration: presence.state.sittingDuration, at: time)
            return center.currentAlert(for: [], sittingMinutes: presence.state.sittingMinutes)
        }
        var time: TimeInterval = 0
        while time <= MonitorTiming.Sitting.limit {
            _ = alert(present: true, at: time)
            time += 1
        }
        #expect(alert(present: true, at: time) == .sittingTooLong(minutes: 50))
        let left = time
        #expect(alert(present: false, at: left + 2) != nil)
        #expect(alert(present: true, at: left + 15) != nil)
        #expect(alert(present: false, at: left + 19) != nil)
        #expect(alert(present: false, at: left + 1 + MonitorTiming.Sitting.breakDuration) != nil)
        #expect(alert(present: false, at: left + 2 + MonitorTiming.Sitting.breakDuration) == nil)
    }
}
