import Foundation

public struct CameraProfile: Equatable {
    // The camera stays on; posture is checked once per second, every two seconds when nobody is there.
    public static let active = CameraProfile(frameRate: 2, analysisInterval: 1.0)
    public static let idle = CameraProfile(frameRate: 1, analysisInterval: 2.0)
    /// The camera window: smooth video and a live readout.
    public static let preview = CameraProfile(frameRate: 15, analysisInterval: 0.2)
    /// The alert banner's small video: the drawn pose still follows the user, at a fraction of the window's cost.
    public static let bannerPreview = CameraProfile(frameRate: 10, analysisInterval: 0.5)
    public static let bannerPreviewLowPower = CameraProfile(frameRate: 5, analysisInterval: 1.0)

    public let frameRate: Int32
    public let analysisInterval: TimeInterval
}

public enum CameraMode: Equatable {
    case active
    case idle
    case preview
    case bannerPreview(lowPower: Bool)

    public var profile: CameraProfile {
        switch self {
        case .active: .active
        case .idle: .idle
        case .preview: .preview
        case .bannerPreview(let lowPower): lowPower ? .bannerPreviewLowPower : .bannerPreview
        }
    }

    /// The camera window wins over everything, then the alert banner (slowed down in Low Power Mode),
    /// then Low Power Mode or a long absence, which both idle the camera.
    public static func resolve(
        isCameraWindowOpen: Bool,
        isBannerShowing: Bool,
        isLowPower: Bool,
        absentFor: TimeInterval?
    ) -> CameraMode {
        if isCameraWindowOpen { return .preview }
        if isBannerShowing { return .bannerPreview(lowPower: isLowPower) }
        let isAbsentLong = absentFor.map { $0 >= MonitorTiming.Camera.idleAfter } ?? false
        return isAbsentLong || isLowPower ? .idle : .active
    }
}
