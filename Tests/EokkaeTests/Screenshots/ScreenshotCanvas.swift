import AppKit
import EokkaeArt
@testable import Eokkae

/// A 2880 × 1800 opaque picture laid out in 1440 × 900 points with the origin at the top left: the brand background,
/// a plain menu bar with only a clock and Eokkae's icon, and helpers to place titles and rendered app UI.
@MainActor
final class ScreenshotCanvas {
    static let size = CGSize(width: 1440, height: 900)
    static let scale: CGFloat = 2
    static let menuBarHeight: CGFloat = 26

    private static let backgroundTop = NSColor(srgbRed: 0.18, green: 0.27, blue: 0.47, alpha: 1)
    private static let backgroundBottom = NSColor(srgbRed: 0.06, green: 0.10, blue: 0.22, alpha: 1)
    private static let clockFont = NSFont.systemFont(ofSize: 13, weight: .medium)
    private static let menuBarPadding: CGFloat = 16
    private static let menuBarSpacing: CGFloat = 18
    private static let statusIconSize: CGFloat = 18

    let context: CGContext
    private let graphics: NSGraphicsContext

    init() throws {
        // No alpha channel: App Store Connect takes screenshots without transparency.
        context = try require(CGContext(
            data: nil, width: Int(Self.size.width * Self.scale), height: Int(Self.size.height * Self.scale),
            bitsPerComponent: 8, bytesPerRow: 0, space: OffscreenRenderer.colorSpace,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ))
        context.translateBy(x: 0, y: Self.size.height * Self.scale)
        context.scaleBy(x: Self.scale, y: -Self.scale)
        graphics = NSGraphicsContext(cgContext: context, flipped: true)
        drawBackground()
    }

    func makeImage() throws -> CGImage {
        try require(context.makeImage())
    }

    /// Runs AppKit drawing (text, NSImage) in the canvas's top-left coordinates.
    func appKit(_ draw: () -> Void) {
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = graphics
        draw()
        NSGraphicsContext.restoreGraphicsState()
    }

    // MARK: - Background and menu bar

    /// A plain vertical gradient: a radial glow would be dithered into noise that makes the PNGs several times larger.
    private func drawBackground() {
        let bounds = CGRect(origin: .zero, size: Self.size)
        if let gradient = CGGradient(colorsSpace: OffscreenRenderer.colorSpace, colors: [Self.backgroundTop.cgColor, Self.backgroundBottom.cgColor] as CFArray, locations: [0, 1]) {
            context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: bounds.maxY), options: [])
        }
    }

    /// Draws the menu bar and returns the frame of Eokkae's status item.
    @discardableResult
    func drawMenuBar(icon: StatusIcon.Key, clock: String, highlighted: Bool = false) -> CGRect {
        let bar = CGRect(x: 0, y: 0, width: Self.size.width, height: Self.menuBarHeight)
        context.setFillColor(NSColor.white.withAlphaComponent(0.10).cgColor)
        context.fill(bar)
        context.setFillColor(NSColor.black.withAlphaComponent(0.25).cgColor)
        context.fill(CGRect(x: 0, y: bar.maxY - 0.5, width: bar.width, height: 0.5))

        let clockText = NSAttributedString(string: clock, attributes: [.font: Self.clockFont, .foregroundColor: NSColor.white])
        let clockSize = clockText.size()
        let clockOrigin = CGPoint(x: bar.maxX - Self.menuBarPadding - clockSize.width, y: bar.midY - clockSize.height / 2)
        let iconRect = CGRect(
            x: clockOrigin.x - Self.menuBarSpacing - Self.statusIconSize,
            y: bar.midY - Self.statusIconSize / 2,
            width: Self.statusIconSize,
            height: Self.statusIconSize
        )
        let item = iconRect.insetBy(dx: -6, dy: -2)
        if highlighted {
            context.addPath(CGPath(roundedRect: item, cornerWidth: 5, cornerHeight: 5, transform: nil))
            context.setFillColor(NSColor.white.withAlphaComponent(0.25).cgColor)
            context.fillPath()
        }
        appKit {
            clockText.draw(at: clockOrigin)
            drawStatusIcon(icon, in: iconRect)
        }
        return item
    }

    /// The app's menu bar icon, drawn from its vector art at any size.
    func drawStatusIcon(_ key: StatusIcon.Key, in rect: CGRect) {
        let image = StatusIcon.image(for: key)
        appKit {
            image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        }
    }

    // MARK: - Text

    struct TextStyle {
        let font: NSFont
        let color: NSColor
        var alignment: NSTextAlignment = .center
        var lineSpacing: CGFloat = 6
    }

    static let title = TextStyle(font: .systemFont(ofSize: 54, weight: .bold), color: .white)
    static let subtitle = TextStyle(font: .systemFont(ofSize: 25, weight: .medium), color: NSColor.white.withAlphaComponent(0.78))

    /// Draws text wrapped to `width` with its top at `top`; returns the height it took.
    @discardableResult
    func drawText(_ text: String, style: TextStyle, x: CGFloat, top: CGFloat, width: CGFloat) -> CGFloat {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = style.alignment
        paragraph.lineSpacing = style.lineSpacing
        let string = NSAttributedString(string: text, attributes: [.font: style.font, .foregroundColor: style.color, .paragraphStyle: paragraph])
        let bounds = string.boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading])
        appKit {
            string.draw(with: CGRect(x: x, y: top, width: width, height: ceil(bounds.height)), options: [.usesLineFragmentOrigin, .usesFontLeading])
        }
        return ceil(bounds.height)
    }

    /// The centred title and subtitle under the menu bar; returns the y where the content below can start.
    func drawHeadline(_ title: String, _ subtitle: String, top: CGFloat = 86) -> CGFloat {
        let margin: CGFloat = 80
        let width = Self.size.width - margin * 2
        var y = top
        y += drawText(title, style: Self.title, x: margin, top: y, width: width)
        y += 14
        y += drawText(subtitle, style: Self.subtitle, x: margin, top: y, width: width)
        return y
    }

    // MARK: - Images

    /// Draws a rendered image in `rect` (points), right side up, with an optional drop shadow.
    func draw(_ image: CGImage, in rect: CGRect, shadow: Bool = true, cornerRadius: CGFloat = 0) {
        context.saveGState()
        if shadow {
            context.setShadow(offset: CGSize(width: 0, height: 18), blur: 50, color: NSColor.black.withAlphaComponent(0.45).cgColor)
        }
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        if cornerRadius > 0 {
            context.addPath(CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil))
            context.clip()
        }
        context.translateBy(x: rect.minX, y: rect.maxY)
        context.scaleBy(x: 1, y: -1)
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(origin: .zero, size: rect.size))
        context.endTransparencyLayer()
        context.restoreGState()
    }

    /// The size in points of an image rendered at `scale` pixels per point.
    static func pointSize(of image: CGImage, renderedAt scale: CGFloat) -> CGSize {
        CGSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale)
    }
}
