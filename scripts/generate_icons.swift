#!/usr/bin/env swift

import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// MARK: - Output Setup

let scriptURL = URL(fileURLWithPath: CommandLine.arguments[0]).standardized
let rootDir = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let resourcesDir = rootDir.appendingPathComponent("FolderMint/Resources")
let iconPacksDir = resourcesDir.appendingPathComponent("IconPacks")
let coversDir = iconPacksDir.appendingPathComponent("Covers")
let assetsDir = resourcesDir.appendingPathComponent("Assets.xcassets")
let appIconDir = assetsDir.appendingPathComponent("AppIcon.appiconset")
let fm = FileManager.default

func ensureDir(_ url: URL) throws {
    try fm.createDirectory(at: url, withIntermediateDirectories: true)
}

func savePNG(_ image: CGImage, to url: URL) throws {
    try ensureDir(url.deletingLastPathComponent())
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "ArtGen", code: 1, userInfo: [NSLocalizedDescriptionKey: "Cannot create destination for \(url.path)"])
    }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else {
        throw NSError(domain: "ArtGen", code: 2, userInfo: [NSLocalizedDescriptionKey: "Cannot finalize \(url.path)"])
    }
}

func makeContext(size: Int) -> CGContext {
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    return ctx
}

func makeRectContext(width: Int, height: Int) -> CGContext {
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    return ctx
}

// MARK: - Color Helpers

struct RGB {
    let r: CGFloat
    let g: CGFloat
    let b: CGFloat
    let a: CGFloat

    init(_ hex: UInt32, alpha: CGFloat = 1.0) {
        self.r = CGFloat((hex >> 16) & 0xFF) / 255.0
        self.g = CGFloat((hex >> 8) & 0xFF) / 255.0
        self.b = CGFloat(hex & 0xFF) / 255.0
        self.a = alpha
    }

    init(r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat = 1.0) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }

    var cg: CGColor {
        CGColor(srgbRed: r, green: g, blue: b, alpha: a)
    }

    func alpha(_ value: CGFloat) -> RGB {
        RGB(r: r, g: g, b: b, a: value)
    }

    func blended(with other: RGB, amount: CGFloat) -> RGB {
        let t = max(0, min(1, amount))
        return RGB(
            r: r + (other.r - r) * t,
            g: g + (other.g - g) * t,
            b: b + (other.b - b) * t,
            a: a + (other.a - a) * t
        )
    }

    var ns: NSColor {
        NSColor(srgbRed: r, green: g, blue: b, alpha: a)
    }
}

func drawLinearGradient(_ ctx: CGContext, colors: [RGB], locations: [CGFloat]? = nil, start: CGPoint, end: CGPoint) {
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let locs = locations ?? (0..<colors.count).map { CGFloat($0) / CGFloat(max(1, colors.count - 1)) }
    guard let grad = CGGradient(colorsSpace: cs, colors: colors.map(\.cg) as CFArray, locations: locs) else { return }
    ctx.drawLinearGradient(grad, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

func drawRadialGradient(_ ctx: CGContext, colors: [RGB], center: CGPoint, radius: CGFloat, endCenter: CGPoint? = nil) {
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let locs = (0..<colors.count).map { CGFloat($0) / CGFloat(max(1, colors.count - 1)) }
    guard let grad = CGGradient(colorsSpace: cs, colors: colors.map(\.cg) as CFArray, locations: locs) else { return }
    ctx.drawRadialGradient(
        grad,
        startCenter: center,
        startRadius: 0,
        endCenter: endCenter ?? center,
        endRadius: radius,
        options: [.drawsAfterEndLocation]
    )
}

// MARK: - Folder Silhouette Geometry (1024x1024, y=0 bottom)

let S: CGFloat = 1024
let folderLeft: CGFloat = 74
let folderRight: CGFloat = 950
let folderBottom: CGFloat = 148
let folderBackTop: CGFloat = 788
let folderFrontTop: CGFloat = 716
let tabEndTopX: CGFloat = 382
let tabCurveEndX: CGFloat = 456
let tabSlopeBottomY: CGFloat = 788
let tabTopY: CGFloat = 860

func folderBackPath() -> CGPath {
    let p = CGMutablePath()
    let r: CGFloat = 58
    let rt: CGFloat = 48

    // Start bottom-left corner
    p.move(to: CGPoint(x: folderLeft + r, y: folderBottom))
    p.addLine(to: CGPoint(x: folderRight - r, y: folderBottom))
    p.addArc(tangent1End: CGPoint(x: folderRight, y: folderBottom), tangent2End: CGPoint(x: folderRight, y: folderBottom + r), radius: r)

    // Right edge up to back top-right
    p.addLine(to: CGPoint(x: folderRight, y: folderBackTop - r))
    p.addArc(tangent1End: CGPoint(x: folderRight, y: folderBackTop), tangent2End: CGPoint(x: folderRight - r, y: folderBackTop), radius: r)

    // Back top edge to tab slope
    p.addLine(to: CGPoint(x: tabCurveEndX + 20, y: folderBackTop))
    // Smooth S-curve transition up to tab top
    p.addCurve(
        to: CGPoint(x: tabEndTopX - 18, y: tabTopY),
        control1: CGPoint(x: tabCurveEndX - 16, y: folderBackTop),
        control2: CGPoint(x: tabEndTopX + 24, y: tabTopY)
    )

    // Tab top edge to top-left
    p.addLine(to: CGPoint(x: folderLeft + rt, y: tabTopY))
    p.addArc(tangent1End: CGPoint(x: folderLeft, y: tabTopY), tangent2End: CGPoint(x: folderLeft, y: tabTopY - rt), radius: rt)

    // Left edge down to bottom-left
    p.addLine(to: CGPoint(x: folderLeft, y: folderBottom + r))
    p.addArc(tangent1End: CGPoint(x: folderLeft, y: folderBottom), tangent2End: CGPoint(x: folderLeft + r, y: folderBottom), radius: r)
    p.closeSubpath()
    return p
}

func folderFrontPath(topY: CGFloat = folderFrontTop, insetX: CGFloat = 0) -> CGPath {
    let rect = CGRect(
        x: folderLeft + insetX,
        y: folderBottom,
        width: (folderRight - folderLeft) - insetX * 2,
        height: topY - folderBottom
    )
    return CGPath(roundedRect: rect, cornerWidth: 58, cornerHeight: 58, transform: nil)
}

func drawPaperSheet(_ ctx: CGContext, rect: CGRect, tint: RGB = RGB(0xFCFCFD), corner: CGFloat = 24) {
    ctx.saveGState()
    let path = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)
    ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 16, color: RGB(0x000000, alpha: 0.14).cg)
    ctx.addPath(path)
    ctx.setFillColor(tint.cg)
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    drawLinearGradient(
        ctx,
        colors: [RGB(0xFFFFFF, alpha: 0.95), tint.blended(with: RGB(0xD8DCE4), amount: 0.18)],
        start: CGPoint(x: rect.midX, y: rect.maxY),
        end: CGPoint(x: rect.midX, y: rect.minY)
    )
    ctx.restoreGState()
}

func drawSFSymbol(
    _ ctx: CGContext,
    name: String,
    center: CGPoint,
    size: CGFloat,
    weight: NSFont.Weight = .medium,
    color: RGB,
    shadowColor: RGB? = nil,
    shadowOffset: CGSize = .zero,
    shadowBlur: CGFloat = 0,
    highlightColor: RGB? = nil
) {
    let cfg = NSImage.SymbolConfiguration(pointSize: size, weight: weight)
    guard let sym = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(cfg) else {
        print("WARNING: missing SF Symbol '\(name)'")
        return
    }
    let repSize = sym.size
    let maxDim = max(repSize.width, repSize.height)
    let scale = maxDim > 0 ? size / maxDim : 1.0
    let w = repSize.width * scale
    let h = repSize.height * scale
    let drawRect = CGRect(x: center.x - w / 2, y: center.y - h / 2, width: w, height: h)

    func renderTinted(_ tint: RGB) -> CGImage? {
        let img = NSImage(size: NSSize(width: w, height: h))
        img.lockFocus()
        let r = NSRect(origin: .zero, size: NSSize(width: w, height: h))
        sym.draw(in: r, from: .zero, operation: .sourceOver, fraction: 1.0)
        tint.ns.set()
        r.fill(using: .sourceAtop)
        img.unlockFocus()
        var rect = CGRect(origin: .zero, size: CGSize(width: w, height: h))
        return img.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }

    if let hi = highlightColor, let hiCG = renderTinted(hi) {
        ctx.saveGState()
        ctx.draw(hiCG, in: drawRect.offsetBy(dx: 0, dy: -2.5))
        ctx.restoreGState()
    }

    if let mainCG = renderTinted(color) {
        ctx.saveGState()
        if let sc = shadowColor {
            ctx.setShadow(offset: shadowOffset, blur: shadowBlur, color: sc.cg)
        }
        ctx.draw(mainCG, in: drawRect)
        ctx.restoreGState()
    }
}

