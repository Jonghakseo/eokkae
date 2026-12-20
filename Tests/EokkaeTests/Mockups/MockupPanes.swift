import AppKit
import EokkaeArt
import PostureCore
import SwiftUI
@testable import Eokkae

// MARK: - 지금 자세

struct NowPane: View {
    let state: MockState

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            PaneTitle(title: MockPane.now.title)
            hero
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    CameraCard(state: state)
                    Text(state.posture == .needsCalibration ? "카메라를 옮기면 다시 보정해 주세요." : "점과 선은 지금 자세, 흰 점선은 기준 자세예요.")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                VStack(spacing: 14) {
                    CompareCard(state: state)
                    TodayCard(model: state.stats)
                }
                .frame(height: CameraCard.size.height)
            }
        }
    }

    private var hero: some View {
        HStack(spacing: 14) {
            Circle().fill(state.tint.opacity(0.18)).frame(width: 52, height: 52)
                .overlay {
                    if state.posture == .needsCalibration {
                        Image(systemName: "scope").font(.system(size: 24, weight: .medium)).foregroundStyle(state.tint)
                    } else {
                        Image(nsImage: .postureGlyph(
                            pose: state.posture == .turtle ? .turtle : .upright,
                            size: NSSize(width: 34, height: 34),
                            color: state.posture == .turtle ? PostureTint.issue.color : PostureTint.good.color
                        ))
                    }
                }
            VStack(alignment: .leading, spacing: 3) {
                Text(heroTitle).font(.system(size: 21, weight: .bold))
                Text(heroSubtitle).font(.system(size: 13)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if state.posture != .needsCalibration {
                HStack(spacing: 5) {
                    Image(systemName: "chair.fill").font(.system(size: 11))
                    Text("앉은 지 \(state.sittingMinutes)분").font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10).frame(height: 26)
                .background(Capsule().fill(Color.primary.opacity(0.06)))
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(state.tint.opacity(0.11)))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(state.tint.opacity(0.28), lineWidth: 1))
    }

    private var heroTitle: String {
        switch state.posture {
        case .good: "바른 자세"
        case .turtle: state.analysis.instantIssues.joinedTitles
        case .needsCalibration: "보정이 필요해요"
        }
    }

    private var heroSubtitle: String {
        switch state.posture {
        case .good: "기준 자세와 잘 맞아요"
        case .turtle: state.adviceLine ?? ""
        case .needsCalibration: "카메라를 둘 자리에 놓고, 바르게 앉아 보정을 눌러 주세요"
        }
    }
}

struct CameraCard: View {
    static let size = CGSize(width: 324, height: 432)

    let state: MockState

    var body: some View {
        Image(decorative: state.cameraImage, scale: 1)
            .resizable()
            .frame(width: Self.size.width, height: Self.size.height)
            .overlay {
                if state.posture == .needsCalibration {
                    LinearGradient(colors: [.black.opacity(0.15), .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                    VStack(spacing: 8) {
                        Spacer()
                        Text("바르게 앉아 주세요").font(.system(size: 17, weight: .bold))
                        Text("5초 동안 재서 기준 자세로 저장해요").font(.system(size: 12)).opacity(0.85)
                        MockButton(title: "보정 시작", symbol: "scope", kind: .prominent).padding(.top, 8)
                    }
                    .foregroundStyle(.white)
                    .padding(.bottom, 28)
                } else {
                    LandmarkCanvas(analysis: state.analysis, baseline: state.baseline)
                }
            }
            .overlay(alignment: .topLeading) {
                HStack(spacing: 5) {
                    Circle().fill(Color(nsColor: .systemRed)).frame(width: 6, height: 6)
                    Text("실시간").font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 8).frame(height: 22)
                .background(Capsule().fill(.black.opacity(0.45)))
                .padding(10)
            }
            .overlay(alignment: .bottom) {
                if state.posture != .needsCalibration {
                    HStack(spacing: 5) {
                        Image(systemName: "scope").font(.system(size: 11, weight: .semibold))
                        Text("다시 보정").font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).frame(height: 28)
                    .background(Capsule().fill(.black.opacity(0.5)))
                    .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 0.5))
                    .padding(.bottom, 12)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.black.opacity(0.12), lineWidth: 0.5))
    }
}

/// The current pose as dots and lines, and the calibrated pose as a white dashed ghost, over the mirrored picture.
struct LandmarkCanvas: View {
    let analysis: FrameAnalysis
    let baseline: BodyLandmarks?

    var body: some View {
        Canvas { context, size in
            let projection = AspectFitProjection(frameSize: analysis.frameSize, bounds: CGRect(origin: .zero, size: size), mirrored: true)
            let convert: (CGPoint) -> CGPoint = { point in
                let projected = projection.point(point)
                return CGPoint(x: projected.x, y: size.height - projected.y)
            }
            if let baseline {
                let ghost = Path(LandmarkOverlay.linesPath(baseline, convert: convert))
                context.stroke(ghost, with: .color(.white.opacity(0.95)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [5, 4]))
                for point in baseline.allPoints {
                    let center = convert(point)
                    let ring = Path(ellipseIn: CGRect(x: center.x - 5, y: center.y - 5, width: 10, height: 10))
                    context.stroke(ring, with: .color(.white.opacity(0.95)), style: StrokeStyle(lineWidth: 1.5, dash: [3, 2.5]))
                }
            }
            guard let landmarks = analysis.landmarks else { return }
            let color = analysis.instantIssues.isEmpty ? Mock.good : Mock.issue
            context.stroke(Path(LandmarkOverlay.linesPath(landmarks, convert: convert)), with: .color(color), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            for point in landmarks.allPoints {
                let center = convert(point)
                context.fill(Path(ellipseIn: CGRect(x: center.x - 5.5, y: center.y - 5.5, width: 11, height: 11)), with: .color(.white))
                context.fill(Path(ellipseIn: CGRect(x: center.x - 4, y: center.y - 4, width: 8, height: 8)), with: .color(color))
            }
        }
    }
}

/// Each measurement against its limit: the bar fills toward the tick, and turns orange past it.
struct CompareCard: View {
    struct Gauge {
        let name: String
        let value: String
        let fraction: Double
    }

    let state: MockState

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .firstTextBaseline) {
                    Text("기준 자세와 비교").font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text("세로선이 한도예요").font(.system(size: 11)).foregroundStyle(.secondary)
                }
                ForEach(gauges, id: \.name) { gauge in
                    HStack(spacing: 10) {
                        Text(gauge.name).font(.system(size: 12)).frame(width: 78, alignment: .leading)
                        GaugeBar(fraction: gauge.fraction)
                        Text(gauge.value)
                            .font(.system(size: 12, weight: .medium).monospacedDigit())
                            .foregroundStyle(gauge.fraction > 1 ? AnyShapeStyle(Mock.issue) : AnyShapeStyle(.primary))
                            .frame(width: 48, alignment: .trailing)
                    }
                    .frame(height: 22)
                }
            }
        }
    }

    private var gauges: [Gauge] {
        let rows = MetricsText.rows(for: state.analysis)
        guard let deviations = state.analysis.deviations, rows.count == 6 else {
            return ["어깨", "고개 기울기", "머리 처짐", "앞으로 기울기", "머리 가까움", "귀 올라감"].map {
                Gauge(name: $0, value: MetricsText.notAvailable, fraction: 0)
            }
        }
        let limits = state.analysis.thresholds
        let fractions: [Double] = [
            abs(deviations.shoulderTilt) / limits.shoulderTilt,
            abs(deviations.headTilt ?? 0) / limits.headTilt,
            max(deviations.headDrop ?? 0, 0) / limits.headDrop,
            max((deviations.leanRatio ?? 1) - 1, 0) / (limits.leanInRatio - 1),
            max((deviations.headScaleRatio ?? 1) - 1, 0) / (limits.headScaleRatio - 1),
            max(deviations.earLiftRise ?? 0, 0) / limits.earLift,
        ]
        return zip(rows, fractions).map { Gauge(name: $0.name, value: $0.value, fraction: $1) }
    }
}

