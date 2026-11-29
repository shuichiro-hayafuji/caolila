import CoreGraphics
import FoundationModels

struct OnDevicePhotoComparator: PhotoComparing {
    var availabilityMessage: String? {
        switch SystemLanguageModel.default.availability {
        case .available:
            return nil
        case .unavailable(.deviceNotEligible):
            return "このiPhoneはApple Intelligenceに対応していません。"
        case .unavailable(.appleIntelligenceNotEnabled):
            return "「設定」でApple Intelligenceをオンにすると比較できます。"
        case .unavailable(.modelNotReady):
            return "端末内モデルを準備中です。準備が完了すると比較できます。"
        default:
            return "現在、このiPhoneで端末内モデルを利用できません。"
        }
    }

    func compare(_ a: CGImage, _ b: CGImage, _ intent: String) async throws -> ComparisonResult {
        let session = LanguageModelSession(model: SystemLanguageModel.default, instructions: """
            撮影者の意図を基準に写真を1枚選ぶ。ラベルや提示順は判断基準にしない。
            違いが見える場合は少なくとも一つ挙げ、それが意図にどう結びつくかを説明する。
            差が小さければそう明記する。違いを見分けられない場合はその旨を理由とし、差を作り上げない。
            場所・時刻・撮影設定を推測で断定しない。理由は日本語の短い1〜2文にする。
            """)
        do {
            let response = try await session.respond(
                generating: GeneratedComparison.self,
                options: GenerationOptions(samplingMode: .greedy)
            ) {
                "撮影者の意図：\(intent)"
                "写真A"
                Attachment(a).label("A")
                "写真B"
                Attachment(b).label("B")
            }
            return ComparisonResult(reason: response.content.reason, selected: response.content.selected == .A ? .A : .B)
        } catch LanguageModelError.contextSizeExceeded(_) {
            throw ComparisonFailure.inputTooLarge
        } catch LanguageModelError.refusal(_), LanguageModelError.guardrailViolation(_) {
            throw ComparisonFailure.refused
        } catch LanguageModelError.rateLimited(_) {
            throw ComparisonFailure.rateLimited
        }
    }
}

@Generable
private enum GeneratedLabel {
    case A
    case B
}

@Generable
private struct GeneratedComparison {
    @Guide(description: "見える違いと撮影意図の関係を日本語で1〜2文。見分けられないときはその旨を書く。")
    var reason: String

    @Guide(description: "この理由に基づいて選んだ写真のラベル")
    var selected: GeneratedLabel
}