func addSubtleNoise(_ ctx: CGContext, rect: CGRect, opacity: CGFloat, seed: UInt64) {
    let tileSize = 192
    var data = [UInt8](repeating: 0, count: tileSize * tileSize * 4)
    var state = seed &+ 0x9E3779B97F4A7C15
    for i in 0..<(tileSize * tileSize) {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        let v = UInt8((state >> 56) & 0xFF)
        let idx = i * 4
        data[idx] = v
        data[idx + 1] = v
        data[idx + 2] = v
        data[idx + 3] = 255
    }
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    guard let provider = CGDataProvider(data: Data(data) as CFData),
          let noiseImg = CGImage(
            width: tileSize,
            height: tileSize,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: tileSize * 4,
            space: cs,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
          ) else { return }

    ctx.saveGState()
    ctx.setAlpha(opacity)
    ctx.setBlendMode(.softLight)
    var y = rect.minY
    while y < rect.maxY {
        var x = rect.minX
        while x < rect.maxX {
            ctx.draw(noiseImg, in: CGRect(x: x, y: y, width: CGFloat(tileSize), height: CGFloat(tileSize)))
            x += CGFloat(tileSize)
        }
        y += CGFloat(tileSize)
    }
    ctx.restoreGState()
}

func drawAmbientFolderShadow(_ ctx: CGContext) {
    let back = folderBackPath()
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -26), blur: 52, color: RGB(0x000000, alpha: 0.24).cg)
    ctx.addPath(back)
    ctx.setFillColor(RGB(0x000000, alpha: 0.01).cg)
    ctx.fillPath()
    ctx.restoreGState()

    // Soft grounding shadow ellipse
    ctx.saveGState()
    let shadowRect = CGRect(x: 112, y: 98, width: 800, height: 86)
    ctx.addEllipse(in: shadowRect)
    ctx.clip()
    drawRadialGradient(
        ctx,
        colors: [RGB(0x000000, alpha: 0.26), RGB(0x000000, alpha: 0.0)],
        center: CGPoint(x: 512, y: 141),
        radius: 380
    )
    ctx.restoreGState()
}

func drawFrontLipHighlights(_ ctx: CGContext, path: CGPath, topHighlightAlpha: CGFloat = 0.45, borderAlpha: CGFloat = 0.14) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()

    // Crisp inner top edge specular line
    let rimRect = CGRect(x: folderLeft, y: folderFrontTop - 22, width: folderRight - folderLeft, height: 22)
    drawLinearGradient(
        ctx,
        colors: [RGB(0xFFFFFF, alpha: topHighlightAlpha), RGB(0xFFFFFF, alpha: 0.0)],
        start: CGPoint(x: 512, y: rimRect.maxY),
        end: CGPoint(x: 512, y: rimRect.minY)
    )

    // Subtle bottom inner crease shading
    drawLinearGradient(
        ctx,
        colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.12)],
        start: CGPoint(x: 512, y: folderBottom + 44),
        end: CGPoint(x: 512, y: folderBottom)
    )
    ctx.restoreGState()

    // Delicate outer rim stroke
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: borderAlpha).cg)
    ctx.setLineWidth(2.5)
    ctx.strokePath()
    ctx.restoreGState()
}

func drawBackLipRim(_ ctx: CGContext, path: CGPath, alpha: CGFloat = 0.28) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: alpha).cg)
    ctx.setLineWidth(2.0)
    ctx.strokePath()
    ctx.restoreGState()
}

func drawFrontDropShadow(_ ctx: CGContext, front: CGPath) {
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: RGB(0x000000, alpha: 0.22).cg)
    ctx.addPath(front)
    ctx.setFillColor(RGB(0x000000, alpha: 0.01).cg)
    ctx.fillPath()
    ctx.restoreGState()
}

// MARK: - Catalog Types

struct IconSpec: Codable {
    let id: String
    let name: String
    let category: String
    let packID: String
    let imagePath: String
    let isPaid: Bool
}

struct PackSpec: Codable {
    let id: String
    let name: String
    let description: String
    let coverImagePath: String
    let isPaid: Bool
    let sortOrder: Int
}

struct CatalogManifest: Codable {
    let version: Int
    let packs: [PackSpec]
    let icons: [IconSpec]
}

// MARK: - Minimal Pack Renderer (10 Free)

struct MinimalTheme {
    let id: String
    let name: String
    let backTop: UInt32
    let backBottom: UInt32
    let frontTop: UInt32
    let frontBottom: UInt32
    let symbol: String?
    let symbolColor: UInt32
    let symbolHighlight: UInt32
    let symbolHighlightAlpha: CGFloat
    let rimAlpha: CGFloat
    let paperTint: UInt32
    let isLight: Bool
}

let minimalThemes: [MinimalTheme] = [
    MinimalTheme(id: "minimal-slate", name: "Slate", backTop: 0x3A3F47, backBottom: 0x262A30, frontTop: 0x4E555F, frontBottom: 0x32373E, symbol: nil, symbolColor: 0xFFFFFF, symbolHighlight: 0xFFFFFF, symbolHighlightAlpha: 0.14, rimAlpha: 0.22, paperTint: 0xECEFF3, isLight: false),
    MinimalTheme(id: "minimal-paper", name: "Paper", backTop: 0xDDE1E7, backBottom: 0xC8CDD6, frontTop: 0xF5F6F8, frontBottom: 0xE2E5EB, symbol: nil, symbolColor: 0x525866, symbolHighlight: 0xFFFFFF, symbolHighlightAlpha: 0.85, rimAlpha: 0.65, paperTint: 0xFFFFFF, isLight: true),
    MinimalTheme(id: "minimal-sandstone", name: "Sandstone", backTop: 0xC7B8A5, backBottom: 0xAE9D89, frontTop: 0xE2D6C7, frontBottom: 0xCBBBA7, symbol: nil, symbolColor: 0x625243, symbolHighlight: 0xFFFFFF, symbolHighlightAlpha: 0.55, rimAlpha: 0.50, paperTint: 0xFAF6F0, isLight: true),
    MinimalTheme(id: "minimal-sage", name: "Sage", backTop: 0x8EA395, backBottom: 0x738A7B, frontTop: 0xAFC2B5, frontBottom: 0x8DA495, symbol: nil, symbolColor: 0x2E4035, symbolHighlight: 0xFFFFFF, symbolHighlightAlpha: 0.45, rimAlpha: 0.46, paperTint: 0xF3F7F4, isLight: true),
    MinimalTheme(id: "minimal-code", name: "Code", backTop: 0x313842, backBottom: 0x20252C, frontTop: 0x434B58, frontBottom: 0x2A3038, symbol: "chevron.left.forwardslash.chevron.right", symbolColor: 0xDCE3ED, symbolHighlight: 0x000000, symbolHighlightAlpha: 0.35, rimAlpha: 0.26, paperTint: 0xE9EEF4, isLight: false),
    MinimalTheme(id: "minimal-terminal", name: "Terminal", backTop: 0x23252A, backBottom: 0x16171B, frontTop: 0x30333A, frontBottom: 0x1D1F24, symbol: "terminal", symbolColor: 0xD2F5D0, symbolHighlight: 0x000000, symbolHighlightAlpha: 0.40, rimAlpha: 0.20, paperTint: 0xE8ECEE, isLight: false),
    MinimalTheme(id: "minimal-design", name: "Design", backTop: 0xD5CFCB, backBottom: 0xBCB4AE, frontTop: 0xECE8E4, frontBottom: 0xD6CFC9, symbol: "paintbrush.pointed", symbolColor: 0x5B524C, symbolHighlight: 0xFFFFFF, symbolHighlightAlpha: 0.72, rimAlpha: 0.60, paperTint: 0xFCFAF8, isLight: true),
    MinimalTheme(id: "minimal-documents", name: "Documents", backTop: 0x8E9BAE, backBottom: 0x738196, frontTop: 0xB3BECE, frontBottom: 0x8F9DB2, symbol: "doc.text", symbolColor: 0x344256, symbolHighlight: 0xFFFFFF, symbolHighlightAlpha: 0.55, rimAlpha: 0.50, paperTint: 0xF5F7FA, isLight: true),
    MinimalTheme(id: "minimal-archive", name: "Archive", backTop: 0x7D736B, backBottom: 0x615851, frontTop: 0x9C9289, frontBottom: 0x7D736A, symbol: "archivebox", symbolColor: 0xF1ECE7, symbolHighlight: 0x000000, symbolHighlightAlpha: 0.22, rimAlpha: 0.34, paperTint: 0xF6F2EE, isLight: false),
    MinimalTheme(id: "minimal-notes", name: "Notes", backTop: 0xDDD4BA, backBottom: 0xC6BC9E, frontTop: 0xF4EED9, frontBottom: 0xE0D7B9, symbol: "note.text", symbolColor: 0x6E6240, symbolHighlight: 0xFFFFFF, symbolHighlightAlpha: 0.75, rimAlpha: 0.62, paperTint: 0xFFFDF5, isLight: true),
]

