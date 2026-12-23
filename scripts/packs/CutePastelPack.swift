import AppKit
import CoreGraphics
import CoreText
import Foundation

enum CutePastelPack {
    private struct Palette {
        let backTop: RGB
        let backBottom: RGB
        let frontTop: RGB
        let frontMid: RGB
        let frontBottom: RGB
        let sheetTint: RGB
        let sheetAccent: RGB
        let glow: RGB
        let stitch: RGB
        let sparkle: RGB
        let noiseSeed: UInt64
    }

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packID = "pack-cute-pastel"
        let category = "Cute & Pastel"
        let coverRel = "IconPacks/Covers/cute-pastel-cover.png"

        let pack = PackSpec(
            id: packID,
            name: "Cute & Pastel",
            description: "Ten soft, joyful pastel folders featuring clouds, bows, sparkles, berries, hearts, and cozy vibes.",
            coverImagePath: coverRel,
            isPaid: true,
            sortOrder: 15
        )

        let definitions: [(id: String, name: String, render: () -> CGImage)] = [
            ("pastel-cloud", "Daydream", renderDaydream),
            ("pastel-bow", "Ribbon Bow", renderRibbonBow),
            ("pastel-strawberry", "Berry Milk", renderBerryMilk),
            ("pastel-star", "Starlight", renderStarlight),
            ("pastel-boba", "Boba Tea", renderBobaTea),
            ("pastel-heart", "Sweetheart", renderSweetheart),
            ("pastel-cat", "Kitty", renderKitty),
            ("pastel-bear", "Teddy", renderTeddy),
            ("pastel-tulip", "Soft Mint", renderSoftMint),
            ("pastel-moon", "Sleepy Moon", renderSleepyMoon),
        ]

        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var imageByID: [String: CGImage] = [:]

        for def in definitions {
            let relPath = "IconPacks/CutePastel/\(def.id).png"
            let spec = IconSpec(
                id: def.id,
                name: def.name,
                category: category,
                packID: packID,
                imagePath: relPath,
                isPaid: true
            )
            let image = def.render()
            try savePNG(image, to: resourcesDir.appendingPathComponent(relPath))
            specs.append(spec)
            rendered.append((def.id, image))
            imageByID[def.id] = image
        }

        let coverImages = [
            imageByID["pastel-cloud"]!,
            imageByID["pastel-boba"]!,
            imageByID["pastel-bow"]!,
        ]
        let cover = renderCover(
            bgTop: 0xFFF0F6,
            bgBottom: 0xDCEBFF,
            accentGlow: 0xFFD4E5,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("cute-pastel-cover.png"))

        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Shared Pastel Folder Shell

