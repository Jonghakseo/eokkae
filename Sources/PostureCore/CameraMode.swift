import Foundation

public struct CameraProfile: Equatable {
    // The camera stays on; posture is checked once per second, every two seconds when nobody is there.
    public static let active = CameraProfile(frameRate: 2, analysisInterval: 1.0)
    public static let idle = CameraProfile(frameRate: 1, analysisInterval: 2.0)
    /// The app window's camera: smooth video and a live readout.
    public static let preview = CameraProfile(frameRate: 15, analysisInterval: 0.2)
    /// The same with nobody to watch it closely: still a moving picture, at a third of the cost.
    public static let previewLowPower = CameraProfile(frameRate: 5, analysisInterval: 0.5)
    /// The alert banner's small video: the drawn pose still follows the user, at a fraction of the window's cost.
    public static let bannerPreview = CameraProfile(frameRate: 10, analysisInterval: 0.5)
    public static let bannerPreviewLowPower = CameraProfile(frameRate: 5, analysisInterval: 1.0)

    public let frameRate: Int32
    public let analysisInterval: TimeInterval
}

public enum CameraMode: Equatable {
    case active
    case idle
    case preview(lowPower: Bool)
    case bannerPreview(lowPower: Bool)

    public var profile: CameraProfile {
        switch self {
        case .active: .active
        case .idle: .idle
        case .preview(let lowPower): lowPower ? .previewLowPower : .preview
        case .bannerPreview(let lowPower): lowPower ? .bannerPreviewLowPower : .bannerPreview
        }
    }

    /// The app window showing the camera wins over everything, then the alert banner; both slow down in Low
    /// Power Mode, and the window also once nobody has been there for a while (it may stay open all day).
    /// Without either, Low Power Mode or a long absence idle the camera.
    public static func resolve(
        isWindowShowingCamera: Bool,
        isBannerShowing: Bool,
        isLowPower: Bool,
        absentFor: TimeInterval?
    ) -> CameraMode {
        let isAbsentLong = absentFor.map { $0 >= MonitorTiming.Camera.idleAfter } ?? false
        if isWindowShowingCamera { return .preview(lowPower: isLowPower || isAbsentLong) }
        if isBannerShowing { return .bannerPreview(lowPower: isLowPower) }
        return isAbsentLong || isLowPower ? .idle : .active
    }
}
