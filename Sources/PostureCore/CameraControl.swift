import Foundation

/// Who decides the camera's format and frame rate. The camera is shared by every app that uses it, so a format
/// set here also changes what a video call sends. When another app runs the camera, Eokkae leaves its settings
/// alone and analyses whatever frames arrive.
public enum CameraControl: Equatable {
    /// Eokkae sets the format and the slow frame rate that save battery.
    case ours
    /// Another app runs the camera; Eokkae changes nothing on the device.
    case yielded
}

public struct CameraControlPolicy: Equatable {
    /// How often a yielded camera looks again whether the other app has finished.
    public static let reclaimCheckInterval: TimeInterval = 60

    public private(set) var control = CameraControl.ours

    public init() {}

    public var mayConfigureDevice: Bool {
        control == .ours
    }

    /// Before Eokkae's own session runs, the system can tell whether any other process runs the camera.
    /// Unknown (the query failed) keeps the old behaviour of configuring the camera.
    public mutating func sessionWillStart(othersRunning: Bool?) {
        control = othersRunning == true ? .yielded : .ours
    }

    /// The device's format or frame rate changed, and the new values are not the ones Eokkae applied:
    /// another app configured the camera. Returns true when this call gave the camera up.
    @discardableResult
    public mutating func deviceChanged(matchesApplied: Bool) -> Bool {
        guard control == .ours, !matchesApplied else { return false }
        control = .yielded
        return true
    }

    /// A reclaim check stops Eokkae's session for a moment so the system's answer is about the others only.
    /// Returns true when the camera is Eokkae's again and should get Eokkae's settings back.
    @discardableResult
    public mutating func reclaimChecked(othersRunning: Bool?) -> Bool {
        guard control == .yielded, othersRunning == false else { return false }
        control = .ours
        return true
    }
}
