import CoreGraphics

/// What is printed on a note page.
enum NotePaper: String, CaseIterable {
    case plain, lined, dotted, grid

    /// Every note page has this size, so writing fits on every iPad.
    static let pageSize = CGSize(width: 768, height: 1024)

    var displayName: String {
        switch self {
        case .plain: "Plain"
        case .lined: "Lined"
        case .dotted: "Dotted"
        case .grid: "Grid"
        }
    }

    /// The lines or dots on a page drawn at `scale`, set in from the edges by at least one space.
    func pattern(spacing: CGFloat, mark: CGFloat, scale: CGFloat) -> CGPath {
        let path = CGMutablePath()
        let size = CGSize(width: Self.pageSize.width * scale, height: Self.pageSize.height * scale)
        let step = spacing * scale
        guard step > 0 else { return path }
        let thickness = mark * scale
        let columns = Array(stride(from: step, to: size.width - thickness, by: step))
        let rows = Array(stride(from: step, to: size.height - thickness, by: step))
        switch self {
        case .plain: break
        case .lined, .grid:
            for y in rows { path.addRect(CGRect(x: 0, y: y, width: size.width, height: thickness)) }
            guard self == .grid else { break }
            for x in columns { path.addRect(CGRect(x: x, y: 0, width: thickness, height: size.height)) }
        case .dotted:
            let dot = thickness * 2
            for y in rows { for x in columns { path.addEllipse(in: CGRect(x: x - dot / 2, y: y - dot / 2, width: dot, height: dot)) } }
        }
        return path
    }
}