func renderMinimal(_ t: MinimalTheme) -> CGImage {
    let ctx = makeContext(size: Int(S))
    let back = folderBackPath()
    let front = folderFrontPath()

    drawAmbientFolderShadow(ctx)

    // Back shell
    ctx.saveGState()
    ctx.addPath(back)
    ctx.clip()
    drawLinearGradient(
        ctx,
        colors: [RGB(t.backTop), RGB(t.backBottom)],
        start: CGPoint(x: 512, y: tabTopY),
        end: CGPoint(x: 512, y: folderBottom)
    )
    addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.045, seed: 42)
    ctx.restoreGState()
    drawBackLipRim(ctx, path: back, alpha: t.isLight ? 0.55 : 0.22)
    if t.isLight {
        ctx.saveGState()
        ctx.addPath(back)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // Inner recessed paper edge peeking out cleanly
    drawPaperSheet(ctx, rect: CGRect(x: 118, y: 636, width: 788, height: 116), tint: RGB(t.paperTint), corner: 26)

    // Front face
    drawFrontDropShadow(ctx, front: front)
    ctx.saveGState()
    ctx.addPath(front)
    ctx.clip()
    drawLinearGradient(
        ctx,
        colors: [RGB(t.frontTop), RGB(t.frontBottom)],
        start: CGPoint(x: 512, y: folderFrontTop),
        end: CGPoint(x: 512, y: folderBottom)
    )
    // Gentle soft top sheen
    drawRadialGradient(
        ctx,
        colors: [RGB(0xFFFFFF, alpha: t.isLight ? 0.26 : 0.12), RGB(0xFFFFFF, alpha: 0.0)],
        center: CGPoint(x: 340, y: 690),
        radius: 560
    )
    addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.035, seed: 1337)

    // Minimalist horizontal accent rule for blank icons
    if t.symbol == nil {
        let lineRect = CGRect(x: 146, y: 642, width: 732, height: 3)
        ctx.setFillColor(RGB(t.isLight ? 0x000000 : 0xFFFFFF, alpha: t.isLight ? 0.055 : 0.08).cg)
        ctx.addPath(CGPath(roundedRect: lineRect, cornerWidth: 1.5, cornerHeight: 1.5, transform: nil))
        ctx.fillPath()

        // Tiny subtle embossed notch line at bottom
        let dotRect = CGRect(x: 472, y: 212, width: 80, height: 8)
        ctx.setFillColor(RGB(t.isLight ? 0x000000 : 0xFFFFFF, alpha: t.isLight ? 0.07 : 0.10).cg)
        ctx.addPath(CGPath(roundedRect: dotRect, cornerWidth: 4, cornerHeight: 4, transform: nil))
        ctx.fillPath()
    }
    ctx.restoreGState()

    drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: t.isLight ? 0.65 : 0.28, borderAlpha: t.rimAlpha)
    if t.isLight {
        ctx.saveGState()
        ctx.addPath(front)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.075).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()
    }

    if let sym = t.symbol {
        drawSFSymbol(
            ctx,
            name: sym,
            center: CGPoint(x: 512, y: 422),
            size: 262,
            weight: .medium,
            color: RGB(t.symbolColor, alpha: 0.88),
            shadowColor: t.isLight ? RGB(0xFFFFFF, alpha: 0.35) : RGB(0x000000, alpha: 0.28),
            shadowOffset: CGSize(width: 0, height: t.isLight ? -2 : -4),
            shadowBlur: t.isLight ? 2 : 10,
            highlightColor: RGB(t.symbolHighlight, alpha: t.symbolHighlightAlpha)
        )
    }

    return ctx.makeImage()!
}

// MARK: - Gradient Pack Renderer (10 Paid)

struct GradientTheme {
    let id: String
    let name: String
    let backColors: [UInt32]
    let frontColors: [UInt32]
    let glowColor: UInt32
    let symbol: String
}

let gradientThemes: [GradientTheme] = [
    GradientTheme(id: "gradient-aurora", name: "Aurora", backColors: [0x1D9EA8, 0x4E46C8], frontColors: [0x3BE2CE, 0x3D8BF5, 0x8B5CF6], glowColor: 0xA8FFF4, symbol: "sparkles"),
    GradientTheme(id: "gradient-sunset", name: "Sunset", backColors: [0xE35D5B, 0x9C2781], frontColors: [0xFFB347, 0xFF5E62, 0xD43F8D], glowColor: 0xFFE29F, symbol: "sun.horizon.fill"),
    GradientTheme(id: "gradient-ocean", name: "Ocean", backColors: [0x0D3B8C, 0x0A2463], frontColors: [0x22D3EE, 0x2563EB, 0x1E3A8A], glowColor: 0xA5F3FC, symbol: "water.waves"),
    GradientTheme(id: "gradient-berry", name: "Berry", backColors: [0x881354, 0x4C0F47], frontColors: [0xFB7185, 0xE11D74, 0x7E22CE], glowColor: 0xFECDD3, symbol: "heart.fill"),
    GradientTheme(id: "gradient-citrus", name: "Citrus", backColors: [0x4B9D1E, 0xC97A0A], frontColors: [0xA3E635, 0xFACC15, 0xF97316], glowColor: 0xFEF08A, symbol: "bolt.fill"),
    GradientTheme(id: "gradient-lavender", name: "Lavender", backColors: [0x584CB8, 0x864CA8], frontColors: [0x7C8CF8, 0xA280F5, 0xDF8AC4], glowColor: 0xEDE9FE, symbol: "wand.and.stars"),
    GradientTheme(id: "gradient-emerald", name: "Emerald", backColors: [0x0B6E5C, 0x064E3B], frontColors: [0x6EE7B7, 0x10B981, 0x047857], glowColor: 0xD1FAE5, symbol: "leaf.fill"),
    GradientTheme(id: "gradient-midnight", name: "Midnight", backColors: [0x11183A, 0x090D24], frontColors: [0x3B82F6, 0x1E3A8A, 0x311B68], glowColor: 0x93C5FD, symbol: "moon.stars.fill"),
    GradientTheme(id: "gradient-peach", name: "Peach", backColors: [0xDB7B58, 0xC75B7A], frontColors: [0xFFD0A6, 0xFF9A8B, 0xF27999], glowColor: 0xFFF2E2, symbol: "camera.macro"),
    GradientTheme(id: "gradient-prism", name: "Prism", backColors: [0x475CE0, 0x8948CA], frontColors: [0x38BDF8, 0x9F7AEA, 0xEC6EA7, 0xF6B756], glowColor: 0xFFFFFF, symbol: "diamond.fill"),
]

