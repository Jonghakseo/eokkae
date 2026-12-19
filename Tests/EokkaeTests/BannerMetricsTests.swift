import AppKit
import PostureCore
import Testing
@testable import Eokkae

struct BannerMetricsTests {
    private static let portraitFrame = CGSize(width: 1328, height: 1760)
    private static let ordered: [BannerMetrics] = [.small, .medium, .large]

    @Test func largeIsTheOriginalBanner() {
        let large = BannerMetrics.large
        #expect(large.cameraWidth == 200)
        #expect(large.iconSize == 36)
        #expect(large.titleFontSize == NSFont.systemFontSize + 3)
        #expect(large.bodyFontSize == NSFont.systemFontSize)
        #expect(large.horizontalPadding == 20)
        #expect(large.verticalPadding == 14)
        #expect(large.spacing == 14)
        #expect(large.cornerRadius == 14)
        #expect(large.maxTextWidthBesideCamera == 440)
        #expect(large.overlayScale == 1)
    }

    @Test func everyPartGrowsWithTheSize() {
        let parts: [(String, KeyPath<BannerMetrics, CGFloat>)] = [
            ("cameraWidth", \.cameraWidth), ("cameraCornerRadius", \.cameraCornerRadius), ("iconSize", \.iconSize),
            ("titleFontSize", \.titleFontSize), ("bodyFontSize", \.bodyFontSize),
            ("horizontalPadding", \.horizontalPadding), ("verticalPadding", \.verticalPadding), ("spacing", \.spacing),
            ("cornerRadius", \.cornerRadius), ("maxTextWidth", \.maxTextWidth),
            ("maxTextWidthBesideCamera", \.maxTextWidthBesideCamera), ("overlayScale", \.overlayScale),
        ]
        for (name, part) in parts {
            let values = Self.ordered.map { $0[keyPath: part] }
            #expect(values == values.sorted() && Set(values).count == values.count, "\(name): \(values)")
        }
    }

    @Test func eachSettingHasItsMetrics() {
        #expect(BannerSize.small.metrics == .small)
        #expect(BannerSize.medium.metrics == .medium)
        #expect(BannerSize.large.metrics == .large)
    }

    @Test func thumbnailKeepsTheCameraShape() {
        #expect(BannerMetrics.medium.cameraSize(for: Self.portraitFrame) == CGSize(width: 120, height: 159))
        #expect(BannerMetrics.large.cameraSize(for: Self.portraitFrame) == CGSize(width: 200, height: 265))
        #expect(BannerMetrics.small.cameraSize(for: CGSize(width: 1920, height: 1080)) == CGSize(width: 84, height: 47))
    }

    @Test func thumbnailIsPortraitUntilTheFirstFrame() {
        #expect(BannerMetrics.medium.cameraSize(for: .zero) == CGSize(width: 120, height: 160))
    }
}

/// Lays the real banner out at each size, without putting it on screen.
@MainActor
struct AlertBannerPanelSizeTests {
    private static let portraitFrame = CGSize(width: 1328, height: 1760)
    private static let alert = AlertText.text(for: .posture([.headForward]))
    private static let advice = ["머리가 기준보다 18% 화면에 가까워요 · 턱을 당기고 머리를 뒤로"]

    private func bannerSize(_ metrics: BannerMetrics) -> NSSize {
        _ = NSApplication.shared
        let panel = AlertBannerPanel(metrics: metrics)
        panel.prepare(Self.alert, showsCamera: true)
        panel.setAdvice(Self.advice)
        panel.camera.fit(to: Self.portraitFrame)
        return panel.contentSize
    }

    @Test func largeKeepsTheOriginalSize() {
        let size = bannerSize(.large)
        // Thumbnail 265pt tall plus 14pt above and below.
        #expect(size.height == 293)
        #expect(size.width < 700)
    }

    @Test func smallerSizesTakeLessRoom() {
        let small = bannerSize(.small)
        let medium = bannerSize(.medium)
        let large = bannerSize(.large)
        #expect(small.width < medium.width && medium.width < large.width, "\(small) \(medium) \(large)")
        #expect(small.height < medium.height && medium.height < large.height, "\(small) \(medium) \(large)")
        // Medium covers well under half the screen area of the original banner.
        #expect(medium.width * medium.height < large.width * large.height * 0.5, "\(medium) vs \(large)")
    }

    @Test func switchingSizeRelaysOutTheSameBanner() {
        _ = NSApplication.shared
        let panel = AlertBannerPanel(metrics: .large)
        panel.prepare(Self.alert, showsCamera: true)
        panel.camera.fit(to: Self.portraitFrame)
        let large = panel.contentSize
        panel.apply(.small)
        let small = panel.contentSize
        panel.apply(.large)
        #expect(small.height < large.height)
        #expect(panel.contentSize == large)
    }
}
