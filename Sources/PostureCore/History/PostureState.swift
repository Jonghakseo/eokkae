/// What the user was doing during a stretch of recorded time.
///
/// `unmeasured` covers time the app saw someone but could not judge posture (calibrating,
/// awaiting calibration). Records written before absence was tracked kept "nobody in view"
/// as unmeasured too; those stay unmeasured rather than being guessed as absent.
public enum PostureState: CaseIterable, Hashable {
    case good
    case poor
    case absent
    case unmeasured

    /// Order used to break ties when picking a dominant state: posture first, so a stretch
    /// split evenly between sitting well/badly and being away still shows how the user sat.
    public static let tieBreakOrder: [PostureState] = [.poor, .good, .absent, .unmeasured]

    /// The three states the user cares about; `unmeasured` is reported separately.
    public static let classified: [PostureState] = [.good, .poor, .absent]
}
