import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct ValidatedImportedImage: Sendable {
    let savedURL: URL
    let displayName: String
    let originalWidth: Int
    let originalHeight: Int
}

struct ImageProcessor: Sendable {
    static let supportedTypes: Set<UTType> = [.png, .jpeg, .heic, .heif]
    static let supportedExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "heif"]

    func validateAndImport(
        sourceURL: URL,
        into importsDirectory: URL,
        preferredName: String? = nil
    ) throws -> ValidatedImportedImage {
        let fm = FileManager.default
        let standardized = sourceURL.standardizedFileURL
        let name = standardized.lastPathComponent
        let ext = standardized.pathExtension.lowercased()

        // 1. Check extension or inferred content type first.
        guard Self.supportedExtensions.contains(ext) else {
            throw FolderMintError.unsupportedImageFormat(ext)
        }

        // 2. Check file existence & size bounds.
        let attrs = try fm.attributesOfItem(atPath: standardized.path)
        let fileSize = (attrs[.size] as? NSNumber)?.intValue ?? 0
        if fileSize <= 0 {
            throw FolderMintError.corruptImage(name)
        }
        if fileSize > AppConfig.maxImportFileSizeBytes {
            let mb = String(format: "%.1f MB", Double(fileSize) / (1024 * 1024))
            throw FolderMintError.imageTooLarge(mb)
        }

        // 3. Validate actual image container format with ImageIO (rejects renamed non-images).
        guard let source = CGImageSourceCreateWithURL(standardized as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              let typeIdentifier = CGImageSourceGetType(source) as String?,
              let utType = UTType(typeIdentifier),
              Self.supportedTypes.contains(where: { utType.conforms(to: $0) }) else {
            throw FolderMintError.corruptImage(name)
        }

        guard let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = props[kCGImagePropertyPixelWidth] as? Int,
              let height = props[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0 else {
            throw FolderMintError.corruptImage(name)
        }

        if width > AppConfig.maxImportPixelDimension || height > AppConfig.maxImportPixelDimension {
            throw FolderMintError.imageTooLarge("\(width)×\(height) px")
        }

        // 4. Decode safely respecting EXIF orientation and cap output to 1024px square transparent canvas.
        let thumbMax = min(AppConfig.targetIconPixelSize, max(width, height))
        let thumbOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: thumbMax,
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOptions as CFDictionary) else {
            throw FolderMintError.corruptImage(name)
        }

        let normalized = try renderCenteredSquareCGImage(from: cgImage, canvasSize: AppConfig.targetIconPixelSize)

        try fm.createDirectory(at: importsDirectory, withIntermediateDirectories: true)
        let destURL = importsDirectory.appendingPathComponent("\(UUID().uuidString).png")
        try writePNG(normalized, to: destURL)

        let cleanTitle = (preferredName ?? standardized.deletingPathExtension().lastPathComponent)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return ValidatedImportedImage(
            savedURL: destURL,
            displayName: cleanTitle.isEmpty ? "Imported Icon" : cleanTitle,
            originalWidth: width,
            originalHeight: height
        )
    }

    func saveBackupPNG(of image: NSImage, to backupsDirectory: URL, identifier: UUID = UUID()) throws -> URL {
        try FileManager.default.createDirectory(at: backupsDirectory, withIntermediateDirectories: true)
        let size = AppConfig.targetIconPixelSize
        guard let cg = renderNSImageToCGImage(image, size: size) else {
            throw FolderMintError.backupFailed(identifier.uuidString)
        }
        let destURL = backupsDirectory.appendingPathComponent("\(identifier.uuidString).png")
        try writePNG(cg, to: destURL)
        return destURL
    }

    func renderCenteredSquareCGImage(from image: CGImage, canvasSize: Int) throws -> CGImage {
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let ctx = CGContext(
            data: nil,
            width: canvasSize,
            height: canvasSize,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw FolderMintError.corruptImage("canvas")
        }

        ctx.interpolationQuality = .high
        ctx.clear(CGRect(x: 0, y: 0, width: canvasSize, height: canvasSize))

        let w = CGFloat(image.width)
        let h = CGFloat(image.height)
        let target = CGFloat(canvasSize)
        // Slight breathing margin so custom graphics sit cleanly in Finder grid views.
        let maxFit = target * 0.92
        let scale = min(maxFit / w, maxFit / h)
        let drawW = w * scale
        let drawH = h * scale
        let drawRect = CGRect(
            x: (target - drawW) / 2,
            y: (target - drawH) / 2,
            width: drawW,
            height: drawH
        )
        ctx.draw(image, in: drawRect)

        guard let result = ctx.makeImage() else {
            throw FolderMintError.corruptImage("render")
        }
        return result
    }

    func renderNSImageToCGImage(_ image: NSImage, size: Int) -> CGImage? {
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let ctx = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        ctx.interpolationQuality = .high
        let rect = CGRect(x: 0, y: 0, width: size, height: size)
        ctx.clear(rect)

        var proposed = rect
        if let cg = image.cgImage(forProposedRect: &proposed, context: nil, hints: nil) {
            ctx.draw(cg, in: rect)
            return ctx.makeImage()
        }

        let graphicsContext = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = graphicsContext
        image.draw(in: NSRect(origin: .zero, size: NSSize(width: size, height: size)))
        NSGraphicsContext.restoreGraphicsState()
        return ctx.makeImage()
    }

    func loadFullImage(from url: URL) -> NSImage? {
        NSImage(contentsOf: url)
    }

    func writePNG(_ image: CGImage, to url: URL) throws {
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw FolderMintError.backupFailed(url.lastPathComponent)
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else {
            throw FolderMintError.backupFailed(url.lastPathComponent)
        }
    }
}
