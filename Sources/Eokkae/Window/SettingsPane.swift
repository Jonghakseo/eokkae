import EokkaeArt
import PostureCore
import SwiftUI

/// The camera's framing, what Eokkae does on its own (start at login, look for updates), and what Eokkae is.
struct SettingsPane: View {
    let model: AppWindowModel

    var body: some View {
        VStack(alignment: .leading, spacing: AppWindowLayout.sectionSpacing) {
            PaneTitle(title: AppPane.settings.title)
            SettingsGroup(title: "카메라") {
                SettingsRow(
                    title: "카메라 화면",
                    caption: "\(model.settings.cameraFraming.title)는 \(model.settings.cameraFraming.detail) 화면마다 기준 자세를 따로 저장해요.",
                    isLast: model.settings.isCalibrated
                ) {
                    OptionPicker(name: "카메라 화면", selection: model.settings.cameraFraming, title: \.title, onSelect: model.select)
                }
                if !model.settings.isCalibrated {
                    SettingsRow(title: "이 화면은 아직 보정하지 않았어요", caption: "보정해야 자세를 판정할 수 있어요.", isLast: true) {
                        Button("보정하러 가기") { model.open(.now) }
                    }
                }
            }
            SettingsGroup(title: "일반") {
                general
            }
            SettingsGroup(title: "정보") {
                AboutCard()
            }
            Spacer(minLength: 0)
            HStack {
                Spacer()
                Button(action: model.quit) {
                    Label("Eokkae 종료", systemImage: "power")
                }
            }
        }
    }

    @ViewBuilder private var general: some View {
        #if APP_STORE
        launchAtLogin(isLast: true)
        #else
        launchAtLogin(isLast: !model.canUpdate)
        if model.canUpdate {
            SettingsRow(title: "업데이트 자동 확인", caption: "하루에 한 번 새 버전이 있는지 확인해요.") {
                Toggle("업데이트 자동 확인", isOn: Binding(get: { model.checksForUpdatesAutomatically }, set: model.setChecksForUpdatesAutomatically))
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            SettingsRow(title: AppVersion.label, caption: model.pendingUpdateVersion.map { "새 버전 \($0)이 있어요." }, isLast: true) {
                if model.pendingUpdateVersion == nil {
                    Button("업데이트 확인…", action: model.checkForUpdates)
                } else {
                    Button("지금 설치…", action: model.installPendingUpdate)
                }
            }
        }
        #endif
    }

    private func launchAtLogin(isLast: Bool) -> some View {
        SettingsRow(title: "로그인할 때 Eokkae 켜기", isLast: isLast) {
            Toggle("로그인할 때 Eokkae 켜기", isOn: Binding(get: { model.launchesAtLogin }, set: model.setLaunchesAtLogin))
                .toggleStyle(.switch)
                .labelsHidden()
        }
    }
}

/// Where Eokkae comes from, how to use it safely, and where to read its terms.
struct AboutCard: View {
    static let origin = "Vitalii Elenhaupt의 MantisShrimp(MIT 라이선스)를 바탕으로 만들었어요."
    static let medicalDisclaimer = "자세 습관을 돕는 생활 도구예요. 진단·치료에는 쓰지 말고, 통증이 있으면 의사와 상담하세요."
    static let links: [(title: String, url: URL)] = [
        ("개인정보 처리방침", AppLinks.privacyPolicy),
        ("라이선스", AppLinks.license),
        ("MantisShrimp", AppLinks.originalProject),
    ]
    private static let iconSize: CGFloat = 56
    private static let icon = EokkaeAppIcon.render(size: Int(iconSize) * 4)

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            if let icon = Self.icon {
                Image(decorative: icon, scale: 1).resizable().frame(width: Self.iconSize, height: Self.iconSize)
            }
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("Eokkae (어깨)").font(.system(size: 14, weight: .semibold))
                    Text(AppVersion.label).font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Group {
                    Text(Self.origin)
                    Text(Self.medicalDisclaimer)
                }
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 14) {
                    ForEach(Self.links, id: \.url) { link in
                        Link(destination: link.url) {
                            HStack(spacing: 2) {
                                Text(link.title)
                                Image(systemName: "arrow.up.right").font(.system(size: 8, weight: .semibold))
                            }
                            .font(.system(size: 12))
                        }
                    }
                }
                .padding(.top, 3)
            }
        }
        .padding(AppWindowLayout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