struct GaugeBar: View {
    /// 1 is the limit; the track runs to 1.5.
    let fraction: Double
    private static let trackEnd = 1.5

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let limitX = width / Self.trackEnd
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.08)).frame(height: 6)
                Capsule().fill(fraction > 1 ? Mock.issue : Mock.good)
                    .frame(width: max(6, width * min(fraction, Self.trackEnd) / Self.trackEnd), height: 6)
                    .opacity(fraction > 0.01 ? 1 : 0)
                RoundedRectangle(cornerRadius: 1).fill(Color.primary.opacity(0.45))
                    .frame(width: 1.5, height: 13).offset(x: limitX)
            }
            .frame(height: proxy.size.height)
        }
    }
}

struct TodayCard: View {
    let model: StatsViewModel

    var body: some View {
        let states = model.report.summary.states
        let goodShare = states.classifiedSeconds > 0 ? states.goodSeconds / states.classifiedSeconds : 0
        Card {
            if !model.hasData {
                VStack(alignment: .leading, spacing: 10) {
                    Text("오늘").font(.system(size: 13, weight: .semibold))
                    VStack(spacing: 6) {
                        Image(systemName: "chart.bar").font(.system(size: 24)).foregroundStyle(.tertiary)
                        Text("아직 기록이 없어요").font(.system(size: 13, weight: .medium))
                        Text("보정하고 몇 분 지나면 여기에 보여요").font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxHeight: .infinity, alignment: .top)
            } else {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("오늘").font(.system(size: 13, weight: .semibold))
                    Spacer()
                    HStack(spacing: 2) {
                        Text("통계 보기")
                        Image(systemName: "chevron.right").font(.system(size: 9, weight: .semibold))
                    }
                    .font(.system(size: 12)).foregroundStyle(Color.accentColor)
                }
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text(PercentText.plain(goodShare)).font(.system(size: 30, weight: .bold).monospacedDigit()).foregroundStyle(Mock.good)
                    Text("바른 자세로 보냈어요").font(.system(size: 12)).foregroundStyle(.secondary)
                }
                DayStrip(timeline: model.timeline)
                HStack(spacing: 0) {
                    tile(.good, states.goodSeconds)
                    tile(.poor, states.poorSeconds)
                    tile(.absent, states.absentSeconds)
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
            }
        }
    }

