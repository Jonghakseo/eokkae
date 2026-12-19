import Foundation

public struct CalibrationResult: Equatable {
    public let metrics: PostureMetrics
    /// Nil when the frames came without landmarks.
    public let landmarks: BodyLandmarks?

    public init(metrics: PostureMetrics, landmarks: BodyLandmarks?) {
        self.metrics = metrics
        self.landmarks = landmarks
    }
}

public struct MetricsCalibrator {
    public static let defaultMinimumSamples = 5

    private let duration: TimeInterval
    private let minimumSamples: Int
    private var startedAt: TimeInterval?
    private var samples: [PostureMetrics] = []
    private var landmarkSamples: [BodyLandmarks] = []

    public init(duration: TimeInterval, minimumSamples: Int = MetricsCalibrator.defaultMinimumSamples) {
        self.duration = duration
        self.minimumSamples = minimumSamples
    }

    public var isRunning: Bool {
        startedAt != nil
    }

    public mutating func start(at time: TimeInterval) {
        startedAt = time
        samples = []
        landmarkSamples = []
    }

    public mutating func cancel() {
        startedAt = nil
        samples = []
        landmarkSamples = []
    }

    public mutating func add(_ metrics: PostureMetrics, at time: TimeInterval) -> PostureMetrics? {
        add(metrics, landmarks: nil, at: time)?.metrics
    }

    public mutating func add(_ metrics: PostureMetrics, landmarks: BodyLandmarks?, at time: TimeInterval) -> CalibrationResult? {
        guard let startedAt else { return nil }
        samples.append(metrics)
        if let landmarks { landmarkSamples.append(landmarks) }
        guard time - startedAt >= duration, samples.count >= minimumSamples else { return nil }
        let result = CalibrationResult(metrics: Self.median(of: samples), landmarks: BodyLandmarks.median(of: landmarkSamples))
        cancel()
        return result
    }

    private static func median(of samples: [PostureMetrics]) -> PostureMetrics {
        PostureMetrics(
            shoulderTilt: samples.map(\.shoulderTilt).median() ?? 0,
            shoulderWidth: samples.map(\.shoulderWidth).median() ?? 0,
            headHeight: samples.compactMap(\.headHeight).median(),
            headTilt: samples.compactMap(\.headTilt).median(),
            headScale: samples.compactMap(\.headScale).median(),
            earLift: samples.compactMap(\.earLift).median()
        )
    }
}
