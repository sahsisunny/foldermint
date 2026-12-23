import AppKit
import CoreGraphics
import Foundation

enum DevotionPack {
    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packID = "pack-devotion"
        let category = "Devotion"
        let folderDir = resourcesDir.appendingPathComponent("IconPacks/Devotion")

        let specs: [(id: String, name: String, draw: () -> CGImage)] = [
            ("dev-lotus", "Sacred Lotus", renderSacredLotus),
            ("dev-aarti", "Aarti Flame", renderAartiFlame),
            ("dev-bell", "Temple Bell", renderTempleBell),
            ("dev-dharma", "Dharma Wheel", renderDharmaWheel),
            ("dev-crescent", "Crescent Light", renderCrescentLight),
            ("dev-grace", "Grace Cross", renderGraceCross),
            ("dev-arch", "Sanctuary", renderSanctuary),
            ("dev-peace", "Peace Dove", renderPeaceDove),
            ("dev-candle", "Prayer Candle", renderPrayerCandle),
            ("dev-scripture", "Scripture", renderScripture),
        ]

        var icons: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for item in specs {
            let image = item.draw()
            let fileURL = folderDir.appendingPathComponent("\(item.id).png")
            try savePNG(image, to: fileURL)

            let spec = IconSpec(
                id: item.id,
                name: item.name,
                category: category,
                packID: packID,
                imagePath: "IconPacks/Devotion/\(item.id).png",
                isPaid: true
            )
            icons.append(spec)
            rendered.append((item.id, image))
            byID[item.id] = image
        }

        let coverImages = [
            byID["dev-aarti"],
            byID["dev-bell"],
            byID["dev-lotus"],
        ].compactMap { $0 }

        let cover = renderCover(
            bgTop: 0x3D1E2E,
            bgBottom: 0x1A0F1A,
            accentGlow: 0xD9923B,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("devotion-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: "Devotion",
            description: "Ten serene, respectful spiritual folders for prayers, chants, sacred texts, temples, and mindfulness.",
            coverImagePath: "IconPacks/Covers/devotion-cover.png",
            isPaid: true,
            sortOrder: 17
        )

        return PackOutput(pack: pack, icons: icons, rendered: rendered)
    }

    // MARK: - Shared Layout & Folder Base

