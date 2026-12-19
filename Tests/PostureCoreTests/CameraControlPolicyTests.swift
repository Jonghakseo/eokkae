import Testing
@testable import PostureCore

struct CameraControlPolicyTests {
    @Test func configuresTheCameraWhenNobodyElseRunsIt() {
        var policy = CameraControlPolicy()
        policy.sessionWillStart(othersRunning: false)
        #expect(policy.control == .ours)
        #expect(policy.mayConfigureDevice)
    }

    @Test func leavesTheCameraAloneWhenAnotherAppAlreadyRunsIt() {
        var policy = CameraControlPolicy()
        policy.sessionWillStart(othersRunning: true)
        #expect(policy.control == .yielded)
        #expect(!policy.mayConfigureDevice)
    }

    @Test func anUnknownAnswerKeepsTheOldBehaviour() {
        var policy = CameraControlPolicy()
        policy.sessionWillStart(othersRunning: nil)
        #expect(policy.mayConfigureDevice)
    }

    @Test func aChangeMatchingWhatItAppliedNeedsNoCheck() {
        var policy = CameraControlPolicy()
        policy.sessionWillStart(othersRunning: false)
        #expect(!policy.deviceChanged(matchesApplied: true))
        #expect(policy.mayConfigureDevice)
    }

    @Test func givesTheCameraUpWhenTheCheckSeesAnotherProcess() {
        var policy = CameraControlPolicy()
        policy.sessionWillStart(othersRunning: false)
        let gaveUp = policy.changeChecked(othersRunning: true)
        #expect(gaveUp)
        #expect(policy.control == .yielded)
        // Already yielded: later changes are the other app's business.
        #expect(!policy.deviceChanged(matchesApplied: false))
        let gaveUpAgain = policy.changeChecked(othersRunning: true)
        #expect(!gaveUpAgain)
    }

    @Test func keepsTheCameraWhenTheCheckSeesNobodyElse() {
        var policy = CameraControlPolicy()
        policy.sessionWillStart(othersRunning: false)
        let gaveUp = policy.changeChecked(othersRunning: false)
        #expect(!gaveUp)
        #expect(policy.control == .ours)
    }

    /// Without an answer a call might be running, so its video stays as it is.
    @Test func anUnansweredCheckLeavesTheCameraAlone() {
        var policy = CameraControlPolicy()
        policy.sessionWillStart(othersRunning: false)
        let gaveUp = policy.changeChecked(othersRunning: nil)
        #expect(gaveUp)
        #expect(policy.control == .yielded)
    }

    /// Eokkae's own session resets the camera to 1920x1080 at 30 fps when it gains a connection (the alert banner's
    /// preview) and the hold does not take. That change is not another app's, so the camera must stay Eokkae's
    /// until the system says another process runs it.
    @Test func aChangeItDidNotApplyKeepsTheCameraUntilAnotherProcessIsSeen() {
        var policy = CameraControlPolicy()
        policy.sessionWillStart(othersRunning: false)
        let needsCheck = policy.deviceChanged(matchesApplied: false)
        #expect(needsCheck)
        #expect(policy.control == .ours)
    }

    @Test func reclaimsOnlyOnceNobodyElseRunsTheCamera() {
        var policy = CameraControlPolicy()
        policy.sessionWillStart(othersRunning: true)
        let result4 = policy.reclaimChecked(othersRunning: true)
        #expect(!result4)
        let result5 = policy.reclaimChecked(othersRunning: nil)
        #expect(!result5)
        #expect(policy.control == .yielded)
        let result6 = policy.reclaimChecked(othersRunning: false)
        #expect(result6)
        #expect(policy.control == .ours)
    }

    @Test func aReclaimCheckDoesNothingWhileTheCameraIsOurs() {
        var policy = CameraControlPolicy()
        policy.sessionWillStart(othersRunning: false)
        let result7 = policy.reclaimChecked(othersRunning: false)
        #expect(!result7)
        #expect(policy.control == .ours)
    }

    @Test func eachSessionStartAsksAgain() {
        var policy = CameraControlPolicy()
        policy.sessionWillStart(othersRunning: true)
        policy.sessionWillStart(othersRunning: false)
        #expect(policy.control == .ours)
    }
}
