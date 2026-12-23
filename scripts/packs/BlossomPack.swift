import AppKit
import CoreGraphics
import Foundation

enum BlossomPack {
    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packID = "pack-blossom"
        let category = "Blossom"
        let folderDir = resourcesDir.appendingPathComponent("IconPacks/Blossom")
        try ensureDir(folderDir)
        try ensureDir(coversDir)

        let specs: [(id: String, name: String, draw: () -> CGImage)] = [
            ("blossom-sakura", "Sakura", renderSakura),
            ("blossom-lotus", "Lotus", renderLotus),
            ("blossom-lavender", "Lavender", renderLavender),
            ("blossom-sunflower", "Sunflower", renderSunflower),
            ("blossom-rose", "Velvet Rose", renderVelvetRose),
            ("blossom-daisy", "Daisy", renderDaisy),
            ("blossom-hibiscus", "Hibiscus", renderHibiscus),
            ("blossom-tulip", "Tulip", renderTulip),
            ("blossom-marigold", "Marigold", renderMarigold),
            ("blossom-wisteria", "Wisteria", renderWisteria),
        ]

        var icons: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for item in specs {
            let image = item.draw()
            try savePNG(image, to: folderDir.appendingPathComponent("\(item.id).png"))
            icons.append(
                IconSpec(
                    id: item.id,
                    name: item.name,
                    category: category,
                    packID: packID,
                    imagePath: "IconPacks/Blossom/\(item.id).png",
                    isPaid: true
                )
            )
            rendered.append((item.id, image))
            byID[item.id] = image
        }

        let coverImages = [
            byID["blossom-lotus"],
            byID["blossom-sunflower"],
            byID["blossom-sakura"],
        ].compactMap { $0 }

        let cover = renderCover(
            bgTop: 0x3E283B,
            bgBottom: 0x1A1120,
            accentGlow: 0xF4A8C0,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("blossom-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: "Blossom",
            description: "Ten serene botanical folders blooming with sakura, lotus, lavender, tulip, rose, and spring petals.",
            coverImagePath: "IconPacks/Covers/blossom-cover.png",
            isPaid: true,
            sortOrder: 14
        )

        return PackOutput(pack: pack, icons: icons, rendered: rendered)
    }

    // MARK: - Shared Botanical Folder Shell & Vector Primitives