    private func tile(_ state: PostureState, _ seconds: Double) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Circle().fill(state.color).frame(width: 6, height: 6)
                Text(state.title).font(.system(size: 10)).foregroundStyle(.secondary)
            }
            Text(DurationText.format(seconds)).font(.system(size: 12, weight: .semibold).monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Today's five-minute slots as one strip with hour labels.
struct DayStrip: View {
    let timeline: PostureTimeline

    var body: some View {
        let hours = timeline.visibleHours
        let span = Double(hours.upperBound - hours.lowerBound)
        VStack(spacing: 3) {
            GeometryReader { proxy in
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.06))
                    ForEach(timeline.days.last?.slots ?? [], id: \.startMinute) { slot in
                        let start = (Double(slot.startMinute) / 60 - Double(hours.lowerBound)) / span
                        let width = Double(timeline.slotMinutes) / 60 / span
                        Rectangle().fill(slot.state.color)
                            .frame(width: proxy.size.width * width + 0.5, height: proxy.size.height)
                            .offset(x: proxy.size.width * start)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            .frame(height: 16)
            HStack {
                Text("\(hours.lowerBound)시")
                Spacer()
                Text("\((hours.lowerBound + hours.upperBound) / 2)시")
                Spacer()
                Text("\(hours.upperBound)시")
            }
            .font(.system(size: 10)).foregroundStyle(.secondary)
        }
    }
}

// MARK: - 통계

struct StatsPane: View {
    let model: StatsViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            PaneTitle(title: MockPane.stats.title) {
                MockSegmented(options: StatsRange.allCases.map(\.title), selected: 0, minSegmentWidth: 50)
                MockButton(title: "통계 복사", symbol: "doc.on.doc")
                MockButton(title: "초기화…")
            }
            ScrollView {
                StatsContentView(model: model)
            }
        }
    }
}

// MARK: - 알림

struct AlertsPane: View {
    private static let sounds = AlertSound.allCases
    private static let selectedSound = AlertSound.funk
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PaneTitle(title: MockPane.alerts.title)
            SettingsGroup(title: "언제 알릴까요") {
                SettingsRow(title: "판정 기준", caption: "느슨하게는 확실히 나쁠 때만, 엄격하게는 조금만 흐트러져도 문제 자세로 봐요.") {
                    MockSegmented(options: ["느슨하게", "보통", "엄격하게"], selected: 1)
                }
                SettingsRow(title: "알림까지", caption: "문제 자세가 3분 안에 1분 쌓이면 알려요.", showsDivider: false) {
                    MockSegmented(options: AlertDelay.allCases.map(\.title), selected: 2, minSegmentWidth: 46)
                }
            }
            SettingsGroup(title: "거북목 알림음", note: "누르면 바로 들려줘요") {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(Self.sounds, id: \.self) { sound in
                        SoundChip(sound: sound, isSelected: sound == Self.selectedSound)
                    }
                }
                .padding(12)
            }
            SettingsGroup(title: "경고 배너", note: "고르면 3초 동안 미리 보여 줘요") {
                HStack(spacing: 12) {
                    ForEach(BannerSize.allCases, id: \.self) { size in
                        BannerSizeOption(size: size, isSelected: size == .medium)
                    }
                }
                .padding(12)
            }
        }
    }
}

