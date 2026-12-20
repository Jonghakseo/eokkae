import EokkaeArt
import PostureCore

/// What the "지금 자세" pane says at its top: the posture right now, or why it is not being judged.
struct NowStatus: Equatable {
    enum Tone: Equatable {
        case good
        case issue
        case neutral
    }

    enum Symbol: Equatable {
        case figure(PostureFigure.Pose)
        case system(String)
    }

    let title: String
    let detail: String
    let tone: Tone
    let symbol: Symbol

    /// `analysis` is the live frame, when there is one: it says how far off the posture is.
    init(snapshot: MonitorSnapshot, analysis: FrameAnalysis?) {
        switch snapshot.phase {
        case .paused:
            self.init("일시정지됨", "왼쪽 아래 스위치를 켜면 다시 자세를 봐요", .neutral, .system("pause.fill"))
        case .awaitingCameraPermission:
            self.init("카메라 권한을 기다리는 중이에요", "권한 창에서 허용을 눌러 주세요", .neutral, .system("video.fill"))
        case .cameraPermissionDenied:
            self.init("카메라 권한이 필요해요", "시스템 설정 > 개인정보 보호 및 보안 > 카메라에서 Eokkae를 켜 주세요", .neutral, .system("video.slash.fill"))
        case .cameraUnavailable:
            self.init("카메라를 쓸 수 없어요", "카메라가 연결돼 있는지 확인해 주세요", .neutral, .system("video.slash.fill"))
        case .personNotVisible:
            self.init("어깨가 화면에 안 보여요", "어깨까지 화면에 들어오게 앉아 주세요", .neutral, .figure(.upright))
        case .awaitingCalibration:
            self.init("보정이 필요해요", "카메라를 둘 자리에 놓고, 바르게 앉아 보정을 눌러 주세요", .neutral, .system("scope"))
        case .calibrating:
            self.init("보정 중이에요", "5초 동안 바른 자세를 유지해 주세요", .neutral, .system("scope"))
        case .cameraShared:
            self.init("다른 앱이 카메라를 쓰고 있어요", "그 앱이 카메라를 끄면 다시 자세를 봐요", .neutral, .system("video.fill"))
        case .posture(_, let instant) where instant.isEmpty:
            self.init("바른 자세", "기준 자세와 잘 맞아요", .good, .figure(.upright))
        case .posture(_, let instant):
            self.init(instant.joinedTitles, Self.advice(for: instant, analysis: analysis), .issue, .figure(.turtle))
        }
    }

    private init(_ title: String, _ detail: String, _ tone: Tone, _ symbol: Symbol) {
        self.title = title
        self.detail = detail
        self.tone = tone
        self.symbol = symbol
    }

    private static let plainAdvice = "자세를 바로 해 주세요"

    /// The first thing to fix, with how far off it is; the plain request until a frame gives the numbers.
    private static func advice(for issues: Set<PostureIssue>, analysis: FrameAnalysis?) -> String {
        guard let analysis, let deviations = analysis.deviations else { return plainAdvice }
        return PostureAdvice.lines(for: issues, deviations: deviations, thresholds: analysis.thresholds).first ?? plainAdvice
    }
}
