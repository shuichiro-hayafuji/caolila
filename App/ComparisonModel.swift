import Observation
import PhotosUI
import SwiftUI

@MainActor
@Observable
final class ComparisonModel {
    private(set) var photoA = PhotoSlot()
    private(set) var photoB = PhotoSlot()
    private var enteredIntent = ""
    var intent: String {
        get { enteredIntent }
        set {
            guard !isComparing, enteredIntent != newValue else { return }
            enteredIntent = newValue
            phase = .idle
        }
    }

    private enum Phase {
        case idle, comparing
        case finished(ComparisonResult)
        case failed(String)
    }

    private var phase = Phase.idle
    private let comparator: any PhotoComparing

    init(comparator: any PhotoComparing) {
        self.comparator = comparator
    }

    var result: ComparisonResult? {
        if case .finished(let result) = phase { return result }
        return nil
    }

    var message: String? {
        if let unavailable = comparator.availabilityMessage { return unavailable }
        if case .failed(let message) = phase { return message }
        return nil
    }

    var isComparing: Bool {
        if case .comparing = phase { return true }
        return false
    }

    private var trimmedIntent: String {
        intent.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSwap: Bool { photoA.ready && photoB.ready && !isComparing }

    var canCompare: Bool {
        canSwap && !trimmedIntent.isEmpty && comparator.availabilityMessage == nil
    }

    func select(_ item: PhotosPickerItem, for label: PhotoLabel) {
        guard !isComparing else { return }
        phase = .idle
        let slot = label == .A ? photoA : photoB
        slot.select(item)
    }

    func swapPhotos() {
        guard canSwap else { return }
        (photoA, photoB) = (photoB, photoA)
        phase = .idle
    }

    func startComparison() {
        guard canCompare, let a = photoA.image, let b = photoB.image else { return }
        let criterion = trimmedIntent
        phase = .comparing
        Task {
            do {
                let response = try await comparator.compare(a, b, criterion)
                if response.reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    phase = .failed("理由を取得できませんでした。もう一度「比べる」を押してください。")
                } else {
                    phase = .finished(response)
                }
            } catch let failure as ComparisonFailure {
                phase = .failed(failure.message)
            } catch {
                phase = .failed("比較できませんでした。もう一度「比べる」を押してください。")
            }
        }
    }
}