struct SoundChip: View {
    let sound: AlertSound
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol).font(.system(size: 10, weight: .semibold))
                .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                .frame(width: 14)
            Text(sound.title).font(.system(size: 12, weight: isSelected ? .semibold : .regular))
            Spacer(minLength: 0)
        }
        .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isSelected ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(Color.primary.opacity(0.05)))
        }
    }

    private var symbol: String {
        if sound == .off { return "speaker.slash.fill" }
        return isSelected ? "speaker.wave.2.fill" : "play.fill"
    }
}

/// A small picture of a screen with the banner at the size the option gives it.
struct BannerSizeOption: View {
    let size: BannerSize
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.25, green: 0.35, blue: 0.56), Color(red: 0.12, green: 0.17, blue: 0.33)], startPoint: .top, endPoint: .bottom))
                .frame(height: 74)
                .overlay(alignment: .top) {
                    banner.padding(.top, 9)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2.5)
                }
            HStack(spacing: 6) {
                Circle()
                    .strokeBorder(isSelected ? Color.accentColor : Color.primary.opacity(0.3), lineWidth: isSelected ? 4.5 : 1)
                    .frame(width: 14, height: 14)
                Text(size.title).font(.system(size: 12, weight: isSelected ? .semibold : .regular))
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var scale: CGFloat {
        switch size {
        case .small: 0.7
        case .medium: 1
        case .large: 1.4
        }
    }

    private var banner: some View {
        HStack(spacing: 5 * scale) {
            RoundedRectangle(cornerRadius: 2 * scale).fill(.white.opacity(0.9))
                .frame(width: 15 * scale, height: 20 * scale)
            VStack(alignment: .leading, spacing: 3 * scale) {
                Capsule().fill(.white).frame(width: 56 * scale, height: 3.5 * scale)
                Capsule().fill(.white.opacity(0.75)).frame(width: 40 * scale, height: 2.5 * scale)
            }
        }
        .padding(.horizontal, 6 * scale).padding(.vertical, 4 * scale)
        .background(RoundedRectangle(cornerRadius: 5 * scale, style: .continuous).fill(Mock.issue))
    }
}

// MARK: - 설정

struct SettingsPane: View {
    var showsUpdates = true

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PaneTitle(title: MockPane.settings.title)
            SettingsGroup(title: "카메라") {
                SettingsRow(title: "카메라 화면", caption: "세로는 아래까지, 가로는 넓게 보여요. 화면마다 기준 자세를 따로 저장해요.", showsDivider: false) {
                    MockSegmented(options: ["세로", "가로"], selected: 0)
                }
            }
            SettingsGroup(title: "일반") {
                SettingsRow(title: "로그인할 때 Eokkae 켜기", showsDivider: showsUpdates) {
                    MockSwitch(isOn: true, tint: .accentColor)
                }
                if showsUpdates {
                    SettingsRow(title: "업데이트 자동 확인", caption: "하루에 한 번 새 버전이 있는지 확인해요.") {
                        MockSwitch(isOn: true, tint: .accentColor)
                    }
                    SettingsRow(title: "버전 0.3.0 (52)", caption: "최신 버전이에요.", showsDivider: false) {
                        MockButton(title: "업데이트 확인…")
                    }
                }
            }
            SettingsGroup(title: "정보") {
                HStack(alignment: .top, spacing: 14) {
                    if let icon = EokkaeAppIcon.render(size: 256) {
                        Image(decorative: icon, scale: 1).resizable().frame(width: 56, height: 56)
                    }
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Eokkae (어깨)").font(.system(size: 14, weight: .semibold))
                        Text("Vitalii Elenhaupt의 MantisShrimp(MIT 라이선스)를 바탕으로 만들었어요.")
                            .font(.system(size: 12)).foregroundStyle(.secondary)
                        Text("자세 습관용 도구예요. 통증이 있으면 전문가와 상담하세요.")
                            .font(.system(size: 12)).foregroundStyle(.secondary)
                        HStack(spacing: 14) {
                            link("개인정보 처리방침")
                            link("라이선스")
                            link("GitHub")
                        }
                        .padding(.top, 3)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer(minLength: 0)
            HStack {
                Spacer()
                MockButton(title: "Eokkae 종료", symbol: "power")
            }
        }
    }

    private func link(_ title: String) -> some View {
        HStack(spacing: 2) {
            Text(title)
            Image(systemName: "arrow.up.right").font(.system(size: 8, weight: .semibold))
        }
        .font(.system(size: 12)).foregroundStyle(Color.accentColor)
    }
}
