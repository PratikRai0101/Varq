import Foundation

enum HighlightColorTag: String, CaseIterable, Codable, Sendable {
    case saffron
    case terracotta
    case maroon
    case highlightGreen
    case highlightYellow
    case highlightRed
    case highlightPink

    /// The colours offered for new highlights. The others stay for books highlighted before.
    static let offered: [HighlightColorTag] = [.highlightYellow, .saffron, .highlightGreen, .highlightPink]

    var displayName: String {
        switch self {
        case .saffron: "Saffron"
        case .terracotta: "Terracotta"
        case .maroon: "Maroon"
        case .highlightGreen: "Green"
        case .highlightYellow: "Yellow"
        case .highlightRed: "Red"
        case .highlightPink: "Pink"
        }
    }
}
