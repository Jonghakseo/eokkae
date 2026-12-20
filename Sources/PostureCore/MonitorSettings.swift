import Foundation

public struct MonitorSettings: Codable, Equatable {
    public static let defaultSensitivity = Sensitivity.medium
    public static let defaultAlertDelay = AlertDelay.oneMinute
    public static let defaultCameraFraming = CameraFraming.portrait
    public static let defaultAlertSound = AlertSound.funk
    public static let defaultBannerSize = BannerSize.medium
    public static let defaultBannerShowsCamera = true

    public var sensitivity: Sensitivity
    public var alertDelay: AlertDelay
    public var alertSound: AlertSound
    public var bannerSize: BannerSize
    /// Whether a posture alert's banner carries the live camera picture; without it the banner shows a posture icon.
    public var bannerShowsCamera = defaultBannerShowsCamera
    public var cameraFraming: CameraFraming
    public var baselines: [CameraFraming: PostureMetrics]
    /// The pose saved at calibration, drawn as a ghost behind the current one (in the window and on the alert).
    /// Missing for calibrations made before it existed.
    public var baselineLandmarks: [CameraFraming: BodyLandmarks]

    public init(
        sensitivity: Sensitivity = defaultSensitivity,
        alertDelay: AlertDelay = defaultAlertDelay,
        baseline: PostureMetrics? = nil,
        cameraFraming: CameraFraming = defaultCameraFraming,
        alertSound: AlertSound = defaultAlertSound,
        bannerSize: BannerSize = defaultBannerSize
    ) {
        self.sensitivity = sensitivity
        self.alertDelay = alertDelay
        self.alertSound = alertSound
        self.bannerSize = bannerSize
        self.cameraFraming = cameraFraming
        baselines = [:]
        baselines[cameraFraming] = baseline
        baselineLandmarks = [:]
    }

    private enum CodingKeys: String, CodingKey {
        case sensitivity
        case alertDelay
        case alertSound
        case bannerSize
        case bannerShowsCamera
        case cameraFraming
        case baselines
        case baselineLandmarks
        case legacyBaseline = "baseline"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sensitivity = try container.decode(Sensitivity.self, forKey: .sensitivity)
        alertDelay = try container.decodeIfPresent(AlertDelay.self, forKey: .alertDelay) ?? Self.defaultAlertDelay
        alertSound = try container.decodeIfPresent(AlertSound.self, forKey: .alertSound) ?? Self.defaultAlertSound
        bannerSize = try container.decodeIfPresent(BannerSize.self, forKey: .bannerSize) ?? Self.defaultBannerSize
        bannerShowsCamera = try container.decodeIfPresent(Bool.self, forKey: .bannerShowsCamera) ?? Self.defaultBannerShowsCamera
        cameraFraming = try container.decodeIfPresent(CameraFraming.self, forKey: .cameraFraming) ?? Self.defaultCameraFraming
        baselines = try container.decodeIfPresent([CameraFraming: PostureMetrics].self, forKey: .baselines) ?? [:]
        baselineLandmarks = try container.decodeIfPresent([CameraFraming: BodyLandmarks].self, forKey: .baselineLandmarks) ?? [:]
        try mergeLegacyBaseline(from: container)
    }

    private mutating func mergeLegacyBaseline(from container: KeyedDecodingContainer<CodingKeys>) throws {
        guard let legacy = try container.decodeIfPresent(PostureMetrics.self, forKey: .legacyBaseline) else { return }
        baselines[cameraFraming] = legacy
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(sensitivity, forKey: .sensitivity)
        try container.encode(alertDelay, forKey: .alertDelay)
        try container.encode(alertSound, forKey: .alertSound)
        try container.encode(bannerSize, forKey: .bannerSize)
        try container.encode(bannerShowsCamera, forKey: .bannerShowsCamera)
        try container.encode(cameraFraming, forKey: .cameraFraming)
        try container.encode(baselines, forKey: .baselines)
        try container.encode(baselineLandmarks, forKey: .baselineLandmarks)
    }

    public var baseline: PostureMetrics? {
        get { baselines[cameraFraming] }
        set { baselines[cameraFraming] = newValue }
    }

    public var baselineLandmark: BodyLandmarks? {
        get { baselineLandmarks[cameraFraming] }
        set { baselineLandmarks[cameraFraming] = newValue }
    }

    public var isCalibrated: Bool {
        baseline != nil
    }
}