func renderGradient(_ t: GradientTheme) -> CGImage {
    let ctx = makeContext(size: Int(S))
    let back = folderBackPath()
    let front = folderFrontPath()

    drawAmbientFolderShadow(ctx)

    // Back shell
    ctx.saveGState()
    ctx.addPath(back)
    ctx.clip()
    drawLinearGradient(
        ctx,
        colors: t.backColors.map { RGB($0) },
        start: CGPoint(x: 120, y: tabTopY),
        end: CGPoint(x: 920, y: folderBottom)
    )
    addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.04, seed: 88)
    ctx.restoreGState()
    drawBackLipRim(ctx, path: back, alpha: 0.36)

    // Crisp translucent inner card sheet
    ctx.saveGState()
    let innerRect = CGRect(x: 120, y: 632, width: 784, height: 118)
    let innerPath = CGPath(roundedRect: innerRect, cornerWidth: 26, cornerHeight: 26, transform: nil)
    ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 16, color: RGB(0x000000, alpha: 0.16).cg)
    ctx.addPath(innerPath)
    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.88).cg)
    ctx.fillPath()
    ctx.restoreGState()

    // Front face with layered mesh-like glow
    drawFrontDropShadow(ctx, front: front)
    ctx.saveGState()
    ctx.addPath(front)
    ctx.clip()
    drawLinearGradient(
        ctx,
        colors: t.frontColors.map { RGB($0) },
        start: CGPoint(x: 100, y: folderFrontTop),
        end: CGPoint(x: 920, y: folderBottom)
    )
    // Top-left luminous orb
    drawRadialGradient(
        ctx,
        colors: [RGB(t.glowColor, alpha: 0.50), RGB(t.glowColor, alpha: 0.0)],
        center: CGPoint(x: 280, y: 650),
        radius: 460
    )
    // Bottom-right subtle depth orb
    drawRadialGradient(
        ctx,
        colors: [RGB(0x000000, alpha: 0.16), RGB(0x000000, alpha: 0.0)],
        center: CGPoint(x: 840, y: 200),
        radius: 380
    )
    // Diagonal specular glass sweep
    ctx.saveGState()
    let sweep = CGMutablePath()
    sweep.move(to: CGPoint(x: 74, y: 716))
    sweep.addLine(to: CGPoint(x: 610, y: 716))
    sweep.addLine(to: CGPoint(x: 310, y: 148))
    sweep.addLine(to: CGPoint(x: 74, y: 148))
    sweep.closeSubpath()
    ctx.addPath(sweep)
    ctx.clip()
    drawLinearGradient(
        ctx,
        colors: [RGB(0xFFFFFF, alpha: 0.14), RGB(0xFFFFFF, alpha: 0.0)],
        start: CGPoint(x: 180, y: 700),
        end: CGPoint(x: 420, y: 340)
    )
    ctx.restoreGState()

    addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.032, seed: 2026)
    ctx.restoreGState()

    drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.62, borderAlpha: 0.36)

    // Embossed translucent white emblem inside a soft frosted ring
    ctx.saveGState()
    let medallion = CGRect(x: 372, y: 288, width: 280, height: 280)
    ctx.addEllipse(in: medallion)
    ctx.setFillColor(RGB(0x000000, alpha: 0.10).cg)
    ctx.fillPath()
    ctx.addEllipse(in: medallion)
    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.14).cg)
    ctx.fillPath()
    ctx.addEllipse(in: medallion)
    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.36).cg)
    ctx.setLineWidth(3.5)
    ctx.strokePath()
    ctx.restoreGState()

    drawSFSymbol(
        ctx,
        name: t.symbol,
        center: CGPoint(x: 512, y: 428),
        size: 162,
        weight: .semibold,
        color: RGB(0xFFFFFF, alpha: 0.94),
        shadowColor: RGB(0x000000, alpha: 0.22),
        shadowOffset: CGSize(width: 0, height: -5),
        shadowBlur: 14
    )

    return ctx.makeImage()!
}

// MARK: - Aesthetic Pack Renderer (10 Paid)

struct AestheticTheme {
    let id: String
    let name: String
}

let aestheticThemes: [AestheticTheme] = [
    AestheticTheme(id: "aesthetic-frosted", name: "Frosted Glass"),
    AestheticTheme(id: "aesthetic-matcha", name: "Matcha Latte"),
    AestheticTheme(id: "aesthetic-film", name: "Film Grain"),
    AestheticTheme(id: "aesthetic-vinyl", name: "Vinyl"),
    AestheticTheme(id: "aesthetic-ceramic", name: "Ceramic"),
    AestheticTheme(id: "aesthetic-twilight", name: "Twilight"),
    AestheticTheme(id: "aesthetic-blueprint", name: "Blueprint"),
    AestheticTheme(id: "aesthetic-horizon", name: "Dusk Horizon"),
    AestheticTheme(id: "aesthetic-bauhaus", name: "Bauhaus"),
    AestheticTheme(id: "aesthetic-botanical", name: "Botanical"),
]

