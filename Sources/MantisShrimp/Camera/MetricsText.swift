import PostureCore

struct MetricRow: Equatable {
    let name: String
    let value: String
    let limit: String
    let isOverLimit: Bool
}

enum MetricsText {
    static let notAvailable = "–"

    static func rows(for analysis: FrameAnalysis) -> [MetricRow] {
        guard let deviations = analysis.deviations else { return [] }
        let limits = analysis.thresholds
        return [
            percentRow("어깨", deviations.shoulderTilt, limit: limits.shoulderTilt, symmetric: true),
            percentRow("고개 기울기", deviations.headTilt, limit: limits.headTilt, symmetric: true),
            percentRow("머리 처짐", deviations.headDrop, limit: limits.headDrop, symmetric: false),
            ratioRow("앞으로 기울기", deviations.leanRatio, limit: limits.leanInRatio),
            ratioRow("머리 가까움", deviations.headScaleRatio, limit: limits.headScaleRatio),
            percentRow("귀 올라감", deviations.earLiftRise, limit: limits.earLift, symmetric: false),
        ]
    }

    static func issuesLine(for analysis: FrameAnalysis) -> String {
        guard analysis.deviations != nil else { return "어깨가 화면에 안 보여요" }
        guard !analysis.instantIssues.isEmpty else { return "지금: 바른 자세" }
        return "지금: " + analysis.instantIssues.joinedTitles
    }

    private static func percentRow(_ name: String, _ value: Double?, limit: Double, symmetric: Bool) -> MetricRow {
        let limitText = String(format: symmetric ? "±%.1f%%" : "%.1f%%", limit * 100)
        guard let value else { return MetricRow(name: name, value: notAvailable, limit: limitText, isOverLimit: false) }
        let over = symmetric ? abs(value) > limit : value > limit
        return MetricRow(name: name, value: String(format: "%+.1f%%", value * 100), limit: limitText, isOverLimit: over)
    }

    private static func ratioRow(_ name: String, _ value: Double?, limit: Double) -> MetricRow {
        let limitText = String(format: "×%.2f", limit)
        guard let value else { return MetricRow(name: name, value: notAvailable, limit: limitText, isOverLimit: false) }
        return MetricRow(name: name, value: String(format: "×%.2f", value), limit: limitText, isOverLimit: value > limit)
    }
}
