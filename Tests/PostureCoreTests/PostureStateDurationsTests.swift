import Foundation
import Testing
@testable import PostureCore

struct PostureStateDurationsTests {
    @Test func splitsTotalsIntoGoodPoorAbsentAndUnmeasured() {
        let totals = PostureTotals(monitoredSeconds: 40, goodSeconds: 25, unmeasuredSeconds: 5, absentSeconds: 15, issueSeconds: [.slouching: 15, .leaningIn: 10])

        let states = PostureStateDurations(totals: totals)

        #expect(states == PostureStateDurations(goodSeconds: 25, poorSeconds: 15, absentSeconds: 15, unmeasuredSeconds: 5))
        #expect(states.classifiedSeconds == 55)
        #expect(states.totalSeconds == 60)
    }

    @Test func overlappingIssuesAreNotDoubleCountedAsPoorTime() {
        let totals = PostureTotals(monitoredSeconds: 30, goodSeconds: 10, issueSeconds: [.slouching: 20, .leaningIn: 20])
        #expect(totals.stateDurations.poorSeconds == 20)
    }

    @Test func fractionsShareGoodPoorAndAbsentOnly() {
        let states = PostureStateDurations(goodSeconds: 30, poorSeconds: 10, absentSeconds: 20, unmeasuredSeconds: 40)

        #expect(states.fraction(for: .good) == 0.5)
        #expect(states.fraction(for: .poor) == 10.0 / 60)
        #expect(states.fraction(for: .absent) == 20.0 / 60)
        #expect(states.fraction(for: .unmeasured) == nil)
    }

    @Test func fractionsAreNilWithoutClassifiedTime() {
        let states = PostureStateDurations(unmeasuredSeconds: 60)
        #expect(states.fraction(for: .good) == nil)
        #expect(states.dominantState == .unmeasured)
    }

    @Test func legacyUnmeasuredTimeIsNotGuessedAsAbsent() {
        let legacy = PostureMinuteRecord(minute: Date(timeIntervalSince1970: 0), monitoredSeconds: 10, goodSeconds: 10, unmeasuredSeconds: 50)
        let states = PostureSummary(records: [legacy]).states
        #expect(states.absentSeconds == 0)
        #expect(states.unmeasuredSeconds == 50)
        #expect(states.fraction(for: .good) == 1)
    }

    @Test func dominantStateIsTheLongest() {
        #expect(PostureStateDurations(goodSeconds: 100, poorSeconds: 50, absentSeconds: 120).dominantState == .absent)
        #expect(PostureStateDurations(goodSeconds: 10, unmeasuredSeconds: 11).dominantState == .unmeasured)
        #expect(PostureStateDurations.zero.dominantState == nil)
    }

    @Test func dominantStateTiesPreferPoorThenGoodThenAbsentThenUnmeasured() {
        #expect(PostureStateDurations(goodSeconds: 60, poorSeconds: 60, absentSeconds: 60, unmeasuredSeconds: 60).dominantState == .poor)
        #expect(PostureStateDurations(goodSeconds: 60, absentSeconds: 60, unmeasuredSeconds: 60).dominantState == .good)
        #expect(PostureStateDurations(absentSeconds: 60, unmeasuredSeconds: 60).dominantState == .absent)
    }
}
