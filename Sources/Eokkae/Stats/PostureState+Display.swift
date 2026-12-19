import AppKit
import PostureCore
import SwiftUI

extension PostureState {
    var title: String {
        switch self {
        case .good: "바른 자세"
        case .poor: "안 좋은 자세"
        case .absent: "부재중"
        case .unmeasured: "측정 못 함"
        }
    }

    var color: Color {
        switch self {
        case .good: Color(nsColor: PostureTint.good.color)
        case .poor: Color(nsColor: PostureTint.issue.color)
        case .absent: Color(nsColor: .systemGray)
        case .unmeasured: Color(nsColor: Self.unmeasuredColor)
        }
    }

    /// A blue-violet grey, so "not measured" stands apart from the neutral grey of "away" in light and dark mode.
    private static let unmeasuredColor = NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return isDark
            ? NSColor(srgbRed: 0.42, green: 0.45, blue: 0.68, alpha: 1)
            : NSColor(srgbRed: 0.67, green: 0.70, blue: 0.90, alpha: 1)
    }
}
