import SwiftUI

struct ComparisonView: View {
    @Bindable var model: ComparisonModel
    var comparisonNote: String? = nil
    @FocusState private var editingIntent: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .top, spacing: 12) {
                        card(.A, slot: model.photoA)
                        card(.B, slot: model.photoB)
                    }
                    .disabled(model.isComparing)

                    if let result = model.result {
                        Text(result.reason)
                            .accessibilityLabel("写真\(result.selected.title)を選んだ理由。\(result.reason)")
                    }

                    if model.photoA.image != nil && model.photoB.image != nil {
                        Button("AとBを入れ替える", systemImage: "arrow.left.arrow.right", action: model.swapPhotos)
                            .disabled(!model.canSwap)
                    }

                    intentField

                    if let message = model.message {
                        Text(message).foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                compareBar
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("写真散歩の二択")
        }
    }

    private var intentField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("撮影意図").font(.headline)
            TextField("例：夕方の静けさを出したい", text: $model.intent)
                .accessibilityIdentifier("shootingIntent")
                .textFieldStyle(.plain)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(minHeight: 48, alignment: .leading)
                .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
                .onTapGesture { editingIntent = true }
                .submitLabel(.done)
                .onSubmit { editingIntent = false }
                .focused($editingIntent)
                .disabled(model.isComparing)
        }
    }

    private var compareBar: some View {
        VStack(spacing: 5) {
            Button {
                editingIntent = false
                model.startComparison()
            } label: {
                HStack {
                    if model.isComparing { ProgressView().tint(.white) }
                    Text(model.isComparing ? "比較中…" : "比べる")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!model.canCompare)

            if let comparisonNote {
                Text(comparisonNote).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private func card(_ label: PhotoLabel, slot: PhotoSlot) -> some View {
        PhotoCard(label: label, slot: slot, selected: model.result?.selected == label) { item in
            model.select(item, for: label)
        }
    }
}
