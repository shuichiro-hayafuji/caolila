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
            return "「設定」でApple Intelligenceをオンにすると写真を分析できます。"
        case .unavailable(.modelNotReady):
            return "端末内モデルを準備中です。準備が完了すると写真を分析できます。"
        default:
            return "現在、このiPhoneで端末内モデルを利用できません。"
        }
    }

    func critique(_ photo: CGImage, _ intent: String) async throws -> PhotoFeedback {
        let session = LanguageModelSession(model: SystemLanguageModel.default, instructions: """
            あなたは撮影者の意図に沿って写真を講評する。回答は自然で簡潔な日本語にする。
            まず画像で実際に見える特徴を一つ挙げ、その特徴が意図した印象にどう働いているかを説明する。
            次に、意図を強めるために次の一枚で試せる具体的な操作を一つ提案し、どう印象が変わるかを説明する。
            構図、立ち位置、カメラの高さ、光の向きなどから、画像に根拠のある操作を選ぶ。
            すでに意図が伝わる場合は、強みを認めたうえで試せる小さな変化を提案する。
            画像で確認できない場所、時刻、撮影設定、画面外の状況を断定しない。点数はつけない。
            """)
        do {
            let response = try await session.respond(
                generating: GeneratedFeedback.self,
                options: GenerationOptions(samplingMode: .greedy)
            ) {
                "撮影者の意図：\(intent)"
                Attachment(photo).label("講評する写真")
            }
            return PhotoFeedback(observation: response.content.observation, suggestion: response.content.suggestion)
        } catch LanguageModelError.contextSizeExceeded(_) {
            throw ComparisonFailure.inputTooLarge
        } catch LanguageModelError.refusal(_), LanguageModelError.guardrailViolation(_) {
            throw ComparisonFailure.refused
        } catch LanguageModelError.rateLimited(_) {
            throw ComparisonFailure.rateLimited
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

@Generable
private struct GeneratedFeedback {
    @Guide(description: "写真に実際に見える特徴を一つ示し、それが撮影意図にどう働くかを日本語の短い1〜2文で説明する。")
    var observation: String

    @Guide(description: "観察した特徴を踏まえ、次に試せる撮影時の具体的な操作を一つと、その効果を日本語の短い1〜2文で示す。")
    var suggestion: String
}
