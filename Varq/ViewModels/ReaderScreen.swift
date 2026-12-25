import CoreGraphics
import Observation

/// What is showing around the page: panels, popovers, the bar and the review.
@MainActor
@Observable
final class ReaderScreen {
    enum SidebarTab: Hashable {
        case pages, contents, highlights, notes, writing
    }

    enum Filter: Hashable {
        case all
        case color(HighlightColorTag)
        case withNotes

        func includes(_ annotation: ReaderAnnotation) -> Bool {
            switch self {
            case .all: true
            case let .color(color): annotation.color == color
            case .withNotes: annotation.noteText != nil
            }
        }
    }

    var sidebarTab: SidebarTab
    /// The Contents tab lists bookmarks instead of chapters.
    var isShowingBookmarks = false
    private(set) var isSidebarShown: Bool
    private(set) var isAssistantShown = false
    var isAppearanceShown = false
    var isPageGridShown = false
    var isComicLayoutShown = false
    /// Which highlights the sidebar lists and the review goes through.
    var filter = Filter.all {
        didSet { if reviewIndex != nil { reviewIndex = 0 } }
    }
    private var reviewIndex: Int?
    private var isBarRevealed = true
    /// Comics and PDFs keep their bar, because it isn't part of the page.
    private let hidesBar: Bool
    var width: CGFloat = .infinity {
        didSet { closeExtraPanel() }
    }
    /// A narrow bar keeps the symbol and drops the word.
    var namesAssistant: Bool { width >= VarqReaderLayout.assistantNameMinimumWidth && !textScale.isLarge }
    /// Large text widens the panels and needs more of the page.
    var textScale = VarqTextScale() {
        didSet { closeExtraPanel() }
    }

    init(format: BookFormat, showsContents: Bool = false) {
        sidebarTab = switch format {
        case .pdf where !showsContents: .pages
        default: .contents
        }
        isSidebarShown = format == .pdf || (showsContents && format == .epub)
        hidesBar = format == .epub
    }

    var fitsBothPanels: Bool { width >= textScale.gently(VarqReaderLayout.bothPanelsMinimumWidth) }

    private func closeExtraPanel() {
        if !fitsBothPanels, isAssistantShown { isSidebarShown = false }
    }

    // MARK: Bar

    /// Closes the popover hanging from the bar. False when there is none.
    func closePopover() -> Bool {
        guard isAppearanceShown || isPageGridShown || isComicLayoutShown else { return false }
        isAppearanceShown = false
        isPageGridShown = false
        isComicLayoutShown = false
        return true
    }

    var isBarShown: Bool { !hidesBar || isBarRevealed || isSidebarShown || isAssistantShown || isAppearanceShown }

    func pageTurned() { isBarRevealed = false }
    func pointerMoved(to height: CGFloat) {
        if height < VarqReaderLayout.barRevealHeight { isBarRevealed = true }
    }
    func revealBar() { isBarRevealed = true }
    func toggleBar() { isBarRevealed.toggle() }

    // MARK: Turning

    struct Turn: Equatable {
        let number: Int
        let direction: PageTurnDirection
    }

    /// The canvas animates each new request; the number tells two turns the same way apart.
    private(set) var requestedTurn: Turn?

    func turn(_ direction: PageTurnDirection) {
        requestedTurn = Turn(number: (requestedTurn?.number ?? 0) + 1, direction: direction)
    }

    // MARK: Panels

    func toggleSidebar() {
        isSidebarShown.toggle()
        if isSidebarShown, !fitsBothPanels { isAssistantShown = false }
    }

    func showSidebar(_ tab: SidebarTab) {
        sidebarTab = tab
        if !isSidebarShown { toggleSidebar() }
    }

    func toggleAssistant() {
        isAssistantShown.toggle()
        if isAssistantShown, !fitsBothPanels { isSidebarShown = false }
    }

    func showAssistant() {
        if !isAssistantShown { toggleAssistant() }
    }

    // MARK: Review

    var isReviewing: Bool { reviewIndex != nil }

    func filtered(_ annotations: ReaderAnnotations) -> [ReaderAnnotation] {
        annotations.highlights.filter(filter.includes)
    }

    func startReview() { reviewIndex = 0 }

    func endReview() {
        reviewIndex = nil
        // The sidebar has no chip for this one, so it would look as if highlights had gone.
        if filter == .withNotes { filter = .all }
    }

    /// Deleting the highlight on screen leaves the next one in its place.
    func reviewed(in annotations: ReaderAnnotations) -> (item: ReaderAnnotation, index: Int, count: Int)? {
        let items = filtered(annotations)
        guard let reviewIndex, !items.isEmpty else { return nil }
        let index = min(reviewIndex, items.count - 1)
        return (items[index], index, items.count)
    }

    func moveReview(by step: Int, in annotations: ReaderAnnotations) {
        guard let current = reviewed(in: annotations) else { return }
        reviewIndex = min(max(current.index + step, 0), current.count - 1)
    }
}
