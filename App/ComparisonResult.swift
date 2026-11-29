import FoundationModels

@Generable
enum PhotoLabel: Equatable {
    case A
    case B

    var title: String {
        self == .A ? "A" : "B"
    }
}

@Generable
struct ComparisonResult {
    @Guide(description: "見える違いと撮影意図の関係を日本語で1〜2文。見分けられないときはその旨を書く。")
    var reason: String

    @Guide(description: "この理由に基づいて選んだ写真のラベル")
    var selected: PhotoLabel
}
