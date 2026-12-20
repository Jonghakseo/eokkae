import PostureCore
import SwiftUI

/// When and how Eokkae alerts: how strictly it judges, how long it waits, the sound, and the banner's size.
struct AlertsPane: View {
    private static let soundColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)

    let model: AppWindowModel

    var body: some View {
        VStack(alignment: .leading, spacing: AppWindowLayout.sectionSpacing) {
            PaneTitle(title: AppPane.alerts.title)
            SettingsGroup(title: "언제 알릴까요") {
                SettingsRow(title: "판정 기준", caption: model.settings.sensitivity.detail) {
                    OptionPicker(name: "판정 기준", selection: model.settings.sensitivity, title: \.title, onSelect: model.select)
                }
                SettingsRow(title: "알림까지", caption: model.settings.alertDelay.summary, isLast: true) {
                    OptionPicker(name: "알림까지", selection: model.settings.alertDelay, title: \.title, onSelect: model.select)
                }
            }
            SettingsGroup(title: "거북목 알림음", note: "누르면 바로 들려줘요") {
                LazyVGrid(columns: Self.soundColumns, spacing: 8) {
                    ForEach(AlertSound.allCases, id: \.self) { sound in
                        SoundChip(sound: sound, isSelected: sound == model.settings.alertSound) { model.select(sound) }
                    }
                }
                .padding(12)
            }
            SettingsGroup(title: "경고 배너", note: "바꾸면 3초 동안 미리 보여 줘요") {
                HStack(spacing: 12) {
                    ForEach(BannerSize.allCases, id: \.self) { size in
                        BannerSizeOption(size: size, isSelected: size == model.settings.bannerSize, showsCamera: model.settings.bannerShowsCamera) {
                            model.select(size)
                        }
                    }
                }
                .padding(12)
                Divider().padding(.leading, AppWindowLayout.cardPadding)
                SettingsRow(title: "카메라 화면 보여 주기", caption: "끄면 자세 경고에 카메라 화면 대신 자세 아이콘이 나와요.", isLast: true) {
                    Toggle("카메라 화면 보여 주기", isOn: Binding(get: { model.settings.bannerShowsCamera }, set: model.setBannerShowsCamera))
                        .toggleStyle(.switch)
                        .labelsHidden()
                }
            }
        }
    }
}

/// One alert sound. Every press plays it, also the selected one, so it can be heard again.
struct SoundChip: View {
    let sound: AlertSound
    let isSelected: Bool
    let onPress: () -> Void

    var body: some View {
        Button(action: onPress) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 10, weight: .semibold))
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
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var symbol: String {
        if sound == .off { return "speaker.slash.fill" }
        return isSelected ? "speaker.wave.2.fill" : "play.fill"
    }
}

/// A small picture of a screen with the banner at the size the option gives it.
struct BannerSizeOption: View {
    private static let screenHeight: CGFloat = 74
    private static let screenTop = Color(red: 0.25, green: 0.35, blue: 0.56)
    private static let screenBottom = Color(red: 0.12, green: 0.17, blue: 0.33)

    let size: BannerSize
    let isSelected: Bool
    /// The thumbnail's banner carries the camera picture, or the posture icon in its place.
    let showsCamera: Bool
    let onPress: () -> Void

    var body: some View {
        let screen = RoundedRectangle(cornerRadius: 7, style: .continuous)
        Button(action: onPress) {
            VStack(spacing: 8) {
                screen
                    .fill(LinearGradient(colors: [Self.screenTop, Self.screenBottom], startPoint: .top, endPoint: .bottom))
                    .frame(height: Self.screenHeight)
                    .overlay(alignment: .top) { banner.padding(.top, 9) }
                    .overlay { screen.strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 2.5) }
                HStack(spacing: 6) {
                    Circle()
                        .strokeBorder(isSelected ? Color.accentColor : Color.primary.opacity(0.3), lineWidth: isSelected ? 4.5 : 1)
                        .frame(width: 14, height: 14)
                    Text(size.title).font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("배너 크기 \(size.title)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// The thumbnail's banner grows as the real one does; the medium banner is the unit.
    private var scale: CGFloat {
        size.metrics.cameraWidth / BannerMetrics.medium.cameraWidth
    }

    private var banner: some View {
        HStack(spacing: 5 * scale) {
            if showsCamera {
                RoundedRectangle(cornerRadius: 2 * scale).fill(.white.opacity(0.9))
                    .frame(width: 15 * scale, height: 20 * scale)
            } else {
                PostureGlyph(pose: .turtle, color: .white, size: 13 * scale)
            }
            VStack(alignment: .leading, spacing: 3 * scale) {
                Capsule().fill(.white).frame(width: 56 * scale, height: 3.5 * scale)
                Capsule().fill(.white.opacity(0.75)).frame(width: 40 * scale, height: 2.5 * scale)
            }
        }
        .padding(.horizontal, 6 * scale)
        .padding(.vertical, 4 * scale)
        .background(RoundedRectangle(cornerRadius: 5 * scale, style: .continuous).fill(PostureTint.issue.swiftUIColor))
    }
}