    private static let frontRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: folderFrontTop - folderBottom
    )
    private static let backRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: tabTopY - folderBottom
    )

    private static func makeBlossomFolder(
        backColors: [RGB],
        frontColors: [RGB],
        sheetTint: RGB? = RGB(0xFDF9F3),
        isLight: Bool = false,
        backRimAlpha: CGFloat = 0.30,
        frontHighlightAlpha: CGFloat = 0.44,
        frontBorderAlpha: CGFloat = 0.16,
        noiseOpacity: CGFloat = 0.032,
        noiseSeed: UInt64 = 1401,
        decorateSheet: ((CGContext, CGRect) -> Void)? = nil,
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
            colors: backColors,
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        addSubtleNoise(ctx, rect: backRect, opacity: noiseOpacity, seed: noiseSeed)
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: backRimAlpha)
        if isLight {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Peeking vellum herbarium insert sheet
        if let tint = sheetTint {
            let sheetRect = CGRect(x: 122, y: folderFrontTop - 74, width: 780, height: 112)
            drawPaperSheet(ctx, rect: sheetRect, tint: tint, corner: 24)
            if let decorateSheet {
                let sheetPath = CGPath(roundedRect: sheetRect, cornerWidth: 24, cornerHeight: 24, transform: nil)
                ctx.saveGState()
                ctx.addPath(sheetPath)
                ctx.clip()
                decorateSheet(ctx, sheetRect)
                ctx.restoreGState()
            }
            if isLight {
                ctx.saveGState()
                let sheetPath = CGPath(roundedRect: sheetRect, cornerWidth: 24, cornerHeight: 24, transform: nil)
                ctx.addPath(sheetPath)
                ctx.setStrokeColor(RGB(0x000000, alpha: 0.06).cg)
                ctx.setLineWidth(1.5)
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        drawFrontDropShadow(ctx, front: front)

        // Front plate
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: frontColors,
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        decorateFront(ctx, front)
        addSubtleNoise(ctx, rect: frontRect, opacity: noiseOpacity, seed: noiseSeed &+ 53)
        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: frontHighlightAlpha, borderAlpha: frontBorderAlpha)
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

    private static func drawGradientPetal(
        _ ctx: CGContext,
        path: CGPath,
        baseY: CGFloat = 0,
        tipY: CGFloat,
        colors: [RGB],
        locations: [CGFloat]? = nil,
        shadowColor: RGB = RGB(0x000000, alpha: 0.16),
        shadowBlur: CGFloat = 10,
        shadowOffset: CGSize = CGSize(width: 0, height: -4),
        veinColor: RGB? = nil,
        veinCount: Int = 3,
        rimColor: RGB? = nil
    ) {
        // Drop shadow pass
        ctx.saveGState()
        ctx.setShadow(offset: shadowOffset, blur: shadowBlur, color: shadowColor.cg)
        ctx.addPath(path)
        ctx.setFillColor(colors.first?.cg ?? RGB(0xFFFFFF).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Smooth silk gradient fill
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: colors,
            locations: locations,
            start: CGPoint(x: 0, y: baseY),
            end: CGPoint(x: 0, y: tipY)
        )

        // Delicate radiating silk veins inside petal
        if let vc = veinColor {
            ctx.setStrokeColor(vc.cg)
            ctx.setLineWidth(1.8)
            ctx.setLineCap(.round)
            let span = max(1, veinCount - 1)
            for i in 0..<veinCount {
                let t = veinCount == 1 ? 0 : (CGFloat(i) / CGFloat(span) - 0.5) * 2.0
                ctx.move(to: CGPoint(x: t * 4.0, y: baseY + 6))
                ctx.addQuadCurve(
                    to: CGPoint(x: t * tipY * 0.24, y: tipY * 0.72),
                    control: CGPoint(x: t * tipY * 0.16, y: tipY * 0.34)
                )
            }
            ctx.strokePath()
        }
        ctx.restoreGState()

        if let rc = rimColor {
            ctx.saveGState()
            ctx.addPath(path)
            ctx.setStrokeColor(rc.cg)
            ctx.setLineWidth(1.8)
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    private static func pointedPetalPath(length: CGFloat, halfWidth: CGFloat, fullness: CGFloat = 0.58) -> CGPath {
        let p = CGMutablePath()
        p.move(to: .zero)
        p.addCurve(
            to: CGPoint(x: 0, y: length),
            control1: CGPoint(x: -halfWidth, y: length * 0.28),
            control2: CGPoint(x: -halfWidth * fullness, y: length * 0.78)
        )
        p.addCurve(
            to: .zero,
            control1: CGPoint(x: halfWidth * fullness, y: length * 0.78),
            control2: CGPoint(x: halfWidth, y: length * 0.28)
        )
        p.closeSubpath()
        return p
    }

    private static func roundedPetalPath(length: CGFloat, halfWidth: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: .zero)
        p.addCurve(
            to: CGPoint(x: 0, y: length),
            control1: CGPoint(x: -halfWidth * 0.92, y: length * 0.28),
            control2: CGPoint(x: -halfWidth * 1.15, y: length * 0.96)
        )
        p.addCurve(
            to: .zero,
            control1: CGPoint(x: halfWidth * 1.15, y: length * 0.96),
            control2: CGPoint(x: halfWidth * 0.92, y: length * 0.28)
        )
        p.closeSubpath()
        return p
    }

    private static func notchedSakuraPetalPath(length: CGFloat, halfWidth: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: .zero)
        p.addCurve(
            to: CGPoint(x: -halfWidth * 0.24, y: length * 0.98),
            control1: CGPoint(x: -halfWidth * 1.02, y: length * 0.30),
            control2: CGPoint(x: -halfWidth * 1.12, y: length * 0.86)
        )
        // Iconic cherry-blossom cleft notch
        p.addQuadCurve(
            to: CGPoint(x: 0, y: length * 0.82),
            control: CGPoint(x: -halfWidth * 0.08, y: length * 0.94)
        )
        p.addQuadCurve(
            to: CGPoint(x: halfWidth * 0.24, y: length * 0.98),
            control: CGPoint(x: halfWidth * 0.08, y: length * 0.94)
        )
        p.addCurve(
            to: .zero,
            control1: CGPoint(x: halfWidth * 1.12, y: length * 0.86),
            control2: CGPoint(x: halfWidth * 1.02, y: length * 0.30)
        )
        p.closeSubpath()
        return p
    }

    private static func drawBotanicalLeaf(
        _ ctx: CGContext,
        origin: CGPoint,
        angle: CGFloat,
        length: CGFloat,
        halfWidth: CGFloat,
        baseColor: RGB,
        tipColor: RGB,
        veinColor: RGB,
        shadowAlpha: CGFloat = 0.20
    ) {
        let path = pointedPetalPath(length: length, halfWidth: halfWidth, fullness: 0.72)
        ctx.saveGState()
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.rotate(by: angle)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x000000, alpha: shadowAlpha).cg)
        ctx.addPath(path)
        ctx.setFillColor(baseColor.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [baseColor, tipColor],
            start: CGPoint(x: 0, y: 0),
            end: CGPoint(x: 0, y: length)
        )
        // Subtle darker right half for folded leaf dimension
        ctx.setFillColor(RGB(0x000000, alpha: 0.12).cg)
        ctx.fill(CGRect(x: 0, y: 0, width: halfWidth * 1.5, height: length))
        // Midrib & lateral veins
        ctx.setStrokeColor(veinColor.cg)
        ctx.setLineWidth(2.6)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 0, y: 0))
        ctx.addLine(to: CGPoint(x: 0, y: length * 0.88))
        ctx.strokePath()
        ctx.setLineWidth(1.5)
        for i in 1...4 {
            let vy = length * CGFloat(i) * 0.165
            let vw = halfWidth * (1.0 - CGFloat(i) * 0.16) * 0.62
            ctx.move(to: CGPoint(x: 0, y: vy))
            ctx.addLine(to: CGPoint(x: -vw, y: vy + length * 0.08))
            ctx.move(to: CGPoint(x: 0, y: vy))
            ctx.addLine(to: CGPoint(x: vw, y: vy + length * 0.08))
        }
        ctx.strokePath()
        ctx.restoreGState()
        ctx.restoreGState()
    }

    // MARK: - 1. Sakura

    private static func renderSakura() -> CGImage {
        makeBlossomFolder(
            backColors: [RGB(0xB45C78), RGB(0x883D58)],
            frontColors: [RGB(0xFFF3F6), RGB(0xF9DCE6)],
            sheetTint: RGB(0xFFFBF8),
            isLight: true,
            backRimAlpha: 0.34,
            frontHighlightAlpha: 0.56,
            frontBorderAlpha: 0.24,
            noiseOpacity: 0.025,
            noiseSeed: 1411,
            decorateSheet: { ctx, r in
                ctx.setFillColor(RGB(0xDE8DA8, alpha: 0.35).cg)
                ctx.fill(CGRect(x: r.minX + 56, y: r.maxY - 22, width: 180, height: 5))
            },
            decorateFront: { ctx, _ in
                // Soft blush bokeh halo behind blossom
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.72), RGB(0xF5B8CC, alpha: 0.24), RGB(0xF5B8CC, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 446),
                    radius: 300
                )

                // Graceful dark cherry-wood branch curving across upper left to lower right
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x6E2A40, alpha: 0.20).cg)
                let branch = CGMutablePath()
                branch.move(to: CGPoint(x: folderLeft - 10, y: 584))
                branch.addCurve(to: CGPoint(x: 584, y: 422), control1: CGPoint(x: 248, y: 572), control2: CGPoint(x: 416, y: 486))
                branch.addQuadCurve(to: CGPoint(x: 842, y: 312), control: CGPoint(x: 702, y: 382))
                ctx.addPath(branch)
                ctx.setStrokeColor(RGB(0x5E383C).cg)
                ctx.setLineWidth(16)
                ctx.setLineCap(.round)
                ctx.strokePath()

                // Secondary upper twig
                ctx.move(to: CGPoint(x: 356, y: 526))
                ctx.addQuadCurve(to: CGPoint(x: 462, y: 632), control: CGPoint(x: 396, y: 584))
                ctx.setLineWidth(8.5)
                ctx.strokePath()
                ctx.restoreGState()

                // Two unopened rose-pink blossom buds on upper twig
                let buds: [(CGFloat, CGFloat, CGFloat)] = [(446, 616, -0.5), (398, 586, 0.45)]
                for (bx, by, ba) in buds {
                    ctx.saveGState()
                    ctx.translateBy(x: bx, y: by)
                    ctx.rotate(by: ba)
                    drawGradientPetal(
                        ctx,
                        path: pointedPetalPath(length: 34, halfWidth: 13),
                        tipY: 34,
                        colors: [RGB(0xD95981), RGB(0xFFC2D4)],
                        shadowBlur: 5
                    )
                    ctx.restoreGState()
                }

                // Hero 5-petal sakura bloom centered at (512, 434)
                let center = CGPoint(x: 512, y: 434)
                let petal = notchedSakuraPetalPath(length: 178, halfWidth: 86)
                for i in 0..<5 {
                    let angle = CGFloat(i) * (2 * .pi / 5) + 0.14
                    ctx.saveGState()
                    ctx.translateBy(x: center.x, y: center.y)
                    ctx.rotate(by: angle)
                    drawGradientPetal(
                        ctx,
                        path: petal,
                        tipY: 178,
                        colors: [RGB(0xE86A92), RGB(0xFFBBD0), RGB(0xFFF6F9)],
                        locations: [0.0, 0.42, 1.0],
                        shadowColor: RGB(0x8C2A4B, alpha: 0.22),
                        shadowBlur: 12,
                        veinColor: RGB(0xD4527A, alpha: 0.30),
                        veinCount: 5,
                        rimColor: RGB(0xE09AB2, alpha: 0.35)
                    )
                    ctx.restoreGState()
                }

                // Deep magenta star core + radiating golden-tipped stamens
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xC93466, alpha: 0.72), RGB(0xE86A92, alpha: 0.0)],
                    center: center,
                    radius: 44
                )
                for i in 0..<18 {
                    let a = CGFloat(i) * (2 * .pi / 18)
                    let len: CGFloat = (i % 2 == 0) ? 58 : 44
                    let ex = center.x + cos(a) * len
                    let ey = center.y + sin(a) * len
                    ctx.saveGState()
                    ctx.move(to: center)
                    ctx.addLine(to: CGPoint(x: ex, y: ey))
                    ctx.setStrokeColor(RGB(0xD43F6E, alpha: 0.72).cg)
                    ctx.setLineWidth(2.2)
                    ctx.strokePath()
                    ctx.addEllipse(in: CGRect(x: ex - 4.8, y: ey - 4.8, width: 9.6, height: 9.6))
                    ctx.setFillColor(RGB(0xF5B942).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }
                ctx.addEllipse(in: CGRect(x: center.x - 10, y: center.y - 10, width: 20, height: 20))
                ctx.setFillColor(RGB(0xA62B52).cg)
                ctx.fillPath()

                // Three gentle drifting fallen sakura petals
                let drifting: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                    (224, 300, 0.85, 0.36),
                    (784, 578, -0.72, 0.32),
                    (742, 232, 1.35, 0.34),
                ]
                for d in drifting {
                    ctx.saveGState()
                    ctx.translateBy(x: d.0, y: d.1)
                    ctx.rotate(by: d.2)
                    ctx.scaleBy(x: d.3, y: d.3)
                    drawGradientPetal(
                        ctx,
                        path: petal,
                        tipY: 178,
                        colors: [RGB(0xF294B2), RGB(0xFFD9E6), RGB(0xFFFFFF)],
                        shadowColor: RGB(0x8C2A4B, alpha: 0.16),
                        shadowBlur: 10
                    )
                    ctx.restoreGState()
                }
            }
        )
    }

    // MARK: - 2. Lotus

    private static func renderLotus() -> CGImage {
        makeBlossomFolder(
            backColors: [RGB(0x2D7572), RGB(0x164447)],
            frontColors: [RGB(0x1C5B5C), RGB(0x0E353A)],
            sheetTint: RGB(0xEDF5F2),
            backRimAlpha: 0.28,
            frontHighlightAlpha: 0.34,
            frontBorderAlpha: 0.16,
            noiseOpacity: 0.032,
            noiseSeed: 1421,
            decorateFront: { ctx, _ in
                // Luminous serene water aura behind sacred lotus
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x52B6B0, alpha: 0.30), RGB(0x1C5B5C, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 460),
                    radius: 340
                )

                // Concentric tranquil pond ripple rings
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xA6E6E0, alpha: 0.16).cg)
                ctx.setLineWidth(3.0)
                let ripples: [(CGFloat, CGFloat)] = [(270, 48), (346, 68)]
                for (rx, ry) in ripples {
                    ctx.addEllipse(in: CGRect(x: 512 - rx, y: 266 - ry, width: rx * 2, height: ry * 2))
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Broad rounded lily pad resting beneath lotus
                let padCenter = CGPoint(x: 512, y: 278)
                let padPath = CGMutablePath()
                padPath.addEllipse(in: CGRect(x: padCenter.x - 246, y: padCenter.y - 62, width: 492, height: 124))
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x04191D, alpha: 0.45).cg)
                ctx.addPath(padPath)
                ctx.setFillColor(RGB(0x2F7E5F).cg)
                ctx.fillPath()
                ctx.restoreGState()
                ctx.saveGState()
                ctx.addPath(padPath)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x47A37A), RGB(0x23634B)],
                    start: CGPoint(x: padCenter.x, y: padCenter.y + 62),
                    end: CGPoint(x: padCenter.x, y: padCenter.y - 62)
                )
                ctx.setStrokeColor(RGB(0x9CE0BB, alpha: 0.28).cg)
                ctx.setLineWidth(2.2)
                for i in 0..<9 {
                    let a = CGFloat(i) * (.pi / 8) - .pi
                    ctx.move(to: padCenter)
                    ctx.addLine(to: CGPoint(x: padCenter.x + cos(a) * 230, y: padCenter.y + sin(a) * 58))
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Symmetrical layered lotus flower base point
                let base = CGPoint(x: 512, y: 288)
                let outerP = pointedPetalPath(length: 230, halfWidth: 74, fullness: 0.62)
                let midP = pointedPetalPath(length: 244, halfWidth: 78, fullness: 0.64)
                let innerP = pointedPetalPath(length: 222, halfWidth: 70, fullness: 0.66)

                // Back wide horizontal petals
                for deg: CGFloat in [-78, 78, -54, 54] {
                    ctx.saveGState()
                    ctx.translateBy(x: base.x, y: base.y)
                    ctx.rotate(by: deg * .pi / 180)
                    drawGradientPetal(
                        ctx,
                        path: outerP,
                        tipY: 230,
                        colors: [RGB(0xB83264), RGB(0xEE82A8), RGB(0xFFD6E4)],
                        locations: [0.0, 0.56, 1.0],
                        shadowColor: RGB(0x062024, alpha: 0.30),
                        shadowBlur: 14,
                        veinColor: RGB(0xA6295A, alpha: 0.24)
                    )
                    ctx.restoreGState()
                }

                // Glowing golden seed pod peeking inside crown
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFE478), RGB(0xF5B727), RGB(0xD48210, alpha: 0.0)],
                    center: CGPoint(x: base.x, y: base.y + 114),
                    radius: 80
                )

                // Mid cupped tier
                for deg: CGFloat in [-34, 34] {
                    ctx.saveGState()
                    ctx.translateBy(x: base.x, y: base.y)
                    ctx.rotate(by: deg * .pi / 180)
                    drawGradientPetal(
                        ctx,
                        path: midP,
                        tipY: 244,
                        colors: [RGB(0xD64078), RGB(0xFF9AC0), RGB(0xFFF0F5)],
                        locations: [0.0, 0.55, 1.0],
                        shadowColor: RGB(0x4A1028, alpha: 0.25),
                        shadowBlur: 12,
                        veinColor: RGB(0xC23269, alpha: 0.26)
                    )
                    ctx.restoreGState()
                }

                // Inner center upright lotus heart petal
                ctx.saveGState()
                ctx.translateBy(x: base.x, y: base.y)
                drawGradientPetal(
                    ctx,
                    path: innerP,
                    tipY: 222,
                    colors: [RGB(0xE84B84), RGB(0xFFB4D0), RGB(0xFFFFFF)],
                    locations: [0.0, 0.52, 1.0],
                    shadowColor: RGB(0x5A1632, alpha: 0.24),
                    shadowBlur: 12,
                    veinColor: RGB(0xD43F76, alpha: 0.22),
                    rimColor: RGB(0xFFFFFF, alpha: 0.45)
                )
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 3. Lavender

    private static func renderLavender() -> CGImage {
        makeBlossomFolder(
            backColors: [RGB(0x6E5AA3), RGB(0x503F7D)],
            frontColors: [RGB(0xF5F1FC), RGB(0xE0D7F2)],
            sheetTint: RGB(0xFCFBF8),
            isLight: true,
            backRimAlpha: 0.34,
            frontHighlightAlpha: 0.54,
            frontBorderAlpha: 0.24,
            noiseOpacity: 0.025,
            noiseSeed: 1431,
            decorateSheet: { ctx, r in
                ctx.setFillColor(RGB(0x8870C2, alpha: 0.32).cg)
                ctx.fill(CGRect(x: r.minX + 64, y: r.maxY - 22, width: 220, height: 5))
            },
            decorateFront: { ctx, _ in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.72), RGB(0xC2ADE8, alpha: 0.22), RGB(0xC2ADE8, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 452),
                    radius: 290
                )

                // Graceful fan of 3 arching stems
                let stems: [(endX: CGFloat, endY: CGFloat, ctrlX: CGFloat, ctrlY: CGFloat, floretCount: Int, tilt: CGFloat)] = [
                    (366, 616, 466, 434, 7, 0.36),
                    (654, 608, 558, 434, 7, -0.35),
                    (512, 650, 512, 430, 8, 0.0),
                ]
                let tiePt = CGPoint(x: 512, y: 274)

                // Narrow silvery-sage flanking leaves
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 506, y: 214), angle: 0.62, length: 168, halfWidth: 16, baseColor: RGB(0x52735E), tipColor: RGB(0x8AA890), veinColor: RGB(0xC7DEC8, alpha: 0.45), shadowAlpha: 0.14)
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 518, y: 214), angle: -0.62, length: 168, halfWidth: 16, baseColor: RGB(0x52735E), tipColor: RGB(0x8AA890), veinColor: RGB(0xC7DEC8, alpha: 0.45), shadowAlpha: 0.14)

                // Draw slender stalks
                for s in stems {
                    let sp = CGMutablePath()
                    sp.move(to: CGPoint(x: 512 + (s.endX - 512) * -0.14, y: 186))
                    sp.addQuadCurve(to: CGPoint(x: s.endX, y: s.endY), control: CGPoint(x: s.ctrlX, y: s.ctrlY))
                    ctx.saveGState()
                    ctx.addPath(sp)
                    ctx.setStrokeColor(RGB(0x587A60).cg)
                    ctx.setLineWidth(7.5)
                    ctx.setLineCap(.round)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Staggered velvety violet-lavender bud florets along each spike
                let floret = roundedPetalPath(length: 36, halfWidth: 15)
                for s in stems {
                    let startPt = CGPoint(x: 512 + (s.endX - 512) * -0.14, y: 186)
                    for i in 0..<s.floretCount {
                        let t = 0.44 + (CGFloat(i) / CGFloat(max(1, s.floretCount - 1))) * 0.56
                        let mt = 1 - t
                        let fx = mt * mt * startPt.x + 2 * mt * t * s.ctrlX + t * t * s.endX
                        let fy = mt * mt * startPt.y + 2 * mt * t * s.ctrlY + t * t * s.endY
                        let scale = 1.0 - (t - 0.44) * 0.62
                        // Pair of side buds
                        for side: CGFloat in [-1, 1] {
                            ctx.saveGState()
                            ctx.translateBy(x: fx + side * 6 * scale, y: fy)
                            ctx.rotate(by: s.tilt + side * 0.58)
                            ctx.scaleBy(x: scale, y: scale)
                            drawGradientPetal(
                                ctx,
                                path: floret,
                                tipY: 36,
                                colors: [RGB(0x583C9E), RGB(0x8C6FD4), RGB(0xCDB8F5)],
                                shadowColor: RGB(0x3B236E, alpha: 0.22),
                                shadowBlur: 6
                            )
                            ctx.restoreGState()
                        }
                        // Center bud facing up
                        ctx.saveGState()
                        ctx.translateBy(x: fx, y: fy + 4 * scale)
                        ctx.rotate(by: s.tilt)
                        ctx.scaleBy(x: scale * 0.96, y: scale * 1.05)
                        drawGradientPetal(
                            ctx,
                            path: floret,
                            tipY: 36,
                            colors: [RGB(0x6D4FBC), RGB(0xA48AE6), RGB(0xE8DDFB)],
                            shadowColor: RGB(0x3B236E, alpha: 0.18),
                            shadowBlur: 5
                        )
                        ctx.restoreGState()
                    }
                }

                // Warm linen twine bow cinching the bouquet
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: RGB(0x4A3A30, alpha: 0.22).cg)
                ctx.setStrokeColor(RGB(0xC2956A).cg)
                ctx.setLineWidth(11)
                ctx.setLineCap(.round)
                // Wrap band
                ctx.move(to: CGPoint(x: tiePt.x - 24, y: tiePt.y))
                ctx.addLine(to: CGPoint(x: tiePt.x + 24, y: tiePt.y))
                ctx.strokePath()
                // Delicate bow loops
                ctx.setLineWidth(7.5)
                ctx.move(to: tiePt)
                ctx.addCurve(to: tiePt, control1: CGPoint(x: tiePt.x - 52, y: tiePt.y + 34), control2: CGPoint(x: tiePt.x - 54, y: tiePt.y - 26))
                ctx.move(to: tiePt)
                ctx.addCurve(to: tiePt, control1: CGPoint(x: tiePt.x + 52, y: tiePt.y + 34), control2: CGPoint(x: tiePt.x + 54, y: tiePt.y - 26))
                ctx.strokePath()
                // Hanging twine tails
                ctx.setLineWidth(6.5)
                ctx.move(to: tiePt)
                ctx.addQuadCurve(to: CGPoint(x: tiePt.x - 32, y: tiePt.y - 54), control: CGPoint(x: tiePt.x - 16, y: tiePt.y - 26))
                ctx.move(to: tiePt)
                ctx.addQuadCurve(to: CGPoint(x: tiePt.x + 30, y: tiePt.y - 58), control: CGPoint(x: tiePt.x + 14, y: tiePt.y - 28))
                ctx.strokePath()
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 4. Sunflower

    private static func renderSunflower() -> CGImage {
        makeBlossomFolder(
            backColors: [RGB(0x3B7FA1), RGB(0x235570)],
            frontColors: [RGB(0x2B6380), RGB(0x193D52)],
            sheetTint: RGB(0xFBF4E0),
            backRimAlpha: 0.30,
            frontHighlightAlpha: 0.36,
            frontBorderAlpha: 0.16,
            noiseOpacity: 0.032,
            noiseSeed: 1441,
            decorateFront: { ctx, _ in
                let center = CGPoint(x: 512, y: 432)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFE169, alpha: 0.24), RGB(0x2B6380, alpha: 0.0)],
                    center: center,
                    radius: 300
                )

                // Lush dark emerald leaves peeking behind the lower flanks
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 416, y: 312), angle: 2.38, length: 168, halfWidth: 58, baseColor: RGB(0x265934), tipColor: RGB(0x529950), veinColor: RGB(0x9CE08D, alpha: 0.38))
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 608, y: 312), angle: -2.38, length: 168, halfWidth: 58, baseColor: RGB(0x265934), tipColor: RGB(0x529950), veinColor: RGB(0x9CE08D, alpha: 0.38))

                // Outer golden-amber petal ring (16 petals)
                let backPetal = pointedPetalPath(length: 226, halfWidth: 36, fullness: 0.56)
                for i in 0..<16 {
                    let a = CGFloat(i) * (2 * .pi / 16) + (CGFloat.pi / 16)
                    ctx.saveGState()
                    ctx.translateBy(x: center.x, y: center.y)
                    ctx.rotate(by: a)
                    drawGradientPetal(
                        ctx,
                        path: backPetal,
                        tipY: 226,
                        colors: [RGB(0xC96C08), RGB(0xEE9B12), RGB(0xFFD23F)],
                        shadowColor: RGB(0x0E2330, alpha: 0.32),
                        shadowBlur: 8
                    )
                    ctx.restoreGState()
                }

                // Front luminous lemon-gold petal ring (16 offset petals)
                let frontPetal = pointedPetalPath(length: 214, halfWidth: 34, fullness: 0.54)
                for i in 0..<16 {
                    let a = CGFloat(i) * (2 * .pi / 16)
                    ctx.saveGState()
                    ctx.translateBy(x: center.x, y: center.y)
                    ctx.rotate(by: a)
                    drawGradientPetal(
                        ctx,
                        path: frontPetal,
                        tipY: 214,
                        colors: [RGB(0xDF860C), RGB(0xFFC119), RGB(0xFFF078)],
                        shadowColor: RGB(0x7A4206, alpha: 0.28),
                        shadowBlur: 7,
                        veinColor: RGB(0xC96C08, alpha: 0.24),
                        veinCount: 1
                    )
                    ctx.restoreGState()
                }

                // Deep roasted-espresso center disc
                let discR: CGFloat = 94
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 16, color: RGB(0x3D1C08, alpha: 0.48).cg)
                ctx.addEllipse(in: CGRect(x: center.x - discR, y: center.y - discR, width: discR * 2, height: discR * 2))
                ctx.setFillColor(RGB(0x472814).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: center.x - discR, y: center.y - discR, width: discR * 2, height: discR * 2))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x7D4A1F), RGB(0x472814), RGB(0x211108)],
                    center: CGPoint(x: center.x - 16, y: center.y + 20),
                    radius: discR * 1.4
                )

                // Authentic Fibonacci phyllotaxis golden-angle seed spiral
                let goldenAngle: CGFloat = 2.3999632
                let count = 130
                for n in 1...count {
                    let frac = CGFloat(n) / CGFloat(count)
                    let r = sqrt(frac) * (discR - 7)
                    let theta = CGFloat(n) * goldenAngle
                    let sx = center.x + cos(theta) * r
                    let sy = center.y + sin(theta) * r
                    let dotR: CGFloat = 3.2 + frac * 2.2
                    let tint = frac > 0.72 ? RGB(0xF5B238, alpha: 0.78) : RGB(0xA66E32, alpha: 0.62)
                    ctx.addEllipse(in: CGRect(x: sx - dotR, y: sy - dotR, width: dotR * 2, height: dotR * 2))
                    ctx.setFillColor(tint.cg)
                    ctx.fillPath()
                }
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 5. Velvet Rose

    private static func renderVelvetRose() -> CGImage {
        makeBlossomFolder(
            backColors: [RGB(0x521F30), RGB(0x2A0C16)],
            frontColors: [RGB(0x3D1524), RGB(0x1E0810)],
            sheetTint: RGB(0xF8ECE4),
            backRimAlpha: 0.24,
            frontHighlightAlpha: 0.30,
            frontBorderAlpha: 0.14,
            noiseOpacity: 0.036,
            noiseSeed: 1451,
            decorateFront: { ctx, _ in
                let center = CGPoint(x: 512, y: 440)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xD92B50, alpha: 0.26), RGB(0x3D1524, alpha: 0.0)],
                    center: center,
                    radius: 280
                )

                // Dark velvet rose foliage peeking beneath bloom
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 422, y: 318), angle: 2.34, length: 162, halfWidth: 56, baseColor: RGB(0x194732), tipColor: RGB(0x367B53), veinColor: RGB(0x88C49E, alpha: 0.36), shadowAlpha: 0.35)
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 602, y: 318), angle: -2.34, length: 162, halfWidth: 56, baseColor: RGB(0x194732), tipColor: RGB(0x367B53), veinColor: RGB(0x88C49E, alpha: 0.36), shadowAlpha: 0.35)
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 512, y: 274), angle: .pi, length: 108, halfWidth: 40, baseColor: RGB(0x163D2B), tipColor: RGB(0x2E6A48), veinColor: RGB(0x7CB890, alpha: 0.30), shadowAlpha: 0.30)

                // 4 concentric sculpted spiral rose petal tiers (outer to inner)
                func drawCuppedRosePetal(dist: CGFloat, angle: CGFloat, rx: CGFloat, ry: CGFloat, baseCol: RGB, tipCol: RGB, rimAlpha: CGFloat) {
                    ctx.saveGState()
                    ctx.translateBy(x: center.x, y: center.y)
                    ctx.rotate(by: angle)
                    let rect = CGRect(x: -rx, y: dist - ry * 0.42, width: rx * 2, height: ry * 1.4)
                    let path = CGPath(ellipseIn: rect, transform: nil)
                    drawGradientPetal(
                        ctx,
                        path: path,
                        baseY: rect.minY,
                        tipY: rect.maxY,
                        colors: [baseCol, tipCol],
                        shadowColor: RGB(0x1A0208, alpha: 0.42),
                        shadowBlur: 12,
                        shadowOffset: CGSize(width: 0, height: -5),
                        rimColor: RGB(0xFFAEC0, alpha: rimAlpha)
                    )
                    ctx.restoreGState()
                }

                // Tier 1: Outer broad velvet petals
                for i in 0..<5 {
                    let a = CGFloat(i) * (2 * .pi / 5) + 0.18
                    drawCuppedRosePetal(dist: 76, angle: a, rx: 106, ry: 88, baseCol: RGB(0x6E0B24), tipCol: RGB(0xBA1E42), rimAlpha: 0.24)
                }
                // Tier 2: Mid overlapping crimson-ruby petals
                for i in 0..<5 {
                    let a = CGFloat(i) * (2 * .pi / 5) + 0.80
                    drawCuppedRosePetal(dist: 52, angle: a, rx: 86, ry: 72, baseCol: RGB(0x8A1230), tipCol: RGB(0xDE3356), rimAlpha: 0.34)
                }
                // Tier 3: Inner curled silk petals
                for i in 0..<4 {
                    let a = CGFloat(i) * (2 * .pi / 4) + 0.45
                    drawCuppedRosePetal(dist: 30, angle: a, rx: 64, ry: 54, baseCol: RGB(0xAB193C), tipCol: RGB(0xF0627F), rimAlpha: 0.44)
                }
                // Tier 4: Deep velvet rose heart spiral
                for i in 0..<3 {
                    let a = CGFloat(i) * (2 * .pi / 3) + 0.90
                    drawCuppedRosePetal(dist: 12, angle: a, rx: 40, ry: 36, baseCol: RGB(0x800D2B), tipCol: RGB(0xFF99AE), rimAlpha: 0.50)
                }
                // Tight luminous spiral core
                let coreR: CGFloat = 24
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x5A061A), RGB(0xB81E42), RGB(0xFF8AA2)],
                    center: CGPoint(x: center.x + 4, y: center.y - 4),
                    radius: coreR * 1.4
                )
                ctx.restoreGState()
                ctx.saveGState()
                ctx.addArc(center: center, radius: 13, startAngle: 0.3, endAngle: 4.9, clockwise: false)
                ctx.setStrokeColor(RGB(0xFFC2CF, alpha: 0.65).cg)
                ctx.setLineWidth(3.0)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 6. Daisy

    private static func renderDaisy() -> CGImage {
        makeBlossomFolder(
            backColors: [RGB(0x537C5C), RGB(0x385940)],
            frontColors: [RGB(0xC9E0C6), RGB(0x9BC198)],
            sheetTint: RGB(0xFDF8E6),
            isLight: true,
            backRimAlpha: 0.32,
            frontHighlightAlpha: 0.52,
            frontBorderAlpha: 0.22,
            noiseOpacity: 0.025,
            noiseSeed: 1461,
            decorateFront: { ctx, _ in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.38), RGB(0xC9E0C6, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 462),
                    radius: 300
                )

                // Graceful curved meadow stem
                ctx.saveGState()
                ctx.move(to: CGPoint(x: 512, y: 446))
                ctx.addQuadCurve(to: CGPoint(x: 470, y: folderBottom), control: CGPoint(x: 526, y: 268))
                ctx.setStrokeColor(RGB(0x417247).cg)
                ctx.setLineWidth(16)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                drawBotanicalLeaf(ctx, origin: CGPoint(x: 500, y: 244), angle: 0.92, length: 130, halfWidth: 38, baseColor: RGB(0x3B6E43), tipColor: RGB(0x6CA36D), veinColor: RGB(0xCBE6C8, alpha: 0.45), shadowAlpha: 0.16)
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 508, y: 230), angle: -0.88, length: 120, halfWidth: 34, baseColor: RGB(0x3B6E43), tipColor: RGB(0x6CA36D), veinColor: RGB(0xCBE6C8, alpha: 0.45), shadowAlpha: 0.16)

                // Classic 14 crisp white daisy petals (back + front layer)
                let center = CGPoint(x: 512, y: 464)
                let backPetal = roundedPetalPath(length: 196, halfWidth: 30)
                let frontPetal = roundedPetalPath(length: 186, halfWidth: 28)

                for i in 0..<7 {
                    let a = CGFloat(i) * (2 * .pi / 7) + 0.22
                    ctx.saveGState()
                    ctx.translateBy(x: center.x, y: center.y)
                    ctx.rotate(by: a)
                    drawGradientPetal(
                        ctx,
                        path: backPetal,
                        tipY: 196,
                        colors: [RGB(0xCFD6DC), RGB(0xF5F8FA), RGB(0xFFFFFF)],
                        shadowColor: RGB(0x2D4D34, alpha: 0.20),
                        shadowBlur: 9,
                        rimColor: RGB(0xB8C7B6, alpha: 0.28)
                    )
                    ctx.restoreGState()
                }
                for i in 0..<7 {
                    let a = CGFloat(i) * (2 * .pi / 7) + 0.67
                    ctx.saveGState()
                    ctx.translateBy(x: center.x, y: center.y)
                    ctx.rotate(by: a)
                    drawGradientPetal(
                        ctx,
                        path: frontPetal,
                        tipY: 186,
                        colors: [RGB(0xDDE4EA), RGB(0xFFFFFF), RGB(0xFFFFFF)],
                        shadowColor: RGB(0x2D4D34, alpha: 0.16),
                        shadowBlur: 8,
                        veinColor: RGB(0xC5CFD8, alpha: 0.35),
                        veinCount: 1
                    )
                    ctx.restoreGState()
                }

                // Plump golden-amber quilted pollen center
                let discR: CGFloat = 68
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 12, color: RGB(0x8C5D0C, alpha: 0.36).cg)
                ctx.addEllipse(in: CGRect(x: center.x - discR, y: center.y - discR, width: discR * 2, height: discR * 2))
                ctx.setFillColor(RGB(0xF5B727).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: center.x - discR, y: center.y - discR, width: discR * 2, height: discR * 2))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFE46E), RGB(0xF5B01B), RGB(0xC7780C)],
                    center: CGPoint(x: center.x - 14, y: center.y + 18),
                    radius: discR * 1.45
                )
                // Tactile pollen stippling
                let goldenAngle: CGFloat = 2.3999632
                for n in 1...48 {
                    let frac = CGFloat(n) / 48.0
                    let r = sqrt(frac) * (discR - 9)
                    let theta = CGFloat(n) * goldenAngle
                    let sx = center.x + cos(theta) * r
                    let sy = center.y + sin(theta) * r
                    ctx.addEllipse(in: CGRect(x: sx - 3.6, y: sy - 3.6, width: 7.2, height: 7.2))
                    ctx.setFillColor(RGB(0xB86A08, alpha: 0.36).cg)
                    ctx.fillPath()
                }
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 7. Hibiscus

    private static func renderHibiscus() -> CGImage {
        makeBlossomFolder(
            backColors: [RGB(0x28696B), RGB(0x133B3F)],
            frontColors: [RGB(0x194D50), RGB(0x0D2C31)],
            sheetTint: RGB(0xFBF1E6),
            backRimAlpha: 0.28,
            frontHighlightAlpha: 0.34,
            frontBorderAlpha: 0.16,
            noiseOpacity: 0.032,
            noiseSeed: 1471,
            decorateFront: { ctx, _ in
                let center = CGPoint(x: 512, y: 428)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF5D7A, alpha: 0.26), RGB(0x194D50, alpha: 0.0)],
                    center: center,
                    radius: 300
                )

                // Glossy tropical emerald leaves peeking out behind petals
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 500, y: 410), angle: 2.02, length: 248, halfWidth: 74, baseColor: RGB(0x1B5E3F), tipColor: RGB(0x3DA667), veinColor: RGB(0xA4E6BA, alpha: 0.38), shadowAlpha: 0.32)
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 524, y: 410), angle: -1.86, length: 240, halfWidth: 70, baseColor: RGB(0x195439), tipColor: RGB(0x34965B), veinColor: RGB(0x9AE0B0, alpha: 0.35), shadowAlpha: 0.32)
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 508, y: 448), angle: 0.72, length: 218, halfWidth: 62, baseColor: RGB(0x1F6B48), tipColor: RGB(0x46BA73), veinColor: RGB(0xAEEDBE, alpha: 0.36), shadowAlpha: 0.28)

                // Broad gently ruffled overlapping hibiscus petal path
                let petal = CGMutablePath()
                petal.move(to: .zero)
                petal.addCurve(to: CGPoint(x: -88, y: 174), control1: CGPoint(x: -74, y: 36), control2: CGPoint(x: -116, y: 120))
                petal.addCurve(to: CGPoint(x: 0, y: 196), control1: CGPoint(x: -58, y: 212), control2: CGPoint(x: -24, y: 186))
                petal.addCurve(to: CGPoint(x: 88, y: 174), control1: CGPoint(x: 24, y: 186), control2: CGPoint(x: 58, y: 212))
                petal.addCurve(to: .zero, control1: CGPoint(x: 116, y: 120), control2: CGPoint(x: 74, y: 36))
                petal.closeSubpath()

                for i in 0..<5 {
                    let a = CGFloat(i) * (2 * .pi / 5) + 0.16
                    ctx.saveGState()
                    ctx.translateBy(x: center.x, y: center.y)
                    ctx.rotate(by: a)
                    drawGradientPetal(
                        ctx,
                        path: petal,
                        tipY: 196,
                        colors: [RGB(0x7D0D2A), RGB(0xE83A5E), RGB(0xFF9EB0)],
                        locations: [0.0, 0.44, 1.0],
                        shadowColor: RGB(0x0B2428, alpha: 0.34),
                        shadowBlur: 12,
                        veinColor: RGB(0x8C1030, alpha: 0.32),
                        veinCount: 5
                    )
                    ctx.restoreGState()
                }

                // Deep crimson velvet throat glow
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x5A061C), RGB(0x9E1438, alpha: 0.85), RGB(0xE83A5E, alpha: 0.0)],
                    center: center,
                    radius: 66
                )

                // Iconic long arching hibiscus stamen column with golden pollen anthers
                ctx.saveGState()
                let tip = CGPoint(x: center.x + 114, y: center.y + 118)
                ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: RGB(0x4A081A, alpha: 0.35).cg)
                ctx.move(to: center)
                ctx.addQuadCurve(to: tip, control: CGPoint(x: center.x + 42, y: center.y + 72))
                ctx.setStrokeColor(RGB(0xFF8AA0).cg)
                ctx.setLineWidth(12)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.move(to: center)
                ctx.addQuadCurve(to: tip, control: CGPoint(x: center.x + 42, y: center.y + 72))
                ctx.setStrokeColor(RGB(0xFFF0D4, alpha: 0.80).cg)
                ctx.setLineWidth(4.5)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                // Golden pollen anthers clustered near upper half of column
                let anthers: [(CGFloat, CGFloat)] = [
                    (58, 72), (78, 70), (68, 92), (92, 86), (82, 108), (104, 102), (94, 122),
                ]
                for an in anthers {
                    let ax = center.x + an.0
                    let ay = center.y + an.1
                    ctx.addEllipse(in: CGRect(x: ax - 7.5, y: ay - 7.5, width: 15, height: 15))
                    ctx.setFillColor(RGB(0xFFD23F).cg)
                    ctx.fillPath()
                }
                // 5 crimson velvet stigma pads crowning the tip
                for i in 0..<5 {
                    let a = CGFloat(i) * (2 * .pi / 5) - 0.3
                    let px = tip.x + cos(a) * 14
                    let py = tip.y + sin(a) * 14
                    ctx.addEllipse(in: CGRect(x: px - 7.5, y: py - 7.5, width: 15, height: 15))
                    ctx.setFillColor(RGB(0xA61235).cg)
                    ctx.fillPath()
                }
            }
        )
    }

    // MARK: - 8. Tulip

    private static func renderTulip() -> CGImage {
        makeBlossomFolder(
            backColors: [RGB(0x5B7B67), RGB(0x3F5A4A)],
            frontColors: [RGB(0xFCF3EB), RGB(0xEFE0D2)],
            sheetTint: RGB(0xFFFDF9),
            isLight: true,
            backRimAlpha: 0.34,
            frontHighlightAlpha: 0.56,
            frontBorderAlpha: 0.24,
            noiseOpacity: 0.025,
            noiseSeed: 1481,
            decorateSheet: { ctx, r in
                ctx.setFillColor(RGB(0xE0746E, alpha: 0.32).cg)
                ctx.fill(CGRect(x: r.minX + 64, y: r.maxY - 22, width: 196, height: 5))
            },
            decorateFront: { ctx, _ in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.65), RGB(0xF5D4C8, alpha: 0.16), RGB(0xF5D4C8, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 468),
                    radius: 290
                )

                // Slender sage stem
                ctx.saveGState()
                ctx.move(to: CGPoint(x: 512, y: 382))
                ctx.addQuadCurve(to: CGPoint(x: 500, y: folderBottom), control: CGPoint(x: 526, y: 268))
                ctx.setStrokeColor(RGB(0x4D7A5E).cg)
                ctx.setLineWidth(18)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                // Tall graceful sweeping tulip leaves clasping the base
                let leftLeaf = CGMutablePath()
                leftLeaf.move(to: CGPoint(x: 498, y: 174))
                leftLeaf.addCurve(to: CGPoint(x: 318, y: 462), control1: CGPoint(x: 356, y: 228), control2: CGPoint(x: 298, y: 368))
                leftLeaf.addCurve(to: CGPoint(x: 502, y: 198), control1: CGPoint(x: 384, y: 404), control2: CGPoint(x: 446, y: 292))
                leftLeaf.closeSubpath()
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 12, color: RGB(0x2F4738, alpha: 0.18).cg)
                ctx.addPath(leftLeaf)
                ctx.setFillColor(RGB(0x4D7D5F).cg)
                ctx.fillPath()
                ctx.restoreGState()
                ctx.saveGState()
                ctx.addPath(leftLeaf)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0x3D6A4E), RGB(0x78A985)], start: CGPoint(x: 498, y: 174), end: CGPoint(x: 318, y: 462))
                ctx.restoreGState()

                let rightLeaf = CGMutablePath()
                rightLeaf.move(to: CGPoint(x: 516, y: 178))
                rightLeaf.addCurve(to: CGPoint(x: 706, y: 444), control1: CGPoint(x: 656, y: 226), control2: CGPoint(x: 724, y: 352))
                rightLeaf.addCurve(to: CGPoint(x: 512, y: 202), control1: CGPoint(x: 636, y: 388), control2: CGPoint(x: 572, y: 288))
                rightLeaf.closeSubpath()
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 12, color: RGB(0x2F4738, alpha: 0.18).cg)
                ctx.addPath(rightLeaf)
                ctx.setFillColor(RGB(0x477358).cg)
                ctx.fillPath()
                ctx.restoreGState()
                ctx.saveGState()
                ctx.addPath(rightLeaf)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0x386147), RGB(0x6FA17C)], start: CGPoint(x: 516, y: 178), end: CGPoint(x: 706, y: 444))
                ctx.restoreGState()

                // Sculpted 3-layered cupped tulip chalice
                let chaliceBase = CGPoint(x: 512, y: 374)

                // Back center tulip petal
                let backPetal = pointedPetalPath(length: 256, halfWidth: 96, fullness: 0.72)
                ctx.saveGState()
                ctx.translateBy(x: chaliceBase.x, y: chaliceBase.y + 8)
                drawGradientPetal(
                    ctx,
                    path: backPetal,
                    tipY: 256,
                    colors: [RGB(0xA6293F), RGB(0xE04E62), RGB(0xFF9E94)],
                    locations: [0.0, 0.56, 1.0],
                    shadowColor: RGB(0x6B232B, alpha: 0.24),
                    shadowBlur: 12
                )
                ctx.restoreGState()

                // Left overlapping cup petal
                let leftPetal = CGMutablePath()
                leftPetal.move(to: CGPoint(x: 512, y: 370))
                leftPetal.addCurve(to: CGPoint(x: 416, y: 618), control1: CGPoint(x: 370, y: 392), control2: CGPoint(x: 356, y: 540))
                leftPetal.addCurve(to: CGPoint(x: 536, y: 500), control1: CGPoint(x: 472, y: 626), control2: CGPoint(x: 516, y: 572))
                leftPetal.addCurve(to: CGPoint(x: 512, y: 370), control1: CGPoint(x: 546, y: 448), control2: CGPoint(x: 538, y: 386))
                leftPetal.closeSubpath()
                drawGradientPetal(
                    ctx,
                    path: leftPetal,
                    baseY: 370,
                    tipY: 626,
                    colors: [RGB(0xC9364C), RGB(0xF56E6C), RGB(0xFFC2B2)],
                    locations: [0.0, 0.55, 1.0],
                    shadowColor: RGB(0x6E1B28, alpha: 0.24),
                    shadowBlur: 12,
                    rimColor: RGB(0xFFFFFF, alpha: 0.36)
                )

                // Right overlapping cup petal
                let rightPetal = CGMutablePath()
                rightPetal.move(to: CGPoint(x: 512, y: 370))
                rightPetal.addCurve(to: CGPoint(x: 608, y: 618), control1: CGPoint(x: 654, y: 392), control2: CGPoint(x: 668, y: 540))
                rightPetal.addCurve(to: CGPoint(x: 488, y: 500), control1: CGPoint(x: 552, y: 626), control2: CGPoint(x: 508, y: 572))
                rightPetal.addCurve(to: CGPoint(x: 512, y: 370), control1: CGPoint(x: 478, y: 448), control2: CGPoint(x: 486, y: 386))
                rightPetal.closeSubpath()
                drawGradientPetal(
                    ctx,
                    path: rightPetal,
                    baseY: 370,
                    tipY: 626,
                    colors: [RGB(0xB82D44), RGB(0xEC5E62), RGB(0xFFB5A4)],
                    locations: [0.0, 0.55, 1.0],
                    shadowColor: RGB(0x6E1B28, alpha: 0.26),
                    shadowBlur: 12,
                    rimColor: RGB(0xFFFFFF, alpha: 0.30)
                )
            }
        )
    }

    // MARK: - 9. Marigold

    private static func renderMarigold() -> CGImage {
        makeBlossomFolder(
            backColors: [RGB(0x5E2D45), RGB(0x361627)],
            frontColors: [RGB(0x471F34), RGB(0x260F1C)],
            sheetTint: RGB(0xFCF3DF),
            backRimAlpha: 0.26,
            frontHighlightAlpha: 0.32,
            frontBorderAlpha: 0.14,
            noiseOpacity: 0.035,
            noiseSeed: 1491,
            decorateFront: { ctx, _ in
                let center = CGPoint(x: 512, y: 432)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF9F1C, alpha: 0.30), RGB(0x471F34, alpha: 0.0)],
                    center: center,
                    radius: 300
                )

                // Feathered marigold leaves flanking lower edges
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 382, y: 320), angle: 2.22, length: 132, halfWidth: 34, baseColor: RGB(0x245433), tipColor: RGB(0x4D8F52), veinColor: RGB(0xA4D69C, alpha: 0.38), shadowAlpha: 0.32)
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 642, y: 320), angle: -2.22, length: 132, halfWidth: 34, baseColor: RGB(0x245433), tipColor: RGB(0x4D8F52), veinColor: RGB(0xA4D69C, alpha: 0.38), shadowAlpha: 0.32)
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 422, y: 274), angle: 2.66, length: 112, halfWidth: 28, baseColor: RGB(0x1E462A), tipColor: RGB(0x407A46), veinColor: RGB(0x90C98A, alpha: 0.30), shadowAlpha: 0.30)
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 602, y: 274), angle: -2.66, length: 112, halfWidth: 28, baseColor: RGB(0x1E462A), tipColor: RGB(0x407A46), veinColor: RGB(0x90C98A, alpha: 0.30), shadowAlpha: 0.30)

                // Scalloped ruffled marigold petal path
                func ruffledPetal(length: CGFloat, halfW: CGFloat) -> CGPath {
                    let p = CGMutablePath()
                    p.move(to: .zero)
                    p.addCurve(to: CGPoint(x: -halfW * 0.56, y: length * 0.90), control1: CGPoint(x: -halfW * 0.9, y: length * 0.35), control2: CGPoint(x: -halfW * 1.15, y: length * 0.72))
                    p.addQuadCurve(to: CGPoint(x: 0, y: length), control: CGPoint(x: -halfW * 0.28, y: length * 1.06))
                    p.addQuadCurve(to: CGPoint(x: halfW * 0.56, y: length * 0.90), control: CGPoint(x: halfW * 0.28, y: length * 1.06))
                    p.addCurve(to: .zero, control1: CGPoint(x: halfW * 1.15, y: length * 0.72), control2: CGPoint(x: halfW * 0.9, y: length * 0.35))
                    p.closeSubpath()
                    return p
                }

                // 4 lush concentric rings building iconic fluffy pom-pom depth
                let tiers: [(count: Int, len: CGFloat, halfW: CGFloat, offset: CGFloat, c1: RGB, c2: RGB)] = [
                    (14, 212, 46, 0.00, RGB(0xA62D07), RGB(0xE85C12)),
                    (12, 174, 42, 0.26, RGB(0xC9450C), RGB(0xFA8716)),
                    (10, 134, 36, 0.14, RGB(0xE66A12), RGB(0xFFB526)),
                    (8,  92,  29, 0.38, RGB(0xF58F18), RGB(0xFFDC52)),
                ]
                for tier in tiers {
                    let p = ruffledPetal(length: tier.len, halfW: tier.halfW)
                    for i in 0..<tier.count {
                        let a = CGFloat(i) * (2 * .pi / CGFloat(tier.count)) + tier.offset
                        ctx.saveGState()
                        ctx.translateBy(x: center.x, y: center.y)
                        ctx.rotate(by: a)
                        drawGradientPetal(
                            ctx,
                            path: p,
                            tipY: tier.len,
                            colors: [tier.c1, tier.c2],
                            shadowColor: RGB(0x2E0A04, alpha: 0.36),
                            shadowBlur: 9,
                            shadowOffset: CGSize(width: 0, height: -3),
                            rimColor: RGB(0xFFE699, alpha: 0.22)
                        )
                        ctx.restoreGState()
                    }
                }

                // Tight warm amber center rosette
                let coreR: CGFloat = 34
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFF099), RGB(0xFFA61C), RGB(0xC9480A)],
                    center: CGPoint(x: center.x, y: center.y + 6),
                    radius: coreR * 1.4
                )
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 10. Wisteria

    private static func renderWisteria() -> CGImage {
        makeBlossomFolder(
            backColors: [RGB(0x5B4F88), RGB(0x3B3261)],
            frontColors: [RGB(0x473D70), RGB(0x282245)],
            sheetTint: RGB(0xF5F2FC),
            backRimAlpha: 0.30,
            frontHighlightAlpha: 0.36,
            frontBorderAlpha: 0.16,
            noiseOpacity: 0.030,
            noiseSeed: 1501,
            decorateFront: { ctx, _ in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xB89CF5, alpha: 0.30), RGB(0x473D70, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 468),
                    radius: 310
                )

                // Graceful woody wisteria branch arching across upper edge
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 10, color: RGB(0x16112B, alpha: 0.45).cg)
                ctx.move(to: CGPoint(x: folderLeft - 10, y: 634))
                ctx.addCurve(to: CGPoint(x: folderRight + 10, y: 642), control1: CGPoint(x: 360, y: 584), control2: CGPoint(x: 688, y: 680))
                ctx.setStrokeColor(RGB(0x4A3A3A).cg)
                ctx.setLineWidth(18)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                // Delicate sage leaf sprigs framing upper corners of the cascade
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 244, y: 616), angle: 2.32, length: 92, halfWidth: 26, baseColor: RGB(0x2E5C48), tipColor: RGB(0x5E9677), veinColor: RGB(0xB8E0C8, alpha: 0.35), shadowAlpha: 0.25)
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 756, y: 640), angle: -2.28, length: 96, halfWidth: 28, baseColor: RGB(0x2E5C48), tipColor: RGB(0x5E9677), veinColor: RGB(0xB8E0C8, alpha: 0.35), shadowAlpha: 0.25)
                drawBotanicalLeaf(ctx, origin: CGPoint(x: 422, y: 618), angle: 2.75, length: 78, halfWidth: 22, baseColor: RGB(0x2A5442), tipColor: RGB(0x558B6E), veinColor: RGB(0xB0D8C0, alpha: 0.32), shadowAlpha: 0.22)

                // Cascading tapering racemes of luminous lilac-white wisteria blossoms
                let cascades: [(x: CGFloat, topY: CGFloat, rows: Int, maxSpread: CGFloat)] = [
                    (312, 608, 7, 44),
                    (704, 622, 7, 44),
                    (512, 626, 10, 62),
                ]
                let bell = roundedPetalPath(length: 42, halfWidth: 24)
                for c in cascades {
                    // Thin trailing stem behind blossoms
                    ctx.saveGState()
                    ctx.move(to: CGPoint(x: c.x, y: c.topY + 14))
                    ctx.addLine(to: CGPoint(x: c.x, y: c.topY - CGFloat(c.rows) * 36))
                    ctx.setStrokeColor(RGB(0x5A7E66, alpha: 0.85).cg)
                    ctx.setLineWidth(4.5)
                    ctx.strokePath()
                    ctx.restoreGState()

                    for row in 0..<c.rows {
                        let frac = CGFloat(row) / CGFloat(max(1, c.rows - 1))
                        let y = c.topY - CGFloat(row) * 36
                        let taper = 1.0 - frac * 0.72
                        let spread = c.maxSpread * taper
                        let baseCol = RGB(0x6E48B3).blended(with: RGB(0xC6B2F2), amount: frac)
                        let tipCol = RGB(0xB496EA).blended(with: RGB(0xFFFFFF), amount: min(1, frac * 0.92 + 0.12))
                        let countInRow = row == c.rows - 1 ? 1 : (row >= c.rows - 3 ? 2 : 3)

                        for j in 0..<countInRow {
                            let offsetFrac: CGFloat = countInRow == 1 ? 0 : (CGFloat(j) / CGFloat(countInRow - 1) - 0.5) * 2.0
                            let bx = c.x + offsetFrac * spread
                            let by = y + (j % 2 == 0 ? 0 : -6)
                            let scale = 0.68 + taper * 0.42
                            ctx.saveGState()
                            ctx.translateBy(x: bx, y: by)
                            ctx.rotate(by: .pi - offsetFrac * 0.34)
                            ctx.scaleBy(x: scale, y: scale)
                            drawGradientPetal(
                                ctx,
                                path: bell,
                                tipY: 42,
                                colors: [baseCol, tipCol],
                                shadowColor: RGB(0x160E2B, alpha: 0.28),
                                shadowBlur: 8,
                                shadowOffset: CGSize(width: 0, height: -4),
                                rimColor: RGB(0xFFFFFF, alpha: 0.26)
                            )
                            ctx.restoreGState()
                        }
                    }
                }
            }
        )
    }
}