func renderAesthetic(_ t: AestheticTheme) -> CGImage {
    let ctx = makeContext(size: Int(S))
    let back = folderBackPath()
    let front = folderFrontPath()

    drawAmbientFolderShadow(ctx)

    switch t.id {
    case "aesthetic-frosted":
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x88B8F0), RGB(0xB8C7F8), RGB(0xD3B8F2)], start: CGPoint(x: 80, y: tabTopY), end: CGPoint(x: 940, y: folderBottom))
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.58)

        drawPaperSheet(ctx, rect: CGRect(x: 122, y: 632, width: 780, height: 118), tint: RGB(0xF5F8FF), corner: 26)

        drawFrontDropShadow(ctx, front: front)
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0xEBF3FF, alpha: 0.90), RGB(0xD9E5FA, alpha: 0.84)], start: CGPoint(x: 512, y: folderFrontTop), end: CGPoint(x: 512, y: folderBottom))
        // Internal translucent orbs seen through glass
        drawRadialGradient(ctx, colors: [RGB(0x63A4FF, alpha: 0.42), RGB(0x63A4FF, alpha: 0)], center: CGPoint(x: 280, y: 310), radius: 280)
        drawRadialGradient(ctx, colors: [RGB(0xC084FC, alpha: 0.36), RGB(0xC084FC, alpha: 0)], center: CGPoint(x: 740, y: 520), radius: 290)
        drawRadialGradient(ctx, colors: [RGB(0xFFFFFF, alpha: 0.65), RGB(0xFFFFFF, alpha: 0)], center: CGPoint(x: 490, y: 650), radius: 420)
        // Frosted inner geometric rings
        for r in [110, 185, 260] as [CGFloat] {
            ctx.addEllipse(in: CGRect(x: 512 - r, y: 428 - r, width: r * 2, height: r * 2))
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.48).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
        }
        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.06, seed: 101)
        ctx.restoreGState()
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.90, borderAlpha: 0.85)
        drawSFSymbol(ctx, name: "cube.transparent", center: CGPoint(x: 512, y: 428), size: 170, weight: .light, color: RGB(0x2F4E85, alpha: 0.72), highlightColor: RGB(0xFFFFFF, alpha: 0.6))

    case "aesthetic-matcha":
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x6D8652), RGB(0x52693C)], start: CGPoint(x: 512, y: tabTopY), end: CGPoint(x: 512, y: folderBottom))
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.36)

        drawPaperSheet(ctx, rect: CGRect(x: 118, y: 632, width: 788, height: 118), tint: RGB(0xF6F2E7), corner: 26)

        drawFrontDropShadow(ctx, front: front)
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0xECE7D8), RGB(0xD8D3BD)], start: CGPoint(x: 512, y: folderFrontTop), end: CGPoint(x: 512, y: folderBottom))
        // Curved matcha cream pour wave
        let wave = CGMutablePath()
        wave.move(to: CGPoint(x: 74, y: 148))
        wave.addLine(to: CGPoint(x: 950, y: 148))
        wave.addLine(to: CGPoint(x: 950, y: 430))
        wave.addCurve(to: CGPoint(x: 74, y: 500), control1: CGPoint(x: 680, y: 540), control2: CGPoint(x: 340, y: 310))
        wave.closeSubpath()
        ctx.addPath(wave)
        drawLinearGradient(ctx, colors: [RGB(0x9CB37B), RGB(0x768E57)], start: CGPoint(x: 512, y: 520), end: CGPoint(x: 512, y: 148))
        ctx.addPath(wave)
        ctx.clip()
        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.055, seed: 202)
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        // Minimalist floating leaf mark
        let mRect = CGRect(x: 400, y: 314, width: 224, height: 224)
        ctx.addEllipse(in: mRect)
        ctx.setFillColor(RGB(0xFAF8F2, alpha: 0.94).cg)
        ctx.fillPath()
        ctx.addEllipse(in: mRect)
        ctx.setStrokeColor(RGB(0x5A7341, alpha: 0.25).cg)
        ctx.setLineWidth(3.5)
        ctx.strokePath()
        drawSFSymbol(ctx, name: "leaf.fill", center: CGPoint(x: 512, y: 426), size: 120, weight: .medium, color: RGB(0x4E6836))
        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.035, seed: 203)
        ctx.restoreGState()
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.65, borderAlpha: 0.45)

    case "aesthetic-film":
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x2F2B28), RGB(0x1D1A18)], start: CGPoint(x: 512, y: tabTopY), end: CGPoint(x: 512, y: folderBottom))
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.25)

        drawPaperSheet(ctx, rect: CGRect(x: 118, y: 632, width: 788, height: 114), tint: RGB(0xE8D8BE), corner: 20)

        drawFrontDropShadow(ctx, front: front)
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x3B3632), RGB(0x211E1C)], start: CGPoint(x: 512, y: folderFrontTop), end: CGPoint(x: 512, y: folderBottom))
        // Film sprocket holes on left & right margins
        for y in stride(from: 206, through: 620, by: 68) {
            for x in [108, 880] {
                let hole = CGRect(x: CGFloat(x), y: CGFloat(y), width: 36, height: 42)
                ctx.addPath(CGPath(roundedRect: hole, cornerWidth: 8, cornerHeight: 8, transform: nil))
                ctx.setFillColor(RGB(0x12100E, alpha: 0.72).cg)
                ctx.fillPath()
                ctx.addPath(CGPath(roundedRect: hole, cornerWidth: 8, cornerHeight: 8, transform: nil))
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.12).cg)
                ctx.setLineWidth(1.5)
                ctx.strokePath()
            }
        }
        // Subtle warm orange analog corner stripe
        ctx.setFillColor(RGB(0xE4824E, alpha: 0.85).cg)
        ctx.fill(CGRect(x: 178, y: 620, width: 120, height: 10))
        ctx.setFillColor(RGB(0xE8B968, alpha: 0.85).cg)
        ctx.fill(CGRect(x: 310, y: 620, width: 54, height: 10))
        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.08, seed: 303)
        ctx.restoreGState()
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.25, borderAlpha: 0.18)
        drawSFSymbol(ctx, name: "camera.aperture", center: CGPoint(x: 512, y: 416), size: 230, weight: .light, color: RGB(0xEFE4D0, alpha: 0.90))

    case "aesthetic-vinyl":
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x523426), RGB(0x362118)], start: CGPoint(x: 512, y: tabTopY), end: CGPoint(x: 512, y: folderBottom))
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.28)

        // Black vinyl record peeking out from top of folder!
        ctx.saveGState()
        let discCenter = CGPoint(x: 562, y: 688)
        let discR: CGFloat = 246
        ctx.addEllipse(in: CGRect(x: discCenter.x - discR, y: discCenter.y - discR, width: discR * 2, height: discR * 2))
        ctx.setFillColor(RGB(0x161618).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: discCenter.x - discR, y: discCenter.y - discR, width: discR * 2, height: discR * 2))
        ctx.clip()
        // Vinyl grooves
        for r in stride(from: CGFloat(126), through: CGFloat(238), by: 14) {
            ctx.addEllipse(in: CGRect(x: discCenter.x - r, y: discCenter.y - r, width: r * 2, height: r * 2))
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.08).cg)
            ctx.setLineWidth(1.5)
            ctx.strokePath()
        }
        // Record specular highlight sheen
        drawRadialGradient(ctx, colors: [RGB(0xFFFFFF, alpha: 0.16), RGB(0xFFFFFF, alpha: 0)], center: CGPoint(x: discCenter.x - 100, y: discCenter.y + 110), radius: 190)
        // Warm terracotta center label
        let lblR: CGFloat = 86
        ctx.addEllipse(in: CGRect(x: discCenter.x - lblR, y: discCenter.y - lblR, width: lblR * 2, height: lblR * 2))
        ctx.setFillColor(RGB(0xD96D43).cg)
        ctx.fillPath()
        ctx.restoreGState()

        drawFrontDropShadow(ctx, front: front)
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x8E5D43), RGB(0x5E3A28)], start: CGPoint(x: 512, y: folderFrontTop), end: CGPoint(x: 512, y: folderBottom))
        // Minimalist album sleeve accent band
        ctx.setFillColor(RGB(0xF4E7D4, alpha: 0.90).cg)
        ctx.fill(CGRect(x: 74, y: 204, width: 876, height: 84))
        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.06, seed: 404)
        ctx.restoreGState()
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.34, borderAlpha: 0.24)
        drawSFSymbol(ctx, name: "music.note", center: CGPoint(x: 512, y: 472), size: 190, weight: .semibold, color: RGB(0xFAF0E1, alpha: 0.92), shadowColor: RGB(0x000000, alpha: 0.24), shadowOffset: CGSize(width: 0, height: -4), shadowBlur: 12)

    case "aesthetic-ceramic":
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0xB86248), RGB(0x954932)], start: CGPoint(x: 512, y: tabTopY), end: CGPoint(x: 512, y: folderBottom))
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.34)

        drawPaperSheet(ctx, rect: CGRect(x: 118, y: 632, width: 788, height: 118), tint: RGB(0xF5EDE3), corner: 26)

        drawFrontDropShadow(ctx, front: front)
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0xDA8365), RGB(0xBD6349)], start: CGPoint(x: 512, y: folderFrontTop), end: CGPoint(x: 512, y: folderBottom))
        // Concentric mid-century arches
        let archColors: [UInt32] = [0xF6EDE2, 0xE5B49A, 0x8F4531]
        for (i, col) in archColors.enumerated() {
            let inset = CGFloat(i) * 58
            let archW = 460 - inset * 2
            let archH = 380 - inset
            let x = 512 - archW / 2
            let arch = CGMutablePath()
            arch.move(to: CGPoint(x: x, y: folderBottom))
            arch.addLine(to: CGPoint(x: x, y: folderBottom + archH - archW / 2))
            arch.addArc(center: CGPoint(x: 512, y: folderBottom + archH - archW / 2), radius: archW / 2, startAngle: .pi, endAngle: 0, clockwise: true)
            arch.addLine(to: CGPoint(x: x + archW, y: folderBottom))
            arch.closeSubpath()
            ctx.addPath(arch)
            ctx.setFillColor(RGB(col, alpha: 0.92).cg)
            ctx.fillPath()
        }
        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.055, seed: 505)
        ctx.restoreGState()
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.42, borderAlpha: 0.30)

    case "aesthetic-twilight":
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x28326E), RGB(0x161B44)], start: CGPoint(x: 512, y: tabTopY), end: CGPoint(x: 512, y: folderBottom))
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.32)

        drawPaperSheet(ctx, rect: CGRect(x: 118, y: 632, width: 788, height: 112), tint: RGB(0xDCDFF4), corner: 26)

        drawFrontDropShadow(ctx, front: front)
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x2E3572), RGB(0x1E2252), RGB(0x101330)], start: CGPoint(x: 512, y: folderFrontTop), end: CGPoint(x: 512, y: folderBottom))
        drawRadialGradient(ctx, colors: [RGB(0x8899FF, alpha: 0.35), RGB(0x8899FF, alpha: 0)], center: CGPoint(x: 512, y: 438), radius: 290)
        // Subtle deterministic starlight specks
        var seed: UInt64 = 7777
        for _ in 0..<28 {
            seed = seed &* 6364136223846793005 &+ 1
            let sx = 120 + CGFloat((seed >> 32) % 780)
            seed = seed &* 6364136223846793005 &+ 1
            let sy = 200 + CGFloat((seed >> 32) % 480)
            let sr = 2.0 + CGFloat((seed >> 48) % 5)
            ctx.addEllipse(in: CGRect(x: sx, y: sy, width: sr, height: sr))
            ctx.setFillColor(RGB(0xFFF6D6, alpha: 0.72).cg)
            ctx.fillPath()
        }
        // Subtle horizon cloud silhouette
        let hill = CGMutablePath()
        hill.move(to: CGPoint(x: 74, y: 148))
        hill.addLine(to: CGPoint(x: 950, y: 148))
        hill.addLine(to: CGPoint(x: 950, y: 270))
        hill.addCurve(to: CGPoint(x: 74, y: 250), control1: CGPoint(x: 680, y: 340), control2: CGPoint(x: 340, y: 210))
        hill.closeSubpath()
        ctx.addPath(hill)
        ctx.setFillColor(RGB(0x0B0E26, alpha: 0.65).cg)
        ctx.fillPath()
        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.04, seed: 606)
        ctx.restoreGState()
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.36, borderAlpha: 0.28)
        drawSFSymbol(ctx, name: "moon.stars.fill", center: CGPoint(x: 512, y: 452), size: 224, weight: .regular, color: RGB(0xFBE9B2, alpha: 0.96), shadowColor: RGB(0xFBE9B2, alpha: 0.45), shadowOffset: .zero, shadowBlur: 24)

    case "aesthetic-blueprint":
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x1E4E8C), RGB(0x123564)], start: CGPoint(x: 512, y: tabTopY), end: CGPoint(x: 512, y: folderBottom))
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.42)

        drawPaperSheet(ctx, rect: CGRect(x: 118, y: 632, width: 788, height: 118), tint: RGB(0xE8F1FC), corner: 20)

        drawFrontDropShadow(ctx, front: front)
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x1F5CA3), RGB(0x14417A)], start: CGPoint(x: 512, y: folderFrontTop), end: CGPoint(x: 512, y: folderBottom))
        // Crisp hairline architectural grid
        ctx.setStrokeColor(RGB(0xC5E0FF, alpha: 0.20).cg)
        ctx.setLineWidth(1.5)
        for gx in stride(from: CGFloat(128), through: CGFloat(920), by: 48) {
            ctx.move(to: CGPoint(x: gx, y: folderBottom))
            ctx.addLine(to: CGPoint(x: gx, y: folderFrontTop))
        }
        for gy in stride(from: CGFloat(196), through: CGFloat(690), by: 48) {
            ctx.move(to: CGPoint(x: folderLeft, y: gy))
            ctx.addLine(to: CGPoint(x: folderRight, y: gy))
        }
        ctx.strokePath()
        // Outer drafting frame
        let frame = CGRect(x: 146, y: 212, width: 732, height: 432)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.58).cg)
        ctx.setLineWidth(3.0)
        ctx.stroke(frame)
        // Crosshair ticks
        ctx.addEllipse(in: CGRect(x: 372, y: 288, width: 280, height: 280))
        ctx.strokePath()
        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.03, seed: 707)
        ctx.restoreGState()
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.52, borderAlpha: 0.36)
        drawSFSymbol(ctx, name: "compass.drawing", center: CGPoint(x: 512, y: 428), size: 176, weight: .regular, color: RGB(0xFFFFFF, alpha: 0.94))

    case "aesthetic-horizon":
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x885278), RGB(0x523156)], start: CGPoint(x: 512, y: tabTopY), end: CGPoint(x: 512, y: folderBottom))
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.38)

        drawPaperSheet(ctx, rect: CGRect(x: 118, y: 632, width: 788, height: 112), tint: RGB(0xFCEBD8), corner: 26)

        drawFrontDropShadow(ctx, front: front)
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        // Warm sky gradient
        drawLinearGradient(ctx, colors: [RGB(0xF6B083), RGB(0xE87A6D), RGB(0x8C4E78)], start: CGPoint(x: 512, y: folderFrontTop), end: CGPoint(x: 512, y: 260))
        // Glowing sun halo & disc
        drawRadialGradient(ctx, colors: [RGB(0xFFE7AD, alpha: 0.55), RGB(0xFFE7AD, alpha: 0.0)], center: CGPoint(x: 512, y: 492), radius: 220)
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: 400, y: 388, width: 224, height: 224))
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0xFFF6CF), RGB(0xFFB366)], start: CGPoint(x: 512, y: 612), end: CGPoint(x: 512, y: 388))
        ctx.restoreGState()

        // Three layered desert dunes
        let strata: [(yL: CGFloat, yR: CGFloat, c1x: CGFloat, c1y: CGFloat, color: UInt32)] = [
            (412, 376, 360, 470, 0xA85769),
            (322, 356, 620, 402, 0x6E3856),
            (242, 260, 380, 310, 0x3C2038),
        ]
        for s in strata {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: folderLeft, y: folderBottom))
            p.addLine(to: CGPoint(x: folderRight, y: folderBottom))
            p.addLine(to: CGPoint(x: folderRight, y: s.yR))
            p.addQuadCurve(to: CGPoint(x: folderLeft, y: s.yL), control: CGPoint(x: s.c1x, y: s.c1y))
            p.closeSubpath()
            ctx.addPath(p)
            ctx.setFillColor(RGB(s.color).cg)
            ctx.fillPath()
        }
        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.045, seed: 808)
        ctx.restoreGState()
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.50, borderAlpha: 0.34)

    case "aesthetic-bauhaus":
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0xD2C7B5), RGB(0xB8AC97)], start: CGPoint(x: 512, y: tabTopY), end: CGPoint(x: 512, y: folderBottom))
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.55)

        drawPaperSheet(ctx, rect: CGRect(x: 118, y: 632, width: 788, height: 116), tint: RGB(0xFCF9F2), corner: 26)

        drawFrontDropShadow(ctx, front: front)
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0xF5EFE3), RGB(0xE8DFCE)], start: CGPoint(x: 512, y: folderFrontTop), end: CGPoint(x: 512, y: folderBottom))
        // Bold balanced Bauhaus composition
        ctx.setFillColor(RGB(0x28548B).cg)
        ctx.fill(CGRect(x: 204, y: 248, width: 236, height: 348))
        ctx.setFillColor(RGB(0xD2553C).cg)
        ctx.addEllipse(in: CGRect(x: 472, y: 364, width: 248, height: 248))
        ctx.fillPath()
        ctx.setFillColor(RGB(0xE2AF3E).cg)
        let tri = CGMutablePath()
        tri.move(to: CGPoint(x: 472, y: 248))
        tri.addLine(to: CGPoint(x: 742, y: 248))
        tri.addLine(to: CGPoint(x: 607, y: 408))
        tri.closeSubpath()
        ctx.addPath(tri)
        ctx.fillPath()
        // Crisp ink line
        ctx.setStrokeColor(RGB(0x1E1D1B, alpha: 0.85).cg)
        ctx.setLineWidth(7.0)
        ctx.move(to: CGPoint(x: 204, y: 214))
        ctx.addLine(to: CGPoint(x: 742, y: 214))
        ctx.strokePath()
        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.045, seed: 909)
        ctx.restoreGState()
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.72, borderAlpha: 0.56)

    case "aesthetic-botanical":
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x6D8C82), RGB(0x4E6E64)], start: CGPoint(x: 512, y: tabTopY), end: CGPoint(x: 512, y: folderBottom))
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.40)

        drawPaperSheet(ctx, rect: CGRect(x: 118, y: 632, width: 788, height: 116), tint: RGB(0xF0F6F3), corner: 26)

        drawFrontDropShadow(ctx, front: front)
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0xDFECE6), RGB(0xC2D7CE)], start: CGPoint(x: 512, y: folderFrontTop), end: CGPoint(x: 512, y: folderBottom))
        // Curved organic stem & leaves
        ctx.setStrokeColor(RGB(0x2F5246, alpha: 0.82).cg)
        ctx.setLineWidth(9.0)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 472, y: 186))
        ctx.addCurve(to: CGPoint(x: 540, y: 622), control1: CGPoint(x: 544, y: 310), control2: CGPoint(x: 452, y: 476))
        ctx.strokePath()

        let leaves: [(CGPoint, CGFloat, CGFloat, CGFloat, UInt32)] = [
            (CGPoint(x: 416, y: 320), -0.55, 134, 60, 0x4E7C6B),
            (CGPoint(x: 586, y: 368), 0.50, 140, 62, 0x3C6657),
            (CGPoint(x: 422, y: 470), -0.48, 118, 54, 0x62907E),
            (CGPoint(x: 582, y: 520), 0.58, 108, 48, 0x487564),
            (CGPoint(x: 536, y: 616), -0.18, 86, 42, 0x3A6355),
        ]
        for (pos, angle, w, h, hex) in leaves {
            ctx.saveGState()
            ctx.translateBy(x: pos.x, y: pos.y)
            ctx.rotate(by: angle)
            let leaf = CGMutablePath()
            leaf.move(to: CGPoint(x: -w / 2, y: 0))
            leaf.addQuadCurve(to: CGPoint(x: w / 2, y: 0), control: CGPoint(x: 0, y: h))
            leaf.addQuadCurve(to: CGPoint(x: -w / 2, y: 0), control: CGPoint(x: 0, y: -h))
            ctx.addPath(leaf)
            ctx.setFillColor(RGB(hex, alpha: 0.90).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: S, height: S), opacity: 0.04, seed: 1010)
        ctx.restoreGState()
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.68, borderAlpha: 0.50)

    default:
        break
    }

    return ctx.makeImage()!
}

