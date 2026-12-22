import SwiftUI

enum PageTurnDirection {
    case forward
    case backward
}

/// The page being left, wiped away over the next one with a narrow warm shadow on the turning edge.
struct PageTurnOverlay: View {
    let direction: PageTurnDirection
    let outgoingPage: PlatformImage
    let progress: CGFloat

    var body: some View {
        GeometryReader { proxy in
            let edge = PageTurnGeometry(direction: direction, width: proxy.size.width, progress: progress)
            ZStack(alignment: .topLeading) {
                Image(platformImage: outgoingPage)
                    .resizable()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .mask(alignment: .topLeading) {
                        Rectangle()
                            .frame(width: edge.outgoingWidth)
                            .offset(x: edge.outgoingOrigin)
                    }
                LinearGradient(
                    stops: [
                        .init(color: .varqTurnShadowDeep, location: 0),
                        .init(color: .varqTurnShadowSoft, location: 0.4),
                        .init(color: .clear, location: 1),
                    ],
                    startPoint: direction == .forward ? .leading : .trailing,
                    endPoint: direction == .forward ? .trailing : .leading
                )
                .frame(width: VarqLayout.pageTurnEdgeWidth)
                .offset(x: edge.shadowOrigin)
            }
        }
        // The shadow belongs to the page and must never fall on the sidebar or toolbar.
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct PageTurnGeometry: Equatable {
    let outgoingOrigin: CGFloat
    let outgoingWidth: CGFloat
    let shadowOrigin: CGFloat

    init(direction: PageTurnDirection, width: CGFloat, progress: CGFloat, shadowWidth: CGFloat = VarqLayout.pageTurnEdgeWidth) {
        let clamped = min(max(progress, 0), 1)
        outgoingWidth = width * (1 - clamped)
        switch direction {
        case .forward:
            outgoingOrigin = 0
            shadowOrigin = outgoingWidth
        case .backward:
            outgoingOrigin = width * clamped
            shadowOrigin = outgoingOrigin - shadowWidth
        }
    }
}
