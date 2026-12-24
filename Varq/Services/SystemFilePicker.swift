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
    /// Strong references to delegates while their pickers are on screen. The picker only holds its delegate weakly.
    private static var activeAnswers: [FilePickerAnswer] = []

    static func pick(_ request: Request) async -> [URL] {
        guard let presenter = frontmostController() else { return [] }
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: request.types)
        picker.allowsMultipleSelection = request.allowsMany
        let answer = FilePickerAnswer()
        picker.delegate = answer
        activeAnswers.append(answer)
        presenter.present(picker, animated: true)
        let urls = await withCheckedContinuation { answer.wait($0) }
        activeAnswers.removeAll { $0 === answer }
        return urls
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
/// Turns the picker's delegate calls into one answer. `SystemFilePicker` keeps it alive until the picker has closed.
final class FilePickerAnswer: NSObject, UIDocumentPickerDelegate {
    private var continuation: CheckedContinuation<[URL], Never>?

    func wait(_ continuation: CheckedContinuation<[URL], Never>) {
        self.continuation = continuation
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { finish(urls) }
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { finish([]) }

    private func finish(_ urls: [URL]) {
        guard let continuation else { return }
        self.continuation = nil
        continuation.resume(returning: urls)
    }
}
#endif
