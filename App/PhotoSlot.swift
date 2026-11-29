import ImageIO
import Observation
import PhotosUI
import SwiftUI

@MainActor
@Observable
final class PhotoSlot {
    private(set) var item: PhotosPickerItem?
    private(set) var image: CGImage?
    private(set) var isLoading = false
    private(set) var failed = false
    @ObservationIgnored private var loadTask: Task<Void, Never>?

    var ready: Bool { image != nil && !failed && !isLoading }

    func select(
        _ newItem: PhotosPickerItem,
        load: @escaping (PhotosPickerItem) async throws -> CGImage = PhotoSlot.decode
    ) {
        loadTask?.cancel()
        item = newItem
        failed = false
        isLoading = true
        loadTask = Task {
            // Keep the previous preview until its replacement has decoded successfully.
            do {
                let decoded = try await load(newItem)
                try Task.checkCancellation()
                image = decoded
            } catch {
                guard !Task.isCancelled else { return }
                failed = true
            }
            isLoading = false
        }
    }

    nonisolated private static func decode(_ item: PhotosPickerItem) async throws -> CGImage {
        guard let data = try await item.loadTransferable(type: Data.self),
              let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        try Task.checkCancellation()
        // Bake in EXIF orientation once and use the same uncropped pixels for UI and inference.
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: 2048
        ]
        let primaryIndex = CGImageSourceGetPrimaryImageIndex(source)
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, primaryIndex, options as CFDictionary) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return image
    }
}
