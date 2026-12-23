#!/usr/bin/env swift
import AppKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO

// Generates HiDPI DMG installer artwork for FolderMint using only built-in macOS frameworks:
//   - background.tiff  (1x 660x440 + 2x 1320x880 via tiffutil -cathidpicheck)
//   - VolumeIcon.icns  (full multi-resolution installer disk icon via iconutil)

struct Options {
    var outDir: String = ""
    var previewDir: String? = nil
    var version: String = "1.0.0"
    var appName: String = "FolderMint"
    var tagline: String = "Make every folder yours"
    var website: String = "foldermint.sunnysahsi.com"
    var appIconPath: String = "FolderMint/Resources/Assets.xcassets/AppIcon.appiconset/icon_512x512@2x.png"
}

func parseArgs() -> Options {
    var opts = Options()
    let args = Array(CommandLine.arguments.dropFirst())
    var i = 0
    while i < args.count {
        let key = args[i]
        let next = (i + 1 < args.count) ? args[i + 1] : ""
        switch key {
        case "--out-dir": opts.outDir = next; i += 2
        case "--preview-dir": opts.previewDir = next; i += 2
        case "--version": opts.version = next; i += 2
        case "--app-name": opts.appName = next; i += 2
        case "--tagline": opts.tagline = next; i += 2
        case "--website": opts.website = next; i += 2
        case "--app-icon": opts.appIconPath = next; i += 2
        default:
            fputs("Unknown argument: \(key)\n", stderr)
            exit(1)
        }
    }
    if opts.outDir.isEmpty {
        fputs("Usage: generate_dmg_assets.swift --out-dir <dir> [--version <ver>] [--app-icon <png>] [--preview-dir <dir>]\n", stderr)
        exit(1)
    }
    return opts
}

func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor {
    CGColor(srgbRed: r / 255.0, green: g / 255.0, blue: b / 255.0, alpha: a)
}

func makeBitmapContext(width: Int, height: Int, scale: CGFloat) -> CGContext {
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    guard let ctx = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fatalError("Could not create CGContext")
    }
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    // Scale to logical points and flip vertically so (0, 0) is top-left (matching Finder coordinates).
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: 0, y: CGFloat(height) / scale)
    ctx.scaleBy(x: 1, y: -1)
    return ctx
}

