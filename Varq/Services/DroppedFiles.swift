import Foundation
import UniformTypeIdentifiers

/// Files let go over the library. Loading starts at once, because the system only promises them during the drop.
@MainActor
final class DroppedFiles {
    private let loads: [AsyncStream<URL>]
    #if os(iOS)
    private let copies = FileManager.default.temporaryDirectory.appendingPathComponent("Dropped-\(UUID().uuidString)", isDirectory: true)
    #endif

    init(_ providers: [NSItemProvider]) {
        #if os(iOS)
        loads = providers.map { [copies] in Self.copy(of: $0, into: copies) }
        #else
        loads = providers.map(Self.url)
        #endif
    }

    var count: Int { loads.count }

    func urls() async -> [URL] {
        var urls: [URL] = []
        for load in loads {
            for await url in load { urls.append(url) }
        }
        return urls
    }

    /// Call once the files are in the library.
    func removeCopies() {
        #if os(iOS)
        try? FileManager.default.removeItem(at: copies)
        #endif
    }

    #if os(iOS)
    static let types = ImportViewModel.supportedContentTypes + [.folder]

    /// The Files app hands over the file itself, which is gone when its handler returns, so it's copied there and then.
    private static func copy(of provider: NSItemProvider, into directory: URL) -> AsyncStream<URL> {
        let type = types.first { provider.hasItemConformingToTypeIdentifier($0.identifier) }?.identifier
            ?? provider.registeredTypeIdentifiers.first
        return AsyncStream { continuation in
            guard let type else { return continuation.finish() }
            provider.loadFileRepresentation(forTypeIdentifier: type) { url, _ in
                defer { continuation.finish() }
                guard let url else { return }
                let folder = directory.appendingPathComponent(UUID().uuidString, isDirectory: true)
                let destination = folder.appendingPathComponent(url.lastPathComponent)
                do {
                    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                    try FileManager.default.copyItem(at: url, to: destination)
                    // Asked for again now that it exists, so a folder is known to be one.
                    continuation.yield(URL(fileURLWithPath: destination.path))
                } catch { }
            }
        }
    }
    #else
    static let types = [UTType.fileURL]

    private static func url(of provider: NSItemProvider) -> AsyncStream<URL> {
        AsyncStream { continuation in
            _ = provider.loadObject(ofClass: NSURL.self) { object, _ in
                if let url = object as? NSURL { continuation.yield(url as URL) }
                continuation.finish()
            }
        }
    }
    #endif
}
