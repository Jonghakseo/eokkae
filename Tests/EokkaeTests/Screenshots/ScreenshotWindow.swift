import AppKit
import PostureCore
import SwiftUI
@testable import Eokkae

/// The real app window, drawn off screen: a pane filled with the drawn camera picture, the analysis the app makes
/// of it, and the made-up week of records.
@MainActor
enum ScreenshotWindow {
    static let size = CGSize(width: AppWindowLayout.width, height: AppWindowLayout.minimumHeight)
    static let cornerRadius: CGFloat = 12
    private static let defaultsSuite = "dev.nookpi.eokkae.screenshots"

    /// What the window shows: the pane, and the posture in front of the camera.
    struct Scene {
        var pane: AppPane
        var pose: VirtualCameraFrame.Pose = .upright
        var sittingMinutes = 42
    }

    /// The model the app builds, on a monitor that never starts its camera and settings kept apart from the user's.
    static func model(_ scene: Scene) throws -> AppWindowModel {
        let defaults = try require(UserDefaults(suiteName: defaultsSuite))
        defaults.removePersistentDomain(forName: defaultsSuite)
        let history = MemoryHistoryStore(records: FakeWeek.records(endingOn: ScreenshotStats.now, calendar: ScreenshotStats.calendar))
        let monitor = PostureMonitor(settingsStore: SettingsStore(defaults: defaults), recorder: PostureRecorder(store: history))
        let model = AppWindowModel(monitor: monitor, history: history, updates: UpdateController(), calendar: ScreenshotStats.calendar)

        let frame = try ScreenshotBanners.frame(scene.pose)
        var settings = MonitorSettings()
        settings.baseline = try require(PostureMetrics(landmarks: ScreenshotBanners.baseline))
        settings.baselineLandmark = ScreenshotBanners.baseline
        model.show(settings)
        let issues = frame.analysis.instantIssues
        model.show(MonitorSnapshot(phase: .posture(sustained: issues, instant: issues), isCalibrated: true, sittingMinutes: scene.sittingMinutes))
        model.show(frame.analysis)
        model.cameraStill = frame.image
        model.open(scene.pane)
        model.today.load(now: ScreenshotStats.now)
        model.stats.load(now: ScreenshotStats.now)
        return model
    }

    /// The window's content with the corners and the window buttons a window on screen has.
    static func image(_ scene: Scene, scale: CGFloat, dark: Bool = false) throws -> CGImage {
        let appearance = try require(NSAppearance(named: dark ? .darkAqua : .aqua))
        let host = NSHostingView(rootView: AppWindowView(model: try model(scene)).environment(\.colorScheme, dark ? .dark : .light))
        host.sizingOptions = []
        host.frame = NSRect(origin: .zero, size: size)
        let window = FrontWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = appearance
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        // SwiftUI lays out and loads its pictures on the run loop.
        RunLoop.current.run(until: Date().addingTimeInterval(0.3))
        host.layoutSubtreeIfNeeded()
        let content = try require(OffscreenRenderer.viewImage(of: host, scale: scale, appearance: appearance))
        return try decorate(content, scale: scale)
    }

    private static func decorate(_ content: CGImage, scale: CGFloat) throws -> CGImage {
        let context = try require(OffscreenRenderer.makeContext(width: content.width, height: content.height))
        let bounds = CGRect(x: 0, y: 0, width: content.width, height: content.height)
        context.addPath(CGPath(roundedRect: bounds, cornerWidth: cornerRadius * scale, cornerHeight: cornerRadius * scale, transform: nil))
        context.clip()
        context.draw(content, in: bounds)
        let colors = [NSColor(srgbRed: 1, green: 0.37, blue: 0.34, alpha: 1), NSColor(srgbRed: 1, green: 0.74, blue: 0.18, alpha: 1), NSColor(srgbRed: 0.16, green: 0.78, blue: 0.25, alpha: 1)]
        for (index, color) in colors.enumerated() {
            let center = CGPoint(x: (24 + CGFloat(index) * 20) * scale, y: bounds.height - 24 * scale)
            context.setFillColor(color.cgColor)
            context.fillEllipse(in: CGRect(x: center.x - 6 * scale, y: center.y - 6 * scale, width: 12 * scale, height: 12 * scale))
        }
        return try require(context.makeImage())
    }
}

/// Controls draw themselves active only in the window in front; this one says it is, so the picture shows the
/// window as the user sees it while using it.
private final class FrontWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
    @objc func _hasKeyAppearance() -> Bool { true }
    @objc func _hasMainAppearance() -> Bool { true }
    @objc func hasKeyAppearance() -> Bool { true }
    @objc func hasMainAppearance() -> Bool { true }
}
