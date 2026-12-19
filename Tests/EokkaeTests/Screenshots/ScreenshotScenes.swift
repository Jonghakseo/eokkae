import AppKit
import PostureCore
@testable import Eokkae

/// The five App Store screenshots: real app UI drawn off screen with made-up data and a drawn camera picture,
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
            Shot(name: "3-stats", image: try stats()),
            Shot(name: "4-menu", image: try menu()),
            Shot(name: "5-menubar", image: try menuBarIcons()),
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

    private static func stats() throws -> CGImage {
        let canvas = try ScreenshotCanvas()
        canvas.drawMenuBar(icon: .good, clock: clock(hour: 18, minute: 20))
        let top = canvas.drawHeadline("하루 자세를 한눈에", "바른 자세·안 좋은 자세·부재중을 5분 단위로", top: 66)
        let zoom: CGFloat = 0.95
        let window = try ScreenshotStats.window(scale: zoom * ScreenshotCanvas.scale)
        let size = ScreenshotCanvas.pointSize(of: window, renderedAt: ScreenshotCanvas.scale)
        let room = ScreenshotCanvas.size.height - top
        let rect = CGRect(x: (ScreenshotCanvas.size.width - size.width) / 2, y: top + max(24, (room - size.height) / 2), width: size.width, height: size.height)
        canvas.draw(window, in: rect, cornerRadius: 10 * zoom)
        return try canvas.makeImage()
    }

    private static func menu() throws -> CGImage {
        let canvas = try ScreenshotCanvas()
        let item = canvas.drawMenuBar(icon: .good, clock: clock(hour: 10, minute: 18), highlighted: true)
        let zoom: CGFloat = 1.6
        let pixelScale = zoom * ScreenshotCanvas.scale
        let menu = try ScreenshotMenu.menuImage(scale: pixelScale)
        let submenu = try ScreenshotMenu.submenuImage(scale: pixelScale)
        let menuSize = ScreenshotCanvas.pointSize(of: menu, renderedAt: ScreenshotCanvas.scale)
        let submenuSize = ScreenshotCanvas.pointSize(of: submenu, renderedAt: ScreenshotCanvas.scale)
        let shadowPadding = ScreenshotMenu.shadowPadding * zoom

        // Like a status item's menu near the screen edge: below the item, pushed left to stay on screen,
        // with the submenu opening to the left.
        let panelWidth = menuSize.width - shadowPadding * 2
        let panelRight = min(item.minX + panelWidth, ScreenshotCanvas.size.width - 8)
        let menuRect = CGRect(x: panelRight - panelWidth - shadowPadding, y: item.maxY + 3 - shadowPadding, width: menuSize.width, height: menuSize.height)
        let rowTop = menuRect.minY + ScreenshotMenu.highlightedRowTop * zoom
        let submenuRect = CGRect(
            x: menuRect.minX + shadowPadding * 2 + 2 * zoom - submenuSize.width,
            y: rowTop - (ScreenshotMenu.shadowPadding + ScreenshotMenu.verticalPadding) * zoom,
            width: submenuSize.width,
            height: submenuSize.height
        )
        canvas.draw(menu, in: menuRect, shadow: false)
        canvas.draw(submenu, in: submenuRect, shadow: false)

        let left: CGFloat = 96
        let width = submenuRect.minX + shadowPadding - left - 40
        var y: CGFloat = 230
        let title = ScreenshotCanvas.TextStyle(font: ScreenshotCanvas.title.font, color: .white, alignment: .left)
        let subtitle = ScreenshotCanvas.TextStyle(font: ScreenshotCanvas.subtitle.font, color: ScreenshotCanvas.subtitle.color, alignment: .left, lineSpacing: 8)
        y += canvas.drawText("메뉴바에서\n모두 정해요", style: title, x: left, top: y, width: width)
        y += 22
        canvas.drawText("판정 기준, 알림까지 시간,\n알림음, 배너 크기", style: subtitle, x: left, top: y, width: width)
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

    /// A zoomed-in slice of the menu bar with the icon at one posture, and the status line the menu shows for it.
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
