import Testing
@testable import PostureCore

struct PostureAdviceTests {
    private let thresholds = PostureThresholds.standard

    @Test func headCloserShowsHowMuchCloser() {
        let deviations = PostureDeviations(shoulderTilt: 0, headScaleRatio: 1.18)
        #expect(PostureAdvice.lines(for: [.headForward], deviations: deviations, thresholds: thresholds)
            == ["머리가 기준보다 18% 화면에 가까워요 · 턱을 당기고 머리를 뒤로 빼세요"])
    }

    @Test func liftedEarsMeanTheHeadDropped() {
        let deviations = PostureDeviations(shoulderTilt: 0, headScaleRatio: 1.0, earLiftRise: 0.3)
        #expect(PostureAdvice.lines(for: [.headForward], deviations: deviations, thresholds: thresholds)
            == ["고개가 숙여졌어요 · 화면을 눈높이로 올리세요"])
    }

    @Test func linesFollowIssueOrderWithRealValues() {
        let deviations = PostureDeviations(shoulderTilt: -0.07, headTilt: 0.2, headDrop: 0.12, leanRatio: 1.2)
        let lines = PostureAdvice.lines(
            for: [.leaningIn, .slouching, .rightShoulderRaised, .headTiltedRight],
            deviations: deviations,
            thresholds: thresholds
        )
        #expect(lines == [
            "오른쪽 어깨가 올라가 4° 기울었어요 · 어깨 힘을 빼고 내리세요",
            "고개가 오른쪽으로 12° 기울었어요 · 고개를 똑바로 세우세요",
            "머리가 기준보다 12% 처졌어요 · 등을 펴고 앉으세요",
            "몸이 기준보다 20% 화면에 가까워요 · 등받이에 기대 앉으세요",
        ])
    }

    @Test func leftSideIssuesNameTheLeftSide() {
        let deviations = PostureDeviations(shoulderTilt: 0.05, headTilt: -0.15)
        #expect(PostureAdvice.lines(for: [.leftShoulderRaised, .headTiltedLeft], deviations: deviations, thresholds: thresholds) == [
            "왼쪽 어깨가 올라가 3° 기울었어요 · 어깨 힘을 빼고 내리세요",
            "고개가 왼쪽으로 9° 기울었어요 · 고개를 똑바로 세우세요",
        ])
    }

    @Test func missingValuesSkipTheLine() {
        let deviations = PostureDeviations(shoulderTilt: 0)
        #expect(PostureAdvice.lines(for: [.slouching, .headForward, .leaningIn], deviations: deviations, thresholds: thresholds).isEmpty)
    }

    @Test func noIssuesNoLines() {
        #expect(PostureAdvice.lines(for: [], deviations: PostureDeviations(shoulderTilt: 0.3), thresholds: thresholds).isEmpty)
    }

    @Test func tinyValuesNeverReadAsZero() {
        #expect(PostureAdvice.degrees(0.001) == 1)
        #expect(PostureAdvice.percent(0.001) == 1)
    }
}
