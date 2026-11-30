import PhotosUI
import SwiftUI

struct PhotoSlotState {
    enum Phase { case empty, loading, ready, failed }

    var item: PhotosPickerItem?
    var image: CGImage?
    var phase = Phase.empty
}

struct ComparisonState {
    enum Mode: String, CaseIterable {
        case feedback = "1枚にアドバイス"
        case comparison = "2枚を比べる"
    }

    enum Phase {
        case idle, analyzing
        case finished(ComparisonResult)
        case feedback(PhotoFeedback)
        case failed(String)
    }

    var mode = Mode.feedback
    var photoA = PhotoSlotState()
    var photoB = PhotoSlotState()
    var shootingIntent = ""
    var phase = Phase.idle
    var unavailableMessage: String?

    subscript(_ label: PhotoLabel) -> PhotoSlotState {
        get { label == .A ? photoA : photoB }
        set {
            switch label {
            case .A: photoA = newValue
            case .B: photoB = newValue
            }
        }
    }

    var result: ComparisonResult? {
        if case .finished(let result) = phase { return result }
        return nil
    }

    var feedback: PhotoFeedback? {
        if case .feedback(let feedback) = phase { return feedback }
        return nil
    }

    var message: String? {
        if let unavailableMessage { return unavailableMessage }
        if case .failed(let message) = phase { return message }
        return nil
    }

    var isAnalyzing: Bool {
        if case .analyzing = phase { return true }
        return false
    }

    var trimmedIntent: String { shootingIntent.trimmingCharacters(in: .whitespacesAndNewlines) }
    var canSwap: Bool {
        mode == .comparison && photoA.phase == .ready && photoB.phase == .ready && !isAnalyzing
    }

    var canAnalyze: Bool {
        guard !trimmedIntent.isEmpty, unavailableMessage == nil, !isAnalyzing else { return false }
        return mode == .feedback ? photoA.phase == .ready : canSwap
    }
}
