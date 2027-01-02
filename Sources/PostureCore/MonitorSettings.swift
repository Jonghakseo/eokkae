import Foundation

public struct MonitorSettings: Codable, Equatable {
    public static let defaultSensitivity = Sensitivity.medium
    public static let defaultAlertDelay = AlertDelay.oneMinute
    public static let defaultCameraFraming = CameraFraming.portrait
    public static let defaultAlertSound = AlertSound.funk
    public static let defaultBannerSize = BannerSize.medium
    public static let defaultBannerShowsCamera = true
    public static let defaultWindowShowsCamera = false

    public var sensitivity: Sensitivity
    public var alertDelay: AlertDelay
    public var alertSound: AlertSound
    public var bannerSize: BannerSize
    /// Whether a posture alert's banner carries the live camera picture; without it the banner shows a posture icon.
    public var bannerShowsCamera = defaultBannerShowsCamera
    /// Whether the app window shows the camera picture clearly. Blurred until the user asks for it, so opening the
    /// window does not put their face up by surprise; after that the last choice stays.
    public var windowShowsCamera = defaultWindowShowsCamera
    public var cameraFraming: CameraFraming
    /// Each camera view measures differently, so each has its own calibrations.
    private var presetsByFraming: [CameraFraming: PosturePresets] = [:]

    public init(
        sensitivity: Sensitivity = defaultSensitivity,
        alertDelay: AlertDelay = defaultAlertDelay,
        cameraFraming: CameraFraming = defaultCameraFraming,
        alertSound: AlertSound = defaultAlertSound,
        bannerSize: BannerSize = defaultBannerSize
    ) {
        self.sensitivity = sensitivity
        self.alertDelay = alertDelay
        self.alertSound = alertSound
        self.bannerSize = bannerSize
        self.cameraFraming = cameraFraming
    }

    private enum CodingKeys: String, CodingKey {
        case sensitivity
        case alertDelay
        case alertSound
        case bannerSize
        case bannerShowsCamera
        case windowShowsCamera
        case cameraFraming
        case presets
        // Before presets there was one calibration per camera view, and before that a single one.
        case legacyBaselines = "baselines"
        case legacyBaselineLandmarks = "baselineLandmarks"
        case legacyBaseline = "baseline"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sensitivity = try container.decode(Sensitivity.self, forKey: .sensitivity)
        alertDelay = try container.decodeIfPresent(AlertDelay.self, forKey: .alertDelay) ?? Self.defaultAlertDelay
        alertSound = try container.decodeIfPresent(AlertSound.self, forKey: .alertSound) ?? Self.defaultAlertSound
        bannerSize = try container.decodeIfPresent(BannerSize.self, forKey: .bannerSize) ?? Self.defaultBannerSize
        bannerShowsCamera = try container.decodeIfPresent(Bool.self, forKey: .bannerShowsCamera) ?? Self.defaultBannerShowsCamera
        windowShowsCamera = try container.decodeIfPresent(Bool.self, forKey: .windowShowsCamera) ?? Self.defaultWindowShowsCamera
        cameraFraming = try container.decodeIfPresent(CameraFraming.self, forKey: .cameraFraming) ?? Self.defaultCameraFraming
        if let saved = try container.decodeIfPresent([CameraFraming: PosturePresets].self, forKey: .presets) {
            presetsByFraming = saved
        } else {
            try adoptLegacyBaselines(from: container)
        }
    }

    /// A calibration saved before presets becomes the first preset of its camera view.
    private mutating func adoptLegacyBaselines(from container: KeyedDecodingContainer<CodingKeys>) throws {
        var baselines = try container.decodeIfPresent([CameraFraming: PostureMetrics].self, forKey: .legacyBaselines) ?? [:]
        let landmarks = try container.decodeIfPresent([CameraFraming: BodyLandmarks].self, forKey: .legacyBaselineLandmarks) ?? [:]
        if let single = try container.decodeIfPresent(PostureMetrics.self, forKey: .legacyBaseline) {
            baselines[cameraFraming] = single
        }
        for (framing, metrics) in baselines {
            presetsByFraming[framing, default: PosturePresets()].save(CalibrationResult(metrics: metrics, landmarks: landmarks[framing]))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(sensitivity, forKey: .sensitivity)
        try container.encode(alertDelay, forKey: .alertDelay)
        try container.encode(alertSound, forKey: .alertSound)
        try container.encode(bannerSize, forKey: .bannerSize)
        try container.encode(bannerShowsCamera, forKey: .bannerShowsCamera)
        try container.encode(windowShowsCamera, forKey: .windowShowsCamera)
        try container.encode(cameraFraming, forKey: .cameraFraming)
        try container.encode(presetsByFraming, forKey: .presets)
    }

    /// The calibrations of the current camera view.
    public var presets: PosturePresets {
        get { presetsByFraming[cameraFraming] ?? PosturePresets() }
        set { presetsByFraming[cameraFraming] = newValue }
    }

    public var baseline: PostureMetrics? { presets.selected?.metrics }

    public var baselineLandmark: BodyLandmarks? { presets.selected?.landmarks }

    public var isCalibrated: Bool {
        baseline != nil
    }
}
