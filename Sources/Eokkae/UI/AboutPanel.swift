import AppKit

/// The standard About panel: name, icon, version and copyright come from Info.plist, and the credits say
/// where Eokkae comes from, how to use it safely, and where to read the license.
@MainActor
enum AboutPanel {
    static let medicalDisclaimer = "자세 습관을 돕는 생활 도구예요. 진단·치료에는 쓰지 말고, 통증이 있으면 의사와 상담하세요."
    /// scripts/bundle.sh copies the license here, as MIT asks every copy to carry it.
    static let bundledLicensePath = "Eokkae.app/Contents/Resources/LICENSE.txt"

    static func show() {
        // A menu bar app is never frontmost on its own, so the panel would open behind other windows.
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits()])
    }

    static func credits() -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.paragraphSpacing = 6
        let base: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: paragraph,
        ]
        let text = NSMutableAttributedString()
        func append(_ string: String, link: URL? = nil) {
            var attributes = base
            if let link { attributes[.link] = link }
            text.append(NSAttributedString(string: string, attributes: attributes))
        }
        append("Vitalii Elenhaupt의 ")
        append("MantisShrimp", link: AppLinks.originalProject)
        append("(MIT 라이선스)를 바탕으로 만들었어요. 원작자와는 별도로 개발하는 앱이에요.\n")
        append("\(medicalDisclaimer)\n")
        append("라이선스 전문은 \(bundledLicensePath)이나 ")
        append("GitHub의 LICENSE", link: AppLinks.license)
        append("에서 볼 수 있어요.")
        return text
    }
}
