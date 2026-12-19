public enum Sensitivity: String, CaseIterable, Codable {
    case low
    case medium
    case high

    public var thresholds: PostureThresholds {
        PostureThresholds.standard.scaled(by: toleranceFactor)
    }

    public var title: String {
        switch self {
        case .low: "느슨하게 (확실히 나쁠 때만)"
        case .medium: "보통"
        case .high: "엄격하게 (조금만 흐트러져도)"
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
