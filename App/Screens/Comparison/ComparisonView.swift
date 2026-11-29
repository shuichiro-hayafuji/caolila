import SwiftUI

struct ComparisonView: View {
    let store: ComparisonStore
    private var state: ComparisonState { store.state }
    var comparisonNote: String? = nil
    @FocusState private var editingIntent: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .top, spacing: 12) {
                        card(.A, slot: state.photoA)
                        card(.B, slot: state.photoB)
                    }
                    .disabled(state.isComparing)

                    if let result = state.result {
                        Text(result.reason)
                            .accessibilityLabel("写真\(result.selected.title)を選んだ理由。\(result.reason)")
                    }

                    if state.photoA.image != nil && state.photoB.image != nil {
                        Button("AとBを入れ替える", systemImage: "arrow.left.arrow.right") { store.send(.swapPhotos) }
                            .disabled(!state.canSwap)
                    }

                    intentField

                    if let message = state.message {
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
            TextField("例：夕方の静けさを出したい", text: Binding(
                get: { state.shootingIntent },
                set: { store.send(.editShootingIntent($0)) }
            ))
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
                .disabled(state.isComparing)
        }
    }

    private var compareBar: some View {
        VStack(spacing: 5) {
            Button {
                editingIntent = false
                store.send(.compare)
            } label: {
                HStack {
                    if state.isComparing { ProgressView().tint(.white) }
                    Text(state.isComparing ? "比較中…" : "比べる")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!state.canCompare)

            if let comparisonNote {
                Text(comparisonNote).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private func card(_ label: PhotoLabel, slot: PhotoSlotState) -> some View {
        PhotoCard(label: label, slot: slot, selected: state.result?.selected == label,
                  onSelect: { store.send(.selectPhoto(label, $0)) },
                  onRetry: { store.send(.retryPhoto(label)) })
    }
}
