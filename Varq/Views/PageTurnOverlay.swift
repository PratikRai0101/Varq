import SwiftUI

/// The page being turned, over everything the page takes up.
struct PageTurnOverlay<Face: View>: View {
    let turner: PageTurner
    /// Where the book's own view is.
    let canvas: CGRect
    let paper: Color
    let shadow: Color
    @ViewBuilder let face: (PageFace) -> Face

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack(alignment: .topLeading) {
                if let cover = turner.cover {
                    face(cover).frame(width: size.width, height: size.height).opacity(turner.coverOpacity)
                }
                if let sheet = turner.sheet {
                    // The shader reads both sides of the paper from one picture, the back below the front.
                    VStack(spacing: 0) {
                        face(sheet.front).frame(width: size.width, height: size.height)
                        if let back = sheet.back { face(back).frame(width: size.width, height: size.height) }
                    }
                    .modifier(PageCurl(
                        progress: turner.progress, lean: sheet.lean, sheet: PageSheetFrame(sheet, size: size, canvas: canvas).rect, height: size.height,
                        isMirrored: sheet.isBoundRight, hasPrintedBack: sheet.back != nil, paper: paper, shadow: shadow
                    ))
                    .frame(width: size.width, height: size.height, alignment: .top)
                }
            }
            .clipped()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Bends the page with `PageCurl.metal`.
private struct PageCurl: ViewModifier, Animatable {
    var progress: CGFloat
    let lean: CGFloat
    let sheet: CGRect
    let height: CGFloat
    let isMirrored: Bool
    let hasPrintedBack: Bool
    let paper: Color
    let shadow: Color

    nonisolated var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        // Without this the text, the picture and the ground would each be bent and shaded on their own.
        content.compositingGroup().layerEffect(
            ShaderLibrary.pageCurl(
                .float(height),
                .float4(sheet.minX, sheet.minY, sheet.width, sheet.height),
                .float(isMirrored ? 1 : 0),
                .float(hasPrintedBack ? 1 : 0),
                .float(min(max(progress, 0), 1)),
                .float(lean),
                .float(max(min(sheet.width, sheet.height) * VarqLayout.pageTurnRoll, 1)),
                .color(paper),
                .color(shadow)
            ),
            // The far corner of the sheet can end up anywhere on it, and its back is one page further down.
            maxSampleOffset: CGSize(width: sheet.width * 2, height: height * 2)
        )
    }
}

/// Which part of the screen is the paper that turns.
struct PageSheetFrame: Equatable {
    let rect: CGRect

    init(_ sheet: PageTurner.Sheet, size: CGSize, canvas: CGRect) {
        self.init(paper: sheet.front.paper, isTurningHalf: sheet.back != nil, isBoundRight: sheet.isBoundRight, size: size, canvas: canvas)
    }

    init(paper: [CGRect], isTurningHalf: Bool, isBoundRight: Bool, size: CGSize, canvas: CGRect) {
        let pages = paper.map { $0.offsetBy(dx: canvas.minX, dy: canvas.minY).intersection(canvas) }.filter { !$0.isNull }
        let whole = pages.first.map { pages.dropFirst().reduce($0) { $0.union($1) } } ?? CGRect(origin: .zero, size: size)
        guard isTurningHalf else {
            rect = whole
            return
        }
        // Two pages are bound together in the middle, and only the one that is read last turns over.
        let columns = pages.sorted { $0.minX < $1.minX }
        let spine = columns.count == 2 ? (columns[0].maxX + columns[1].minX) / 2 : whole.midX
        rect = isBoundRight
            ? CGRect(x: whole.minX, y: whole.minY, width: spine - whole.minX, height: whole.height)
            : CGRect(x: spine, y: whole.minY, width: whole.maxX - spine, height: whole.height)
    }
}
