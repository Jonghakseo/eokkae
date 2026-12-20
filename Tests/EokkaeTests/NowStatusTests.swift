import CoreGraphics
import EokkaeArt
import PostureCore
import Testing
@testable import Eokkae

struct NowStatusTests {
    private static let thresholds = Sensitivity.medium.thresholds

    private static func status(_ phase: MonitorPhase, analysis: FrameAnalysis? = nil) -> NowStatus {
        NowStatus(snapshot: MonitorSnapshot(phase: phase, isCalibrated: true), analysis: analysis)
    }

    @Test func goodPostureIsGreenWithTheUprightFigure() {
        let status = Self.status(.posture(sustained: [], instant: []))
        #expect(status.title == "바른 자세")
        #expect(status.tone == .good)
        #expect(status.symbol == .figure(.upright))
    }

    @Test func anIssueNamesItAndSaysHowToFixItFromTheLiveFrame() {
        let analysis = FrameAnalysis(
            frameSize: CGSize(width: 3, height: 4), landmarks: nil,
            deviations: PostureDeviations(shoulderTilt: 0, headDrop: 0.2),
            thresholds: Self.thresholds, instantIssues: [.slouching]
        )
        let status = Self.status(.posture(sustained: [], instant: [.slouching]), analysis: analysis)
        #expect(status.title == "구부정함 (머리 처짐)")
        #expect(status.detail == "머리가 기준보다 20% 처졌어요 · 등을 펴고 앉으세요")
        #expect(status.tone == .issue)
        #expect(status.symbol == .figure(.turtle))
    }

    @Test func anIssueWithoutALiveFrameStillAsksToSitUp() {
        let status = Self.status(.posture(sustained: [.headForward], instant: [.headForward]))
        #expect(status.title == "거북목 (머리 앞으로)")
        #expect(status.detail == "자세를 바로 해 주세요")
    }

    @Test func theIssueShownIsTheOneRightNowNotTheSustainedOne() {
        let status = Self.status(.posture(sustained: [.headForward], instant: []))
        #expect(status.tone == .good)
    }

    @Test func phasesThatJudgeNothingAreNeutralAndSayWhy() {
        let phases: [(MonitorPhase, String)] = [
            (.paused, "일시정지됨"),
            (.awaitingCameraPermission, "카메라 권한을 기다리는 중이에요"),
            (.cameraPermissionDenied, "카메라 권한이 필요해요"),
            (.cameraUnavailable, "카메라를 쓸 수 없어요"),
            (.personNotVisible, "어깨가 화면에 안 보여요"),
            (.awaitingCalibration, "보정이 필요해요"),
            (.calibrating, "보정 중이에요"),
            (.cameraShared, "다른 앱이 카메라를 쓰고 있어요"),
        ]
        for (phase, title) in phases {
            let status = Self.status(phase)
            #expect(status.title == title)
            #expect(status.tone == .neutral)
            #expect(!status.detail.isEmpty)
        }
    }
}

struct CameraCardNoticeTests {
    private static func notice(_ phase: MonitorPhase, calibrated: Bool = true, pending: Bool = false) -> CameraCard.Notice {
        CameraCard.Notice(snapshot: MonitorSnapshot(phase: phase, isCalibrated: calibrated, isCalibrationPending: pending))
    }

    @Test func aCalibratedRunningCameraShowsOnlyThePicture() {
        #expect(Self.notice(.posture(sustained: [], instant: [])) == .none)
        #expect(Self.notice(.personNotVisible) == .none)
    }

    @Test func withoutABaselineTheCameraAsksForACalibration() {
        #expect(Self.notice(.awaitingCalibration, calibrated: false) == .needsCalibration)
        #expect(Self.notice(.personNotVisible, calibrated: false) == .needsCalibration)
    }

    @Test func aCalibrationUnderWayOrWaitingSaysSo() {
        #expect(Self.notice(.calibrating, calibrated: false) == .calibrating)
        #expect(Self.notice(.cameraShared, calibrated: false, pending: true) == .calibrationPending)
        #expect(Self.notice(.cameraShared, calibrated: true, pending: true) == .calibrationPending)
    }

