import Foundation
import ZIPFoundation

struct EpubSpineResource: Equatable, Sendable {
    let href: String
    let fileURL: URL
}

/// A contents entry resolved to a place in the spine.
struct EpubContentsEntry: Equatable, Sendable {
    let title: String
    let spineIndex: Int
    let fragment: String?
    let progression: Double
    let depth: Int
}

struct EpubPublication: Equatable, Sendable {
    let rootDirectory: URL
    let spine: [EpubSpineResource]
    let textMap: EpubTextMap
    let contents: [EpubContentsEntry]
}

enum EpubPublicationError: Error, Equatable {
    case missingPackageDocument
    case missingSpineResource(String)
    case emptySpine
    case unsafeArchivePath(String)
    case invalidXML
}

actor EpubPublicationService {
    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    func extract(at epubURL: URL, into rootDirectory: URL) throws -> EpubPublication {
        do {
            let archive = try Archive(url: epubURL, accessMode: .read)
            try fileManager.createDirectory(at: rootDirectory, withIntermediateDirectories: true)

            for entry in archive {
                let destinationURL = try destinationURL(for: entry.path, in: rootDirectory)
                if entry.path.hasSuffix("/") {
                    try fileManager.createDirectory(at: destinationURL, withIntermediateDirectories: true)
                } else {
                    try fileManager.createDirectory(
                        at: destinationURL.deletingLastPathComponent(),
                        withIntermediateDirectories: true
                    )
                    try archive.extract(entry, to: destinationURL)
                }
            }

            let packagePath = try packagePath(in: rootDirectory)
            let spineReferences = try spineReferences(
                in: rootDirectory.appendingPathComponent(packagePath)
            )
            guard !spineReferences.isEmpty else {
                throw EpubPublicationError.emptySpine
            }

            let spine = try spineReferences.map { reference in
                let archivePath = resolvedArchivePath(reference.href, relativeTo: packagePath)
                let resourceURL = rootDirectory.appendingPathComponent(archivePath)
                guard fileManager.fileExists(atPath: resourceURL.path) else {
                    throw EpubPublicationError.missingSpineResource(reference.href)
                }
                return EpubSpineResource(href: reference.href, fileURL: resourceURL)
            }
            // Page numbers and contents are extras: an unreadable chapter must not stop the book opening.
            let textMap = EpubTextMap(chapters: spine.map { resource in
                (try? Data(contentsOf: resource.fileURL)).map(EpubTextMap.scan) ?? .init(length: 0)
            })
            return EpubPublication(
                rootDirectory: rootDirectory,
                spine: spine,
                textMap: textMap,
                contents: contents(in: rootDirectory, packagePath: packagePath, spine: spine, textMap: textMap)
            )
        } catch {
            try? fileManager.removeItem(at: rootDirectory)
            throw error
        }
    }

    func remove(_ publication: EpubPublication) throws {
        guard fileManager.fileExists(atPath: publication.rootDirectory.path) else {
            return
        }
        try fileManager.removeItem(at: publication.rootDirectory)
    }

    private func contents(
        in rootDirectory: URL,
        packagePath: String,
        spine: [EpubSpineResource],
        textMap: EpubTextMap
    ) -> [EpubContentsEntry] {
        let candidates = navigationURLs(in: rootDirectory, packagePath: packagePath)
        for url in candidates {
            guard let data = try? Data(contentsOf: url) else { continue }
            let entries = EpubNavigationParser.items(in: data, isNCX: url.pathExtension.lowercased() == "ncx")
                .compactMap { item in entry(for: item, navigationURL: url, spine: spine, textMap: textMap) }
            if !entries.isEmpty { return entries }
        }
        return spine.enumerated().map { index, resource in
            EpubContentsEntry(title: chapterTitle(for: resource, index: index), spineIndex: index, fragment: nil, progression: 0, depth: 0)
        }
    }

    private func entry(
        for item: EpubContentsItem,
        navigationURL: URL,
        spine: [EpubSpineResource],
        textMap: EpubTextMap
    ) -> EpubContentsEntry? {
        let parts = item.href.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
        guard let path = parts.first else { return nil }
        let directory = navigationURL.deletingLastPathComponent()
        let target = path.isEmpty ? navigationURL : directory.appendingPathComponent(path.removingPercentEncoding ?? path)
        let targetPath = target.standardizedFileURL.path
        guard let spineIndex = spine.firstIndex(where: { $0.fileURL.standardizedFileURL.path == targetPath }) else { return nil }
        let fragment = parts.count > 1 && !parts[1].isEmpty ? parts[1].removingPercentEncoding ?? parts[1] : nil
        let offset = fragment.flatMap { textMap.chapters[spineIndex].anchors[$0] } ?? 0
        return EpubContentsEntry(
            title: item.title,
            spineIndex: spineIndex,
            fragment: fragment,
            progression: textMap.progression(spineIndex: spineIndex, characterOffset: offset),
            depth: item.depth
        )
    }

    /// The navigation documents the package declares, then any found by name.
    private func navigationURLs(in rootDirectory: URL, packagePath: String) -> [URL] {
        let delegate = EpubPackageDelegate()
        try? parseXML(Data(contentsOf: rootDirectory.appendingPathComponent(packagePath)), using: delegate)
        var urls = delegate.navigationReferences.map {
            rootDirectory.appendingPathComponent(resolvedArchivePath($0, relativeTo: packagePath))
        }
        let enumerator = fileManager.enumerator(at: rootDirectory, includingPropertiesForKeys: nil)
        while let url = enumerator?.nextObject() as? URL {
            let name = url.lastPathComponent.lowercased()
            if name.hasSuffix(".ncx") || name == "nav.xhtml" || name == "nav.html" { urls.append(url) }
        }
        return urls
    }

    private func chapterTitle(for resource: EpubSpineResource, index: Int) -> String {
        if let markup = try? String(contentsOf: resource.fileURL, encoding: .utf8),
           let expression = try? NSRegularExpression(
                pattern: "<(title|h1|h2)\\b[^>]*>(.*?)</\\1>",
                options: [.caseInsensitive, .dotMatchesLineSeparators]
           ),
           let match = expression.firstMatch(in: markup, range: NSRange(markup.startIndex..., in: markup)),
           let range = Range(match.range(at: 2), in: markup) {
            let title = markup[range]
                .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !title.isEmpty { return title }
        }
        let filename = URL(fileURLWithPath: resource.href).deletingPathExtension().lastPathComponent
        let readableFilename = filename.replacingOccurrences(of: "-", with: " ")
        return readableFilename.isEmpty ? "Chapter \(index + 1)" : readableFilename
    }

    private func destinationURL(for archivePath: String, in rootDirectory: URL) throws -> URL {
        guard !archivePath.hasPrefix("/") else {
            throw EpubPublicationError.unsafeArchivePath(archivePath)
        }

        let standardizedRoot = rootDirectory.standardizedFileURL
        let destinationURL = standardizedRoot
            .appendingPathComponent(archivePath)
            .standardizedFileURL
        guard destinationURL.path.hasPrefix(standardizedRoot.path + "/") else {
            throw EpubPublicationError.unsafeArchivePath(archivePath)
        }
        return destinationURL
    }

    private func packagePath(in rootDirectory: URL) throws -> String {
        let containerURL = rootDirectory.appendingPathComponent("META-INF/container.xml")
        let delegate = EpubContainerDelegate()
        try parseXML(Data(contentsOf: containerURL), using: delegate)
        guard let packagePath = delegate.packagePath else {
            throw EpubPublicationError.missingPackageDocument
        }
        return packagePath
    }

    private func spineReferences(in packageURL: URL) throws -> [EpubSpineReference] {
        let delegate = EpubPackageDelegate()
        try parseXML(Data(contentsOf: packageURL), using: delegate)
        return delegate.spineReferences
    }

    private func parseXML(_ data: Data, using delegate: XMLParserDelegate) throws {
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        guard parser.parse() else {
            throw EpubPublicationError.invalidXML
        }
    }

    private func resolvedArchivePath(_ href: String, relativeTo packagePath: String) -> String {
        let resourcePath = href.split(separator: "#", maxSplits: 1).first.map(String.init) ?? href
        let packageURL = URL(fileURLWithPath: "/" + packagePath)
        return packageURL
            .deletingLastPathComponent()
            .appendingPathComponent(resourcePath)
            .standardizedFileURL
            .path
            .dropFirst()
            .description
    }
}

private final class EpubContainerDelegate: NSObject, XMLParserDelegate {
    private(set) var packagePath: String?

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        guard elementName == "rootfile" else {
            return
        }
        packagePath = attributeDict["full-path"]
    }
}

private struct EpubSpineReference {
    let href: String
}

private final class EpubPackageDelegate: NSObject, XMLParserDelegate {
    private var manifest: [String: String] = [:]
    private var spineIDs: [String] = []
    private var navigationReference: String?
    private var ncxReference: String?

    var navigationReferences: [String] { [navigationReference, ncxReference].compactMap { $0 } }

    var spineReferences: [EpubSpineReference] {
        spineIDs.compactMap { identifier in
            manifest[identifier].map(EpubSpineReference.init(href:))
        }
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        switch elementName {
        case "item":
            guard let identifier = attributeDict["id"], let href = attributeDict["href"] else {
                return
            }
            manifest[identifier] = href
            if attributeDict["properties"]?.split(separator: " ").contains("nav") == true { navigationReference = href }
            if attributeDict["media-type"] == "application/x-dtbncx+xml" { ncxReference = href }
        case "itemref":
            guard let identifier = attributeDict["idref"] else {
                return
            }
            spineIDs.append(identifier)
        default:
            break
        }
    }
}
