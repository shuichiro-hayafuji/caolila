import PhotosUI
import SwiftUI
import WebKit

struct ComparisonView: View {
    let store: ComparisonStore
    private var state: ComparisonState { store.state }
    var comparisonNote: String? = nil
    @FocusState private var editingIntent: Bool
    @State private var showingPrivacyPolicy = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            modePicker
                            Text(modeDescription)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .id("comparisonInputs")
                        HStack(alignment: .top, spacing: 12) {
                            card(.A)
                            if state.mode == .comparison { card(.B) }
                        }
                        .disabled(state.isAnalyzing)

                        if let result = state.result {
                            Text(result.reason)
                                .accessibilityLabel("写真\(result.selected.title)を選んだ理由。\(result.reason)")
                        }

                        if state.mode == .comparison, state.photoA.image != nil, state.photoB.image != nil {
                            Button("AとBを入れ替える", systemImage: "arrow.left.arrow.right") { store.send(.swapPhotos) }
                                .disabled(!state.canSwap)
                        }

                        intentField

                        if let feedback = state.feedback {
                            VStack(alignment: .leading, spacing: 16) {
                                feedbackSection("写真から伝わること", feedback.observation)
                                feedbackSection("次の一枚で試すこと", feedback.suggestion)
                                retakePicker
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                            .id("photoFeedback")
                        }

                        if state.unavailableMessage == nil, let message = state.message {
                            Text(message).foregroundStyle(.secondary)
                        }
                    }
                    .padding()
                }
                .onChange(of: state.feedback != nil) { _, hasFeedback in
                    if hasFeedback {
                        withAnimation { scroll.scrollTo("photoFeedback", anchor: .top) }
                    }
                }
                .onChange(of: state.mode) {
                    scroll.scrollTo("comparisonInputs", anchor: .top)
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                actionBar
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("写真散歩")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("プライバシー") {
                        editingIntent = false
                        showingPrivacyPolicy = true
                    }
                    .accessibilityLabel("プライバシーポリシー")
                }
            }
        }
        .sheet(isPresented: $showingPrivacyPolicy) {
            NavigationStack {
                Group {
                    if let policyURL = Bundle.main.url(forResource: "privacy", withExtension: "html") {
                        PrivacyPolicyPage(url: policyURL)
                    } else {
                        ContentUnavailableView("プライバシーポリシーを表示できません", systemImage: "doc")
                    }
                }
                .navigationTitle("プライバシーポリシー")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("閉じる") { showingPrivacyPolicy = false }
                    }
                }
            }
        }
    }

    private var modePicker: some View {
        Picker("写真の見方", selection: Binding(
            get: { state.mode },
            set: { store.send(.changeMode($0)) }
        )) {
            ForEach(ComparisonState.Mode.allCases, id: \.self) { mode in
                Text(mode.rawValue).tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .disabled(state.isAnalyzing)
    }

    private var modeDescription: LocalizedStringKey {
        switch state.mode {
        case .feedback:
            "写真を1枚選び、どんな印象にしたかったかを書くと、次の一枚で試せる撮り方が分かります。"
        case .comparison:
            "写真を2枚選び、どんな印象にしたかったかを書くと、その意図に合う一枚と理由が分かります。"
        }
    }

    private func feedbackSection(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            Text(body)
        }
    }

    private var retakePicker: some View {
        PhotosPicker(selection: Binding<PhotosPickerItem?>(
            get: { nil },
            set: { item in
                if let item { store.send(.selectRetake(item)) }
            }
        ), matching: .images) {
            Label("撮り直した写真と比べる", systemImage: "photo.on.rectangle")
        }
        .buttonStyle(.bordered)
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
                .disabled(state.isAnalyzing)
        }
    }

    private var actionTitle: String {
        if state.mode == .feedback {
            return state.isAnalyzing ? "アドバイスを作成中…" : "アドバイスを見る"
        }
        return state.isAnalyzing ? "比較中…" : "比べる"
    }

    private var actionBar: some View {
        VStack(spacing: 5) {
            Button {
                editingIntent = false
                store.send(.analyze)
            } label: {
                HStack {
                    if state.isAnalyzing { ProgressView().tint(.white) }
                    Text(actionTitle)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!state.canAnalyze)

            if let unavailableMessage = state.unavailableMessage {
                Text(unavailableMessage).font(.footnote).foregroundStyle(.secondary)
            }

            if let comparisonNote {
                Text(comparisonNote).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private func card(_ label: PhotoLabel) -> some View {
        PhotoCard(label: state.mode == .comparison ? label : nil, slot: state[label], selected: state.result?.selected == label,
                  onSelect: { store.send(.selectPhoto(label, $0)) },
                  onRetry: { store.send(.retryPhoto(label)) })
    }
}

private struct PrivacyPolicyPage: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.loadFileURL(url, allowingReadAccessTo: url)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}
}
