import AppKit
import PostureCore

/// Draws the current pose over the alert's camera thumbnail, with the calibrated pose as a dashed ghost behind it,
/// so the gap between "where you were" and "where you are" is visible at a glance.
final class AlertLandmarkOverlay: CALayer {
    private static let lineWidth: CGFloat = 2.5
    private static let haloWidth: CGFloat = 5
    private static let pointRadius: CGFloat = 3.5
    private static let pointOutlineWidth: CGFloat = 1.5
    private static let ghostLineWidth: CGFloat = 2
    private static let ghostPointRadius: CGFloat = 5
    private static let ghostDash: [NSNumber] = [5, 4]
    private static let ghostAlpha: CGFloat = 0.8
    private static let goodColor = PostureTint.good.color.cgColor
    private static let issueColor = NSColor.systemRed.cgColor
    private static let outlineColor = NSColor.white.cgColor

    private let ghost = CAShapeLayer()
    private let halo = CAShapeLayer()
    private let lines = CAShapeLayer()
    private let points = CAShapeLayer()

    override init() {
        super.init()
        ghost.strokeColor = NSColor.white.withAlphaComponent(Self.ghostAlpha).cgColor
        ghost.lineWidth = Self.ghostLineWidth
        ghost.lineDashPattern = Self.ghostDash
        ghost.fillColor = nil
        halo.strokeColor = Self.outlineColor
        halo.lineWidth = Self.haloWidth
        halo.lineCap = .round
        halo.fillColor = nil
        lines.strokeColor = Self.issueColor
        lines.lineWidth = Self.lineWidth
        lines.lineCap = .round
        lines.fillColor = nil
        points.fillColor = Self.issueColor
        points.strokeColor = Self.outlineColor
        points.lineWidth = Self.pointOutlineWidth
        [ghost, halo, lines, points].forEach(addSublayer)
    }

    override init(layer: Any) {
        super.init(layer: layer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// `baseline` is the calibrated pose; it is slid onto the current shoulders before drawing.
    /// The pose is green when it is good right now, like the camera window's, and red otherwise;
    /// `forceGood` keeps it green while the banner praises a fixed posture.
    func render(_ analysis: FrameAnalysis, baseline: BodyLandmarks?, mirrored: Bool, forceGood: Bool = false) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        guard let landmarks = analysis.landmarks else {
            [ghost, halo, lines, points].forEach { $0.path = nil }
            return
        }
        let convert = AspectFitProjection(frameSize: analysis.frameSize, bounds: bounds, mirrored: mirrored).point
        ghost.path = baseline.map { Self.ghostPath($0.aligningShoulders(with: landmarks), convert: convert) }
        let color = forceGood || analysis.instantIssues.isEmpty ? Self.goodColor : Self.issueColor
        lines.strokeColor = color
        points.fillColor = color
        let linesPath = LandmarkOverlay.linesPath(landmarks, convert: convert)
        halo.path = linesPath
        lines.path = linesPath
        points.path = Self.circles(around: landmarks.allPoints, radius: Self.pointRadius, convert: convert)
    }

    private static func ghostPath(_ ghost: BodyLandmarks, convert: (CGPoint) -> CGPoint) -> CGPath {
        let path = CGMutablePath()
        path.addPath(LandmarkOverlay.linesPath(ghost, convert: convert))
        let head = [ghost.nose].compactMap { $0 } + ghost.ears
        path.addPath(circles(around: head, radius: ghostPointRadius, convert: convert))
        return path
    }

    private static func circles(around points: [CGPoint], radius: CGFloat, convert: (CGPoint) -> CGPoint) -> CGPath {
        let path = CGMutablePath()
        for point in points {
            path.addEllipse(in: CGRect(center: convert(point), radius: radius))
        }
        return path
    }
}
