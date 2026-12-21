import Foundation

/// The shelf as rows of books, for moving around it with the arrow keys.
nonisolated struct ShelfGrid: Equatable {
    enum Move {
        case left, right, up, down
    }

    private let rows: [[UUID]]

    /// Each group starts on a new row, the way lettered sections do.
    init(groups: [[UUID]], columns: Int) {
        let columns = max(columns, 1)
        rows = groups.flatMap { group in
            stride(from: 0, to: group.count, by: columns).map { Array(group[$0..<min($0 + columns, group.count)]) }
        }
    }

    func book(_ move: Move, from id: UUID?) -> UUID? {
        guard let id, let row = rows.firstIndex(where: { $0.contains(id) }),
              let column = rows[row].firstIndex(of: id) else { return rows.first?.first }
        switch move {
        case .left:
            return column > 0 ? rows[row][column - 1] : row > 0 ? rows[row - 1].last : id
        case .right:
            return column + 1 < rows[row].count ? rows[row][column + 1] : row + 1 < rows.count ? rows[row + 1].first : id
        case .up:
            return row > 0 ? rows[row - 1][min(column, rows[row - 1].count - 1)] : id
        case .down:
            return row + 1 < rows.count ? rows[row + 1][min(column, rows[row + 1].count - 1)] : id
        }
    }
}
