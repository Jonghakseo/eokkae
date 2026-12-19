import AppKit
import Testing
@testable import Eokkae

@MainActor
struct AboutPanelTests {
    private static let credits = AboutPanel.credits()

    private static func links() -> [URL] {
        var found: [URL] = []
        credits.enumerateAttribute(.link, in: NSRange(location: 0, length: credits.length)) { value, _, _ in
            if let url = value as? URL { found.append(url) }
        }
        return found
    }

    @Test func creditsNameTheOriginalProjectAndItsLicense() {
        #expect(Self.credits.string.contains("Vitalii Elenhaupt"))
        #expect(Self.credits.string.contains("MantisShrimp"))
        #expect(Self.credits.string.contains("MIT"))
        #expect(Self.links().contains(AppLinks.originalProject))
    }

    @Test func creditsCarryTheHealthNotice() {
        #expect(Self.credits.string.contains("자세 습관을 돕는 생활 도구예요. 진단·치료에는 쓰지 말고, 통증이 있으면 의사와 상담하세요."))
    }

    @Test func creditsSayWhereToReadTheFullLicense() {
        #expect(Self.credits.string.contains("Contents/Resources/LICENSE.txt"))
        #expect(Self.links().contains(AppLinks.license))
    }

    @Test func privacyPolicyPointsAtTheRepositoryPage() {
        #expect(AppLinks.privacyPolicy.absoluteString == "https://github.com/Jonghakseo/eokkae/blob/main/docs/privacy.md")
    }
}
