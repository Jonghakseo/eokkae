public enum CameraFraming: String, CaseIterable, Codable {
    case portrait
    case landscape

    public var title: String {
        switch self {
        case .portrait: "세로 (아래까지 보임)"
        case .landscape: "가로 (넓게)"
        }
    }
}