    private static func drawPastelShell(
        _ ctx: CGContext,
        palette: Palette,
        stripedSheet: Bool = false,
        polkaDots: Bool = false,
        dashedTrim: Bool = false
    ) {
        drawAmbientFolderShadow(ctx)

        let back = folderBackPath()
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [palette.backTop, palette.backBottom],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.42), RGB(0xFFFFFF, alpha: 0.0)],
            center: CGPoint(x: 245, y: 808),
            radius: 260
        )
        addSubtleNoise(ctx, rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom), opacity: 0.028, seed: palette.noiseSeed)
        ctx.restoreGState()

        // Crisp 2px dark border on light pastel back shell so it separates cleanly on light Finder backgrounds.
        ctx.saveGState()
        ctx.addPath(back)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Subtle inner tab highlight
        drawBackLipRim(ctx, path: back, alpha: 0.50)

        // Peeking pastel stationery card
        let sheetRect = CGRect(x: 122, y: 540, width: 780, height: 222)
        drawPaperSheet(ctx, rect: sheetRect, tint: palette.sheetTint, corner: 30)
        ctx.saveGState()
        let sheetPath = CGPath(roundedRect: sheetRect, cornerWidth: 30, cornerHeight: 30, transform: nil)
        ctx.addPath(sheetPath)
        ctx.clip()
        if stripedSheet {
            var sx = sheetRect.minX - 20
            ctx.setFillColor(palette.sheetAccent.alpha(0.35).cg)
            while sx < sheetRect.maxX + 20 {
                ctx.fill(CGRect(x: sx, y: sheetRect.minY, width: 18, height: sheetRect.height))
                sx += 44
            }
        } else {
            ctx.setFillColor(palette.sheetAccent.alpha(0.45).cg)
            ctx.fill(CGRect(x: sheetRect.minX, y: sheetRect.maxY - 22, width: sheetRect.width, height: 22))
        }
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(sheetPath)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.06).cg)
        ctx.setLineWidth(1.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Front panel
        let front = folderFrontPath(topY: folderFrontTop, insetX: 0, insetBottom: 0, cornerRadius: 58)
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [palette.frontTop, palette.frontMid, palette.frontBottom],
            locations: [0.0, 0.55, 1.0],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        // Soft pillowy upper dome light
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.45), RGB(0xFFFFFF, alpha: 0.0)],
            center: CGPoint(x: 512, y: 690),
            radius: 470
        )
        // Center pastel halo for artwork readability
        drawRadialGradient(
            ctx,
            colors: [palette.glow, palette.glow.alpha(0.0)],
            center: CGPoint(x: 512, y: 428),
            radius: 300
        )

        if polkaDots {
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.24).cg)
            let cols = 9
            let rows = 6
            for r in 0..<rows {
                for c in 0..<cols {
                    let offset: CGFloat = (r % 2 == 0) ? 0 : 52
                    let px = folderLeft + 34 + CGFloat(c) * 104 + offset
                    let py = folderBottom + 36 + CGFloat(r) * 92
                    ctx.addEllipse(in: CGRect(x: px - 8, y: py - 8, width: 16, height: 16))
                }
            }
            ctx.fillPath()
        }

        // Bottom blush depth cushion
        drawLinearGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.06)],
            start: CGPoint(x: 512, y: folderBottom + 110),
            end: CGPoint(x: 512, y: folderBottom)
        )
        addSubtleNoise(ctx, rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom), opacity: 0.032, seed: palette.noiseSeed &+ 13)
        ctx.restoreGState()

        if dashedTrim {
            drawStitching(
                ctx,
                rect: CGRect(x: folderLeft + 26, y: folderBottom + 26, width: (folderRight - folderLeft) - 52, height: (folderFrontTop - folderBottom) - 52),
                cornerRadius: 40,
                color: palette.stitch,
                lineWidth: 3.5,
                dash: [12, 11]
            )
        }

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.68, borderAlpha: 0.50)

        // Subtle 2px outer dark border for crisp separation on light Finder backgrounds.
        ctx.saveGState()
        ctx.addPath(front)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - Cute Drawing Helpers

    private static func drawFourPointSparkle(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: RGB, glowAlpha: CGFloat = 0.0) {
        if glowAlpha > 0 {
            ctx.saveGState()
            drawRadialGradient(
                ctx,
                colors: [color.alpha(glowAlpha), color.alpha(0.0)],
                center: center,
                radius: radius * 1.9
            )
            ctx.restoreGState()
        }
        let p = CGMutablePath()
        let inner = radius * 0.24
        p.move(to: CGPoint(x: center.x, y: center.y + radius))
        p.addQuadCurve(to: CGPoint(x: center.x + radius, y: center.y), control: CGPoint(x: center.x + inner, y: center.y + inner))
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - radius), control: CGPoint(x: center.x + inner, y: center.y - inner))
        p.addQuadCurve(to: CGPoint(x: center.x - radius, y: center.y), control: CGPoint(x: center.x - inner, y: center.y - inner))
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + radius), control: CGPoint(x: center.x - inner, y: center.y + inner))
        p.closeSubpath()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawCuteBlushAndFace(
        _ ctx: CGContext,
        center: CGPoint,
        eyeSpread: CGFloat,
        eyeRadius: CGFloat,
        smileWidth: CGFloat,
        cheekColor: RGB = RGB(0xFF9EB5, alpha: 0.58),
        inkColor: RGB = RGB(0x6B4E57),
        eyeYOffset: CGFloat = 6,
        smileYOffset: CGFloat = -6
    ) {
        // Rosy oval cheeks
        ctx.saveGState()
        ctx.setFillColor(cheekColor.cg)
        let cheekW = eyeRadius * 2.8
        let cheekH = eyeRadius * 1.55
        ctx.addEllipse(in: CGRect(x: center.x - eyeSpread - cheekW * 0.65, y: center.y + eyeYOffset - eyeRadius * 2.15, width: cheekW, height: cheekH))
        ctx.addEllipse(in: CGRect(x: center.x + eyeSpread - cheekW * 0.35, y: center.y + eyeYOffset - eyeRadius * 2.15, width: cheekW, height: cheekH))
        ctx.fillPath()
        ctx.restoreGState()

        // Button eyes + white catchlights
        ctx.saveGState()
        ctx.setFillColor(inkColor.cg)
        for sign: CGFloat in [-1, 1] {
            let ex = center.x + sign * eyeSpread
            let ey = center.y + eyeYOffset
            ctx.addEllipse(in: CGRect(x: ex - eyeRadius, y: ey - eyeRadius, width: eyeRadius * 2, height: eyeRadius * 2))
        }
        ctx.fillPath()

        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.92).cg)
        for sign: CGFloat in [-1, 1] {
            let ex = center.x + sign * eyeSpread - eyeRadius * 0.30
            let ey = center.y + eyeYOffset + eyeRadius * 0.32
            let cr = eyeRadius * 0.34
            ctx.addEllipse(in: CGRect(x: ex - cr, y: ey - cr, width: cr * 2, height: cr * 2))
        }
        ctx.fillPath()
        ctx.restoreGState()

        // Tiny curved smile
        ctx.saveGState()
        ctx.move(to: CGPoint(x: center.x - smileWidth, y: center.y + smileYOffset))
        ctx.addQuadCurve(
            to: CGPoint(x: center.x + smileWidth, y: center.y + smileYOffset),
            control: CGPoint(x: center.x, y: center.y + smileYOffset - smileWidth * 0.95)
        )
        ctx.setStrokeColor(inkColor.cg)
        ctx.setLineWidth(max(4.5, eyeRadius * 0.56))
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func makeHeartPath(center: CGPoint, size: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let w = size
        let h = size * 0.92
        p.move(to: CGPoint(x: center.x, y: center.y - h * 0.58))
        p.addCurve(
            to: CGPoint(x: center.x - w * 0.58, y: center.y + h * 0.14),
            control1: CGPoint(x: center.x - w * 0.18, y: center.y - h * 0.42),
            control2: CGPoint(x: center.x - w * 0.58, y: center.y - h * 0.16)
        )
        p.addCurve(
            to: CGPoint(x: center.x, y: center.y + h * 0.32),
            control1: CGPoint(x: center.x - w * 0.58, y: center.y + h * 0.56),
            control2: CGPoint(x: center.x - w * 0.08, y: center.y + h * 0.60)
        )
        p.addCurve(
            to: CGPoint(x: center.x + w * 0.58, y: center.y + h * 0.14),
            control1: CGPoint(x: center.x + w * 0.08, y: center.y + h * 0.60),
            control2: CGPoint(x: center.x + w * 0.58, y: center.y + h * 0.56)
        )
        p.addCurve(
            to: CGPoint(x: center.x, y: center.y - h * 0.58),
            control1: CGPoint(x: center.x + w * 0.58, y: center.y - h * 0.16),
            control2: CGPoint(x: center.x + w * 0.18, y: center.y - h * 0.42)
        )
        p.closeSubpath()
        return p
    }

    private static func makeCloudPath(center: CGPoint, scale: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let bx = center.x
        let by = center.y - 54 * scale
        // Clean single-contour fluffy cloud with smooth continuous outer arcs.
        p.move(to: CGPoint(x: bx - 122 * scale, y: by))
        p.addLine(to: CGPoint(x: bx + 124 * scale, y: by))
        p.addCurve(
            to: CGPoint(x: bx + 148 * scale, y: by + 84 * scale),
            control1: CGPoint(x: bx + 186 * scale, y: by),
            control2: CGPoint(x: bx + 194 * scale, y: by + 76 * scale)
        )
        p.addCurve(
            to: CGPoint(x: bx + 54 * scale, y: by + 138 * scale),
            control1: CGPoint(x: bx + 148 * scale, y: by + 142 * scale),
            control2: CGPoint(x: bx + 92 * scale, y: by + 162 * scale)
        )
        p.addCurve(
            to: CGPoint(x: bx - 72 * scale, y: by + 134 * scale),
            control1: CGPoint(x: bx + 26 * scale, y: by + 188 * scale),
            control2: CGPoint(x: bx - 58 * scale, y: by + 186 * scale)
        )
        p.addCurve(
            to: CGPoint(x: bx - 150 * scale, y: by + 74 * scale),
            control1: CGPoint(x: bx - 120 * scale, y: by + 142 * scale),
            control2: CGPoint(x: bx - 160 * scale, y: by + 114 * scale)
        )
        p.addCurve(
            to: CGPoint(x: bx - 122 * scale, y: by),
            control1: CGPoint(x: bx - 194 * scale, y: by + 56 * scale),
            control2: CGPoint(x: bx - 178 * scale, y: by)
        )
        p.closeSubpath()
        return p
    }

    private static func drawPillowyStar(_ ctx: CGContext, center: CGPoint, outer: CGFloat, inner: CGFloat, roundness: CGFloat, fillTop: RGB, fillBottom: RGB, rim: RGB, angle: CGFloat = 0) {
        let star = drawStarPath(center: .zero, outerRadius: outer, innerRadius: inner, points: 5)
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: angle)

        // Soft drop shadow
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 22, color: RGB(0xA47632, alpha: 0.22).cg)
        ctx.addPath(star)
        ctx.setStrokeColor(fillBottom.cg)
        ctx.setLineWidth(roundness)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.drawPath(using: .fillStroke)
        ctx.restoreGState()

        // Create stroked rounded star silhouette to fill with smooth gradient
        let stroked = star.copy(strokingWithWidth: roundness, lineCap: .round, lineJoin: .round, miterLimit: 2)
        let unionPath = CGMutablePath()
        unionPath.addPath(star)
        unionPath.addPath(stroked)

        ctx.saveGState()
        ctx.addPath(unionPath)
        ctx.clip(using: .winding)
        drawLinearGradient(
            ctx,
            colors: [fillTop, fillBottom],
            start: CGPoint(x: -outer * 0.3, y: outer),
            end: CGPoint(x: outer * 0.3, y: -outer)
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.65), RGB(0xFFFFFF, alpha: 0.0)],
            center: CGPoint(x: -outer * 0.22, y: outer * 0.35),
            radius: outer * 0.85
        )
        ctx.restoreGState()

        // Delicate bright rim highlight
        ctx.addPath(stroked)
        ctx.setStrokeColor(rim.cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawTextCentered(_ ctx: CGContext, text: String, center: CGPoint, font: NSFont, color: RGB, angle: CGFloat = 0) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color.ns,
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attrs))
        let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: angle)
        ctx.textMatrix = .identity
        ctx.textPosition = CGPoint(x: -bounds.midX, y: -bounds.midY)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    // MARK: - 1. Daydream (pastel-cloud)

    private static func renderDaydream() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawPastelShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xC2E2FF),
                backBottom: RGB(0x9DC9F8),
                frontTop: RGB(0xDEF0FF),
                frontMid: RGB(0xC2E1FF),
                frontBottom: RGB(0xA4CEFA),
                sheetTint: RGB(0xFFFDF8),
                sheetAccent: RGB(0xFFC4D8),
                glow: RGB(0xFFFFFF, alpha: 0.55),
                stitch: RGB(0xFFFFFF, alpha: 0.72),
                sparkle: RGB(0xFFFFFF),
                noiseSeed: 9101
            ),
            polkaDots: true
        )

        // Pastel rainbow arching gracefully behind the fluffy cloud
        let arcCenter = CGPoint(x: 512, y: 372)
        let bands: [(radius: CGFloat, color: RGB)] = [
            (204, RGB(0xFFB3C6)),
            (178, RGB(0xFFD6A5)),
            (152, RGB(0xFFF3B0)),
            (126, RGB(0xB8F2D6)),
            (100, RGB(0xD8C7FF)),
        ]
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x4F78B5, alpha: 0.16).cg)
        for band in bands {
            ctx.addArc(center: arcCenter, radius: band.radius, startAngle: 0.08, endAngle: .pi - 0.08, clockwise: false)
            ctx.setStrokeColor(band.color.cg)
            ctx.setLineWidth(27)
            ctx.setLineCap(.round)
            ctx.strokePath()
        }
        ctx.restoreGState()

        // Fluffy layered cloud sitting in front of rainbow feet
        let cloud = makeCloudPath(center: CGPoint(x: 512, y: 356), scale: 1.06)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x4C79B8, alpha: 0.22).cg)
        ctx.addPath(cloud)
        ctx.setFillColor(RGB(0xFFFFFF).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(cloud)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF), RGB(0xF8FCFF), RGB(0xE1EEFF)],
            locations: [0.0, 0.65, 1.0],
            start: CGPoint(x: 512, y: 510),
            end: CGPoint(x: 512, y: 290)
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.9), RGB(0xFFFFFF, alpha: 0.0)],
            center: CGPoint(x: 458, y: 468),
            radius: 130
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(cloud)
        ctx.setStrokeColor(RGB(0x8FB7E8, alpha: 0.28).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()

        drawCuteBlushAndFace(
            ctx,
            center: CGPoint(x: 512, y: 360),
            eyeSpread: 54,
            eyeRadius: 11,
            smileWidth: 16,
            cheekColor: RGB(0xFFAEC5, alpha: 0.62),
            inkColor: RGB(0x6D6380),
            eyeYOffset: 10,
            smileYOffset: -6
        )

        // Twinkling daydream sparkles
        drawFourPointSparkle(ctx, center: CGPoint(x: 274, y: 528), radius: 22, color: RGB(0xFFFFFF), glowAlpha: 0.45)
        drawFourPointSparkle(ctx, center: CGPoint(x: 752, y: 548), radius: 26, color: RGB(0xFFF7CE), glowAlpha: 0.5)
        drawFourPointSparkle(ctx, center: CGPoint(x: 794, y: 462), radius: 13, color: RGB(0xFFFFFF))
        drawFourPointSparkle(ctx, center: CGPoint(x: 238, y: 422), radius: 14, color: RGB(0xFFF5FA))

        return ctx.makeImage()!
    }

    // MARK: - 2. Ribbon Bow (pastel-bow)

    private static func renderRibbonBow() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawPastelShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xFFC0D4),
                backBottom: RGB(0xF69BB9),
                frontTop: RGB(0xFFE3EC),
                frontMid: RGB(0xFFCBDC),
                frontBottom: RGB(0xFFB3CC),
                sheetTint: RGB(0xFFFBF8),
                sheetAccent: RGB(0xFFD6E4),
                glow: RGB(0xFFF5F8, alpha: 0.65),
                stitch: RGB(0xFFFFFF, alpha: 0.78),
                sparkle: RGB(0xFFFFFF),
                noiseSeed: 9102
            ),
            stripedSheet: true,
            dashedTrim: true
        )

        // Flowing ribbon tails
        for side: CGFloat in [-1, 1] {
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: 512 + side * 26, y: 432))
            tail.addCurve(
                to: CGPoint(x: 512 + side * 144, y: 242),
                control1: CGPoint(x: 512 + side * 98, y: 382),
                control2: CGPoint(x: 512 + side * 138, y: 312)
            )
            tail.addLine(to: CGPoint(x: 512 + side * 92, y: 268))
            tail.addLine(to: CGPoint(x: 512 + side * 72, y: 224))
            tail.addCurve(
                to: CGPoint(x: 512 + side * 4, y: 416),
                control1: CGPoint(x: 512 + side * 58, y: 294),
                control2: CGPoint(x: 512 + side * 34, y: 368)
            )
            tail.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: RGB(0xB85476, alpha: 0.24).cg)
            ctx.addPath(tail)
            ctx.setFillColor(RGB(0xFF8AA9).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(tail)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFF7B9E), RGB(0xFFA9C0), RGB(0xFF88A8)],
                locations: [0.0, 0.55, 1.0],
                start: CGPoint(x: 512 + side * 12, y: 430),
                end: CGPoint(x: 512 + side * 135, y: 230)
            )
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(tail)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.45).cg)
            ctx.setLineWidth(2.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Sculpted satin bow loops
        for side: CGFloat in [-1, 1] {
            let loop = CGMutablePath()
            loop.move(to: CGPoint(x: 512 + side * 26, y: 468))
            loop.addCurve(
                to: CGPoint(x: 512 + side * 204, y: 506),
                control1: CGPoint(x: 512 + side * 108, y: 590),
                control2: CGPoint(x: 512 + side * 212, y: 582)
            )
            loop.addCurve(
                to: CGPoint(x: 512 + side * 190, y: 392),
                control1: CGPoint(x: 512 + side * 208, y: 452),
                control2: CGPoint(x: 512 + side * 206, y: 416)
            )
            loop.addCurve(
                to: CGPoint(x: 512 + side * 24, y: 424),
                control1: CGPoint(x: 512 + side * 150, y: 356),
                control2: CGPoint(x: 512 + side * 80, y: 374)
            )
            loop.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 24, color: RGB(0xB85476, alpha: 0.28).cg)
            ctx.addPath(loop)
            ctx.setFillColor(RGB(0xFF94B2).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(loop)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFD9E4), RGB(0xFF9CB8), RGB(0xF06E93)],
                locations: [0.0, 0.52, 1.0],
                start: CGPoint(x: 512 + side * 120, y: 580),
                end: CGPoint(x: 512 + side * 110, y: 360)
            )
            // Satin inner pleat crease
            let crease = CGMutablePath()
            crease.move(to: CGPoint(x: 512 + side * 42, y: 446))
            crease.addQuadCurve(
                to: CGPoint(x: 512 + side * 144, y: 444),
                control: CGPoint(x: 512 + side * 96, y: 428)
            )
            ctx.addPath(crease)
            ctx.setStrokeColor(RGB(0xC94C72, alpha: 0.36).cg)
            ctx.setLineWidth(11)
            ctx.setLineCap(.round)
            ctx.strokePath()

            // Specular ribbon sheen
            let sheen = CGMutablePath()
            sheen.move(to: CGPoint(x: 512 + side * 66, y: 512))
            sheen.addQuadCurve(
                to: CGPoint(x: 512 + side * 162, y: 516),
                control: CGPoint(x: 512 + side * 118, y: 540)
            )
            ctx.addPath(sheen)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.52).cg)
            ctx.setLineWidth(12)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(loop)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.55).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Plump central knot
        let knotRect = CGRect(x: 468, y: 396, width: 88, height: 98)
        let knotPath = CGPath(roundedRect: knotRect, cornerWidth: 34, cornerHeight: 34, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0xA83F62, alpha: 0.30).cg)
        ctx.addPath(knotPath)
        ctx.setFillColor(RGB(0xFF8AA9).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(knotPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFE5EE), RGB(0xFF9AB7), RGB(0xEA688E)],
            locations: [0.0, 0.50, 1.0],
            start: CGPoint(x: 512, y: knotRect.maxY),
            end: CGPoint(x: 512, y: knotRect.minY)
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(knotPath)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.65).cg)
        ctx.setLineWidth(2.8)
        ctx.strokePath()
        ctx.restoreGState()

        // Pearl sheen sparkles
        drawFourPointSparkle(ctx, center: CGPoint(x: 310, y: 562), radius: 22, color: RGB(0xFFFFFF), glowAlpha: 0.45)
        drawFourPointSparkle(ctx, center: CGPoint(x: 726, y: 556), radius: 18, color: RGB(0xFFF6C9), glowAlpha: 0.42)
        drawFourPointSparkle(ctx, center: CGPoint(x: 688, y: 274), radius: 16, color: RGB(0xFFFFFF))

        return ctx.makeImage()!
    }

    // MARK: - 3. Berry Milk (pastel-strawberry)

    private static func renderBerryMilk() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawPastelShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xFFD5DF),
                backBottom: RGB(0xF8B4C6),
                frontTop: RGB(0xFFF3F6),
                frontMid: RGB(0xFFE0E8),
                frontBottom: RGB(0xFFCBD8),
                sheetTint: RGB(0xFFFDFB),
                sheetAccent: RGB(0xA9DEC0),
                glow: RGB(0xFFFFFF, alpha: 0.72),
                stitch: RGB(0xFF99B2, alpha: 0.48),
                sparkle: RGB(0xFFFFFF),
                noiseSeed: 9103
            ),
            stripedSheet: true,
            dashedTrim: true
        )

        // Creamy milk halo splash behind strawberry
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: 360, y: 266, width: 304, height: 294))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.65).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Plump pastel strawberry body
        let berry = CGMutablePath()
        berry.move(to: CGPoint(x: 512, y: 256))
        berry.addCurve(
            to: CGPoint(x: 374, y: 444),
            control1: CGPoint(x: 424, y: 262),
            control2: CGPoint(x: 364, y: 348)
        )
        berry.addCurve(
            to: CGPoint(x: 512, y: 526),
            control1: CGPoint(x: 382, y: 514),
            control2: CGPoint(x: 446, y: 530)
        )
        berry.addCurve(
            to: CGPoint(x: 650, y: 444),
            control1: CGPoint(x: 578, y: 530),
            control2: CGPoint(x: 642, y: 514)
        )
        berry.addCurve(
            to: CGPoint(x: 512, y: 256),
            control1: CGPoint(x: 660, y: 348),
            control2: CGPoint(x: 600, y: 262)
        )
        berry.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0xBF4B6B, alpha: 0.28).cg)
        ctx.addPath(berry)
        ctx.setFillColor(RGB(0xFF7B98).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(berry)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFB4C5), RGB(0xFF7695), RGB(0xEC4E74)],
            center: CGPoint(x: 462, y: 468),
            radius: 260
        )
        // Glossy berry reflection crescent
        ctx.saveGState()
        ctx.translateBy(x: 424, y: 446)
        ctx.rotate(by: 0.42)
        ctx.addEllipse(in: CGRect(x: -16, y: -44, width: 32, height: 88))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.42).cg)
        ctx.fillPath()
        ctx.restoreGState()
        ctx.restoreGState()

        // Cute golden-cream teardrop seeds
        let seeds: [CGPoint] = [
            CGPoint(x: 448, y: 424), CGPoint(x: 512, y: 432), CGPoint(x: 576, y: 424),
            CGPoint(x: 416, y: 374), CGPoint(x: 478, y: 382), CGPoint(x: 546, y: 382), CGPoint(x: 608, y: 374),
            CGPoint(x: 454, y: 332), CGPoint(x: 512, y: 338), CGPoint(x: 570, y: 332),
            CGPoint(x: 486, y: 294), CGPoint(x: 538, y: 294),
        ]
        ctx.saveGState()
        ctx.setFillColor(RGB(0xFFF3C4, alpha: 0.92).cg)
        for pt in seeds {
            ctx.addEllipse(in: CGRect(x: pt.x - 6, y: pt.y - 9, width: 12, height: 18))
        }
        ctx.fillPath()
        ctx.restoreGState()

        // Leafy sage-mint calyx crown
        let stem = CGMutablePath()
        stem.move(to: CGPoint(x: 512, y: 526))
        stem.addQuadCurve(to: CGPoint(x: 528, y: 586), control: CGPoint(x: 506, y: 562))
        ctx.saveGState()
        ctx.addPath(stem)
        ctx.setStrokeColor(RGB(0x6FAF84).cg)
        ctx.setLineWidth(14)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        let leafAngles: [(CGFloat, CGFloat, CGFloat)] = [
            (-78, 524, 0.58),
            (-36, 514, 0.25),
            (0, 512, 0.0),
            (36, 514, -0.25),
            (78, 524, -0.58),
        ]
        for (ox, ly, ang) in leafAngles {
            ctx.saveGState()
            ctx.translateBy(x: 512 + ox, y: ly)
            ctx.rotate(by: ang)
            let leaf = CGMutablePath()
            leaf.move(to: CGPoint(x: 0, y: -32))
            leaf.addCurve(to: CGPoint(x: 0, y: 34), control1: CGPoint(x: -36, y: -12), control2: CGPoint(x: -28, y: 28))
            leaf.addCurve(to: CGPoint(x: 0, y: -32), control1: CGPoint(x: 28, y: 28), control2: CGPoint(x: 36, y: -12))
            leaf.closeSubpath()
            ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x4F8A63, alpha: 0.22).cg)
            ctx.addPath(leaf)
            ctx.setFillColor(RGB(0x88CFA0).cg)
            ctx.fillPath()
            ctx.addPath(leaf)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xB3E8C2), RGB(0x70B988)],
                start: CGPoint(x: 0, y: 34),
                end: CGPoint(x: 0, y: -32)
            )
            ctx.restoreGState()
        }

        // Cream dot pearls & sparkles
        drawFourPointSparkle(ctx, center: CGPoint(x: 318, y: 500), radius: 22, color: RGB(0xFFFFFF), glowAlpha: 0.55)
        drawFourPointSparkle(ctx, center: CGPoint(x: 706, y: 492), radius: 19, color: RGB(0xFFF6C2), glowAlpha: 0.5)
        ctx.saveGState()
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.85).cg)
        ctx.addEllipse(in: CGRect(x: 688, y: 330, width: 22, height: 22))
        ctx.addEllipse(in: CGRect(x: 326, y: 348, width: 16, height: 16))
        ctx.fillPath()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 4. Starlight (pastel-star)

    private static func renderStarlight() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawPastelShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xFFEBA8),
                backBottom: RGB(0xFFD67A),
                frontTop: RGB(0xFFF8D6),
                frontMid: RGB(0xFFECB0),
                frontBottom: RGB(0xFFDD85),
                sheetTint: RGB(0xFFFDF7),
                sheetAccent: RGB(0xE0C9FF),
                glow: RGB(0xFFFFFF, alpha: 0.62),
                stitch: RGB(0xFFFFFF, alpha: 0.72),
                sparkle: RGB(0xFFFFFF),
                noiseSeed: 9104
            ),
            polkaDots: true
        )

        // Pastel swooping stardust arc behind hero star
        let trails: [(CGFloat, RGB, CGFloat)] = [
            (28, RGB(0xFFD1DC, alpha: 0.80), 22),
            (0, RGB(0xFFFFFF, alpha: 0.86), 24),
            (-28, RGB(0xD8C7FF, alpha: 0.78), 22),
        ]
        for (oy, col, w) in trails {
            let trail = CGMutablePath()
            trail.move(to: CGPoint(x: 248, y: 274 + oy))
            trail.addCurve(
                to: CGPoint(x: 528, y: 422 + oy * 0.45),
                control1: CGPoint(x: 342, y: 306 + oy),
                control2: CGPoint(x: 428, y: 382 + oy * 0.6)
            )
            ctx.saveGState()
            ctx.addPath(trail)
            ctx.setStrokeColor(col.cg)
            ctx.setLineWidth(w)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Plump hero buttercream star
        drawPillowyStar(
            ctx,
            center: CGPoint(x: 520, y: 438),
            outer: 146,
            inner: 74,
            roundness: 44,
            fillTop: RGB(0xFFFFEA),
            fillBottom: RGB(0xFFC94D),
            rim: RGB(0xFFFFFF, alpha: 0.75),
            angle: -0.06
        )

        // Rosy sleepy smile on hero star
        drawCuteBlushAndFace(
            ctx,
            center: CGPoint(x: 520, y: 430),
            eyeSpread: 34,
            eyeRadius: 8.5,
            smileWidth: 12,
            cheekColor: RGB(0xFFA28C, alpha: 0.52),
            inkColor: RGB(0x7A5732),
            eyeYOffset: 6,
            smileYOffset: -6
        )

        // Companion small pastel stars
        drawPillowyStar(
            ctx,
            center: CGPoint(x: 320, y: 534),
            outer: 46,
            inner: 23,
            roundness: 18,
            fillTop: RGB(0xFFE6EE),
            fillBottom: RGB(0xFFAEC5),
            rim: RGB(0xFFFFFF, alpha: 0.72),
            angle: 0.22
        )
        drawPillowyStar(
            ctx,
            center: CGPoint(x: 734, y: 326),
            outer: 42,
            inner: 21,
            roundness: 16,
            fillTop: RGB(0xF0EAFF),
            fillBottom: RGB(0xC5B0FF),
            rim: RGB(0xFFFFFF, alpha: 0.72),
            angle: -0.18
        )

        drawFourPointSparkle(ctx, center: CGPoint(x: 740, y: 560), radius: 24, color: RGB(0xFFFFFF), glowAlpha: 0.55)
        drawFourPointSparkle(ctx, center: CGPoint(x: 280, y: 378), radius: 16, color: RGB(0xFFFFFF))
        drawFourPointSparkle(ctx, center: CGPoint(x: 682, y: 590), radius: 13, color: RGB(0xFFE6F0))

        return ctx.makeImage()!
    }

    // MARK: - 5. Boba Tea (pastel-boba)

    private static func renderBobaTea() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawPastelShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xD8C9FF),
                backBottom: RGB(0xBEA8FA),
                frontTop: RGB(0xEFE8FF),
                frontMid: RGB(0xDDD0FF),
                frontBottom: RGB(0xC8B6FB),
                sheetTint: RGB(0xFFFDFB),
                sheetAccent: RGB(0xFFBBD0),
                glow: RGB(0xFFFFFF, alpha: 0.58),
                stitch: RGB(0xFFFFFF, alpha: 0.70),
                sparkle: RGB(0xFFFFFF),
                noiseSeed: 9105
            ),
            stripedSheet: true
        )

        // Angled pastel pink boba straw
        ctx.saveGState()
        ctx.translateBy(x: 528, y: 556)
        ctx.rotate(by: -0.16)
        let strawRect = CGRect(x: -18, y: -36, width: 36, height: 146)
        let strawPath = CGPath(roundedRect: strawRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x6E50A8, alpha: 0.20).cg)
        ctx.addPath(strawPath)
        ctx.setFillColor(RGB(0xFFA0BD).cg)
        ctx.fillPath()
        ctx.addPath(strawPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFC9D9), RGB(0xFF94B5), RGB(0xEC7097)],
            start: CGPoint(x: strawRect.minX, y: 0),
            end: CGPoint(x: strawRect.maxX, y: 0)
        )
        ctx.restoreGState()

        // Tapered rounded boba cup body
        let cup = CGMutablePath()
        cup.move(to: CGPoint(x: 392, y: 500))
        cup.addLine(to: CGPoint(x: 632, y: 500))
        cup.addLine(to: CGPoint(x: 604, y: 274))
        cup.addArc(tangent1End: CGPoint(x: 600, y: 238), tangent2End: CGPoint(x: 562, y: 238), radius: 36)
        cup.addLine(to: CGPoint(x: 462, y: 238))
        cup.addArc(tangent1End: CGPoint(x: 424, y: 238), tangent2End: CGPoint(x: 420, y: 274), radius: 36)
        cup.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x5E4196, alpha: 0.24).cg)
        ctx.addPath(cup)
        ctx.setFillColor(RGB(0xFFFFFF).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Clipped taro milk tea & pearls inside cup
        ctx.saveGState()
        ctx.addPath(cup)
        ctx.clip()

        // Frosted upper air space
        ctx.setFillColor(RGB(0xFDFBFF).cg)
        ctx.fill(CGRect(x: 380, y: 230, width: 264, height: 280))

        // Wavy taro milk fill
        let milk = CGMutablePath()
        milk.move(to: CGPoint(x: 380, y: 454))
        milk.addCurve(to: CGPoint(x: 644, y: 454), control1: CGPoint(x: 458, y: 478), control2: CGPoint(x: 558, y: 428))
        milk.addLine(to: CGPoint(x: 644, y: 228))
        milk.addLine(to: CGPoint(x: 380, y: 228))
        milk.closeSubpath()
        ctx.addPath(milk)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xE0D2FF), RGB(0xBFA4F2), RGB(0x9E80DB)],
            locations: [0.0, 0.55, 1.0],
            start: CGPoint(x: 512, y: 468),
            end: CGPoint(x: 512, y: 238)
        )

        // Tapioca pearls nestled at the bottom
        let pearls: [CGPoint] = [
            CGPoint(x: 452, y: 266), CGPoint(x: 492, y: 262), CGPoint(x: 534, y: 264), CGPoint(x: 572, y: 268),
            CGPoint(x: 470, y: 298), CGPoint(x: 514, y: 295), CGPoint(x: 554, y: 300),
            CGPoint(x: 492, y: 326),
        ]
        for pt in pearls {
            let r: CGFloat = 17
            ctx.addEllipse(in: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
            ctx.setFillColor(RGB(0x523442).cg)
            ctx.fillPath()
            ctx.addEllipse(in: CGRect(x: pt.x - 8, y: pt.y + 3, width: 7, height: 7))
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.65).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()

        // Vertical glass highlight streak
        ctx.saveGState()
        ctx.addPath(cup)
        ctx.clip()
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.34).cg)
        ctx.fill(CGRect(x: 422, y: 256, width: 22, height: 228))
        ctx.restoreGState()

        // Cup outline
        ctx.saveGState()
        ctx.addPath(cup)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.85).cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Cute face on the milk tea cup
        drawCuteBlushAndFace(
            ctx,
            center: CGPoint(x: 512, y: 390),
            eyeSpread: 44,
            eyeRadius: 9,
            smileWidth: 14,
            cheekColor: RGB(0xFFA8C5, alpha: 0.62),
            inkColor: RGB(0x523966),
            eyeYOffset: 6,
            smileYOffset: -6
        )

        // Domed frosty lid + collar rim
        let domeRect = CGRect(x: 394, y: 468, width: 236, height: 120)
        ctx.saveGState()
        ctx.addEllipse(in: domeRect)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.94), RGB(0xEFE8FF, alpha: 0.72)],
            start: CGPoint(x: 512, y: domeRect.maxY),
            end: CGPoint(x: 512, y: 500)
        )
        ctx.restoreGState()

        let rim = CGPath(roundedRect: CGRect(x: 374, y: 492, width: 276, height: 32), cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x6D4FA8, alpha: 0.16).cg)
        ctx.addPath(rim)
        ctx.setFillColor(RGB(0xFFFFFF).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Sparkles
        drawFourPointSparkle(ctx, center: CGPoint(x: 320, y: 520), radius: 22, color: RGB(0xFFFFFF), glowAlpha: 0.5)
        drawFourPointSparkle(ctx, center: CGPoint(x: 702, y: 486), radius: 18, color: RGB(0xFFE6F0))
        drawFourPointSparkle(ctx, center: CGPoint(x: 690, y: 312), radius: 14, color: RGB(0xFFFFFF))

        return ctx.makeImage()!
    }

    // MARK: - 6. Sweetheart (pastel-heart)

    private static func renderSweetheart() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawPastelShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xFFCBBF),
                backBottom: RGB(0xF6A9A0),
                frontTop: RGB(0xFFEAE2),
                frontMid: RGB(0xFFD5CC),
                frontBottom: RGB(0xFFBCB8),
                sheetTint: RGB(0xFFFDF8),
                sheetAccent: RGB(0xFFC2CE),
                glow: RGB(0xFFFFFF, alpha: 0.62),
                stitch: RGB(0xFFFFFF, alpha: 0.72),
                sparkle: RGB(0xFFFFFF),
                noiseSeed: 9106
            ),
            polkaDots: true,
            dashedTrim: true
        )

        // Concentric soft ripple halo
        for radius: CGFloat in [168, 224] {
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: 512 - radius, y: 424 - radius, width: radius * 2, height: radius * 2))
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: radius == 168 ? 0.50 : 0.28).cg)
            ctx.setLineWidth(radius == 168 ? 4.0 : 2.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Companion tilted peach heart
        ctx.saveGState()
        ctx.translateBy(x: 684, y: 500)
        ctx.rotate(by: -0.24)
        let smallHeart = makeHeartPath(center: .zero, size: 112)
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0xCC6B5A, alpha: 0.22).cg)
        ctx.addPath(smallHeart)
        ctx.setFillColor(RGB(0xFFA987).cg)
        ctx.fillPath()
        ctx.addPath(smallHeart)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFD5C2), RGB(0xFFA07A), RGB(0xF07F65)],
            center: CGPoint(x: -18, y: 24),
            radius: 90
        )
        ctx.restoreGState()

        // Main pillowy satin rose heart
        let bigHeart = makeHeartPath(center: CGPoint(x: 492, y: 420), size: 300)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 30, color: RGB(0xBA4868, alpha: 0.30).cg)
        ctx.addPath(bigHeart)
        ctx.setFillColor(RGB(0xFF7D9C).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bigHeart)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFD1DC), RGB(0xFF7D9C), RGB(0xEB547A)],
            center: CGPoint(x: 432, y: 498),
            radius: 260
        )
        // Glossy pillow lobe highlight
        ctx.saveGState()
        ctx.translateBy(x: 416, y: 486)
        ctx.rotate(by: 0.56)
        ctx.addEllipse(in: CGRect(x: -22, y: -42, width: 44, height: 84))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.44).cg)
        ctx.fillPath()
        ctx.restoreGState()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bigHeart)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.55).cg)
        ctx.setLineWidth(3.2)
        ctx.strokePath()
        ctx.restoreGState()

        // Tiny cream floating heart
        ctx.saveGState()
        ctx.translateBy(x: 318, y: 526)
        ctx.rotate(by: 0.25)
        let miniHeart = makeHeartPath(center: .zero, size: 68)
        ctx.addPath(miniHeart)
        ctx.setFillColor(RGB(0xFFF6F2).cg)
        ctx.fillPath()
        ctx.restoreGState()

        drawFourPointSparkle(ctx, center: CGPoint(x: 696, y: 342), radius: 22, color: RGB(0xFFFFFF), glowAlpha: 0.45)
        drawFourPointSparkle(ctx, center: CGPoint(x: 300, y: 342), radius: 15, color: RGB(0xFFFFFF))

        return ctx.makeImage()!
    }

    // MARK: - 7. Kitty (pastel-cat)

    private static func renderKitty() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawPastelShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xE2D3FF),
                backBottom: RGB(0xCBB4FC),
                frontTop: RGB(0xF5EEFF),
                frontMid: RGB(0xE7DAFF),
                frontBottom: RGB(0xD5C1FA),
                sheetTint: RGB(0xFFF7FA),
                sheetAccent: RGB(0xFFC9DB),
                glow: RGB(0xFFFFFF, alpha: 0.65),
                stitch: RGB(0xFFFFFF, alpha: 0.72),
                sparkle: RGB(0xFFFFFF),
                noiseSeed: 9107
            ),
            polkaDots: true
        )

        // Cat ear + round head silhouette
        let head = CGMutablePath()
        head.move(to: CGPoint(x: 374, y: 472))
        // Left ear
        head.addLine(to: CGPoint(x: 356, y: 586))
        head.addQuadCurve(to: CGPoint(x: 386, y: 598), control: CGPoint(x: 354, y: 616))
        head.addLine(to: CGPoint(x: 458, y: 534))
        // Crown
        head.addQuadCurve(to: CGPoint(x: 566, y: 534), control: CGPoint(x: 512, y: 552))
        // Right ear
        head.addLine(to: CGPoint(x: 638, y: 598))
        head.addQuadCurve(to: CGPoint(x: 668, y: 586), control: CGPoint(x: 670, y: 616))
        head.addLine(to: CGPoint(x: 650, y: 472))
        // Lower plump face oval
        head.addCurve(to: CGPoint(x: 512, y: 274), control1: CGPoint(x: 696, y: 392), control2: CGPoint(x: 642, y: 274))
        head.addCurve(to: CGPoint(x: 374, y: 472), control1: CGPoint(x: 382, y: 274), control2: CGPoint(x: 328, y: 392))
        head.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x6E4CA8, alpha: 0.20).cg)
        ctx.addPath(head)
        ctx.setFillColor(RGB(0xFFFDFB).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(head)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF), RGB(0xFAF5FF), RGB(0xEFE5FA)],
            start: CGPoint(x: 512, y: 604),
            end: CGPoint(x: 512, y: 274)
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(head)
        ctx.setStrokeColor(RGB(0xBCA0E3, alpha: 0.35).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Blush pink inner ears
        for sign: CGFloat in [-1, 1] {
            let ear = CGMutablePath()
            ear.move(to: CGPoint(x: 512 + sign * 126, y: 500))
            ear.addLine(to: CGPoint(x: 512 + sign * 136, y: 566))
            ear.addLine(to: CGPoint(x: 512 + sign * 74, y: 522))
            ear.closeSubpath()
            ctx.saveGState()
            ctx.addPath(ear)
            ctx.setFillColor(RGB(0xFFC2D4).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        // Cute kitty face
        let ink = RGB(0x5E476B)
        // Cheeks
        ctx.saveGState()
        ctx.setFillColor(RGB(0xFFAEC5, alpha: 0.56).cg)
        ctx.addEllipse(in: CGRect(x: 382, y: 344, width: 52, height: 30))
        ctx.addEllipse(in: CGRect(x: 590, y: 344, width: 52, height: 30))
        ctx.fillPath()
        ctx.restoreGState()

        // Eyes + catchlights
        ctx.saveGState()
        ctx.setFillColor(ink.cg)
        for sign: CGFloat in [-1, 1] {
            ctx.addEllipse(in: CGRect(x: 512 + sign * 68 - 14, y: 392 - 14, width: 28, height: 28))
        }
        ctx.fillPath()
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.94).cg)
        for sign: CGFloat in [-1, 1] {
            ctx.addEllipse(in: CGRect(x: 512 + sign * 68 - 9, y: 395, width: 10, height: 10))
        }
        ctx.fillPath()
        ctx.restoreGState()

        // Tiny pink nose + w smile
        let nose = makeHeartPath(center: CGPoint(x: 512, y: 368), size: 28)
        ctx.saveGState()
        ctx.addPath(nose)
        ctx.setFillColor(RGB(0xFF96B5).cg)
        ctx.fillPath()
        ctx.restoreGState()

        let mouth = CGMutablePath()
        mouth.move(to: CGPoint(x: 484, y: 344))
        mouth.addQuadCurve(to: CGPoint(x: 512, y: 350), control: CGPoint(x: 498, y: 326))
        mouth.addQuadCurve(to: CGPoint(x: 540, y: 344), control: CGPoint(x: 526, y: 326))
        ctx.saveGState()
        ctx.addPath(mouth)
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(5.5)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Whiskers
        ctx.saveGState()
        ctx.setStrokeColor(ink.alpha(0.52).cg)
        ctx.setLineWidth(4.5)
        ctx.setLineCap(.round)
        for sign: CGFloat in [-1, 1] {
            ctx.move(to: CGPoint(x: 512 + sign * 124, y: 386))
            ctx.addLine(to: CGPoint(x: 512 + sign * 184, y: 398))
            ctx.move(to: CGPoint(x: 512 + sign * 128, y: 364))
            ctx.addLine(to: CGPoint(x: 512 + sign * 190, y: 362))
            ctx.move(to: CGPoint(x: 512 + sign * 122, y: 342))
            ctx.addLine(to: CGPoint(x: 512 + sign * 178, y: 326))
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Tiny blush bow under chin
        for sign: CGFloat in [-1, 1] {
            ctx.saveGState()
            ctx.translateBy(x: 512 + sign * 26, y: 276)
            ctx.rotate(by: -sign * 0.22)
            ctx.addEllipse(in: CGRect(x: -24, y: -15, width: 48, height: 30))
            ctx.setFillColor(RGB(0xFF94B4).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: 498, y: 262, width: 28, height: 28))
        ctx.setFillColor(RGB(0xFF7B9E).cg)
        ctx.fillPath()
        ctx.restoreGState()

        drawFourPointSparkle(ctx, center: CGPoint(x: 298, y: 526), radius: 22, color: RGB(0xFFFFFF), glowAlpha: 0.45)
        drawFourPointSparkle(ctx, center: CGPoint(x: 726, y: 530), radius: 18, color: RGB(0xFFF6C2))

        return ctx.makeImage()!
    }

    // MARK: - 8. Teddy (pastel-bear)

    private static func renderTeddy() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawPastelShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xE8D3BD),
                backBottom: RGB(0xD8BDA1),
                frontTop: RGB(0xF8ECE0),
                frontMid: RGB(0xEED9C4),
                frontBottom: RGB(0xE2C4A7),
                sheetTint: RGB(0xFFFBF5),
                sheetAccent: RGB(0xC5DFC9),
                glow: RGB(0xFFFFFF, alpha: 0.56),
                stitch: RGB(0xFFFFFF, alpha: 0.72),
                sparkle: RGB(0xFFFFFF),
                noiseSeed: 9108
            ),
            stripedSheet: true,
            dashedTrim: true
        )

        // Teddy ears
        for sign: CGFloat in [-1, 1] {
            let ex = 512 + sign * 124
            let ey: CGFloat = 532
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: RGB(0x784E2C, alpha: 0.22).cg)
            ctx.addEllipse(in: CGRect(x: ex - 64, y: ey - 64, width: 128, height: 128))
            ctx.setFillColor(RGB(0xC3926B).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: ex - 38, y: ey - 38, width: 76, height: 76))
            ctx.setFillColor(RGB(0xF6E5D3).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        // Plush round bear head
        let headRect = CGRect(x: 342, y: 266, width: 340, height: 294)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x784E2C, alpha: 0.24).cg)
        ctx.addEllipse(in: headRect)
        ctx.setFillColor(RGB(0xC89872).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: headRect)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xDFB591), RGB(0xC4926B), RGB(0xA4724D)],
            center: CGPoint(x: 472, y: 500),
            radius: 260
        )
        ctx.restoreGState()

        // Cream snout oval
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: 438, y: 298, width: 148, height: 108))
        ctx.setFillColor(RGB(0xFBF0E4).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Rosy cheeks + button eyes
        let ink = RGB(0x4E3224)
        ctx.saveGState()
        ctx.setFillColor(RGB(0xF29BA0, alpha: 0.50).cg)
        ctx.addEllipse(in: CGRect(x: 378, y: 344, width: 48, height: 28))
        ctx.addEllipse(in: CGRect(x: 598, y: 344, width: 48, height: 28))
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.setFillColor(ink.cg)
        for sign: CGFloat in [-1, 1] {
            ctx.addEllipse(in: CGRect(x: 512 + sign * 70 - 14, y: 422 - 14, width: 28, height: 28))
        }
        ctx.fillPath()
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.90).cg)
        for sign: CGFloat in [-1, 1] {
            ctx.addEllipse(in: CGRect(x: 512 + sign * 70 - 9, y: 426, width: 10, height: 10))
        }
        ctx.fillPath()
        ctx.restoreGState()

        // Cute bear nose + smile
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: 488, y: 356, width: 48, height: 34))
        ctx.setFillColor(ink.cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: 498, y: 372, width: 14, height: 9))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.42).cg)
        ctx.fillPath()
        ctx.restoreGState()

        let smile = CGMutablePath()
        smile.move(to: CGPoint(x: 512, y: 358))
        smile.addLine(to: CGPoint(x: 512, y: 332))
        smile.move(to: CGPoint(x: 480, y: 332))
        smile.addQuadCurve(to: CGPoint(x: 512, y: 332), control: CGPoint(x: 496, y: 308))
        smile.addQuadCurve(to: CGPoint(x: 544, y: 332), control: CGPoint(x: 528, y: 308))
        ctx.saveGState()
        ctx.addPath(smile)
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(6.0)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        drawFourPointSparkle(ctx, center: CGPoint(x: 296, y: 500), radius: 20, color: RGB(0xFFFDF8), glowAlpha: 0.45)
        drawFourPointSparkle(ctx, center: CGPoint(x: 726, y: 496), radius: 16, color: RGB(0xFFF8D6))

        return ctx.makeImage()!
    }

    // MARK: - 9. Soft Mint (pastel-tulip)

    private static func renderSoftMint() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawPastelShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xBFEFD9),
                backBottom: RGB(0x9CE0C1),
                frontTop: RGB(0xE6FAF1),
                frontMid: RGB(0xC9F1DF),
                frontBottom: RGB(0xACE5CB),
                sheetTint: RGB(0xFFFDF8),
                sheetAccent: RGB(0xFFD0C4),
                glow: RGB(0xFFFFFF, alpha: 0.64),
                stitch: RGB(0xFFFFFF, alpha: 0.72),
                sparkle: RGB(0xFFFFFF),
                noiseSeed: 9109
            ),
            polkaDots: true
        )

        // Gracefully curved tulip stems
        let leftStem = CGMutablePath()
        leftStem.move(to: CGPoint(x: 502, y: 242))
        leftStem.addQuadCurve(to: CGPoint(x: 454, y: 468), control: CGPoint(x: 448, y: 356))
        let rightStem = CGMutablePath()
        rightStem.move(to: CGPoint(x: 518, y: 242))
        rightStem.addQuadCurve(to: CGPoint(x: 576, y: 432), control: CGPoint(x: 556, y: 332))

        ctx.saveGState()
        ctx.addPath(leftStem)
        ctx.addPath(rightStem)
        ctx.setStrokeColor(RGB(0x5EAB82).cg)
        ctx.setLineWidth(14)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Pair of soft sage leaves cradling stems
        let leaves: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (462, 318, -0.62, 1.0),
            (554, 304, 0.58, 0.90),
        ]
        for (lx, ly, ang, sc) in leaves {
            ctx.saveGState()
            ctx.translateBy(x: lx, y: ly)
            ctx.rotate(by: ang)
            ctx.scaleBy(x: sc, y: sc)
            let leaf = CGMutablePath()
            leaf.move(to: CGPoint(x: 0, y: -74))
            leaf.addCurve(to: CGPoint(x: 0, y: 82), control1: CGPoint(x: -58, y: -32), control2: CGPoint(x: -44, y: 42))
            leaf.addCurve(to: CGPoint(x: 0, y: -74), control1: CGPoint(x: 44, y: 42), control2: CGPoint(x: 58, y: -32))
            leaf.closeSubpath()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x418661, alpha: 0.20).cg)
            ctx.addPath(leaf)
            ctx.setFillColor(RGB(0x78C99D).cg)
            ctx.fillPath()
            ctx.addPath(leaf)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xA8E3C1), RGB(0x61B086)],
                start: CGPoint(x: -20, y: 80),
                end: CGPoint(x: 20, y: -74)
            )
            ctx.restoreGState()
        }

        // Helper for sculpted tulip cup
        func drawTulipHead(center: CGPoint, scale: CGFloat, angle: CGFloat, topColor: RGB, bottomColor: RGB, sideColor: RGB) {
            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.rotate(by: angle)
            ctx.scaleBy(x: scale, y: scale)

            // Back center petal
            let backPetal = CGMutablePath()
            backPetal.move(to: CGPoint(x: 0, y: -62))
            backPetal.addCurve(to: CGPoint(x: 0, y: 92), control1: CGPoint(x: -54, y: -42), control2: CGPoint(x: -36, y: 58))
            backPetal.addCurve(to: CGPoint(x: 0, y: -62), control1: CGPoint(x: 36, y: 58), control2: CGPoint(x: 54, y: -42))
            backPetal.closeSubpath()
            ctx.addPath(backPetal)
            ctx.setFillColor(sideColor.cg)
            ctx.fillPath()

            // Left & right overlapping tulip petals
            for sign: CGFloat in [-1, 1] {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 0, y: -68))
                p.addCurve(to: CGPoint(x: sign * 58, y: 66), control1: CGPoint(x: sign * 76, y: -56), control2: CGPoint(x: sign * 80, y: 24))
                p.addCurve(to: CGPoint(x: -sign * 4, y: -68), control1: CGPoint(x: sign * 18, y: 40), control2: CGPoint(x: sign * 2, y: -12))
                p.closeSubpath()
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x9E5066, alpha: 0.16).cg)
                ctx.addPath(p)
                ctx.setFillColor(bottomColor.cg)
                ctx.fillPath()
                ctx.addPath(p)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [topColor, bottomColor],
                    start: CGPoint(x: sign * 30, y: 74),
                    end: CGPoint(x: 0, y: -68)
                )
                ctx.restoreGState()
            }
            ctx.restoreGState()
        }

        // Smaller peach-butter tulip right
        drawTulipHead(
            center: CGPoint(x: 586, y: 446),
            scale: 0.88,
            angle: -0.22,
            topColor: RGB(0xFFEBD2),
            bottomColor: RGB(0xFFBC96),
            sideColor: RGB(0xF7A37E)
        )
        // Main blush-pink tulip left
        drawTulipHead(
            center: CGPoint(x: 448, y: 492),
            scale: 1.06,
            angle: 0.14,
            topColor: RGB(0xFFE2EA),
            bottomColor: RGB(0xFF94B2),
            sideColor: RGB(0xF07899)
        )

        // Cream ribbon tie around crossing stems
        ctx.saveGState()
        let tie = CGPath(roundedRect: CGRect(x: 484, y: 266, width: 52, height: 24), cornerWidth: 12, cornerHeight: 12, transform: nil)
        ctx.addPath(tie)
        ctx.setFillColor(RGB(0xFFFDF8).cg)
        ctx.fillPath()
        ctx.setStrokeColor(RGB(0xD9C8B6, alpha: 0.55).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()

        drawFourPointSparkle(ctx, center: CGPoint(x: 314, y: 528), radius: 22, color: RGB(0xFFFFFF), glowAlpha: 0.55)
        drawFourPointSparkle(ctx, center: CGPoint(x: 718, y: 518), radius: 19, color: RGB(0xFFF7D6), glowAlpha: 0.45)

        return ctx.makeImage()!
    }

    // MARK: - 10. Sleepy Moon (pastel-moon)

    private static func renderSleepyMoon() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawPastelShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xBAC7FB),
                backBottom: RGB(0x9BABF2),
                frontTop: RGB(0xDDE4FF),
                frontMid: RGB(0xC2CEF9),
                frontBottom: RGB(0xA6B5F2),
                sheetTint: RGB(0xFFFBF2),
                sheetAccent: RGB(0xFFE6A3),
                glow: RGB(0xFFFCEB, alpha: 0.52),
                stitch: RGB(0xFFFFFF, alpha: 0.65),
                sparkle: RGB(0xFFF7D4),
                noiseSeed: 9110
            ),
            polkaDots: true
        )

        // Plump buttercream crescent moon
        let c1 = CGPoint(x: 502, y: 434)
        let r1: CGFloat = 160
        let crescent = CGMutablePath()
        crescent.addArc(center: c1, radius: r1, startAngle: 0.46, endAngle: .pi * 1.62, clockwise: false)
        let startPt = CGPoint(x: c1.x + cos(.pi * 1.62) * r1, y: c1.y + sin(.pi * 1.62) * r1)
        let endPt = CGPoint(x: c1.x + cos(0.46) * r1, y: c1.y + sin(0.46) * r1)
        crescent.addCurve(
            to: endPt,
            control1: CGPoint(x: startPt.x - 122, y: startPt.y + 42),
            control2: CGPoint(x: endPt.x - 148, y: endPt.y - 36)
        )
        crescent.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: RGB(0xFFEFA8, alpha: 0.55).cg)
        ctx.addPath(crescent)
        ctx.setFillColor(RGB(0xFFF3BA).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(crescent)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFCE6), RGB(0xFFEFA6), RGB(0xFFDB78)],
            start: CGPoint(x: 420, y: 590),
            end: CGPoint(x: 540, y: 274)
        )
        ctx.restoreGState()

        // Sleepy closed eye lash + tiny pink blush on moon cheek
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: 406, y: 386, width: 38, height: 22))
        ctx.setFillColor(RGB(0xFFAEC0, alpha: 0.55).cg)
        ctx.fillPath()

        let lash = CGMutablePath()
        lash.move(to: CGPoint(x: 402, y: 432))
        lash.addQuadCurve(to: CGPoint(x: 446, y: 428), control: CGPoint(x: 422, y: 408))
        ctx.addPath(lash)
        ctx.setStrokeColor(RGB(0x7A688A).cg)
        ctx.setLineWidth(6.5)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Puffy pillow cloud cradling the bottom curve
        let cloud = makeCloudPath(center: CGPoint(x: 562, y: 298), scale: 0.62)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: RGB(0x5A6CB5, alpha: 0.22).cg)
        ctx.addPath(cloud)
        ctx.setFillColor(RGB(0xFFFFFF).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(cloud)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF), RGB(0xEEF2FF)],
            start: CGPoint(x: 562, y: 374),
            end: CGPoint(x: 562, y: 260)
        )
        ctx.restoreGState()

        // Floating rounded Zzz rising toward upper right
        let zFontBig = NSFont.systemFont(ofSize: 64, weight: .bold)
        let zFontMid = NSFont.systemFont(ofSize: 48, weight: .bold)
        let zFontSmall = NSFont.systemFont(ofSize: 34, weight: .bold)
        drawTextCentered(ctx, text: "Z", center: CGPoint(x: 618, y: 468), font: zFontSmall, color: RGB(0xFFF9EC), angle: -0.14)
        drawTextCentered(ctx, text: "z", center: CGPoint(x: 664, y: 516), font: zFontMid, color: RGB(0xFFF9EC, alpha: 0.94), angle: 0.10)
        drawTextCentered(ctx, text: "z", center: CGPoint(x: 718, y: 564), font: zFontBig, color: RGB(0xFFFFFF, alpha: 0.88), angle: -0.08)

        // Twinkling dusk stars
        drawFourPointSparkle(ctx, center: CGPoint(x: 312, y: 540), radius: 24, color: RGB(0xFFF8D6), glowAlpha: 0.55)
        drawFourPointSparkle(ctx, center: CGPoint(x: 280, y: 416), radius: 14, color: RGB(0xFFFFFF))
        drawFourPointSparkle(ctx, center: CGPoint(x: 726, y: 400), radius: 20, color: RGB(0xFFF8D6), glowAlpha: 0.5)
        drawFourPointSparkle(ctx, center: CGPoint(x: 604, y: 576), radius: 15, color: RGB(0xFFFFFF))

        return ctx.makeImage()!
    }
}
