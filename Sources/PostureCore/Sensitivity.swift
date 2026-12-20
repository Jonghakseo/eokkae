public enum Sensitivity: String, CaseIterable, Codable {
    case low
    case medium
    case high

    public var thresholds: PostureThresholds {
        PostureThresholds.standard.scaled(by: toleranceFactor)
    }

    public var title: String {
        switch self {
        case .low: "느슨하게"
        case .medium: "보통"
        case .high: "엄격하게"
        }
    }

    /// What the choice means, shown under the picker.
    public var detail: String {
        switch self {
        case .low: "확실히 나쁠 때만 문제 자세로 봐요."
        case .medium: "기준 자세에서 눈에 띄게 벗어나면 문제 자세로 봐요."
        case .high: "조금만 흐트러져도 문제 자세로 봐요."
        }
    }

    private static let lowToleranceFactor = 2.0
    private static let mediumToleranceFactor = 1.4
    private static let highToleranceFactor = 1.0

    private var toleranceFactor: Double {
        switch self {
        case .low: Self.lowToleranceFactor
        case .medium: Self.mediumToleranceFactor
        case .high: Self.highToleranceFactor
        }
    }
}
