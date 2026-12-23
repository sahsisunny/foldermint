import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// MARK: - Output Helpers

func ensureDir(_ url: URL) throws {
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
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
let tabTopY: CGFloat = 860

func folderBackPath() -> CGPath {
    let p = CGMutablePath()
    let r: CGFloat = 58
    let rt: CGFloat = 48

    p.move(to: CGPoint(x: folderLeft + r, y: folderBottom))
    p.addLine(to: CGPoint(x: folderRight - r, y: folderBottom))
    p.addArc(tangent1End: CGPoint(x: folderRight, y: folderBottom), tangent2End: CGPoint(x: folderRight, y: folderBottom + r), radius: r)

    p.addLine(to: CGPoint(x: folderRight, y: folderBackTop - r))
    p.addArc(tangent1End: CGPoint(x: folderRight, y: folderBackTop), tangent2End: CGPoint(x: folderRight - r, y: folderBackTop), radius: r)

    p.addLine(to: CGPoint(x: tabCurveEndX + 20, y: folderBackTop))
    p.addCurve(
        to: CGPoint(x: tabEndTopX - 18, y: tabTopY),
        control1: CGPoint(x: tabCurveEndX - 16, y: folderBackTop),
        control2: CGPoint(x: tabEndTopX + 24, y: tabTopY)
    )

    p.addLine(to: CGPoint(x: folderLeft + rt, y: tabTopY))
    p.addArc(tangent1End: CGPoint(x: folderLeft, y: tabTopY), tangent2End: CGPoint(x: folderLeft, y: tabTopY - rt), radius: rt)

    p.addLine(to: CGPoint(x: folderLeft, y: folderBottom + r))
    p.addArc(tangent1End: CGPoint(x: folderLeft, y: folderBottom), tangent2End: CGPoint(x: folderLeft + r, y: folderBottom), radius: r)
    p.closeSubpath()
    return p
}

func folderFrontPath(topY: CGFloat = folderFrontTop, insetX: CGFloat = 0, insetBottom: CGFloat = 0, cornerRadius: CGFloat = 58) -> CGPath {
    let rect = CGRect(
        x: folderLeft + insetX,
        y: folderBottom + insetBottom,
        width: (folderRight - folderLeft) - insetX * 2,
        height: (topY - folderBottom) - insetBottom
    )
    return CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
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

// MARK: - Rich Procedural Textures & Hardware

func addSubtleNoise(_ ctx: CGContext, rect: CGRect, opacity: CGFloat, seed: UInt64, blend: CGBlendMode = .softLight) {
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
    ctx.setBlendMode(blend)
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

func drawPebbleLeatherTexture(_ ctx: CGContext, rect: CGRect, opacity: CGFloat = 0.20, seed: UInt64 = 42) {
    // Organic pebbled leather dimples + fine grain
    ctx.saveGState()
    var s = seed &+ 0xABCDEF1234567
    let step: CGFloat = 20
    var y = rect.minY
    while y < rect.maxY {
        var x = rect.minX
        while x < rect.maxX {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let ox = CGFloat((s >> 40) % 10) - 5
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let oy = CGFloat((s >> 40) % 10) - 5
            let rad = 5.5 + CGFloat((s >> 52) % 5)
            let isHighlight = ((s >> 36) & 1) == 0
            let ellipse = CGRect(x: x + ox, y: y + oy, width: rad * 1.4, height: rad * 1.1)
            ctx.addEllipse(in: ellipse)
            ctx.setFillColor(RGB(isHighlight ? 0xFFFFFF : 0x000000, alpha: opacity * (isHighlight ? 0.22 : 0.30)).cg)
            ctx.fillPath()
            x += step
        }
        y += step
    }
    ctx.restoreGState()
    addSubtleNoise(ctx, rect: rect, opacity: 0.08, seed: seed &+ 99, blend: .softLight)
}

func drawTwillPattern(_ ctx: CGContext, rect: CGRect, lineColor: RGB, spacing: CGFloat = 8, lineWidth: CGFloat = 2.0, seed: UInt64 = 17) {
    ctx.saveGState()
    ctx.setStrokeColor(lineColor.cg)
    ctx.setLineWidth(lineWidth)
    let span = rect.height + rect.width
    var d: CGFloat = -rect.height
    while d < span {
        ctx.move(to: CGPoint(x: rect.minX + d, y: rect.minY))
        ctx.addLine(to: CGPoint(x: rect.minX + d - rect.height, y: rect.maxY))
        d += spacing
    }
    ctx.strokePath()
    // Subtle horizontal slub threads
    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: lineColor.a * 0.45).cg)
    ctx.setLineWidth(1.0)
    var y = rect.minY
    var s = seed
    while y < rect.maxY {
        s = s &* 6364136223846793005 &+ 1
        if (s >> 56) % 3 == 0 {
            ctx.move(to: CGPoint(x: rect.minX, y: y))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
        }
        y += spacing * 0.9
    }
    ctx.strokePath()
    ctx.restoreGState()
    addSubtleNoise(ctx, rect: rect, opacity: 0.07, seed: seed &+ 31, blend: .softLight)
}

func drawCarbonWeave(_ ctx: CGContext, rect: CGRect, cellSize: CGFloat = 14, opacity: CGFloat = 0.22) {
    ctx.saveGState()
    var row = 0
    var y = rect.minY
    while y < rect.maxY {
        var col = 0
        var x = rect.minX
        while x < rect.maxX {
            let cell = CGRect(x: x, y: y, width: cellSize - 1, height: cellSize - 1)
            let bright = (row + col) % 2 == 0
            ctx.setFillColor(RGB(bright ? 0xFFFFFF : 0x000000, alpha: bright ? opacity * 0.28 : opacity * 0.42).cg)
            ctx.fill(cell)
            x += cellSize
            col += 1
        }
        y += cellSize
        row += 1
    }
    ctx.restoreGState()
}

func drawStitching(_ ctx: CGContext, rect: CGRect, cornerRadius: CGFloat, color: RGB, lineWidth: CGFloat = 4.5, dash: [CGFloat] = [13, 10]) {
    let path = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    // Recessed thread groove shadow
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setStrokeColor(RGB(0x000000, alpha: 0.32).cg)
    ctx.setLineWidth(lineWidth + 2.0)
    ctx.setLineCap(.round)
    ctx.setLineDash(phase: 0, lengths: dash)
    ctx.strokePath()
    ctx.restoreGState()

    // Actual thread stitch
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setStrokeColor(color.cg)
    ctx.setLineWidth(lineWidth)
    ctx.setLineCap(.round)
    ctx.setLineDash(phase: 0, lengths: dash)
    ctx.strokePath()
    ctx.restoreGState()
}

func drawMetallicRivet(_ ctx: CGContext, center: CGPoint, radius: CGFloat = 15, baseColor: UInt32 = 0xC87D4B) {
    let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 5, color: RGB(0x000000, alpha: 0.45).cg)
    ctx.addEllipse(in: rect)
    ctx.setFillColor(RGB(baseColor).cg)
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addEllipse(in: rect)
    ctx.clip()
    let base = RGB(baseColor)
    drawRadialGradient(
        ctx,
        colors: [base.blended(with: RGB(0xFFFFFF), amount: 0.62), base, base.blended(with: RGB(0x000000), amount: 0.48)],
        center: CGPoint(x: center.x - radius * 0.28, y: center.y + radius * 0.32),
        radius: radius * 1.4
    )
    ctx.restoreGState()

    // Inner pinhole ring
    let innerR = radius * 0.38
    ctx.saveGState()
    ctx.addEllipse(in: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2))
    ctx.setFillColor(RGB(0x000000, alpha: 0.26).cg)
    ctx.fillPath()
    ctx.addEllipse(in: rect)
    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.25).cg)
    ctx.setLineWidth(1.5)
    ctx.strokePath()
    ctx.restoreGState()
}

