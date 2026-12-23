import AppKit
import CoreGraphics
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

enum CustomImageFitMode: String, CaseIterable, Identifiable, Sendable {
    case folderMask
    case badge
    case standalone

    var id: String { rawValue }

    var title: String {
        switch self {
        case .folderMask: return "Folder"
        case .badge: return "Badge"
        case .standalone: return "Plain"
        }
    }
}

struct CustomImageEditConfig: Sendable {
    var mode: CustomImageFitMode = .folderMask
    var scale: CGFloat = 1.05
    /// Normalized translation relative to the 1024x1024 canvas (-1.0 ... 1.0).
    var offsetX: CGFloat = 0
    var offsetY: CGFloat = 0
    var rotationDegrees: Double = 0
    var cornerRadiusRatio: CGFloat = 0.24
    var badgeScale: CGFloat = 0.56
    var folderTintHex: UInt32 = 0x3B4252
    var showVignette: Bool = false
    var showShadow: Bool = true
    var showPaperTab: Bool = true

    mutating func resetTransform() {
        scale = mode == .folderMask ? 1.05 : 1.0
        offsetX = 0
        offsetY = 0
        rotationDegrees = 0
    }
}

extension ImageProcessor {
    /// Renders an edited custom image configuration at 1024×1024 transparent PNG, matching the live SwiftUI preview.
    func renderCustomComposition(
        sourceURL: URL,
        config: CustomImageEditConfig,
        outputDirectory: URL,
        preferredName: String
    ) throws -> ValidatedImportedImage {
        let fm = FileManager.default
        let standardized = sourceURL.standardizedFileURL
        let ext = standardized.pathExtension.lowercased()

        guard Self.supportedExtensions.contains(ext) else {
            throw FolderMintError.unsupportedImageFormat(ext)
        }
        guard let source = CGImageSourceCreateWithURL(standardized as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              let typeIdentifier = CGImageSourceGetType(source) as String?,
              let utType = UTType(typeIdentifier),
              Self.supportedTypes.contains(where: { utType.conforms(to: $0) }),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = props[kCGImagePropertyPixelWidth] as? Int,
              let height = props[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0 else {
            throw FolderMintError.corruptImage(standardized.lastPathComponent)
        }

        let thumbMax = min(AppConfig.targetIconPixelSize * 2, max(width, height))
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: thumbMax,
        ]
        guard let cgSource = CGImageSourceCreateThumbnailAtIndex(source, 0, opts as CFDictionary) else {
            throw FolderMintError.corruptImage(standardized.lastPathComponent)
        }

        let rendered = try Self.renderCompositionCGImage(source: cgSource, config: config, canvasSize: AppConfig.targetIconPixelSize)
        try fm.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        let destURL = outputDirectory.appendingPathComponent("\(UUID().uuidString).png")
        try writePNG(rendered, to: destURL)

        let cleanName = preferredName.trimmingCharacters(in: .whitespacesAndNewlines)
        return ValidatedImportedImage(
            savedURL: destURL,
            displayName: cleanName.isEmpty ? "Custom Icon" : cleanName,
            originalWidth: width,
            originalHeight: height
        )
    }

    static func renderCompositionCGImage(
        source: CGImage,
        config: CustomImageEditConfig,
        canvasSize: Int = 1024
    ) throws -> CGImage {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let ctx = CGContext(
            data: nil,
            width: canvasSize,
            height: canvasSize,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw FolderMintError.corruptImage("canvas")
        }

        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)
        ctx.interpolationQuality = .high
        let s = CGFloat(canvasSize)
        ctx.clear(CGRect(x: 0, y: 0, width: s, height: s))

        let scaleFactor = s / 1024.0
        ctx.saveGState()
        ctx.scaleBy(x: scaleFactor, y: scaleFactor)

        let tint = folderColor(from: config.folderTintHex)
        let backTintTop = tint.blended(darkFactor: 0.14)
        let backTintBottom = tint.blended(darkFactor: 0.30)
        let frontTintTop = tint.blended(lightFactor: 0.08)
        let frontTintBottom = tint.blended(darkFactor: 0.16)

        switch config.mode {
        case .folderMask:
            let back = folderBackPath()
            let front = folderFrontPath()

            if config.showShadow {
                drawShadow(ctx, path: back)
            }

            // Back shell
            ctx.saveGState()
            ctx.addPath(back)
            ctx.clip()
            drawGrad(ctx, colors: [backTintTop, backTintBottom], start: CGPoint(x: 512, y: 860), end: CGPoint(x: 512, y: 148))
            ctx.restoreGState()

            if config.showPaperTab {
                drawInnerSheet(ctx)
            }

            // Front shadow + masked user image
            if config.showShadow {
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 26, color: CGColor(gray: 0, alpha: 0.22))
                ctx.addPath(front)
                ctx.setFillColor(CGColor(gray: 0, alpha: 0.01))
                ctx.fillPath()
                ctx.restoreGState()
            }

            ctx.saveGState()
            ctx.addPath(front)
            ctx.clip()
            drawGrad(ctx, colors: [frontTintTop, frontTintBottom], start: CGPoint(x: 512, y: 716), end: CGPoint(x: 512, y: 148))
            drawTransformedImage(
                ctx,
                image: source,
                targetRect: CGRect(x: 74, y: 148, width: 876, height: 568),
                config: config,
                aspectFill: true
            )
            if config.showVignette {
                drawVignette(ctx, in: CGRect(x: 74, y: 148, width: 876, height: 568))
            }
            // Specular lip highlight
            drawGrad(
                ctx,
                colors: [CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.34), CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0)],
                start: CGPoint(x: 512, y: 716),
                end: CGPoint(x: 512, y: 690)
            )
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(front)
            ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.24))
            ctx.setLineWidth(2.5)
            ctx.strokePath()
            ctx.restoreGState()

        case .badge:
            let back = folderBackPath()
            let front = folderFrontPath()

            if config.showShadow {
                drawShadow(ctx, path: back)
            }
            ctx.saveGState()
            ctx.addPath(back)
            ctx.clip()
            drawGrad(ctx, colors: [backTintTop, backTintBottom], start: CGPoint(x: 512, y: 860), end: CGPoint(x: 512, y: 148))
            ctx.restoreGState()

            if config.showPaperTab {
                drawInnerSheet(ctx)
            }

            if config.showShadow {
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 26, color: CGColor(gray: 0, alpha: 0.22))
                ctx.addPath(front)
                ctx.setFillColor(CGColor(gray: 0, alpha: 0.01))
                ctx.fillPath()
                ctx.restoreGState()
            }

            ctx.saveGState()
            ctx.addPath(front)
            ctx.clip()
            drawGrad(ctx, colors: [frontTintTop, frontTintBottom], start: CGPoint(x: 512, y: 716), end: CGPoint(x: 512, y: 148))
            drawGrad(
                ctx,
                colors: [CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.28), CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0)],
                start: CGPoint(x: 512, y: 716),
                end: CGPoint(x: 512, y: 690)
            )
            ctx.restoreGState()

            // Centered badge cutout
            let badgeSize = 568 * max(0.32, min(0.84, config.badgeScale))
            let badgeRect = CGRect(x: 512 - badgeSize / 2, y: 432 - badgeSize / 2, width: badgeSize, height: badgeSize)
            let cr = (badgeSize / 2) * min(1, max(0, config.cornerRadiusRatio * 2))
            let badgePath = CGPath(roundedRect: badgeRect, cornerWidth: cr, cornerHeight: cr, transform: nil)

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: CGColor(gray: 0, alpha: 0.28))
            ctx.addPath(badgePath)
            ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.94))
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(badgePath)
            ctx.clip()
            drawTransformedImage(ctx, image: source, targetRect: badgeRect, config: config, aspectFill: true)
            if config.showVignette {
                drawVignette(ctx, in: badgeRect)
            }
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(badgePath)
            ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.48))
            ctx.setLineWidth(4.0)
            ctx.strokePath()
            ctx.restoreGState()

        case .standalone:
            let canvasRect = CGRect(x: 68, y: 68, width: 888, height: 888)
            let cr = (canvasRect.width / 2) * min(1, max(0, config.cornerRadiusRatio * 2))
            let maskPath = CGPath(roundedRect: canvasRect, cornerWidth: cr, cornerHeight: cr, transform: nil)

            if config.showShadow {
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 36, color: CGColor(gray: 0, alpha: 0.26))
                ctx.addPath(maskPath)
                ctx.setFillColor(CGColor(gray: 0, alpha: 0.01))
                ctx.fillPath()
                ctx.restoreGState()
            }

            ctx.saveGState()
            if cr > 0 {
                ctx.addPath(maskPath)
                ctx.clip()
            }
            drawTransformedImage(ctx, image: source, targetRect: canvasRect, config: config, aspectFill: false)
            if config.showVignette {
                drawVignette(ctx, in: canvasRect)
            }
            ctx.restoreGState()
        }

        ctx.restoreGState()
        guard let output = ctx.makeImage() else {
            throw FolderMintError.corruptImage("render")
        }
        return output
    }

    // MARK: - Composition Geometry Helpers

    private struct SRGB {
        let r: CGFloat; let g: CGFloat; let b: CGFloat
        var cg: CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: 1.0) }
        func blended(lightFactor: CGFloat) -> CGColor {
            CGColor(srgbRed: r + (1 - r) * lightFactor, green: g + (1 - g) * lightFactor, blue: b + (1 - b) * lightFactor, alpha: 1.0)
        }
        func blended(darkFactor: CGFloat) -> CGColor {
            CGColor(srgbRed: r * (1 - darkFactor), green: g * (1 - darkFactor), blue: b * (1 - darkFactor), alpha: 1.0)
        }
    }

    private static func folderColor(from hex: UInt32) -> SRGB {
        SRGB(
            r: CGFloat((hex >> 16) & 0xFF) / 255.0,
            g: CGFloat((hex >> 8) & 0xFF) / 255.0,
            b: CGFloat(hex & 0xFF) / 255.0
        )
    }

    private static func folderBackPath() -> CGPath {
        let p = CGMutablePath()
        let l: CGFloat = 74, r: CGFloat = 950, b: CGFloat = 148, bt: CGFloat = 788, tt: CGFloat = 860
        let cr: CGFloat = 58, rt: CGFloat = 48
        p.move(to: CGPoint(x: l + cr, y: b))
        p.addLine(to: CGPoint(x: r - cr, y: b))
        p.addArc(tangent1End: CGPoint(x: r, y: b), tangent2End: CGPoint(x: r, y: b + cr), radius: cr)
        p.addLine(to: CGPoint(x: r, y: bt - cr))
        p.addArc(tangent1End: CGPoint(x: r, y: bt), tangent2End: CGPoint(x: r - cr, y: bt), radius: cr)
        p.addLine(to: CGPoint(x: 476, y: bt))
        p.addCurve(to: CGPoint(x: 364, y: tt), control1: CGPoint(x: 440, y: bt), control2: CGPoint(x: 406, y: tt))
        p.addLine(to: CGPoint(x: l + rt, y: tt))
        p.addArc(tangent1End: CGPoint(x: l, y: tt), tangent2End: CGPoint(x: l, y: tt - rt), radius: rt)
        p.addLine(to: CGPoint(x: l, y: b + cr))
        p.addArc(tangent1End: CGPoint(x: l, y: b), tangent2End: CGPoint(x: l + cr, y: b), radius: cr)
        p.closeSubpath()
        return p
    }

    private static func folderFrontPath() -> CGPath {
        CGPath(roundedRect: CGRect(x: 74, y: 148, width: 876, height: 568), cornerWidth: 58, cornerHeight: 58, transform: nil)
    }

    private static func drawShadow(_ ctx: CGContext, path: CGPath) {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -26), blur: 52, color: CGColor(gray: 0, alpha: 0.24))
        ctx.addPath(path)
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.01))
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawInnerSheet(_ ctx: CGContext) {
        let rect = CGRect(x: 118, y: 636, width: 788, height: 116)
        let path = CGPath(roundedRect: rect, cornerWidth: 26, cornerHeight: 26, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 16, color: CGColor(gray: 0, alpha: 0.14))
        ctx.addPath(path)
        ctx.setFillColor(CGColor(srgbRed: 0.98, green: 0.98, blue: 0.99, alpha: 1))
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawGrad(_ ctx: CGContext, colors: [CGColor], start: CGPoint, end: CGPoint) {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let grad = CGGradient(colorsSpace: cs, colors: colors as CFArray, locations: [0, 1]) else { return }
        ctx.drawLinearGradient(grad, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }

    private static func drawVignette(_ ctx: CGContext, in rect: CGRect) {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let colors = [CGColor(gray: 0, alpha: 0), CGColor(gray: 0, alpha: 0.34)] as CFArray
        guard let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0.4, 1.0]) else { return }
        let center = CGPoint(x: rect.midX, y: rect.midY)
        ctx.drawRadialGradient(
            grad,
            startCenter: center,
            startRadius: min(rect.width, rect.height) * 0.25,
            endCenter: center,
            endRadius: max(rect.width, rect.height) * 0.72,
            options: [.drawsAfterEndLocation]
        )
    }

    private static func drawTransformedImage(
        _ ctx: CGContext,
        image: CGImage,
        targetRect: CGRect,
        config: CustomImageEditConfig,
        aspectFill: Bool
    ) {
        let iw = CGFloat(image.width)
        let ih = CGFloat(image.height)
        guard iw > 0, ih > 0 else { return }

        let baseScale = aspectFill
            ? max(targetRect.width / iw, targetRect.height / ih)
            : min(targetRect.width / iw, targetRect.height / ih)
        let drawW = iw * baseScale * config.scale
        let drawH = ih * baseScale * config.scale

        let centerX = targetRect.midX + config.offsetX * targetRect.width
        // CG y-axis points up, whereas SwiftUI drag offsetY points down, so negate Y here.
        let centerY = targetRect.midY - config.offsetY * targetRect.height

        ctx.saveGState()
        ctx.translateBy(x: centerX, y: centerY)
        ctx.rotate(by: CGFloat(-config.rotationDegrees * .pi / 180.0))
        ctx.draw(image, in: CGRect(x: -drawW / 2, y: -drawH / 2, width: drawW, height: drawH))
        ctx.restoreGState()
    }
}