func savePNG(_ ctx: CGContext, to url: URL, dpi: CGFloat) throws {
    guard let image = ctx.makeImage() else {
        throw NSError(domain: "DMGAssets", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to make CGImage"])
    }
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else {
        throw NSError(domain: "DMGAssets", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to create PNG destination"])
    }
    let props: [CFString: Any] = [
        kCGImagePropertyDPIWidth: dpi,
        kCGImagePropertyDPIHeight: dpi,
    ]
    CGImageDestinationAddImage(dest, image, props as CFDictionary)
    if !CGImageDestinationFinalize(dest) {
        throw NSError(domain: "DMGAssets", code: 3, userInfo: [NSLocalizedDescriptionKey: "Failed to write PNG to \(url.path)"])
    }
}

func makeSquirclePath(in rect: CGRect, radius: CGFloat) -> CGPath {
    let bezier = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    // Use continuous-looking path via CGPath helper (approximate Apple squircle).
    let path = CGMutablePath()
    let x = rect.minX, y = rect.minY, w = rect.width, h = rect.height
    let r = min(radius, min(w, h) * 0.5)
    let k: CGFloat = 1.22 // slight continuous curve pull
    let s = min(r * k, min(w, h) * 0.5)
    let c: CGFloat = r * 0.42

    path.move(to: CGPoint(x: x + s, y: y))
    path.addLine(to: CGPoint(x: x + w - s, y: y))
    path.addCurve(to: CGPoint(x: x + w, y: y + s),
                  control1: CGPoint(x: x + w - c, y: y),
                  control2: CGPoint(x: x + w, y: y + c))
    path.addLine(to: CGPoint(x: x + w, y: y + h - s))
    path.addCurve(to: CGPoint(x: x + w - s, y: y + h),
                  control1: CGPoint(x: x + w, y: y + h - c),
                  control2: CGPoint(x: x + w - c, y: y + h))
    path.addLine(to: CGPoint(x: x + s, y: y + h))
    path.addCurve(to: CGPoint(x: x, y: y + h - s),
                  control1: CGPoint(x: x + c, y: y + h),
                  control2: CGPoint(x: x, y: y + h - c))
    path.addLine(to: CGPoint(x: x, y: y + s))
    path.addCurve(to: CGPoint(x: x + s, y: y),
                  control1: CGPoint(x: x, y: y + c),
                  control2: CGPoint(x: x + c, y: y))
    path.closeSubpath()
    _ = bezier
    return path
}

func drawRadialGlow(in ctx: CGContext, center: CGPoint, radius: CGFloat, inner: CGColor, mid: CGColor? = nil, outer: CGColor) {
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let colors: [CGColor]
    let locs: [CGFloat]
    if let mid {
        colors = [inner, mid, outer]
        locs = [0.0, 0.45, 1.0]
    } else {
        colors = [inner, outer]
        locs = [0.0, 1.0]
    }
    guard let grad = CGGradient(colorsSpace: cs, colors: colors as CFArray, locations: locs) else { return }
    ctx.drawRadialGradient(
        grad,
        startCenter: center,
        startRadius: 0,
        endCenter: center,
        endRadius: radius,
        options: [.drawsAfterEndLocation]
    )
}

func makeNoisePattern(size: Int = 128) -> CGImage {
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    var bytes = [UInt8](repeating: 0, count: size * size * 4)
    var seed: UInt64 = 0x466F6C6465724D69 // deterministic grain
    func nextByte() -> UInt8 {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return UInt8((seed >> 33) & 0xFF)
    }
    for idx in stride(from: 0, to: bytes.count, by: 4) {
        let v = nextByte()
        bytes[idx] = v
        bytes[idx + 1] = v
        bytes[idx + 2] = v
        bytes[idx + 3] = 255
    }
    let provider = CGDataProvider(data: Data(bytes) as CFData)!
    return CGImage(
        width: size,
        height: size,
        bitsPerComponent: 8,
        bitsPerPixel: 32,
        bytesPerRow: size * 4,
        space: colorSpace,
        bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
        provider: provider,
        decode: nil,
        shouldInterpolate: false,
        intent: .defaultIntent
    )!
}

func systemFont(size: CGFloat, weight: NSFont.Weight) -> CTFont {
    NSFont.systemFont(ofSize: size, weight: weight) as CTFont
}

func makeAttributedLine(_ text: String, size: CGFloat, weight: NSFont.Weight, color: CGColor, tracking: CGFloat = 0) -> CTLine {
    let attrs: [NSAttributedString.Key: Any] = [
        .font: systemFont(size: size, weight: weight),
        .foregroundColor: color,
        .kern: tracking,
    ]
    let str = NSAttributedString(string: text, attributes: attrs)
    return CTLineCreateWithAttributedString(str)
}

func drawCenteredLine(_ line: CTLine, in ctx: CGContext, centerX: CGFloat, baselineY: CGFloat) {
    var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
    let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
    ctx.saveGState()
    // Flip text matrix upright because our main context is top-down flipped.
    ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    ctx.textPosition = CGPoint(x: centerX - width * 0.5, y: baselineY)
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

func drawLine(_ line: CTLine, in ctx: CGContext, x: CGFloat, baselineY: CGFloat) {
    ctx.saveGState()
    ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    ctx.textPosition = CGPoint(x: x, y: baselineY)
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

func lineWidth(_ line: CTLine) -> CGFloat {
    var a: CGFloat = 0, d: CGFloat = 0, l: CGFloat = 0
    return CGFloat(CTLineGetTypographicBounds(line, &a, &d, &l))
}

func drawSparkle(in ctx: CGContext, center: CGPoint, radius: CGFloat, color: CGColor) {
    let p = CGMutablePath()
    let inner = radius * 0.24
    p.move(to: CGPoint(x: center.x, y: center.y - radius))
    p.addQuadCurve(to: CGPoint(x: center.x + radius, y: center.y),
                   control: CGPoint(x: center.x + inner, y: center.y - inner))
    p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + radius),
                   control: CGPoint(x: center.x + inner, y: center.y + inner))
    p.addQuadCurve(to: CGPoint(x: center.x - radius, y: center.y),
                   control: CGPoint(x: center.x - inner, y: center.y + inner))
    p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - radius),
                   control: CGPoint(x: center.x - inner, y: center.y - inner))
    p.closeSubpath()
    ctx.saveGState()
    ctx.addPath(p)
    ctx.setFillColor(color)
    ctx.fillPath()
    ctx.restoreGState()
}

