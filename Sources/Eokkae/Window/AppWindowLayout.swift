import AppKit
import SwiftUI

enum AppWindowLayout {
    static let width: CGFloat = 920
    static let minimumHeight: CGFloat = 640
    static let maximumHeight: CGFloat = 1200
    static let sidebarWidth: CGFloat = 196
    static let panePadding: CGFloat = 28
    /// The title bar is transparent but still takes clicks in its 28 points, so the pane's controls start below it.
    static let paneTopPadding: CGFloat = 28
    static let paneBottomPadding: CGFloat = 16
    static let sectionSpacing: CGFloat = 16
    static let cardRadius: CGFloat = 12
    static let cardPadding: CGFloat = 14

    static let paneFill = Color(nsColor: color(light: NSColor(srgbRed: 0.961, green: 0.961, blue: 0.969, alpha: 1), dark: NSColor(white: 0.115, alpha: 1)))
    static let sidebarFill = Color(nsColor: color(light: NSColor(srgbRed: 0.902, green: 0.906, blue: 0.918, alpha: 1), dark: NSColor(white: 0.155, alpha: 1)))
    static let cardFill = Color(nsColor: color(light: .white, dark: NSColor(white: 0.17, alpha: 1)))
    static let hairline = Color(nsColor: .separatorColor)

    private static func color(light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light }
    }
}

extension PostureTint {
    var swiftUIColor: Color { Color(nsColor: color) }
}
