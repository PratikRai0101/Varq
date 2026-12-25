import SwiftUI

enum PageTurnDirection {
    case forward
    case backward
}

/// The page being left, over the next one, with a narrow warm shadow on the turning edge.
/// It's wiped away where it lies, or slides along with a finger.
struct PageTurnOverlay: View {
    let direction: PageTurnDirection
    let outgoingPage: PlatformImage
    let progress: CGFloat
    var isSliding = false

    var body: some View {
        GeometryReader { proxy in
            let edge = PageTurnGeometry(direction: direction, width: proxy.size.width, progress: progress)
            ZStack(alignment: .topLeading) {
                Image(platformImage: outgoingPage)
                    .resizable()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .mask(alignment: .topLeading) {
                        Rectangle()
                            .frame(width: isSliding ? proxy.size.width : edge.outgoingWidth)
                            .offset(x: isSliding ? 0 : edge.outgoingOrigin)
                    }
                    .offset(x: isSliding ? edge.slide : 0)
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
    /// How far a sliding page has moved sideways.
    let slide: CGFloat

    init(direction: PageTurnDirection, width: CGFloat, progress: CGFloat, shadowWidth: CGFloat = VarqLayout.pageTurnEdgeWidth) {
        let clamped = min(max(progress, 0), 1)
        outgoingWidth = width * (1 - clamped)
        switch direction {
        case .forward:
            outgoingOrigin = 0
            shadowOrigin = outgoingWidth
            slide = -width * clamped
        case .backward:
            outgoingOrigin = width * clamped
            shadowOrigin = outgoingOrigin - shadowWidth
            slide = width * clamped
        }
    }
}