func renderBackground(widthPt: CGFloat, heightPt: CGFloat, scale: CGFloat, opts: Options) -> CGContext {
    let pxW = Int(widthPt * scale)
    let pxH = Int(heightPt * scale)
    let ctx = makeBitmapContext(width: pxW, height: pxH, scale: scale)
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!

    // 1. Rich emerald-obsidian base gradient (harmonizes with FolderMint's mint squircle & macOS blue Applications folder)
    let bgGrad = CGGradient(
        colorsSpace: cs,
        colors: [rgba(9, 34, 32), rgba(7, 23, 22), rgba(5, 16, 15)] as CFArray,
        locations: [0.0, 0.56, 1.0]
    )!
    ctx.drawLinearGradient(
        bgGrad,
        start: CGPoint(x: widthPt * 0.5, y: 0),
        end: CGPoint(x: widthPt * 0.5, y: heightPt),
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
    )

    // 2. Ambient aurora glows (very soft, silky depth)
    drawRadialGlow(
        in: ctx,
        center: CGPoint(x: 165, y: 65),
        radius: 360,
        inner: rgba(45, 212, 191, 0.22),
        mid: rgba(20, 154, 138, 0.08),
        outer: rgba(45, 212, 191, 0.0)
    )
    drawRadialGlow(
        in: ctx,
        center: CGPoint(x: 520, y: 310),
        radius: 300,
        inner: rgba(56, 189, 248, 0.14),
        mid: rgba(14, 116, 144, 0.05),
        outer: rgba(56, 189, 248, 0.0)
    )
    drawRadialGlow(
        in: ctx,
        center: CGPoint(x: widthPt * 0.5, y: -30),
        radius: 290,
        inner: rgba(110, 231, 183, 0.16),
        outer: rgba(110, 231, 183, 0.0)
    )

    // 3. Whisper-soft architectural dot grid (faded out toward center so icons/text stay pristine)
    ctx.saveGState()
    let dotSpacing: CGFloat = 22
    for row in stride(from: CGFloat(14), through: heightPt - 10, by: dotSpacing) {
        for col in stride(from: CGFloat(16), through: widthPt - 10, by: dotSpacing) {
            let dx = (col - widthPt * 0.5) / (widthPt * 0.52)
            let dy = (row - heightPt * 0.52) / (heightPt * 0.56)
            let dist = sqrt(dx * dx + dy * dy)
            let alpha = max(0, min(0.11, (dist - 0.52) * 0.14))
            if alpha > 0.008 {
                ctx.setFillColor(rgba(167, 243, 208, alpha))
                ctx.fillEllipse(in: CGRect(x: col - 0.85, y: row - 0.85, width: 1.7, height: 1.7))
            }
        }
    }
    ctx.restoreGState()

    // 4. Delicate ambient sparkle accents far in upper corners (echoes brand mark without clutter)
    drawSparkle(in: ctx, center: CGPoint(x: 68, y: 54), radius: 7.5, color: rgba(94, 234, 212, 0.24))
    drawSparkle(in: ctx, center: CGPoint(x: 80, y: 44), radius: 3.4, color: rgba(167, 243, 208, 0.20))
    drawSparkle(in: ctx, center: CGPoint(x: widthPt - 72, y: 60), radius: 6.0, color: rgba(125, 211, 252, 0.18))
    drawSparkle(in: ctx, center: CGPoint(x: widthPt - 62, y: 50), radius: 2.8, color: rgba(167, 243, 208, 0.18))

    // 5. Header: FolderMint wordmark + inline translucent version pill
    let titleLine = makeAttributedLine(opts.appName, size: 25.5, weight: .bold, color: rgba(240, 253, 249), tracking: -0.55)
    let versionText = "v\(opts.version)"
    let versionLine = makeAttributedLine(versionText, size: 10.5, weight: .semibold, color: rgba(94, 234, 212), tracking: 0.25)

    let titleW = lineWidth(titleLine)
    let verTextW = lineWidth(versionLine)
    let pillPadX: CGFloat = 8.5
    let pillW = verTextW + pillPadX * 2
    let pillH: CGFloat = 20
    let gap: CGFloat = 10
    let headerTotalW = titleW + gap + pillW
    let headerStartX = (widthPt - headerTotalW) * 0.5
    let titleBaselineY: CGFloat = 60

    drawLine(titleLine, in: ctx, x: headerStartX, baselineY: titleBaselineY)

    let pillRect = CGRect(x: headerStartX + titleW + gap, y: titleBaselineY - 17, width: pillW, height: pillH)
    let pillPath = CGPath(roundedRect: pillRect, cornerWidth: pillH * 0.5, cornerHeight: pillH * 0.5, transform: nil)
    ctx.saveGState()
    ctx.addPath(pillPath)
    ctx.setFillColor(rgba(45, 212, 191, 0.13))
    ctx.fillPath()
    ctx.addPath(pillPath)
    ctx.setStrokeColor(rgba(94, 234, 212, 0.30))
    ctx.setLineWidth(1.0)
    ctx.strokePath()
    ctx.restoreGState()
    drawLine(versionLine, in: ctx, x: pillRect.minX + pillPadX, baselineY: pillRect.minY + 13.7)

    // Subtitle
    let subtitleLine = makeAttributedLine(
        "Drag \(opts.appName) into Applications to install",
        size: 13.2,
        weight: .medium,
        color: rgba(209, 244, 235, 0.74),
        tracking: -0.05
    )
    drawCenteredLine(subtitleLine, in: ctx, centerX: widthPt * 0.5, baselineY: 88)

    // 6. Central frosted-glass drop stage card
    let cardRect = CGRect(x: 42, y: 112, width: widthPt - 84, height: 224)
    let cardPath = makeSquirclePath(in: cardRect, radius: 26)

    // Soft outer card shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 14), blur: 32, color: rgba(0, 0, 0, 0.36))
    ctx.addPath(cardPath)
    ctx.setFillColor(rgba(10, 29, 27, 0.66))
    ctx.fillPath()
    ctx.restoreGState()

    // Inner fill gradient + clipped ambient blooms behind the two icon slots
    ctx.saveGState()
    ctx.addPath(cardPath)
    ctx.clip()

    let cardGrad = CGGradient(
        colorsSpace: cs,
        colors: [rgba(22, 58, 53, 0.52), rgba(11, 32, 30, 0.62)] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawLinearGradient(
        cardGrad,
        start: CGPoint(x: cardRect.minX, y: cardRect.minY),
        end: CGPoint(x: cardRect.minX, y: cardRect.maxY),
        options: []
    )

    // Subtle sheen band across upper rim of card
    let sheenGrad = CGGradient(
        colorsSpace: cs,
        colors: [rgba(255, 255, 255, 0.08), rgba(255, 255, 255, 0.0)] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawLinearGradient(
        sheenGrad,
        start: CGPoint(x: cardRect.midX, y: cardRect.minY),
        end: CGPoint(x: cardRect.midX, y: cardRect.minY + 62),
        options: []
    )

    let leftCenter = CGPoint(x: 186, y: 204)
    let rightCenter = CGPoint(x: 474, y: 204)

    // Soft emerald spotlight behind FolderMint.app
    drawRadialGlow(
        in: ctx,
        center: leftCenter,
        radius: 112,
        inner: rgba(52, 211, 153, 0.24),
        mid: rgba(45, 212, 191, 0.08),
        outer: rgba(45, 212, 191, 0.0)
    )
    // Soft sky-blue spotlight behind Applications folder
    drawRadialGlow(
        in: ctx,
        center: rightCenter,
        radius: 112,
        inner: rgba(56, 189, 248, 0.22),
        mid: rgba(59, 130, 246, 0.08),
        outer: rgba(59, 130, 246, 0.0)
    )

    // Subtle dashed drop-zone behind Applications (wide enough for macOS folder + alias badge)
    let dropWellW: CGFloat = 148
    let dropWellH: CGFloat = 124
    let rightWellRect = CGRect(
        x: rightCenter.x - dropWellW * 0.5,
        y: rightCenter.y - dropWellH * 0.5,
        width: dropWellW,
        height: dropWellH
    )
    let rightWellPath = makeSquirclePath(in: rightWellRect, radius: 26)
    ctx.saveGState()
    ctx.addPath(rightWellPath)
    ctx.setFillColor(rgba(56, 189, 248, 0.05))
    ctx.fillPath()
    ctx.addPath(rightWellPath)
    ctx.setStrokeColor(rgba(125, 211, 252, 0.30))
    ctx.setLineWidth(1.4)
    ctx.setLineDash(phase: 0, lengths: [5.5, 5.5])
    ctx.strokePath()
    ctx.restoreGState()

    // Subtle grounding slot behind FolderMint.app (solid hairline ring, very quiet)
    let leftWellRect = CGRect(
        x: leftCenter.x - dropWellW * 0.5,
        y: leftCenter.y - dropWellH * 0.5,
        width: dropWellW,
        height: dropWellH
    )
    let leftWellPath = makeSquirclePath(in: leftWellRect, radius: 26)
    ctx.saveGState()
    ctx.addPath(leftWellPath)
    ctx.setFillColor(rgba(45, 212, 191, 0.045))
    ctx.fillPath()
    ctx.addPath(leftWellPath)
    ctx.setStrokeColor(rgba(94, 234, 212, 0.16))
    ctx.setLineWidth(1.0)
    ctx.strokePath()
    ctx.restoreGState()

    // Frosted mint-white label pills behind Finder's icon labels.
    // macOS Finder renders icon labels in black text over custom DMG background images
    // in both Light Mode and Dark Mode — these high-contrast pills guarantee effortless legibility.
    let labelStripY: CGFloat = 270
    let labelW: CGFloat = 116
    let labelH: CGFloat = 24
    let leftPill = CGRect(x: leftCenter.x - labelW * 0.5, y: labelStripY, width: labelW, height: labelH)
    let rightPill = CGRect(x: rightCenter.x - labelW * 0.5, y: labelStripY, width: labelW, height: labelH)
    for pill in [leftPill, rightPill] {
        let p = CGPath(roundedRect: pill, cornerWidth: labelH * 0.5, cornerHeight: labelH * 0.5, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 3), blur: 10, color: rgba(0, 0, 0, 0.28))
        ctx.addPath(p)
        ctx.setFillColor(rgba(236, 253, 245, 0.94))
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        let pillGrad = CGGradient(
            colorsSpace: cs,
            colors: [rgba(255, 255, 255, 0.96), rgba(217, 246, 237, 0.92)] as CFArray,
            locations: [0.0, 1.0]
        )!
        ctx.drawLinearGradient(
            pillGrad,
            start: CGPoint(x: pill.midX, y: pill.minY),
            end: CGPoint(x: pill.midX, y: pill.maxY),
            options: []
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.setStrokeColor(rgba(255, 255, 255, 0.65))
        ctx.setLineWidth(0.9)
        ctx.strokePath()
        ctx.restoreGState()
    }

    ctx.restoreGState() // end card clip

    // Card outer hairline stroke with subtle gradient brightness
    ctx.saveGState()
    ctx.addPath(cardPath)
    ctx.setStrokeColor(rgba(153, 246, 228, 0.18))
    ctx.setLineWidth(1.0)
    ctx.strokePath()
    ctx.restoreGState()

    // 7. Sculpted luminous drag-arrow between the two icons (x: 278..382, y: 204)
    let arrowY: CGFloat = 204
    let trackStartX: CGFloat = 278
    let trackEndX: CGFloat = 374
    let centerX = (trackStartX + trackEndX) * 0.5 + 4

    // Soft glow behind arrow track
    drawRadialGlow(
        in: ctx,
        center: CGPoint(x: centerX, y: arrowY),
        radius: 56,
        inner: rgba(45, 212, 191, 0.22),
        outer: rgba(45, 212, 191, 0.0)
    )

    // Progressive motion dots leading into the sleek pill arrow
    let dotXs: [(CGFloat, CGFloat, CGFloat)] = [
        (274, 2.2, 0.22),
        (285, 2.6, 0.36),
        (297, 3.0, 0.54),
    ]
    for (dx, r, a) in dotXs {
        ctx.setFillColor(rgba(94, 234, 212, a))
        ctx.fillEllipse(in: CGRect(x: dx - r, y: arrowY - r, width: r * 2, height: r * 2))
    }

    // Main tapered gradient shaft
    let shaftPath = CGMutablePath()
    let sStart: CGFloat = 308
    let sEnd: CGFloat = 368
    shaftPath.move(to: CGPoint(x: sStart, y: arrowY - 2.0))
    shaftPath.addLine(to: CGPoint(x: sEnd, y: arrowY - 2.4))
    shaftPath.addLine(to: CGPoint(x: sEnd, y: arrowY + 2.4))
    shaftPath.addLine(to: CGPoint(x: sStart, y: arrowY + 2.0))
    shaftPath.closeSubpath()

    ctx.saveGState()
    ctx.addPath(shaftPath)
    ctx.clip()
    let arrowGrad = CGGradient(
        colorsSpace: cs,
        colors: [rgba(45, 212, 191, 0.65), rgba(110, 231, 183, 0.96), rgba(125, 211, 252, 0.96)] as CFArray,
        locations: [0.0, 0.6, 1.0]
    )!
    ctx.drawLinearGradient(
        arrowGrad,
        start: CGPoint(x: sStart, y: arrowY),
        end: CGPoint(x: sEnd + 16, y: arrowY),
        options: []
    )
    ctx.restoreGState()

    // Rounded cap on left end of shaft
    ctx.setFillColor(rgba(45, 212, 191, 0.65))
    ctx.fillEllipse(in: CGRect(x: sStart - 2, y: arrowY - 2, width: 4, height: 4))

    // Crisp chevron arrowhead
    let headPath = CGMutablePath()
    headPath.move(to: CGPoint(x: sEnd - 8, y: arrowY - 12))
    headPath.addLine(to: CGPoint(x: sEnd + 8, y: arrowY))
    headPath.addLine(to: CGPoint(x: sEnd - 8, y: arrowY + 12))
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: 10, color: rgba(94, 234, 212, 0.55))
    ctx.addPath(headPath)
    ctx.setStrokeColor(rgba(167, 243, 208, 0.96))
    ctx.setLineWidth(3.6)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.strokePath()
    ctx.restoreGState()

    // Tiny subtle label beneath the arrow
    let dragCaption = makeAttributedLine("DRAG TO INSTALL", size: 8.6, weight: .semibold, color: rgba(153, 246, 228, 0.62), tracking: 1.0)
    drawCenteredLine(dragCaption, in: ctx, centerX: 330, baselineY: 236)

    // 8. Footer: 3 understated step badges + quiet website line
    let steps = ["Drag to Applications", "Open FolderMint", "Customize any folder"]
    let stepBadgeD: CGFloat = 15.5
    let stepGap: CGFloat = 22
    let stepInnerGap: CGFloat = 6.5

    var stepWidths: [CGFloat] = []
    var stepLines: [CTLine] = []
    var numLines: [CTLine] = []
    for (idx, label) in steps.enumerated() {
        let l = makeAttributedLine(label, size: 11.2, weight: .medium, color: rgba(214, 242, 235, 0.72), tracking: 0.0)
        let n = makeAttributedLine("\(idx + 1)", size: 9.2, weight: .bold, color: rgba(94, 234, 212))
        stepLines.append(l)
        numLines.append(n)
        stepWidths.append(stepBadgeD + stepInnerGap + lineWidth(l))
    }
    let totalStepsW = stepWidths.reduce(0, +) + stepGap * CGFloat(steps.count - 1)
    var curX = (widthPt - totalStepsW) * 0.5
    let stepCenterY: CGFloat = 372

    for i in 0..<steps.count {
        let badgeRect = CGRect(x: curX, y: stepCenterY - stepBadgeD * 0.5, width: stepBadgeD, height: stepBadgeD)
        ctx.saveGState()
        ctx.setFillColor(rgba(45, 212, 191, 0.14))
        ctx.fillEllipse(in: badgeRect)
        ctx.setStrokeColor(rgba(94, 234, 212, 0.34))
        ctx.setLineWidth(0.9)
        ctx.strokeEllipse(in: badgeRect)
        ctx.restoreGState()

        drawCenteredLine(numLines[i], in: ctx, centerX: badgeRect.midX, baselineY: stepCenterY + 3.2)
        drawLine(stepLines[i], in: ctx, x: curX + stepBadgeD + stepInnerGap, baselineY: stepCenterY + 3.8)
        curX += stepWidths[i]

        if i < steps.count - 1 {
            let dotX = curX + stepGap * 0.5
            ctx.setFillColor(rgba(153, 246, 228, 0.25))
            ctx.fillEllipse(in: CGRect(x: dotX - 1.25, y: stepCenterY - 1.25, width: 2.5, height: 2.5))
            curX += stepGap
        }
    }

    let footerLine = makeAttributedLine(
        "\(opts.tagline)  •  \(opts.website)",
        size: 10.4,
        weight: .regular,
        color: rgba(190, 224, 216, 0.56),
        tracking: 0.15
    )
    drawCenteredLine(footerLine, in: ctx, centerX: widthPt * 0.5, baselineY: 407)

    // 9. Ultra-subtle film grain overlay so dark gradients never band
    let noise = makeNoisePattern(size: 128)
    ctx.saveGState()
    ctx.setAlpha(0.022)
    ctx.setBlendMode(.overlay)
    let tileRect = CGRect(x: 0, y: 0, width: 128, height: 128)
    ctx.draw(noise, in: tileRect, byTiling: true)
    ctx.restoreGState()

    // 10. Delicate top inner edge highlight
    ctx.saveGState()
    ctx.setStrokeColor(rgba(167, 243, 208, 0.10))
    ctx.setLineWidth(1.0)
    ctx.move(to: CGPoint(x: 0, y: 0.5))
    ctx.addLine(to: CGPoint(x: widthPt, y: 0.5))
    ctx.strokePath()
    ctx.restoreGState()

    return ctx
}

func loadCGImage(at path: String) -> CGImage? {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else { return nil }
    return CGImageSourceCreateImageAtIndex(src, 0, nil)
}

func renderVolumeIcon(size: Int, appIcon: CGImage) -> CGContext {
    let s = CGFloat(size)
    let ctx = makeBitmapContext(width: size, height: size, scale: 1.0)
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!

    // Modern macOS removable installer disk silhouette:
    // Sleek dark-emerald-to-mint brushed aluminum drive chassis with FolderMint app icon seated on top.
    let driveW = s * 0.78
    let driveH = s * 0.80
    let driveX = (s - driveW) * 0.5
    let driveY = s * 0.11
    let driveRect = CGRect(x: driveX, y: driveY, width: driveW, height: driveH)
    let drivePath = makeSquirclePath(in: driveRect, radius: s * 0.18)

    // Soft drop shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: s * 0.025), blur: s * 0.045, color: rgba(0, 0, 0, 0.34))
    ctx.addPath(drivePath)
    ctx.setFillColor(rgba(10, 32, 30))
    ctx.fillPath()
    ctx.restoreGState()

    // Drive body gradient
    ctx.saveGState()
    ctx.addPath(drivePath)
    ctx.clip()

    let bodyGrad = CGGradient(
        colorsSpace: cs,
        colors: [rgba(22, 66, 61), rgba(10, 33, 30), rgba(7, 22, 20)] as CFArray,
        locations: [0.0, 0.65, 1.0]
    )!
    ctx.drawLinearGradient(
        bodyGrad,
        start: CGPoint(x: driveRect.midX, y: driveRect.minY),
        end: CGPoint(x: driveRect.midX, y: driveRect.maxY),
        options: []
    )

    // Top mint sheen
    drawRadialGlow(
        in: ctx,
        center: CGPoint(x: s * 0.5, y: driveRect.minY + s * 0.08),
        radius: s * 0.44,
        inner: rgba(94, 234, 212, 0.28),
        outer: rgba(94, 234, 212, 0.0)
    )

    // Subtle metallic bottom disk rim (conveys "installer volume" distinctly from the app icon)
    let rimH = s * 0.13
    let rimRect = CGRect(x: driveRect.minX, y: driveRect.maxY - rimH, width: driveRect.width, height: rimH)
    let rimGrad = CGGradient(
        colorsSpace: cs,
        colors: [rgba(45, 92, 86, 0.90), rgba(19, 46, 43, 0.96)] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawLinearGradient(
        rimGrad,
        start: CGPoint(x: rimRect.midX, y: rimRect.minY),
        end: CGPoint(x: rimRect.midX, y: rimRect.maxY),
        options: []
    )
    // Rim divider line
    ctx.setStrokeColor(rgba(153, 246, 228, 0.25))
    ctx.setLineWidth(max(1.0, s * 0.004))
    ctx.move(to: CGPoint(x: rimRect.minX, y: rimRect.minY))
    ctx.addLine(to: CGPoint(x: rimRect.maxX, y: rimRect.minY))
    ctx.strokePath()

    // Small glowing mint indicator dot centered on the bottom rim
    let ledR = s * 0.018
    let ledCenter = CGPoint(x: driveRect.midX, y: rimRect.midY)
    drawRadialGlow(in: ctx, center: ledCenter, radius: ledR * 3.0, inner: rgba(94, 234, 212, 0.65), outer: rgba(94, 234, 212, 0.0))
    ctx.setFillColor(rgba(167, 243, 208, 0.96))
    ctx.fillEllipse(in: CGRect(x: ledCenter.x - ledR, y: ledCenter.y - ledR, width: ledR * 2, height: ledR * 2))

    ctx.restoreGState()

    // Outer subtle rim stroke
    ctx.saveGState()
    ctx.addPath(drivePath)
    ctx.setStrokeColor(rgba(153, 246, 228, 0.30))
    ctx.setLineWidth(max(1.0, s * 0.008))
    ctx.strokePath()
    ctx.restoreGState()

    // Draw the real FolderMint icon centered in the upper drive face (unflipping image vertically)
    let iconSize = s * 0.56
    let iconRect = CGRect(x: (s - iconSize) * 0.5, y: driveRect.minY + s * 0.055, width: iconSize, height: iconSize)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: s * 0.015), blur: s * 0.035, color: rgba(0, 0, 0, 0.42))
    ctx.translateBy(x: 0, y: iconRect.minY + iconRect.maxY)
    ctx.scaleBy(x: 1, y: -1)
    ctx.draw(appIcon, in: iconRect)
    ctx.restoreGState()

    return ctx
}

