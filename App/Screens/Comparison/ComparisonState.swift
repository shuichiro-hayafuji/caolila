import PhotosUI
import SwiftUI

struct PhotoSlotState {
    enum Phase { case empty, loading, ready, failed }

    var item: PhotosPickerItem?
    var image: CGImage?
    var phase = Phase.empty
}

struct ComparisonState {
    enum Phase {
        case idle, comparing
        case finished(ComparisonResult)
        case failed(String)
    }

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

    var message: String? {
        if let unavailableMessage { return unavailableMessage }
        if case .failed(let message) = phase { return message }
        return nil
    }

    var isComparing: Bool {
        if case .comparing = phase { return true }
        return false
    }

    var trimmedIntent: String { shootingIntent.trimmingCharacters(in: .whitespacesAndNewlines) }
    var canSwap: Bool { photoA.phase == .ready && photoB.phase == .ready && !isComparing }
    var canCompare: Bool { canSwap && !trimmedIntent.isEmpty && unavailableMessage == nil }
}
