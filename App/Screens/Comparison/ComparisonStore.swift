import Observation
import PhotosUI
import SwiftUI

enum ComparisonIntent {
    case changeMode(ComparisonState.Mode)
    case selectPhoto(PhotoLabel, PhotosPickerItem)
    case selectRetake(PhotosPickerItem)
    case retryPhoto(PhotoLabel)
    case editShootingIntent(String)
    case swapPhotos
    case analyze
}

@MainActor
@Observable
final class ComparisonStore {
    private var current = ComparisonState()
    private let comparator: any PhotoComparing
    private let loadPhoto: (PhotosPickerItem) async throws -> CGImage
    @ObservationIgnored private var loads: [PhotoLabel: Task<Void, Never>] = [:]
    @ObservationIgnored private var autoCompareRetake = false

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
        guard !current.isAnalyzing else { return }
        switch intent {
        case let .changeMode(mode):
            guard mode != current.mode else { return }
            autoCompareRetake = false
            current.mode = mode
            current.phase = .idle
        case let .selectPhoto(label, item):
            autoCompareRetake = false
            select(item, for: label)
        case let .selectRetake(item):
            guard current.mode == .feedback, current.feedback != nil else { return }
            autoCompareRetake = true
            current.mode = .comparison
            current.photoB = PhotoSlotState()
            select(item, for: .B)
        case let .retryPhoto(label):
            guard current[label].phase == .failed, let item = current[label].item else { return }
            select(item, for: label)
        case let .editShootingIntent(text):
            guard text != current.shootingIntent else { return }
            autoCompareRetake = false
            current.shootingIntent = text
            current.phase = .idle
        case .swapPhotos:
            guard current.canSwap else { return }
            (current.photoA, current.photoB) = (current.photoB, current.photoA)
            current.phase = .idle
        case .analyze:
            startAnalysis()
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
            if label == .B, autoCompareRetake, current.photoB.phase == .ready {
                autoCompareRetake = false
                startAnalysis()
            }
        }
    }

    private func startAnalysis() {
        let input = state
        guard input.canAnalyze, let a = input.photoA.image else { return }
        let failureMessage = input.mode == .feedback
            ? "アドバイスを取得できませんでした。もう一度お試しください。"
            : "比較できませんでした。もう一度「比べる」を押してください。"
        current.phase = .analyzing
        Task {
            do {
                if input.mode == .feedback {
                    let feedback = try await comparator.critique(a, input.trimmedIntent)
                    let hasContent = [feedback.observation, feedback.suggestion].allSatisfy {
                        !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    }
                    current.phase = hasContent ? .feedback(feedback) : .failed(failureMessage)
                } else if let b = input.photoB.image {
                    let result = try await comparator.compare(a, b, input.trimmedIntent)
                    current.phase = result.reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? .failed(failureMessage) : .finished(result)
                } else {
                    current.phase = .failed(failureMessage)
                }
            } catch let failure as ComparisonFailure {
                current.phase = .failed(failure.message)
            } catch {
                current.phase = .failed(failureMessage)
            }
        }
    }
}
