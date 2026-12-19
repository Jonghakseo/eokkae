import Foundation

/// Recorded time split into good posture, poor posture, absent and unmeasured.
public struct PostureStateDurations: Equatable {
    public static let zero = PostureStateDurations()

    public let goodSeconds: Double
    public let poorSeconds: Double
    public let absentSeconds: Double
    public let unmeasuredSeconds: Double

    public init(goodSeconds: Double = 0, poorSeconds: Double = 0, absentSeconds: Double = 0, unmeasuredSeconds: Double = 0) {
        self.goodSeconds = goodSeconds
        self.poorSeconds = poorSeconds
        self.absentSeconds = absentSeconds
        self.unmeasuredSeconds = unmeasuredSeconds
    }

    /// Poor posture is every measured second that was not good; overlapping issues are not double counted.
    public init(totals: PostureTotals) {
        self.init(
            goodSeconds: totals.goodSeconds,
            poorSeconds: max(totals.monitoredSeconds - totals.goodSeconds, 0),
            absentSeconds: totals.absentSeconds,
            unmeasuredSeconds: totals.unmeasuredSeconds
        )
    }

    public func seconds(for state: PostureState) -> Double {
        switch state {
        case .good: goodSeconds
        case .poor: poorSeconds
        case .absent: absentSeconds
        case .unmeasured: unmeasuredSeconds
        }
    }

    /// Good + poor + absent: the denominator for the three-way split.
    public var classifiedSeconds: Double {
        PostureState.classified.reduce(0) { $0 + seconds(for: $1) }
    }

    public var totalSeconds: Double {
        classifiedSeconds + unmeasuredSeconds
    }

    /// Share of good + poor + absent time; nil for `unmeasured` or when nothing was classified.
    public func fraction(for state: PostureState) -> Double? {
        guard state != .unmeasured, classifiedSeconds > 0 else { return nil }
        return seconds(for: state) / classifiedSeconds
    }

    /// The state with the most time; ties follow `PostureState.tieBreakOrder`. Nil when nothing was recorded.
    public var dominantState: PostureState? {
        var best: PostureState?
        for state in PostureState.tieBreakOrder where seconds(for: state) > 0 {
            if let current = best, seconds(for: current) >= seconds(for: state) { continue }
            best = state
        }
        return best
    }
}
