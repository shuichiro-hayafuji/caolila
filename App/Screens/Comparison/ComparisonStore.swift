import Observation
import PhotosUI
import SwiftUI

enum ComparisonIntent {
    case selectPhoto(PhotoLabel, PhotosPickerItem)
    case retryPhoto(PhotoLabel)
    case editShootingIntent(String)
    case swapPhotos
    case compare
}

@MainActor
@Observable
final class ComparisonStore {
    private var current = ComparisonState()
    private let comparator: any PhotoComparing
    private let loadPhoto: (PhotosPickerItem) async throws -> CGImage
    @ObservationIgnored private var loads: [PhotoLabel: Task<Void, Never>] = [:]

    init(comparator: any PhotoComparing, loadPhoto: @escaping (PhotosPickerItem) async throws -> CGImage) {
        self.comparator = comparator
        self.loadPhoto = loadPhoto
    }

    var state: ComparisonState {
        // Read model availability during observation so readiness changes can update the view.
        var snapshot = current
        snapshot.unavailableMessage = comparator.availabilityMessage
        return snapshot
    }

    func send(_ intent: ComparisonIntent) {
        guard !current.isComparing else { return }
        switch intent {
        case let .selectPhoto(label, item):
            select(item, for: label)
        case let .retryPhoto(label):
            guard current[label].phase == .failed, let item = current[label].item else { return }
            select(item, for: label)
        case let .editShootingIntent(text):
            guard text != current.shootingIntent else { return }
            current.shootingIntent = text
            current.phase = .idle
        case .swapPhotos:
            guard current.canSwap else { return }
            (current.photoA, current.photoB) = (current.photoB, current.photoA)
            current.phase = .idle
        case .compare:
            startComparison()
        }
    }

    private func select(_ item: PhotosPickerItem, for label: PhotoLabel) {
        loads[label]?.cancel()
        current.phase = .idle
        current[label].item = item
        current[label].phase = .loading
        loads[label] = Task {
            do {
                let image = try await loadPhoto(item)
                try Task.checkCancellation()
                current[label].image = image
                current[label].phase = .ready
            } catch {
                guard !Task.isCancelled else { return }
                current[label].phase = .failed
            }
            loads[label] = nil
        }
    }

    private func startComparison() {
        let input = state
        guard input.canCompare, let a = input.photoA.image, let b = input.photoB.image else { return }
        current.phase = .comparing
        Task {
            do {
                let response = try await comparator.compare(a, b, input.trimmedIntent)
                if response.reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    current.phase = .failed("理由を取得できませんでした。もう一度「比べる」を押してください。")
                } else {
                    current.phase = .finished(response)
                }
            } catch let failure as ComparisonFailure {
                current.phase = .failed(failure.message)
            } catch {
                current.phase = .failed("比較できませんでした。もう一度「比べる」を押してください。")
            }
        }
    }
}
