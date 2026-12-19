import SwiftUI

struct StatsView: View {
    @Bindable var model: StatsViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: StatsLayout.sectionSpacing) {
            header
            if model.hasData {
                ScrollView {
                    StatsContentView(model: model)
                }
            } else {
                emptyState
            }
        }
        .padding(StatsLayout.windowPadding)
        .frame(minWidth: StatsLayout.minimumWidth, maxWidth: .infinity, minHeight: StatsLayout.minimumHeight, maxHeight: .infinity, alignment: .topLeading)
        .environment(\.locale, .korean)
        .onChange(of: model.range) { model.load() }
        .confirmationDialog("자세 기록을 모두 삭제할까요?", isPresented: $model.isConfirmingReset) {
            Button("기록 삭제", role: .destructive) { model.resetHistory() }
        } message: {
            Text("기록된 모든 데이터가 지워지며 되돌릴 수 없어요.")
        }
    }

    private var header: some View {
        HStack(spacing: StatsLayout.itemSpacing) {
            rangePicker
            Spacer()
            Button("통계 복사") { model.copyReport() }
                .disabled(!model.hasData)
                .help("이 기간의 Markdown 리포트를 복사해 AI 도우미에 붙여 넣을 수 있어요")
            Button("초기화…") { model.isConfirmingReset = true }
                .disabled(!model.hasData)
        }
    }

    private var rangePicker: some View {
        Picker("기간", selection: $model.range) {
            ForEach(StatsRange.allCases) { range in
                Text(range.title).tag(range)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    private var emptyState: some View {
        ContentUnavailableView(
            "아직 자세 데이터가 없어요",
            systemImage: "chart.bar",
            description: Text("몇 분간 측정하면 여기에 통계가 표시돼요.")
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
