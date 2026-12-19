import Foundation

/// One line per posture issue: what moved away from the baseline, by how much, and how to fix it.
public enum PostureAdvice {
    private static let separator = " · "

    public static func lines(for issues: Set<PostureIssue>, deviations: PostureDeviations, thresholds: PostureThresholds) -> [String] {
        PostureIssue.allCases
            .filter(issues.contains)
            .compactMap { line(for: $0, deviations: deviations, thresholds: thresholds) }
    }

    public static func line(for issue: PostureIssue, deviations: PostureDeviations, thresholds: PostureThresholds) -> String? {
        switch issue {
        case .leftShoulderRaised:
            advice("왼쪽 어깨가 올라가 \(degrees(deviations.shoulderTilt))° 기울었어요", "어깨 힘을 빼고 내리세요")
        case .rightShoulderRaised:
            advice("오른쪽 어깨가 올라가 \(degrees(deviations.shoulderTilt))° 기울었어요", "어깨 힘을 빼고 내리세요")
        case .headTiltedLeft:
            deviations.headTilt.map { advice("고개가 왼쪽으로 \(degrees($0))° 기울었어요", "고개를 똑바로 세우세요") }
        case .headTiltedRight:
            deviations.headTilt.map { advice("고개가 오른쪽으로 \(degrees($0))° 기울었어요", "고개를 똑바로 세우세요") }
        case .headForward:
            forwardHeadLine(deviations, thresholds: thresholds)
        case .slouching:
            deviations.headDrop.map { advice("머리가 기준보다 \(percent($0))% 처졌어요", "등을 펴고 앉으세요") }
        case .leaningIn:
            deviations.leanRatio.map { advice("몸이 기준보다 \(percent($0 - 1))% 화면에 가까워요", "등받이에 기대 앉으세요") }
        }
    }

    private static func forwardHeadLine(_ deviations: PostureDeviations, thresholds: PostureThresholds) -> String? {
        if let ratio = deviations.headScaleRatio, ratio > thresholds.headScaleRatio {
            return advice("머리가 기준보다 \(percent(ratio - 1))% 화면에 가까워요", "턱을 당기고 머리를 뒤로 빼세요")
        }
        if let rise = deviations.earLiftRise, rise > thresholds.earLift {
            return advice("고개가 숙여졌어요", "화면을 눈높이로 올리세요")
        }
        return nil
    }

    private static func advice(_ problem: String, _ tip: String) -> String {
        problem + separator + tip
    }

    /// Tilts are height differences over a length, so the angle is their arcsine. Never shown as 0° for a real issue.
    static func degrees(_ tilt: Double) -> Int {
        let angle = asin(min(abs(tilt), 1)) * 180 / .pi
        return max(1, Int(angle.rounded()))
    }

    static func percent(_ fraction: Double) -> Int {
        max(1, Int((abs(fraction) * 100).rounded()))
    }
}
