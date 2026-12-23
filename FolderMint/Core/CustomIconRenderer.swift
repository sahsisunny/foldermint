import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum CustomTextureStyle: String, CaseIterable, Identifiable, Sendable {
    case smooth = "Smooth"
    case leather = "Leather"
    case denim = "Denim"
    case carbon = "Carbon"

    var id: String { rawValue }
}

enum CustomMonogramFont: String, CaseIterable, Identifiable, Sendable {
    case rounded = "Rounded"
    case mono = "Mono"
    case serif = "Serif"

    var id: String { rawValue }
}

struct CustomFolderSpec: Sendable {
    var kind: CustomIconKind = .symbol
    var texture: CustomTextureStyle = .smooth
    var primaryColorHex: UInt32 = 0x4F46E5
    var secondaryColorHex: UInt32 = 0x0EA5E9
    var useGradient: Bool = true
    var accentColorHex: UInt32 = 0xFFFFFF
    var showPaperTab: Bool = true
    var showShadow: Bool = true
    var showMedallion: Bool = true
    var showVignette: Bool = false

    // Center artwork settings
    var symbolName: String = "sparkles"
    var emojiText: String = "🚀"
    var monogramText: String = "APP"
    var monogramFont: CustomMonogramFont = .rounded

    // Transform shared by symbol / emoji / monogram / image
    var scale: CGFloat = 1.0
    var offsetX: CGFloat = 0
    var offsetY: CGFloat = 0
    var rotationDegrees: Double = 0

    // Image mode settings
    var imageMode: CustomImageFitMode = .folderMask
    var cornerRadiusRatio: CGFloat = 0.24
    var badgeScale: CGFloat = 0.56

    mutating func resetTransform() {
        scale = kind == .image && imageMode == .folderMask ? 1.05 : 1.0
        offsetX = 0
        offsetY = 0
        rotationDegrees = 0
    }
}

enum CustomIconRenderer {
    static func saveCustomFolderPNG(
        spec: CustomFolderSpec,
        sourceImageURL: URL? = nil,
        outputDirectory: URL,
        preferredName: String
    ) throws -> ValidatedImportedImage {
        var cgSource: CGImage?
        var origW = AppConfig.targetIconPixelSize
        var origH = AppConfig.targetIconPixelSize

        if spec.kind == .image, let url = sourceImageURL {
            let ext = url.pathExtension.lowercased()
            guard ImageProcessor.supportedExtensions.contains(ext) else {
                throw FolderMintError.unsupportedImageFormat(ext)
            }
            guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
                  let typeID = CGImageSourceGetType(source) as String?,
                  let utType = UTType(typeID),
                  ImageProcessor.supportedTypes.contains(where: { utType.conforms(to: $0) }),
                  let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                  let w = props[kCGImagePropertyPixelWidth] as? Int,
                  let h = props[kCGImagePropertyPixelHeight] as? Int,
                  w > 0, h > 0 else {
                throw FolderMintError.corruptImage(url.lastPathComponent)
            }
            origW = w
            origH = h
            let maxThumb = min(AppConfig.targetIconPixelSize * 2, max(w, h))
            let opts: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: maxThumb,
            ]
            guard let decoded = CGImageSourceCreateThumbnailAtIndex(source, 0, opts as CFDictionary) else {
                throw FolderMintError.corruptImage(url.lastPathComponent)
            }
            cgSource = decoded
        }

        let image = try render(spec: spec, sourceImage: cgSource, canvasSize: AppConfig.targetIconPixelSize)
        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        let destURL = outputDirectory.appendingPathComponent("\(UUID().uuidString).png")
        try ImageProcessor().writePNG(image, to: destURL)

