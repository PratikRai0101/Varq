import CoreGraphics
import Foundation
import ImageIO

/// Small copies of covers. Decoding full-size art for every card makes a large shelf stutter.
@MainActor
final class CoverThumbnailService {
    static let shared = CoverThumbnailService()

    private final class Entry {
        let image: CGImage
        let byteCount: Int
        init(image: CGImage, byteCount: Int) {
            self.image = image
            self.byteCount = byteCount
        }
    }

    nonisolated private static let smallestCoverPixels = 16

    private let cache = NSCache<NSString, Entry>()

    init(countLimit: Int = 400) {
        cache.countLimit = countLimit
    }

    /// Cached art is returned at once, so scrolling back never flashes an empty cover.
    func cachedThumbnail(for id: UUID, data: Data, maximumPixels: Int) -> CGImage? {
        guard let entry = cache.object(forKey: key(id, maximumPixels)), entry.byteCount == data.count else { return nil }
        return entry.image
    }

    /// `nil` when the file can't be drawn, or is the tiny placeholder some EPUBs ship instead of a cover.
    func thumbnail(for id: UUID, data: Data, maximumPixels: Int) async -> CGImage? {
        if let image = cachedThumbnail(for: id, data: data, maximumPixels: maximumPixels) { return image }
        let image = await Task.detached(priority: .userInitiated) {
            Self.makeThumbnail(from: data, maximumPixels: maximumPixels)
        }.value
        if let image { cache.setObject(Entry(image: image, byteCount: data.count), forKey: key(id, maximumPixels)) }
        return image
    }

    private func key(_ id: UUID, _ maximumPixels: Int) -> NSString { "\(id.uuidString)-\(maximumPixels)" as NSString }

    nonisolated private static func makeThumbnail(from data: Data, maximumPixels: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int,
              min(width, height) >= smallestCoverPixels else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maximumPixels,
        ] as CFDictionary)
    }
}
