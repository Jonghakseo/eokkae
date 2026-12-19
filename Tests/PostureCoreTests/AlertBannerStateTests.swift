import Testing
@testable import PostureCore

struct AlertBannerStateTests {
    private static let posture = MonitorAlert.posture([.headForward])

    private func alerting(_ alert: MonitorAlert = posture) -> AlertBannerState {
        var state = AlertBannerState()
        state.update(alert: alert, postureIsGood: false)
        return state
    }

    @Test func showsAnAlert() {
        #expect(alerting().display == .alert(Self.posture))
    }

    @Test func praisesAFixedPosture() {
        var state = alerting()
        #expect(state.update(alert: nil, postureIsGood: true) == .praise)
    }

    @Test func keepsPraisingWhileThePostureStaysGood() {
        var state = alerting()
        state.update(alert: nil, postureIsGood: true)
        #expect(state.update(alert: nil, postureIsGood: true) == .praise)
    }

    @Test func aNewAlertReplacesThePraise() {
        var state = alerting()
        state.update(alert: nil, postureIsGood: true)
        #expect(state.update(alert: Self.posture, postureIsGood: false) == .alert(Self.posture))
    }

    @Test func finishingThePraiseHidesIt() {
        var state = alerting()
        state.update(alert: nil, postureIsGood: true)
        state.finishPraise()
        #expect(state.display == .hidden)
        #expect(state.update(alert: nil, postureIsGood: true) == .hidden)
    }

    @Test func finishingThePraiseLeavesAnAlertAlone() {
        var state = alerting()
        state.finishPraise()
        #expect(state.display == .alert(Self.posture))
    }

    @Test func aClickedAwayAlertIsNotPraised() {
        var state = alerting()
        state.dismiss()
        #expect(state.update(alert: nil, postureIsGood: true) == .hidden)
    }

    @Test func anAlertThatClearsWithoutGoodPostureHides() {
        // The person left, monitoring paused, or calibration started.
        var state = alerting()
        #expect(state.update(alert: nil, postureIsGood: false) == .hidden)
    }

    @Test func leavingDuringThePraiseHidesIt() {
        var state = alerting()
        state.update(alert: nil, postureIsGood: true)
        #expect(state.update(alert: nil, postureIsGood: false) == .hidden)
    }

    @Test func aClearedSittingAlertIsNotPraised() {
        var state = alerting(.sittingTooLong(minutes: 50))
        #expect(state.update(alert: nil, postureIsGood: true) == .hidden)
    }

    @Test func goodPostureWithoutAnAlertShowsNothing() {
        var state = AlertBannerState()
        #expect(state.update(alert: nil, postureIsGood: true) == .hidden)
    }
}
