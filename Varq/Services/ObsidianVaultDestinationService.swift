import Foundation
import UniformTypeIdentifiers

@MainActor
protocol ObsidianVaultFolderSelecting {
    func selectFolder() async -> URL?
}

@MainActor
protocol ObsidianVaultBookmarkStoring {
    func save(_ url: URL) throws
    func resolve() throws -> URL?
}

@MainActor
final class ObsidianVaultDestinationService: ObsidianVaultFolderSelecting, ObsidianVaultBookmarkStoring {
    private let defaults: UserDefaults
    private let bookmarkKey = "obsidianVaultBookmark"

    init(defaults: UserDefaults = AppEnvironment.defaults) {
        self.defaults = defaults
    }

    func selectFolder() async -> URL? {
        let picked = await SystemFilePicker.pick(.init(
            types: [.folder],
            message: "Choose the Obsidian vault folder for Varq exports. Varq writes only to its Varq subfolder.",
            prompt: "Use this vault"
        ))
        guard let url = picked.first else { return nil }
        do {
            try save(url)
            return url
        } catch {
            return nil
        }
    }

    #if os(macOS)
    private static let creation: URL.BookmarkCreationOptions = .withSecurityScope
    private static let resolution: URL.BookmarkResolutionOptions = .withSecurityScope
    #else
    // Bookmarks of picked folders carry their permission on iPad without being asked.
    private static let creation: URL.BookmarkCreationOptions = []
    private static let resolution: URL.BookmarkResolutionOptions = []
    #endif

    func save(_ url: URL) throws {
        #if os(iOS)
        // The folder has to be open while its bookmark is made.
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        #endif
        let bookmark = try url.bookmarkData(options: Self.creation, includingResourceValuesForKeys: nil, relativeTo: nil)
        defaults.set(bookmark, forKey: bookmarkKey)
    }

    func resolve() throws -> URL? {
        guard let data = defaults.data(forKey: bookmarkKey) else { return nil }
        var stale = false
        let url = try URL(resolvingBookmarkData: data, options: Self.resolution, relativeTo: nil, bookmarkDataIsStale: &stale)
        if stale { try save(url) }
        return url
    }
}