func drawStarPath(center: CGPoint, outerRadius: CGFloat, innerRadius: CGFloat, points: Int = 5) -> CGPath {
    let p = CGMutablePath()
    let step = CGFloat.pi / CGFloat(points)
    let startAngle = CGFloat.pi / 2
    for i in 0..<(points * 2) {
        let r = i % 2 == 0 ? outerRadius : innerRadius
        let a = startAngle + CGFloat(i) * step
        let pt = CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r)
        if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
    }
    p.closeSubpath()
    return p
}

// MARK: - Folder Shadows & Rim Highlights

func drawAmbientFolderShadow(_ ctx: CGContext) {
    let back = folderBackPath()
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -26), blur: 52, color: RGB(0x000000, alpha: 0.24).cg)
    ctx.addPath(back)
    ctx.setFillColor(RGB(0x000000, alpha: 0.01).cg)
    ctx.fillPath()
    ctx.restoreGState()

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

    let rimRect = CGRect(x: folderLeft, y: folderFrontTop - 22, width: folderRight - folderLeft, height: 22)
    drawLinearGradient(
        ctx,
        colors: [RGB(0xFFFFFF, alpha: topHighlightAlpha), RGB(0xFFFFFF, alpha: 0.0)],
        start: CGPoint(x: 512, y: rimRect.maxY),
        end: CGPoint(x: 512, y: rimRect.minY)
    )

    drawLinearGradient(
        ctx,
        colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.12)],
        start: CGPoint(x: 512, y: folderBottom + 44),
        end: CGPoint(x: 512, y: folderBottom)
    )
    ctx.restoreGState()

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

// MARK: - Pack Cover Renderer (1200x720)

func renderCover(bgTop: UInt32, bgBottom: UInt32, accentGlow: UInt32, images: [CGImage]) -> CGImage {
    let w = 1200
    let h = 720
    let ctx = makeRectContext(width: w, height: h)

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

    let placements: [(x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
        (320, 320, 390, 0.14),
        (880, 320, 390, -0.14),
        (600, 355, 450, 0.0),
    ]
    for (idx, p) in placements.enumerated() where idx < images.count {
        ctx.saveGState()
        ctx.translateBy(x: p.x, y: p.y)
        ctx.rotate(by: p.angle)
        ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 36, color: RGB(0x000000, alpha: 0.28).cg)
        ctx.draw(images[idx], in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
        ctx.restoreGState()
    }

    addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h)), opacity: 0.035, seed: 555)
    return ctx.makeImage()!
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

struct PackOutput {
    let pack: PackSpec
    let icons: [IconSpec]
    let rendered: [(String, CGImage)]
}
