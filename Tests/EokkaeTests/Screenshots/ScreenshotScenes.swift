import AppKit
import PostureCore
@testable import Eokkae

/// The six App Store screenshots: real app UI drawn off screen with made-up data and a drawn camera picture,
/// on a plain background with a headline.
@MainActor
enum ScreenshotScenes {
    struct Shot {
        let name: String
        let image: CGImage
    }

    static func all() throws -> [Shot] {
        [
            Shot(name: "1-alert", image: try alert()),
            Shot(name: "2-praise", image: try praise()),
            Shot(name: "3-now", image: try window(
                ScreenshotWindow.Scene(pane: .now, pose: .turtle), icon: .issue, clock: clock(hour: 16, minute: 48),
                title: "지금 자세를 바로 확인해요", subtitle: "기준 자세와 얼마나 다른지 실시간으로 보여 줘요"
            )),
            Shot(name: "4-stats", image: try window(
                ScreenshotWindow.Scene(pane: .stats), icon: .good, clock: clock(hour: 18, minute: 20),
                title: "하루 자세를 한눈에", subtitle: "바른 자세·안 좋은 자세·부재중을 5분 단위로"
            )),
            Shot(name: "5-alerts", image: try window(
                ScreenshotWindow.Scene(pane: .alerts), icon: .good, clock: clock(hour: 10, minute: 18),
                title: "알림은 내 방식대로", subtitle: "판정 기준, 알림까지 시간, 알림음, 배너 크기를 한 창에서 정해요"
            )),
            Shot(name: "6-menubar", image: try menuBarIcons()),
        ]
    }

    /// How much bigger than on a real screen the banners are drawn.
    private static let bannerZoom: CGFloat = 1.75

    private static func clock(hour: Int, minute: Int) -> String {
        let formatter = DateFormatter()
        formatter.locale = .korean
        formatter.calendar = ScreenshotStats.calendar
        formatter.timeZone = ScreenshotStats.calendar.timeZone
        formatter.dateFormat = "M월 d일 (E) a h:mm"
        let day = ScreenshotStats.calendar.startOfDay(for: ScreenshotStats.now)
        let time = ScreenshotStats.calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
        return formatter.string(from: time)
    }

    private static func alert() throws -> CGImage {
        try bannerScene(
            banner: ScreenshotBanners.alert(scale: bannerZoom * ScreenshotCanvas.scale),
            icon: .issue,
            clock: clock(hour: 14, minute: 21),
            title: "거북목 자세가 이어지면 알려 줘요",
            subtitle: "지금 자세와 기준 자세를 카메라 위에 겹쳐 보여 줘요"
        )
    }

    private static func praise() throws -> CGImage {
        try bannerScene(
            banner: ScreenshotBanners.praise(scale: bannerZoom * ScreenshotCanvas.scale),
            icon: .good,
            clock: clock(hour: 14, minute: 32),
            title: "고쳐 앉으면 칭찬해요",
            subtitle: "바른 자세로 돌아오면 초록 배너가 잠깐 떴다 사라져요"
        )
    }

    private static func bannerScene(banner: CGImage, icon: StatusIcon.Key, clock: String, title: String, subtitle: String) throws -> CGImage {
        let canvas = try ScreenshotCanvas()
        canvas.drawMenuBar(icon: icon, clock: clock)
        let top = canvas.drawHeadline(title, subtitle)
        let size = ScreenshotCanvas.pointSize(of: banner, renderedAt: ScreenshotCanvas.scale)
        let room = ScreenshotCanvas.size.height - top
        let rect = CGRect(x: (ScreenshotCanvas.size.width - size.width) / 2, y: top + (room - size.height) / 2 - 10, width: size.width, height: size.height)
        canvas.draw(banner, in: rect)
        return try canvas.makeImage()
    }

    /// The app window under a headline, with the menu bar icon it was opened from highlighted.
    private static func window(_ scene: ScreenshotWindow.Scene, icon: StatusIcon.Key, clock: String, title: String, subtitle: String) throws -> CGImage {
        let canvas = try ScreenshotCanvas()
        canvas.drawMenuBar(icon: icon, clock: clock, highlighted: true)
        let top = canvas.drawHeadline(title, subtitle, top: 58)
        let window = try ScreenshotWindow.image(scene, scale: ScreenshotCanvas.scale)
        let size = ScreenshotWindow.size
        let room = ScreenshotCanvas.size.height - top
        let rect = CGRect(x: (ScreenshotCanvas.size.width - size.width) / 2, y: top + max(20, (room - size.height) / 2), width: size.width, height: size.height)
        canvas.draw(window, in: rect)
        return try canvas.makeImage()
    }

