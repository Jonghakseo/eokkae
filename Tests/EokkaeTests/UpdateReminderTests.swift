#if !APP_STORE
import Testing
@testable import Eokkae

struct UpdateReminderTests {
    @Test func aScheduledUpdateSparkleLeavesToTheAppIsRemindedOf() {
        var reminder = UpdateReminder()
        reminder.updateWillShow(version: "0.3.0", userInitiated: false, shownBySparkle: false)
        #expect(reminder.isPending)
        #expect(reminder.menuTitle == "새 버전 0.3.0 설치…")
    }

    @Test func anUpdateSparkleShowsNeedsNoReminder() {
        var reminder = UpdateReminder()
        reminder.updateWillShow(version: "0.3.0", userInitiated: false, shownBySparkle: true)
        #expect(!reminder.isPending)
        reminder.updateWillShow(version: "0.3.0", userInitiated: true, shownBySparkle: true)
        #expect(!reminder.isPending)
        #expect(reminder.menuTitle == nil)
    }

    @Test func aCheckTheUserStartedNeedsNoReminder() {
        var reminder = UpdateReminder()
        reminder.updateWillShow(version: "0.3.0", userInitiated: true, shownBySparkle: false)
        #expect(!reminder.isPending)
    }

    @Test func theUserLookingAtTheUpdateClearsTheReminder() {
        var reminder = UpdateReminder()
        reminder.updateWillShow(version: "0.3.0", userInitiated: false, shownBySparkle: false)
        reminder.userDidAttend()
        #expect(!reminder.isPending)
        #expect(reminder.menuTitle == nil)
    }

    @Test func theSessionEndingClearsTheReminder() {
        var reminder = UpdateReminder()
        reminder.updateWillShow(version: "0.3.0", userInitiated: false, shownBySparkle: false)
        reminder.sessionWillFinish()
        #expect(!reminder.isPending)
    }

    @Test func aNewerScheduledUpdateReplacesTheVersion() {
        var reminder = UpdateReminder()
        reminder.updateWillShow(version: "0.3.0", userInitiated: false, shownBySparkle: false)
        reminder.updateWillShow(version: "0.4.0", userInitiated: false, shownBySparkle: false)
        #expect(reminder.menuTitle == "새 버전 0.4.0 설치…")
    }
}
#endif
