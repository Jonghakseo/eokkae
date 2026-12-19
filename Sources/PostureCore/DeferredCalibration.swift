/// Holds a calibration asked for before the camera runs, e.g. while the permission prompt is still up,
/// so the five seconds start with the first frames instead of running out while nobody can be seen.
public struct DeferredCalibration: Equatable {
    public private(set) var isPending = false

    public init() {}

    /// Returns true when calibration can start now; otherwise it waits for `cameraStarted()`.
    public mutating func request(cameraIsRunning: Bool) -> Bool {
        guard cameraIsRunning else {
            isPending = true
            return false
        }
        isPending = false
        return true
    }

    /// Returns true when a calibration was waiting for the camera and should start now.
    public mutating func cameraStarted() -> Bool {
        defer { isPending = false }
        return isPending
    }

    /// The camera was paused, refused, or failed: the waiting calibration is dropped.
    public mutating func cancel() {
        isPending = false
    }
}
