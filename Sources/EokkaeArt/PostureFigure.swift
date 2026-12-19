import CoreGraphics

/// A filled side-view silhouette of a seated person's upper body, facing right.
/// Built to read at menu bar size (18pt): a head with a forward jaw, the neck set
/// behind it, a flat back and a broad round shoulder dome on top of the torso.
public struct PostureFigure {
    public enum Pose {
        /// Ear over the shoulder, straight neck, open shoulders.
        case upright
        /// Head pushed forward and down, neck leaning forward, upper back rounded.
        case turtle
    }

    public struct Palette {
        public let body: CGColor
        public let accent: CGColor

        public init(body: CGColor, accent: CGColor) {
            self.body = body
            self.accent = accent
        }
    }

    /// Both poses are drawn in the same square design space so they share one scale.
    private static let designSide: CGFloat = 100

    private enum Size {
        static let headRadius: CGFloat = 15
        static let jawRadius: CGFloat = 10
        static let neckWidth: CGFloat = 15
        /// Band along the top of the shoulders in the detailed drawing; half of it falls inside the torso.
        static let shoulderBand: CGFloat = 14
    }

    /// A pose in design space (y up, figure faces right).
    private struct Skeleton {
        let head: CGPoint
        let jaw: CGPoint
        let neckBase: CGPoint
        let neckTop: CGPoint
        /// The torso outline is three joined Bezier curves, clockwise from the bottom of the back.
        let backBottom: CGPoint
        /// Up the back to the start of the shoulder dome.
        let back: Curve
        /// Over the top of the shoulders.
        let shoulder: Curve
        /// Down the chest.
        let chest: Curve

        static func make(_ pose: Pose) -> Skeleton {
            switch pose {
            case .upright: upright
            case .turtle: turtle
            }
        }

        private static let upright = Skeleton(
            head: CGPoint(x: 52, y: 81),
            jaw: CGPoint(x: 60, y: 72),
            neckBase: CGPoint(x: 45, y: 52),
            neckTop: CGPoint(x: 49, y: 73),
            backBottom: CGPoint(x: 18, y: 0),
            back: Curve(CGPoint(x: 18, y: 30), CGPoint(x: 20, y: 47), CGPoint(x: 26, y: 52)),
            shoulder: Curve(CGPoint(x: 38, y: 62), CGPoint(x: 62, y: 60), CGPoint(x: 70, y: 40)),
            chest: Curve(CGPoint(x: 74, y: 30), CGPoint(x: 75, y: 12), CGPoint(x: 75, y: 0))
        )

        private static let turtle = Skeleton(
            head: CGPoint(x: 80, y: 57),
            jaw: CGPoint(x: 88, y: 50),
            neckBase: CGPoint(x: 52, y: 46),
            neckTop: CGPoint(x: 76, y: 57),
            backBottom: CGPoint(x: 14, y: 0),
            back: Curve(CGPoint(x: 15, y: 20), CGPoint(x: 19, y: 40), CGPoint(x: 24, y: 48)),
            shoulder: Curve(CGPoint(x: 34, y: 64), CGPoint(x: 60, y: 60), CGPoint(x: 70, y: 34)),
            chest: Curve(CGPoint(x: 74, y: 24), CGPoint(x: 74, y: 10), CGPoint(x: 72, y: 0))
        )

        var torso: CGPath {
            let path = CGMutablePath()
            path.move(to: backBottom)
            back.add(to: path)
            shoulder.add(to: path)
            chest.add(to: path)
            path.closeSubpath()
            return path
        }

        var shoulderLine: CGPath {
            let path = CGMutablePath()
            path.move(to: back.end)
            shoulder.add(to: path)
            return path
        }
    }

    private struct Curve {
        let control1: CGPoint
        let control2: CGPoint
        let end: CGPoint

        init(_ control1: CGPoint, _ control2: CGPoint, _ end: CGPoint) {
            self.control1 = control1
            self.control2 = control2
            self.end = end
        }

        func add(to path: CGMutablePath) {
            path.addCurve(to: end, control1: control1, control2: control2)
        }
    }

    private let body: [CGPath]
    private let torso: CGPath
    private let shoulderLine: CGPath
    private let unit: CGFloat

    public init(pose: Pose, in rect: CGRect) {
        let skeleton = Skeleton.make(pose)
        let side = min(rect.width, rect.height)
        unit = side / Self.designSide
        var transform = CGAffineTransform(translationX: rect.midX - side / 2, y: rect.midY - side / 2)
            .scaledBy(x: unit, y: unit)
        func place(_ path: CGPath) -> CGPath { path.copy(using: &transform) ?? path }

        torso = place(skeleton.torso)
        shoulderLine = place(skeleton.shoulderLine)
        body = [
            torso,
            place(Self.capsule(from: skeleton.neckBase, to: skeleton.neckTop, width: Size.neckWidth)),
            place(Self.circle(skeleton.head, Size.headRadius)),
            place(Self.circle(skeleton.jaw, Size.jawRadius)),
        ]
    }

    /// One flat color, for the menu bar and the alert banner.
    public func drawGlyph(in context: CGContext, color: CGColor) {
        fillSilhouette(in: context, color: color)
    }

    /// The silhouette with the top of the shoulders picked out in the accent color, for the app icon.
    public func drawDetailed(in context: CGContext, palette: Palette) {
        fillSilhouette(in: context, color: palette.body)
        context.saveGState()
        context.setShadow(offset: .zero, blur: 0, color: nil)
        context.addPath(torso)
        context.clip()
        context.setLineCap(.round)
        context.setStrokeColor(palette.accent)
        context.setLineWidth(unit * Size.shoulderBand)
        context.addPath(shoulderLine)
        context.strokePath()
        context.restoreGState()
    }

    /// The parts overlap, so they are filled opaque in one transparency layer
    /// and the color's alpha is applied to the layer as a whole.
    private func fillSilhouette(in context: CGContext, color: CGColor) {
        context.saveGState()
        context.setAlpha(color.alpha)
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        context.setFillColor(color.copy(alpha: 1) ?? color)
        for part in body {
            fill(part, in: context)
        }
        context.endTransparencyLayer()
        context.restoreGState()
    }

    /// Parts are filled one at a time so overlapping parts never punch holes in each other.
    private func fill(_ path: CGPath, in context: CGContext) {
        context.addPath(path)
        context.fillPath()
    }

    private static func capsule(from start: CGPoint, to end: CGPoint, width: CGFloat) -> CGPath {
        let line = CGMutablePath()
        line.move(to: start)
        line.addLine(to: end)
        return line.copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 1)
    }

    private static func circle(_ center: CGPoint, _ radius: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2), transform: nil)
    }
}