    private static func menuBarIcons() throws -> CGImage {
        let canvas = try ScreenshotCanvas()
        canvas.drawMenuBar(icon: .good, clock: clock(hour: 11, minute: 5))
        let top = canvas.drawHeadline("아이콘 색만 봐도 알 수 있어요", "영상은 이 Mac 안에서만 분석하고 저장하지 않아요")

        let states: [(StatusIcon.Key, MonitorPhase)] = [
            (.good, .posture(sustained: [], instant: [])),
            (.issue, .posture(sustained: [.headForward], instant: [.headForward])),
        ]
        let cardSize = CGSize(width: 480, height: 300)
        let gap: CGFloat = 56
        let cardsTop = top + 84
        var x = (ScreenshotCanvas.size.width - cardSize.width * 2 - gap) / 2
        for (key, phase) in states {
            let card = CGRect(origin: CGPoint(x: x, y: cardsTop), size: cardSize)
            drawIconCard(on: canvas, card: card, key: key, phase: phase)
            x += cardSize.width + gap
        }

        let chips = ["영상 저장 안 함", "계정·광고 없음", "네트워크 사용 안 함"]
        drawChips(chips, on: canvas, centerY: cardsTop + cardSize.height + 80)
        return try canvas.makeImage()
    }

    /// A zoomed-in slice of the menu bar with the icon at one posture, and the status line the icon's menu shows for it.
    private static func drawIconCard(on canvas: ScreenshotCanvas, card: CGRect, key: StatusIcon.Key, phase: MonitorPhase) {
        let context = canvas.context
        context.addPath(CGPath(roundedRect: card, cornerWidth: 28, cornerHeight: 28, transform: nil))
        context.setFillColor(NSColor.white.withAlphaComponent(0.08).cgColor)
        context.fillPath()

        let strip = CGRect(x: card.minX + 40, y: card.minY + 44, width: card.width - 80, height: 150)
        context.addPath(CGPath(roundedRect: strip, cornerWidth: 22, cornerHeight: 22, transform: nil))
        context.setFillColor(NSColor.white.withAlphaComponent(0.12).cgColor)
        context.fillPath()
        let iconSide: CGFloat = 112
        canvas.drawStatusIcon(key, in: CGRect(x: strip.midX - iconSide / 2, y: strip.midY - iconSide / 2, width: iconSide, height: iconSide))

        let tint = key == .issue ? PostureTint.issue.color : PostureTint.good.color
        let line = StatusText.line(for: MonitorSnapshot(phase: phase, isCalibrated: true))
        let style = ScreenshotCanvas.TextStyle(font: .systemFont(ofSize: 30, weight: .bold), color: tint)
        canvas.drawText(line, style: style, x: card.minX + 20, top: strip.maxY + 36, width: card.width - 40)
    }

    private static func drawChips(_ chips: [String], on canvas: ScreenshotCanvas, centerY: CGFloat) {
        let font = NSFont.systemFont(ofSize: 22, weight: .semibold)
        let padding = CGSize(width: 26, height: 12)
        let spacing: CGFloat = 20
        let sizes = chips.map { NSAttributedString(string: $0, attributes: [.font: font]).size() }
        let total = sizes.map { $0.width + padding.width * 2 }.reduce(0, +) + spacing * CGFloat(chips.count - 1)
        var x = (ScreenshotCanvas.size.width - total) / 2
        for (chip, size) in zip(chips, sizes) {
            let rect = CGRect(x: x, y: centerY - size.height / 2 - padding.height, width: size.width + padding.width * 2, height: size.height + padding.height * 2)
            canvas.context.addPath(CGPath(roundedRect: rect, cornerWidth: rect.height / 2, cornerHeight: rect.height / 2, transform: nil))
            canvas.context.setFillColor(NSColor.white.withAlphaComponent(0.14).cgColor)
            canvas.context.fillPath()
            let style = ScreenshotCanvas.TextStyle(font: font, color: .white)
            canvas.drawText(chip, style: style, x: rect.minX, top: rect.minY + padding.height - 1, width: rect.width)
            x += rect.width + spacing
        }
    }
}