// MARK: - Pack Cover Renderer (1200x720)

func renderCover(bgTop: UInt32, bgBottom: UInt32, accentGlow: UInt32, images: [CGImage]) -> CGImage {
    let w = 1200
    let h = 720
    let ctx = makeRectContext(width: w, height: h)

    // Background gradient
    drawLinearGradient(
        ctx,
        colors: [RGB(bgTop), RGB(bgBottom)],
        start: CGPoint(x: 0, y: CGFloat(h)),
        end: CGPoint(x: CGFloat(w), y: 0)
    )
    drawRadialGradient(
        ctx,
        colors: [RGB(accentGlow, alpha: 0.42), RGB(accentGlow, alpha: 0.0)],
        center: CGPoint(x: CGFloat(w) * 0.55, y: CGFloat(h) * 0.60),
        radius: 520
    )

    // Draw 3 fanned icons
    let placements: [(x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
        (320, 320, 390, 0.14),
        (880, 320, 390, -0.14),
        (600, 355, 450, 0.0),
    ]
    for (idx, p) in placements.enumerated() where idx < images.count {
        ctx.saveGState()
        ctx.translateBy(x: p.x, y: p.y)
        ctx.rotate(by: p.angle)
        ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 36, color: RGB(0x000000, alpha: 0.25).cg)
        ctx.draw(images[idx], in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
        ctx.restoreGState()
    }

    addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h)), opacity: 0.035, seed: 555)
    return ctx.makeImage()!
}

