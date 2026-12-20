import AppKit
import EokkaeArt
import SwiftUI

/// The app's posture figure (the menu bar icon's drawing) at any size and color.
struct PostureGlyph: View {
    let pose: PostureFigure.Pose
    let color: NSColor
    let size: CGFloat

    var body: some View {
        Image(nsImage: .postureGlyph(pose: pose, size: NSSize(width: size, height: size), color: color))
            .accessibilityHidden(true)
    }
}
