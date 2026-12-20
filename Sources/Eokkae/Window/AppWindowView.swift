import SwiftUI

/// The app window: the panes in a sidebar on the left, the chosen one on the right.
struct AppWindowView: View {
    let model: AppWindowModel

    var body: some View {
        HStack(spacing: 0) {
            Sidebar(model: model)
            Rectangle().fill(AppWindowLayout.hairline).frame(width: 0.5)
            pane
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.horizontal, AppWindowLayout.panePadding)
                .padding(.top, AppWindowLayout.paneTopPadding)
                .padding(.bottom, AppWindowLayout.paneBottomPadding)
                .background(AppWindowLayout.paneFill)
        }
        .frame(width: AppWindowLayout.width)
        .frame(minHeight: AppWindowLayout.minimumHeight)
        .environment(\.locale, .korean)
        // The content runs under the transparent title bar; the sidebar leaves room for the window buttons.
        .ignoresSafeArea()
    }

    @ViewBuilder private var pane: some View {
        switch model.pane {
        case .now: NowPane(model: model)
        case .stats: StatsPane(model: model.stats)
        case .alerts: AlertsPane(model: model)
        case .settings: SettingsPane(model: model)
        }
    }
}

struct Sidebar: View {
    /// Room for the window's close, minimize and zoom buttons.
    private static let titleBarHeight: CGFloat = 50
    private static let rowHeight: CGFloat = 34

    let model: AppWindowModel

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Color.clear.frame(height: Self.titleBarHeight)
            ForEach(AppPane.allCases) { pane in
                row(for: pane)
            }
            Spacer()
            #if !APP_STORE
            if let version = model.pendingUpdateVersion {
                Button(action: model.installPendingUpdate) {
                    Label("새 버전 \(version) 설치…", systemImage: "arrow.down.circle.fill")
                        .font(.system(size: 12, weight: .medium))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
            }
            #endif
            WatchingSwitch(model: model)
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 12)
        .frame(width: AppWindowLayout.sidebarWidth)
        .background(AppWindowLayout.sidebarFill)
    }

    private func row(for pane: AppPane) -> some View {
        let isSelected = pane == model.pane
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        return Button { model.open(pane) } label: {
            HStack(spacing: 9) {
                PaneTile(pane: pane)
                Text(pane.title).font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                Spacer()
            }
            .padding(.horizontal, 8)
            .frame(height: Self.rowHeight)
            .background { if isSelected { shape.fill(Color.primary.opacity(0.10)) } }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .keyboardShortcut(pane.shortcut, modifiers: .command)
        .help("\(pane.title) (⌘\(String(pane.shortcut.character)))")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Pauses and resumes watching, and says which of the two Eokkae is doing.
struct WatchingSwitch: View {
    let model: AppWindowModel

    var body: some View {
        let isWatching = model.isWatching
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(isWatching ? PostureTint.good.swiftUIColor : Color(nsColor: .systemGray))
                        .frame(width: 7, height: 7)
                    Text(isWatching ? "자세 보는 중" : "일시정지됨").font(.system(size: 12, weight: .semibold))
                }
                Text(isWatching ? "끄면 일시정지해요" : "켜면 다시 자세를 봐요").font(.system(size: 10)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Toggle("자세 보기", isOn: Binding(get: { isWatching }, set: model.setWatching))
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
                .tint(PostureTint.good.swiftUIColor)
                // While the permission prompt is up the camera is neither running nor pausable.
                .disabled(model.snapshot.phase == .awaitingCameraPermission)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.06)))
    }
}
