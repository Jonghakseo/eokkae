import PostureCore
import SwiftUI

/// The posture right now: the live camera with the calibration button, each measurement against its limit
/// (with the sensitivity that sets the limits), and today so far.
struct NowPane: View {
    private static let todayRefreshInterval: Duration = .seconds(60)

    let model: AppWindowModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            PaneTitle(title: AppPane.now.title) {
                if model.settings.isCalibrated { PresetMenu(model: model) }
            }
            NowStatusBanner(status: NowStatus(snapshot: model.snapshot, analysis: model.analysis), sittingMinutes: sittingMinutes)
            if cameraShape.isPortrait {
                HStack(alignment: .top, spacing: AppWindowLayout.sectionSpacing) {
                    camera
                    VStack(spacing: 14) {
                        CompareCard(analysis: model.analysis, sensitivity: model.settings.sensitivity, onSelect: model.select)
                        TodayCard(model: model.today) { model.open(.stats) }
                    }
                    .frame(height: cameraShape.size.height)
                }
            } else {
                HStack(alignment: .top, spacing: AppWindowLayout.sectionSpacing) {
                    camera
                    CompareCard(analysis: model.analysis, sensitivity: model.settings.sensitivity, onSelect: model.select)
                }
                TodayCard(model: model.today) { model.open(.stats) }
            }
        }
        .task(id: model.analysis != nil) {
            // Records arrive once a minute; the summary follows while the camera is on this pane.
            guard model.analysis != nil else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.todayRefreshInterval)
                model.today.load()
            }
        }
    }

    private var camera: some View {
        VStack(alignment: .leading, spacing: 8) {
            CameraCard(model: model, shape: cameraShape)
            Text(cameraCaption)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
    }

    /// What the blur or the drawing over the picture means. A baseline saved before poses were kept has no pose to draw.
    private var cameraCaption: String {
        guard model.snapshot.isCalibrated else { return "카메라를 옮기면 다시 보정해 주세요." }
        guard model.isCameraRevealed else { return "화면을 가려도 자세는 계속 살펴봐요." }
        return model.settings.baselineLandmark == nil
            ? "점과 선은 지금 자세예요. 다시 보정하면 기준 자세도 흰 점선으로 보여요."
            : "점과 선은 지금 자세, 흰 점선은 기준 자세예요."
    }

    private var cameraShape: CameraShape {
        CameraShape(frameSize: model.analysis?.frameSize, framing: model.settings.cameraFraming)
    }

    private var sittingMinutes: Int? {
        model.isWatching && model.snapshot.sittingMinutes > 0 ? model.snapshot.sittingMinutes : nil
    }
}

/// The camera card's size: a fixed width, as tall as the camera's frame makes it.
struct CameraShape: Equatable {
    static let width: CGFloat = 324
    private static let portraitAspect: CGFloat = 4.0 / 3.0
    private static let landscapeAspect: CGFloat = 3.0 / 4.0

    let size: CGSize

    /// Until a frame says the real shape, the camera framing setting gives the usual one.
    init(frameSize: CGSize?, framing: CameraFraming) {
        let aspect: CGFloat
        if let frameSize, frameSize.width > 0, frameSize.height > 0 {
            aspect = frameSize.height / frameSize.width
        } else {
            aspect = framing == .portrait ? Self.portraitAspect : Self.landscapeAspect
        }
        size = CGSize(width: Self.width, height: (Self.width * aspect).rounded())
    }

    var isPortrait: Bool { size.height > size.width }
}

struct NowStatusBanner: View {
    let status: NowStatus
    let sittingMinutes: Int?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        HStack(spacing: 14) {
            Circle().fill(tint.opacity(0.18)).frame(width: 52, height: 52).overlay { symbol }
            VStack(alignment: .leading, spacing: 3) {
                Text(status.title).font(.system(size: 21, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(status.detail).font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(2)
            }
            Spacer(minLength: 8)
            if let sittingMinutes {
                Label("앉은 지 \(sittingMinutes)분", systemImage: "chair.fill")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .frame(height: 26)
                    .background(Capsule().fill(Color.primary.opacity(0.06)))
                    .fixedSize()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(shape.fill(tint.opacity(0.11)))
        .overlay(shape.strokeBorder(tint.opacity(0.28), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private var tint: Color {
        switch status.tone {
        case .good: PostureTint.good.swiftUIColor
        case .issue: PostureTint.issue.swiftUIColor
        case .neutral: Color(nsColor: .systemGray)
        }
    }

    @ViewBuilder private var symbol: some View {
        switch status.symbol {
        case .figure(let pose):
            PostureGlyph(pose: pose, color: figureColor, size: 34)
        case .system(let name):
            Image(systemName: name).font(.system(size: 22, weight: .medium)).foregroundStyle(tint)
        }
    }

    private var figureColor: NSColor {
        switch status.tone {
        case .good: PostureTint.good.color
        case .issue: PostureTint.issue.color
        case .neutral: .systemGray
        }
    }
}
