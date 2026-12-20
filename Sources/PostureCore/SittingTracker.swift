import Foundation

/// How long the user has sat without a break.
///
/// A break is an absence of `breakDuration`. The pose detector sometimes sees a person for a few seconds in an empty
/// seat (a frame or two, held by the detection hold), so a return counts only once the user has been seen for
/// `returnConfirmation`; a shorter sighting neither ends a break in progress nor starts the clock again.
public struct SittingTracker {
    private let breakDuration: TimeInterval
    private let returnConfirmation: TimeInterval
    private var sittingSince: TimeInterval?
    private var absentSince: TimeInterval?
    private var presentSince: TimeInterval?

    public init(breakDuration: TimeInterval, returnConfirmation: TimeInterval = 0) {
        self.breakDuration = breakDuration
        self.returnConfirmation = returnConfirmation
    }

    public mutating func update(isPresent: Bool, at time: TimeInterval) -> TimeInterval {
        if isPresent {
            let since = presentSince ?? time
            presentSince = since
            // Before the first break there is nothing to confirm: the user sits from the first sighting.
            if absentSince == nil || time - since >= returnConfirmation {
                absentSince = nil
                sittingSince = sittingSince ?? since
            }
        } else {
            presentSince = nil
            let since = absentSince ?? time
            absentSince = since
            if time - since >= breakDuration {
                sittingSince = nil
            }
        }
        return sittingSince.map { time - $0 } ?? 0
    }

    public mutating func reset() {
        sittingSince = nil
        absentSince = nil
        presentSince = nil
    }
}
