import PostureCore
import SwiftUI

/// The live camera, and over it what the camera needs from the user: a calibration, a permission, or nothing.
struct CameraCard: View {
    /// What lies over the picture.
    enum Notice: Equatable {
        /// Calibrated and running: only the small "다시 보정" button.
        case none
        case needsCalibration
        case calibrating
        /// Calibration was asked for and starts once the camera can be measured.
        case calibrationPending
        /// No picture to show.
        case off(symbol: String, text: String, offersPrivacySettings: Bool)

        init(snapshot: MonitorSnapshot) {
            switch snapshot.phase {
            case .paused:
                self = .off(symbol: "pause.circle", text: "일시정지됨", offersPrivacySettings: false)
            case .awaitingCameraPermission:
                self = .off(symbol: "video", text: "카메라 권한을 기다리는 중이에요", offersPrivacySettings: false)
            case .cameraPermissionDenied:
                self = .off(symbol: "video.slash", text: "카메라 권한이 필요해요", offersPrivacySettings: true)
            case .cameraUnavailable:
                self = .off(symbol: "video.slash", text: "카메라를 쓸 수 없어요", offersPrivacySettings: false)
            case .calibrating:
                self = .calibrating
            case .personNotVisible, .awaitingCalibration, .cameraShared, .posture:
                if snapshot.isCalibrationPending {
                    self = .calibrationPending
                } else {
                    self = snapshot.isCalibrated ? .none : .needsCalibration
                }
            }
        }

        /// Whether there is a picture under it.
        var showsPicture: Bool {
            if case .off = self { false } else { true }
        }
    }

    /// Room for a request's text and button over the lower part of the picture.
    private static let promptHeight: CGFloat = 130

    let model: AppWindowModel
    let shape: CameraShape

    /// A calibration measures the person in the picture, so it waits for one to be there.
    private var canCalibrate: Bool {
        model.snapshot.phase != .personNotVisible
    }

    var body: some View {
        let notice = Notice(snapshot: model.snapshot)
        let outline = RoundedRectangle(cornerRadius: 14, style: .continuous)
        CameraFeed(model: model, analysis: model.analysis, baseline: model.baselinePose)
            .overlay {
                if !model.isCameraRevealed { Rectangle().fill(.ultraThinMaterial).colorScheme(.dark) }
            }
            .overlay { overlay(for: notice) }
            .overlay {
                if notice.showsPicture, !model.isCameraRevealed {
                    revealButton.padding(.bottom, notice == .none ? 0 : Self.promptHeight)
                }
            }
            .overlay(alignment: .topTrailing) {
                if notice.showsPicture, model.isCameraRevealed { hideButton }
            }
            .overlay(alignment: .topLeading) {
                if model.snapshot.isCameraOn { liveBadge }
            }
            .frame(width: shape.size.width, height: shape.size.height)
            .background(Color.black)
            .clipShape(outline)
            .overlay(outline.strokeBorder(.black.opacity(0.12), lineWidth: 0.5))
    }

    private var revealButton: some View {
        Button { model.setCameraRevealed(true) } label: {
            Label("보기", systemImage: "eye").font(.system(size: 13, weight: .semibold))
        }
        .buttonStyle(CameraPillButtonStyle())
        .help("카메라 화면을 또렷하게 보여요")
        .accessibilityLabel("카메라 화면 보기")
    }

    private var hideButton: some View {
        Button { model.setCameraRevealed(false) } label: {
            Label("가리기", systemImage: "eye.slash").font(.system(size: 11, weight: .semibold))
        }
        .buttonStyle(CameraPillButtonStyle(height: 22))
        .help("카메라 화면을 흐리게 가려요")
        .accessibilityLabel("카메라 화면 가리기")
        .padding(10)
    }

    @ViewBuilder
    private func overlay(for notice: Notice) -> some View {
        switch notice {
        case .none:
            Button(action: model.calibrate) {
                Label("다시 보정", systemImage: "scope").font(.system(size: 12, weight: .semibold))
            }
            .buttonStyle(CameraPillButtonStyle())
            .disabled(!canCalibrate)
            .help(canCalibrate ? "지금 자세를 기준 자세로 다시 저장해요" : "어깨가 화면에 보여야 보정할 수 있어요")
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 12)
        case .needsCalibration:
            prompt(title: "바르게 앉아 주세요", detail: "5초 동안 재서 기준 자세로 저장해요") {
                Button(action: model.calibrate) {
                    Label("보정 시작", systemImage: "scope").font(.system(size: 13, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!canCalibrate)
            }
        case .calibrating:
            prompt(title: "보정 중이에요", detail: "5초 동안 그대로 있어 주세요") {
                ProgressView().controlSize(.small).colorScheme(.dark)
            }
        case .calibrationPending:
            prompt(title: "보정을 기다리는 중이에요", detail: "카메라를 쓸 수 있게 되면 바로 시작해요") {
                ProgressView().controlSize(.small).colorScheme(.dark)
            }
        case .off(let symbol, let text, let offersPrivacySettings):
            VStack(spacing: 10) {
                Image(systemName: symbol).font(.system(size: 30, weight: .light))
                Text(text).font(.system(size: 13, weight: .medium))
                if offersPrivacySettings {
                    Button("시스템 설정 열기", action: model.openCameraPrivacySettings).padding(.top, 4)
                }
            }
            .foregroundStyle(.white.opacity(0.85))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(white: 0.16))
        }
    }

    /// A request over the lower part of the picture, which stays visible so the user can set up their seat.
    private func prompt(title: String, detail: String, @ViewBuilder action: () -> some View) -> some View {
        VStack(spacing: 8) {
            Spacer()
            Text(title).font(.system(size: 17, weight: .bold))
            Text(detail).font(.system(size: 12)).opacity(0.85)
            action().padding(.top, 8)
        }
        .foregroundStyle(.white)
        .padding(.bottom, 26)
        .frame(maxWidth: .infinity)
        .background(LinearGradient(colors: [.black.opacity(0.1), .black.opacity(0.72)], startPoint: .top, endPoint: .bottom))
    }

    private var liveBadge: some View {
        HStack(spacing: 5) {
            Circle().fill(Color(nsColor: .systemRed)).frame(width: 6, height: 6)
            Text("실시간").font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .frame(height: 22)
        .background(Capsule().fill(.black.opacity(0.45)))
        .padding(10)
        .accessibilityHidden(true)
    }
}

/// A dark translucent capsule that reads over any camera picture.
private struct CameraPillButtonStyle: ButtonStyle {
    var height: CGFloat = 28

    func makeBody(configuration: Configuration) -> some View {
        Pill(configuration: configuration, height: height)
    }

    /// A view of its own, because only a view reads whether the button is enabled.
    private struct Pill: View {
        let configuration: Configuration
        let height: CGFloat
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .frame(height: height)
                .background(Capsule().fill(.black.opacity(configuration.isPressed ? 0.7 : 0.5)))
                .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 0.5))
                .opacity(isEnabled ? 1 : 0.55)
                .contentShape(Capsule())
        }
    }
}
