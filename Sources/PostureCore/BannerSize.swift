/// How large the alert banner at the top of the screen is. Large is the banner's original size.
public enum BannerSize: String, CaseIterable, Codable {
    case small
    case medium
    case large

    public var title: String {
        switch self {
        case .small: "작게"
        case .medium: "보통"
        case .large: "크게"
        }
    }
}
