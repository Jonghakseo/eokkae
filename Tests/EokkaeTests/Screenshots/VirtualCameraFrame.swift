import CoreGraphics
import PostureCore

/// A made-up camera picture for the App Store screenshots: a flat illustration of a person at a desk in a plain room,
/// drawn in code, with the body landmarks the drawing puts where Vision would find them. No camera, no photo.
///
/// The picture is drawn as the mirrored preview shows it (the person's left on the viewer's left). The landmarks are in
/// the camera frame's own coordinates, like `BodyLandmarksDetector`'s: Vision's normalized space, origin at the bottom
/// left, x not mirrored. The overlays mirror them back (`AspectFitProjection(mirrored: true)`).
struct VirtualCameraFrame {
    enum Pose {
        case upright
        /// Turtle neck as a front camera sees it: the head comes toward the screen, so it looks bigger,
        /// and sinks toward the shoulders.
        case turtle
    }

    /// A 3:4 portrait frame, like the default "세로" camera framing.
    static let size = CGSize(width: 1200, height: 1600)

    private enum Body {
        static let centerX: CGFloat = 600
        static let shoulderY: CGFloat = 576
        static let shoulderHalfWidth: CGFloat = 288
        static let headCenterY: CGFloat = 1008
        static let headHalfWidth: CGFloat = 135
        static let headHalfHeight: CGFloat = 170
        static let eyeOffset = CGPoint(x: 52, y: 5)
        static let noseOffset = CGPoint(x: 0, y: -45)
        static let earOffset = CGPoint(x: 134, y: -15)
        /// How much bigger the head looks when it comes toward the screen: the alert says "18% 화면에 가까워요".
        static let turtleHeadScale: CGFloat = 1.18
        /// How far the head sinks; small enough not to count as slouching too.
        static let turtleHeadDrop: CGFloat = 90
    }

    let pose: Pose

    private var headScale: CGFloat { pose == .turtle ? Body.turtleHeadScale : 1 }
    private var headCenter: CGPoint {
        CGPoint(x: Body.centerX, y: Body.headCenterY - (pose == .turtle ? Body.turtleHeadDrop : 0))
    }

    /// A point on the face, given relative to the head's center at the upright head's size.
    private func face(_ offset: CGPoint, mirrorX: Bool = false) -> CGPoint {
        CGPoint(x: headCenter.x + (mirrorX ? -offset.x : offset.x) * headScale, y: headCenter.y + offset.y * headScale)
    }

    // MARK: - Landmarks

    var landmarks: BodyLandmarks {
        // On the mirrored picture the person's left side is on the viewer's left.
        BodyLandmarks(
            leftShoulder: frame(CGPoint(x: Body.centerX - Body.shoulderHalfWidth, y: Body.shoulderY)),
            rightShoulder: frame(CGPoint(x: Body.centerX + Body.shoulderHalfWidth, y: Body.shoulderY)),
            nose: frame(face(Body.noseOffset)),
            leftEye: frame(face(Body.eyeOffset, mirrorX: true)),
            rightEye: frame(face(Body.eyeOffset)),
            leftEar: frame(face(Body.earOffset, mirrorX: true)),
            rightEar: frame(face(Body.earOffset))
        )
    }

    /// From a pixel of the mirrored picture to Vision's normalized, unmirrored camera frame coordinates.
    private func frame(_ pixel: CGPoint) -> CGPoint {
        CGPoint(x: 1 - pixel.x / Self.size.width, y: pixel.y / Self.size.height)
    }

    // MARK: - Drawing

