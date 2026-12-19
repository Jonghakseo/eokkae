import CoreGraphics
import PostureCore

/// Measurements of the alert banner at one banner size. Large is the layout the banner had before sizes existed.
struct BannerMetrics: Equatable {
    /// Height over width of the thumbnail until the first camera frame tells the real shape.
    static let defaultCameraAspectRatio: CGFloat = 4 / 3

    var cameraWidth: CGFloat
    var cameraCornerRadius: CGFloat
    var iconSize: CGFloat
    var titleFontSize: CGFloat
    var bodyFontSize: CGFloat
    var horizontalPadding: CGFloat
    var verticalPadding: CGFloat
    var spacing: CGFloat
    var cornerRadius: CGFloat
    var maxTextWidth: CGFloat
    var maxTextWidthBesideCamera: CGFloat
    /// Line widths and dot sizes of the pose drawn on the thumbnail, relative to the large banner's.
    var overlayScale: CGFloat

    static let large = BannerMetrics(
        cameraWidth: 200, cameraCornerRadius: 8, iconSize: 36, titleFontSize: 16, bodyFontSize: 13,
        horizontalPadding: 20, verticalPadding: 14, spacing: 14, cornerRadius: 14,
        maxTextWidth: 460, maxTextWidthBesideCamera: 440, overlayScale: 1
    )

    static let medium = BannerMetrics(
        cameraWidth: 120, cameraCornerRadius: 7, iconSize: 30, titleFontSize: 14, bodyFontSize: 12,
        horizontalPadding: 14, verticalPadding: 10, spacing: 12, cornerRadius: 12,
        maxTextWidth: 360, maxTextWidthBesideCamera: 340, overlayScale: 0.8
    )

    static let small = BannerMetrics(
        cameraWidth: 84, cameraCornerRadius: 6, iconSize: 24, titleFontSize: 13, bodyFontSize: 11,
        horizontalPadding: 10, verticalPadding: 8, spacing: 10, cornerRadius: 10,
        maxTextWidth: 320, maxTextWidthBesideCamera: 300, overlayScale: 0.65
    )

    /// The thumbnail keeps the camera frame's shape at this size's width.
    func cameraSize(for frameSize: CGSize) -> CGSize {
        let aspectRatio = frameSize.width > 0 && frameSize.height > 0
            ? frameSize.height / frameSize.width
            : Self.defaultCameraAspectRatio
        return CGSize(width: cameraWidth, height: (cameraWidth * aspectRatio).rounded())
    }
}

extension BannerSize {
    var metrics: BannerMetrics {
        switch self {
        case .small: .small
        case .medium: .medium
        case .large: .large
        }
    }
}
