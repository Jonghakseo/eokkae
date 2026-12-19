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
        case .unmeasured: Color(nsColor: .tertiaryLabelColor)
        }
    }
}
