import PostureCore

struct MetricRow: Equatable {
    let name: String
    let value: String
    let limit: String
    /// How far toward the limit the value is: 0 at the calibrated posture, 1 at the limit, more beyond it.
    let load: Double

    var isOverLimit: Bool { load > 1 }
}

enum MetricsText {
    static let notAvailable = "–"

    /// The same rows without values, for when no calibrated frame is there to measure.
    static func emptyRows(limits: PostureThresholds) -> [MetricRow] {
        rows(of: nil, limits: limits)
    }

    static func rows(of deviations: PostureDeviations?, limits: PostureThresholds) -> [MetricRow] {
        [
            percentRow("어깨", deviations?.shoulderTilt, limit: limits.shoulderTilt, symmetric: true),
            percentRow("고개 기울기", deviations?.headTilt, limit: limits.headTilt, symmetric: true),
            percentRow("머리 처짐", deviations?.headDrop, limit: limits.headDrop, symmetric: false),
            ratioRow("앞으로 기울기", deviations?.leanRatio, limit: limits.leanInRatio),
            ratioRow("머리 가까움", deviations?.headScaleRatio, limit: limits.headScaleRatio),
            percentRow("귀 올라감", deviations?.earLiftRise, limit: limits.earLift, symmetric: false),
        ]
    }

    private static func percentRow(_ name: String, _ value: Double?, limit: Double, symmetric: Bool) -> MetricRow {
        let limitText = String(format: symmetric ? "±%.1f%%" : "%.1f%%", limit * 100)
        guard let value else { return MetricRow(name: name, value: notAvailable, limit: limitText, load: 0) }
        let load = (symmetric ? abs(value) : max(value, 0)) / limit
        return MetricRow(name: name, value: String(format: "%+.1f%%", value * 100), limit: limitText, load: load)
    }

    private static func ratioRow(_ name: String, _ value: Double?, limit: Double) -> MetricRow {
        let limitText = String(format: "×%.2f", limit)
        guard let value else { return MetricRow(name: name, value: notAvailable, limit: limitText, load: 0) }
        return MetricRow(name: name, value: String(format: "×%.2f", value), limit: limitText, load: max(value - 1, 0) / (limit - 1))
    }
}
