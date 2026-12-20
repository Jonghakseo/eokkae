import PostureCore
import SwiftUI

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

struct Card<Content: View>: View {
    var padding = AppWindowLayout.cardPadding
    @ViewBuilder var content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: AppWindowLayout.cardRadius, style: .continuous)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(shape.fill(AppWindowLayout.cardFill))
            .overlay(shape.strokeBorder(AppWindowLayout.hairline, lineWidth: 0.5))
    }
}

/// A group of settings: a title with an optional note beside it, then the rows in one card.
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

/// One setting: its name and what it does on the left, its control on the right.
struct SettingsRow<Control: View>: View {
    let title: String
    var caption: String?
    var isLast = false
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
            .padding(.horizontal, AppWindowLayout.cardPadding)
            .padding(.vertical, 10)
            if !isLast { Divider().padding(.leading, AppWindowLayout.cardPadding) }
        }
    }
}

/// A segmented picker over an enum's cases.
struct OptionPicker<Option: Hashable & CaseIterable>: View where Option.AllCases: RandomAccessCollection {
    let name: String
    let selection: Option
    let title: (Option) -> String
    let onSelect: (Option) -> Void

    var body: some View {
        Picker(name, selection: Binding(get: { selection }, set: onSelect)) {
            ForEach(Option.allCases, id: \.self) { option in
                Text(title(option)).tag(option)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()
    }
}

/// The pane's icon as a small colored tile, like the ones in System Settings.
struct PaneTile: View {
    let pane: AppPane
    var size: CGFloat = 22

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
            .fill(pane.tileColor.gradient)
            .frame(width: size, height: size)
            .overlay {
                if let symbol = pane.symbol {
                    Image(systemName: symbol).font(.system(size: size * 0.52, weight: .semibold)).foregroundStyle(.white)
                } else {
                    PostureGlyph(pose: .upright, color: .white, size: size * 0.72)
                }
            }
    }
}
