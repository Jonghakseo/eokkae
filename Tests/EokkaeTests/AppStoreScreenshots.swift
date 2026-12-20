import AppKit
import Foundation
import ImageIO
import PostureCore
import Testing
import UniformTypeIdentifiers
@testable import Eokkae

/// Writes the App Store screenshots (docs/appstore/screenshots.md) when `EOKKAE_SCREENSHOTS` names a folder,
/// as `make screenshots` does; without it the test is skipped. Nothing in them is a photo or anyone's real record:
/// the camera picture is drawn in code (`VirtualCameraFrame`) and the statistics are a made-up week (`FakeWeek`).
@MainActor
struct AppStoreScreenshots {
    nonisolated private static let outputFolder = ProcessInfo.processInfo.environment["EOKKAE_SCREENSHOTS"].flatMap { $0.isEmpty ? nil : $0 }

    @Test(.enabled(if: outputFolder != nil, "Set EOKKAE_SCREENSHOTS to a folder to write the screenshots"))
    func writeScreenshots() throws {
        _ = NSApplication.shared
        try checkDrawnPostures()
        let folder = URL(fileURLWithPath: try require(Self.outputFolder), isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try checkWindowPanes()
        for shot in try ScreenshotScenes.all() {
            #expect(shot.image.width == 2880 && shot.image.height == 1800)
            try write(shot.image, to: folder.appendingPathComponent(shot.name).appendingPathExtension("png"))
        }
    }

    /// The app's own evaluator must read the drawings the way the banners describe them.
    private func checkDrawnPostures() throws {
        let upright = try ScreenshotBanners.frame(.upright).analysis
        #expect(upright.instantIssues.isEmpty)
        let turtle = try ScreenshotBanners.frame(.turtle).analysis
        #expect(turtle.instantIssues == [.headForward])
        let deviations = try require(turtle.deviations)
        #expect(PostureAdvice.lines(for: turtle.instantIssues, deviations: deviations, thresholds: turtle.thresholds)
            == ["머리가 기준보다 18% 화면에 가까워요 · 턱을 당기고 머리를 뒤로 빼세요"])
    }

    /// The window says about the drawings what the banner says.
    private func checkWindowPanes() throws {
        let turtle = try ScreenshotWindow.model(ScreenshotWindow.Scene(pane: .now, pose: .turtle))
        let status = NowStatus(snapshot: turtle.snapshot, analysis: turtle.analysis)
        #expect(status.title == "거북목 (머리 앞으로)")
        #expect(status.detail == "머리가 기준보다 18% 화면에 가까워요 · 턱을 당기고 머리를 뒤로 빼세요")
        #expect(turtle.today.hasData && turtle.stats.hasData)
    }

    private func write(_ image: CGImage, to url: URL) throws {
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw ScreenshotError(description: "cannot write \(url.path)")
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw ScreenshotError(description: "cannot write \(url.path)") }
    }
}
