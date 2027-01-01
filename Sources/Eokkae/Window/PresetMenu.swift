import PostureCore
import SwiftUI

/// The calibration in use, and behind it the saved ones to switch to, and what can be done with them.
struct PresetMenu: View {
    private static let maximumWidth: CGFloat = 240

    let model: AppWindowModel

    @State private var name = ""
    @State private var isAdding = false
    @State private var isRenaming = false
    @State private var isRemoving = false
    /// The preset a dialog was opened for, whatever is selected by the time it is answered.
    @State private var target: PosturePreset?

    private var presets: PosturePresets { model.settings.presets }

    var body: some View {
        Menu {
            Picker("프리셋", selection: Binding(get: { presets.selected?.id }, set: { if let id = $0 { model.selectPreset(id) } })) {
                ForEach(presets.all) { preset in
                    Text(preset.name).tag(Optional(preset.id))
                }
            }
            .pickerStyle(.inline)
            Divider()
            Button("새 프리셋 만들기…") {
                name = presets.suggestedName
                isAdding = true
            }
            .disabled(!model.canAddPreset)
            Button("이름 바꾸기…") {
                target = presets.selected
                name = target?.name ?? ""
                isRenaming = true
            }
            Button("삭제…") {
                target = presets.selected
                isRemoving = true
            }
            .disabled(!presets.canRemove)
        } label: {
            Label(presets.selected?.name ?? "", systemImage: "bookmark").labelStyle(.titleAndIcon).lineLimit(1)
        }
        .frame(maxWidth: Self.maximumWidth, alignment: .trailing)
        .fixedSize(horizontal: false, vertical: true)
        .disabled(!model.canChangePresets)
        .help("자리마다 보정해 둔 기준 자세를 골라 써요")
        .accessibilityLabel("프리셋")
        .accessibilityValue(presets.selected?.name ?? "")
        .alert("새 프리셋 만들기", isPresented: $isAdding) {
            TextField("이름", text: $name)
            Button("보정 시작") { model.addPreset(named: name) }.disabled(isNameEmpty)
            Button("취소", role: .cancel) {}
        } message: {
            Text("바르게 앉아 주세요. 5초 동안 재서 이 이름으로 저장해요.")
        }
        .alert("프리셋 이름 바꾸기", isPresented: $isRenaming) {
            TextField("이름", text: $name)
            Button("저장") { if let target { model.renamePreset(target.id, to: name) } }.disabled(isNameEmpty)
            Button("취소", role: .cancel) {}
        }
        .alert("'\(target?.name ?? "")' 프리셋을 삭제할까요?", isPresented: $isRemoving) {
            Button("삭제", role: .destructive) { if let target { model.removePreset(target.id) } }
            Button("취소", role: .cancel) {}
        } message: {
            Text("저장한 기준 자세가 지워져요. 되돌릴 수 없어요.")
        }
    }

    private var isNameEmpty: Bool { PosturePresets.cleanName(name) == nil }
}
