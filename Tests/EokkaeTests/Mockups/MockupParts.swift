import AppKit
import EokkaeArt
import PostureCore
import SwiftUI
@testable import Eokkae

/// Design mockup of the app window (not the app's code yet): shared pieces.
enum Mock {
    static let windowSize = CGSize(width: 920, height: 640)
    static let sidebarWidth: CGFloat = 196
    static let panePadding: CGFloat = 28
    static let cardRadius: CGFloat = 12

    static let good = Color(nsColor: PostureTint.good.color)
    static let issue = Color(nsColor: PostureTint.issue.color)
    static let cardFill = Color(nsColor: NSColor(name: nil) { $0.isDark ? NSColor(white: 0.17, alpha: 1) : .white })
    static let paneFill = Color(nsColor: NSColor(name: nil) { $0.isDark ? NSColor(white: 0.115, alpha: 1) : NSColor(srgbRed: 0.961, green: 0.961, blue: 0.969, alpha: 1) })
    static let sidebarFill = Color(nsColor: NSColor(name: nil) { $0.isDark ? NSColor(white: 0.155, alpha: 1) : NSColor(srgbRed: 0.902, green: 0.906, blue: 0.918, alpha: 1) })
    static let hairline = Color(nsColor: .separatorColor)
}

extension NSAppearance {
    var isDark: Bool { bestMatch(from: [.aqua, .darkAqua]) == .darkAqua }
}

enum MockPane: String, CaseIterable, Identifiable {
    case now, stats, alerts, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .now: "지금 자세"
        case .stats: "통계"
        case .alerts: "알림"
        case .settings: "설정"
        }
    }

    var tileColor: Color {
        switch self {
        case .now: Mock.good
        case .stats: Color(nsColor: .systemBlue)
        case .alerts: Color(nsColor: .systemRed)
        case .settings: Color(nsColor: .systemGray)
        }
    }

    var symbol: String? {
        switch self {
        case .now: nil
        case .stats: "chart.bar.fill"
        case .alerts: "bell.fill"
        case .settings: "gearshape.fill"
        }
    }
}

/// What the window shows in a mockup.
struct MockState {
    enum Posture { case good, turtle, needsCalibration }

    var pane: MockPane = .now
    var posture: Posture = .good
    var cameraImage: CGImage
    var analysis: FrameAnalysis
    var baseline: BodyLandmarks?
    var stats: StatsViewModel
    var sittingMinutes = 42
    var adviceLine: String?

    var tint: Color {
        switch posture {
        case .good: Mock.good
        case .turtle: Mock.issue
        case .needsCalibration: Color(nsColor: .systemGray)
        }
    }
}

// MARK: - Small parts

struct PaneTileIcon: View {
    let pane: MockPane
    var size: CGFloat = 22

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
            .fill(pane.tileColor.gradient)
            .frame(width: size, height: size)
            .overlay {
                if let symbol = pane.symbol {
                    Image(systemName: symbol)
                        .font(.system(size: size * 0.52, weight: .semibold))
                        .foregroundStyle(.white)
                } else {
                    Image(nsImage: .postureGlyph(pose: .upright, size: NSSize(width: size * 0.72, height: size * 0.72), color: .white))
                }
            }
    }
}

struct TrafficLights: View {
    var body: some View {
        HStack(spacing: 8) {
            ForEach([Color(red: 1, green: 0.37, blue: 0.34), Color(red: 1, green: 0.74, blue: 0.18), Color(red: 0.16, green: 0.78, blue: 0.25)], id: \.self) { color in
                Circle().fill(color).frame(width: 12, height: 12)
                    .overlay(Circle().strokeBorder(.black.opacity(0.12), lineWidth: 0.5))
            }
        }
    }
}

/// A drawn switch: the offscreen renderer shows native switches as they look in an inactive window.
struct MockSwitch: View {
    let isOn: Bool
    var tint: Color = Mock.good

    var body: some View {
        Capsule()
            .fill(isOn ? AnyShapeStyle(tint) : AnyShapeStyle(Color.primary.opacity(0.18)))
            .frame(width: 38, height: 22)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle().fill(.white).shadow(color: .black.opacity(0.2), radius: 1, y: 0.5).padding(2)
            }
    }
}

/// A drawn segmented control in the macOS style.
struct MockSegmented: View {
    let options: [String]
    let selected: Int
    var minSegmentWidth: CGFloat = 58

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { index, title in
                Text(title)
                    .font(.system(size: 13, weight: index == selected ? .semibold : .regular))
                    .padding(.horizontal, 12)
                    .frame(minWidth: minSegmentWidth, minHeight: 24)
                    .background {
                        if index == selected {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color(nsColor: NSColor(name: nil) { $0.isDark ? NSColor(white: 0.36, alpha: 1) : .white }))
                                .shadow(color: .black.opacity(0.16), radius: 1.5, y: 0.5)
                        }
                    }
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.07)))
    }
}

struct MockButton: View {
    enum Kind { case normal, prominent }

    let title: String
    var symbol: String?
    var kind: Kind = .normal

    var body: some View {
        HStack(spacing: 5) {
            if let symbol { Image(systemName: symbol).font(.system(size: 11, weight: .semibold)) }
            Text(title).font(.system(size: 13, weight: kind == .prominent ? .semibold : .regular))
        }
        .foregroundStyle(kind == .prominent ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
        .padding(.horizontal, 12)
        .frame(height: 26)
        .background {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(kind == .prominent ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(Color(nsColor: NSColor(name: nil) { $0.isDark ? NSColor(white: 0.27, alpha: 1) : .white })))
                .shadow(color: .black.opacity(0.14), radius: 1, y: 0.5)
        }
        .overlay {
            if kind == .normal {
                RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Mock.hairline, lineWidth: 0.5)
            }
        }
    }
}

struct Card<Content: View>: View {
    var padding: CGFloat = 14
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Mock.cardRadius, style: .continuous).fill(Mock.cardFill))
            .overlay(RoundedRectangle(cornerRadius: Mock.cardRadius, style: .continuous).strokeBorder(Mock.hairline, lineWidth: 0.5))
    }
}

/// A settings group: a title, then rows in a card with hairlines between them.
struct SettingsGroup<Content: View>: View {
    let title: String
    var note: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Spacer()
                if let note { Text(note).font(.system(size: 11)).foregroundStyle(.secondary) }
            }
            .padding(.horizontal, 4)
            Card(padding: 0) {
                VStack(spacing: 0) { content }
            }
        }
    }
}

struct SettingsRow<Control: View>: View {
    let title: String
    var caption: String?
    var showsDivider = true
    @ViewBuilder var control: Control

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 13))
                    if let caption {
                        Text(caption).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 12)
                control
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            if showsDivider { Divider().padding(.leading, 14) }
        }
    }
}

struct PaneTitle<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Text(title).font(.system(size: 20, weight: .bold))
            Spacer()
            trailing
        }
        .frame(height: 28)
    }
}

extension PaneTitle where Trailing == EmptyView {
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}
