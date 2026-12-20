import PostureCore
import SwiftUI

/// Each measurement against its limit: the bar fills toward the tick and turns orange past it. The limits follow
/// the sensitivity, which can be changed right here to see what it does to them.
struct CompareCard: View {
    private static let rowHeight: CGFloat = 22
    private static let rowSpacing: CGFloat = 6
    private static let columnSpacing: CGFloat = 6
    private static let nameWidth: CGFloat = 72
    private static let valueWidth: CGFloat = 54
    private static let limitWidth: CGFloat = 50

    let analysis: FrameAnalysis?
    let sensitivity: Sensitivity
    let onSelect: (Sensitivity) -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Self.rowSpacing) {
                HStack(alignment: .center) {
                    Text("기준 자세와 비교").font(.system(size: 13, weight: .semibold))
                    Spacer()
                    OptionPicker(name: "판정 기준", selection: sensitivity, title: \.title, onSelect: onSelect)
                        .controlSize(.small)
                        .help("판정 기준: \(sensitivity.detail)")
                }
                HStack(spacing: Self.columnSpacing) {
                    Spacer()
                    Text("지금").frame(width: Self.valueWidth, alignment: .trailing)
                    Text("한도").frame(width: Self.limitWidth, alignment: .trailing)
                }
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
                ForEach(rows, id: \.name) { row in
                    HStack(spacing: Self.columnSpacing) {
                        Text(row.name).font(.system(size: 12)).frame(width: Self.nameWidth, alignment: .leading)
                        LimitGauge(load: row.load)
                        Text(row.value)
                            .font(.system(size: 12, weight: .medium).monospacedDigit())
                            .foregroundStyle(row.isOverLimit ? AnyShapeStyle(PostureTint.issue.swiftUIColor) : AnyShapeStyle(.primary))
                            .frame(width: Self.valueWidth, alignment: .trailing)
                        Text(row.limit)
                            .font(.system(size: 11).monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: Self.limitWidth, alignment: .trailing)
                    }
                    .lineLimit(1)
                    .frame(height: Self.rowHeight)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(row.name) \(row.value), 한도 \(row.limit)")
                }
            }
        }
    }

    /// The limits are the chosen sensitivity's at once; the values follow with the next frame. Without a
    /// calibrated frame the rows stay, with no values, so the card keeps its shape.
    private var rows: [MetricRow] {
        let limits = sensitivity.thresholds
        guard let deviations = analysis?.deviations else { return MetricsText.emptyRows(limits: limits) }
        return MetricsText.rows(of: deviations, limits: limits)
    }
}

struct LimitGauge: View {
    /// The track runs half as far again as the limit, so going over it shows.
    private static let trackEnd = 1.5
    private static let barHeight: CGFloat = 6
    private static let tickSize = CGSize(width: 1.5, height: 13)
    private static let visibleLoad = 0.01

    /// 1 is the limit.
    let load: Double

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.08)).frame(height: Self.barHeight)
                if load > Self.visibleLoad {
                    Capsule()
                        .fill(load > 1 ? PostureTint.issue.swiftUIColor : PostureTint.good.swiftUIColor)
                        .frame(width: max(Self.barHeight, width * min(load, Self.trackEnd) / Self.trackEnd), height: Self.barHeight)
                }
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color.primary.opacity(0.45))
                    .frame(width: Self.tickSize.width, height: Self.tickSize.height)
                    .offset(x: width / Self.trackEnd)
            }
            .frame(height: proxy.size.height)
        }
    }
}
