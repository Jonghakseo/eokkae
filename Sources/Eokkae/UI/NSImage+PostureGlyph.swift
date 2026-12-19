import AppKit
import EokkaeArt

extension NSImage {
    static func postureGlyph(pose: PostureFigure.Pose, size: NSSize, color: NSColor, inset: CGFloat = 0) -> NSImage {
        NSImage(size: size, flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            let figure = PostureFigure(pose: pose, in: rect.insetBy(dx: inset, dy: inset))
            figure.drawGlyph(in: context, color: color.cgColor)
            return true
        }
    }
}
