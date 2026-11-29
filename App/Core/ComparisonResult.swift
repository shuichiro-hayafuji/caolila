enum PhotoLabel: Hashable {
    case A
    case B

    var title: String { self == .A ? "A" : "B" }
}

struct ComparisonResult {
    let reason: String
    let selected: PhotoLabel
}
