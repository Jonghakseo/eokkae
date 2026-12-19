import AppKit
import PostureCore
import EokkaeArt

enum StatusIcon {
    enum Key: Equatable {
        case paused
        case cameraUnavailable
        case personNotVisible
        case calibrating
        case good
        case issue
    }

    private static let glyphSize = NSSize(width: 18, height: 18)
    private static let glyphInset: CGFloat = 0.5
    private static let pausedAlpha: CGFloat = 0.45
    private static let symbolPointSize: CGFloat = 16
    /// The new-version dot in the top right corner, with a clear ring that keeps it apart from the glyph.
    private static let badgeDiameter: CGFloat = 6
    private static let badgeRing: CGFloat = 1.5
    private static let badgeColor = NSColor.systemRed

    static func key(for snapshot: MonitorSnapshot) -> Key {
        switch snapshot.phase {
        case .paused, .cameraShared: .paused
        case .awaitingCameraPermission, .cameraPermissionDenied, .cameraUnavailable: .cameraUnavailable
        case .personNotVisible: .personNotVisible
        case .awaitingCalibration, .calibrating: .calibrating
        case .posture: snapshot.hasInstantIssues ? .issue : .good
        }
    }

    /// `badged` adds the dot that says a new version is waiting (UpdateReminder). On a template icon the dot takes
    /// the menu bar's color like the rest of it; on a colored one it is red.
    static func image(for key: Key, badged: Bool) -> NSImage {
        let base = image(for: key)
        return badged ? badge(base) : base
    }

    static func image(for key: Key) -> NSImage {
        switch key {
        case .paused: figure(.upright, color: .labelColor.withAlphaComponent(pausedAlpha), template: true)
        case .cameraUnavailable: symbol("video.slash")
        case .personNotVisible: figure(.upright, color: .labelColor, template: true)
        case .calibrating: symbol("scope")
        case .good: figure(.upright, color: PostureTint.good.color, template: false)
        case .issue: figure(.turtle, color: PostureTint.issue.color, template: false)
        }
    }

    private static func figure(_ pose: PostureFigure.Pose, color: NSColor, template: Bool) -> NSImage {
        let image = NSImage.postureGlyph(pose: pose, size: glyphSize, color: color, inset: glyphInset)
        image.isTemplate = template
        return image
    }

    private static func badge(_ base: NSImage) -> NSImage {
        let size = NSSize(width: max(base.size.width, glyphSize.width), height: max(base.size.height, glyphSize.height))
        let template = base.isTemplate
        let image = NSImage(size: size, flipped: false) { rect in
            let baseRect = NSRect(
                x: (rect.width - base.size.width) / 2,
                y: (rect.height - base.size.height) / 2,
                width: base.size.width,
                height: base.size.height
            )
            base.draw(in: baseRect)
            let dot = NSRect(x: rect.maxX - badgeDiameter, y: rect.maxY - badgeDiameter, width: badgeDiameter, height: badgeDiameter)
            NSGraphicsContext.current?.compositingOperation = .clear
            NSBezierPath(ovalIn: dot.insetBy(dx: -badgeRing, dy: -badgeRing)).fill()
            NSGraphicsContext.current?.compositingOperation = .sourceOver
            (template ? NSColor.black : badgeColor).setFill()
            NSBezierPath(ovalIn: dot).fill()
            return true
        }
        image.isTemplate = template
        return image
    }

    private static func symbol(_ name: String) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: symbolPointSize, weight: .regular)
        let image = NSImage(systemSymbolName: name, accessibilityDescription: nil) ?? NSImage()
        let sized = image.withSymbolConfiguration(configuration) ?? image
        sized.isTemplate = true
        return sized
    }
}