    private static let center = CGPoint(x: 512, y: 432)
    private static let frontRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: folderFrontTop - folderBottom
    )

    private static func makeDevotionFolder(
        backTop: RGB,
        backBottom: RGB,
        frontTop: RGB,
        frontBottom: RGB,
        insertTop: RGB? = nil,
        insertBottom: RGB? = nil,
        insertBorder: RGB? = nil,
        isLight: Bool = false,
        backRimAlpha: CGFloat = 0.24,
        frontTopHighlightAlpha: CGFloat = 0.38,
        frontBorderAlpha: CGFloat = 0.16,
        noiseOpacity: CGFloat = 0.035,
        noiseSeed: UInt64 = 701,
        decorateBack: ((CGContext, CGPath) -> Void)? = nil,
        decorateFront: (CGContext, CGPath) -> Void
    ) -> CGImage {
        let ctx = makeContext(size: Int(S))
        let back = folderBackPath()
        let front = folderFrontPath()

        drawAmbientFolderShadow(ctx)

        // Back plate
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [backTop, backBottom],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        addSubtleNoise(ctx, rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom), opacity: noiseOpacity * 0.7, seed: noiseSeed)
        decorateBack?(ctx, back)
        ctx.restoreGState()

        if isLight {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        } else {
            drawBackLipRim(ctx, path: back, alpha: backRimAlpha)
        }

        // Subtle gold-edged peeking parchment sheet
        if let it = insertTop {
            let ib = insertBottom ?? it.blended(with: RGB(0x000000), amount: 0.12)
            let sheetRect = CGRect(x: 118, y: folderFrontTop - 78, width: 788, height: 122)
            let sheetPath = CGPath(roundedRect: sheetRect, cornerWidth: 24, cornerHeight: 24, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 14, color: RGB(0x000000, alpha: 0.18).cg)
            ctx.addPath(sheetPath)
            ctx.setFillColor(it.cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(sheetPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [it, ib],
                start: CGPoint(x: sheetRect.midX, y: sheetRect.maxY),
                end: CGPoint(x: sheetRect.midX, y: sheetRect.minY)
            )
            ctx.restoreGState()

            if let border = insertBorder {
                ctx.saveGState()
                ctx.addPath(sheetPath)
                ctx.setStrokeColor(border.cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        // Front flap shadow & fill
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [frontTop, frontBottom],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        addSubtleNoise(ctx, rect: frontRect, opacity: noiseOpacity, seed: noiseSeed &+ 37)
        decorateFront(ctx, front)
        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: frontTopHighlightAlpha, borderAlpha: isLight ? 0.0 : frontBorderAlpha)

        if isLight {
            ctx.saveGState()
            ctx.addPath(front)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        return ctx.makeImage()!
    }

    private static func drawSubtleCornerFrame(_ ctx: CGContext, rect: CGRect, radius: CGFloat, color: RGB, lineWidth: CGFloat = 2.0) {
        let p = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        ctx.saveGState()
        ctx.addPath(p)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(lineWidth)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawDiamond(_ ctx: CGContext, center: CGPoint, rx: CGFloat, ry: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: center.x, y: center.y + ry))
        p.addLine(to: CGPoint(x: center.x + rx, y: center.y))
        p.addLine(to: CGPoint(x: center.x, y: center.y - ry))
        p.addLine(to: CGPoint(x: center.x - rx, y: center.y))
        p.closeSubpath()
        return p
    }

    private static func drawSacredHalo(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: RGB, rays: Int = 24, innerRatio: CGFloat = 0.72) {
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        ctx.setStrokeColor(color.alpha(color.a * 0.65).cg)
        ctx.setLineWidth(1.6)
        ctx.strokePath()

        let rInner = radius * innerRatio
        ctx.addEllipse(in: CGRect(x: center.x - rInner, y: center.y - rInner, width: rInner * 2, height: rInner * 2))
        ctx.setStrokeColor(color.alpha(color.a * 0.45).cg)
        ctx.setLineWidth(1.2)
        ctx.strokePath()

        ctx.setStrokeColor(color.alpha(color.a * 0.55).cg)
        ctx.setLineWidth(1.4)
        for i in 0..<rays {
            let angle = CGFloat(i) * (CGFloat.pi * 2 / CGFloat(rays))
            let outer = (i % 2 == 0) ? radius * 1.07 : radius * 0.99
            let start = rInner + 6
            ctx.move(to: CGPoint(x: center.x + cos(angle) * start, y: center.y + sin(angle) * start))
            ctx.addLine(to: CGPoint(x: center.x + cos(angle) * outer, y: center.y + sin(angle) * outer))
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawPetalPath(length: CGFloat, width: CGFloat, baseOffset: CGFloat = 0, pinch: CGFloat = 0.62) -> CGPath {
        let p = CGMutablePath()
        let y0 = baseOffset
        let yTip = baseOffset + length
        p.move(to: CGPoint(x: 0, y: y0))
        p.addCurve(
            to: CGPoint(x: 0, y: yTip),
            control1: CGPoint(x: width * 0.95, y: y0 + length * 0.24),
            control2: CGPoint(x: width * pinch, y: y0 + length * 0.72)
        )
        p.addCurve(
            to: CGPoint(x: 0, y: y0),
            control1: CGPoint(x: -width * pinch, y: y0 + length * 0.72),
            control2: CGPoint(x: -width * 0.95, y: y0 + length * 0.24)
        )
        p.closeSubpath()
        return p
    }

    private static func drawSpark(_ ctx: CGContext, at pt: CGPoint, radius: CGFloat, color: RGB) {
        let p = CGMutablePath()
        let inner = radius * 0.22
        for i in 0..<8 {
            let r = (i % 2 == 0) ? radius : inner
            let a = CGFloat(i) * (CGFloat.pi / 4)
            let q = CGPoint(x: pt.x + cos(a) * r, y: pt.y + sin(a) * r)
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        p.closeSubpath()
        ctx.saveGState()
        ctx.addPath(p)
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    // MARK: - 1. Sacred Lotus (dev-lotus)

    private static func renderSacredLotus() -> CGImage {
        makeDevotionFolder(
            backTop: RGB(0xE99A3A),
            backBottom: RGB(0xB8621E),
            frontTop: RGB(0xFFFBF2),
            frontBottom: RGB(0xF3E2C5),
            insertTop: RGB(0xFFF5D8),
            insertBottom: RGB(0xEAD09D),
            insertBorder: RGB(0xD49438, alpha: 0.45),
            isLight: true,
            frontTopHighlightAlpha: 0.65,
            noiseOpacity: 0.028,
            noiseSeed: 101
        ) { ctx, _ in
            // Warm glowing radial aura
            drawRadialGradient(
                ctx,
                colors: [RGB(0xF6B046, alpha: 0.42), RGB(0xF7CD7C, alpha: 0.16), RGB(0xFFFBF2, alpha: 0.0)],
                center: CGPoint(x: 512, y: 422),
                radius: 310
            )

            // Delicate inner gold frame
            drawSubtleCornerFrame(ctx, rect: frontRect.insetBy(dx: 28, dy: 28), radius: 36, color: RGB(0xC98628, alpha: 0.24), lineWidth: 2.0)

            // Subtle sacred circular halo
            drawSacredHalo(ctx, center: CGPoint(x: 512, y: 420), radius: 205, color: RGB(0xC98324, alpha: 0.28), rays: 24, innerRatio: 0.78)

            // Tranquil water ripple arcs below lotus
            let base = CGPoint(x: 512, y: 316)
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xC98324, alpha: 0.30).cg)
            ctx.setLineCap(.round)
            let ripples: [(CGFloat, CGFloat, CGFloat)] = [
                (0, 188, 3.0),
                (-22, 134, 2.4),
                (-42, 82, 1.8),
            ]
            for (dy, hw, lw) in ripples {
                ctx.setLineWidth(lw)
                ctx.move(to: CGPoint(x: base.x - hw, y: base.y + dy))
                ctx.addLine(to: CGPoint(x: base.x + hw, y: base.y + dy))
            }
            ctx.strokePath()
            ctx.restoreGState()

            // Twin flanking sage-gold base leaves
            for side in [-1.0, 1.0] as [CGFloat] {
                ctx.saveGState()
                ctx.translateBy(x: base.x + side * 62, y: base.y + 8)
                ctx.rotate(by: -side * 1.18)
                let leaf = drawPetalPath(length: 132, width: 42, baseOffset: 0, pinch: 0.56)
                ctx.addPath(leaf)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xD8A24A, alpha: 0.78), RGB(0x9E783B, alpha: 0.65)],
                    start: CGPoint(x: 0, y: 132),
                    end: CGPoint(x: 0, y: 0)
                )
                ctx.restoreGState()
            }

            // Helper for layered lotus petals
            func paintPetal(angle: CGFloat, length: CGFloat, width: CGFloat, topColor: RGB, midColor: RGB, baseColor: RGB, stroke: RGB) {
                ctx.saveGState()
                ctx.translateBy(x: base.x, y: base.y + 12)
                ctx.rotate(by: angle)
                let path = drawPetalPath(length: length, width: width, baseOffset: 0, pinch: 0.56)

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 12, color: RGB(0x8C4A12, alpha: 0.18).cg)
                ctx.addPath(path)
                ctx.setFillColor(midColor.cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(path)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [topColor, midColor, baseColor],
                    start: CGPoint(x: 0, y: length),
                    end: CGPoint(x: 0, y: 0)
                )
                // Soft inner ridge vein
                ctx.move(to: CGPoint(x: 0, y: 12))
                ctx.addLine(to: CGPoint(x: 0, y: length * 0.84))
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.45).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()

                ctx.addPath(path)
                ctx.setStrokeColor(stroke.cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()
            }

            // Back outer saffron petals
            for a in [-1.06, 1.06, -0.72, 0.72] as [CGFloat] {
                paintPetal(angle: a, length: 186, width: 64, topColor: RGB(0xF7B04C), midColor: RGB(0xE87A24), baseColor: RGB(0xB84A14), stroke: RGB(0xA94A16, alpha: 0.55))
            }
            // Middle warm peach-ivory petals
            for a in [-0.46, 0.46, -0.22, 0.22] as [CGFloat] {
                paintPetal(angle: a, length: 204, width: 60, topColor: RGB(0xFFFDF8), midColor: RGB(0xF9D59E), baseColor: RGB(0xE48A32), stroke: RGB(0xC97024, alpha: 0.52))
            }
            // Front central ivory-gold lotus petal
            paintPetal(angle: 0, length: 220, width: 64, topColor: RGB(0xFFFFFF), midColor: RGB(0xFFF1D4), baseColor: RGB(0xEC9B3D), stroke: RGB(0xC97824, alpha: 0.62))

            // Side cradling petals
            for a in [-0.88, 0.88] as [CGFloat] {
                paintPetal(angle: a, length: 142, width: 52, topColor: RGB(0xFFFDF5), midColor: RGB(0xF7CC84), baseColor: RGB(0xD97622), stroke: RGB(0xB96018, alpha: 0.5))
            }

            // Luminous golden seed-pod base crescent
            let podRect = CGRect(x: base.x - 42, y: base.y + 4, width: 84, height: 34)
            ctx.saveGState()
            ctx.addEllipse(in: podRect)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFF4B8), RGB(0xE8A830), RGB(0xAE6314)],
                center: CGPoint(x: base.x, y: base.y + 24),
                radius: 48
            )
            ctx.restoreGState()

            // Delicate floating sparkles
            drawSpark(ctx, at: CGPoint(x: 512, y: 590), radius: 13, color: RGB(0xD99028, alpha: 0.78))
            drawSpark(ctx, at: CGPoint(x: 344, y: 510), radius: 8, color: RGB(0xE2A43F, alpha: 0.62))
            drawSpark(ctx, at: CGPoint(x: 682, y: 506), radius: 8, color: RGB(0xE2A43F, alpha: 0.62))
        }
    }

    // MARK: - 2. Aarti Flame (dev-aarti)

    private static func renderAartiFlame() -> CGImage {
        makeDevotionFolder(
            backTop: RGB(0x6E1B24),
            backBottom: RGB(0x3D0B12),
            frontTop: RGB(0x5E1620),
            frontBottom: RGB(0x2A070D),
            insertTop: RGB(0xF9DA96),
            insertBottom: RGB(0xC98D32),
            insertBorder: RGB(0xFFE7AE, alpha: 0.48),
            frontTopHighlightAlpha: 0.28,
            noiseOpacity: 0.04,
            noiseSeed: 102
        ) { ctx, _ in
            // Warm glowing halo behind the lamp flame
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFCE6A, alpha: 0.56), RGB(0xE86C22, alpha: 0.28), RGB(0x5E1620, alpha: 0.0)],
                center: CGPoint(x: 512, y: 472),
                radius: 300
            )

            // Fine temple mandala rings
            drawSacredHalo(ctx, center: CGPoint(x: 512, y: 468), radius: 175, color: RGB(0xF5BE5C, alpha: 0.30), rays: 16, innerRatio: 0.68)

            // Decorative subtle inner border
            drawSubtleCornerFrame(ctx, rect: frontRect.insetBy(dx: 28, dy: 28), radius: 36, color: RGB(0xE8AF52, alpha: 0.22), lineWidth: 2.0)

            // Brass scalloped serving plate under diya
            let plateRect = CGRect(x: 316, y: 264, width: 392, height: 34)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x000000, alpha: 0.45).cg)
            ctx.addEllipse(in: plateRect)
            ctx.setFillColor(RGB(0xC98B2E).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addEllipse(in: plateRect)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFCE096), RGB(0xC88428), RGB(0x6E3F0C)],
                start: CGPoint(x: 316, y: plateRect.midY),
                end: CGPoint(x: 708, y: plateRect.midY)
            )
            ctx.restoreGState()

            // Sculpted Brass Diya Bowl
            let bowl = CGMutablePath()
            bowl.move(to: CGPoint(x: 376, y: 368))
            bowl.addCurve(to: CGPoint(x: 422, y: 284), control1: CGPoint(x: 382, y: 318), control2: CGPoint(x: 400, y: 292))
            bowl.addLine(to: CGPoint(x: 602, y: 284))
            bowl.addCurve(to: CGPoint(x: 648, y: 368), control1: CGPoint(x: 624, y: 292), control2: CGPoint(x: 642, y: 318))
            // Graceful spout curl at top rim
            bowl.addCurve(to: CGPoint(x: 512, y: 346), control1: CGPoint(x: 616, y: 354), control2: CGPoint(x: 556, y: 346))
            bowl.addCurve(to: CGPoint(x: 376, y: 368), control1: CGPoint(x: 468, y: 346), control2: CGPoint(x: 408, y: 354))
            bowl.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x000000, alpha: 0.40).cg)
            ctx.addPath(bowl)
            ctx.setFillColor(RGB(0xD89A36).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(bowl)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xF8D178), RGB(0xC98222), RGB(0x78440A), RGB(0xD89B3B)],
                start: CGPoint(x: 376, y: 326),
                end: CGPoint(x: 648, y: 326)
            )
            // Embossed band along belly
            ctx.move(to: CGPoint(x: 392, y: 322))
            ctx.addQuadCurve(to: CGPoint(x: 632, y: 322), control: CGPoint(x: 512, y: 298))
            ctx.setStrokeColor(RGB(0xFFE7AA, alpha: 0.52).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Molten ghee rim ellipse
            let rimRect = CGRect(x: 374, y: 344, width: 276, height: 42)
            ctx.saveGState()
            ctx.addEllipse(in: rimRect)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFF0BE), RGB(0xE09C34), RGB(0x8E4E0E)],
                center: CGPoint(x: 512, y: 368),
                radius: 140
            )
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addEllipse(in: rimRect)
            ctx.setStrokeColor(RGB(0xFCE096, alpha: 0.72).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Small vertical wick
            ctx.saveGState()
            ctx.move(to: CGPoint(x: 512, y: 362))
            ctx.addLine(to: CGPoint(x: 512, y: 398))
            ctx.setStrokeColor(RGB(0x2F160A).cg)
            ctx.setLineWidth(6.0)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()

            // Radiant layered flame (outer orange -> amber -> white-hot core)
            func drawFlame(baseY: CGFloat, height: CGFloat, width: CGFloat, top: RGB, bottom: RGB) {
                let f = CGMutablePath()
                f.move(to: CGPoint(x: 512, y: baseY))
                f.addCurve(
                    to: CGPoint(x: 512, y: baseY + height),
                    control1: CGPoint(x: 512 + width, y: baseY + height * 0.25),
                    control2: CGPoint(x: 512 + width * 0.45, y: baseY + height * 0.74)
                )
                f.addCurve(
                    to: CGPoint(x: 512, y: baseY),
                    control1: CGPoint(x: 512 - width * 0.45, y: baseY + height * 0.74),
                    control2: CGPoint(x: 512 - width, y: baseY + height * 0.25)
                )
                f.closeSubpath()
                ctx.saveGState()
                ctx.addPath(f)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [top, bottom],
                    start: CGPoint(x: 512, y: baseY + height),
                    end: CGPoint(x: 512, y: baseY)
                )
                ctx.restoreGState()
            }

            drawFlame(baseY: 382, height: 212, width: 88, top: RGB(0xFF9C2E, alpha: 0.94), bottom: RGB(0xE04318, alpha: 0.96))
            drawFlame(baseY: 386, height: 162, width: 58, top: RGB(0xFFE985), bottom: RGB(0xFF951C))
            drawFlame(baseY: 390, height: 96, width: 32, top: RGB(0xFFFFFF), bottom: RGB(0xFFEFA8))

            // Warm rising light motes
            let motes: [(CGFloat, CGFloat, CGFloat)] = [
                (412, 540, 5), (618, 562, 6), (452, 626, 4), (582, 616, 4.5), (376, 472, 3.5), (654, 466, 4),
            ]
            for (mx, my, mr) in motes {
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: mx - mr, y: my - mr, width: mr * 2, height: mr * 2))
                ctx.setFillColor(RGB(0xFFE8A8, alpha: 0.70).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }
        }
    }

    // MARK: - 3. Temple Bell (dev-bell)

    private static func renderTempleBell() -> CGImage {
        makeDevotionFolder(
            backTop: RGB(0x3B2B22),
            backBottom: RGB(0x211712),
            frontTop: RGB(0x36271F),
            frontBottom: RGB(0x1B130F),
            insertTop: RGB(0xE8C77C),
            insertBottom: RGB(0x9E722A),
            insertBorder: RGB(0xFBE19C, alpha: 0.40),
            frontTopHighlightAlpha: 0.30,
            noiseOpacity: 0.045,
            noiseSeed: 103
        ) { ctx, _ in
            // Warm bronze aura
            drawRadialGradient(
                ctx,
                colors: [RGB(0xE5B04F, alpha: 0.30), RGB(0x7D501B, alpha: 0.12), RGB(0x1B130F, alpha: 0.0)],
                center: CGPoint(x: 512, y: 444),
                radius: 290
            )

            // Faint geometric mandala etching behind the bell
            drawSacredHalo(ctx, center: CGPoint(x: 512, y: 438), radius: 215, color: RGB(0xE2BA64, alpha: 0.22), rays: 24, innerRatio: 0.74)
            drawSubtleCornerFrame(ctx, rect: frontRect.insetBy(dx: 28, dy: 28), radius: 36, color: RGB(0xD8AB54, alpha: 0.18), lineWidth: 2.0)

            // Subtle chime wave arcs left & right
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xF2CC74, alpha: 0.38).cg)
            ctx.setLineCap(.round)
            for side in [-1.0, 1.0] as [CGFloat] {
                for idx in 0..<2 {
                    let r = CGFloat(182 + idx * 34)
                    ctx.setLineWidth(idx == 0 ? 3.5 : 2.2)
                    let startA: CGFloat = side > 0 ? -0.45 : CGFloat.pi - 0.45
                    let endA: CGFloat = side > 0 ? 0.45 : CGFloat.pi + 0.45
                    ctx.addArc(center: CGPoint(x: 512, y: 392), radius: r, startAngle: startA, endAngle: endA, clockwise: false)
                    ctx.strokePath()
                }
            }
            ctx.restoreGState()

            // Hanging crown loop
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: 478, y: 584, width: 68, height: 68))
            ctx.setStrokeColor(RGB(0xE2B55A).cg)
            ctx.setLineWidth(14.0)
            ctx.strokePath()
            ctx.addEllipse(in: CGRect(x: 478, y: 584, width: 68, height: 68))
            ctx.setStrokeColor(RGB(0xFFF0BE, alpha: 0.50).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Clapper bead peeking underneath
            let clapperRect = CGRect(x: 484, y: 244, width: 56, height: 56)
            ctx.saveGState()
            ctx.addEllipse(in: clapperRect)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFCE2A0), RGB(0xB8822A), RGB(0x5B390B)],
                center: CGPoint(x: 500, y: 280),
                radius: 42
            )
            ctx.restoreGState()

            // Brushed antique brass bell body
            let bell = CGMutablePath()
            bell.move(to: CGPoint(x: 454, y: 584))
            bell.addCurve(to: CGPoint(x: 570, y: 584), control1: CGPoint(x: 472, y: 606), control2: CGPoint(x: 552, y: 606))
            bell.addCurve(to: CGPoint(x: 618, y: 458), control1: CGPoint(x: 612, y: 556), control2: CGPoint(x: 614, y: 504))
            bell.addCurve(to: CGPoint(x: 676, y: 298), control1: CGPoint(x: 626, y: 392), control2: CGPoint(x: 660, y: 344))
            bell.addQuadCurve(to: CGPoint(x: 348, y: 298), control: CGPoint(x: 512, y: 278))
            bell.addCurve(to: CGPoint(x: 406, y: 458), control1: CGPoint(x: 364, y: 344), control2: CGPoint(x: 398, y: 392))
            bell.addCurve(to: CGPoint(x: 454, y: 584), control1: CGPoint(x: 410, y: 504), control2: CGPoint(x: 412, y: 556))
            bell.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x000000, alpha: 0.48).cg)
            ctx.addPath(bell)
            ctx.setFillColor(RGB(0xC99438).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(bell)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [
                    RGB(0x6E4915),
                    RGB(0xC89438),
                    RGB(0xFBE19C),
                    RGB(0xD29E3C),
                    RGB(0x7D5418),
                    RGB(0x4E320D),
                ],
                locations: [0.0, 0.22, 0.39, 0.56, 0.80, 1.0],
                start: CGPoint(x: 348, y: 440),
                end: CGPoint(x: 676, y: 440)
            )
            // Embossed waist bands
            for (yPos, curveDip) in [(480, 14), (456, 16), (344, 22)] as [(CGFloat, CGFloat)] {
                ctx.move(to: CGPoint(x: 332, y: yPos))
                ctx.addQuadCurve(to: CGPoint(x: 692, y: yPos), control: CGPoint(x: 512, y: yPos - curveDip))
                ctx.setStrokeColor(RGB(0x52340C, alpha: 0.65).cg)
                ctx.setLineWidth(6.0)
                ctx.strokePath()

                ctx.move(to: CGPoint(x: 332, y: yPos + 5))
                ctx.addQuadCurve(to: CGPoint(x: 692, y: yPos + 5), control: CGPoint(x: 512, y: yPos - curveDip + 5))
                ctx.setStrokeColor(RGB(0xFFF0BE, alpha: 0.45).cg)
                ctx.setLineWidth(2.4)
                ctx.strokePath()
            }
            ctx.restoreGState()

            // Crisp metallic rim stroke
            ctx.saveGState()
            ctx.addPath(bell)
            ctx.setStrokeColor(RGB(0xFCE096, alpha: 0.55).cg)
            ctx.setLineWidth(2.5)
            ctx.strokePath()
            ctx.restoreGState()

            // Flared lower lip rim highlight
            ctx.saveGState()
            ctx.move(to: CGPoint(x: 348, y: 298))
            ctx.addQuadCurve(to: CGPoint(x: 676, y: 298), control: CGPoint(x: 512, y: 278))
            ctx.setStrokeColor(RGB(0xFFEAA8, alpha: 0.78).cg)
            ctx.setLineWidth(5.5)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()

            // Crown cap collar
            let cap = CGRect(x: 472, y: 572, width: 80, height: 22)
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: cap, cornerWidth: 10, cornerHeight: 10, transform: nil))
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xFCE2A0), RGB(0x8E5D1A)], start: CGPoint(x: 472, y: 583), end: CGPoint(x: 552, y: 583))
            ctx.restoreGState()
        }
    }

    // MARK: - 4. Dharma Wheel (dev-dharma)

    private static func renderDharmaWheel() -> CGImage {
        makeDevotionFolder(
            backTop: RGB(0x1D2856),
            backBottom: RGB(0x0E1532),
            frontTop: RGB(0x19234D),
            frontBottom: RGB(0x0A1026),
            insertTop: RGB(0xF6D37C),
            insertBottom: RGB(0xC28A2A),
            insertBorder: RGB(0xFFE8A6, alpha: 0.45),
            frontTopHighlightAlpha: 0.28,
            noiseOpacity: 0.036,
            noiseSeed: 104
        ) { ctx, _ in
            drawRadialGradient(
                ctx,
                colors: [RGB(0x3D55A8, alpha: 0.40), RGB(0xE8B44D, alpha: 0.14), RGB(0x0A1026, alpha: 0.0)],
                center: center,
                radius: 300
            )
            drawSubtleCornerFrame(ctx, rect: frontRect.insetBy(dx: 28, dy: 28), radius: 36, color: RGB(0xE2B24E, alpha: 0.22), lineWidth: 2.0)

            let outerR: CGFloat = 172
            let innerR: CGFloat = 132
            let hubR: CGFloat = 46

            // Soft wheel shadow
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: RGB(0x000000, alpha: 0.45).cg)
            ctx.addEllipse(in: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2))
            ctx.setStrokeColor(RGB(0xD8A23B).cg)
            ctx.setLineWidth(28.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Eight graceful turned spokes + outer pegs (finials)
            for i in 0..<8 {
                let angle = CGFloat(i) * (CGFloat.pi / 4)
                ctx.saveGState()
                ctx.translateBy(x: center.x, y: center.y)
                ctx.rotate(by: angle)

                // Spoke shaft (tapered lathe contour)
                let spoke = CGMutablePath()
                spoke.move(to: CGPoint(x: -7, y: hubR - 4))
                spoke.addLine(to: CGPoint(x: -11, y: hubR + 36))
                spoke.addLine(to: CGPoint(x: -6, y: innerR + 8))
                spoke.addLine(to: CGPoint(x: 6, y: innerR + 8))
                spoke.addLine(to: CGPoint(x: 11, y: hubR + 36))
                spoke.addLine(to: CGPoint(x: 7, y: hubR - 4))
                spoke.closeSubpath()

                ctx.saveGState()
                ctx.addPath(spoke)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFE7A2), RGB(0xD2972E), RGB(0x8A5912)],
                    start: CGPoint(x: -11, y: 90),
                    end: CGPoint(x: 11, y: 90)
                )
                ctx.restoreGState()

                // Outer decorative peg / finial
                let finial = CGMutablePath()
                finial.move(to: CGPoint(x: -10, y: outerR + 4))
                finial.addLine(to: CGPoint(x: -14, y: outerR + 24))
                finial.addQuadCurve(to: CGPoint(x: 14, y: outerR + 24), control: CGPoint(x: 0, y: outerR + 46))
                finial.addLine(to: CGPoint(x: 10, y: outerR + 4))
                finial.closeSubpath()
                ctx.saveGState()
                ctx.addPath(finial)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0xFFF0BE), RGB(0xC98D26)], start: CGPoint(x: -14, y: outerR + 24), end: CGPoint(x: 14, y: outerR + 24))
                ctx.restoreGState()
                ctx.restoreGState()
            }

            // Outer golden ring with bevel highlights
            ctx.saveGState()
            let ringPath = CGMutablePath()
            ringPath.addEllipse(in: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2))
            ringPath.addEllipse(in: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2))
            ctx.addPath(ringPath)
            ctx.clip(using: .evenOdd)
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFF0BE), RGB(0xD9A034), RGB(0x8B5A12), RGB(0xE8B44D)],
                start: CGPoint(x: center.x - outerR, y: center.y + outerR),
                end: CGPoint(x: center.x + outerR, y: center.y - outerR)
            )
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2))
            ctx.setStrokeColor(RGB(0xFFF2C6, alpha: 0.65).cg)
            ctx.setLineWidth(2.4)
            ctx.strokePath()
            ctx.addEllipse(in: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2))
            ctx.setStrokeColor(RGB(0x5E3B0C, alpha: 0.65).cg)
            ctx.setLineWidth(2.4)
            ctx.strokePath()
            ctx.restoreGState()

            // Central hub rosette
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: center.x - hubR, y: center.y - hubR, width: hubR * 2, height: hubR * 2))
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFF2C4), RGB(0xDCA338), RGB(0x8A5612)],
                center: CGPoint(x: center.x - 10, y: center.y + 12),
                radius: hubR * 1.4
            )
            ctx.restoreGState()

            // Recessed inner indigo core + 8 tiny dots
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: center.x - 22, y: center.y - 22, width: 44, height: 44))
            ctx.setFillColor(RGB(0x162048).cg)
            ctx.fillPath()
            ctx.addEllipse(in: CGRect(x: center.x - 22, y: center.y - 22, width: 44, height: 44))
            ctx.setStrokeColor(RGB(0xFCE096, alpha: 0.85).cg)
            ctx.setLineWidth(2.2)
            ctx.strokePath()

            ctx.addEllipse(in: CGRect(x: center.x - 9, y: center.y - 9, width: 18, height: 18))
            ctx.setFillColor(RGB(0xFCE096).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Corner subtle golden sparkles
            drawSpark(ctx, at: CGPoint(x: 248, y: 580), radius: 10, color: RGB(0xFCE2A0, alpha: 0.55))
            drawSpark(ctx, at: CGPoint(x: 776, y: 580), radius: 10, color: RGB(0xFCE2A0, alpha: 0.55))
        }
    }

    // MARK: - 5. Crescent Light (dev-crescent)

    private static func renderCrescentLight() -> CGImage {
        makeDevotionFolder(
            backTop: RGB(0x0F4D3F),
            backBottom: RGB(0x062A22),
            frontTop: RGB(0x0D4538),
            frontBottom: RGB(0x05221B),
            insertTop: RGB(0xE9DFBA),
            insertBottom: RGB(0xB8A670),
            insertBorder: RGB(0xF6EDC8, alpha: 0.44),
            frontTopHighlightAlpha: 0.28,
            noiseOpacity: 0.036,
            noiseSeed: 105
        ) { ctx, _ in
            // Graceful pointed Moorish/Islamic sanctuary arch frame
            func pointedArchPath(centerX: CGFloat, bottomY: CGFloat, halfW: CGFloat, shoulderY: CGFloat, peakY: CGFloat) -> CGPath {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: centerX - halfW, y: bottomY))
                p.addLine(to: CGPoint(x: centerX - halfW, y: shoulderY))
                p.addCurve(
                    to: CGPoint(x: centerX, y: peakY),
                    control1: CGPoint(x: centerX - halfW - 14, y: shoulderY + (peakY - shoulderY) * 0.62),
                    control2: CGPoint(x: centerX - halfW * 0.26, y: peakY - 12)
                )
                p.addCurve(
                    to: CGPoint(x: centerX + halfW, y: shoulderY),
                    control1: CGPoint(x: centerX + halfW * 0.26, y: peakY - 12),
                    control2: CGPoint(x: centerX + halfW + 14, y: shoulderY + (peakY - shoulderY) * 0.62)
                )
                p.addLine(to: CGPoint(x: centerX + halfW, y: bottomY))
                p.closeSubpath()
                return p
            }

            // Faint geometric diamond lattice in spandrels
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xD8C384, alpha: 0.12).cg)
            ctx.setLineWidth(1.4)
            let step: CGFloat = 58
            var gx: CGFloat = folderLeft
            while gx <= folderRight + step {
                ctx.move(to: CGPoint(x: gx, y: folderBottom))
                ctx.addLine(to: CGPoint(x: gx - 260, y: folderFrontTop))
                ctx.move(to: CGPoint(x: gx - 260, y: folderBottom))
                ctx.addLine(to: CGPoint(x: gx, y: folderFrontTop))
                gx += step
            }
            ctx.strokePath()
            ctx.restoreGState()

            let outerArch = pointedArchPath(centerX: 512, bottomY: 222, halfW: 204, shoulderY: 454, peakY: 642)
            let innerArch = pointedArchPath(centerX: 512, bottomY: 238, halfW: 184, shoulderY: 450, peakY: 616)

            // Outer gold arch frame
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: RGB(0x000000, alpha: 0.35).cg)
            ctx.addPath(outerArch)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xF6E4AC), RGB(0xC9A858), RGB(0x8E7030)],
                start: CGPoint(x: 308, y: 642),
                end: CGPoint(x: 716, y: 222)
            )
            ctx.restoreGState()

            // Night-emerald luminous dome interior
            ctx.saveGState()
            ctx.addPath(innerArch)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0x082A24), RGB(0x0E3F35), RGB(0x165949)],
                start: CGPoint(x: 512, y: 616),
                end: CGPoint(x: 512, y: 238)
            )
            drawRadialGradient(
                ctx,
                colors: [RGB(0xE8DA9E, alpha: 0.34), RGB(0x2F7E68, alpha: 0.16), RGB(0x082A24, alpha: 0.0)],
                center: CGPoint(x: 512, y: 444),
                radius: 210
            )
            // Soft bottom threshold glow
            drawLinearGradient(
                ctx,
                colors: [RGB(0x082A24, alpha: 0.0), RGB(0xE8D292, alpha: 0.18)],
                start: CGPoint(x: 512, y: 310),
                end: CGPoint(x: 512, y: 238)
            )
            ctx.restoreGState()

            // Delicate silver-gold crescent moon
            let moonOuter = CGRect(x: 512 - 102, y: 432 - 96, width: 204, height: 204)
            let moonCut = CGRect(x: 512 - 64, y: 432 - 68, width: 174, height: 174)
            let crescent = CGMutablePath()
            crescent.addEllipse(in: moonOuter)
            crescent.addEllipse(in: moonCut)

            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 20, color: RGB(0xF6E5AD, alpha: 0.50).cg)
            ctx.addPath(crescent)
            ctx.clip(using: .evenOdd)
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFFDF0), RGB(0xE8D59C), RGB(0xC2A45E)],
                start: CGPoint(x: 410, y: 540),
                end: CGPoint(x: 614, y: 336)
            )
            ctx.restoreGState()

            // Crisp 8-point star cradled by crescent
            let starCenter = CGPoint(x: 562, y: 472)
            let starPath = drawStarPath(center: starCenter, outerRadius: 34, innerRadius: 15, points: 8)
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 16, color: RGB(0xFFF3C6, alpha: 0.65).cg)
            ctx.addPath(starPath)
            ctx.setFillColor(RGB(0xFFF7D6).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Small companion stars inside arch
            drawSpark(ctx, at: CGPoint(x: 422, y: 534), radius: 7, color: RGB(0xFFF3CE, alpha: 0.68))
            drawSpark(ctx, at: CGPoint(x: 604, y: 548), radius: 6, color: RGB(0xFFF3CE, alpha: 0.55))
            drawSpark(ctx, at: CGPoint(x: 446, y: 318), radius: 5, color: RGB(0xFFF3CE, alpha: 0.45))

            // Fine arch base sill bar
            let sill = CGRect(x: 288, y: 218, width: 448, height: 14)
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: sill, cornerWidth: 7, cornerHeight: 7, transform: nil))
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xF6E4AC), RGB(0xA8843D)], start: CGPoint(x: 288, y: 232), end: CGPoint(x: 736, y: 218))
            ctx.restoreGState()
        }
    }

    // MARK: - 6. Grace Cross (dev-grace)

    private static func renderGraceCross() -> CGImage {
        makeDevotionFolder(
            backTop: RGB(0x232E42),
            backBottom: RGB(0x111824),
            frontTop: RGB(0x1F2A3C),
            frontBottom: RGB(0x0E141E),
            insertTop: RGB(0xF2E5C4),
            insertBottom: RGB(0xC2AD80),
            insertBorder: RGB(0xFFF0CB, alpha: 0.40),
            frontTopHighlightAlpha: 0.30,
            noiseOpacity: 0.036,
            noiseSeed: 106
        ) { ctx, _ in
            let crossCenter = CGPoint(x: 512, y: 452)

            // Soft cathedral light rays fanning out
            ctx.saveGState()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFE7B0, alpha: 0.38), RGB(0x8FAAD8, alpha: 0.14), RGB(0x0E141E, alpha: 0.0)],
                center: crossCenter,
                radius: 300
            )
            for i in 0..<12 {
                let angle = CGFloat(i) * (CGFloat.pi * 2 / 12)
                let ray = CGMutablePath()
                ray.move(to: crossCenter)
                ray.addLine(to: CGPoint(x: crossCenter.x + cos(angle - 0.07) * 280, y: crossCenter.y + sin(angle - 0.07) * 280))
                ray.addLine(to: CGPoint(x: crossCenter.x + cos(angle + 0.07) * 280, y: crossCenter.y + sin(angle + 0.07) * 280))
                ray.closeSubpath()
                ctx.addPath(ray)
                ctx.setFillColor(RGB(0xFFF0C6, alpha: i % 2 == 0 ? 0.055 : 0.025).cg)
                ctx.fillPath()
            }
            ctx.restoreGState()

            drawSubtleCornerFrame(ctx, rect: frontRect.insetBy(dx: 28, dy: 28), radius: 36, color: RGB(0xDFC484, alpha: 0.20), lineWidth: 2.0)

            // Subtle halo circle intersecting crossing
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: crossCenter.x - 108, y: crossCenter.y - 108, width: 216, height: 216))
            ctx.setStrokeColor(RGB(0xE8CC8C, alpha: 0.50).cg)
            ctx.setLineWidth(5.5)
            ctx.strokePath()
            ctx.addEllipse(in: CGRect(x: crossCenter.x - 118, y: crossCenter.y - 118, width: 236, height: 236))
            ctx.setStrokeColor(RGB(0xE8CC8C, alpha: 0.22).cg)
            ctx.setLineWidth(1.8)
            ctx.strokePath()
            ctx.restoreGState()

            // Dignified beveled cross with gently flared serifed ends
            let cross = CGMutablePath()
            cross.move(to: CGPoint(x: 482, y: 618))
            cross.addLine(to: CGPoint(x: 542, y: 618))
            cross.addQuadCurve(to: CGPoint(x: 534, y: 474), control: CGPoint(x: 532, y: 548))
            cross.addQuadCurve(to: CGPoint(x: 642, y: 482), control: CGPoint(x: 590, y: 472))
            cross.addLine(to: CGPoint(x: 642, y: 422))
            cross.addQuadCurve(to: CGPoint(x: 534, y: 430), control: CGPoint(x: 590, y: 432))
            cross.addQuadCurve(to: CGPoint(x: 544, y: 242), control: CGPoint(x: 532, y: 332))
            cross.addLine(to: CGPoint(x: 480, y: 242))
            cross.addQuadCurve(to: CGPoint(x: 490, y: 430), control: CGPoint(x: 492, y: 332))
            cross.addQuadCurve(to: CGPoint(x: 382, y: 422), control: CGPoint(x: 434, y: 432))
            cross.addLine(to: CGPoint(x: 382, y: 482))
            cross.addQuadCurve(to: CGPoint(x: 490, y: 474), control: CGPoint(x: 434, y: 472))
            cross.addQuadCurve(to: CGPoint(x: 482, y: 618), control: CGPoint(x: 492, y: 548))
            cross.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 22, color: RGB(0x000000, alpha: 0.45).cg)
            ctx.addPath(cross)
            ctx.setFillColor(RGB(0xE2C17A).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(cross)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFF6DB), RGB(0xE6C782), RGB(0xB4893C), RGB(0x7D5B20)],
                start: CGPoint(x: 410, y: 618),
                end: CGPoint(x: 614, y: 242)
            )
            // Soft warm specular centerline
            ctx.move(to: CGPoint(x: 512, y: 604))
            ctx.addLine(to: CGPoint(x: 512, y: 256))
            ctx.move(to: CGPoint(x: 398, y: 452))
            ctx.addLine(to: CGPoint(x: 626, y: 452))
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.42).cg)
            ctx.setLineWidth(3.0)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(cross)
            ctx.setStrokeColor(RGB(0xFFF5D8, alpha: 0.65).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Warm center star glint
            drawSpark(ctx, at: crossCenter, radius: 18, color: RGB(0xFFFFFF, alpha: 0.90))
        }
    }

    // MARK: - 7. Sanctuary (dev-arch)

    private static func renderSanctuary() -> CGImage {
        makeDevotionFolder(
            backTop: RGB(0xCFA173),
            backBottom: RGB(0xA47047),
            frontTop: RGB(0xF6E8D4),
            frontBottom: RGB(0xDFC4A2),
            insertTop: RGB(0xFFF7EA),
            insertBottom: RGB(0xE8D2B2),
            insertBorder: RGB(0xB98454, alpha: 0.36),
            isLight: true,
            frontTopHighlightAlpha: 0.56,
            noiseOpacity: 0.048,
            noiseSeed: 107
        ) { ctx, _ in
            // Subtle warm sandstone masonry lines
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0x9E6F44, alpha: 0.14).cg)
            ctx.setLineWidth(1.6)
            for rowY in [260, 360, 460, 560, 650] as [CGFloat] {
                ctx.move(to: CGPoint(x: folderLeft, y: rowY))
                ctx.addLine(to: CGPoint(x: folderRight, y: rowY))
            }
            ctx.strokePath()
            ctx.restoreGState()

            func archShape(halfW: CGFloat, bottomY: CGFloat, springY: CGFloat, topY: CGFloat) -> CGPath {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 512 - halfW, y: bottomY))
                p.addLine(to: CGPoint(x: 512 - halfW, y: springY))
                p.addCurve(
                    to: CGPoint(x: 512, y: topY),
                    control1: CGPoint(x: 512 - halfW, y: springY + (topY - springY) * 0.65),
                    control2: CGPoint(x: 512 - halfW * 0.32, y: topY)
                )
                p.addCurve(
                    to: CGPoint(x: 512 + halfW, y: springY),
                    control1: CGPoint(x: 512 + halfW * 0.32, y: topY),
                    control2: CGPoint(x: 512 + halfW, y: springY + (topY - springY) * 0.65)
                )
                p.addLine(to: CGPoint(x: 512 + halfW, y: bottomY))
                p.closeSubpath()
                return p
            }

            // Outer recessed sandstone arch moulding
            let outerArch = archShape(halfW: 196, bottomY: 224, springY: 444, topY: 632)
            ctx.saveGState()
            ctx.addPath(outerArch)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xC69364), RGB(0xE8C8A2)],
                start: CGPoint(x: 512, y: 632),
                end: CGPoint(x: 512, y: 224)
            )
            ctx.restoreGState()
            ctx.saveGState()
            ctx.addPath(outerArch)
            ctx.setStrokeColor(RGB(0x8E5E36, alpha: 0.32).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Middle stepped carve ring
            let midArch = archShape(halfW: 168, bottomY: 224, springY: 440, topY: 604)
            ctx.saveGState()
            ctx.addPath(midArch)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xAE794C), RGB(0xD6AD82)],
                start: CGPoint(x: 512, y: 604),
                end: CGPoint(x: 512, y: 224)
            )
            ctx.restoreGState()

            // Inner dawn vista
            let innerArch = archShape(halfW: 142, bottomY: 224, springY: 436, topY: 578)
            ctx.saveGState()
            ctx.addPath(innerArch)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xF6BA84), RGB(0xFDE1B2), RGB(0xFFF6DF)],
                start: CGPoint(x: 512, y: 578),
                end: CGPoint(x: 512, y: 292)
            )
            // Peaceful rising sun glow
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF, alpha: 0.96), RGB(0xFFE09E, alpha: 0.72), RGB(0xF6BA84, alpha: 0.0)],
                center: CGPoint(x: 512, y: 344),
                radius: 138
            )
            ctx.addEllipse(in: CGRect(x: 512 - 54, y: 344 - 54, width: 108, height: 108))
            ctx.setFillColor(RGB(0xFFFBF0).cg)
            ctx.fillPath()

            // Gentle distant rolling hills
            let farHill = CGMutablePath()
            farHill.move(to: CGPoint(x: 350, y: 224))
            farHill.addLine(to: CGPoint(x: 350, y: 332))
            farHill.addQuadCurve(to: CGPoint(x: 674, y: 326), control: CGPoint(x: 512, y: 376))
            farHill.addLine(to: CGPoint(x: 674, y: 224))
            farHill.closeSubpath()
            ctx.addPath(farHill)
            ctx.setFillColor(RGB(0xC98E62, alpha: 0.65).cg)
            ctx.fillPath()

            // Sanctuary floor courtyard
            ctx.setFillColor(RGB(0xB47E52).cg)
            ctx.fill(CGRect(x: 350, y: 224, width: 324, height: 84))

            // Tranquil sunlit stone path leading toward the dawn
            let pathP = CGMutablePath()
            pathP.move(to: CGPoint(x: 492, y: 308))
            pathP.addLine(to: CGPoint(x: 532, y: 308))
            pathP.addLine(to: CGPoint(x: 584, y: 224))
            pathP.addLine(to: CGPoint(x: 440, y: 224))
            pathP.closeSubpath()
            ctx.addPath(pathP)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFF4D4, alpha: 0.88), RGB(0xE8BA80, alpha: 0.48)],
                start: CGPoint(x: 512, y: 308),
                end: CGPoint(x: 512, y: 224)
            )
            ctx.restoreGState()

            // Flanking carved stone pilaster columns
            for xPos in [286, 706] as [CGFloat] {
                let col = CGRect(x: xPos, y: 224, width: 32, height: 222)
                ctx.saveGState()
                ctx.addRect(col)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0xE9C9A2), RGB(0xC28F62)], start: CGPoint(x: col.minX, y: col.midY), end: CGPoint(x: col.maxX, y: col.midY))
                ctx.restoreGState()
                // Capital & base plinth
                ctx.saveGState()
                ctx.setFillColor(RGB(0xB98556).cg)
                ctx.fill(CGRect(x: xPos - 8, y: 442, width: 48, height: 14))
                ctx.fill(CGRect(x: xPos - 8, y: 224, width: 48, height: 14))
                ctx.restoreGState()
            }

            // Base stone step
            let step = CGRect(x: 248, y: 204, width: 528, height: 22)
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: step, cornerWidth: 8, cornerHeight: 8, transform: nil))
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xD8AE84), RGB(0xA67248)], start: CGPoint(x: 512, y: 226), end: CGPoint(x: 512, y: 204))
            ctx.restoreGState()
        }
    }

    // MARK: - 8. Peace Dove (dev-peace)

    private static func renderPeaceDove() -> CGImage {
        makeDevotionFolder(
            backTop: RGB(0x70A8CF),
            backBottom: RGB(0x4C80AA),
            frontTop: RGB(0xE6F2FA),
            frontBottom: RGB(0xB8D6EC),
            insertTop: RGB(0xFFFFFF),
            insertBottom: RGB(0xE6F1F8),
            insertBorder: RGB(0x6FA0C4, alpha: 0.30),
            isLight: true,
            frontTopHighlightAlpha: 0.65,
            noiseOpacity: 0.024,
            noiseSeed: 108
        ) { ctx, _ in
            // Serene radial sky glow
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF, alpha: 0.85), RGB(0xDCEEF9, alpha: 0.25), RGB(0xB8D6EC, alpha: 0.0)],
                center: CGPoint(x: 512, y: 448),
                radius: 290
            )
            // Delicate halo ring
            drawSacredHalo(ctx, center: CGPoint(x: 512, y: 444), radius: 196, color: RGB(0x5B8FB8, alpha: 0.32), rays: 24, innerRatio: 0.82)

            // Crisp white geometric ascending dove
            // Back wing
            let backWing = CGMutablePath()
            backWing.move(to: CGPoint(x: 492, y: 446))
            backWing.addCurve(to: CGPoint(x: 432, y: 612), control1: CGPoint(x: 446, y: 504), control2: CGPoint(x: 422, y: 562))
            backWing.addCurve(to: CGPoint(x: 526, y: 500), control1: CGPoint(x: 478, y: 586), control2: CGPoint(x: 518, y: 544))
            backWing.closeSubpath()

            ctx.saveGState()
            ctx.addPath(backWing)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xFFFFFF), RGB(0xD3E5F2)], start: CGPoint(x: 432, y: 612), end: CGPoint(x: 526, y: 446))
            ctx.restoreGState()

            // Swept main body + graceful arched neck & tail fan
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 616, y: 518)) // beak base
            body.addCurve(to: CGPoint(x: 544, y: 528), control1: CGPoint(x: 604, y: 554), control2: CGPoint(x: 564, y: 554))
            body.addCurve(to: CGPoint(x: 468, y: 442), control1: CGPoint(x: 526, y: 504), control2: CGPoint(x: 504, y: 468))
            // Tail fan
            body.addLine(to: CGPoint(x: 342, y: 374))
            body.addCurve(to: CGPoint(x: 396, y: 318), control1: CGPoint(x: 348, y: 342), control2: CGPoint(x: 370, y: 326))
            body.addCurve(to: CGPoint(x: 572, y: 372), control1: CGPoint(x: 454, y: 312), control2: CGPoint(x: 534, y: 328))
            body.addCurve(to: CGPoint(x: 616, y: 518), control1: CGPoint(x: 610, y: 416), control2: CGPoint(x: 622, y: 472))
            body.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x36648A, alpha: 0.22).cg)
            ctx.addPath(body)
            ctx.setFillColor(RGB(0xFFFFFF).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(body)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFFFFF), RGB(0xEFF6FB), RGB(0xCFE2F0)],
                start: CGPoint(x: 540, y: 550),
                end: CGPoint(x: 410, y: 318)
            )
            ctx.restoreGState()

            // Swept primary front wing
            let frontWing = CGMutablePath()
            frontWing.move(to: CGPoint(x: 526, y: 434))
            frontWing.addCurve(to: CGPoint(x: 332, y: 562), control1: CGPoint(x: 448, y: 484), control2: CGPoint(x: 382, y: 526))
            frontWing.addCurve(to: CGPoint(x: 368, y: 492), control1: CGPoint(x: 334, y: 532), control2: CGPoint(x: 348, y: 508))
            frontWing.addCurve(to: CGPoint(x: 416, y: 432), control1: CGPoint(x: 382, y: 468), control2: CGPoint(x: 396, y: 448))
            frontWing.addCurve(to: CGPoint(x: 526, y: 434), control1: CGPoint(x: 446, y: 408), control2: CGPoint(x: 492, y: 414))
            frontWing.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x46769C, alpha: 0.16).cg)
            ctx.addPath(frontWing)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFFFFF), RGB(0xE1EFF8)],
                start: CGPoint(x: 350, y: 556),
                end: CGPoint(x: 504, y: 422)
            )
            // Soft feather dividers
            ctx.setStrokeColor(RGB(0x95B9D6, alpha: 0.45).cg)
            ctx.setLineWidth(2.0)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 374, y: 498)); ctx.addQuadCurve(to: CGPoint(x: 486, y: 436), control: CGPoint(x: 434, y: 458))
            ctx.move(to: CGPoint(x: 402, y: 454)); ctx.addQuadCurve(to: CGPoint(x: 498, y: 426), control: CGPoint(x: 454, y: 432))
            ctx.strokePath()
            ctx.restoreGState()

            // Delicate beak
            let beak = CGMutablePath()
            beak.move(to: CGPoint(x: 614, y: 522))
            beak.addLine(to: CGPoint(x: 646, y: 514))
            beak.addLine(to: CGPoint(x: 614, y: 506))
            beak.closeSubpath()
            ctx.saveGState()
            ctx.addPath(beak)
            ctx.setFillColor(RGB(0xE2AE5A).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Gentle olive branch held by beak
            ctx.saveGState()
            ctx.move(to: CGPoint(x: 638, y: 514))
            ctx.addCurve(to: CGPoint(x: 706, y: 404), control1: CGPoint(x: 668, y: 484), control2: CGPoint(x: 696, y: 446))
            ctx.setStrokeColor(RGB(0x5E7A48).cg)
            ctx.setLineWidth(4.5)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()

            let leaves: [(CGFloat, CGFloat, CGFloat)] = [
                (658, 492, 0.55),
                (678, 464, -1.05),
                (684, 444, 0.35),
                (700, 418, -0.88),
                (662, 468, -1.35),
            ]
            for (lx, ly, la) in leaves {
                ctx.saveGState()
                ctx.translateBy(x: lx, y: ly)
                ctx.rotate(by: la)
                let leaf = drawPetalPath(length: 34, width: 11, baseOffset: 0, pinch: 0.5)
                ctx.addPath(leaf)
                ctx.setFillColor(RGB(0x749856).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }

            // Quiet crisp eye
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: 582, y: 518, width: 8, height: 8))
            ctx.setFillColor(RGB(0x365B7A).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
    }

    // MARK: - 9. Prayer Candle (dev-candle)

    private static func renderPrayerCandle() -> CGImage {
        makeDevotionFolder(
            backTop: RGB(0x4E2346),
            backBottom: RGB(0x281024),
            frontTop: RGB(0x441F3E),
            frontBottom: RGB(0x1E0C1C),
            insertTop: RGB(0xF8E4BE),
            insertBottom: RGB(0xCCA46E),
            insertBorder: RGB(0xFFE9C4, alpha: 0.36),
            frontTopHighlightAlpha: 0.28,
            noiseOpacity: 0.04,
            noiseSeed: 109
        ) { ctx, _ in
            // Warm flickering plum-amber halo
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFD678, alpha: 0.50), RGB(0xE07A3A, alpha: 0.22), RGB(0x1E0C1C, alpha: 0.0)],
                center: CGPoint(x: 512, y: 526),
                radius: 295
            )
            drawSubtleCornerFrame(ctx, rect: frontRect.insetBy(dx: 28, dy: 28), radius: 36, color: RGB(0xE8B978, alpha: 0.18), lineWidth: 2.0)

            // Antique brass saucer holder + finger loop
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: 604, y: 244, width: 52, height: 42))
            ctx.setStrokeColor(RGB(0xD8A24A).cg)
            ctx.setLineWidth(10.0)
            ctx.strokePath()
            ctx.restoreGState()

            let saucer = CGRect(x: 374, y: 234, width: 276, height: 40)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x000000, alpha: 0.45).cg)
            ctx.addEllipse(in: saucer)
            ctx.setFillColor(RGB(0xC99034).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addEllipse(in: saucer)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFCE29C), RGB(0xC4862C), RGB(0x6E420E)],
                start: CGPoint(x: 374, y: saucer.midY),
                end: CGPoint(x: 650, y: saucer.midY)
            )
            ctx.restoreGState()

            // Tall ivory taper candle column
            let bodyRect = CGRect(x: 468, y: 262, width: 88, height: 222)
            let bodyPath = CGPath(roundedRect: bodyRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 16, color: RGB(0x000000, alpha: 0.35).cg)
            ctx.addPath(bodyPath)
            ctx.setFillColor(RGB(0xFFF3DB).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(bodyPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xD8BC94), RGB(0xFFF6E4), RGB(0xFFFFFF), RGB(0xEAD2AE), RGB(0xB89468)],
                locations: [0.0, 0.25, 0.48, 0.78, 1.0],
                start: CGPoint(x: 468, y: 370),
                end: CGPoint(x: 556, y: 370)
            )
            // Warm glowing subsurface wash near top
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFD06A, alpha: 0.56), RGB(0xFFF6E4, alpha: 0.0)],
                start: CGPoint(x: 512, y: 484),
                end: CGPoint(x: 512, y: 390)
            )
            ctx.restoreGState()

            // Wax drips down front edge
            let drip1 = CGPath(roundedRect: CGRect(x: 482, y: 416, width: 16, height: 64), cornerWidth: 8, cornerHeight: 8, transform: nil)
            let drip2 = CGPath(roundedRect: CGRect(x: 526, y: 434, width: 14, height: 46), cornerWidth: 7, cornerHeight: 7, transform: nil)
            ctx.saveGState()
            ctx.addPath(drip1)
            ctx.addPath(drip2)
            ctx.setFillColor(RGB(0xFFF6E2).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Top molten wax dish
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: 468, y: 472, width: 88, height: 22))
            ctx.setFillColor(RGB(0xFCE5AE).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Wick
            ctx.saveGState()
            ctx.move(to: CGPoint(x: 512, y: 482))
            ctx.addLine(to: CGPoint(x: 512, y: 506))
            ctx.setStrokeColor(RGB(0x2B1610).cg)
            ctx.setLineWidth(4.5)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()

            // Luminous teardrop flame
            func paintFlame(baseY: CGFloat, height: CGFloat, width: CGFloat, top: RGB, bottom: RGB) {
                let f = CGMutablePath()
                f.move(to: CGPoint(x: 512, y: baseY))
                f.addCurve(to: CGPoint(x: 512, y: baseY + height), control1: CGPoint(x: 512 + width, y: baseY + height * 0.25), control2: CGPoint(x: 512 + width * 0.42, y: baseY + height * 0.72))
                f.addCurve(to: CGPoint(x: 512, y: baseY), control1: CGPoint(x: 512 - width * 0.42, y: baseY + height * 0.72), control2: CGPoint(x: 512 - width, y: baseY + height * 0.25))
                f.closeSubpath()
                ctx.saveGState()
                ctx.addPath(f)
                ctx.clip()
                drawLinearGradient(ctx, colors: [top, bottom], start: CGPoint(x: 512, y: baseY + height), end: CGPoint(x: 512, y: baseY))
                ctx.restoreGState()
            }

            paintFlame(baseY: 498, height: 128, width: 50, top: RGB(0xFFAE36, alpha: 0.94), bottom: RGB(0xE2561E))
            paintFlame(baseY: 502, height: 96, width: 32, top: RGB(0xFFF09C), bottom: RGB(0xFF9C20))
            paintFlame(baseY: 506, height: 56, width: 17, top: RGB(0xFFFFFF), bottom: RGB(0xFFF0BA))

            // Gentle drifting bokeh specks
            for (bx, by, br) in [(396, 560, 6), (626, 594, 5), (434, 622, 4), (602, 502, 4.5), (370, 444, 3.5)] as [(CGFloat, CGFloat, CGFloat)] {
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2))
                ctx.setFillColor(RGB(0xFFE7B0, alpha: 0.56).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }
        }
    }

    // MARK: - 10. Scripture (dev-scripture)

    private static func renderScripture() -> CGImage {
        makeDevotionFolder(
            backTop: RGB(0x6D1E2B),
            backBottom: RGB(0x3E0E17),
            frontTop: RGB(0x601925),
            frontBottom: RGB(0x300910),
            insertTop: RGB(0xF8EED8),
            insertBottom: RGB(0xE2CEAA),
            insertBorder: RGB(0xD8A84E, alpha: 0.48),
            frontTopHighlightAlpha: 0.26,
            noiseOpacity: 0.048,
            noiseSeed: 110
        ) { ctx, _ in
            // Subtle leather dimple texture on cover
            drawPebbleLeatherTexture(ctx, rect: frontRect, opacity: 0.14, seed: 812)

            // Hanging gold-tipped silk bookmark ribbon
            let ribbon = CGMutablePath()
            ribbon.move(to: CGPoint(x: 566, y: 282))
            ribbon.addLine(to: CGPoint(x: 612, y: 282))
            ribbon.addLine(to: CGPoint(x: 612, y: 170))
            ribbon.addLine(to: CGPoint(x: 589, y: 196))
            ribbon.addLine(to: CGPoint(x: 566, y: 170))
            ribbon.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x000000, alpha: 0.40).cg)
            ctx.addPath(ribbon)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xE2A438), RGB(0xC98222), RGB(0xE8B44C)],
                start: CGPoint(x: 566, y: 226),
                end: CGPoint(x: 612, y: 226)
            )
            ctx.restoreGState()

            // Gilded page stack block peeking beneath book cover
            let pageRect = CGRect(x: 344, y: 256, width: 356, height: 356)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x000000, alpha: 0.48).cg)
            ctx.addPath(CGPath(roundedRect: pageRect, cornerWidth: 16, cornerHeight: 16, transform: nil))
            ctx.setFillColor(RGB(0xE5C474).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Fine page edge lines along bottom & right
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0x9E752E, alpha: 0.50).cg)
            ctx.setLineWidth(1.5)
            for offset in [4, 9, 14] as [CGFloat] {
                ctx.move(to: CGPoint(x: pageRect.minX + 12, y: pageRect.minY + offset))
                ctx.addLine(to: CGPoint(x: pageRect.maxX - 4, y: pageRect.minY + offset))
            }
            ctx.strokePath()
            ctx.restoreGState()

            // Main leather-bound sacred ledger cover
            let bookRect = CGRect(x: 326, y: 274, width: 356, height: 356)
            let bookPath = CGPath(roundedRect: bookRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
            ctx.saveGState()
            ctx.addPath(bookPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0x78202E), RGB(0x4E111B), RGB(0x360A11)],
                start: CGPoint(x: 326, y: 630),
                end: CGPoint(x: 682, y: 274)
            )
            // Raised vertical spine groove & ribs on left edge
            ctx.setFillColor(RGB(0x000000, alpha: 0.25).cg)
            ctx.fill(CGRect(x: 368, y: 274, width: 8, height: 356))
            for ry in [326, 404, 494, 572] as [CGFloat] {
                ctx.setFillColor(RGB(0xE2B55A, alpha: 0.55).cg)
                ctx.fill(CGRect(x: 326, y: ry, width: 44, height: 6))
            }
            ctx.restoreGState()

            // Embossed gold frame + inner diamond flourish
            ctx.saveGState()
            ctx.addPath(bookPath)
            ctx.setStrokeColor(RGB(0xE6B95E, alpha: 0.72).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()

            let innerFrame = CGRect(x: 396, y: 306, width: 254, height: 292)
            drawSubtleCornerFrame(ctx, rect: innerFrame, radius: 10, color: RGB(0xE8BC60, alpha: 0.85), lineWidth: 2.6)
            drawSubtleCornerFrame(ctx, rect: innerFrame.insetBy(dx: 10, dy: 10), radius: 6, color: RGB(0xE8BC60, alpha: 0.45), lineWidth: 1.5)

            // Center diamond rosette emblem
            let emblemC = CGPoint(x: innerFrame.midX, y: innerFrame.midY)
            let outerD = drawDiamond(ctx, center: emblemC, rx: 64, ry: 78)
            ctx.saveGState()
            ctx.addPath(outerD)
            ctx.setStrokeColor(RGB(0xF6D582).cg)
            ctx.setLineWidth(3.2)
            ctx.strokePath()

            let innerD = drawDiamond(ctx, center: emblemC, rx: 46, ry: 56)
            ctx.addPath(innerD)
            ctx.setFillColor(RGB(0xE2B14D, alpha: 0.24).cg)
            ctx.fillPath()
            ctx.addPath(innerD)
            ctx.setStrokeColor(RGB(0xFBE4A4, alpha: 0.70).cg)
            ctx.setLineWidth(1.8)
            ctx.strokePath()
            ctx.restoreGState()

            drawSpark(ctx, at: emblemC, radius: 22, color: RGB(0xFCE4A0))

            // Corner filigree dots
            for (cx, cy) in [
                (innerFrame.minX + 20, innerFrame.maxY - 20),
                (innerFrame.maxX - 20, innerFrame.maxY - 20),
                (innerFrame.minX + 20, innerFrame.minY + 20),
                (innerFrame.maxX - 20, innerFrame.minY + 20),
            ] as [(CGFloat, CGFloat)] {
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: cx - 4, y: cy - 4, width: 8, height: 8))
                ctx.setFillColor(RGB(0xF6D582, alpha: 0.85).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }
        }
    }
}
