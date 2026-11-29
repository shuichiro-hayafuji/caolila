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
        let wide = try image(width: 4)
        let narrow = try image(width: 2)
        let wideItem = PhotosPickerItem(itemIdentifier: "wide")
        let store = ComparisonStore(comparator: WidthComparator()) { item in
            item == wideItem ? wide : narrow
        }
        store.send(.selectPhoto(.A, wideItem))
        store.send(.selectPhoto(.B, PhotosPickerItem(itemIdentifier: "narrow")))
        try await waitUntil { store.state.canSwap }
        #expect(!store.state.canCompare)
        store.send(.editShootingIntent("横の広がり"))
        store.send(.compare)
        #expect(store.state.isComparing)
        store.send(.swapPhotos)
        store.send(.editShootingIntent("変更"))
        #expect(store.state.photoA.image === wide)
        try await waitUntil { store.state.result != nil }
        #expect(store.state.result?.selected == .A)

        store.send(.swapPhotos)
        #expect(store.state.result == nil)
        #expect(store.state.shootingIntent == "横の広がり")
        #expect(store.state.photoA.image === narrow && store.state.photoB.image === wide)
        store.send(.compare)
        try await waitUntil { store.state.result != nil }
        #expect(store.state.result?.selected == .B)
        store.send(.editShootingIntent("  "))
        #expect(store.state.result == nil)
        #expect(!store.state.canCompare)
    }

    private actor FailOnce {
        private var hasFailed = false

        func check() throws {
            if !hasFailed {
                hasFailed = true
                throw CocoaError(.fileReadCorruptFile)
            }
        }
    }

    @Test func failedReplacementKeepsPreviewAndRetriesTheRequestedItem() async throws {
        let first = try image(width: 2)
        let next = try image(width: 4)
        let replacement = PhotosPickerItem(itemIdentifier: "replacement")
        let failOnce = FailOnce()
        let store = ComparisonStore(comparator: WidthComparator()) { item in
            guard item == replacement else { return first }
            try await failOnce.check()
            return next
        }
        store.send(.selectPhoto(.A, PhotosPickerItem(itemIdentifier: "first")))
        try await waitUntil { store.state.photoA.phase == .ready }
        store.send(.selectPhoto(.A, replacement))
        try await waitUntil { store.state.photoA.phase == .failed }
        #expect(store.state.photoA.image === first)
        #expect(store.state.photoA.item == replacement)
        store.send(.retryPhoto(.A))
        try await waitUntil { store.state.photoA.phase == .ready }
        #expect(store.state.photoA.image === next)
    }

    private actor RetryComparator: PhotoComparing {
        nonisolated let availabilityMessage: String? = nil
        private(set) var calls = 0

        func compare(_ a: CGImage, _ b: CGImage, _ intent: String) async throws -> PhotoWalkChoice.ComparisonResult {
            calls += 1
            if calls == 1 { throw ComparisonFailure.rateLimited }
            return .init(reason: intent, selected: .B)
        }
    }

    @Test func failedComparisonKeepsInputsAndCanBeRetried() async throws {
        let image = try image(width: 2)
        let comparator = RetryComparator()
        let store = ComparisonStore(comparator: comparator) { _ in image }
        store.send(.selectPhoto(.A, PhotosPickerItem(itemIdentifier: "a")))
        store.send(.selectPhoto(.B, PhotosPickerItem(itemIdentifier: "b")))
        store.send(.editShootingIntent("  静けさ  "))
        try await waitUntil { store.state.canCompare }
        store.send(.compare)
        store.send(.compare)
        try await waitUntil { store.state.message != nil }
        #expect(await comparator.calls == 1)
        #expect(store.state.message == ComparisonFailure.rateLimited.message)
        #expect(store.state.shootingIntent == "  静けさ  ")
        #expect(store.state.canCompare)
        store.send(.compare)
        try await waitUntil { store.state.result != nil }
        #expect(store.state.result?.reason == "静けさ")
        #expect(store.state.message == nil)
    }
}
