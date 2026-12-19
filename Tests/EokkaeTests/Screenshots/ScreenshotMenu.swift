import AppKit
import PostureCore
import SwiftUI
@testable import Eokkae

/// A drawing of the status bar menu as `StatusBarController` builds it in the App Store build (no update items),
/// with the "알림까지" submenu open. An `NSMenu` cannot be drawn off screen, so the titles are copied from the controller;
/// the status line and the option titles come from the app's own code.
@MainActor
enum ScreenshotMenu {
    enum Row: Hashable {
        case item(title: String, key: String? = nil, checked: Bool = false, submenu: Bool = false, highlighted: Bool = false, disabled: Bool = false)
        case separator
    }

    static let sittingMinutes = 42

    static var statusLine: String {
        StatusText.line(for: MonitorSnapshot(phase: .posture(sustained: [], instant: []), isCalibrated: true, sittingMinutes: sittingMinutes))
    }

    /// `StatusBarController.buildMenu()` under `APP_STORE`.
    static var mainRows: [Row] {
        [
            .item(title: statusLine, disabled: true),
            .separator,
            .item(title: "보정 (5초간 바른 자세 유지)"),
            .item(title: "일시정지"),
            .item(title: "판정 기준", submenu: true),
            .item(title: "알림까지", submenu: true, highlighted: true),
            .item(title: "거북목 알림음", submenu: true),
            .item(title: "배너 크기", submenu: true),
            .item(title: "카메라 화면", submenu: true),
            .separator,
            .item(title: "카메라…", key: "⌘C"),
            .item(title: "통계…", key: "⌘S"),
            .separator,
            .item(title: "Eokkae 정보"),
            .item(title: "개인정보 처리방침"),
            .separator,
            .item(title: "로그인 시 실행", checked: true),
            .item(title: "종료", key: "⌘Q"),
        ]
    }

    /// `OptionSubmenu<AlertDelay>` with the default delay picked.
    static var alertDelayRows: [Row] {
        AlertDelay.allCases.flatMap { delay -> [Row] in
            let row = Row.item(title: delay.title, checked: delay == MonitorSettings.defaultAlertDelay)
            return delay == .off ? [row, .separator] : [row]
        }
    }

    /// Room around each panel for its shadow, in points.
    static var shadowPadding: CGFloat { MenuPanel.shadowPadding }
    static var verticalPadding: CGFloat { MenuPanel.verticalPadding }

    /// The main menu, drawn at `scale` pixels per point, with `shadowPadding` around it.
    static func menuImage(scale: CGFloat) throws -> CGImage {
        try image(MenuPanel(rows: mainRows, width: StatusBarController.menuWidth), scale: scale)
    }

    /// The open submenu, drawn like `menuImage(scale:)`.
    static func submenuImage(scale: CGFloat) throws -> CGImage {
        try image(MenuPanel(rows: alertDelayRows, width: nil), scale: scale)
    }

    /// The top of the highlighted row, in points below the top of the menu image.
    static var highlightedRowTop: CGFloat {
        var top = MenuPanel.shadowPadding + MenuPanel.verticalPadding
        for row in mainRows {
            if case .item(_, _, _, _, true, _) = row { return top }
            top += row == .separator ? MenuPanel.separatorHeight : MenuPanel.rowHeight
        }
        return top
    }

    private static func image(_ view: some View, scale: CGFloat) throws -> CGImage {
        let renderer = ImageRenderer(content: view.environment(\.colorScheme, .light))
        renderer.scale = scale
        return try require(renderer.cgImage)
    }
}

/// One menu panel the way macOS draws a light menu: rounded, a thin border, a check column, chevrons and key equivalents.
private struct MenuPanel: View {
    static let rowHeight: CGFloat = 22
    static let separatorHeight: CGFloat = 11
    static let verticalPadding: CGFloat = 5
    static let shadowPadding: CGFloat = 30
    private static let cornerRadius: CGFloat = 10
    private static let checkColumn: CGFloat = 22
    private static let trailingPadding: CGFloat = 14
    private static let highlightInset: CGFloat = 5
    private static let fontSize = NSFont.menuFont(ofSize: 0).pointSize

    let rows: [ScreenshotMenu.Row]
    let width: CGFloat?

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                switch row {
                case .separator:
                    Rectangle()
                        .fill(Color.black.opacity(0.1))
                        .frame(height: 1)
                        .padding(.horizontal, Self.highlightInset + 5)
                        .frame(height: Self.separatorHeight)
                case let .item(title, key, checked, submenu, highlighted, disabled):
                    item(title: title, key: key, checked: checked, submenu: submenu, highlighted: highlighted, disabled: disabled)
                }
            }
        }
        .padding(.vertical, Self.verticalPadding)
        .frame(width: width)
        .fixedSize(horizontal: width == nil, vertical: true)
        .background(
            RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                .fill(Color(white: 0.965))
                .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                .strokeBorder(Color.black.opacity(0.14), lineWidth: 0.5)
        )
        .padding(Self.shadowPadding)
    }

    private func item(title: String, key: String?, checked: Bool, submenu: Bool, highlighted: Bool, disabled: Bool) -> some View {
        let primary: Color = highlighted ? .white : disabled ? .black.opacity(0.4) : .black.opacity(0.85)
        let secondary: Color = highlighted ? .white : .black.opacity(0.4)
        return HStack(spacing: 0) {
            Image(systemName: "checkmark")
                .font(.system(size: Self.fontSize - 1, weight: .semibold))
                .opacity(checked ? 1 : 0)
                .frame(width: Self.checkColumn)
            Text(title)
                .font(.system(size: Self.fontSize))
                .foregroundStyle(primary)
                .lineLimit(1)
                .fixedSize()
            Spacer(minLength: 24)
            if let key {
                Text(key).font(.system(size: Self.fontSize)).foregroundStyle(secondary)
            }
            if submenu {
                Image(systemName: "chevron.right")
                    .font(.system(size: Self.fontSize - 2, weight: .semibold))
                    .foregroundStyle(highlighted ? .white : .black.opacity(0.6))
            }
        }
        .foregroundStyle(primary)
        .padding(.leading, Self.highlightInset)
        .padding(.trailing, Self.trailingPadding)
        .frame(height: Self.rowHeight)
        .background(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(highlighted ? Color(nsColor: .systemBlue) : .clear)
                .padding(.horizontal, Self.highlightInset)
        )
    }
}
