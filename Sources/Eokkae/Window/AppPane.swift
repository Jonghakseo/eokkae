import SwiftUI

/// The screens of the app window, in sidebar order.
enum AppPane: String, CaseIterable, Identifiable {
    case now
    case stats
    case alerts
    case settings

    var id: Self { self }

    var title: String {
        switch self {
        case .now: "지금 자세"
        case .stats: "통계"
        case .alerts: "알림"
        case .settings: "설정"
        }
    }

    /// The sidebar tile's SF Symbol; "지금 자세" shows the app's own posture figure instead.
    var symbol: String? {
        switch self {
        case .now: nil
        case .stats: "chart.bar.fill"
        case .alerts: "bell.fill"
        case .settings: "gearshape.fill"
        }
    }

    /// ⌘1 to ⌘4, in sidebar order.
    var shortcut: KeyEquivalent {
        let position = (Self.allCases.firstIndex(of: self) ?? 0) + 1
        return KeyEquivalent(Character(String(position)))
    }

    var tileColor: Color {
        switch self {
        case .now: Color(nsColor: PostureTint.good.color)
        case .stats: Color(nsColor: .systemBlue)
        case .alerts: Color(nsColor: .systemRed)
        case .settings: Color(nsColor: .systemGray)
        }
    }
}