@discardableResult
func runProcess(_ launchPath: String, _ args: [String]) throws -> Int32 {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: launchPath)
    p.arguments = args
    try p.run()
    p.waitUntilExit()
    if p.terminationStatus != 0 {
        throw NSError(domain: "DMGAssets", code: Int(p.terminationStatus), userInfo: [
            NSLocalizedDescriptionKey: "\(launchPath) \(args.joined(separator: " ")) failed with status \(p.terminationStatus)"
        ])
    }
    return p.terminationStatus
}

// MARK: - Main

let opts = parseArgs()
let fm = FileManager.default
let outURL = URL(fileURLWithPath: opts.outDir, isDirectory: true)
try fm.createDirectory(at: outURL, withIntermediateDirectories: true)

let tempDir = fm.temporaryDirectory.appendingPathComponent("foldermint_dmg_assets_\(UUID().uuidString)", isDirectory: true)
try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
defer { try? fm.removeItem(at: tempDir) }

let widthPt: CGFloat = 660
let heightPt: CGFloat = 440

let bg1xURL = tempDir.appendingPathComponent("background.png")
let bg2xURL = tempDir.appendingPathComponent("background@2x.png")
let bgTiffURL = outURL.appendingPathComponent("background.tiff")

let ctx1x = renderBackground(widthPt: widthPt, heightPt: heightPt, scale: 1.0, opts: opts)
try savePNG(ctx1x, to: bg1xURL, dpi: 72.0)

