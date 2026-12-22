import SwiftUI

/// The rail on an upright iPad, sliding in over the shelf.
struct LibraryDrawer: View {
    @Environment(LibraryWindowViewModel.self) private var window
    @Environment(\.varqPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .leading) {
            if window.isRailOpen {
                Color.varqScrim
                    .ignoresSafeArea()
                    .onTapGesture(perform: close)
                    .accessibilityElement()
                    .accessibilityLabel("Close shelves")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { close() }
                    .transition(.opacity)
                LibraryRail()
                    .background { palette.rail.ignoresSafeArea().shadow(color: .varqCardShadow, radius: VarqSpacing.large) }
                    .gesture(DragGesture(minimumDistance: VarqSpacing.large).onEnded { drag in
                        if drag.translation.width < -VarqLayout.pageTurnSwipeDistance { close() }
                    })
                    .transition(reduceMotion ? .opacity : .move(edge: .leading))
            }
        }
        .animation(reduceMotion ? VarqMotion.reducedMotionOpen : VarqMotion.open, value: window.isRailOpen)
        .accessibilityAddTraits(window.isRailOpen ? .isModal : [])
    }

    private func close() { window.isRailOpen = false }
}
