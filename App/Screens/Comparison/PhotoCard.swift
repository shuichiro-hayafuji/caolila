import PhotosUI
import SwiftUI

struct PhotoCard: View {
    let label: PhotoLabel?
    let slot: PhotoSlotState
    let selected: Bool
    let onSelect: (PhotosPickerItem) -> Void
    let onRetry: () -> Void

    var body: some View {
        let preview = slot.image
        let isLoading = slot.phase == .loading
        VStack(alignment: .leading, spacing: 8) {
            if let label {
                Text(label.title).font(.headline)
            }
            PhotosPicker(selection: Binding(get: { slot.item }, set: { item in
                if let item { onSelect(item) }
            }), matching: .images) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(uiColor: .secondarySystemBackground))
                    if let image = preview {
                        Image(decorative: image, scale: 1)
                            .resizable()
                            .scaledToFit()
                    } else if !isLoading {
                        Label("写真を選ぶ", systemImage: "photo.badge.plus")
                            .font(.subheadline)
                    }
                    if isLoading {
                        ProgressView().padding(8).background(.regularMaterial, in: Capsule())
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: label == nil ? 280 : 180)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("写真\(label?.title ?? "")を\(slot.image == nil ? "選ぶ" : "差し替える")")
            if selected, let label {
                Label("こちらを選びました", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.bold()).foregroundStyle(.tint)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("写真\(label.title)を選びました")
                    .accessibilityIdentifier("selected.\(label.title)")
            }
            if slot.phase == .failed {
                Text(preview == nil ? "写真を読み込めませんでした。" : "差し替えに失敗しました。前の写真を表示しています。")
                    .font(.footnote)
                Button("読み込みを再試行", action: onRetry).font(.footnote)
            }
        }
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
    }
}
