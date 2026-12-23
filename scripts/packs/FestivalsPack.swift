import AppKit
import CoreGraphics
import Foundation

enum FestivalsPack {
    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let specs: [(id: String, name: String, draw: () -> CGImage)] = [
            ("fest-christmas", "Christmas", renderChristmas),
            ("fest-diwali", "Diwali", renderDiwali),
            ("fest-holi", "Holi", renderHoli),
            ("fest-eid", "Eid", renderEid),
            ("fest-lunar", "Lunar New Year", renderLunarNewYear),
            ("fest-halloween", "Halloween", renderHalloween),
            ("fest-harvest", "Harvest", renderHarvest),
            ("fest-hanami", "Sakura", renderHanami),
            ("fest-newyear", "New Year", renderNewYear),
            ("fest-celebrate", "Celebration", renderCelebration),
        ]

        let packDir = resourcesDir.appendingPathComponent("IconPacks/Festivals")
        try ensureDir(packDir)
        try ensureDir(coversDir)

        var icons: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for spec in specs {
            let img = spec.draw()
            try savePNG(img, to: packDir.appendingPathComponent("\(spec.id).png"))
            icons.append(
                IconSpec(
                    id: spec.id,
                    name: spec.name,
                    category: "Festivals",
                    packID: "pack-festivals",
                    imagePath: "IconPacks/Festivals/\(spec.id).png",
                    isPaid: true
                )
            )
            rendered.append((spec.id, img))
            byID[spec.id] = img
        }

        let coverImages = [
            byID["fest-christmas"]!,
            byID["fest-holi"]!,
            byID["fest-diwali"]!,
        ]
        let cover = renderCover(
            bgTop: 0x45183D,
            bgBottom: 0x1E081D,
            accentGlow: 0xF5A838,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("festivals-cover.png"))

