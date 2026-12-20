import AppKit
import PostureCore

/// Draws the current pose over the camera picture, with the calibrated pose as a dashed ghost behind it,
/// so the gap between "where you were" and "where you are" is visible at a glance.
final class PoseOverlay: CALayer {
    private static let lineWidth: CGFloat = 2.5
    private static let haloWidth: CGFloat = 5
    private static let pointRadius: CGFloat = 3.5
    private static let pointOutlineWidth: CGFloat = 1.5
    private static let ghostLineWidth: CGFloat = 2
    private static let ghostPointRadius: CGFloat = 5
    private static let ghostDash: [NSNumber] = [5, 4]
    private static let ghostAlpha: CGFloat = 0.8
    private static let goodColor = PostureTint.good.color.cgColor
    private static let outlineColor = NSColor.white.cgColor

    /// The pose's color while the posture has an issue: one that stands out from what is behind the picture.
    private let issueColor: CGColor

    private let ghost = CAShapeLayer()
    private let halo = CAShapeLayer()
    private let lines = CAShapeLayer()
    private let points = CAShapeLayer()

    /// Shrinks lines and dots along with a smaller thumbnail; 1 is the large banner's drawing.
    var scale: CGFloat = 1 {
        didSet { applyScale() }
    }

    init(issueColor: NSColor) {
        self.issueColor = issueColor.cgColor
        super.init()
        ghost.strokeColor = NSColor.white.withAlphaComponent(Self.ghostAlpha).cgColor
        ghost.fillColor = nil
        halo.strokeColor = Self.outlineColor
        halo.lineCap = .round
        halo.fillColor = nil
        lines.lineCap = .round
        lines.fillColor = nil
        points.strokeColor = Self.outlineColor
        applyScale()
        [ghost, halo, lines, points].forEach(addSublayer)
    }

    private func applyScale() {
        ghost.lineWidth = Self.ghostLineWidth * scale
        ghost.lineDashPattern = Self.ghostDash.map { NSNumber(value: $0.doubleValue * scale) }
        halo.lineWidth = Self.haloWidth * scale
        lines.lineWidth = Self.lineWidth * scale
        points.lineWidth = Self.pointOutlineWidth * scale
    }

    override init(layer: Any) {
        issueColor = (layer as? PoseOverlay)?.issueColor ?? NSColor.systemRed.cgColor
        super.init(layer: layer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// `baseline` is the calibrated pose; it is slid onto the current shoulders before drawing.
    /// The pose is green when it is good right now and in the issue color otherwise;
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
        ghost.path = baseline.map {
            Self.ghostPath($0.aligningShoulders(with: landmarks), pointRadius: Self.ghostPointRadius * scale, convert: convert)
        }
        let color = forceGood || analysis.instantIssues.isEmpty ? Self.goodColor : issueColor
        lines.strokeColor = color
        points.fillColor = color
        let linesPath = Self.linesPath(landmarks, convert: convert)
        halo.path = linesPath
        lines.path = linesPath
        points.path = Self.circles(around: landmarks.allPoints, radius: Self.pointRadius * scale, convert: convert)
    }

    /// The shoulder line and the eye line.
    private static func linesPath(_ landmarks: BodyLandmarks, convert: (CGPoint) -> CGPoint) -> CGPath {
        let path = CGMutablePath()
        path.move(to: convert(landmarks.leftShoulder))
        path.addLine(to: convert(landmarks.rightShoulder))
        if let leftEye = landmarks.leftEye, let rightEye = landmarks.rightEye {
            path.move(to: convert(leftEye))
            path.addLine(to: convert(rightEye))
        }
        return path
    }

    private static func ghostPath(_ ghost: BodyLandmarks, pointRadius: CGFloat, convert: (CGPoint) -> CGPoint) -> CGPath {
        let path = CGMutablePath()
        path.addPath(linesPath(ghost, convert: convert))
        let head = [ghost.nose].compactMap { $0 } + ghost.ears
        path.addPath(circles(around: head, radius: pointRadius, convert: convert))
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
