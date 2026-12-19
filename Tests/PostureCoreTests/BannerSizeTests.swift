import Testing
@testable import PostureCore

struct BannerSizeTests {
    @Test func savedValuesStayTheSame() {
        #expect(BannerSize.allCases.map(\.rawValue) == ["small", "medium", "large"])
    }

    @Test func menuTitlesAreKorean() {
        #expect(BannerSize.allCases.map(\.title) == ["작게", "보통", "크게"])
    }

    /// The original banner felt too big, so a new or updated install starts one size down.
    @Test func defaultsToMedium() {
        #expect(MonitorSettings.defaultBannerSize == .medium)
        #expect(MonitorSettings().bannerSize == .medium)
    }
}