        let clean = preferredName.trimmingCharacters(in: .whitespacesAndNewlines)
        return ValidatedImportedImage(
            savedURL: destURL,
            displayName: clean.isEmpty ? "Custom \(spec.kind.title)" : clean,
            originalWidth: origW,
            originalHeight: origH
        )
    }

    static func render(
        spec: CustomFolderSpec,
        sourceImage: CGImage? = nil,
        canvasSize: Int = 1024
    ) throws -> CGImage {
        if spec.kind == .image, let sourceImage {
            var imgCfg = CustomImageEditConfig()
            imgCfg.mode = spec.imageMode
            imgCfg.scale = spec.scale
            imgCfg.offsetX = spec.offsetX
            imgCfg.offsetY = spec.offsetY
            imgCfg.rotationDegrees = spec.rotationDegrees
            imgCfg.cornerRadiusRatio = spec.cornerRadiusRatio
            imgCfg.badgeScale = spec.badgeScale
            imgCfg.folderTintHex = spec.primaryColorHex
            imgCfg.showVignette = spec.showVignette
            imgCfg.showShadow = spec.showShadow
            imgCfg.showPaperTab = spec.showPaperTab
            return try ImageProcessor.renderCompositionCGImage(source: sourceImage, config: imgCfg, canvasSize: canvasSize)
        }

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
        ctx.clear(CGRect(x: 0, y: 0, width: canvasSize, height: canvasSize))

        let factor = CGFloat(canvasSize) / 1024.0
        ctx.saveGState()
        ctx.scaleBy(x: factor, y: factor)

        let back = folderBackPath()
        let front = folderFrontPath()
        let c1 = rgba(spec.primaryColorHex)
        let c2 = spec.useGradient ? rgba(spec.secondaryColorHex) : blend(c1, to: (0, 0, 0), t: 0.22)
        let backTop = blend(c1, to: (0, 0, 0), t: 0.16)
        let backBottom = blend(c2, to: (0, 0, 0), t: 0.28)

        if spec.showShadow {
            drawAmbientShadow(ctx, path: back)
        }

        // Back shell
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGrad(ctx, startColor: backTop, endColor: backBottom, start: CGPoint(x: 120, y: 860), end: CGPoint(x: 920, y: 148))
        drawTexture(ctx, style: spec.texture, rect: CGRect(x: 74, y: 148, width: 876, height: 712))
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(back)
        ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.28))
        ctx.setLineWidth(2)
        ctx.strokePath()
        ctx.restoreGState()

        if spec.showPaperTab {
            drawPaperSheet(ctx)
        }

        // Front shell
        if spec.showShadow {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: CGColor(gray: 0, alpha: 0.24))
            ctx.addPath(front)
            ctx.setFillColor(CGColor(gray: 0, alpha: 0.01))
            ctx.fillPath()
            ctx.restoreGState()
        }

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGrad(ctx, startColor: c1, endColor: c2, start: CGPoint(x: 100, y: 716), end: CGPoint(x: 920, y: 148))
        drawTexture(ctx, style: spec.texture, rect: CGRect(x: 74, y: 148, width: 876, height: 568))

        // Subtle luminous top sheen
        let csRGB = CGColorSpace(name: CGColorSpace.sRGB)!
        if let sheen = CGGradient(
            colorsSpace: csRGB,
            colors: [CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.24), CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0)] as CFArray,
            locations: [0, 1]
        ) {
            ctx.drawRadialGradient(
                sheen,
                startCenter: CGPoint(x: 290, y: 650),
                startRadius: 0,
                endCenter: CGPoint(x: 290, y: 650),
                endRadius: 480,
                options: [.drawsAfterEndLocation]
            )
        }

        // Top specular rim + vignette
        drawLinearGrad(
            ctx,
            startColor: (1, 1, 1, 0.42),
            endColor: (1, 1, 1, 0),
            start: CGPoint(x: 512, y: 716),
            end: CGPoint(x: 512, y: 690)
        )
        if spec.showVignette {
            if let vig = CGGradient(
                colorsSpace: csRGB,
                colors: [CGColor(gray: 0, alpha: 0), CGColor(gray: 0, alpha: 0.34)] as CFArray,
                locations: [0.38, 1.0]
            ) {
                ctx.drawRadialGradient(
                    vig,
                    startCenter: CGPoint(x: 512, y: 432),
                    startRadius: 150,
                    endCenter: CGPoint(x: 512, y: 432),
                    endRadius: 520,
                    options: [.drawsAfterEndLocation]
                )
            }
        }

        // Optional stitched edge for leather/denim textures
        if spec.texture == .leather || spec.texture == .denim {
            let stitchRect = CGRect(x: 102, y: 176, width: 820, height: 512)
            let stitchPath = CGPath(roundedRect: stitchRect, cornerWidth: 38, cornerHeight: 38, transform: nil)
            let threadColor = spec.texture == .denim
                ? CGColor(srgbRed: 0.91, green: 0.72, blue: 0.35, alpha: 0.88)
                : CGColor(srgbRed: 0.95, green: 0.90, blue: 0.80, alpha: 0.76)
            ctx.saveGState()
            ctx.addPath(stitchPath)
            ctx.setStrokeColor(threadColor)
            ctx.setLineWidth(4.5)
            ctx.setLineCap(.round)
            ctx.setLineDash(phase: 0, lengths: [14, 11])
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Center artwork (clipped neatly inside front face)
        let centerX = 512 + spec.offsetX * 560
        let centerY = 428 - spec.offsetY * 420

        ctx.saveGState()
        ctx.translateBy(x: centerX, y: centerY)
        ctx.rotate(by: CGFloat(-spec.rotationDegrees * .pi / 180.0))

        switch spec.kind {
        case .symbol:
            if spec.showMedallion {
                let r: CGFloat = 148 * max(0.65, min(1.35, spec.scale))
                drawMedallion(ctx, radius: r)
            }
            drawSFSymbol(
                ctx,
                name: spec.symbolName,
                size: (spec.showMedallion ? 168 : 246) * spec.scale,
                colorHex: spec.accentColorHex
            )

        case .emoji:
            if spec.showMedallion {
                let r: CGFloat = 148 * max(0.65, min(1.35, spec.scale))
                drawMedallion(ctx, radius: r)
            }
            let glyph = spec.emojiText.trimmingCharacters(in: .whitespacesAndNewlines)
            let text = glyph.isEmpty ? "✨" : String(glyph.prefix(2))
            drawTextCentered(
                ctx,
                text: text,
                font: NSFont.systemFont(ofSize: 228 * spec.scale),
                color: nil
            )

        case .monogram:
            if spec.showMedallion {
                let r: CGFloat = 160 * max(0.65, min(1.35, spec.scale))
                drawMedallion(ctx, radius: r)
            }
            let raw = spec.monogramText.trimmingCharacters(in: .whitespacesAndNewlines)
            let label = raw.isEmpty ? "FS" : String(raw.prefix(5))
            let baseSize: CGFloat = label.count <= 2 ? 190 : (label.count == 3 ? 138 : (label.count == 4 ? 112 : 92))
            let nsFont: NSFont = {
                let size = baseSize * spec.scale
                switch spec.monogramFont {
                case .rounded:
                    let base = NSFont.systemFont(ofSize: size, weight: .bold)
                    if let desc = base.fontDescriptor.withDesign(.rounded) {
                        return NSFont(descriptor: desc, size: size) ?? base
                    }
                    return base
                case .mono:
                    return NSFont.monospacedSystemFont(ofSize: size * 0.92, weight: .bold)
                case .serif:
                    let base = NSFont.systemFont(ofSize: size, weight: .bold)
                    if let desc = base.fontDescriptor.withDesign(.serif) {
                        return NSFont(descriptor: desc, size: size) ?? base
                    }
                    return base
                }
            }()
            let acc = rgba(spec.accentColorHex)
            drawTextCentered(
                ctx,
                text: label,
                font: nsFont,
                color: NSColor(srgbRed: acc.0, green: acc.1, blue: acc.2, alpha: 0.96)
            )

        case .color:
            // Pure minimal horizontal rule accent for clean color/gradient folders.
            let pill = CGRect(x: -54 * spec.scale, y: -214, width: 108 * spec.scale, height: 10)
            let pPath = CGPath(roundedRect: pill, cornerWidth: 5, cornerHeight: 5, transform: nil)
            let acc = rgba(spec.accentColorHex)
            ctx.addPath(pPath)
            ctx.setFillColor(CGColor(srgbRed: acc.0, green: acc.1, blue: acc.2, alpha: 0.36))
            ctx.fillPath()

        case .image:
            break
        }

        ctx.restoreGState()
        ctx.restoreGState()

        // Crisp front rim border
        ctx.saveGState()
        ctx.addPath(front)
        ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.30))
        ctx.setLineWidth(2.5)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.restoreGState()
        guard let output = ctx.makeImage() else {
            throw FolderMintError.corruptImage("render")
        }
        return output
    }

    // MARK: - Private Drawing Helpers

    private typealias RGBA = (CGFloat, CGFloat, CGFloat, CGFloat)

    private static func rgba(_ hex: UInt32, alpha: CGFloat = 1.0) -> RGBA {
        (
            CGFloat((hex >> 16) & 0xFF) / 255.0,
            CGFloat((hex >> 8) & 0xFF) / 255.0,
            CGFloat(hex & 0xFF) / 255.0,
            alpha
        )
    }

    private static func blend(_ a: RGBA, to b: (CGFloat, CGFloat, CGFloat), t: CGFloat) -> RGBA {
        (a.0 + (b.0 - a.0) * t, a.1 + (b.1 - a.1) * t, a.2 + (b.2 - a.2) * t, a.3)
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

    private static func drawAmbientShadow(_ ctx: CGContext, path: CGPath) {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -26), blur: 52, color: CGColor(gray: 0, alpha: 0.24))
        ctx.addPath(path)
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.01))
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawPaperSheet(_ ctx: CGContext) {
        let rect = CGRect(x: 118, y: 636, width: 788, height: 116)
        let path = CGPath(roundedRect: rect, cornerWidth: 26, cornerHeight: 26, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 16, color: CGColor(gray: 0, alpha: 0.14))
        ctx.addPath(path)
        ctx.setFillColor(CGColor(srgbRed: 0.98, green: 0.98, blue: 0.99, alpha: 1))
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawLinearGrad(_ ctx: CGContext, startColor: RGBA, endColor: RGBA, start: CGPoint, end: CGPoint) {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let c1 = CGColor(srgbRed: startColor.0, green: startColor.1, blue: startColor.2, alpha: startColor.3)
        let c2 = CGColor(srgbRed: endColor.0, green: endColor.1, blue: endColor.2, alpha: endColor.3)
        guard let grad = CGGradient(colorsSpace: cs, colors: [c1, c2] as CFArray, locations: [0, 1]) else { return }
        ctx.drawLinearGradient(grad, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }

    private static func drawMedallion(_ ctx: CGContext, radius: CGFloat) {
        let rect = CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)
        ctx.saveGState()
        ctx.addEllipse(in: rect)
        ctx.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.12))
        ctx.fillPath()
        ctx.addEllipse(in: rect)
        ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.14))
        ctx.fillPath()
        ctx.addEllipse(in: rect)
        ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.34))
        ctx.setLineWidth(3.5)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawTexture(_ ctx: CGContext, style: CustomTextureStyle, rect: CGRect) {
        switch style {
        case .smooth:
            return
        case .leather:
            ctx.saveGState()
            var s: UInt64 = 424242
            var y = rect.minY
            while y < rect.maxY {
                var x = rect.minX
                while x < rect.maxX {
                    s = s &* 6364136223846793005 &+ 1442695040888963407
                    let ox = CGFloat((s >> 40) % 10) - 5
                    let oy = CGFloat((s >> 48) % 10) - 5
                    let bright = ((s >> 36) & 1) == 0
                    ctx.addEllipse(in: CGRect(x: x + ox, y: y + oy, width: 10, height: 8))
                    ctx.setFillColor(CGColor(gray: bright ? 1 : 0, alpha: bright ? 0.05 : 0.075))
                    ctx.fillPath()
                    x += 22
                }
                y += 22
            }
            ctx.restoreGState()
        case .denim:
            ctx.saveGState()
            ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.085))
            ctx.setLineWidth(2.0)
            var d: CGFloat = -rect.height
            while d < rect.width + rect.height {
                ctx.move(to: CGPoint(x: rect.minX + d, y: rect.minY))
                ctx.addLine(to: CGPoint(x: rect.minX + d - rect.height, y: rect.maxY))
                d += 9
            }
            ctx.strokePath()
            ctx.restoreGState()
        case .carbon:
            ctx.saveGState()
            let cell: CGFloat = 16
            var row = 0
            var y = rect.minY
            while y < rect.maxY {
                var col = 0
                var x = rect.minX
                while x < rect.maxX {
                    let bright = (row + col) % 2 == 0
                    ctx.setFillColor(CGColor(gray: bright ? 1 : 0, alpha: bright ? 0.065 : 0.11))
                    ctx.fill(CGRect(x: x, y: y, width: cell - 1, height: cell - 1))
                    x += cell
                    col += 1
                }
                y += cell
                row += 1
            }
            ctx.restoreGState()
        }
    }

    private static func drawSFSymbol(_ ctx: CGContext, name: String, size: CGFloat, colorHex: UInt32) {
        let cfg = NSImage.SymbolConfiguration(pointSize: size, weight: .semibold)
        guard let sym = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(cfg) else {
            return
        }
        let maxDim = max(sym.size.width, sym.size.height)
        let ratio = maxDim > 0 ? size / maxDim : 1
        let w = sym.size.width * ratio
        let h = sym.size.height * ratio
        let img = NSImage(size: NSSize(width: w, height: h))
        let acc = rgba(colorHex)
        img.lockFocus()
        let r = NSRect(origin: .zero, size: NSSize(width: w, height: h))
        sym.draw(in: r, from: .zero, operation: .sourceOver, fraction: 1.0)
        NSColor(srgbRed: acc.0, green: acc.1, blue: acc.2, alpha: 0.96).set()
        r.fill(using: .sourceAtop)
        img.unlockFocus()
        var proposed = CGRect(origin: .zero, size: CGSize(width: w, height: h))
        if let cg = img.cgImage(forProposedRect: &proposed, context: nil, hints: nil) {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 16, color: CGColor(gray: 0, alpha: 0.24))
            ctx.draw(cg, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
            ctx.restoreGState()
        }
    }

    private static func drawTextCentered(_ ctx: CGContext, text: String, font: NSFont, color: NSColor?) {
        var attrs: [NSAttributedString.Key: Any] = [.font: font]
        if let color {
            attrs[.foregroundColor] = color
        }
        let attrStr = NSAttributedString(string: text, attributes: attrs)
        let strSize = attrStr.size()
        let graphics = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = graphics
        ctx.saveGState()
        if color != nil {
            ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 14, color: CGColor(gray: 0, alpha: 0.26))
        }
        attrStr.draw(at: NSPoint(x: -strSize.width / 2, y: -strSize.height / 2 + font.descender * 0.08))
        ctx.restoreGState()
        NSGraphicsContext.restoreGraphicsState()
    }
}
