import PostureCore
import SwiftUI

struct PostureStateLegend: View {
    private static let swatchSize: CGFloat = 10
    private static let swatchCornerRadius: CGFloat = 2

    let states: [PostureState]
    var showsNoRecord = false

    var body: some View {
        HStack(spacing: StatsLayout.columnSpacing) {
            ForEach(states, id: \.self) { state in
                entry(state.title) {
                    RoundedRectangle(cornerRadius: Self.swatchCornerRadius).fill(state.color)
                }
            }
            if showsNoRecord {
                entry("기록 없음") {
                    RoundedRectangle(cornerRadius: Self.swatchCornerRadius).strokeBorder(.tertiary)
                }
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    private func entry(_ title: String, @ViewBuilder swatch: () -> some View) -> some View {
        HStack(spacing: StatsLayout.swatchSpacing) {
            swatch().frame(width: Self.swatchSize, height: Self.swatchSize)
            Text(title)
        }
    }
}
