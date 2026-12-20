import PostureCore

enum MonitorPhase: Equatable {
    case paused
    /// The camera permission prompt is up and has not been answered yet.
    case awaitingCameraPermission
    case cameraPermissionDenied
    case cameraUnavailable
    case personNotVisible
    case awaitingCalibration
    case calibrating
    /// Another app runs the camera; posture is not judged until it is done.
    case cameraShared
    case posture(sustained: Set<PostureIssue>, instant: Set<PostureIssue>)
}

struct MonitorSnapshot: Equatable {
    var phase: MonitorPhase
    var isCalibrated: Bool
    var alert: MonitorAlert? = nil
    var sittingMinutes = 0
    /// Calibration was asked for and starts once the camera runs, e.g. after the permission prompt is answered.
    var isCalibrationPending = false
    /// The camera was asked to start and has not answered yet.
    var isStarting = false

    var issues: Set<PostureIssue> {
        if case .posture(let sustained, _) = phase { return sustained }
        return []
    }

    var instantIssues: Set<PostureIssue> {
        if case .posture(_, let instant) = phase { return instant }
        return []
    }

    var hasInstantIssues: Bool {
        !instantIssues.isEmpty
    }

    /// The camera runs and sends frames: every phase but the ones where it is paused, refused or not there.
    var isCameraOn: Bool {
        switch phase {
        case .paused, .awaitingCameraPermission, .cameraPermissionDenied, .cameraUnavailable: false
        case .personNotVisible, .awaitingCalibration, .calibrating, .cameraShared, .posture: true
        }
    }
}
