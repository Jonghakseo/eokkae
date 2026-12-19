public enum PostureSample: Equatable {
    case measured(Set<PostureIssue>)
    /// Nobody in front of the camera.
    case absent
    /// Someone is there but posture could not be judged yet (calibrating, awaiting calibration).
    case unmeasured
}