    func render() -> CGImage? {
        guard let context = CGContext(
            data: nil, width: Int(Self.size.width), height: Int(Self.size.height), bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        drawRoom(in: context)
        drawBody(in: context)
        drawHead(in: context)
        return context.makeImage()
    }

    private enum Palette {
        static let wallTop = rgb(0.86, 0.89, 0.93)
        static let wallBottom = rgb(0.78, 0.82, 0.87)
        static let windowFrame = rgb(0.95, 0.96, 0.97)
        static let skyTop = rgb(0.70, 0.83, 0.95)
        static let skyBottom = rgb(0.88, 0.94, 0.99)
        static let shelf = rgb(0.72, 0.62, 0.52)
        static let pot = rgb(0.86, 0.55, 0.42)
        static let potRim = rgb(0.78, 0.48, 0.36)
        static let leaf = rgb(0.38, 0.62, 0.43)
        static let leafDark = rgb(0.30, 0.52, 0.36)
        static let skin = rgb(0.97, 0.82, 0.69)
        static let skinShade = rgb(0.90, 0.72, 0.59)
        static let hair = rgb(0.24, 0.18, 0.15)
        static let shirt = rgb(0.27, 0.55, 0.62)
        static let shirtShade = rgb(0.22, 0.47, 0.54)
        static let eye = rgb(0.17, 0.13, 0.12)
        static let mouth = rgb(0.62, 0.30, 0.28)
        static let cheek = CGColor(srgbRed: 0.96, green: 0.55, blue: 0.52, alpha: 0.28)
    }

    private static func rgb(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> CGColor {
        CGColor(srgbRed: red, green: green, blue: blue, alpha: 1)
    }

    private func drawRoom(in context: CGContext) {
        let bounds = CGRect(origin: .zero, size: Self.size)
        fillGradient(in: context, rect: bounds, top: Palette.wallTop, bottom: Palette.wallBottom)

        // A plain window on the left.
        let window = CGRect(x: 70, y: 1020, width: 360, height: 430)
        fill(in: context, CGPath(roundedRect: window, cornerWidth: 18, cornerHeight: 18, transform: nil), Palette.windowFrame)
        let glass = window.insetBy(dx: 22, dy: 22)
        context.saveGState()
        context.addPath(CGPath(roundedRect: glass, cornerWidth: 8, cornerHeight: 8, transform: nil))
        context.clip()
        fillGradient(in: context, rect: glass, top: Palette.skyTop, bottom: Palette.skyBottom)
        context.restoreGState()
        fill(in: context, CGPath(rect: CGRect(x: window.midX - 9, y: glass.minY, width: 18, height: glass.height), transform: nil), Palette.windowFrame)
        fill(in: context, CGPath(rect: CGRect(x: glass.minX, y: window.midY - 9, width: glass.width, height: 18), transform: nil), Palette.windowFrame)

        // A shelf with a potted plant on the right.
        fill(in: context, CGPath(rect: CGRect(x: 900, y: 700, width: 300, height: 22), transform: nil), Palette.shelf)
        drawPlant(in: context, potCenterX: 1080, shelfY: 722)
    }

    private func drawPlant(in context: CGContext, potCenterX x: CGFloat, shelfY y: CGFloat) {
        let leaves: [(CGPoint, CGFloat, CGColor)] = [
            (CGPoint(x: x - 70, y: y + 210), 0.6, Palette.leafDark),
            (CGPoint(x: x + 72, y: y + 220), -0.6, Palette.leafDark),
            (CGPoint(x: x - 38, y: y + 270), 0.25, Palette.leaf),
            (CGPoint(x: x + 40, y: y + 280), -0.25, Palette.leaf),
            (CGPoint(x: x, y: y + 300), 0, Palette.leafDark),
        ]
        for (center, angle, color) in leaves {
            var transform = CGAffineTransform(translationX: center.x, y: center.y).rotated(by: angle)
            let leaf = CGPath(ellipseIn: CGRect(x: -34, y: -95, width: 68, height: 190), transform: &transform)
            fill(in: context, leaf, color)
        }
        let pot = CGMutablePath()
        pot.move(to: CGPoint(x: x - 60, y: y))
        pot.addLine(to: CGPoint(x: x + 60, y: y))
        pot.addLine(to: CGPoint(x: x + 80, y: y + 140))
        pot.addLine(to: CGPoint(x: x - 80, y: y + 140))
        pot.closeSubpath()
        fill(in: context, pot, Palette.pot)
        fill(in: context, CGPath(roundedRect: CGRect(x: x - 90, y: y + 120, width: 180, height: 36), cornerWidth: 8, cornerHeight: 8, transform: nil), Palette.potRim)
    }

    private func drawBody(in context: CGContext) {
        let x = Body.centerX
        // The neck runs from inside the shirt up to the middle of the head, so it shows whatever the head's height.
        let neck = CGRect(x: x - 56, y: Body.shoulderY, width: 112, height: headCenter.y - Body.shoulderY)
        fill(in: context, CGPath(roundedRect: neck, cornerWidth: 40, cornerHeight: 40, transform: nil), Palette.skinShade)

        let shirt = CGMutablePath()
        shirt.move(to: CGPoint(x: x - 430, y: 0))
        shirt.addCurve(to: CGPoint(x: x - 300, y: 612), control1: CGPoint(x: x - 420, y: 360), control2: CGPoint(x: x - 410, y: 580))
        shirt.addCurve(to: CGPoint(x: x - 92, y: 650), control1: CGPoint(x: x - 220, y: 636), control2: CGPoint(x: x - 150, y: 644))
        shirt.addCurve(to: CGPoint(x: x + 92, y: 650), control1: CGPoint(x: x - 60, y: 560), control2: CGPoint(x: x + 60, y: 560))
        shirt.addCurve(to: CGPoint(x: x + 300, y: 612), control1: CGPoint(x: x + 150, y: 644), control2: CGPoint(x: x + 220, y: 636))
        shirt.addCurve(to: CGPoint(x: x + 430, y: 0), control1: CGPoint(x: x + 410, y: 580), control2: CGPoint(x: x + 420, y: 360))
        shirt.closeSubpath()
        fill(in: context, shirt, Palette.shirt)

        // The collar and the seams where the arms meet the body.
        context.saveGState()
        context.setLineCap(.round)
        context.setStrokeColor(Palette.shirtShade)
        context.setLineWidth(20)
        let collar = CGMutablePath()
        collar.move(to: CGPoint(x: x - 92, y: 646))
        collar.addCurve(to: CGPoint(x: x + 92, y: 646), control1: CGPoint(x: x - 60, y: 560), control2: CGPoint(x: x + 60, y: 560))
        context.addPath(collar)
        context.strokePath()
        context.setLineWidth(8)
        for side: CGFloat in [-1, 1] {
            let seam = CGMutablePath()
            seam.move(to: CGPoint(x: x + side * 300, y: 560))
            seam.addCurve(to: CGPoint(x: x + side * 320, y: 0), control1: CGPoint(x: x + side * 290, y: 380), control2: CGPoint(x: x + side * 300, y: 160))
            context.addPath(seam)
        }
        context.strokePath()
        context.restoreGState()
    }

    private func drawHead(in context: CGContext) {
        let s = headScale
        func ellipse(_ offset: CGPoint, _ halfWidth: CGFloat, _ halfHeight: CGFloat) -> CGPath {
            let middle = face(offset)
            return CGPath(ellipseIn: CGRect(x: middle.x - halfWidth * s, y: middle.y - halfHeight * s, width: halfWidth * 2 * s, height: halfHeight * 2 * s), transform: nil)
        }

        // Hair behind the head, showing around the top and the sides.
        fill(in: context, ellipse(CGPoint(x: 0, y: 28), Body.headHalfWidth + 16, Body.headHalfHeight + 6), Palette.hair)
        // Ears, centred on the ear landmarks.
        for side: CGFloat in [-1, 1] {
            fill(in: context, ellipse(CGPoint(x: side * (Body.earOffset.x + 4), y: Body.earOffset.y), 22, 34), Palette.skin)
            fill(in: context, ellipse(CGPoint(x: side * (Body.earOffset.x + 6), y: Body.earOffset.y), 10, 18), Palette.skinShade)
        }
        let faceShape = ellipse(.zero, Body.headHalfWidth, Body.headHalfHeight)
        fill(in: context, faceShape, Palette.skin)

        // A side-swept fringe, kept inside the face outline.
        context.saveGState()
        context.addPath(faceShape)
        context.clip()
        let fringe = CGMutablePath()
        fringe.move(to: face(CGPoint(x: -Body.headHalfWidth - 10, y: 40)))
        fringe.addCurve(to: face(CGPoint(x: Body.headHalfWidth + 10, y: 70)), control1: face(CGPoint(x: -60, y: 70)), control2: face(CGPoint(x: 40, y: 150)))
        fringe.addLine(to: face(CGPoint(x: Body.headHalfWidth + 10, y: Body.headHalfHeight + 20)))
        fringe.addLine(to: face(CGPoint(x: -Body.headHalfWidth - 10, y: Body.headHalfHeight + 20)))
        fringe.closeSubpath()
        fill(in: context, fringe, Palette.hair)
        context.restoreGState()

        // Cheeks, eyebrows, eyes, nose and a small smile.
        for side: CGFloat in [-1, 1] {
            fill(in: context, ellipse(CGPoint(x: side * 80, y: -52), 24, 16), Palette.cheek)
            fill(in: context, ellipse(CGPoint(x: side * Body.eyeOffset.x, y: Body.eyeOffset.y), 9, 12), Palette.eye)
            fill(in: context, ellipse(CGPoint(x: side * Body.eyeOffset.x + 3, y: Body.eyeOffset.y + 4), 3, 3), Palette.windowFrame)
        }
        context.saveGState()
        context.setLineCap(.round)
        context.setStrokeColor(Palette.hair)
        context.setLineWidth(8 * s)
        for side: CGFloat in [-1, 1] {
            let brow = CGMutablePath()
            brow.move(to: face(CGPoint(x: side * 34, y: 36)))
            brow.addQuadCurve(to: face(CGPoint(x: side * 72, y: 36)), control: face(CGPoint(x: side * 53, y: 46)))
            context.addPath(brow)
        }
        context.strokePath()
        context.setStrokeColor(Palette.skinShade)
        context.setLineWidth(7 * s)
        let nose = CGMutablePath()
        nose.move(to: face(CGPoint(x: -10, y: Body.noseOffset.y + 2)))
        nose.addQuadCurve(to: face(CGPoint(x: 10, y: Body.noseOffset.y + 2)), control: face(CGPoint(x: 0, y: Body.noseOffset.y - 8)))
        context.addPath(nose)
        context.strokePath()
        context.setStrokeColor(Palette.mouth)
        context.setLineWidth(7 * s)
        let mouth = CGMutablePath()
        mouth.move(to: face(CGPoint(x: -28, y: -92)))
        mouth.addQuadCurve(to: face(CGPoint(x: 28, y: -92)), control: face(CGPoint(x: 0, y: -114)))
        context.addPath(mouth)
        context.strokePath()
        context.restoreGState()
    }

    private func fill(in context: CGContext, _ path: CGPath, _ color: CGColor) {
        context.addPath(path)
        context.setFillColor(color)
        context.fillPath()
    }

    private func fillGradient(in context: CGContext, rect: CGRect, top: CGColor, bottom: CGColor) {
        guard let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [top, bottom] as CFArray, locations: [0, 1]) else { return }
        context.saveGState()
        context.clip(to: rect)
        context.drawLinearGradient(gradient, start: CGPoint(x: rect.midX, y: rect.maxY), end: CGPoint(x: rect.midX, y: rect.minY), options: [])
        context.restoreGState()
    }
}
