import SwiftUI

/// Carries a cover from the shelf into its page and back. The library window owns one; the covers tell it where they are.
@MainActor
@Observable
final class CoverZoom {
    /// The cover in the air. Without a cover, only the page's colour fades.
    struct Flight {
        let cover: Book?
        let frame: CGRect
    }

    static let space = "cover-zoom"

    private(set) var flight: Flight?
    /// How far the cover has come off the shelf.
    private(set) var lift = 0.0
    /// 0 on the shelf, 1 when the page fills the window.
    private(set) var progress = 0.0
    /// The bar, the running head and the page number wait for this, so the text is the first thing to see.
    private(set) var isSettled = true
    /// The reader stays out of sight until its own flight has begun.
    private(set) var readerID: UUID?
    var ground = Color.clear

    typealias Animate = (Animation, _ change: @escaping () -> Void, _ completion: @escaping () -> Void) -> Void

    /// Tests step through a flight by calling the completions themselves.
    @ObservationIgnored private let animate: Animate
    @ObservationIgnored private var frames: [UUID: (source: UUID, frame: CGRect)] = [:]
    /// A newer flight cancels what an older one still had to do.
    @ObservationIgnored private var number = 0

    init(animate: @escaping Animate = { animation, change, completion in withAnimation(animation, change, completion: completion) }) {
        self.animate = animate
    }

    // MARK: Covers

    func place(_ bookID: UUID, at frame: CGRect, from source: UUID) { frames[bookID] = (source, frame) }

    func remove(_ bookID: UUID, from source: UUID) {
        if frames[bookID]?.source == source { frames[bookID] = nil }
    }

    func isInFlight(_ bookID: UUID) -> Bool { flight?.cover?.id == bookID }

    // MARK: Flights

    func open(_ open: LibraryWindowViewModel.OpenBook, in size: CGSize, reduceMotion: Bool) {
        let number = begin()
        readerID = open.id
        lift = 0
        progress = 0
        isSettled = false
        guard !reduceMotion, let frame = visibleFrame(of: open.book.id, in: size) else {
            flight = nil
            grow(VarqMotion.reducedMotionOpen, number: number)
            return
        }
        flight = Flight(cover: open.book, frame: frame)
        animate(VarqMotion.lift) { [self] in lift = 1 } _: { [self] in
            if number == self.number { grow(VarqMotion.open, number: number) }
        }
    }

    private func grow(_ animation: Animation, number: Int) {
        animate(animation) { [self] in progress = 1 } _: { [self] in
            guard number == self.number else { return }
            flight = nil
            animate(VarqMotion.settle) { [self] in isSettled = true } _: { }
        }
    }

    func close(_ book: Book, in size: CGSize, reduceMotion: Bool) {
        let number = begin()
        readerID = nil
        lift = 0
        progress = 1
        // The page's colour holds the window while the shelf puts the book back in its place.
        flight = Flight(cover: nil, frame: CGRect(origin: .zero, size: size))
        Task {
            try? await Task.sleep(for: .milliseconds(VarqMotion.shelfSettleMilliseconds))
            guard number == self.number else { return }
            if !reduceMotion, let frame = visibleFrame(of: book.id, in: size) {
                flight = Flight(cover: book, frame: frame)
            }
            animate(reduceMotion ? VarqMotion.reducedMotionOpen : VarqMotion.open) { [self] in progress = 0 } _: { [self] in
                if number == self.number { flight = nil }
            }
        }
    }

    /// Back to the shelf at once, for a book that may not stay on screen.
    func cancel() {
        _ = begin()
        readerID = nil
        flight = nil
        lift = 0
        progress = 0
        isSettled = true
    }

    private func begin() -> Int {
        number += 1
        return number
    }

    private func visibleFrame(of bookID: UUID, in size: CGSize) -> CGRect? {
        guard let frame = frames[bookID]?.frame, frame.width > 0,
              CGRect(origin: .zero, size: size).contains(CGPoint(x: frame.midX, y: frame.midY)) else { return nil }
        return frame
    }
}

extension View {
    /// Marks a cover that can grow into its page.
    func coverZoomSource(_ book: Book) -> some View { modifier(CoverZoomSource(book: book)) }