        let pack = PackSpec(
            id: "pack-festivals",
            name: "Festivals",
            description: "Ten joyful celebration folders spanning Christmas, Diwali, Holi, Eid, Lunar New Year, and seasonal moments.",
            coverImagePath: "IconPacks/Covers/festivals-cover.png",
            isPaid: true,
            sortOrder: 8
        )
        return PackOutput(pack: pack, icons: icons, rendered: rendered)
    }

    // MARK: - Shared Base Folder Scaffolding

    private static func drawFolderShell(
        backTop: UInt32,
        backBottom: UInt32,
        frontTop: UInt32,
        frontMid: UInt32? = nil,
        frontBottom: UInt32,
        sheetTint: RGB? = RGB(0xFCF6EB),
        sheetBorderTint: RGB? = nil,
        backRimAlpha: CGFloat = 0.28,
        backStrokeColor: RGB? = nil,
        frontHighlightAlpha: CGFloat = 0.42,
        frontBorderAlpha: CGFloat = 0.16,
        frontStrokeColor: RGB? = nil,
        noiseSeed: UInt64 = 101,
        backDetail: ((CGContext) -> Void)? = nil,
        frontArtwork: (CGContext, CGPath) -> Void
    ) -> CGImage {
        let ctx = makeContext(size: Int(S))
        let back = folderBackPath()
        let front = folderFrontPath()
        let backBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom)
        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        drawAmbientFolderShadow(ctx)

        // Back flap
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(backTop), RGB(backBottom)],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        if let backDetail {
            backDetail(ctx)
        }
        addSubtleNoise(ctx, rect: backBounds, opacity: 0.045, seed: noiseSeed)
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: backRimAlpha)
        if let backStrokeColor {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(backStrokeColor.cg)
            ctx.setLineWidth(2.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Optional peeking card/sheet for tactile pocket depth
        if let sheetTint {
            let sheetRect = CGRect(x: folderLeft + 46, y: folderFrontTop - 70, width: (folderRight - folderLeft) - 92, height: 118)
            drawPaperSheet(ctx, rect: sheetRect, tint: sheetTint, corner: 26)
            if let sheetBorderTint {
                let sheetPath = CGPath(roundedRect: sheetRect.insetBy(dx: 10, dy: 10), cornerWidth: 18, cornerHeight: 18, transform: nil)
                ctx.saveGState()
                ctx.addPath(sheetPath)
                ctx.setStrokeColor(sheetBorderTint.cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        // Front drop shadow & base fill
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        let gradientColors: [RGB] = frontMid.map { [RGB(frontTop), RGB($0), RGB(frontBottom)] } ?? [RGB(frontTop), RGB(frontBottom)]
        drawLinearGradient(
            ctx,
            colors: gradientColors,
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )

        frontArtwork(ctx, front)

        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.04, seed: noiseSeed &+ 37)
        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: frontHighlightAlpha, borderAlpha: frontBorderAlpha)
        if let frontStrokeColor {
            ctx.saveGState()
            ctx.addPath(front)
            ctx.setStrokeColor(frontStrokeColor.cg)
            ctx.setLineWidth(2.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - Small Geometric Helpers

    private static func makeSparklePath(center: CGPoint, outerR: CGFloat, innerR: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let pts = [
            CGPoint(x: center.x, y: center.y + outerR),
            CGPoint(x: center.x + innerR, y: center.y + innerR),
            CGPoint(x: center.x + outerR, y: center.y),
            CGPoint(x: center.x + innerR, y: center.y - innerR),
            CGPoint(x: center.x, y: center.y - outerR),
            CGPoint(x: center.x - innerR, y: center.y - innerR),
            CGPoint(x: center.x - outerR, y: center.y),
            CGPoint(x: center.x - innerR, y: center.y + innerR),
        ]
        p.move(to: pts[0])
        for i in 0..<4 {
            let ctrl = pts[i * 2 + 1]
            let end = pts[(i * 2 + 2) % 8]
            p.addQuadCurve(to: end, control: ctrl)
        }
        p.closeSubpath()
        return p
    }

    private static func fillCircle(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: RGB) {
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawInsetBorder(
        _ ctx: CGContext,
        inset: CGFloat,
        cornerRadius: CGFloat,
        color: RGB,
        lineWidth: CGFloat = 2.5
    ) {
        let rect = CGRect(
            x: folderLeft + inset,
            y: folderBottom + inset,
            width: (folderRight - folderLeft) - inset * 2,
            height: (folderFrontTop - folderBottom) - inset * 2
        )
        let path = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(lineWidth)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func makeSeededValue(_ seed: inout UInt64) -> CGFloat {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((seed >> 40) & 0xFFFFFF) / CGFloat(0x1000000)
    }

    // MARK: - 1. Christmas

    private static func renderChristmas() -> CGImage {
        drawFolderShell(
            backTop: 0xAA202D,
            backBottom: 0x6B0F1A,
            frontTop: 0x1F6544,
            frontMid: 0x134A31,
            frontBottom: 0x0A2B1D,
            sheetTint: RGB(0xFCF3E3),
            sheetBorderTint: RGB(0xD8AD4C, alpha: 0.45),
            backRimAlpha: 0.34,
            frontHighlightAlpha: 0.36,
            frontBorderAlpha: 0.16,
            noiseSeed: 1001,
            backDetail: { ctx in
                // Subtle velvet sheen on crimson tab
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xE04452, alpha: 0.36), RGB(0xE04452, alpha: 0.0)],
                    center: CGPoint(x: 245, y: 818),
                    radius: 260
                )
                drawTwillPattern(
                    ctx,
                    rect: CGRect(x: folderLeft, y: folderFrontTop - 20, width: folderRight - folderLeft, height: tabTopY - folderFrontTop + 40),
                    lineColor: RGB(0xFFD9B5, alpha: 0.045),
                    spacing: 10,
                    lineWidth: 1.4,
                    seed: 1005
                )
            },
            frontArtwork: { ctx, _ in
                // Warm evergreen radial glow & soft overhead spotlight
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x389464, alpha: 0.38), RGB(0x0A2B1D, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 540),
                    radius: 420
                )
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFE08C, alpha: 0.24), RGB(0xFFE08C, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 616),
                    radius: 175
                )

                // Soft falling snow dots in background
                let snowSpecs: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                    (156, 620, 6.0, 0.72), (218, 520, 4.5, 0.55), (140, 405, 7.5, 0.45),
                    (256, 646, 4.0, 0.62), (298, 468, 5.0, 0.52), (190, 290, 5.5, 0.48),
                    (282, 344, 3.8, 0.65), (344, 608, 4.8, 0.60), (242, 212, 4.2, 0.38),
                    (856, 634, 6.5, 0.70), (790, 542, 4.2, 0.55), (878, 424, 7.2, 0.42),
                    (742, 642, 4.5, 0.64), (716, 478, 5.2, 0.50), (836, 306, 5.5, 0.48),
                    (746, 336, 4.0, 0.60), (674, 602, 4.4, 0.58), (804, 214, 3.6, 0.38),
                    (126, 514, 3.2, 0.42), (904, 526, 3.5, 0.44), (368, 250, 3.5, 0.36),
                    (660, 240, 3.8, 0.38), (430, 668, 3.5, 0.50), (596, 666, 3.5, 0.52),
                    (174, 194, 3.0, 0.30), (892, 200, 3.0, 0.30),
                ]
                for (sx, sy, sr, sa) in snowSpecs {
                    fillCircle(ctx, center: CGPoint(x: sx, y: sy), radius: sr, color: RGB(0xF6FBF7, alpha: sa))
                }

                // Subtle crimson & gold ribbon trim line along top inside edge
                let lipRect = CGRect(x: folderLeft, y: folderFrontTop - 16, width: folderRight - folderLeft, height: 16)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xB82734, alpha: 0.90), RGB(0x881622, alpha: 0.90)],
                    start: CGPoint(x: lipRect.minX, y: lipRect.maxY),
                    end: CGPoint(x: lipRect.minX, y: lipRect.minY)
                )
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xEBC467, alpha: 0.65).cg)
                ctx.setLineWidth(2.0)
                ctx.move(to: CGPoint(x: folderLeft, y: folderFrontTop - 16))
                ctx.addLine(to: CGPoint(x: folderRight, y: folderFrontTop - 16))
                ctx.strokePath()
                ctx.restoreGState()

                // Soft grounded shadow under tree
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: 342, y: 194, width: 340, height: 42))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x03140C, alpha: 0.58), RGB(0x03140C, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 215),
                    radius: 170
                )
                ctx.restoreGState()

                // Wooden tree trunk
                let trunkRect = CGRect(x: 486, y: 208, width: 52, height: 64)
                let trunkPath = CGPath(roundedRect: trunkRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
                ctx.saveGState()
                ctx.addPath(trunkPath)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x814D2E), RGB(0x522C17), RGB(0x3B1D0F)],
                    start: CGPoint(x: trunkRect.minX, y: trunkRect.midY),
                    end: CGPoint(x: trunkRect.maxX, y: trunkRect.midY)
                )
                ctx.restoreGState()

                // Layered geometric pine tree tiers (bottom to top)
                let tiers: [(apexY: CGFloat, baseY: CGFloat, halfW: CGFloat, dip: CGFloat, topHex: UInt32, botHex: UInt32)] = [
                    (418, 252, 184, 20, 0x2F8856, 0x164E32),
                    (494, 344, 150, 17, 0x35965E, 0x195838),
                    (560, 428, 114, 14, 0x3DA468, 0x1D643F),
                    (616, 504, 78, 10, 0x4BB676, 0x24744A),
                ]

                for tier in tiers {
                    let p = CGMutablePath()
                    p.move(to: CGPoint(x: 512, y: tier.apexY))
                    p.addLine(to: CGPoint(x: 512 + tier.halfW, y: tier.baseY))
                    p.addQuadCurve(
                        to: CGPoint(x: 512 - tier.halfW, y: tier.baseY),
                        control: CGPoint(x: 512, y: tier.baseY - tier.dip)
                    )
                    p.closeSubpath()

                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x041A10, alpha: 0.42).cg)
                    ctx.addPath(p)
                    ctx.setFillColor(RGB(tier.topHex).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(tier.topHex), RGB(tier.botHex)],
                        start: CGPoint(x: 512 - tier.halfW * 0.25, y: tier.apexY),
                        end: CGPoint(x: 512 + tier.halfW * 0.35, y: tier.baseY - tier.dip)
                    )
                    // Left-side subtle sunlit highlight facet
                    let facet = CGMutablePath()
                    facet.move(to: CGPoint(x: 512, y: tier.apexY))
                    facet.addLine(to: CGPoint(x: 512 - tier.halfW, y: tier.baseY))
                    facet.addLine(to: CGPoint(x: 512, y: tier.baseY - tier.dip * 0.5))
                    facet.closeSubpath()
                    ctx.addPath(facet)
                    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.11).cg)
                    ctx.fillPath()

                    // Soft frost highlight curve at bough hem
                    ctx.setStrokeColor(RGB(0xA6ECC2, alpha: 0.26).cg)
                    ctx.setLineWidth(4.5)
                    ctx.move(to: CGPoint(x: 512 - tier.halfW, y: tier.baseY + 2))
                    ctx.addQuadCurve(
                        to: CGPoint(x: 512 + tier.halfW, y: tier.baseY + 2),
                        control: CGPoint(x: 512, y: tier.baseY - tier.dip + 2)
                    )
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Delicate golden tinsel garland arcs
                let garlands: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
                    (468, 534, 558, 514, 502),
                    (418, 434, 608, 404, 384),
                    (366, 326, 656, 294, 268),
                ]
                for (lx, ly, rx, ry, cy) in garlands {
                    ctx.saveGState()
                    ctx.setStrokeColor(RGB(0xF6D270, alpha: 0.72).cg)
                    ctx.setLineWidth(4.0)
                    ctx.setLineCap(.round)
                    ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 6, color: RGB(0xFFE07A, alpha: 0.35).cg)
                    ctx.move(to: CGPoint(x: lx, y: ly))
                    ctx.addQuadCurve(to: CGPoint(x: rx, y: ry), control: CGPoint(x: (lx + rx) * 0.5, y: cy))
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Glowing warm baubles
                let baubles: [(CGFloat, CGFloat, CGFloat, UInt32)] = [
                    (512, 540, 11.5, 0xF5C445),
                    (472, 474, 12.5, 0xE63946),
                    (554, 464, 11.0, 0xF6F4E8),
                    (426, 388, 13.0, 0xF5C445),
                    (516, 372, 13.5, 0xE63946),
                    (592, 384, 12.0, 0x56B4E9),
                    (382, 296, 13.5, 0xF6F4E8),
                    (466, 286, 14.0, 0xF5C445),
                    (546, 274, 14.0, 0xE63946),
                    (630, 286, 13.0, 0xF5C445),
                    (504, 434, 9.5, 0x56B4E9),
                ]
                for (bx, by, br, hex) in baubles {
                    drawRadialGradient(
                        ctx,
                        colors: [RGB(hex, alpha: 0.42), RGB(hex, alpha: 0.0)],
                        center: CGPoint(x: bx, y: by),
                        radius: br * 2.5
                    )
                    ctx.saveGState()
                    ctx.addEllipse(in: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2))
                    ctx.clip()
                    let base = RGB(hex)
                    drawRadialGradient(
                        ctx,
                        colors: [base.blended(with: RGB(0xFFFFFF), amount: 0.72), base, base.blended(with: RGB(0x000000), amount: 0.32)],
                        center: CGPoint(x: bx - br * 0.32, y: by + br * 0.34),
                        radius: br * 1.45
                    )
                    ctx.restoreGState()
                    fillCircle(ctx, center: CGPoint(x: bx - br * 0.32, y: by + br * 0.32), radius: br * 0.24, color: RGB(0xFFFFFF, alpha: 0.85))
                }

                // Radiant gold star topper
                let starCenter = CGPoint(x: 512, y: 626)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFF0A6, alpha: 0.65), RGB(0xF6C445, alpha: 0.0)],
                    center: starCenter,
                    radius: 86
                )
                let starPath = drawStarPath(center: starCenter, outerRadius: 38, innerRadius: 15.5, points: 5)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 12, color: RGB(0xFFD15C, alpha: 0.55).cg)
                ctx.addPath(starPath)
                ctx.setFillColor(RGB(0xFFD86B).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(starPath)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFF4BF), RGB(0xF7C646), RGB(0xC98B1E)],
                    start: CGPoint(x: starCenter.x - 16, y: starCenter.y + 38),
                    end: CGPoint(x: starCenter.x + 18, y: starCenter.y - 34)
                )
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 2. Diwali

    private static func renderDiwali() -> CGImage {
        drawFolderShell(
            backTop: 0x731C43,
            backBottom: 0x410B26,
            frontTop: 0x5E1738,
            frontMid: 0x3A0B24,
            frontBottom: 0x1D0413,
            sheetTint: RGB(0xFCE4A8),
            sheetBorderTint: RGB(0xD89A2A, alpha: 0.5),
            backRimAlpha: 0.34,
            frontHighlightAlpha: 0.34,
            frontBorderAlpha: 0.16,
            noiseSeed: 2001,
            backDetail: { ctx in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xE07A2D, alpha: 0.28), RGB(0xE07A2D, alpha: 0.0)],
                    center: CGPoint(x: 248, y: 824),
                    radius: 260
                )
            },
            frontArtwork: { ctx, _ in
                let center = CGPoint(x: 512, y: 148)

                // Warm amber radiance from lamp rising over velvet
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFAE33, alpha: 0.34), RGB(0xC94B1A, alpha: 0.14), RGB(0x1D0413, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 455),
                    radius: 420
                )

                // Ornate golden mandala / rangoli scalloped arcs radiating from bottom
                let rings: [(radius: CGFloat, petalCount: Int, petalHeight: CGFloat, strokeHex: UInt32, fillHex: UInt32, alpha: CGFloat)] = [
                    (366, 18, 42, 0xF5C85B, 0xD69324, 0.24),
                    (298, 16, 36, 0xFFD97D, 0xE6A62E, 0.32),
                    (230, 14, 30, 0xFFE39E, 0xF0B23A, 0.42),
                    (164, 12, 24, 0xFFF0BE, 0xD98B1E, 0.46),
                ]
                for ring in rings {
                    let step = CGFloat.pi / CGFloat(ring.petalCount)
                    ctx.saveGState()
                    for i in 0..<ring.petalCount {
                        let a0 = CGFloat(i) * step
                        let a1 = CGFloat(i + 1) * step
                        let mid = (a0 + a1) * 0.5
                        let p0 = CGPoint(x: center.x + cos(a0) * ring.radius, y: center.y + sin(a0) * ring.radius)
                        let p1 = CGPoint(x: center.x + cos(a1) * ring.radius, y: center.y + sin(a1) * ring.radius)
                        let tip = CGPoint(x: center.x + cos(mid) * (ring.radius + ring.petalHeight), y: center.y + sin(mid) * (ring.radius + ring.petalHeight))
                        let c0 = CGPoint(x: center.x + cos(a0 + step * 0.25) * (ring.radius + ring.petalHeight * 0.72), y: center.y + sin(a0 + step * 0.25) * (ring.radius + ring.petalHeight * 0.72))
                        let c1 = CGPoint(x: center.x + cos(a1 - step * 0.25) * (ring.radius + ring.petalHeight * 0.72), y: center.y + sin(a1 - step * 0.25) * (ring.radius + ring.petalHeight * 0.72))

                        let petal = CGMutablePath()
                        petal.move(to: p0)
                        petal.addQuadCurve(to: tip, control: c0)
                        petal.addQuadCurve(to: p1, control: c1)
                        ctx.addPath(petal)
                        ctx.setFillColor(RGB(ring.fillHex, alpha: ring.alpha * 0.35).cg)
                        ctx.fillPath()
                        ctx.addPath(petal)
                        ctx.setStrokeColor(RGB(ring.strokeHex, alpha: ring.alpha).cg)
                        ctx.setLineWidth(2.6)
                        ctx.strokePath()

                        let dotPt = CGPoint(x: center.x + cos(mid) * (ring.radius + ring.petalHeight * 0.42), y: center.y + sin(mid) * (ring.radius + ring.petalHeight * 0.42))
                        fillCircle(ctx, center: dotPt, radius: 4.0, color: RGB(0xFFE79C, alpha: ring.alpha * 0.95))
                    }
                    // Arc baseline
                    ctx.addArc(center: center, radius: ring.radius, startAngle: 0, endAngle: .pi, clockwise: false)
                    ctx.setStrokeColor(RGB(ring.strokeHex, alpha: ring.alpha * 0.85).cg)
                    ctx.setLineWidth(2.0)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Subtle antique gold foil border
                drawInsetBorder(ctx, inset: 26, cornerRadius: 38, color: RGB(0xF5C967, alpha: 0.30), lineWidth: 2.2)

                // Soft decorative halo behind flame
                let flameBaseY: CGFloat = 414
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFF0AD, alpha: 0.56), RGB(0xFF9C1E, alpha: 0.26), RGB(0xFF5500, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 500),
                    radius: 215
                )

                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: 422, y: 408, width: 180, height: 180))
                ctx.setStrokeColor(RGB(0xFFD878, alpha: 0.24).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()

                // Diya contact shadow
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: 344, y: 268, width: 336, height: 50))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x0E0108, alpha: 0.65), RGB(0x0E0108, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 293),
                    radius: 170
                )
                ctx.restoreGState()

                // Handcrafted terracotta diya body
                let bowl = CGMutablePath()
                bowl.move(to: CGPoint(x: 344, y: 410))
                bowl.addCurve(
                    to: CGPoint(x: 512, y: 288),
                    control1: CGPoint(x: 348, y: 318),
                    control2: CGPoint(x: 424, y: 288)
                )
                bowl.addCurve(
                    to: CGPoint(x: 680, y: 410),
                    control1: CGPoint(x: 600, y: 288),
                    control2: CGPoint(x: 676, y: 318)
                )
                bowl.addQuadCurve(to: CGPoint(x: 344, y: 410), control: CGPoint(x: 512, y: 378))
                bowl.closeSubpath()

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 20, color: RGB(0x0D0207, alpha: 0.50).cg)
                ctx.addPath(bowl)
                ctx.setFillColor(RGB(0xC9592C).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(bowl)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xE87A44), RGB(0xBD4B22), RGB(0x70210D)],
                    start: CGPoint(x: 512, y: 420),
                    end: CGPoint(x: 512, y: 286)
                )
                // Warm overhead rim illumination on belly
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFBC68, alpha: 0.34), RGB(0xFFBC68, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 400),
                    radius: 170
                )
                // Hand-painted golden folk trim & chevron band across terracotta belly
                ctx.setStrokeColor(RGB(0xF8CE6E, alpha: 0.85).cg)
                ctx.setLineWidth(3.5)
                ctx.move(to: CGPoint(x: 336, y: 376))
                ctx.addQuadCurve(to: CGPoint(x: 688, y: 376), control: CGPoint(x: 512, y: 332))
                ctx.strokePath()

                ctx.setStrokeColor(RGB(0xF8CE6E, alpha: 0.65).cg)
                ctx.setLineWidth(2.4)
                ctx.move(to: CGPoint(x: 344, y: 356))
                ctx.addQuadCurve(to: CGPoint(x: 680, y: 356), control: CGPoint(x: 512, y: 310))
                ctx.strokePath()

                let decoCount = 11
                for i in 0..<decoCount {
                    let t = CGFloat(i + 1) / CGFloat(decoCount + 1)
                    let x = 354 + (670 - 354) * t
                    let dip = 4.0 * t * (1.0 - t)
                    let y = 368 - 44 * dip
                    let dotColor = (i % 2 == 0) ? RGB(0xFFE799, alpha: 0.92) : RGB(0xFFF6E0, alpha: 0.80)
                    fillCircle(ctx, center: CGPoint(x: x, y: y), radius: (i % 2 == 0) ? 5.2 : 3.6, color: dotColor)
                }
                ctx.restoreGState()

                // Raised terracotta upper bowl lip & glistening golden ghee pool
                let lipOval = CGRect(x: 344, y: 382, width: 336, height: 56)
                ctx.saveGState()
                ctx.addEllipse(in: lipOval)
                ctx.setFillColor(RGB(0xE0733F).cg)
                ctx.fillPath()
                ctx.setStrokeColor(RGB(0xF9CA68, alpha: 0.80).cg)
                ctx.setLineWidth(3.0)
                ctx.strokeEllipse(in: lipOval)
                ctx.restoreGState()

                let gheeOval = CGRect(x: 366, y: 391, width: 292, height: 38)
                ctx.saveGState()
                ctx.addEllipse(in: gheeOval)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFF099), RGB(0xF2B233), RGB(0xB36814)],
                    center: CGPoint(x: 512, y: 412),
                    radius: 150
                )
                ctx.restoreGState()

                // Cotton wick dipping into oil
                let wick = CGMutablePath()
                wick.move(to: CGPoint(x: 506, y: 406))
                wick.addLine(to: CGPoint(x: 518, y: 406))
                wick.addLine(to: CGPoint(x: 514, y: 432))
                wick.addLine(to: CGPoint(x: 510, y: 432))
                wick.closeSubpath()
                ctx.saveGState()
                ctx.addPath(wick)
                ctx.setFillColor(RGB(0x3D1E10).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Multi-layer glowing teardrop flame
                func drawFlame(halfW: CGFloat, height: CGFloat, baseOffsetY: CGFloat, topColor: RGB, midColor: RGB, bottomColor: RGB) {
                    let y0 = flameBaseY + baseOffsetY
                    let fp = CGMutablePath()
                    fp.move(to: CGPoint(x: 512, y: y0))
                    fp.addCurve(
                        to: CGPoint(x: 512, y: y0 + height),
                        control1: CGPoint(x: 512 - halfW * 1.45, y: y0 + height * 0.24),
                        control2: CGPoint(x: 512 - halfW * 0.42, y: y0 + height * 0.72)
                    )
                    fp.addCurve(
                        to: CGPoint(x: 512, y: y0),
                        control1: CGPoint(x: 512 + halfW * 0.42, y: y0 + height * 0.72),
                        control2: CGPoint(x: 512 + halfW * 1.45, y: y0 + height * 0.24)
                    )
                    fp.closeSubpath()
                    ctx.saveGState()
                    ctx.addPath(fp)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [topColor, midColor, bottomColor],
                        start: CGPoint(x: 512, y: y0 + height),
                        end: CGPoint(x: 512, y: y0)
                    )
                    ctx.restoreGState()
                }

                drawFlame(halfW: 54, height: 196, baseOffsetY: 0, topColor: RGB(0xFF9E1A), midColor: RGB(0xFF6600), bottomColor: RGB(0xCC3300))
                drawFlame(halfW: 36, height: 142, baseOffsetY: 4, topColor: RGB(0xFFF099), midColor: RGB(0xFFC933), bottomColor: RGB(0xFF8800))
                drawFlame(halfW: 19, height: 86, baseOffsetY: 10, topColor: RGB(0xFFFFFF), midColor: RGB(0xFFF9D6), bottomColor: RGB(0xFFE07A))

                // Delicate floating light sparkles around flame
                let sparkles: [(CGFloat, CGFloat, CGFloat)] = [
                    (408, 526, 12), (618, 540, 14), (446, 610, 9), (582, 622, 10),
                    (368, 466, 7), (656, 476, 8), (512, 646, 11),
                ]
                for (sx, sy, sr) in sparkles {
                    ctx.saveGState()
                    ctx.addPath(makeSparklePath(center: CGPoint(x: sx, y: sy), outerR: sr, innerR: sr * 0.24))
                    ctx.setFillColor(RGB(0xFFF0B3, alpha: 0.88).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }
            }
        )
    }

    // MARK: - 3. Holi

    private static func renderHoli() -> CGImage {
        drawFolderShell(
            backTop: 0xFBF2E6,
            backBottom: 0xEADAC5,
            frontTop: 0xFFFBF5,
            frontBottom: 0xF4EADF,
            sheetTint: RGB(0xFFFFFF),
            sheetBorderTint: RGB(0xE0CCBA, alpha: 0.55),
            backRimAlpha: 0.65,
            backStrokeColor: RGB(0x8C735B, alpha: 0.24),
            frontHighlightAlpha: 0.72,
            frontBorderAlpha: 0.35,
            frontStrokeColor: RGB(0x8C735B, alpha: 0.24),
            noiseSeed: 3001,
            backDetail: { ctx in
                // Soft gulal dust kisses on the ivory tab
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xE62888, alpha: 0.30), RGB(0xE62888, alpha: 0.0)],
                    center: CGPoint(x: 196, y: 836),
                    radius: 170
                )
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x00A8C8, alpha: 0.24), RGB(0x00A8C8, alpha: 0.0)],
                    center: CGPoint(x: 342, y: 800),
                    radius: 150
                )
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFC414, alpha: 0.26), RGB(0xFFC414, alpha: 0.0)],
                    center: CGPoint(x: 780, y: 780),
                    radius: 210
                )
            },
            frontArtwork: { ctx, _ in
                func drawPowderBloom(center: CGPoint, radius: CGFloat, coreHex: UInt32, edgeHex: UInt32, alpha: CGFloat, seed: UInt64) {
                    var s = seed
                    // Wide atmospheric watercolor wash
                    ctx.saveGState()
                    ctx.setBlendMode(.multiply)
                    drawRadialGradient(
                        ctx,
                        colors: [RGB(coreHex, alpha: alpha * 0.78), RGB(edgeHex, alpha: alpha * 0.34), RGB(edgeHex, alpha: 0.0)],
                        center: center,
                        radius: radius * 1.18
                    )
                    ctx.restoreGState()

                    // Organic feathery gulal cloud lobes
                    ctx.saveGState()
                    ctx.setBlendMode(.normal)
                    for i in 0..<7 {
                        let a = (CGFloat(i) / 7.0) * .pi * 2 + makeSeededValue(&s) * 0.45
                        let dist = radius * (0.18 + makeSeededValue(&s) * 0.36)
                        let r = radius * (0.34 + makeSeededValue(&s) * 0.26)
                        let pt = CGPoint(x: center.x + cos(a) * dist, y: center.y + sin(a) * dist)
                        drawRadialGradient(
                            ctx,
                            colors: [RGB(coreHex, alpha: alpha * 0.56), RGB(edgeHex, alpha: 0.0)],
                            center: pt,
                            radius: r
                        )
                    }
                    ctx.restoreGState()

                    // Fine bursting gulal pigment flecks around edge
                    for _ in 0..<18 {
                        let a = makeSeededValue(&s) * .pi * 2
                        let dist = radius * (0.48 + makeSeededValue(&s) * 0.85)
                        let dotR = 2.5 + makeSeededValue(&s) * 9.5
                        let pt = CGPoint(x: center.x + cos(a) * dist, y: center.y + sin(a) * dist)
                        fillCircle(ctx, center: pt, radius: dotR, color: RGB(coreHex, alpha: alpha * (0.38 + makeSeededValue(&s) * 0.44)))
                    }
                }

                // Layered translucent gulal powder blooms: emerald, cyan, magenta, tangerine, turmeric yellow
                drawPowderBloom(center: CGPoint(x: 344, y: 294), radius: 225, coreHex: 0x16B56A, edgeHex: 0x5AD99A, alpha: 0.72, seed: 3101)
                drawPowderBloom(center: CGPoint(x: 706, y: 540), radius: 250, coreHex: 0x00A6CC, edgeHex: 0x4ED8F0, alpha: 0.76, seed: 3202)
                drawPowderBloom(center: CGPoint(x: 292, y: 538), radius: 245, coreHex: 0xE62285, edgeHex: 0xFF66B2, alpha: 0.80, seed: 3303)
                drawPowderBloom(center: CGPoint(x: 688, y: 294), radius: 235, coreHex: 0xFF6B1A, edgeHex: 0xFFAA4D, alpha: 0.78, seed: 3404)
                drawPowderBloom(center: CGPoint(x: 508, y: 446), radius: 220, coreHex: 0xFFC814, edgeHex: 0xFFE566, alpha: 0.86, seed: 3505)

                // Vibrant smaller splash accents for dynamic energy
                drawPowderBloom(center: CGPoint(x: 470, y: 590), radius: 130, coreHex: 0xFF3399, edgeHex: 0xFF8CC6, alpha: 0.54, seed: 3606)
                drawPowderBloom(center: CGPoint(x: 546, y: 280), radius: 135, coreHex: 0x00B8D4, edgeHex: 0x70E5F5, alpha: 0.50, seed: 3707)

                // Tiny bright central starburst puff of ivory-gold mist so colors sing
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFDF5, alpha: 0.42), RGB(0xFFFDF5, alpha: 0.0)],
                    center: CGPoint(x: 508, y: 438),
                    radius: 120
                )

                // Delicate double stationery edge border
                drawInsetBorder(ctx, inset: 22, cornerRadius: 40, color: RGB(0xB89F86, alpha: 0.52), lineWidth: 2.2)
                drawInsetBorder(ctx, inset: 32, cornerRadius: 32, color: RGB(0xFFFFFF, alpha: 0.65), lineWidth: 1.4)
            }
        )
    }

    // MARK: - 4. Eid

    private static func renderEid() -> CGImage {
        drawFolderShell(
            backTop: 0x10654D,
            backBottom: 0x073E2F,
            frontTop: 0x14755B,
            frontMid: 0x0A4B3B,
            frontBottom: 0x04261E,
            sheetTint: RGB(0xF8F0E1),
            sheetBorderTint: RGB(0xD4AF59, alpha: 0.45),
            backRimAlpha: 0.34,
            frontHighlightAlpha: 0.36,
            frontBorderAlpha: 0.16,
            noiseSeed: 4001,
            backDetail: { ctx in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x30B08A, alpha: 0.28), RGB(0x30B08A, alpha: 0.0)],
                    center: CGPoint(x: 245, y: 822),
                    radius: 250
                )
            },
            frontArtwork: { ctx, _ in
                // Jewel-toned night sky luminance behind moon
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x2EA684, alpha: 0.38), RGB(0x0A4B3B, alpha: 0.0)],
                    center: CGPoint(x: 430, y: 486),
                    radius: 360
                )

                // Subtle ornate 8-point geometric Islamic star motifs embossed faintly at bottom
                ctx.saveGState()
                let tileCenters: [CGPoint] = [
                    CGPoint(x: 204, y: 200), CGPoint(x: 408, y: 200), CGPoint(x: 616, y: 200), CGPoint(x: 820, y: 200),
                ]
                for tc in tileCenters {
                    for angle in [CGFloat(0), CGFloat.pi / 4] {
                        ctx.saveGState()
                        ctx.translateBy(x: tc.x, y: tc.y)
                        ctx.rotate(by: angle)
                        ctx.setStrokeColor(RGB(0xF2CA6B, alpha: 0.11).cg)
                        ctx.setLineWidth(2.0)
                        ctx.stroke(CGRect(x: -54, y: -54, width: 108, height: 108))
                        ctx.restoreGState()
                    }
                    fillCircle(ctx, center: tc, radius: 4.5, color: RGB(0xF2CA6B, alpha: 0.15))
                }
                ctx.restoreGState()

                // Delicate inset gold hairline frame
                drawInsetBorder(ctx, inset: 26, cornerRadius: 38, color: RGB(0xF2CA6B, alpha: 0.28), lineWidth: 2.0)

                // Twinkling stars
                let stars: [(CGFloat, CGFloat, CGFloat)] = [
                    (230, 588, 16), (558, 608, 19), (262, 366, 11), (532, 344, 13),
                    (794, 582, 15), (826, 404, 11), (324, 650, 9), (470, 654, 10),
                    (190, 480, 9), (602, 470, 10),
                ]
                for (sx, sy, sr) in stars {
                    drawRadialGradient(
                        ctx,
                        colors: [RGB(0xFFF3BF, alpha: 0.36), RGB(0xFFF3BF, alpha: 0.0)],
                        center: CGPoint(x: sx, y: sy),
                        radius: sr * 2.2
                    )
                    ctx.saveGState()
                    ctx.addPath(makeSparklePath(center: CGPoint(x: sx, y: sy), outerR: sr, innerR: sr * 0.22))
                    ctx.setFillColor(RGB(0xFDE9A8, alpha: 0.94).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }
                let starDots: [(CGFloat, CGFloat, CGFloat)] = [
                    (156, 636, 3.0), (218, 520, 2.6), (316, 402, 2.5), (566, 526, 2.8),
                    (760, 652, 2.8), (852, 514, 3.2), (766, 306, 2.6), (206, 302, 2.6),
                    (468, 286, 2.4), (602, 282, 2.4), (356, 290, 2.2), (836, 326, 2.4),
                ]
                for (dx, dy, dr) in starDots {
                    fillCircle(ctx, center: CGPoint(x: dx, y: dy), radius: dr, color: RGB(0xFCE49C, alpha: 0.65))
                }

                // Mathematically exact golden crescent moon (opening toward upper-right)
                let c1 = CGPoint(x: 424, y: 472)
                let r1: CGFloat = 146
                let c2 = CGPoint(x: 424 + 42, y: 472 + 32)
                let r2: CGFloat = 128
                let d = hypot(c2.x - c1.x, c2.y - c1.y)
                let baseAngle = atan2(c2.y - c1.y, c2.x - c1.x)
                let cosA = (r1 * r1 + d * d - r2 * r2) / (2 * r1 * d)
                let halfA = acos(max(-1, min(1, cosA)))
                let a1 = baseAngle + halfA
                let a2 = baseAngle - halfA
                let p1 = CGPoint(x: c1.x + cos(a1) * r1, y: c1.y + sin(a1) * r1)
                let p2 = CGPoint(x: c1.x + cos(a2) * r1, y: c1.y + sin(a2) * r1)
                let b1 = atan2(p1.y - c2.y, p1.x - c2.x)
                let b2 = atan2(p2.y - c2.y, p2.x - c2.x)

                let crescent = CGMutablePath()
                crescent.move(to: p1)
                crescent.addArc(center: c1, radius: r1, startAngle: a1, endAngle: a2, clockwise: false)
                crescent.addArc(center: c2, radius: r2, startAngle: b2, endAngle: b1, clockwise: true)
                crescent.closeSubpath()

                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFF0B3, alpha: 0.40), RGB(0xE8B949, alpha: 0.0)],
                    center: CGPoint(x: 400, y: 454),
                    radius: 220
                )

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 18, color: RGB(0xFFE07A, alpha: 0.38).cg)
                ctx.addPath(crescent)
                ctx.setFillColor(RGB(0xF6D16C).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(crescent)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFF6C7), RGB(0xF5C95B), RGB(0xC68C25)],
                    start: CGPoint(x: 310, y: 590),
                    end: CGPoint(x: 520, y: 320)
                )
                ctx.restoreGState()

                // Hanging geometric lantern (Fanous) on the right
                let lx: CGFloat = 688
                ctx.saveGState()
                // Chain cord from top inner edge
                ctx.setStrokeColor(RGB(0xF3CB6E, alpha: 0.85).cg)
                ctx.setLineWidth(3.2)
                ctx.move(to: CGPoint(x: lx, y: folderFrontTop))
                ctx.addLine(to: CGPoint(x: lx, y: 584))
                ctx.strokePath()
                for cy in stride(from: CGFloat(696), through: CGFloat(596), by: -20) {
                    fillCircle(ctx, center: CGPoint(x: lx, y: cy), radius: 3.4, color: RGB(0xFBE49E))
                }
                ctx.restoreGState()

                // Ambient glow emanating from lantern
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFCB5C, alpha: 0.44), RGB(0xF09B24, alpha: 0.14), RGB(0x04261E, alpha: 0.0)],
                    center: CGPoint(x: lx, y: 446),
                    radius: 175
                )

                // Top finial loop & dome
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: lx - 9, y: 568, width: 18, height: 18))
                ctx.setStrokeColor(RGB(0xF7D37A).cg)
                ctx.setLineWidth(3.2)
                ctx.strokePath()
                ctx.restoreGState()

                let dome = CGMutablePath()
                dome.move(to: CGPoint(x: lx - 48, y: 514))
                dome.addCurve(
                    to: CGPoint(x: lx, y: 566),
                    control1: CGPoint(x: lx - 44, y: 544),
                    control2: CGPoint(x: lx - 16, y: 552)
                )
                dome.addCurve(
                    to: CGPoint(x: lx + 48, y: 514),
                    control1: CGPoint(x: lx + 16, y: 552),
                    control2: CGPoint(x: lx + 44, y: 544)
                )
                dome.closeSubpath()
                ctx.saveGState()
                ctx.addPath(dome)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFE59A), RGB(0xD99E32), RGB(0x8A5B14)],
                    start: CGPoint(x: lx - 48, y: 540),
                    end: CGPoint(x: lx + 48, y: 540)
                )
                ctx.restoreGState()

                // Faceted glowing lantern body
                let lanternBody = CGMutablePath()
                lanternBody.move(to: CGPoint(x: lx - 54, y: 514))
                lanternBody.addLine(to: CGPoint(x: lx + 54, y: 514))
                lanternBody.addLine(to: CGPoint(x: lx + 42, y: 392))
                lanternBody.addLine(to: CGPoint(x: lx - 42, y: 392))
                lanternBody.closeSubpath()

                ctx.saveGState()
                ctx.addPath(lanternBody)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFF6C2), RGB(0xFFC142), RGB(0xD97D16)],
                    center: CGPoint(x: lx, y: 454),
                    radius: 82
                )
                // Brass vertical ribs
                ctx.setStrokeColor(RGB(0x70490F, alpha: 0.78).cg)
                ctx.setLineWidth(4.0)
                for (tx, bx) in [(lx - 18, lx - 14), (lx + 18, lx + 14)] {
                    ctx.move(to: CGPoint(x: tx, y: 514))
                    ctx.addLine(to: CGPoint(x: bx, y: 392))
                }
                ctx.strokePath()
                // Decorative arch cutouts across top of panes
                ctx.setStrokeColor(RGB(0x8A5A14, alpha: 0.65).cg)
                ctx.setLineWidth(2.5)
                ctx.move(to: CGPoint(x: lx - 50, y: 486))
                ctx.addQuadCurve(to: CGPoint(x: lx - 18, y: 486), control: CGPoint(x: lx - 34, y: 506))
                ctx.move(to: CGPoint(x: lx - 18, y: 486))
                ctx.addQuadCurve(to: CGPoint(x: lx + 18, y: 486), control: CGPoint(x: lx, y: 508))
                ctx.move(to: CGPoint(x: lx + 18, y: 486))
                ctx.addQuadCurve(to: CGPoint(x: lx + 50, y: 486), control: CGPoint(x: lx + 34, y: 506))
                ctx.strokePath()
                ctx.restoreGState()

                // Brass frame outline & top/bottom collars
                ctx.saveGState()
                ctx.addPath(lanternBody)
                ctx.setStrokeColor(RGB(0xF6CF70).cg)
                ctx.setLineWidth(4.2)
                ctx.strokePath()
                ctx.restoreGState()

                let topCap = CGPath(roundedRect: CGRect(x: lx - 58, y: 508, width: 116, height: 12), cornerWidth: 5, cornerHeight: 5, transform: nil)
                let botCap = CGPath(roundedRect: CGRect(x: lx - 48, y: 382, width: 96, height: 13), cornerWidth: 5, cornerHeight: 5, transform: nil)
                let botDrop = CGMutablePath()
                botDrop.move(to: CGPoint(x: lx - 32, y: 382))
                botDrop.addLine(to: CGPoint(x: lx + 32, y: 382))
                botDrop.addLine(to: CGPoint(x: lx, y: 348))
                botDrop.closeSubpath()

                for p in [topCap, botCap, botDrop] {
                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0xFFE59A), RGB(0xD49B30), RGB(0x8C5E14)],
                        start: CGPoint(x: lx - 58, y: 400),
                        end: CGPoint(x: lx + 58, y: 400)
                    )
                    ctx.restoreGState()
                }
                fillCircle(ctx, center: CGPoint(x: lx, y: 344), radius: 5.5, color: RGB(0xF7D37A))
            }
        )
    }

    // MARK: - 5. Lunar New Year

    private static func renderLunarNewYear() -> CGImage {
        drawFolderShell(
            backTop: 0xAE1820,
            backBottom: 0x6B0A10,
            frontTop: 0xDE2C26,
            frontMid: 0xB4161A,
            frontBottom: 0x7A0B10,
            sheetTint: RGB(0xF2C968),
            sheetBorderTint: RGB(0xA67214, alpha: 0.45),
            backRimAlpha: 0.36,
            frontHighlightAlpha: 0.48,
            frontBorderAlpha: 0.22,
            noiseSeed: 5001,
            backDetail: { ctx in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF6B4A, alpha: 0.30), RGB(0xFF6B4A, alpha: 0.0)],
                    center: CGPoint(x: 250, y: 824),
                    radius: 250
                )
            },
            frontArtwork: { ctx, _ in
                // Glossy lacquer diagonal sheen
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.14), RGB(0xFFFFFF, alpha: 0.0)],
                    start: CGPoint(x: folderLeft, y: folderFrontTop),
                    end: CGPoint(x: 560, y: 320)
                )

                // Subtle embossed diagonal diamond lattice watermark
                ctx.saveGState()
                let latticeRect = CGRect(x: folderLeft + 34, y: folderBottom + 34, width: folderRight - folderLeft - 68, height: folderFrontTop - folderBottom - 68)
                let latticePath = CGPath(roundedRect: latticeRect, cornerWidth: 32, cornerHeight: 32, transform: nil)
                ctx.addPath(latticePath)
                ctx.clip()
                ctx.setStrokeColor(RGB(0xF6CE6B, alpha: 0.11).cg)
                ctx.setLineWidth(1.6)
                let step: CGFloat = 56
                let span = latticeRect.width + latticeRect.height
                var d: CGFloat = -latticeRect.height
                while d < span {
                    ctx.move(to: CGPoint(x: latticeRect.minX + d, y: latticeRect.minY))
                    ctx.addLine(to: CGPoint(x: latticeRect.minX + d - latticeRect.height, y: latticeRect.maxY))
                    ctx.move(to: CGPoint(x: latticeRect.minX + d, y: latticeRect.maxY))
                    ctx.addLine(to: CGPoint(x: latticeRect.minX + d - latticeRect.height, y: latticeRect.minY))
                    d += step
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Embossed double gold frame + classic key-fret corner brackets
                drawInsetBorder(ctx, inset: 28, cornerRadius: 36, color: RGB(0xF5CB64, alpha: 0.72), lineWidth: 3.0)
                drawInsetBorder(ctx, inset: 42, cornerRadius: 26, color: RGB(0xF5CB64, alpha: 0.42), lineWidth: 1.6)

                func drawCornerFret(x: CGFloat, y: CGFloat, sx: CGFloat, sy: CGFloat) {
                    ctx.saveGState()
                    ctx.translateBy(x: x, y: y)
                    ctx.scaleBy(x: sx, y: sy)
                    let p = CGMutablePath()
                    p.move(to: CGPoint(x: 0, y: 42))
                    p.addLine(to: CGPoint(x: 0, y: 0))
                    p.addLine(to: CGPoint(x: 42, y: 0))
                    p.addLine(to: CGPoint(x: 42, y: 16))
                    p.addLine(to: CGPoint(x: 24, y: 16))
                    p.addLine(to: CGPoint(x: 24, y: 26))
                    p.addLine(to: CGPoint(x: 16, y: 26))
                    p.addLine(to: CGPoint(x: 16, y: 42))
                    p.closeSubpath()
                    ctx.addPath(p)
                    ctx.setStrokeColor(RGB(0xF8D57A, alpha: 0.72).cg)
                    ctx.setLineWidth(2.8)
                    ctx.setLineJoin(.round)
                    ctx.strokePath()
                    ctx.restoreGState()
                }
                drawCornerFret(x: folderLeft + 52, y: folderBottom + 52, sx: 1, sy: 1)
                drawCornerFret(x: folderRight - 52, y: folderBottom + 52, sx: -1, sy: 1)
                drawCornerFret(x: folderLeft + 52, y: folderFrontTop - 52, sx: 1, sy: -1)
                drawCornerFret(x: folderRight - 52, y: folderFrontTop - 52, sx: -1, sy: -1)

                // Warm lantern ambient halo
                let lx: CGFloat = 512
                let ly: CGFloat = 478
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFD66E, alpha: 0.44), RGB(0xFF7724, alpha: 0.16), RGB(0x7A0B10, alpha: 0.0)],
                    center: CGPoint(x: lx, y: ly),
                    radius: 260
                )

                // Silk hanging cord from top lip
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xF7CF6C).cg)
                ctx.setLineWidth(6.0)
                ctx.move(to: CGPoint(x: lx, y: folderFrontTop))
                ctx.addLine(to: CGPoint(x: lx, y: 616))
                ctx.strokePath()
                ctx.restoreGState()

                // Delicate hanging tassel below lantern
                let tasselKnotY: CGFloat = 312
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xF7CF6C).cg)
                ctx.setLineWidth(5.0)
                ctx.move(to: CGPoint(x: lx, y: 354))
                ctx.addLine(to: CGPoint(x: lx, y: tasselKnotY + 18))
                ctx.strokePath()
                // Gold silk collar & diamond auspicious knot
                ctx.translateBy(x: lx, y: tasselKnotY)
                ctx.rotate(by: .pi / 4)
                let knotPath = CGPath(roundedRect: CGRect(x: -13, y: -13, width: 26, height: 26), cornerWidth: 6, cornerHeight: 6, transform: nil)
                ctx.addPath(knotPath)
                ctx.setFillColor(RGB(0xF7CE66).cg)
                ctx.fillPath()
                ctx.addPath(knotPath)
                ctx.setStrokeColor(RGB(0x9C1216).cg)
                ctx.setLineWidth(2.6)
                ctx.strokePath()
                ctx.restoreGState()

                // Flared silk tassel strands
                ctx.saveGState()
                for i in -5...5 {
                    let t = CGFloat(i) / 5.0
                    let topX = lx + t * 8.0
                    let botX = lx + t * 24.0
                    ctx.move(to: CGPoint(x: topX, y: 288))
                    ctx.addQuadCurve(to: CGPoint(x: botX, y: 202), control: CGPoint(x: topX + t * 5, y: 244))
                    ctx.setStrokeColor((i % 2 == 0 ? RGB(0xF7CF6C) : RGB(0xFFD980, alpha: 0.85)).cg)
                    ctx.setLineWidth(3.2)
                    ctx.setLineCap(.round)
                    ctx.strokePath()
                }
                // Gold binding collar ring
                let collar = CGPath(roundedRect: CGRect(x: lx - 14, y: 284, width: 28, height: 11), cornerWidth: 5, cornerHeight: 5, transform: nil)
                ctx.addPath(collar)
                ctx.setFillColor(RGB(0xFFE08C).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Round glowing paper lantern body
                let lanternRect = CGRect(x: lx - 154, y: ly - 122, width: 308, height: 244)
                let lanternPath = CGPath(ellipseIn: lanternRect, transform: nil)

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x470306, alpha: 0.55).cg)
                ctx.addPath(lanternPath)
                ctx.setFillColor(RGB(0xE62E22).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(lanternPath)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFE88A), RGB(0xFF9E2C), RGB(0xE0261E), RGB(0x8C0A10)],
                    center: CGPoint(x: lx, y: ly - 4),
                    radius: 168
                )

                // Curved bamboo lantern ribs for sculptural 3D volume
                for ribW in [CGFloat(56), CGFloat(106), CGFloat(142)] {
                    let ribRect = CGRect(x: lx - ribW, y: ly - 130, width: ribW * 2, height: 260)
                    ctx.addEllipse(in: ribRect)
                    ctx.setStrokeColor(RGB(0x7D0D0F, alpha: 0.34).cg)
                    ctx.setLineWidth(3.2)
                    ctx.strokePath()
                    ctx.addEllipse(in: ribRect.offsetBy(dx: 2.0, dy: 0))
                    ctx.setStrokeColor(RGB(0xFFD56B, alpha: 0.34).cg)
                    ctx.setLineWidth(1.4)
                    ctx.strokePath()
                }
                // Center vertical rib
                ctx.move(to: CGPoint(x: lx, y: ly - 126))
                ctx.addLine(to: CGPoint(x: lx, y: ly + 126))
                ctx.setStrokeColor(RGB(0xFFD56B, alpha: 0.42).cg)
                ctx.setLineWidth(2.4)
                ctx.strokePath()

                // Auspicious central gold diamond medallion
                ctx.saveGState()
                ctx.translateBy(x: lx, y: ly)
                ctx.rotate(by: .pi / 4)
                let outerMed = CGPath(roundedRect: CGRect(x: -44, y: -44, width: 88, height: 88), cornerWidth: 10, cornerHeight: 10, transform: nil)
                ctx.addPath(outerMed)
                ctx.setFillColor(RGB(0xB81418, alpha: 0.90).cg)
                ctx.fillPath()
                ctx.addPath(outerMed)
                ctx.setStrokeColor(RGB(0xFFE08C).cg)
                ctx.setLineWidth(4.5)
                ctx.strokePath()
                let innerMed = CGPath(roundedRect: CGRect(x: -30, y: -30, width: 60, height: 60), cornerWidth: 6, cornerHeight: 6, transform: nil)
                ctx.addPath(innerMed)
                ctx.setStrokeColor(RGB(0xF5C249, alpha: 0.85).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()

                // Crisp central stylized golden lotus-star icon inside medallion
                ctx.saveGState()
                ctx.addPath(makeSparklePath(center: CGPoint(x: lx, y: ly), outerR: 26, innerR: 9.5))
                ctx.setFillColor(RGB(0xFFE799).cg)
                ctx.fillPath()
                ctx.restoreGState()
                ctx.restoreGState()

                // Subtle gold outer rim around lantern
                ctx.saveGState()
                ctx.addPath(lanternPath)
                ctx.setStrokeColor(RGB(0xF2BD4B, alpha: 0.55).cg)
                ctx.setLineWidth(2.6)
                ctx.strokePath()
                ctx.restoreGState()

                // Sculpted gold top & bottom lantern caps
                for capRect in [
                    CGRect(x: lx - 68, y: 590, width: 136, height: 26),
                    CGRect(x: lx - 68, y: 344, width: 136, height: 26),
                ] {
                    let capPath = CGPath(roundedRect: capRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: RGB(0x470306, alpha: 0.40).cg)
                    ctx.addPath(capPath)
                    ctx.setFillColor(RGB(0xE8B23A).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(capPath)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0x8A590E), RGB(0xFCE08A), RGB(0xD99E29), RGB(0x784C0A)],
                        start: CGPoint(x: capRect.minX, y: capRect.midY),
                        end: CGPoint(x: capRect.maxX, y: capRect.midY)
                    )
                    ctx.restoreGState()
                }
            }
        )
    }

    // MARK: - 6. Halloween

    private static func renderHalloween() -> CGImage {
        drawFolderShell(
            backTop: 0x452263,
            backBottom: 0x220E36,
            frontTop: 0x381D5B,
            frontMid: 0x201140,
            frontBottom: 0x100826,
            sheetTint: RGB(0xEBB976),
            sheetBorderTint: RGB(0x9E5920, alpha: 0.40),
            backRimAlpha: 0.30,
            frontHighlightAlpha: 0.34,
            frontBorderAlpha: 0.16,
            noiseSeed: 6001,
            backDetail: { ctx in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x8244BD, alpha: 0.30), RGB(0x8244BD, alpha: 0.0)],
                    center: CGPoint(x: 245, y: 822),
                    radius: 250
                )
            },
            frontArtwork: { ctx, _ in
                // Moody twilight stars
                let starCoords: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                    (164, 628, 3.2, 0.72), (242, 668, 2.5, 0.58), (336, 616, 2.8, 0.62),
                    (190, 520, 2.2, 0.48), (446, 650, 3.4, 0.70), (776, 646, 3.0, 0.66),
                    (856, 608, 2.6, 0.56), (812, 488, 2.4, 0.46), (294, 486, 2.0, 0.40),
                ]
                for (sx, sy, sr, sa) in starCoords {
                    fillCircle(ctx, center: CGPoint(x: sx, y: sy), radius: sr, color: RGB(0xF6EAFF, alpha: sa))
                }

                // Glowing golden full moon
                let moonCenter = CGPoint(x: 632, y: 548)
                let moonR: CGFloat = 104
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFE799, alpha: 0.46), RGB(0x8C4DD1, alpha: 0.18), RGB(0x100826, alpha: 0.0)],
                    center: moonCenter,
                    radius: 235
                )

                let moonRect = CGRect(x: moonCenter.x - moonR, y: moonCenter.y - moonR, width: moonR * 2, height: moonR * 2)
                ctx.saveGState()
                ctx.addEllipse(in: moonRect)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFF6C7), RGB(0xFAD26A), RGB(0xDE9E33)],
                    center: CGPoint(x: moonCenter.x - 24, y: moonCenter.y + 28),
                    radius: moonR * 1.45
                )
                // Soft painterly craters
                fillCircle(ctx, center: CGPoint(x: moonCenter.x + 34, y: moonCenter.y + 22), radius: 22, color: RGB(0xC98928, alpha: 0.22))
                fillCircle(ctx, center: CGPoint(x: moonCenter.x - 38, y: moonCenter.y - 20), radius: 17, color: RGB(0xC98928, alpha: 0.18))
                fillCircle(ctx, center: CGPoint(x: moonCenter.x + 12, y: moonCenter.y - 42), radius: 14, color: RGB(0xC98928, alpha: 0.20))
                fillCircle(ctx, center: CGPoint(x: moonCenter.x - 16, y: moonCenter.y + 52), radius: 10, color: RGB(0xC98928, alpha: 0.16))
                ctx.restoreGState()

                // Drifting twilight clouds
                func drawCloud(baseX: CGFloat, baseY: CGFloat, scale: CGFloat, color: RGB) {
                    ctx.saveGState()
                    ctx.setFillColor(color.cg)
                    let lobes: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                        (0, 0, 180, 42),
                        (26, 20, 74, 54),
                        (74, 24, 88, 62),
                        (126, 14, 54, 42),
                    ]
                    for (ox, oy, w, h) in lobes {
                        ctx.addEllipse(in: CGRect(x: baseX + ox * scale, y: baseY + oy * scale, width: w * scale, height: h * scale))
                    }
                    ctx.fillPath()
                    ctx.restoreGState()
                }
                // Cloud gently drifting across lower edge of moon
                drawCloud(baseX: 604, baseY: 446, scale: 1.15, color: RGB(0x3D2166, alpha: 0.80))
                // Lower atmospheric misty cloud band
                drawCloud(baseX: 120, baseY: 224, scale: 1.48, color: RGB(0x492670, alpha: 0.44))
                drawCloud(baseX: 552, baseY: 232, scale: 1.35, color: RGB(0x3B1D5C, alpha: 0.48))

                // Soft purple ground mist wash
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x5A2C82, alpha: 0.0), RGB(0x5A2C82, alpha: 0.34)],
                    start: CGPoint(x: 512, y: 310),
                    end: CGPoint(x: 512, y: folderBottom)
                )

                // Warm smiling geometric jack-o'-lantern
                let px: CGFloat = 468
                let py: CGFloat = 344

                // Soft warm candlelight glow radiating in front of pumpkin
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF9C29, alpha: 0.34), RGB(0xFF6600, alpha: 0.0)],
                    center: CGPoint(x: px, y: py + 12),
                    radius: 265
                )

                // Ground contact shadow
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: px - 178, y: 186, width: 356, height: 48))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x05020E, alpha: 0.72), RGB(0x05020E, alpha: 0.0)],
                    center: CGPoint(x: px, y: 210),
                    radius: 178
                )
                ctx.restoreGState()

                // Curved olive-green pumpkin stem
                let stem = CGMutablePath()
                stem.move(to: CGPoint(x: px - 22, y: py + 114))
                stem.addQuadCurve(to: CGPoint(x: px + 26, y: py + 186), control: CGPoint(x: px - 16, y: py + 170))
                stem.addLine(to: CGPoint(x: px + 44, y: py + 170))
                stem.addQuadCurve(to: CGPoint(x: px + 24, y: py + 112), control: CGPoint(x: px + 14, y: py + 146))
                stem.closeSubpath()
                ctx.saveGState()
                ctx.addPath(stem)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x6D8C39), RGB(0x3D5220), RGB(0x253312)],
                    start: CGPoint(x: px - 18, y: py + 186),
                    end: CGPoint(x: px + 44, y: py + 112)
                )
                ctx.restoreGState()

                // Layered ribbed pumpkin lobes (outer -> mid -> center)
                func drawLobe(rect: CGRect, topHex: UInt32, botHex: UInt32, shadow: Bool) {
                    let p = CGPath(ellipseIn: rect, transform: nil)
                    ctx.saveGState()
                    if shadow {
                        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 16, color: RGB(0x1C0600, alpha: 0.45).cg)
                    }
                    ctx.addPath(p)
                    ctx.setFillColor(RGB(topHex).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(topHex), RGB(botHex)],
                        start: CGPoint(x: rect.midX, y: rect.maxY),
                        end: CGPoint(x: rect.midX, y: rect.minY)
                    )
                    ctx.restoreGState()
                }
                // Back outer lobes
                drawLobe(rect: CGRect(x: px - 178, y: py - 126, width: 146, height: 248), topHex: 0xDE5810, botHex: 0x8F2D06, shadow: true)
                drawLobe(rect: CGRect(x: px + 32, y: py - 126, width: 146, height: 248), topHex: 0xDE5810, botHex: 0x8F2D06, shadow: true)
                // Mid ribs
                drawLobe(rect: CGRect(x: px - 134, y: py - 134, width: 146, height: 266), topHex: 0xF26E18, botHex: 0xB83D08, shadow: true)
                drawLobe(rect: CGRect(x: px - 12, y: py - 134, width: 146, height: 266), topHex: 0xF26E18, botHex: 0xB83D08, shadow: true)
                // Bright sunlit center rib
                drawLobe(rect: CGRect(x: px - 68, y: py - 138, width: 136, height: 274), topHex: 0xFF9429, botHex: 0xD44F0C, shadow: true)

                // Carved smiling geometric face filled with glowing golden candlelight
                func fillCarved(_ path: CGPath) {
                    ctx.saveGState()
                    ctx.addPath(path)
                    ctx.setStrokeColor(RGB(0x7A2404, alpha: 0.72).cg)
                    ctx.setLineWidth(6.0)
                    ctx.setLineJoin(.round)
                    ctx.strokePath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(path)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0xFFF6BE), RGB(0xFFC838), RGB(0xFF9414)],
                        start: CGPoint(x: px, y: py + 62),
                        end: CGPoint(x: px, y: py - 88)
                    )
                    ctx.restoreGState()
                }

                // Left triangular eye
                let leftEye = CGMutablePath()
                leftEye.move(to: CGPoint(x: px - 92, y: py + 12))
                leftEye.addLine(to: CGPoint(x: px - 30, y: py + 8))
                leftEye.addLine(to: CGPoint(x: px - 58, y: py + 68))
                leftEye.closeSubpath()
                fillCarved(leftEye)

                // Right triangular eye
                let rightEye = CGMutablePath()
                rightEye.move(to: CGPoint(x: px + 92, y: py + 12))
                rightEye.addLine(to: CGPoint(x: px + 30, y: py + 8))
                rightEye.addLine(to: CGPoint(x: px + 58, y: py + 68))
                rightEye.closeSubpath()
                fillCarved(rightEye)

                // Cute triangular nose
                let nose = CGMutablePath()
                nose.move(to: CGPoint(x: px - 18, y: py - 18))
                nose.addLine(to: CGPoint(x: px + 18, y: py - 18))
                nose.addLine(to: CGPoint(x: px, y: py + 12))
                nose.closeSubpath()
                fillCarved(nose)

                // Broad cheerful notched grin
                let mouth = CGMutablePath()
                mouth.move(to: CGPoint(x: px - 106, y: py - 26))
                mouth.addLine(to: CGPoint(x: px - 64, y: py - 46))
                mouth.addLine(to: CGPoint(x: px - 56, y: py - 28))
                mouth.addLine(to: CGPoint(x: px - 32, y: py - 34))
                mouth.addLine(to: CGPoint(x: px - 34, y: py - 52))
                mouth.addLine(to: CGPoint(x: px + 34, y: py - 52))
                mouth.addLine(to: CGPoint(x: px + 32, y: py - 34))
                mouth.addLine(to: CGPoint(x: px + 56, y: py - 28))
                mouth.addLine(to: CGPoint(x: px + 64, y: py - 46))
                mouth.addLine(to: CGPoint(x: px + 106, y: py - 26))
                mouth.addQuadCurve(to: CGPoint(x: px + 16, y: py - 92), control: CGPoint(x: px + 88, y: py - 90))
                mouth.addLine(to: CGPoint(x: px + 14, y: py - 74))
                mouth.addLine(to: CGPoint(x: px - 14, y: py - 74))
                mouth.addLine(to: CGPoint(x: px - 16, y: py - 92))
                mouth.addQuadCurve(to: CGPoint(x: px - 106, y: py - 26), control: CGPoint(x: px - 88, y: py - 90))
                mouth.closeSubpath()
                fillCarved(mouth)
            }
        )
    }

    // MARK: - 7. Harvest

    private static func renderHarvest() -> CGImage {
        drawFolderShell(
            backTop: 0xA64B22,
            backBottom: 0x6E2C12,
            frontTop: 0xCE682E,
            frontMid: 0xA1441D,
            frontBottom: 0x6E2912,
            sheetTint: RGB(0xF8EAD2),
            sheetBorderTint: RGB(0xC99848, alpha: 0.45),
            backRimAlpha: 0.34,
            frontHighlightAlpha: 0.40,
            frontBorderAlpha: 0.16,
            noiseSeed: 7001,
            backDetail: { ctx in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xF2A64B, alpha: 0.30), RGB(0xF2A64B, alpha: 0.0)],
                    center: CGPoint(x: 245, y: 822),
                    radius: 255
                )
            },
            frontArtwork: { ctx, _ in
                // Warm golden-hour sunlit glow
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xF7B85A, alpha: 0.38), RGB(0xA1441D, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 520),
                    radius: 400
                )

                // Autumn strata wave hills along bottom
                let wave1 = CGMutablePath()
                wave1.move(to: CGPoint(x: folderLeft, y: 312))
                wave1.addCurve(to: CGPoint(x: folderRight, y: 300), control1: CGPoint(x: 360, y: 356), control2: CGPoint(x: 680, y: 246))
                wave1.addLine(to: CGPoint(x: folderRight, y: folderBottom))
                wave1.addLine(to: CGPoint(x: folderLeft, y: folderBottom))
                wave1.closeSubpath()
                ctx.saveGState()
                ctx.addPath(wave1)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0xBA5A22), RGB(0x883513)], start: CGPoint(x: 512, y: 340), end: CGPoint(x: 512, y: 148))
                ctx.restoreGState()

                let wave2 = CGMutablePath()
                wave2.move(to: CGPoint(x: folderLeft, y: 214))
                wave2.addCurve(to: CGPoint(x: folderRight, y: 230), control1: CGPoint(x: 380, y: 184), control2: CGPoint(x: 660, y: 280))
                wave2.addLine(to: CGPoint(x: folderRight, y: folderBottom))
                wave2.addLine(to: CGPoint(x: folderLeft, y: folderBottom))
                wave2.closeSubpath()
                ctx.saveGState()
                ctx.addPath(wave2)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0x7D3014), RGB(0x521C0A)], start: CGPoint(x: 512, y: 250), end: CGPoint(x: 512, y: 148))
                ctx.restoreGState()

                // Delicate wheat-gold accent band spanning folder width
                let bandY: CGFloat = 240
                let bandH: CGFloat = 34
                let bandRect = CGRect(x: folderLeft, y: bandY, width: folderRight - folderLeft, height: bandH)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x3B1105, alpha: 0.35).cg)
                ctx.setFillColor(RGB(0xE8B44C).cg)
                ctx.fill(bandRect)
                ctx.restoreGState()

                ctx.saveGState()
                ctx.clip(to: bandRect)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xF5CE73), RGB(0xDFA23B), RGB(0xB87B1F)],
                    start: CGPoint(x: folderLeft, y: bandRect.maxY),
                    end: CGPoint(x: folderLeft, y: bandRect.minY)
                )
                // Woven wheat chevron motif inside accent band
                ctx.setStrokeColor(RGB(0x8C5214, alpha: 0.42).cg)
                ctx.setLineWidth(2.4)
                var x = folderLeft + 18
                while x < folderRight {
                    ctx.move(to: CGPoint(x: x, y: bandY + 8))
                    ctx.addLine(to: CGPoint(x: x + 12, y: bandY + bandH * 0.5))
                    ctx.addLine(to: CGPoint(x: x, y: bandY + bandH - 8))
                    x += 28
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Top and bottom crisp cream-gold hairlines on accent band
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xFFF0BE, alpha: 0.72).cg)
                ctx.setLineWidth(2.0)
                ctx.move(to: CGPoint(x: folderLeft, y: bandY + bandH))
                ctx.addLine(to: CGPoint(x: folderRight, y: bandY + bandH))
                ctx.move(to: CGPoint(x: folderLeft, y: bandY))
                ctx.addLine(to: CGPoint(x: folderRight, y: bandY))
                ctx.strokePath()
                ctx.restoreGState()

                // Flanking slender golden wheat-stalk sprigs behind maple leaf
                func drawWheatSprig(mirror: CGFloat) {
                    ctx.saveGState()
                    ctx.translateBy(x: 512, y: 360)
                    ctx.scaleBy(x: mirror, y: 1.0)
                    let stem = CGMutablePath()
                    stem.move(to: CGPoint(x: 8, y: -64))
                    stem.addQuadCurve(to: CGPoint(x: 196, y: 42), control: CGPoint(x: 120, y: -38))
                    ctx.addPath(stem)
                    ctx.setStrokeColor(RGB(0xF5C967, alpha: 0.80).cg)
                    ctx.setLineWidth(3.6)
                    ctx.setLineCap(.round)
                    ctx.strokePath()

                    let grains: [(CGFloat, CGFloat, CGFloat)] = [
                        (94, -22, 0.25), (126, -8, 0.42), (156, 12, 0.56), (184, 34, 0.70),
                        (104, -4, 1.05), (134, 14, 1.15), (164, 32, 1.24),
                    ]
                    for (gx, gy, ang) in grains {
                        ctx.saveGState()
                        ctx.translateBy(x: gx, y: gy)
                        ctx.rotate(by: ang)
                        ctx.addEllipse(in: CGRect(x: -14, y: -5.5, width: 28, height: 11))
                        ctx.setFillColor(RGB(0xFAD67C, alpha: 0.84).cg)
                        ctx.fillPath()
                        ctx.restoreGState()
                    }
                    ctx.restoreGState()
                }
                drawWheatSprig(mirror: -1)
                drawWheatSprig(mirror: 1)

                // Golden sugar maple-leaf emblem centered at (512, 502)
                let lx: CGFloat = 512
                let ly: CGFloat = 500
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFE08C, alpha: 0.34), RGB(0xFFE08C, alpha: 0.0)],
                    center: CGPoint(x: lx, y: ly + 12),
                    radius: 210
                )

                let rightHalf: [CGPoint] = [
                    CGPoint(x: 6, y: -146),
                    CGPoint(x: 6, y: -74),
                    CGPoint(x: 118, y: -62),
                    CGPoint(x: 100, y: -40),
                    CGPoint(x: 132, y: -16),
                    CGPoint(x: 56, y: -8),
                    CGPoint(x: 170, y: 44),
                    CGPoint(x: 140, y: 60),
                    CGPoint(x: 146, y: 92),
                    CGPoint(x: 92, y: 78),
                    CGPoint(x: 50, y: 62),
                    CGPoint(x: 78, y: 126),
                    CGPoint(x: 42, y: 118),
                    CGPoint(x: 0, y: 184),
                ]

                let leaf = CGMutablePath()
                leaf.move(to: CGPoint(x: lx - rightHalf[0].x, y: ly + rightHalf[0].y))
                for pt in rightHalf.dropFirst() {
                    leaf.addLine(to: CGPoint(x: lx - pt.x, y: ly + pt.y))
                }
                for pt in rightHalf.reversed().dropFirst() {
                    leaf.addLine(to: CGPoint(x: lx + pt.x, y: ly + pt.y))
                }
                leaf.closeSubpath()

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 20, color: RGB(0x3D1204, alpha: 0.42).cg)
                ctx.addPath(leaf)
                ctx.setFillColor(RGB(0xF5BE4F).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(leaf)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFE8A1), RGB(0xF2B23E), RGB(0xC9741A)],
                    start: CGPoint(x: lx - 80, y: ly + 184),
                    end: CGPoint(x: lx + 90, y: ly - 140)
                )
                // Delicate translucent center & radiating maple leaf veins
                ctx.setStrokeColor(RGB(0xFFF6D6, alpha: 0.56).cg)
                ctx.setLineWidth(3.0)
                ctx.setLineCap(.round)
                let origin = CGPoint(x: lx, y: ly - 64)
                let tips: [CGPoint] = [
                    CGPoint(x: lx, y: ly + 150),
                    CGPoint(x: lx - 122, y: ly + 56),
                    CGPoint(x: lx + 122, y: ly + 56),
                    CGPoint(x: lx - 92, y: ly - 44),
                    CGPoint(x: lx + 92, y: ly - 44),
                ]
                for tip in tips {
                    ctx.move(to: origin)
                    ctx.addLine(to: tip)
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Crisp rim around maple leaf
                ctx.saveGState()
                ctx.addPath(leaf)
                ctx.setStrokeColor(RGB(0xFFF2C2, alpha: 0.52).cg)
                ctx.setLineWidth(2.4)
                ctx.setLineJoin(.round)
                ctx.strokePath()
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 8. Hanami / Sakura

    private static func renderHanami() -> CGImage {
        drawFolderShell(
            backTop: 0xEDA3B8,
            backBottom: 0xD8829D,
            frontTop: 0xFFE8EE,
            frontMid: 0xF9CCD9,
            frontBottom: 0xF0B2C6,
            sheetTint: RGB(0xFFF9FA),
            sheetBorderTint: RGB(0xE8B7C6, alpha: 0.48),
            backRimAlpha: 0.56,
            backStrokeColor: RGB(0xA65D75, alpha: 0.24),
            frontHighlightAlpha: 0.68,
            frontBorderAlpha: 0.30,
            frontStrokeColor: RGB(0xA65D75, alpha: 0.24),
            noiseSeed: 8001,
            backDetail: { ctx in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFF5F8, alpha: 0.36), RGB(0xFFF5F8, alpha: 0.0)],
                    center: CGPoint(x: 245, y: 822),
                    radius: 230
                )
            },
            frontArtwork: { ctx, _ in
                // Luminous warm morning spring sky glow
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFBF7, alpha: 0.68), RGB(0xFFE8EE, alpha: 0.0)],
                    center: CGPoint(x: 740, y: 590),
                    radius: 420
                )

                // Soft misty spring cloud hill wash near bottom
                let mist = CGMutablePath()
                mist.move(to: CGPoint(x: folderLeft, y: 274))
                mist.addCurve(to: CGPoint(x: folderRight, y: 244), control1: CGPoint(x: 340, y: 318), control2: CGPoint(x: 680, y: 194))
                mist.addLine(to: CGPoint(x: folderRight, y: folderBottom))
                mist.addLine(to: CGPoint(x: folderLeft, y: folderBottom))
                mist.closeSubpath()
                ctx.saveGState()
                ctx.addPath(mist)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xE6A1B7, alpha: 0.24), RGB(0xD9849F, alpha: 0.34)],
                    start: CGPoint(x: 512, y: 290),
                    end: CGPoint(x: 512, y: folderBottom)
                )
                ctx.restoreGState()

                // Delicate dark plum curved sakura branch entering from left
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x70344A, alpha: 0.18).cg)
                let branch = CGMutablePath()
                branch.move(to: CGPoint(x: folderLeft - 8, y: 562))
                branch.addCurve(
                    to: CGPoint(x: 736, y: 500),
                    control1: CGPoint(x: 280, y: 534),
                    control2: CGPoint(x: 516, y: 632)
                )
                branch.addLine(to: CGPoint(x: 734, y: 492))
                branch.addCurve(
                    to: CGPoint(x: folderLeft - 8, y: 522),
                    control1: CGPoint(x: 510, y: 604),
                    control2: CGPoint(x: 280, y: 498)
                )
                branch.closeSubpath()

                // Upper twig 1
                branch.move(to: CGPoint(x: 344, y: 548))
                branch.addQuadCurve(to: CGPoint(x: 472, y: 646), control: CGPoint(x: 400, y: 616))
                branch.addQuadCurve(to: CGPoint(x: 364, y: 542), control: CGPoint(x: 408, y: 604))
                branch.closeSubpath()

                // Lower twig 2
                branch.move(to: CGPoint(x: 484, y: 554))
                branch.addQuadCurve(to: CGPoint(x: 618, y: 420), control: CGPoint(x: 556, y: 478))
                branch.addQuadCurve(to: CGPoint(x: 504, y: 554), control: CGPoint(x: 562, y: 494))
                branch.closeSubpath()

                // Upper-right twig 3
                branch.move(to: CGPoint(x: 590, y: 548))
                branch.addQuadCurve(to: CGPoint(x: 702, y: 634), control: CGPoint(x: 636, y: 612))
                branch.addQuadCurve(to: CGPoint(x: 608, y: 542), control: CGPoint(x: 644, y: 600))
                branch.closeSubpath()

                ctx.addPath(branch)
                ctx.setFillColor(RGB(0x472332).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Authentic notched five-petal sakura blossom helper
                func drawBlossom(center: CGPoint, radius: CGFloat, rotation: CGFloat, tint: UInt32 = 0xFFFFFF) {
                    ctx.saveGState()
                    ctx.translateBy(x: center.x, y: center.y)
                    ctx.rotate(by: rotation)
                    ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x8C4259, alpha: 0.22).cg)

                    for i in 0..<5 {
                        ctx.saveGState()
                        ctx.rotate(by: CGFloat(i) * (2 * .pi / 5))
                        let petal = CGMutablePath()
                        petal.move(to: CGPoint(x: 0, y: radius * 0.08))
                        petal.addCurve(
                            to: CGPoint(x: -radius * 0.22, y: radius * 0.96),
                            control1: CGPoint(x: -radius * 0.42, y: radius * 0.34),
                            control2: CGPoint(x: -radius * 0.46, y: radius * 0.80)
                        )
                        petal.addQuadCurve(
                            to: CGPoint(x: 0, y: radius * 0.80),
                            control: CGPoint(x: -radius * 0.08, y: radius * 0.94)
                        )
                        petal.addQuadCurve(
                            to: CGPoint(x: radius * 0.22, y: radius * 0.96),
                            control: CGPoint(x: radius * 0.08, y: radius * 0.94)
                        )
                        petal.addCurve(
                            to: CGPoint(x: 0, y: radius * 0.08),
                            control1: CGPoint(x: radius * 0.46, y: radius * 0.80),
                            control2: CGPoint(x: radius * 0.42, y: radius * 0.34)
                        )
                        petal.closeSubpath()

                        ctx.saveGState()
                        ctx.addPath(petal)
                        ctx.clip()
                        drawLinearGradient(
                            ctx,
                            colors: [RGB(tint), RGB(0xFFD9E5), RGB(0xED8DA9)],
                            start: CGPoint(x: 0, y: radius),
                            end: CGPoint(x: 0, y: radius * 0.08)
                        )
                        ctx.restoreGState()
                        ctx.restoreGState()
                    }

                    // Stamen filaments & golden pollen tips
                    ctx.setShadow(offset: .zero, blur: 0, color: nil)
                    fillCircle(ctx, center: .zero, radius: radius * 0.14, color: RGB(0xDE6489, alpha: 0.72))
                    for i in 0..<8 {
                        let a = CGFloat(i) * (.pi * 2 / 8) + 0.15
                        let len = radius * (i % 2 == 0 ? 0.34 : 0.26)
                        let tip = CGPoint(x: cos(a) * len, y: sin(a) * len)
                        ctx.move(to: .zero)
                        ctx.addLine(to: tip)
                        ctx.setStrokeColor(RGB(0xB84669, alpha: 0.65).cg)
                        ctx.setLineWidth(max(1.2, radius * 0.028))
                        ctx.strokePath()
                        fillCircle(ctx, center: tip, radius: max(1.8, radius * 0.052), color: RGB(0xF7CF68))
                    }
                    ctx.restoreGState()
                }

                // Small unopened rosebuds perched near twigs
                let buds: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                    (478, 650, 0.6, 13), (710, 636, -0.4, 12), (626, 412, -1.9, 13), (748, 496, -1.4, 14),
                ]
                for (bx, by, ba, br) in buds {
                    ctx.saveGState()
                    ctx.translateBy(x: bx, y: by)
                    ctx.rotate(by: ba)
                    ctx.addEllipse(in: CGRect(x: -br * 0.72, y: -br, width: br * 1.44, height: br * 2.0))
                    ctx.setFillColor(RGB(0xDE6F93).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Blossoms clustered along curved branch
                drawBlossom(center: CGPoint(x: 244, y: 534), radius: 52, rotation: 0.2)
                drawBlossom(center: CGPoint(x: 356, y: 556), radius: 64, rotation: -0.3)
                drawBlossom(center: CGPoint(x: 432, y: 616), radius: 44, rotation: 0.5)
                drawBlossom(center: CGPoint(x: 528, y: 554), radius: 68, rotation: 0.15)
                drawBlossom(center: CGPoint(x: 612, y: 558), radius: 48, rotation: -0.45)
                drawBlossom(center: CGPoint(x: 662, y: 604), radius: 38, rotation: 0.35)
                drawBlossom(center: CGPoint(x: 576, y: 462), radius: 46, rotation: 0.85)
                drawBlossom(center: CGPoint(x: 696, y: 500), radius: 56, rotation: -0.22)

                // Drifting single notched sakura petals floating gently across open sky
                func drawFloatingPetal(center: CGPoint, length: CGFloat, angle: CGFloat, alpha: CGFloat = 0.90) {
                    ctx.saveGState()
                    ctx.translateBy(x: center.x, y: center.y)
                    ctx.rotate(by: angle)
                    let p = CGMutablePath()
                    p.move(to: CGPoint(x: 0, y: -length * 0.5))
                    p.addCurve(
                        to: CGPoint(x: -length * 0.22, y: length * 0.48),
                        control1: CGPoint(x: -length * 0.42, y: -length * 0.14),
                        control2: CGPoint(x: -length * 0.44, y: length * 0.32)
                    )
                    p.addQuadCurve(to: CGPoint(x: 0, y: length * 0.32), control: CGPoint(x: -length * 0.08, y: length * 0.46))
                    p.addQuadCurve(to: CGPoint(x: length * 0.22, y: length * 0.48), control: CGPoint(x: length * 0.08, y: length * 0.46))
                    p.addCurve(
                        to: CGPoint(x: 0, y: -length * 0.5),
                        control1: CGPoint(x: length * 0.44, y: length * 0.32),
                        control2: CGPoint(x: length * 0.42, y: -length * 0.14)
                    )
                    p.closeSubpath()
                    ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 5, color: RGB(0x8C4259, alpha: 0.16).cg)
                    ctx.addPath(p)
                    ctx.setFillColor(RGB(0xFFF0F5, alpha: alpha).cg)
                    ctx.fillPath()
                    ctx.setShadow(offset: .zero, blur: 0, color: nil)
                    ctx.addPath(p)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0xFFFFFF, alpha: alpha), RGB(0xF5A4BC, alpha: alpha)],
                        start: CGPoint(x: 0, y: length * 0.5),
                        end: CGPoint(x: 0, y: -length * 0.5)
                    )
                    ctx.restoreGState()
                }

                let petals: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                    (202, 396, 30, 0.52), (318, 342, 36, -0.78), (434, 392, 28, 1.12),
                    (260, 248, 32, -0.35), (416, 266, 26, 0.85), (566, 328, 38, -0.60),
                    (674, 358, 30, 0.44), (776, 396, 34, -0.92), (724, 248, 28, 0.65),
                    (834, 282, 24, -0.30),
                ]
                for (px, py, pl, pa) in petals {
                    drawFloatingPetal(center: CGPoint(x: px, y: py), length: pl, angle: pa)
                }
            }
        )
    }

    // MARK: - 9. New Year

    private static func renderNewYear() -> CGImage {
        drawFolderShell(
            backTop: 0x2B2836,
            backBottom: 0x13121A,
            frontTop: 0x22202E,
            frontMid: 0x14131D,
            frontBottom: 0x090910,
            sheetTint: RGB(0xF2DBAC),
            sheetBorderTint: RGB(0xA6813B, alpha: 0.45),
            backRimAlpha: 0.36,
            frontHighlightAlpha: 0.44,
            frontBorderAlpha: 0.18,
            noiseSeed: 9001,
            backDetail: { ctx in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xE8C16E, alpha: 0.22), RGB(0xE8C16E, alpha: 0.0)],
                    center: CGPoint(x: 245, y: 822),
                    radius: 250
                )
            },
            frontArtwork: { ctx, _ in
                drawInsetBorder(ctx, inset: 24, cornerRadius: 38, color: RGB(0xF0CE82, alpha: 0.28), lineWidth: 2.0)

                func drawFirework(center: CGPoint, maxRadius: CGFloat, primaryHex: UInt32, tipHex: UInt32, rayCount: Int) {
                    drawRadialGradient(
                        ctx,
                        colors: [RGB(primaryHex, alpha: 0.42), RGB(primaryHex, alpha: 0.0)],
                        center: center,
                        radius: maxRadius * 1.15
                    )

                    // Outer long tapered starburst rays
                    for i in 0..<rayCount {
                        let angle = CGFloat(i) * (2 * .pi / CGFloat(rayCount))
                        let len = maxRadius * (i % 2 == 0 ? 1.0 : 0.72)
                        let w = maxRadius * (i % 2 == 0 ? 0.022 : 0.015)

                        ctx.saveGState()
                        ctx.translateBy(x: center.x, y: center.y)
                        ctx.rotate(by: angle)
                        let startR = maxRadius * 0.12
                        let ray = CGMutablePath()
                        ray.move(to: CGPoint(x: startR, y: -w * 0.4))
                        ray.addLine(to: CGPoint(x: len, y: -w * 0.75))
                        ray.addLine(to: CGPoint(x: len + w * 2.2, y: 0))
                        ray.addLine(to: CGPoint(x: len, y: w * 0.75))
                        ray.addLine(to: CGPoint(x: startR, y: w * 0.4))
                        ray.closeSubpath()

                        ctx.addPath(ray)
                        ctx.clip()
                        drawLinearGradient(
                            ctx,
                            colors: [RGB(primaryHex, alpha: 0.15), RGB(primaryHex, alpha: 0.92), RGB(tipHex)],
                            start: CGPoint(x: startR, y: 0),
                            end: CGPoint(x: len + w * 2.2, y: 0)
                        )
                        ctx.restoreGState()

                        // Glowing pearl spark at ray tip
                        let tipPt = CGPoint(x: center.x + cos(angle) * (len + maxRadius * 0.045), y: center.y + sin(angle) * (len + maxRadius * 0.045))
                        let pearlR = max(2.2, maxRadius * (i % 2 == 0 ? 0.026 : 0.018))
                        drawRadialGradient(
                            ctx,
                            colors: [RGB(tipHex, alpha: 0.65), RGB(primaryHex, alpha: 0.0)],
                            center: tipPt,
                            radius: pearlR * 3.0
                        )
                        fillCircle(ctx, center: tipPt, radius: pearlR, color: RGB(0xFFFDF2))
                    }

                    // Inner crisp needle rays rotated halfway
                    for i in 0..<(rayCount / 2) {
                        let angle = (CGFloat(i) + 0.5) * (2 * .pi / CGFloat(rayCount / 2))
                        let endPt = CGPoint(x: center.x + cos(angle) * maxRadius * 0.44, y: center.y + sin(angle) * maxRadius * 0.44)
                        ctx.saveGState()
                        ctx.setStrokeColor(RGB(0xFFF3C7, alpha: 0.85).cg)
                        ctx.setLineWidth(max(1.8, maxRadius * 0.014))
                        ctx.setLineCap(.round)
                        ctx.move(to: CGPoint(x: center.x + cos(angle) * maxRadius * 0.08, y: center.y + sin(angle) * maxRadius * 0.08))
                        ctx.addLine(to: endPt)
                        ctx.strokePath()
                        ctx.restoreGState()
                    }

                    // Central star flash core
                    ctx.saveGState()
                    ctx.addPath(makeSparklePath(center: center, outerR: maxRadius * 0.16, innerR: maxRadius * 0.036))
                    ctx.setFillColor(RGB(0xFFFDF2).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Hero champagne-gold starburst + supporting rose-gold & mini pearl bursts
                drawFirework(center: CGPoint(x: 540, y: 472), maxRadius: 214, primaryHex: 0xF5C85E, tipHex: 0xFFF4C4, rayCount: 20)
                drawFirework(center: CGPoint(x: 288, y: 318), maxRadius: 108, primaryHex: 0xE8B48A, tipHex: 0xFFF0E0, rayCount: 14)
                drawFirework(center: CGPoint(x: 780, y: 582), maxRadius: 62, primaryHex: 0xF7D98A, tipHex: 0xFFFFFF, rayCount: 12)

                // Glittering bokeh dots & fine champagne glints
                var seed: UInt64 = 9099
                for i in 0..<42 {
                    let gx = folderLeft + 52 + makeSeededValue(&seed) * (folderRight - folderLeft - 104)
                    let gy = folderBottom + 44 + makeSeededValue(&seed) * (folderFrontTop - folderBottom - 88)
                    let gr = 2.0 + makeSeededValue(&seed) * 5.2
                    let ga = 0.25 + makeSeededValue(&seed) * 0.65
                    let color = (i % 3 == 0) ? RGB(0xFFF7DB, alpha: ga) : RGB(0xF2C663, alpha: ga)
                    fillCircle(ctx, center: CGPoint(x: gx, y: gy), radius: gr, color: color)
                }

                let glints: [(CGFloat, CGFloat, CGFloat)] = [
                    (206, 560, 14), (796, 304, 16), (664, 240, 11), (366, 608, 12),
                ]
                for (gx, gy, gr) in glints {
                    ctx.saveGState()
                    ctx.addPath(makeSparklePath(center: CGPoint(x: gx, y: gy), outerR: gr, innerR: gr * 0.22))
                    ctx.setFillColor(RGB(0xFFF4CF, alpha: 0.90).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }
            }
        )
    }

    // MARK: - 10. Celebration

    private static func renderCelebration() -> CGImage {
        drawFolderShell(
            backTop: 0x562EC7,
            backBottom: 0x331682,
            frontTop: 0x4124A1,
            frontMid: 0x7D239E,
            frontBottom: 0xC92B7B,
            sheetTint: RGB(0xFFF0C4),
            sheetBorderTint: RGB(0xE8B44C, alpha: 0.48),
            backRimAlpha: 0.36,
            frontHighlightAlpha: 0.44,
            frontBorderAlpha: 0.18,
            noiseSeed: 10001,
            backDetail: { ctx in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x9C63FF, alpha: 0.32), RGB(0x9C63FF, alpha: 0.0)],
                    center: CGPoint(x: 245, y: 822),
                    radius: 250
                )
            },
            frontArtwork: { ctx, _ in
                // Diagonal joyful magenta-to-indigo highlight bloom behind party popper
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF70BA, alpha: 0.42), RGB(0x7D239E, alpha: 0.0)],
                    center: CGPoint(x: 540, y: 472),
                    radius: 360
                )
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFE07A, alpha: 0.28), RGB(0xFFE07A, alpha: 0.0)],
                    center: CGPoint(x: 492, y: 428),
                    radius: 205
                )

                // Crisp fluttering S-curved confetti ribbons
                func drawRibbon(p0: CGPoint, c1: CGPoint, c2: CGPoint, p1: CGPoint, width: CGFloat, color: RGB) {
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: RGB(0x1E0840, alpha: 0.32).cg)
                    ctx.setStrokeColor(color.cg)
                    ctx.setLineWidth(width)
                    ctx.setLineCap(.round)
                    ctx.move(to: p0)
                    ctx.addCurve(to: p1, control1: c1, control2: c2)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                drawRibbon(p0: CGPoint(x: 196, y: 584), c1: CGPoint(x: 236, y: 514), c2: CGPoint(x: 186, y: 446), p1: CGPoint(x: 254, y: 382), width: 13, color: RGB(0xFFD447))
                drawRibbon(p0: CGPoint(x: 262, y: 650), c1: CGPoint(x: 344, y: 626), c2: CGPoint(x: 316, y: 552), p1: CGPoint(x: 382, y: 534), width: 11, color: RGB(0x3EE0E6))
                drawRibbon(p0: CGPoint(x: 694, y: 652), c1: CGPoint(x: 646, y: 572), c2: CGPoint(x: 744, y: 518), p1: CGPoint(x: 716, y: 452), width: 13, color: RGB(0xFFD447))
                drawRibbon(p0: CGPoint(x: 786, y: 590), c1: CGPoint(x: 842, y: 526), c2: CGPoint(x: 774, y: 450), p1: CGPoint(x: 844, y: 378), width: 12, color: RGB(0x3EE0E6))
                drawRibbon(p0: CGPoint(x: 222, y: 274), c1: CGPoint(x: 296, y: 318), c2: CGPoint(x: 316, y: 220), p1: CGPoint(x: 392, y: 242), width: 12, color: RGB(0xFF6B99))
                drawRibbon(p0: CGPoint(x: 654, y: 256), c1: CGPoint(x: 714, y: 326), c2: CGPoint(x: 758, y: 226), p1: CGPoint(x: 822, y: 274), width: 13, color: RGB(0xFF943D))
                drawRibbon(p0: CGPoint(x: 564, y: 658), c1: CGPoint(x: 540, y: 596), c2: CGPoint(x: 616, y: 576), p1: CGPoint(x: 594, y: 526), width: 10, color: RGB(0xFFFFFF, alpha: 0.90))

                // Crisp fluttering confetti rectangles & sparkles
                let confetti: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, UInt32)] = [
                    (174, 480, 22, 11, 0.55, 0xFF6B99),
                    (312, 424, 18, 10, -0.45, 0xFFFFFF),
                    (278, 344, 24, 11, 0.85, 0xFF943D),
                    (164, 338, 18, 9, -0.62, 0x3EE0E6),
                    (468, 636, 22, 11, 0.32, 0xFFD447),
                    (662, 578, 20, 10, -0.78, 0xFF6B99),
                    (784, 484, 22, 11, 0.48, 0xFFFFFF),
                    (698, 356, 22, 10, -0.35, 0xFFD447),
                    (836, 332, 18, 10, 0.95, 0xFF6B99),
                    (592, 238, 22, 10, -0.42, 0x3EE0E6),
                    (426, 226, 20, 10, 0.60, 0xFFD447),
                    (346, 566, 16, 9, -0.25, 0xFF943D),
                ]
                for (cx, cy, w, h, ang, hex) in confetti {
                    ctx.saveGState()
                    ctx.translateBy(x: cx, y: cy)
                    ctx.rotate(by: ang)
                    let rectPath = CGPath(roundedRect: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), cornerWidth: 3, cornerHeight: 3, transform: nil)
                    ctx.addPath(rectPath)
                    ctx.setFillColor(RGB(hex).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Glowing party.popper.fill centerpiece
                drawSFSymbol(
                    ctx,
                    name: "party.popper.fill",
                    center: CGPoint(x: 492, y: 422),
                    size: 300,
                    weight: .semibold,
                    color: RGB(0xFFF8E6),
                    shadowColor: RGB(0x200742, alpha: 0.45),
                    shadowOffset: CGSize(width: 0, height: -10),
                    shadowBlur: 24,
                    highlightColor: RGB(0xFFD559, alpha: 0.72)
                )

                // Joyful crisp sparkle highlights
                let sparkles: [(CGFloat, CGFloat, CGFloat)] = [
                    (344, 488, 15), (656, 486, 17), (546, 268, 13), (228, 608, 11), (754, 622, 12),
                ]
                for (sx, sy, sr) in sparkles {
                    ctx.saveGState()
                    ctx.addPath(makeSparklePath(center: CGPoint(x: sx, y: sy), outerR: sr, innerR: sr * 0.24))
                    ctx.setFillColor(RGB(0xFFF5CC, alpha: 0.94).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }
            }
        )
    }
}
