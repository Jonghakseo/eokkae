import AppKit
import EokkaeArt
import PostureCore
import SwiftUI
@testable import Eokkae

struct PaneContent: View {
    let state: MockState

    var body: some View {
        Group {
            switch state.pane {
            case .now: NowPane(state: state)
            case .stats: StatsPane(model: state.stats)
            case .alerts: AlertsPane()
            case .settings: SettingsPane()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// Layout A: a sidebar with the four panes, and the monitoring switch at its foot.
struct SidebarWindow: View {
    let state: MockState

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle().fill(Mock.hairline).frame(width: 0.5)
            PaneContent(state: state)
                .padding(.horizontal, Mock.panePadding)
                .padding(.top, 20)
                .padding(.bottom, 22)
                .background(Mock.paneFill)
        }
        .frame(width: Mock.windowSize.width, height: Mock.windowSize.height)
        .overlay(alignment: .topLeading) { TrafficLights().padding(.leading, 18).padding(.top, 18) }
        .windowChrome()
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 2) {
            Color.clear.frame(height: 50)
            ForEach(MockPane.allCases) { pane in
                HStack(spacing: 9) {
                    PaneTileIcon(pane: pane)
                    Text(pane.title).font(.system(size: 13, weight: pane == state.pane ? .semibold : .regular))
                    Spacer()
                }
                .padding(.horizontal, 8)
                .frame(height: 34)
                .background {
                    if pane == state.pane {
                        RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.10))
                    }
                }
            }
            Spacer()
            MonitoringCard(state: state)
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 12)
        .frame(width: Mock.sidebarWidth)
        .background(Mock.sidebarFill)
    }
}

/// The switch that pauses and resumes watching, with what Eokkae is doing now.
struct MonitoringCard: View {
    let state: MockState

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Circle().fill(Mock.good).frame(width: 7, height: 7)
                    Text("자세 보는 중").font(.system(size: 12, weight: .semibold))
                }
                Text("끄면 일시정지해요").font(.system(size: 10)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            MockSwitch(isOn: true)
        }
        .padding(.horizontal, 10).padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.06)))
    }
}

/// Layout B: no sidebar; the panes are tabs in the title bar.
struct TabsWindow: View {
    static let size = CGSize(width: 740, height: 694)

    let state: MockState

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                HStack(spacing: 4) {
                    ForEach(MockPane.allCases) { pane in
                        VStack(spacing: 3) {
                            PaneTileIcon(pane: pane, size: 20)
                            Text(pane.title).font(.system(size: 11, weight: pane == state.pane ? .semibold : .regular))
                        }
                        .frame(width: 72, height: 46)
                        .background {
                            if pane == state.pane {
                                RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.09))
                            }
                        }
                    }
                }
                HStack {
                    TrafficLights().padding(.leading, 18)
                    Spacer()
                    HStack(spacing: 7) {
                        Text("자세 보는 중").font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
                        MockSwitch(isOn: true)
                    }
                    .padding(.trailing, 18)
                }
            }
            .frame(height: 60)
            .background(Mock.paneFill)
            Rectangle().fill(Mock.hairline).frame(height: 0.5)
            PaneContent(state: state)
                .padding(.horizontal, Mock.panePadding)
                .padding(.top, 16)
                .padding(.bottom, 22)
                .background(Mock.paneFill)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .windowChrome()
    }
}

private extension View {
    func windowChrome() -> some View {
        clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.black.opacity(0.22), lineWidth: 0.5))
            .shadow(color: .black.opacity(0.45), radius: 28, y: 16)
    }
}

/// A desktop with a plain menu bar (clock and Eokkae's icon only) and the window under it.
struct MockDesktop<Window: View>: View {
    static var margin: CGSize { CGSize(width: 90, height: 52) }

    let icon: StatusIcon.Key
    var caption: String?
    var showsQuickMenu = false
    @ViewBuilder var window: Window

    var body: some View {
        VStack(spacing: 0) {
            menuBar
            if let caption {
                Text(caption)
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.8))
                    .padding(.top, 16)
            }
            Spacer(minLength: 0)
            window
            Spacer(minLength: 0)
        }
        .background(LinearGradient(
            colors: [Color(red: 0.18, green: 0.27, blue: 0.47), Color(red: 0.06, green: 0.10, blue: 0.22)],
            startPoint: .top, endPoint: .bottom
        ))
        .overlay(alignment: .topTrailing) {
            if showsQuickMenu { QuickMenu().padding(.top, 30).padding(.trailing, 150) }
        }
    }

    private var menuBar: some View {
        HStack(spacing: 14) {
            Spacer()
            Image(nsImage: StatusIcon.image(for: icon))
                .resizable().frame(width: 18, height: 18)
                .padding(.horizontal, 7).padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 5).fill(.white.opacity(0.28)))
            Text("6월 10일 (수) 오후 6:20").font(.system(size: 13, weight: .medium)).foregroundStyle(.white)
        }
        .padding(.horizontal, 16)
        .frame(height: 26)
        .background(.white.opacity(0.10))
    }
}

/// What a right click on the menu bar icon shows: the few things worth doing without opening the window.
struct QuickMenu: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("바른 자세 · 앉은 지 42분").foregroundStyle(.secondary).padding(.horizontal, 10).frame(height: 24)
            separator
            item("Eokkae 열기", highlighted: true)
            item("일시정지")
            separator
            item("종료", shortcut: "⌘Q")
        }
        .font(.system(size: 13))
        .padding(5)
        .frame(width: 220)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color(nsColor: NSColor(name: nil) { $0.isDark ? NSColor(white: 0.2, alpha: 1) : NSColor(white: 0.96, alpha: 1) })))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.black.opacity(0.18), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.35), radius: 14, y: 8)
    }

    private var separator: some View {
        Rectangle().fill(Mock.hairline).frame(height: 1).padding(.horizontal, 10).padding(.vertical, 5)
    }

    private func item(_ title: String, shortcut: String? = nil, highlighted: Bool = false) -> some View {
        HStack {
            Text(title)
            Spacer()
            if let shortcut { Text(shortcut).foregroundStyle(highlighted ? AnyShapeStyle(.white.opacity(0.8)) : AnyShapeStyle(.secondary)) }
        }
        .foregroundStyle(highlighted ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
        .padding(.horizontal, 10)
        .frame(height: 24)
        .background { if highlighted { RoundedRectangle(cornerRadius: 5).fill(Color.accentColor) } }
    }
}