    /// Fades a reader in over the page its cover has turned into.
    func coverZoomReader(_ zoom: CoverZoom, id: UUID) -> some View {
        modifier(CoverZoomReader(progress: zoom.progress, isShown: zoom.readerID == id, followsCover: zoom.flight?.cover != nil))
            .environment(\.isReaderSettled, zoom.isSettled)
            .onPreferenceChange(ReaderGroundKey.self) { [zoom] ground in
                // Preferences are delivered on the main thread.
                MainActor.assumeIsolated { if let ground { zoom.ground = ground } }
            }
    }
}

extension EnvironmentValues {
    /// False while a cover is still growing into the page.
    @Entry var isReaderSettled = true
}

/// The colour around the open page, so the cover can turn into it.
struct ReaderGroundKey: PreferenceKey {
    static let defaultValue: Color? = nil
    static func reduce(value: inout Color?, nextValue: () -> Color?) { value = value ?? nextValue() }
}

private struct CoverZoomSource: ViewModifier {
    nonisolated private struct Place: Equatable {
        let bookID: UUID
        let frame: CGRect
    }

    @Environment(CoverZoom.self) private var zoom: CoverZoom?
    @State private var source = UUID()
    let book: Book

    func body(content: Content) -> some View {
        let bookID = book.id
        content
            .opacity(zoom?.isInFlight(bookID) == true ? 0 : 1)
            // The hero shows one book after another in the same spot, so the book counts as a change too.
            .onGeometryChange(for: Place.self) {
                Place(bookID: bookID, frame: $0.frame(in: .named(CoverZoom.space)))
            } action: { [zoom, source] old, new in
                if old.bookID != new.bookID { zoom?.remove(old.bookID, from: source) }
                zoom?.place(new.bookID, at: new.frame, from: source)
            }
            .onDisappear { zoom?.remove(bookID, from: source) }
    }
}

private struct CoverZoomReader: ViewModifier, Animatable {
    var progress: Double
    let isShown: Bool
    let followsCover: Bool

    nonisolated var animatableData: Double {
        get { MainActor.assumeIsolated { progress } }
        set { MainActor.assumeIsolated { progress = newValue } }
    }

    func body(content: Content) -> some View {
        content.opacity(isShown ? opacity : 0)
    }

    private var opacity: Double { followsCover ? CoverZoomLayout.pageFade.amount(at: progress) : min(max(progress, 0), 1) }
}

/// The cover between the shelf and the page.
struct CoverZoomView: View {
    let zoom: CoverZoom

    var body: some View {
        if let flight = zoom.flight {
            CoverInFlight(flight: flight, ground: zoom.ground, lift: zoom.lift, progress: zoom.progress)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

private struct CoverInFlight: View, Animatable {
    let flight: CoverZoom.Flight
    let ground: Color
    var lift: Double
    var progress: Double

    nonisolated var animatableData: AnimatablePair<Double, Double> {
        get { MainActor.assumeIsolated { AnimatablePair(lift, progress) } }
        set { MainActor.assumeIsolated { (lift, progress) = (newValue.first, newValue.second) } }
    }

    var body: some View {
        GeometryReader { geometry in
            if let cover = flight.cover {
                let frame = CoverZoomLayout.frame(from: flight.frame, to: geometry.size, progress: progress)
                // The cover leaves the shelf tilted and lies flat by the time it is a page.
                let tilt = lift * (1 - progress)
                ground
                    .overlay {
                        BookCoverImage(book: cover, width: flight.frame.width)
                            .scaleEffect(max(frame.width / flight.frame.width, frame.height / flight.frame.height))
                            .opacity(1 - CoverZoomLayout.coverFade.amount(at: progress))
                    }
                    .frame(width: frame.width, height: frame.height)
                    .clipShape(RoundedRectangle(cornerRadius: VarqRadius.cover))
                    .shadow(
                        color: .varqCardShadow.opacity(lift), radius: CoverZoomLayout.shadowRadius * lift,
                        x: CoverZoomLayout.shadowOffset.width * lift, y: CoverZoomLayout.shadowOffset.height * lift
                    )
                    .scaleEffect(1 + (CoverZoomLayout.liftScale - 1) * tilt)
                    .rotationEffect(.degrees(CoverZoomLayout.liftDegrees * tilt))
                    .offset(
                        x: frame.minX + CoverZoomLayout.liftOffset.width * tilt,
                        y: frame.minY + CoverZoomLayout.liftOffset.height * tilt
                    )
            } else {
                ground.opacity(progress)
            }
        }
    }
}