// MARK: - App Icon Renderer (macOS rounded squircle)

func renderAppIcon(size: Int) -> CGImage {
    let ctx = makeContext(size: 1024)
    let tileRect = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = CGPath(roundedRect: tileRect, cornerWidth: 185, cornerHeight: 185, transform: nil)

    // Drop shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 34, color: RGB(0x000000, alpha: 0.26).cg)
    ctx.addPath(tilePath)
    ctx.setFillColor(RGB(0xFFFFFF).cg)
    ctx.fillPath()
    ctx.restoreGState()

    // Sleek studio porcelain background
    ctx.saveGState()
    ctx.addPath(tilePath)
    ctx.clip()
    drawLinearGradient(ctx, colors: [RGB(0xF8F9FC), RGB(0xE6EAF2)], start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100))
    drawRadialGradient(ctx, colors: [RGB(0xA5B4FC, alpha: 0.24), RGB(0xA5B4FC, alpha: 0)], center: CGPoint(x: 240, y: 800), radius: 520)
    drawRadialGradient(ctx, colors: [RGB(0xFBCFE8, alpha: 0.22), RGB(0xFBCFE8, alpha: 0)], center: CGPoint(x: 800, y: 260), radius: 480)
    ctx.restoreGState()

    // Outer subtle inner highlight ring
    ctx.saveGState()
    ctx.addPath(tilePath)
    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.90).cg)
    ctx.setLineWidth(4.0)
    ctx.strokePath()
    ctx.restoreGState()

    // Scaled mini folder emblem centered inside the tile
    ctx.saveGState()
    ctx.translateBy(x: 512, y: 500)
    ctx.scaleBy(x: 0.62, y: 0.62)
    ctx.translateBy(x: -512, y: -504)

    let back = folderBackPath()
    let front = folderFrontPath()
    drawAmbientFolderShadow(ctx)

    // Back shell deep indigo-violet
    ctx.saveGState()
    ctx.addPath(back)
    ctx.clip()
    drawLinearGradient(ctx, colors: [RGB(0x4F46E5), RGB(0x312E81)], start: CGPoint(x: 120, y: tabTopY), end: CGPoint(x: 900, y: folderBottom))
    ctx.restoreGState()
    drawBackLipRim(ctx, path: back, alpha: 0.42)

    // Stacked swatch cards peeking out
    drawPaperSheet(ctx, rect: CGRect(x: 138, y: 652, width: 748, height: 120), tint: RGB(0xFFFFFF), corner: 28)
    ctx.saveGState()
    let swatchColors: [UInt32] = [0x38BDF8, 0xA855F7, 0xFB7185, 0xFBBF24]
    for (i, hex) in swatchColors.enumerated() {
        let sx = 186 + CGFloat(i) * 168
        let sr = CGRect(x: sx, y: 676, width: 142, height: 78)
        ctx.addPath(CGPath(roundedRect: sr, cornerWidth: 16, cornerHeight: 16, transform: nil))
        ctx.setFillColor(RGB(hex).cg)
        ctx.fillPath()
    }
    ctx.restoreGState()

    // Front face lush studio gradient
    drawFrontDropShadow(ctx, front: front)
    ctx.saveGState()
    ctx.addPath(front)
    ctx.clip()
    drawLinearGradient(ctx, colors: [RGB(0x6366F1), RGB(0x3B82F6), RGB(0x06B6D4)], start: CGPoint(x: 90, y: folderFrontTop), end: CGPoint(x: 920, y: folderBottom))
    drawRadialGradient(ctx, colors: [RGB(0xFFFFFF, alpha: 0.34), RGB(0xFFFFFF, alpha: 0)], center: CGPoint(x: 290, y: 640), radius: 440)
    ctx.restoreGState()
    drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.72, borderAlpha: 0.44)

    drawSFSymbol(
        ctx,
        name: "sparkles",
        center: CGPoint(x: 512, y: 422),
        size: 250,
        weight: .semibold,
        color: RGB(0xFFFFFF, alpha: 0.96),
        shadowColor: RGB(0x1E1B4B, alpha: 0.28),
        shadowOffset: CGSize(width: 0, height: -8),
        shadowBlur: 20
    )
    ctx.restoreGState()

    let full = ctx.makeImage()!
    if size == 1024 { return full }
    let scaled = makeContext(size: size)
    scaled.draw(full, in: CGRect(x: 0, y: 0, width: size, height: size))
    return scaled.makeImage()!
}

// MARK: - Generate Everything

try ensureDir(iconPacksDir.appendingPathComponent("Minimal"))
try ensureDir(iconPacksDir.appendingPathComponent("Gradient"))
try ensureDir(iconPacksDir.appendingPathComponent("Aesthetic"))
try ensureDir(coversDir)
try ensureDir(appIconDir)

var icons: [IconSpec] = []
var minimalImgs: [String: CGImage] = [:]
var gradientImgs: [String: CGImage] = [:]
var aestheticImgs: [String: CGImage] = [:]

