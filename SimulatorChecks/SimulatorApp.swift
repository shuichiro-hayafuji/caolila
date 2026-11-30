import SwiftUI

// This entry point belongs only to the simulator verification target.
@main
struct SimulatorApp: App {
    @State private var store = ComparisonStore(comparator: SampleComparator(), loadPhoto: PhotoLoader.load)

    var body: some Scene {
        WindowGroup {
            ComparisonView(store: store, comparisonNote: "操作確認用 • テストサービスの結果")
        }
    }
}

private struct SampleComparator: PhotoComparing {
    var availabilityMessage: String? { nil }

    func critique(_ photo: CGImage, _ intent: String) async throws -> PhotoFeedback {
        try await Task.sleep(for: .milliseconds(700))
        return .init(
            observation: "「\(intent)」に対して、主役の周りに余白があると視線が落ち着きます。",
            suggestion: "試しに一歩引いて、主役の周りを少し広く写してみてください。"
        )
    }

    func compare(_ a: CGImage, _ b: CGImage, _ intent: String) async throws -> ComparisonResult {
        try await Task.sleep(for: .milliseconds(700))
        let first = try brightness(a)
        let second = try brightness(b)
        return .init(
            reason: first == second ? "テスト画像の平均の明るさは同じです。" : "画面全体の平均の明るさが高い写真を選びました。",
            selected: first >= second ? .A : .B
        )
    }

    private func brightness(_ image: CGImage) throws -> UInt8 {
        var gray: UInt8 = 0
        try withUnsafeMutableBytes(of: &gray) { buffer in
            guard let context = CGContext(data: buffer.baseAddress, width: 1, height: 1,
                                          bitsPerComponent: 8, bytesPerRow: 1,
                                          space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0) else {
                throw CocoaError(.coderInvalidValue)
            }
            context.interpolationQuality = .high
            context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        return gray
    }
}
