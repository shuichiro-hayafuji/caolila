import CoreGraphics

protocol PhotoComparing {
    var availabilityMessage: String? { get }
    func compare(_ a: CGImage, _ b: CGImage, _ intent: String) async throws -> ComparisonResult
    func critique(_ photo: CGImage, _ intent: String) async throws -> PhotoFeedback
}

enum ComparisonFailure: Error {
    case inputTooLarge, refused, rateLimited

    var message: String {
        switch self {
        case .inputTooLarge:
            return "入力がモデルの上限を超えました。撮影意図を短くして、もう一度お試しください。"
        case .refused:
            return "モデルがこの組み合わせに回答できませんでした。写真か撮影意図を変えてお試しください。"
        case .rateLimited:
            return "モデルの利用が一時的に制限されています。少し待ってからもう一度お試しください。"
        }
    }
}
