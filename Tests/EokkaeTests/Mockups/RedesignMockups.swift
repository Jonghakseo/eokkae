import AppKit
import Foundation
import ImageIO
import PostureCore
import SwiftUI
import Testing
import UniformTypeIdentifiers
@testable import Eokkae

/// Draws the design mockups of the app window into the folder `EOKKAE_MOCKUPS` names; skipped without it.
/// The camera picture is the drawn one and the records are the made-up week, as in the App Store screenshots.
@MainActor
struct RedesignMockups {
    nonisolated private static let outputFolder = ProcessInfo.processInfo.environment["EOKKAE_MOCKUPS"].flatMap { $0.isEmpty ? nil : $0 }

    @Test(.enabled(if: outputFolder != nil, "Set EOKKAE_MOCKUPS to a folder to write the mockups"))
    func writeMockups() throws {
        _ = NSApplication.shared
        let folder = URL(fileURLWithPath: try require(Self.outputFolder), isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let good = try state(.good)
        let turtle = try state(.turtle)
        let first = try state(.needsCalibration)
        let shots: [(String, MockState, Bool)] = [
            ("1-now-good", good, false),
            ("2-now-turtle", turtle, false),
            ("3-now-first-run", first, false),
            ("4-alerts", with(good, pane: .alerts), false),
            ("5-stats", with(good, pane: .stats), false),
            ("6-settings", with(good, pane: .settings), false),
            ("7-now-dark", turtle, true),
            ("8-alerts-dark", with(good, pane: .alerts), true),
        ]
        let canvas = CGSize(
            width: Mock.windowSize.width + MockDesktop<EmptyView>.margin.width * 2,
            height: Mock.windowSize.height + MockDesktop<EmptyView>.margin.height * 2 + 26
        )
        var rendered: [CGImage] = []
        for (name, state, dark) in shots {
            let view = MockDesktop(icon: icon(for: state)) { SidebarWindow(state: state) }
            let image = try render(view, size: canvas, dark: dark)
            rendered.append(image)
            try write(image, to: folder.appendingPathComponent(name).appendingPathExtension("png"))
        }
        // The six light screens on one sheet, for a first look.
        try write(sheet(Array(rendered.prefix(6)), columns: 3), to: folder.appendingPathComponent("overview.png"))
        let menu = MockDesktop(icon: .good, showsQuickMenu: true) { SidebarWindow(state: good) }
        try write(render(menu, size: canvas, dark: false), to: folder.appendingPathComponent("0-menubar-right-click.png"))
        let tabs = MockDesktop(icon: .good) { TabsWindow(state: good) }
        let tabsCanvas = CGSize(width: canvas.width, height: TabsWindow.size.height + MockDesktop<EmptyView>.margin.height * 2 + 26)
        try write(render(tabs, size: tabsCanvas, dark: false), to: folder.appendingPathComponent("9-layout-b-tabs.png"))
    }

    private func icon(for state: MockState) -> StatusIcon.Key {
        switch state.posture {
        case .good: .good
        case .turtle: .issue
        case .needsCalibration: .calibrating
        }
    }

    private func with(_ state: MockState, pane: MockPane) -> MockState {
        var copy = state
        copy.pane = pane
        return copy
    }

    private func state(_ posture: MockState.Posture) throws -> MockState {
        let records = posture == .needsCalibration ? [] : FakeWeek.records(endingOn: ScreenshotStats.now, calendar: ScreenshotStats.calendar)
        let stats = StatsViewModel(store: MemoryHistoryStore(records: records), calendar: ScreenshotStats.calendar)
        stats.range = .today
        stats.load(now: ScreenshotStats.now)
        let frame = try ScreenshotBanners.frame(posture == .turtle ? .turtle : .upright)
        var analysis = frame.analysis
        var advice: String?
        switch posture {
        case .good:
            // A person sitting well still moves a little: small made-up deviations, all inside the limits.
            analysis = FrameAnalysis(
                frameSize: analysis.frameSize, landmarks: analysis.landmarks,
                deviations: PostureDeviations(shoulderTilt: 0.009, headTilt: -0.026, headDrop: 0.022, leanRatio: 1.03, headScaleRatio: 1.02, earLiftRise: 0.034),
                thresholds: analysis.thresholds, instantIssues: []
            )
        case .turtle:
            advice = try PostureAdvice.lines(for: analysis.instantIssues, deviations: require(analysis.deviations), thresholds: analysis.thresholds).first
        case .needsCalibration:
            analysis = FrameAnalysis(frameSize: analysis.frameSize, landmarks: analysis.landmarks, deviations: nil, thresholds: analysis.thresholds, instantIssues: [])
        }
        return MockState(
            posture: posture,
            cameraImage: frame.image,
            analysis: analysis,
            baseline: posture == .needsCalibration ? nil : ScreenshotBanners.baseline,
            stats: stats,
            adviceLine: advice
        )
    }

    private func render<V: View>(_ view: V, size: CGSize, dark: Bool, scale: CGFloat = 2) throws -> CGImage {
        let appearance = try require(NSAppearance(named: dark ? .darkAqua : .aqua))
        let root = view
            .frame(width: size.width, height: size.height)
            .environment(\.colorScheme, dark ? .dark : .light)
            .environment(\.locale, .korean)
        let host = NSHostingView(rootView: root)
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = appearance
        window.contentView = host
        host.appearance = appearance
        host.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        host.layoutSubtreeIfNeeded()
        let rep = try require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ))
        rep.size = size
        host.cacheDisplay(in: host.bounds, to: rep)
        return try require(rep.cgImage)
    }

    private func sheet(_ images: [CGImage], columns: Int) throws -> CGImage {
        let first = try require(images.first)
        let cell = CGSize(width: first.width / 2, height: first.height / 2)
        let rows = (images.count + columns - 1) / columns
        let context = try require(OffscreenRenderer.makeContext(width: Int(cell.width) * columns, height: Int(cell.height) * rows))
        context.interpolationQuality = .high
        for (index, image) in images.enumerated() {
            let origin = CGPoint(x: CGFloat(index % columns) * cell.width, y: CGFloat(rows - 1 - index / columns) * cell.height)
            context.draw(image, in: CGRect(origin: origin, size: cell))
        }
        return try require(context.makeImage())
    }

    private func write(_ image: CGImage, to url: URL) throws {
        let destination = try require(CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw ScreenshotError(description: "cannot write \(url.path)") }
    }
}
