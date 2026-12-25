import AppKit
import Testing
@testable import Varq

@MainActor
struct CoverThumbnailServiceTests {
    private func png(width: Int, height: Int) throws -> Data {
        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ))
        return try #require(bitmap.representation(using: .png, properties: [:]))
    }

    @Test func shrinksCoversAndRemembersThem() async throws {
        let service = CoverThumbnailService()
        let id = UUID()
        let data = try png(width: 400, height: 600)
        #expect(service.cachedThumbnail(for: id, data: data, maximumPixels: 150) == nil)
        let image = try #require(await service.thumbnail(for: id, data: data, maximumPixels: 150))
        #expect(image.height == 150)
        #expect(image.width == 100)
        #expect(service.cachedThumbnail(for: id, data: data, maximumPixels: 150) != nil)
    }

    @Test func aNewCoverReplacesTheOldThumbnail() async throws {
        let service = CoverThumbnailService()
        let id = UUID()
        _ = await service.thumbnail(for: id, data: try png(width: 400, height: 600), maximumPixels: 150)
        #expect(service.cachedThumbnail(for: id, data: try png(width: 900, height: 300), maximumPixels: 150) == nil)
        #expect(await service.thumbnail(for: id, data: Data("not a picture".utf8), maximumPixels: 150) == nil)
    }

    @Test func aPlaceholderPixelIsNotACover() async throws {
        let service = CoverThumbnailService()
        #expect(await service.thumbnail(for: UUID(), data: try png(width: 1, height: 1), maximumPixels: 150) == nil)
        #expect(await service.thumbnail(for: UUID(), data: try png(width: 16, height: 24), maximumPixels: 150) != nil)
    }
}
