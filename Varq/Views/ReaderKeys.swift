import SwiftUI

#if os(macOS)
import AppKit
#endif

/// What a key does while a book is open.
enum ReaderKey {
    case left, right
    /// Onwards and back in reading order, whichever way the book runs.
    case next, previous
    case first, last
    case escape, enter, delete, editNote

    #if os(macOS)
    init?(keyCode: UInt16, modifiers: NSEvent.ModifierFlags) {
        let modifiers = modifiers.intersection([.command, .option, .control, .shift])
        switch (keyCode, modifiers) {
        case (123, []): self = .left
        case (124, []): self = .right
        case (49, []), (121, []): self = .next
        case (49, .shift), (116, []): self = .previous
        case (115, []): self = .first
        case (119, []): self = .last
        case (53, []): self = .escape
        case (36, []), (76, []): self = .enter
        case (51, []), (117, []): self = .delete
        case (14, []): self = .editNote
        default: return nil
        }
    }
    #endif
}

#if os(macOS)
/// How far two fingers moved during one swipe.
struct ReaderSwipe {
    var x: CGFloat = 0
    var y: CGFloat = 0

    var isSideways: Bool { abs(x) > abs(y) * 2 }
    /// Pushing the page left brings on the one to its right.
    var key: ReaderKey? {
        guard isSideways, abs(x) >= VarqLayout.pageTurnSwipeDistance else { return nil }
        return x < 0 ? .right : .left
    }
}

/// Listens for the reader's keys and swipes in its own window. The web and PDF views take the keyboard
/// when they're clicked, so SwiftUI's key handlers wouldn't hear about them.
struct ReaderKeys: NSViewRepresentable {
    /// Swiping scrolls instead when the page is wider than the window.
    let allowsSwipes: Bool
    /// Returns false to let the key through.
    let perform: @MainActor (ReaderKey) -> Bool

    func makeNSView(context: Context) -> ReaderKeyView { ReaderKeyView() }

    func updateNSView(_ view: ReaderKeyView, context: Context) {
        view.allowsSwipes = allowsSwipes
        view.perform = perform
    }

    static func dismantleNSView(_ view: ReaderKeyView, coordinator: ()) { view.stopListening() }
}

final class ReaderKeyView: NSView {
    var allowsSwipes = true
    var perform: @MainActor (ReaderKey) -> Bool = { _ in false }
    private var monitor: Any?
    private var swipe = ReaderSwipe()

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        stopListening()
        guard window != nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .scrollWheel]) { [weak self] event in
            // Local monitors are called on the main thread.
            MainActor.assumeIsolated { self?.handles(event) == true } ? nil : event
        }
    }

    func stopListening() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    private func handles(_ event: NSEvent) -> Bool {
        guard let window, event.window === window, window.attachedSheet == nil else { return false }
        if event.type == .scrollWheel { return handlesSwipe(event) }
        guard !(window.firstResponder is NSText), let key = ReaderKey(keyCode: event.keyCode, modifiers: event.modifierFlags) else { return false }
        // Space and Return press the focused button for people who move around with the keyboard.
        if NSApp.isFullKeyboardAccessEnabled, [36, 49, 76].contains(event.keyCode) { return false }
        return perform(key)
    }

    private func handlesSwipe(_ event: NSEvent) -> Bool {
        guard allowsSwipes, event.hasPreciseScrollingDeltas, event.momentumPhase.isEmpty else { return false }
        if event.phase == .began { swipe = ReaderSwipe() }
        swipe.x += event.scrollingDeltaX
        swipe.y += event.scrollingDeltaY
        if event.phase == .ended {
            defer { swipe = ReaderSwipe() }
            return swipe.key.map(perform) ?? false
        }
        return false
    }
}
#else
/// Listens for a keyboard attached to the iPad. Text fields get their keys first.
struct ReaderKeys: View {
    let isReviewing: Bool
    let perform: @MainActor (ReaderKey) -> Bool

    private static let page: [(KeyEquivalent, EventModifiers, ReaderKey)] = [
        (.leftArrow, [], .left), (.rightArrow, [], .right), (.space, [], .next), (.space, .shift, .previous),
        (.pageDown, [], .next), (.pageUp, [], .previous), (.home, [], .first), (.end, [], .last), (.escape, [], .escape),
    ]
    private static let review: [(KeyEquivalent, EventModifiers, ReaderKey)] = [
        (.return, [], .enter), (.delete, [], .delete), ("e", [], .editNote),
    ]

    var body: some View {
        let keys = Self.page + (isReviewing ? Self.review : [])
        ZStack {
            ForEach(keys.indices, id: \.self) { index in
                Button("") { _ = perform(keys[index].2) }.keyboardShortcut(keys[index].0, modifiers: keys[index].1)
            }
        }
        .opacity(0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
#endif
