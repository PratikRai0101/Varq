import Foundation
import UniformTypeIdentifiers

#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// The system's own file picker. What a person picks there is the only thing outside the sandbox that Varq may open.
@MainActor
enum SystemFilePicker {
    struct Request {
        var types: [UTType]
        var allowsMany = false
        /// Shown over the list of files where the system has room for it.
        var message: String?
        var prompt: String?
    }

    #if os(macOS)
    static func pick(_ request: Request) async -> [URL] {
        let picksFolder = request.types == [.folder]
        let panel = NSOpenPanel()
        panel.message = request.message ?? ""
        if let prompt = request.prompt { panel.prompt = prompt }
        panel.allowsMultipleSelection = request.allowsMany
        panel.canChooseFiles = !picksFolder
        panel.canChooseDirectories = picksFolder
        panel.allowedContentTypes = request.types
        // Run from the run loop: a modal panel opened inside a task would hold up every other task on the main actor.
        return await withCheckedContinuation { continuation in
            RunLoop.main.perform {
                MainActor.assumeIsolated { continuation.resume(returning: panel.runModal() == .OK ? panel.urls : []) }
            }
        }
    }
    #else
    static func pick(_ request: Request) async -> [URL] {
        guard let presenter = frontmostController() else { return [] }
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: request.types)
        picker.allowsMultipleSelection = request.allowsMany
        let answer = FilePickerAnswer()
        picker.delegate = answer
        presenter.present(picker, animated: true)
        return await withCheckedContinuation { answer.wait($0) }
    }

    private static func frontmostController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive && $0.keyWindow != nil } ?? scenes.first
        var controller = scene?.keyWindow?.rootViewController
        while let presented = controller?.presentedViewController, !presented.isBeingDismissed { controller = presented }
        return controller
    }
    #endif
}

#if os(iOS)
/// Turns the picker's delegate calls into one answer. It keeps itself alive until the picker has closed.
private final class FilePickerAnswer: NSObject, UIDocumentPickerDelegate {
    private var continuation: CheckedContinuation<[URL], Never>?
    private var keptAlive: FilePickerAnswer?

    func wait(_ continuation: CheckedContinuation<[URL], Never>) {
        self.continuation = continuation
        keptAlive = self
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { finish(urls) }
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { finish([]) }

    private func finish(_ urls: [URL]) {
        continuation?.resume(returning: urls)
        continuation = nil
        keptAlive = nil
    }
}
#endif
