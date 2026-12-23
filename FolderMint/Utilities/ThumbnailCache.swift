import AppKit
import Foundation
import ImageIO

@MainActor
final class ThumbnailCache {
    static let shared = ThumbnailCache()

    private let cache = NSCache<NSString, NSImage>()

    private init() {
        cache.countLimit = 240
        cache.totalCostLimit = 64 * 1024 * 1024
    }

    func thumbnail(for url: URL, maxPixelSize: Int = 256) -> NSImage? {
        let key = "\(url.path)#\(maxPixelSize)" as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }
        guard let image = Self.loadDownsampledImage(from: url, maxPixelSize: maxPixelSize) else {
            return nil
        }
        let cost = max(1, maxPixelSize * maxPixelSize * 4)
        cache.setObject(image, forKey: key, cost: cost)
        return image
    }

    func invalidate(url: URL) {
        // Clear full cache conservatively if an imported or backed-up file is overwritten.
        cache.removeAllObjects()
    }

    func clearAll() {
        cache.removeAllObjects()
    }

    nonisolated static func loadDownsampledImage(from url: URL, maxPixelSize: Int) -> NSImage? {
        let sourceOptions: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions as CFDictionary) else {
            return nil
        }
        let thumbOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOptions as CFDictionary) else {
            return nil
        }
        return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
    }
}
