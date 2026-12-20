public enum CameraFraming: String, CaseIterable, Codable {
    case portrait
    case landscape

    public var title: String {
        switch self {
        case .portrait: "세로"
        case .landscape: "가로"
        }
    }

    /// What the choice shows, under the picker.
    public var detail: String {
        switch self {
        case .portrait: "아래까지 보여요."
        case .landscape: "넓게 보여요."
        }
    }
}