    @Test func aCameraThatIsOffShowsWhyInPlaceOfThePicture() {
        for phase in [MonitorPhase.paused, .awaitingCameraPermission, .cameraPermissionDenied, .cameraUnavailable] {
            guard case .off = Self.notice(phase) else {
                Issue.record("\(phase) has no picture to show")
                continue
            }
            #expect(!MonitorSnapshot(phase: phase, isCalibrated: true).isCameraOn)
        }
        #expect(MonitorSnapshot(phase: .calibrating, isCalibrated: true).isCameraOn)
        #expect(MonitorSnapshot(phase: .cameraShared, isCalibrated: true).isCameraOn)
    }

    @Test func onlyADeniedPermissionOffersTheSystemSettings() {
        guard case .off(_, _, let offers) = Self.notice(.cameraPermissionDenied) else {
            Issue.record("a denied permission shows no picture")
            return
        }
        #expect(offers)
        guard case .off(_, _, let offersWhenPaused) = Self.notice(.paused) else {
            Issue.record("a paused camera shows no picture")
            return
        }
        #expect(!offersWhenPaused)
    }
}

struct CameraShapeTests {
    @Test func theCardIsAsTallAsTheFrameMakesIt() {
        #expect(CameraShape(frameSize: CGSize(width: 1200, height: 1600), framing: .portrait).size == CGSize(width: 324, height: 432))
        #expect(CameraShape(frameSize: CGSize(width: 1920, height: 1080), framing: .portrait).size == CGSize(width: 324, height: 182))
    }

    @Test func beforeAFrameTheFramingSettingGivesTheShape() {
        #expect(CameraShape(frameSize: nil, framing: .portrait).isPortrait)
        #expect(!CameraShape(frameSize: nil, framing: .landscape).isPortrait)
        #expect(CameraShape(frameSize: .zero, framing: .landscape).size == CGSize(width: 324, height: 243))
    }
}

struct MetricsTextTests {
    private static let limits = PostureThresholds.standard

    private static func rows(_ deviations: PostureDeviations) -> [String: MetricRow] {
        Dictionary(uniqueKeysWithValues: MetricsText.rows(of: deviations, limits: limits).map { ($0.name, $0) })
    }

    @Test func loadIsOneAtTheLimit() {
        let rows = Self.rows(PostureDeviations(
            shoulderTilt: -Self.limits.shoulderTilt, headTilt: Self.limits.headTilt, headDrop: Self.limits.headDrop,
            leanRatio: Self.limits.leanInRatio, headScaleRatio: Self.limits.headScaleRatio, earLiftRise: Self.limits.earLift
        ))
        #expect(rows.count == 6)
        for row in rows.values {
            #expect(abs(row.load - 1) < 1e-9)
            #expect(!row.isOverLimit)
        }
    }

    @Test func aTiltCountsEitherWayButADropOnlyDownward() {
        let rows = Self.rows(PostureDeviations(shoulderTilt: -0.09, headTilt: 0.24, headDrop: -0.3, leanRatio: 0.8, headScaleRatio: 1.24, earLiftRise: -0.1))
        #expect(rows["어깨"]?.isOverLimit == true)
        #expect(rows["고개 기울기"]?.isOverLimit == true)
        #expect(rows["머리 처짐"]?.load == 0)
        #expect(rows["앞으로 기울기"]?.load == 0)
        #expect(rows["머리 가까움"]?.isOverLimit == true)
        #expect(rows["귀 올라감"]?.load == 0)
    }

    @Test func theLimitsShownFollowTheSensitivity() {
        let strict = MetricsText.emptyRows(limits: Sensitivity.high.thresholds).map(\.limit)
        let relaxed = MetricsText.emptyRows(limits: Sensitivity.low.thresholds).map(\.limit)
        #expect(strict == ["±4.5%", "±12.0%", "10.0%", "×1.15", "×1.12", "20.0%"])
        #expect(relaxed == ["±9.0%", "±24.0%", "20.0%", "×1.30", "×1.24", "40.0%"])
    }

    @Test func withoutMeasurementsTheRowsStayWithNoValues() {
        let rows = MetricsText.emptyRows(limits: Self.limits)
        #expect(rows.map(\.name) == ["어깨", "고개 기울기", "머리 처짐", "앞으로 기울기", "머리 가까움", "귀 올라감"])
        #expect(rows.allSatisfy { $0.value == MetricsText.notAvailable && $0.load == 0 })
    }
}
