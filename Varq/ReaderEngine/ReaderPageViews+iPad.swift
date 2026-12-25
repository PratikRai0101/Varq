#if os(iOS)
import PDFKit
import UIKit
import WebKit

/// Tells a renderer about a selection that keeps changing under the finger, and once more when it rests.
@MainActor
final class SelectionWatcher {
    var willChange: (() -> Void)?
    var didChange: (() -> Void)?
    private var rest: Task<Void, Never>?

    func changed() {
        willChange?()
        rest?.cancel()
        rest = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(VarqMotion.touchSelectionRestMilliseconds))
            guard !Task.isCancelled else { return }
            self?.didChange?()
        }
    }
}

@MainActor
final class ReaderWebView: WKWebView {
    private static let messageName = "varqSelection"
    let selectionWatcher = SelectionWatcher()
    var selectionWillChange: (() -> Void)? { didSet { selectionWatcher.willChange = selectionWillChange } }
    var selectionDidChange: (() -> Void)? { didSet { selectionWatcher.didChange = selectionDidChange } }

    override init(frame: CGRect, configuration: WKWebViewConfiguration) {
        // Books are laid out for the width of the page, not for a desktop window scaled down to fit.
        configuration.defaultWebpagePreferences.preferredContentMode = .mobile
        super.init(frame: frame, configuration: configuration)
        let controller = self.configuration.userContentController
        controller.add(SelectionMessages(selectionWatcher), contentWorld: .defaultClient, name: Self.messageName)
        controller.addUserScript(WKUserScript(
            source: "document.addEventListener('selectionchange', () => window.webkit.messageHandlers.\(Self.messageName).postMessage(true));",
            injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .defaultClient
        ))
        // Varq turns the pages. The web view must not move or stretch them.
        scrollView.isScrollEnabled = false
        scrollView.bounces = false
        scrollView.contentInsetAdjustmentBehavior = .never
        isOpaque = false
        backgroundColor = .clear
        scrollView.backgroundColor = .clear
    }

    required init?(coder: NSCoder) {
        fatalError("Varq makes its web views in code.")
    }

    // Varq's own bar has these actions, so the system's would only cover it.
    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool { false }
    override func buildMenu(with builder: any UIMenuBuilder) { builder.removeEverySelectionMenu() }
}

/// The content controller keeps its handlers alive, so this one only knows the watcher.
private final class SelectionMessages: NSObject, WKScriptMessageHandler {
    private let watcher: SelectionWatcher
    init(_ watcher: SelectionWatcher) { self.watcher = watcher }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        watcher.changed()
    }
}

@MainActor
final class ReaderPDFView: PDFView {
    let selectionWatcher = SelectionWatcher()
    var selectionWillChange: (() -> Void)? { didSet { selectionWatcher.willChange = selectionWillChange } }
    var selectionDidChange: (() -> Void)? { didSet { selectionWatcher.didChange = selectionDidChange } }
    var noteMarkerHandler: ((UUID) -> Void)?
    var scaleDidChange: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        observe()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        observe()
    }

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool { false }
    override func buildMenu(with builder: any UIMenuBuilder) { builder.removeEverySelectionMenu() }

    /// The note whose marker is drawn at a point in this view.
    func note(at point: CGPoint) -> UUID? {
        guard let page = page(for: point, nearest: false),
              let name = page.annotation(at: convert(point, to: page))?.userName, name.hasPrefix("varq-note:") else { return nil }
        return UUID(uuidString: String(name.dropFirst("varq-note:".count)))
    }

    private func observe() {
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(selectionChanged), name: .PDFViewSelectionChanged, object: self)
        center.addObserver(self, selector: #selector(scaleChanged), name: .PDFViewScaleChanged, object: self)
    }

    @objc private func selectionChanged() { selectionWatcher.changed() }
    @objc private func scaleChanged() { scaleDidChange?() }
}

private extension UIMenuBuilder {
    func removeEverySelectionMenu() {
        for menu in [UIMenu.Identifier.standardEdit, .lookup, .share, .replace, .learn, .find, .textStyle] { remove(menu: menu) }
    }
}
#endif
