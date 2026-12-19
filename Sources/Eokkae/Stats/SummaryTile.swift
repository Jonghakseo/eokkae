import SwiftUI

struct SummaryTile: View {
    private static let valueScaleFactor = 0.7

    let title: String
    let value: String
    var detail: String?
    var tint: Color?

    var body: some View {
        VStack(alignment: .leading, spacing: StatsLayout.itemSpacing) {
            HStack(spacing: StatsLayout.swatchSpacing) {
                if let tint {
                    Circle().fill(tint).frame(width: StatsLayout.tileDotSize, height: StatsLayout.tileDotSize)
                }
                Text(title)
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            Text(value)
                .font(.title2.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(Self.valueScaleFactor)
            if let detail {
                Text(detail)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(StatsLayout.tilePadding)
        .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: StatsLayout.cornerRadius))
    }
}
