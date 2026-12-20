import AppKit
import PostureCore
import SwiftUI

/// The live camera with the current pose drawn over it, and the calibrated pose behind it as a dashed ghost.
struct CameraFeed: NSViewRepresentable {
    /// The pose drawing was sized for the alert banner's thumbnail; the card is larger.
    private static let overlayScale: CGFloat = 1.3

    let model: AppWindowModel
    let analysis: FrameAnalysis?
    let baseline: BodyLandmarks?

    func makeNSView(context: Context) -> CameraFeedView {
        let view = CameraFeedView(issueColor: PostureTint.issue.color)
        view.overlay.scale = Self.overlayScale
        if let still = model.cameraStill {
            view.showStill(still)
        } else {
            view.attach(model.makePreviewLayer())
        }
        return view
    }

    func updateNSView(_ view: CameraFeedView, context: Context) {
        if let analysis {
            view.render(analysis, baseline: baseline)
        } else {
            view.clear()
        }
    }
}