print("Generating 10 Minimal icons...")
for t in minimalThemes {
    let img = renderMinimal(t)
    minimalImgs[t.id] = img
    let rel = "IconPacks/Minimal/\(t.id).png"
    try savePNG(img, to: resourcesDir.appendingPathComponent(rel))
    icons.append(IconSpec(id: t.id, name: t.name, category: "Minimal", packID: "pack-minimal", imagePath: rel, isPaid: false))
}

print("Generating 10 Gradient icons...")
for t in gradientThemes {
    let img = renderGradient(t)
    gradientImgs[t.id] = img
    let rel = "IconPacks/Gradient/\(t.id).png"
    try savePNG(img, to: resourcesDir.appendingPathComponent(rel))
    icons.append(IconSpec(id: t.id, name: t.name, category: "Gradient", packID: "pack-gradient", imagePath: rel, isPaid: true))
}

print("Generating 10 Aesthetic icons...")
for t in aestheticThemes {
    let img = renderAesthetic(t)
    aestheticImgs[t.id] = img
    let rel = "IconPacks/Aesthetic/\(t.id).png"
    try savePNG(img, to: resourcesDir.appendingPathComponent(rel))
    icons.append(IconSpec(id: t.id, name: t.name, category: "Aesthetic", packID: "pack-aesthetic", imagePath: rel, isPaid: true))
}

print("Generating 3 pack covers...")
let minimalCover = renderCover(
    bgTop: 0xECEFF3,
    bgBottom: 0xD7DCE5,
    accentGlow: 0xFFFFFF,
    images: [minimalImgs["minimal-sage"]!, minimalImgs["minimal-paper"]!, minimalImgs["minimal-code"]!]
)
try savePNG(minimalCover, to: coversDir.appendingPathComponent("minimal-cover.png"))

let gradientCover = renderCover(
    bgTop: 0x1E1B4B,
    bgBottom: 0x0F172A,
    accentGlow: 0x6366F1,
    images: [gradientImgs["gradient-sunset"]!, gradientImgs["gradient-ocean"]!, gradientImgs["gradient-aurora"]!]
)
try savePNG(gradientCover, to: coversDir.appendingPathComponent("gradient-cover.png"))

let aestheticCover = renderCover(
    bgTop: 0xEFE7DD,
    bgBottom: 0xD8CCB9,
    accentGlow: 0xFFF8EE,
    images: [aestheticImgs["aesthetic-ceramic"]!, aestheticImgs["aesthetic-botanical"]!, aestheticImgs["aesthetic-horizon"]!]
)
try savePNG(aestheticCover, to: coversDir.appendingPathComponent("aesthetic-cover.png"))

let packs: [PackSpec] = [
    PackSpec(
        id: "pack-minimal",
        name: "Minimal",
        description: "Ten calm, matte folder essentials designed for focus and legibility in light and dark mode.",
        coverImagePath: "IconPacks/Covers/minimal-cover.png",
        isPaid: false,
        sortOrder: 0
    ),
    PackSpec(
        id: "pack-gradient",
        name: "Gradient",
        description: "Luminous multi-stop gradients with crisp frosted emblems that make key projects pop.",
        coverImagePath: "IconPacks/Covers/gradient-cover.png",
        isPaid: true,
        sortOrder: 1
    ),
    PackSpec(
        id: "pack-aesthetic",
        name: "Aesthetic",
        description: "Editorial textures, glass, arches, horizons and botanical silhouettes crafted for curated desktops.",
        coverImagePath: "IconPacks/Covers/aesthetic-cover.png",
        isPaid: true,
        sortOrder: 2
    ),
]

let manifest = CatalogManifest(version: 1, packs: packs, icons: icons)
let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
let manifestData = try encoder.encode(manifest)
try manifestData.write(to: iconPacksDir.appendingPathComponent("catalog.json"))

print("Generating AppIcon.appiconset...")
let appIconSpecs: [(String, Int, String)] = [
    ("icon_16x16.png", 16, "16x16"),
    ("icon_16x16@2x.png", 32, "16x16"),
    ("icon_32x32.png", 32, "32x32"),
    ("icon_32x32@2x.png", 64, "32x32"),
    ("icon_128x128.png", 128, "128x128"),
    ("icon_128x128@2x.png", 256, "128x128"),
    ("icon_256x256.png", 256, "256x256"),
    ("icon_256x256@2x.png", 512, "256x256"),
    ("icon_512x512.png", 512, "512x512"),
    ("icon_512x512@2x.png", 1024, "512x512"),
]

var imagesJSON: [[String: String]] = []
for (filename, px, ptSize) in appIconSpecs {
    let icon = renderAppIcon(size: px)
    try savePNG(icon, to: appIconDir.appendingPathComponent(filename))
    let scale = filename.contains("@2x") ? "2x" : "1x"
    imagesJSON.append([
        "filename": filename,
        "idiom": "mac",
        "scale": scale,
        "size": ptSize,
    ])
}

let appIconContents: [String: Any] = [
    "images": imagesJSON,
    "info": ["author": "xcode", "version": 1],
]
let appIconContentsData = try JSONSerialization.data(withJSONObject: appIconContents, options: [.prettyPrinted, .sortedKeys])
try appIconContentsData.write(to: appIconDir.appendingPathComponent("Contents.json"))

let rootAssetsContents = """
{
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
"""
try rootAssetsContents.write(to: assetsDir.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)

// AccentColor
let accentDir = assetsDir.appendingPathComponent("AccentColor.colorset")
try ensureDir(accentDir)
let accentJSON = """
{
  "colors" : [
    {
      "color" : {
        "color-space" : "srgb",
        "components" : {
          "alpha" : "1.000",
          "blue" : "0.902",
          "green" : "0.388",
          "red" : "0.310"
        }
      },
      "idiom" : "universal"
    },
    {
      "appearances" : [
        {
          "appearance" : "luminosity",
          "value" : "dark"
        }
      ],
      "color" : {
        "color-space" : "srgb",
        "components" : {
          "alpha" : "1.000",
          "blue" : "0.973",
          "green" : "0.549",
          "red" : "0.506"
        }
      },
      "idiom" : "universal"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
"""
try accentJSON.write(to: accentDir.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)

// Also generate a light/dark contact sheet in /tmp or scratch path if requested via env var
if let sheetPath = ProcessInfo.processInfo.environment["CONTACT_SHEET_PATH"] {
    let sheetW = 1600
    let sheetH = 1480
    let sctx = makeRectContext(width: sheetW, height: sheetH)
    // Top half light bg, bottom half dark bg
    sctx.setFillColor(RGB(0xF3F4F6).cg)
    sctx.fill(CGRect(x: 0, y: 740, width: sheetW, height: 740))
    sctx.setFillColor(RGB(0x181A20).cg)
    sctx.fill(CGRect(x: 0, y: 0, width: sheetW, height: 740))

    let allIDs: [(String, CGImage)] =
        minimalThemes.map { ($0.name, minimalImgs[$0.id]!) } +
        gradientThemes.map { ($0.name, gradientImgs[$0.id]!) } +
        aestheticThemes.map { ($0.name, aestheticImgs[$0.id]!) }

    let cols = 10
    let cellW: CGFloat = 152
    let iconSize: CGFloat = 128
    for (idx, item) in allIDs.enumerated() {
        let row = idx / cols // 0, 1, 2
        let col = idx % cols
        let x = 40 + CGFloat(col) * cellW + (cellW - iconSize) / 2
        // Row in top light half
        let yLight = 1290 - CGFloat(row) * 200
        sctx.draw(item.1, in: CGRect(x: x, y: yLight, width: iconSize, height: iconSize))
        // Row in bottom dark half
        let yDark = 550 - CGFloat(row) * 200
        sctx.draw(item.1, in: CGRect(x: x, y: yDark, width: iconSize, height: iconSize))
    }

    // Small 40px strip check on right side? Better: draw app icon bottom center
    let sheetImg = sctx.makeImage()!
    try savePNG(sheetImg, to: URL(fileURLWithPath: sheetPath))
    print("Saved contact sheet to \(sheetPath)")
}

print("Done! Generated \(icons.count) icons, \(packs.count) covers, and AppIcon.")