let ctx2x = renderBackground(widthPt: widthPt, heightPt: heightPt, scale: 2.0, opts: opts)
try savePNG(ctx2x, to: bg2xURL, dpi: 144.0)

// Combine 1x + 2x into HiDPI multi-representation TIFF (Apple's recommended DMG background format).
try runProcess("/usr/bin/tiffutil", ["-cathidpicheck", bg1xURL.path, bg2xURL.path, "-out", bgTiffURL.path])

// Generate multi-resolution VolumeIcon.icns from the real AppIcon.
guard let appIcon = loadCGImage(at: opts.appIconPath) else {
    fputs("Could not load app icon at \(opts.appIconPath)\n", stderr)
    exit(1)
}

let iconsetURL = tempDir.appendingPathComponent("VolumeIcon.iconset", isDirectory: true)
try fm.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

let iconSpecs: [(String, Int, CGFloat)] = [
    ("icon_16x16.png", 16, 72.0),
    ("icon_16x16@2x.png", 32, 144.0),
    ("icon_32x32.png", 32, 72.0),
    ("icon_32x32@2x.png", 64, 144.0),
    ("icon_128x128.png", 128, 72.0),
    ("icon_128x128@2x.png", 256, 144.0),
    ("icon_256x256.png", 256, 72.0),
    ("icon_256x256@2x.png", 512, 144.0),
    ("icon_512x512.png", 512, 72.0),
    ("icon_512x512@2x.png", 1024, 144.0),
]

for (filename, px, dpi) in iconSpecs {
    let iconCtx = renderVolumeIcon(size: px, appIcon: appIcon)
    try savePNG(iconCtx, to: iconsetURL.appendingPathComponent(filename), dpi: dpi)
}

let icnsURL = outURL.appendingPathComponent("VolumeIcon.icns")
try runProcess("/usr/bin/iconutil", ["-c", "icns", iconsetURL.path, "-o", icnsURL.path])

if let previewDir = opts.previewDir {
    let prevURL = URL(fileURLWithPath: previewDir, isDirectory: true)
    try fm.createDirectory(at: prevURL, withIntermediateDirectories: true)
    try? fm.removeItem(at: prevURL.appendingPathComponent("background_2x.png"))
    try fm.copyItem(at: bg2xURL, to: prevURL.appendingPathComponent("background_2x.png"))
    try? fm.removeItem(at: prevURL.appendingPathComponent("volume_icon_512.png"))
    try fm.copyItem(at: iconsetURL.appendingPathComponent("icon_512x512.png"), to: prevURL.appendingPathComponent("volume_icon_512.png"))
}

print("Generated DMG assets:")
print("  \(bgTiffURL.path)")
print("  \(icnsURL.path)")
