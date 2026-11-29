import PhotosUI
import SwiftUI
import Testing
@testable import PhotoWalkChoice

@MainActor
struct ComparisonTests {
    // Different sizes let the test identify the same photo independently of its slot.
    private struct WidthComparator: PhotoComparing {
        let availabilityMessage: String? = nil

        func compare(_ a: CGImage, _ b: CGImage, _ intent: String) async throws -> PhotoWalkChoice.ComparisonResult {
            .init(reason: "横幅の広い写真を選びました。", selected: a.width > b.width ? .A : .B)
        }
    }

    private func image(width: Int) throws -> CGImage {
        let context = CGContext(data: nil, width: width, height: 2, bitsPerComponent: 8,
                                bytesPerRow: 0, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)
        return try #require(context?.makeImage())
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(3)
        while !condition() && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        try #require(condition())
    }

    @Test func swappingKeepsThePhotosAndIntentButClearsTheVerdict() async throws {
        let model = ComparisonModel(comparator: WidthComparator())
        let wide = try image(width: 4)
        let narrow = try image(width: 2)
        model.photoA.select(PhotosPickerItem(itemIdentifier: "wide")) { _ in wide }
        model.photoB.select(PhotosPickerItem(itemIdentifier: "narrow")) { _ in narrow }
        try await waitUntil { model.canSwap }
        #expect(!model.canCompare)
        model.intent = "横の広がり"
        model.startComparison()
        #expect(!model.canCompare)
        model.swapPhotos()
        #expect(model.photoA.image === wide)
        try await waitUntil { model.result != nil }
        #expect(model.result?.selected == .A)

        model.swapPhotos()
        #expect(model.result == nil)
        #expect(model.intent == "横の広がり")
        #expect(model.photoA.image === narrow && model.photoB.image === wide)
        model.startComparison()
        try await waitUntil { model.result != nil }
        #expect(model.result?.selected == .B)
    }

    @Test func failedReplacementKeepsPreviewAndCanRetry() async throws {
        let slot = PhotoSlot()
        let first = try image(width: 2)
        let next = try image(width: 4)
        let replacement = PhotosPickerItem(itemIdentifier: "replacement")
        slot.select(PhotosPickerItem(itemIdentifier: "first")) { _ in first }
        try await waitUntil { slot.ready }
        slot.select(replacement) { _ in throw CocoaError(.fileReadCorruptFile) }
        try await waitUntil { slot.failed }
        #expect(!slot.ready)
        #expect(slot.image === first)
        let item = try #require(slot.item)
        #expect(item == replacement)
        slot.select(item) { _ in next }
        try await waitUntil { slot.ready }
        #expect(slot.image === next)
        #expect(!slot.failed)
    }
}
