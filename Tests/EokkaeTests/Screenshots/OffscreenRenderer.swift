import AppKit

/// Draws views that are never put on screen into bitmaps, at a chosen resolution.
@MainActor
enum OffscreenRenderer {
    static let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

    static func makeContext(width: Int, height: Int) -> CGContext? {
        CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
    }

    /// Renders a layer-backed view's layer tree (layer colors, corners, shape layers and images included)
    /// with every layer's backing store raised to `scale`, so text stays sharp when the image is enlarged.
    static func layerImage(of view: NSView, scale: CGFloat) -> CGImage? {
        view.appearance = NSAppearance(named: .aqua)
        view.layoutSubtreeIfNeeded()
        view.window?.display()
        raiseResolution(of: view, to: scale)
        view.displayIfNeeded()
        guard let layer = view.layer,
              let context = makeContext(width: Int((view.bounds.width * scale).rounded()), height: Int((view.bounds.height * scale).rounded()))
        else { return nil }
        context.scaleBy(x: scale, y: scale)
        CATransaction.flush()
        layer.render(in: context)
        return context.makeImage()
    }

    /// Draws a view the AppKit way (its `draw(_:)` and its subviews'), which is what SwiftUI hosting views need.
    static func viewImage(of view: NSView, scale: CGFloat) -> CGImage? {
        view.appearance = NSAppearance(named: .aqua)
        view.layoutSubtreeIfNeeded()
        let bounds = view.bounds
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int((bounds.width * scale).rounded()),
            pixelsHigh: Int((bounds.height * scale).rounded()),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { return nil }
        rep.size = bounds.size
        view.cacheDisplay(in: bounds, to: rep)
        return rep.cgImage
    }

    static func dump(_ layer: CALayer, depth: Int) {
        print(String(repeating: "  ", count: depth), type(of: layer), layer.frame, layer.isHidden, layer.contents != nil, layer.delegate.map { String(describing: type(of: $0)) } ?? "-")
        layer.sublayers?.forEach { dump($0, depth: depth + 1) }
    }

    private static func raiseResolution(of view: NSView, to scale: CGFloat) {
        view.layer.map { raiseResolution(of: $0, to: scale) }
        view.needsDisplay = true
        view.subviews.forEach { raiseResolution(of: $0, to: scale) }
    }

    private static func raiseResolution(of layer: CALayer, to scale: CGFloat) {
        layer.contentsScale = scale
        // Only layers that draw themselves are redrawn; an image layer would lose its picture.
        if layer.delegate != nil { layer.setNeedsDisplay() }
        layer.sublayers?.forEach { raiseResolution(of: $0, to: scale) }
    }
}
