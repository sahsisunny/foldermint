import AppKit
import CoreGraphics
import Foundation

enum HeroicPack {
    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packID = "pack-heroic"
        let category = "Heroic"
        let folderDir = resourcesDir.appendingPathComponent("IconPacks/Heroic")

        let specs: [(id: String, name: String, draw: () -> CGImage)] = [
            ("heroic-shield", "Valor Shield", renderValorShield),
            ("heroic-thunder", "Storm Surge", renderStormSurge),
            ("heroic-gamma", "Gamma Pulse", renderGammaPulse),
            ("heroic-portal", "Mystic Ring", renderMysticRing),
            ("heroic-crimson-web", "Crimson Lattice", renderCrimsonLattice),
            ("heroic-nova", "Cosmic Nova", renderCosmicNova),
            ("heroic-obsidian", "Night Sentinel", renderNightSentinel),
            ("heroic-prism", "Bifrost", renderBifrost),
            ("heroic-emerald", "Ranger Crest", renderRangerCrest),
            ("heroic-solar", "Solar Crest", renderSolarCrest),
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
                imagePath: "IconPacks/Heroic/\(item.id).png",
                isPaid: true
            )
            icons.append(spec)
            rendered.append((item.id, image))
            byID[item.id] = image
        }

        let coverImages = [
            byID["heroic-portal"],
            byID["heroic-thunder"],
            byID["heroic-shield"],
        ].compactMap { $0 }

        let cover = renderCover(
            bgTop: 0x0C1130,
            bgBottom: 0x040612,
            accentGlow: 0x2F52C8,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("heroic-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: "Heroic",
            description: "Ten bold, cinematic folders inspired by mythic palettes, geometric emblems, and cosmic energy.",
            coverImagePath: "IconPacks/Covers/heroic-cover.png",
            isPaid: true,
            sortOrder: 7
        )

        return PackOutput(pack: pack, icons: icons, rendered: rendered)
    }

    // MARK: - Shared Folder Layout & Helpers

    private static let center = CGPoint(x: 512, y: 432)
    private static let frontRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: folderFrontTop - folderBottom
    )
    private static let fullRect = CGRect(x: 0, y: 0, width: S, height: S)

    private static func makeHeroicFolder(
        backTop: RGB,
        backBottom: RGB,
        frontTop: RGB,
        frontBottom: RGB,
        insertColor: RGB? = nil,
        insertGlow: RGB? = nil,
        backRimAlpha: CGFloat = 0.24,
        frontTopHighlightAlpha: CGFloat = 0.42,
        frontBorderAlpha: CGFloat = 0.16,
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
        decorateBack?(ctx, back)
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: backRimAlpha)

        // Subtle peeking metallic/energy card between back and front flaps
        if let ic = insertColor {
            let sheetRect = CGRect(x: 122, y: folderFrontTop - 76, width: 780, height: 118)
            let sheetPath = CGPath(roundedRect: sheetRect, cornerWidth: 26, cornerHeight: 26, transform: nil)

            ctx.saveGState()
            if let glow = insertGlow {
                ctx.setShadow(offset: CGSize(width: 0, height: 8), blur: 20, color: glow.alpha(0.55).cg)
            } else {
                ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 10, color: RGB(0x000000, alpha: 0.35).cg)
            }
            ctx.addPath(sheetPath)
            ctx.setFillColor(ic.cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(sheetPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [ic.blended(with: RGB(0xFFFFFF), amount: 0.34), ic.blended(with: RGB(0x000000), amount: 0.25)],
                start: CGPoint(x: sheetRect.midX, y: sheetRect.maxY),
                end: CGPoint(x: sheetRect.midX, y: sheetRect.minY)
            )
            ctx.restoreGState()
        }

        // Front drop shadow & base plate
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [frontTop, frontBottom],
            start: CGPoint(x: 240, y: folderFrontTop),
            end: CGPoint(x: 780, y: folderBottom)
        )
        decorateFront(ctx, front)
        ctx.restoreGState()

        drawFrontLipHighlights(
            ctx,
            path: front,
            topHighlightAlpha: frontTopHighlightAlpha,
            borderAlpha: frontBorderAlpha
        )

        return ctx.makeImage()!
    }

    private static func drawBrushedMetalLines(
        _ ctx: CGContext,
        rect: CGRect,
        opacity: CGFloat = 0.08,
        seed: UInt64 = 101
    ) {
        ctx.saveGState()
        var s = seed &+ 0x9E3779B97F4A7C15
        var y = rect.minY
        while y < rect.maxY {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let bright = ((s >> 60) & 1) == 0
            let lineAlpha = opacity * (0.35 + CGFloat((s >> 52) & 0xFF) / 255.0 * 0.65)
            ctx.setStrokeColor(RGB(bright ? 0xFFFFFF : 0x000000, alpha: lineAlpha).cg)
            ctx.setLineWidth(1.0 + CGFloat((s >> 48) & 1) * 0.7)
            ctx.move(to: CGPoint(x: rect.minX, y: y))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
            ctx.strokePath()
            y += 2.6
        }
        ctx.restoreGState()
    }

    private static func drawConicBrushedSheen(
        _ ctx: CGContext,
        center: CGPoint,
        radius: CGFloat,
        alpha: CGFloat = 0.22
    ) {
        ctx.saveGState()
        ctx.setBlendMode(.screen)
        let wedges = 12
        for i in 0..<wedges {
            let start = CGFloat(i) * (.pi * 2 / CGFloat(wedges))
            let end = start + (.pi * 2 / CGFloat(wedges)) * 0.55
            let intensity = abs(cos(start * 2 - 0.65))
            if intensity < 0.2 { continue }
            let p = CGMutablePath()
            p.move(to: center)
            p.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
            p.closeSubpath()
            ctx.addPath(p)
            ctx.setFillColor(RGB(0xFFFFFF, alpha: alpha * intensity).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()
    }

    private static func drawPolygonPath(_ points: [CGPoint]) -> CGPath {
        let p = CGMutablePath()
        for (idx, pt) in points.enumerated() {
            if idx == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    private static func nextRand(_ state: inout UInt64) -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((state >> 40) & 0xFFFFFF) / CGFloat(0xFFFFFF)
    }

    private static func drawSeamBevel(
        _ ctx: CGContext,
        from: CGPoint,
        to: CGPoint,
        darkAlpha: CGFloat = 0.42,
        lightAlpha: CGFloat = 0.14,
        width: CGFloat = 2.5
    ) {
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setStrokeColor(RGB(0x000000, alpha: darkAlpha).cg)
        ctx.setLineWidth(width)
        ctx.move(to: from)
        ctx.addLine(to: to)
        ctx.strokePath()

        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: lightAlpha).cg)
        ctx.setLineWidth(width * 0.6)
        ctx.move(to: CGPoint(x: from.x, y: from.y - width * 0.85))
        ctx.addLine(to: CGPoint(x: to.x, y: to.y - width * 0.85))
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 1. Valor Shield

    private static func renderValorShield() -> CGImage {
        makeHeroicFolder(
            backTop: RGB(0x162849),
            backBottom: RGB(0x081021),
            frontTop: RGB(0x1E355E),
            frontBottom: RGB(0x0B1529),
            insertColor: RGB(0xB81D2B),
            insertGlow: RGB(0xD82F3E),
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.50,
            frontBorderAlpha: 0.22,
            decorateBack: { ctx, _ in
                drawBrushedMetalLines(ctx, rect: fullRect, opacity: 0.06, seed: 11)
            },
            decorateFront: { ctx, _ in
                // Brushed navy steel surface + dramatic crimson/silver rim pools
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x2F5292, alpha: 0.48), RGB(0x0B1529, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 500),
                    radius: 420
                )
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xD01D2E, alpha: 0.24), RGB(0xD01D2E, alpha: 0.0)],
                    center: center,
                    radius: 315
                )
                drawBrushedMetalLines(ctx, rect: frontRect, opacity: 0.09, seed: 101)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.045, seed: 103)

                // Subtle armor seam lines framing shield
                drawSeamBevel(ctx, from: CGPoint(x: folderLeft + 34, y: 432), to: CGPoint(x: 274, y: 432))
                drawSeamBevel(ctx, from: CGPoint(x: 750, y: 432), to: CGPoint(x: folderRight - 34, y: 432))

                // Outer contact shadow for concentric shield
                let outerR: CGFloat = 218
                let outerRect = CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 34, color: RGB(0x000000, alpha: 0.62).cg)
                ctx.addEllipse(in: outerRect)
                ctx.setFillColor(RGB(0x9E1220).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Concentric metallic rings: crimson, brushed silver, crimson, navy core
                let rings: [(r: CGFloat, top: RGB, mid: RGB, bottom: RGB)] = [
                    (218, RGB(0xEE2B3A), RGB(0xB81423), RGB(0x6E0913)),
                    (171, RGB(0xF6F9FC), RGB(0xB7C2D0), RGB(0x5E697A)),
                    (126, RGB(0xEC2938), RGB(0xB01322), RGB(0x650912)),
                    (85, RGB(0x2856A8), RGB(0x132E63), RGB(0x081530)),
                ]

                for ring in rings {
                    let rRect = CGRect(x: center.x - ring.r, y: center.y - ring.r, width: ring.r * 2, height: ring.r * 2)
                    ctx.saveGState()
                    ctx.addEllipse(in: rRect)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [ring.top, ring.mid, ring.bottom],
                        locations: [0.0, 0.52, 1.0],
                        start: CGPoint(x: center.x - ring.r * 0.6, y: center.y + ring.r),
                        end: CGPoint(x: center.x + ring.r * 0.6, y: center.y - ring.r)
                    )
                    drawConicBrushedSheen(ctx, center: center, radius: ring.r * 1.15, alpha: ring.r == 171 ? 0.34 : 0.20)
                    ctx.restoreGState()

                    // Crisp concentric milled groove between rings
                    ctx.saveGState()
                    ctx.addEllipse(in: rRect)
                    ctx.setStrokeColor(RGB(0x000000, alpha: 0.36).cg)
                    ctx.setLineWidth(3.0)
                    ctx.strokePath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addEllipse(in: rRect.insetBy(dx: 2.5, dy: 2.5))
                    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: ring.r == 171 ? 0.45 : 0.22).cg)
                    ctx.setLineWidth(1.8)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Brushed circular lathe grooves across the whole shield
                ctx.saveGState()
                ctx.addEllipse(in: outerRect)
                ctx.clip()
                var gr: CGFloat = 92
                while gr < outerR {
                    ctx.addEllipse(in: CGRect(x: center.x - gr, y: center.y - gr, width: gr * 2, height: gr * 2))
                    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.045).cg)
                    ctx.setLineWidth(1.1)
                    ctx.strokePath()
                    gr += 5.5
                }
                ctx.restoreGState()

                // Faceted 3D metallic center star using drawStarPath
                let starOuter: CGFloat = 75
                let starInner: CGFloat = 29.5
                let star = drawStarPath(center: center, outerRadius: starOuter, innerRadius: starInner, points: 5)

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x000000, alpha: 0.55).cg)
                ctx.addPath(star)
                ctx.setFillColor(RGB(0xDCE3EC).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Draw crisp faceted light/shadow halves on every star arm
                let step = CGFloat.pi / 5.0
                let startAngle = CGFloat.pi / 2.0
                for i in 0..<10 {
                    let a0 = startAngle + CGFloat(i) * step
                    let a1 = a0 + step
                    let r0 = i % 2 == 0 ? starOuter : starInner
                    let r1 = i % 2 == 0 ? starInner : starOuter
                    let p0 = CGPoint(x: center.x + cos(a0) * r0, y: center.y + sin(a0) * r0)
                    let p1 = CGPoint(x: center.x + cos(a1) * r1, y: center.y + sin(a1) * r1)
                    let facet = drawPolygonPath([center, p0, p1])
                    let isLit = (i % 2 == 0)
                    ctx.saveGState()
                    ctx.addPath(facet)
                    ctx.setFillColor((isLit ? RGB(0xFFFFFF) : RGB(0x7E8C9F)).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }
                ctx.saveGState()
                ctx.addPath(star)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.35).cg)
                ctx.setLineWidth(1.5)
                ctx.strokePath()
                ctx.restoreGState()

                // Upper-left specular dome crescent over shield
                ctx.saveGState()
                ctx.addEllipse(in: outerRect)
                ctx.clip()
                ctx.setBlendMode(.screen)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.34), RGB(0xFFFFFF, alpha: 0.0)],
                    center: CGPoint(x: center.x - 86, y: center.y + 110),
                    radius: 230
                )
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 2. Storm Surge

    private static func renderStormSurge() -> CGImage {
        makeHeroicFolder(
            backTop: RGB(0x2F3C4F),
            backBottom: RGB(0x111722),
            frontTop: RGB(0x313E52),
            frontBottom: RGB(0x0E131D),
            insertColor: RGB(0x32C5E8),
            insertGlow: RGB(0x00D8FF),
            backRimAlpha: 0.30,
            frontTopHighlightAlpha: 0.45,
            frontBorderAlpha: 0.22,
            decorateBack: { ctx, _ in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x00C8FF, alpha: 0.28), RGB(0x00C8FF, alpha: 0.0)],
                    center: CGPoint(x: 560, y: 720),
                    radius: 340
                )
                addSubtleNoise(ctx, rect: fullRect, opacity: 0.05, seed: 201)
            },
            decorateFront: { ctx, _ in
                // Brooding storm-cloud volumetric slate layers
                let clouds: [(CGPoint, CGFloat, RGB)] = [
                    (CGPoint(x: 240, y: 610), 320, RGB(0x526582, alpha: 0.30)),
                    (CGPoint(x: 780, y: 580), 340, RGB(0x43546E, alpha: 0.26)),
                    (CGPoint(x: 340, y: 270), 310, RGB(0x121A28, alpha: 0.48)),
                    (CGPoint(x: 720, y: 250), 290, RGB(0x101724, alpha: 0.50)),
                ]
                for (pt, rad, col) in clouds {
                    drawRadialGradient(ctx, colors: [col, col.alpha(0)], center: pt, radius: rad)
                }

                // Subtle diagonal storm rain streaks
                ctx.saveGState()
                var rng: UInt64 = 2077
                for _ in 0..<42 {
                    let x = folderLeft + nextRand(&rng) * (folderRight - folderLeft)
                    let y = folderBottom + nextRand(&rng) * (folderFrontTop - folderBottom)
                    let len = 45 + nextRand(&rng) * 95
                    ctx.setStrokeColor(RGB(0x9EE8FF, alpha: 0.04 + nextRand(&rng) * 0.06).cg)
                    ctx.setLineWidth(1.5)
                    ctx.move(to: CGPoint(x: x, y: y))
                    ctx.addLine(to: CGPoint(x: x - len * 0.28, y: y - len))
                    ctx.strokePath()
                }
                ctx.restoreGState()

                // Ambient electric bloom lighting the gunmetal behind the bolt
                ctx.saveGState()
                ctx.setBlendMode(.screen)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x00E5FF, alpha: 0.55), RGB(0x0088FF, alpha: 0.20), RGB(0x0055AA, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 440),
                    radius: 300
                )
                ctx.restoreGState()

                // Secondary subtle branching arcs tight to the main bolt
                let arcs: [[CGPoint]] = [
                    [CGPoint(x: 454, y: 492), CGPoint(x: 382, y: 525), CGPoint(x: 342, y: 500)],
                    [CGPoint(x: 560, y: 392), CGPoint(x: 642, y: 368), CGPoint(x: 676, y: 332)],
                    [CGPoint(x: 472, y: 318), CGPoint(x: 408, y: 280)],
                ]
                for arc in arcs {
                    let ap = CGMutablePath()
                    for (i, pt) in arc.enumerated() {
                        if i == 0 { ap.move(to: pt) } else { ap.addLine(to: pt) }
                    }
                    ctx.saveGState()
                    ctx.setBlendMode(.plusLighter)
                    ctx.setLineCap(.round)
                    ctx.setLineJoin(.round)
                    ctx.setShadow(offset: .zero, blur: 18, color: RGB(0x00D8FF, alpha: 0.95).cg)
                    ctx.addPath(ap)
                    ctx.setStrokeColor(RGB(0x70F0FF, alpha: 0.85).cg)
                    ctx.setLineWidth(5.5)
                    ctx.strokePath()
                    ctx.addPath(ap)
                    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.95).cg)
                    ctx.setLineWidth(2.0)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Crisp jagged vector lightning bolt
                let boltPoints: [CGPoint] = [
                    CGPoint(x: 568, y: 662),
                    CGPoint(x: 394, y: 458),
                    CGPoint(x: 494, y: 458),
                    CGPoint(x: 432, y: 204),
                    CGPoint(x: 636, y: 434),
                    CGPoint(x: 530, y: 434),
                ]
                let bolt = drawPolygonPath(boltPoints)

                // Outer electric cyan glow passes
                ctx.saveGState()
                ctx.setBlendMode(.plusLighter)
                ctx.setShadow(offset: .zero, blur: 52, color: RGB(0x00D2FF, alpha: 0.95).cg)
                ctx.addPath(bolt)
                ctx.setFillColor(RGB(0x00C8FF, alpha: 0.95).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 18, color: RGB(0x6AF3FF, alpha: 0.95).cg)
                ctx.addPath(bolt)
                ctx.setFillColor(RGB(0x66EEFF).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Inner icy-cyan to pure-white gradient core
                ctx.saveGState()
                ctx.addPath(bolt)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xC9F9FF), RGB(0x30DEFF)],
                    locations: [0.0, 0.55, 1.0],
                    start: CGPoint(x: 512, y: 662),
                    end: CGPoint(x: 512, y: 204)
                )
                ctx.restoreGState()

                // Faceted white ridge down the bolt spine for razor-sharp readability at 32px
                let coreRidge = drawPolygonPath([
                    CGPoint(x: 552, y: 634),
                    CGPoint(x: 432, y: 468),
                    CGPoint(x: 512, y: 468),
                    CGPoint(x: 454, y: 244),
                    CGPoint(x: 598, y: 422),
                    CGPoint(x: 510, y: 422),
                ])
                ctx.saveGState()
                ctx.addPath(coreRidge)
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.95).cg)
                ctx.fillPath()
                ctx.restoreGState()

                addSubtleNoise(ctx, rect: frontRect, opacity: 0.04, seed: 209)
            }
        )
    }

    // MARK: - 3. Gamma Pulse

    private static func renderGammaPulse() -> CGImage {
        makeHeroicFolder(
            backTop: RGB(0x1D241F),
            backBottom: RGB(0x0B0F0C),
            frontTop: RGB(0x202521),
            frontBottom: RGB(0x0A0D0B),
            insertColor: RGB(0x1FE864),
            insertGlow: RGB(0x2BFF73),
            backRimAlpha: 0.24,
            frontTopHighlightAlpha: 0.36,
            frontBorderAlpha: 0.22,
            decorateBack: { ctx, _ in
                drawCarbonWeave(ctx, rect: fullRect, cellSize: 16, opacity: 0.24)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x22FF6E, alpha: 0.30), RGB(0x22FF6E, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 720),
                    radius: 300
                )
            },
            decorateFront: { ctx, _ in
                // Dark charcoal carbon fiber texture
                drawCarbonWeave(ctx, rect: frontRect, cellSize: 16, opacity: 0.30)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.055, seed: 307)

                // Vivid emerald core aura beneath rings
                ctx.saveGState()
                ctx.setBlendMode(.screen)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x28FF72, alpha: 0.62), RGB(0x0AC94C, alpha: 0.28), RGB(0x043316, alpha: 0.0)],
                    center: center,
                    radius: 305
                )
                ctx.restoreGState()

                // Radiating segmented emerald energy rings
                let ringSpecs: [(r: CGFloat, width: CGFloat, alpha: CGFloat, arcs: [(CGFloat, CGFloat)])] = [
                    (96, 13.0, 0.96, [(0.15, 2.75), (3.30, 5.95)]),
                    (148, 10.5, 0.85, [(0.55, 2.25), (2.68, 4.95), (5.38, 6.20)]),
                    (202, 8.0, 0.68, [(-0.20, 1.45), (1.92, 3.62), (4.05, 5.45)]),
                ]
                for rs in ringSpecs {
                    for (startA, endA) in rs.arcs {
                        let p = CGMutablePath()
                        p.addArc(center: center, radius: rs.r, startAngle: startA, endAngle: endA, clockwise: false)
                        ctx.saveGState()
                        ctx.setBlendMode(.plusLighter)
                        ctx.setLineCap(.round)
                        ctx.setShadow(offset: .zero, blur: 22, color: RGB(0x18FF64, alpha: 0.90).cg)
                        ctx.addPath(p)
                        ctx.setStrokeColor(RGB(0x14EE5C, alpha: rs.alpha).cg)
                        ctx.setLineWidth(rs.width)
                        ctx.strokePath()

                        ctx.addPath(p)
                        ctx.setStrokeColor(RGB(0xC8FFDA, alpha: rs.alpha * 0.92).cg)
                        ctx.setLineWidth(rs.width * 0.34)
                        ctx.strokePath()
                        ctx.restoreGState()
                    }
                }

                // Split diagonal energy crack slashing across the armored carbon plate
                let crackCenter = drawPolygonPath([
                    CGPoint(x: 274, y: 200),
                    CGPoint(x: 392, y: 312),
                    CGPoint(x: 422, y: 368),
                    CGPoint(x: 492, y: 416),
                    CGPoint(x: 520, y: 468),
                    CGPoint(x: 616, y: 524),
                    CGPoint(x: 750, y: 666),
                    CGPoint(x: 632, y: 556),
                    CGPoint(x: 540, y: 492),
                    CGPoint(x: 500, y: 446),
                    CGPoint(x: 406, y: 382),
                    CGPoint(x: 368, y: 326),
                ])

                // Secondary jagged hairline fracture offshoots
                let branches: [[CGPoint]] = [
                    [CGPoint(x: 412, y: 358), CGPoint(x: 344, y: 412), CGPoint(x: 288, y: 420)],
                    [CGPoint(x: 536, y: 484), CGPoint(x: 610, y: 432), CGPoint(x: 678, y: 438)],
                    [CGPoint(x: 598, y: 516), CGPoint(x: 582, y: 604)],
                    [CGPoint(x: 444, y: 378), CGPoint(x: 454, y: 286)],
                ]

                // Dark charred fracture lip beneath glow for depth
                ctx.saveGState()
                ctx.addPath(crackCenter)
                ctx.setStrokeColor(RGB(0x000000, alpha: 0.78).cg)
                ctx.setLineWidth(14)
                ctx.setLineJoin(.round)
                ctx.strokePath()
                ctx.restoreGState()

                // Branching emerald glow fractures
                for branch in branches {
                    let bp = CGMutablePath()
                    for (i, pt) in branch.enumerated() {
                        if i == 0 { bp.move(to: pt) } else { bp.addLine(to: pt) }
                    }
                    ctx.saveGState()
                    ctx.setBlendMode(.plusLighter)
                    ctx.setLineCap(.round)
                    ctx.setLineJoin(.round)
                    ctx.setShadow(offset: .zero, blur: 16, color: RGB(0x22FF6E, alpha: 0.95).cg)
                    ctx.addPath(bp)
                    ctx.setStrokeColor(RGB(0x2BFF76, alpha: 0.92).cg)
                    ctx.setLineWidth(6.5)
                    ctx.strokePath()
                    ctx.addPath(bp)
                    ctx.setStrokeColor(RGB(0xE8FFF0, alpha: 0.95).cg)
                    ctx.setLineWidth(2.4)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Bright main split glow
                ctx.saveGState()
                ctx.setBlendMode(.plusLighter)
                ctx.setShadow(offset: .zero, blur: 40, color: RGB(0x1BFF68, alpha: 0.98).cg)
                ctx.addPath(crackCenter)
                ctx.setFillColor(RGB(0x2EFF77).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(crackCenter)
                ctx.setFillColor(RGB(0xEEFFF3).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Glowing emerald center burst dot
                ctx.saveGState()
                ctx.setBlendMode(.plusLighter)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.95), RGB(0x50FF8A, alpha: 0.55), RGB(0x00C848, alpha: 0.0)],
                    center: center,
                    radius: 82
                )
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 4. Mystic Ring

    private static func renderMysticRing() -> CGImage {
        makeHeroicFolder(
            backTop: RGB(0x361511),
            backBottom: RGB(0x130607),
            frontTop: RGB(0x2F120F),
            frontBottom: RGB(0x0F0506),
            insertColor: RGB(0xD98218),
            insertGlow: RGB(0xFF9C1A),
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.42,
            frontBorderAlpha: 0.22,
            decorateBack: { ctx, _ in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF7B00, alpha: 0.26), RGB(0xFF7B00, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 710),
                    radius: 310
                )
                addSubtleNoise(ctx, rect: fullRect, opacity: 0.05, seed: 401)
            },
            decorateFront: { ctx, _ in
                // Warm ember aura against obsidian-mahogany
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF6A00, alpha: 0.46), RGB(0x8C2300, alpha: 0.22), RGB(0x120506, alpha: 0.0)],
                    center: center,
                    radius: 325
                )
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.055, seed: 409)

                let ringR: CGFloat = 172

                // Dark mystic void inside the portal with faint cosmic embers
                let innerRect = CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2)
                ctx.saveGState()
                ctx.addEllipse(in: innerRect)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x1F0C18), RGB(0x0B050B), RGB(0x1C0806)],
                    center: CGPoint(x: center.x - 18, y: center.y + 22),
                    radius: ringR * 1.1
                )
                // Abstract concentric geometric starlight ticks inside void
                ctx.setStrokeColor(RGB(0xFFB347, alpha: 0.16).cg)
                ctx.setLineWidth(1.5)
                for rTick in [CGFloat(72), CGFloat(116)] {
                    ctx.addEllipse(in: CGRect(x: center.x - rTick, y: center.y - rTick, width: rTick * 2, height: rTick * 2))
                    ctx.strokePath()
                }
                var starRng: UInt64 = 4211
                for _ in 0..<26 {
                    let a = nextRand(&starRng) * .pi * 2
                    let d = nextRand(&starRng) * (ringR - 20)
                    let sx = center.x + cos(a) * d
                    let sy = center.y + sin(a) * d
                    let sr = 1.5 + nextRand(&starRng) * 2.8
                    ctx.addEllipse(in: CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2))
                    ctx.setFillColor(RGB(0xFFD98A, alpha: 0.25 + nextRand(&starRng) * 0.55).cg)
                    ctx.fillPath()
                }
                ctx.restoreGState()

                // Blazing orange outer fire bloom
                ctx.saveGState()
                ctx.setBlendMode(.plusLighter)
                ctx.setShadow(offset: .zero, blur: 48, color: RGB(0xFF5500, alpha: 0.95).cg)
                ctx.addEllipse(in: innerRect)
                ctx.setStrokeColor(RGB(0xFF6E00, alpha: 0.92).cg)
                ctx.setLineWidth(26)
                ctx.strokePath()
                ctx.restoreGState()

                // Crisp amber main ring body
                ctx.saveGState()
                ctx.setBlendMode(.plusLighter)
                ctx.addEllipse(in: innerRect)
                ctx.setStrokeColor(RGB(0xFFB020, alpha: 0.95).cg)
                ctx.setLineWidth(14)
                ctx.strokePath()

                // Spinning golden-white molten arcs around circumference
                for i in 0..<6 {
                    let start = CGFloat(i) * (.pi * 2 / 6) + 0.15
                    let span: CGFloat = 0.62
                    let arc = CGMutablePath()
                    arc.addArc(center: center, radius: ringR + (i % 2 == 0 ? 3 : -2), startAngle: start, endAngle: start + span, clockwise: false)
                    ctx.setLineCap(.round)
                    ctx.addPath(arc)
                    ctx.setStrokeColor(RGB(0xFFF3BA, alpha: 0.96).cg)
                    ctx.setLineWidth(i % 2 == 0 ? 6.5 : 4.5)
                    ctx.strokePath()
                }

                // Swirling tangential spark streaks + tiny orbital spark dots
                var rng: UInt64 = 4409
                for i in 0..<58 {
                    let angle = CGFloat(i) * (.pi * 2 / 58) + (nextRand(&rng) - 0.5) * 0.16
                    let radialOffset = (nextRand(&rng) - 0.25) * 56
                    let r = ringR + radialOffset
                    let sx = center.x + cos(angle) * r
                    let sy = center.y + sin(angle) * r
                    let tx = -sin(angle)
                    let ty = cos(angle)
                    let streakLen = 10 + nextRand(&rng) * 34
                    let width = 1.6 + nextRand(&rng) * 2.8
                    let bright = nextRand(&rng) > 0.45

                    if i % 3 != 0 {
                        ctx.setLineCap(.round)
                        ctx.setStrokeColor((bright ? RGB(0xFFE99A) : RGB(0xFF8314)).alpha(0.55 + nextRand(&rng) * 0.42).cg)
                        ctx.setLineWidth(width)
                        ctx.move(to: CGPoint(x: sx, y: sy))
                        ctx.addLine(to: CGPoint(x: sx + tx * streakLen + cos(angle) * 6, y: sy + ty * streakLen + sin(angle) * 6))
                        ctx.strokePath()
                    } else {
                        let dotR = 2.5 + nextRand(&rng) * 4.2
                        ctx.addEllipse(in: CGRect(x: sx - dotR, y: sy - dotR, width: dotR * 2, height: dotR * 2))
                        ctx.setFillColor((bright ? RGB(0xFFF6C7) : RGB(0xFF9C1A)).alpha(0.85).cg)
                        ctx.fillPath()
                    }
                }
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 5. Crimson Lattice

    private static func renderCrimsonLattice() -> CGImage {
        makeHeroicFolder(
            backTop: RGB(0xC91A2B),
            backBottom: RGB(0x0E2A6B),
            frontTop: RGB(0xDF1E2C),
            frontBottom: RGB(0x0E2E7A),
            insertColor: RGB(0x13388A),
            insertGlow: nil,
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.46,
            frontBorderAlpha: 0.20,
            decorateBack: { ctx, _ in
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xE02030), RGB(0x7B1540), RGB(0x0E2B70)],
                    locations: [0.0, 0.55, 1.0],
                    start: CGPoint(x: folderLeft, y: tabTopY),
                    end: CGPoint(x: folderRight, y: folderBottom)
                )
                drawTwillPattern(ctx, rect: fullRect, lineColor: RGB(0x000000, alpha: 0.14), spacing: 10, lineWidth: 2.0, seed: 501)
            },
            decorateFront: { ctx, _ in
                // Bold saturated scarlet-to-deep-blue diagonal gradient
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xF02430), RGB(0xB81832), RGB(0x2B246D), RGB(0x0D3286)],
                    locations: [0.0, 0.44, 0.72, 1.0],
                    start: CGPoint(x: folderLeft, y: folderFrontTop),
                    end: CGPoint(x: folderRight, y: folderBottom)
                )

                // Subtle diagonal specular gloss sheen
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.16), RGB(0xFFFFFF, alpha: 0.0)],
                    start: CGPoint(x: 240, y: 716),
                    end: CGPoint(x: 680, y: 260)
                )

                // Fine geometric athletic weave underneath lattice
                drawTwillPattern(ctx, rect: frontRect, lineColor: RGB(0x000000, alpha: 0.13), spacing: 9, lineWidth: 1.8, seed: 509)

                // Purely mathematical radial geometric web lattice
                let spokeCount = 12
                let maxRadius: CGFloat = 560
                let ringRadii: [CGFloat] = [56, 110, 174, 248, 332, 428]

                let lattice = CGMutablePath()
                // Radial spokes
                for i in 0..<spokeCount {
                    let a = CGFloat(i) * (.pi * 2 / CGFloat(spokeCount)) + (.pi / CGFloat(spokeCount)) * 0.5
                    lattice.move(to: center)
                    lattice.addLine(to: CGPoint(x: center.x + cos(a) * maxRadius, y: center.y + sin(a) * maxRadius))
                }
                // Scalloped inward-bowing concentric arcs
                for r in ringRadii {
                    for i in 0..<spokeCount {
                        let a0 = CGFloat(i) * (.pi * 2 / CGFloat(spokeCount)) + (.pi / CGFloat(spokeCount)) * 0.5
                        let a1 = a0 + (.pi * 2 / CGFloat(spokeCount))
                        let aMid = (a0 + a1) * 0.5
                        let p0 = CGPoint(x: center.x + cos(a0) * r, y: center.y + sin(a0) * r)
                        let p1 = CGPoint(x: center.x + cos(a1) * r, y: center.y + sin(a1) * r)
                        let ctrlR = r * 0.80
                        let ctrl = CGPoint(x: center.x + cos(aMid) * ctrlR, y: center.y + sin(aMid) * ctrlR)
                        lattice.move(to: p0)
                        lattice.addQuadCurve(to: p1, control: ctrl)
                    }
                }

                // Embossed shadow pass + crisp metallic silver-dark lattice pass + thin specular ridge
                ctx.saveGState()
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                ctx.addPath(lattice)
                ctx.setStrokeColor(RGB(0x0B0812, alpha: 0.56).cg)
                ctx.setLineWidth(8.5)
                ctx.strokePath()

                ctx.translateBy(x: 0, y: 1.8)
                ctx.addPath(lattice)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.28).cg)
                ctx.setLineWidth(2.6)
                ctx.strokePath()
                ctx.restoreGState()

                // Crisp dark-gloss center geometric hexagon node anchoring the lattice
                var hexPts: [CGPoint] = []
                for i in 0..<6 {
                    let a = CGFloat(i) * (.pi / 3.0) + (.pi / 6.0)
                    hexPts.append(CGPoint(x: center.x + cos(a) * 34, y: center.y + sin(a) * 34))
                }
                let hex = drawPolygonPath(hexPts)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x000000, alpha: 0.5).cg)
                ctx.addPath(hex)
                ctx.setFillColor(RGB(0x161426).cg)
                ctx.fillPath()
                ctx.addPath(hex)
                ctx.setStrokeColor(RGB(0xFF4757, alpha: 0.82).cg)
                ctx.setLineWidth(3.5)
                ctx.strokePath()
                ctx.restoreGState()

                // Tiny inner diamond glint inside center hex
                let core = drawPolygonPath([
                    CGPoint(x: center.x, y: center.y + 15),
                    CGPoint(x: center.x + 15, y: center.y),
                    CGPoint(x: center.x, y: center.y - 15),
                    CGPoint(x: center.x - 15, y: center.y),
                ])
                ctx.saveGState()
                ctx.addPath(core)
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.88).cg)
                ctx.fillPath()
                ctx.restoreGState()

                addSubtleNoise(ctx, rect: frontRect, opacity: 0.035, seed: 521)
            }
        )
    }

    // MARK: - 6. Cosmic Nova

    private static func renderCosmicNova() -> CGImage {
        makeHeroicFolder(
            backTop: RGB(0x122254),
            backBottom: RGB(0x060C22),
            frontTop: RGB(0x102052),
            frontBottom: RGB(0x050A1E),
            insertColor: RGB(0xC91C32),
            insertGlow: RGB(0xF7C948),
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.45,
            frontBorderAlpha: 0.22,
            decorateBack: { ctx, _ in
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x3B5FE0, alpha: 0.34), RGB(0x3B5FE0, alpha: 0.0)],
                    center: CGPoint(x: 680, y: 710),
                    radius: 340
                )
                addSubtleNoise(ctx, rect: fullRect, opacity: 0.04, seed: 601)
            },
            decorateFront: { ctx, _ in
                // Deep space indigo nebula & crisp starfield
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x2B4BA8, alpha: 0.46), RGB(0x0B1536, alpha: 0.0)],
                    center: CGPoint(x: 340, y: 540),
                    radius: 380
                )
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xD92840, alpha: 0.26), RGB(0xD92840, alpha: 0.0)],
                    center: CGPoint(x: 720, y: 310),
                    radius: 310
                )

                var rng: UInt64 = 6101
                for _ in 0..<72 {
                    let sx = folderLeft + nextRand(&rng) * (folderRight - folderLeft)
                    let sy = folderBottom + nextRand(&rng) * (folderFrontTop - folderBottom)
                    let sr = 1.0 + nextRand(&rng) * 2.4
                    let alpha = 0.25 + nextRand(&rng) * 0.65
                    ctx.addEllipse(in: CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2))
                    ctx.setFillColor(RGB(nextRand(&rng) > 0.78 ? 0xFFE39E : 0xDCE8FF, alpha: alpha).cg)
                    ctx.fillPath()
                }

                // Bold crimson & gold diagonal armor stripe
                ctx.saveGState()
                ctx.translateBy(x: center.x, y: center.y)
                ctx.rotate(by: 0.56)

                let stripeHalfH: CGFloat = 104
                let stripeW: CGFloat = 1280
                let crimsonRect = CGRect(x: -stripeW / 2, y: -stripeHalfH, width: stripeW, height: stripeHalfH * 2)

                ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 24, color: RGB(0x000000, alpha: 0.55).cg)
                ctx.setFillColor(RGB(0xB8182C).cg)
                ctx.fill(crimsonRect)
                ctx.setShadow(offset: .zero, blur: 0, color: nil)

                ctx.saveGState()
                ctx.clip(to: crimsonRect)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xE0263D), RGB(0xA81226), RGB(0x6E0A19)],
                    start: CGPoint(x: 0, y: stripeHalfH),
                    end: CGPoint(x: 0, y: -stripeHalfH)
                )
                ctx.restoreGState()

                // Gold pinstripe trim flanking crimson stripe
                for sign in [CGFloat(-1), CGFloat(1)] {
                    let trimRect = CGRect(x: -stripeW / 2, y: sign * stripeHalfH - 12, width: stripeW, height: 24)
                    ctx.saveGState()
                    ctx.clip(to: trimRect)
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0xFFF099), RGB(0xF0BA30), RGB(0x9E6B0C)],
                        start: CGPoint(x: -360, y: trimRect.maxY),
                        end: CGPoint(x: 360, y: trimRect.minY)
                    )
                    ctx.restoreGState()
                }
                ctx.restoreGState()

                // Glowing 8-point alternating-ray starburst
                let glowBloom = CGPoint(x: center.x, y: center.y)
                ctx.saveGState()
                ctx.setBlendMode(.plusLighter)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFF4BD, alpha: 0.85), RGB(0xFFAE28, alpha: 0.42), RGB(0xD91E36, alpha: 0.0)],
                    center: glowBloom,
                    radius: 235
                )
                ctx.restoreGState()

                let starburst = CGMutablePath()
                let totalPts = 16
                for i in 0..<totalPts {
                    let angle = CGFloat.pi / 2 + CGFloat(i) * (.pi / 8.0)
                    let r: CGFloat
                    if i % 4 == 0 {
                        r = 212 // cardinal long rays
                    } else if i % 2 == 0 {
                        r = 148 // diagonal secondary rays
                    } else {
                        r = 46  // inner crisp waist
                    }
                    let pt = CGPoint(x: center.x + cos(angle) * r, y: center.y + sin(angle) * r)
                    if i == 0 { starburst.move(to: pt) } else { starburst.addLine(to: pt) }
                }
                starburst.closeSubpath()

                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 28, color: RGB(0xFFC43D, alpha: 0.85).cg)
                ctx.addPath(starburst)
                ctx.setFillColor(RGB(0xFFD557).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(starburst)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xFFE78A), RGB(0xE09C1B)],
                    center: center,
                    radius: 210
                )
                ctx.restoreGState()

                // Crisp inner 8-point white-gold star core
                let innerStar = drawStarPath(center: center, outerRadius: 92, innerRadius: 34, points: 8)
                ctx.saveGState()
                ctx.addPath(innerStar)
                ctx.setFillColor(RGB(0xFFFBE0, alpha: 0.94).cg)
                ctx.fillPath()
                ctx.restoreGState()

                addSubtleNoise(ctx, rect: frontRect, opacity: 0.035, seed: 617)
            }
        )
    }

    // MARK: - 7. Night Sentinel

    private static func renderNightSentinel() -> CGImage {
        makeHeroicFolder(
            backTop: RGB(0x282C33),
            backBottom: RGB(0x101216),
            frontTop: RGB(0x24282E),
            frontBottom: RGB(0x0E1014),
            insertColor: RGB(0xC99A2E),
            insertGlow: nil,
            backRimAlpha: 0.22,
            frontTopHighlightAlpha: 0.34,
            frontBorderAlpha: 0.16,
            decorateBack: { ctx, _ in
                addSubtleNoise(ctx, rect: fullRect, opacity: 0.06, seed: 701)
            },
            decorateFront: { ctx, _ in
                // Matte stealth charcoal grain + angled tactical armor plates
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.065, seed: 709)
                drawSeamBevel(ctx, from: CGPoint(x: folderLeft + 46, y: 580), to: CGPoint(x: 290, y: 450), darkAlpha: 0.50, lightAlpha: 0.10, width: 3.0)
                drawSeamBevel(ctx, from: CGPoint(x: folderRight - 46, y: 580), to: CGPoint(x: 734, y: 450), darkAlpha: 0.50, lightAlpha: 0.10, width: 3.0)
                drawSeamBevel(ctx, from: CGPoint(x: folderLeft + 46, y: 268), to: CGPoint(x: 274, y: 392), darkAlpha: 0.48, lightAlpha: 0.08, width: 2.5)
                drawSeamBevel(ctx, from: CGPoint(x: folderRight - 46, y: 268), to: CGPoint(x: 750, y: 392), darkAlpha: 0.48, lightAlpha: 0.08, width: 2.5)

                // Dramatic soft spotlight cone sweeping down onto crest
                let cone = drawPolygonPath([
                    CGPoint(x: 416, y: folderFrontTop + 20),
                    CGPoint(x: 608, y: folderFrontTop + 20),
                    CGPoint(x: 848, y: folderBottom - 20),
                    CGPoint(x: 176, y: folderBottom - 20),
                ])
                ctx.saveGState()
                ctx.addPath(cone)
                ctx.clip()
                ctx.setBlendMode(.screen)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xF5E7B8, alpha: 0.24), RGB(0xDCD3BA, alpha: 0.12), RGB(0x000000, alpha: 0.0)],
                    locations: [0.0, 0.52, 1.0],
                    start: CGPoint(x: 512, y: folderFrontTop),
                    end: CGPoint(x: 512, y: folderBottom)
                )
                ctx.restoreGState()

                // Soft warm elliptical light pool behind the crest
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xF0C95A, alpha: 0.16), RGB(0x000000, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 446),
                    radius: 260
                )

                // Crisp beveled gold horizontal chevron crest (original geometric wings + apex)
                let upperChevron = drawPolygonPath([
                    CGPoint(x: 512, y: 516),
                    CGPoint(x: 760, y: 442),
                    CGPoint(x: 696, y: 392),
                    CGPoint(x: 512, y: 448),
                    CGPoint(x: 328, y: 392),
                    CGPoint(x: 264, y: 442),
                ])
                let lowerChevron = drawPolygonPath([
                    CGPoint(x: 512, y: 412),
                    CGPoint(x: 688, y: 360),
                    CGPoint(x: 632, y: 316),
                    CGPoint(x: 512, y: 352),
                    CGPoint(x: 392, y: 316),
                    CGPoint(x: 336, y: 360),
                ])
                let apexDiamond = drawPolygonPath([
                    CGPoint(x: 512, y: 562),
                    CGPoint(x: 546, y: 526),
                    CGPoint(x: 512, y: 492),
                    CGPoint(x: 478, y: 526),
                ])

                // Draw shadow + beveled gold fill for each chevron bar
                for (idx, path) in [upperChevron, lowerChevron, apexDiamond].enumerated() {
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 24, color: RGB(0x000000, alpha: 0.72).cg)
                    ctx.addPath(path)
                    ctx.setFillColor(RGB(0xC99824).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(path)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0xFFF0A6), RGB(0xDFAB2E), RGB(0x7D5710)],
                        locations: [0.0, 0.45, 1.0],
                        start: CGPoint(x: 512, y: idx == 2 ? 562 : 520),
                        end: CGPoint(x: 512, y: idx == 1 ? 316 : 392)
                    )
                    ctx.restoreGState()

                    // Split central bevel highlight (left lit champagne, right shaded bronze)
                    ctx.saveGState()
                    ctx.addPath(path)
                    ctx.clip()
                    ctx.setFillColor(RGB(0x2B1B04, alpha: 0.24).cg)
                    ctx.fill(CGRect(x: 512, y: 260, width: 320, height: 360))
                    ctx.setFillColor(RGB(0xFFF8D1, alpha: 0.22).cg)
                    ctx.fill(CGRect(x: 200, y: 260, width: 312, height: 360))
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(path)
                    ctx.setStrokeColor(RGB(0xFFE799, alpha: 0.58).cg)
                    ctx.setLineWidth(2.0)
                    ctx.strokePath()
                    ctx.restoreGState()
                }
            }
        )
    }

    // MARK: - 8. Bifrost

    private static func renderBifrost() -> CGImage {
        makeHeroicFolder(
            backTop: RGB(0x1D2030),
            backBottom: RGB(0x090A12),
            frontTop: RGB(0x1A1D2B),
            frontBottom: RGB(0x07080E),
            insertColor: RGB(0x4EE8FF),
            insertGlow: RGB(0x8870FF),
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.46,
            frontBorderAlpha: 0.22,
            decorateBack: { ctx, _ in
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFF3D77, alpha: 0.22), RGB(0x1AE0FF, alpha: 0.20), RGB(0x9A4CFF, alpha: 0.22)],
                    start: CGPoint(x: 160, y: 760),
                    end: CGPoint(x: 840, y: 720)
                )
                addSubtleNoise(ctx, rect: fullRect, opacity: 0.04, seed: 801)
            },
            decorateFront: { ctx, _ in
                // Deep obsidian base with faint opposing spectral reflections
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x1CC8FF, alpha: 0.18), RGB(0x000000, alpha: 0.0)],
                    center: CGPoint(x: 360, y: 540),
                    radius: 360
                )
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xB84AFF, alpha: 0.18), RGB(0x000000, alpha: 0.0)],
                    center: CGPoint(x: 680, y: 310),
                    radius: 340
                )

                // Diagonal luminous crystalline rainbow beam
                let spectrum: [UInt32] = [
                    0xFF2B56, // ruby
                    0xFF8418, // solar orange
                    0xFFE030, // gold
                    0x20E87C, // emerald
                    0x14D8FF, // cyan
                    0x3C6DFF, // cobalt
                    0x9E4BFF, // ultraviolet
                ]

                ctx.saveGState()
                ctx.translateBy(x: center.x, y: center.y)
                ctx.rotate(by: 0.58)

                let beamLen: CGFloat = 1320
                let totalBeamH: CGFloat = 182
                let bandH = totalBeamH / CGFloat(spectrum.count)

                // Soft prismatic outer bloom
                ctx.saveGState()
                ctx.setBlendMode(.plusLighter)
                for (i, hex) in spectrum.enumerated() {
                    let y = totalBeamH / 2 - CGFloat(i + 1) * bandH
                    ctx.setShadow(offset: .zero, blur: 40, color: RGB(hex, alpha: 0.72).cg)
                    ctx.setFillColor(RGB(hex, alpha: 0.85).cg)
                    ctx.fill(CGRect(x: -beamLen / 2, y: y, width: beamLen, height: bandH + 1.5))
                }
                ctx.restoreGState()

                // Crisp parallel spectral bands
                for (i, hex) in spectrum.enumerated() {
                    let y = totalBeamH / 2 - CGFloat(i + 1) * bandH
                    let bandRect = CGRect(x: -beamLen / 2, y: y, width: beamLen, height: bandH + 0.8)
                    ctx.saveGState()
                    ctx.clip(to: bandRect)
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(hex).blended(with: RGB(0xFFFFFF), amount: 0.30), RGB(hex), RGB(hex).blended(with: RGB(0x000000), amount: 0.16)],
                        start: CGPoint(x: 0, y: bandRect.maxY),
                        end: CGPoint(x: 0, y: bandRect.minY)
                    )
                    ctx.restoreGState()
                }

                // Translucent crystalline facets crisscrossing the beam for glass prism feel
                let facets: [([CGPoint], CGFloat)] = [
                    ([CGPoint(x: -360, y: 92), CGPoint(x: -140, y: 92), CGPoint(x: -240, y: -92)], 0.22),
                    ([CGPoint(x: -110, y: -92), CGPoint(x: 110, y: -92), CGPoint(x: -10, y: 92)], 0.18),
                    ([CGPoint(x: 130, y: 92), CGPoint(x: 360, y: 92), CGPoint(x: 220, y: -92)], 0.20),
                ]
                for (pts, alpha) in facets {
                    ctx.saveGState()
                    ctx.setBlendMode(.screen)
                    ctx.addPath(drawPolygonPath(pts))
                    ctx.setFillColor(RGB(0xFFFFFF, alpha: alpha).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Hot luminous white refraction seam down the center
                ctx.saveGState()
                ctx.setBlendMode(.plusLighter)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.0), RGB(0xFFFFFF, alpha: 0.72), RGB(0xFFFFFF, alpha: 0.0)],
                    start: CGPoint(x: 0, y: 34),
                    end: CGPoint(x: 0, y: -34)
                )
                ctx.restoreGState()

                ctx.restoreGState() // end beam rotation

                // Crisp central glass diamond prism node anchoring 32px silhouette
                let prism = drawPolygonPath([
                    CGPoint(x: center.x, y: center.y + 116),
                    CGPoint(x: center.x + 88, y: center.y),
                    CGPoint(x: center.x, y: center.y - 116),
                    CGPoint(x: center.x - 88, y: center.y),
                ])
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 24, color: RGB(0xFFFFFF, alpha: 0.55).cg)
                ctx.addPath(prism)
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.22).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Faceted crystalline inner cuts on diamond prism
                ctx.saveGState()
                ctx.addPath(prism)
                ctx.clip()
                let topLeftTri = drawPolygonPath([
                    CGPoint(x: center.x, y: center.y + 116),
                    CGPoint(x: center.x - 88, y: center.y),
                    center,
                ])
                let bottomRightTri = drawPolygonPath([
                    CGPoint(x: center.x, y: center.y - 116),
                    CGPoint(x: center.x + 88, y: center.y),
                    center,
                ])
                ctx.addPath(topLeftTri)
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.42).cg)
                ctx.fillPath()
                ctx.addPath(bottomRightTri)
                ctx.setFillColor(RGB(0x101424, alpha: 0.24).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(prism)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.88).cg)
                ctx.setLineWidth(4.5)
                ctx.strokePath()
                ctx.restoreGState()

                addSubtleNoise(ctx, rect: frontRect, opacity: 0.035, seed: 821)
            }
        )
    }

    // MARK: - 9. Ranger Crest

    private static func renderRangerCrest() -> CGImage {
        makeHeroicFolder(
            backTop: RGB(0x215B34),
            backBottom: RGB(0x0C2615),
            frontTop: RGB(0x236337),
            frontBottom: RGB(0x0D2C18),
            insertColor: RGB(0xC99F32),
            insertGlow: nil,
            backRimAlpha: 0.25,
            frontTopHighlightAlpha: 0.40,
            frontBorderAlpha: 0.16,
            decorateBack: { ctx, _ in
                drawPebbleLeatherTexture(ctx, rect: fullRect, opacity: 0.18, seed: 903)
            },
            decorateFront: { ctx, _ in
                // Rich matte forest green pebbled leather
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x2F7C47, alpha: 0.38), RGB(0x0C2815, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 510),
                    radius: 420
                )
                drawPebbleLeatherTexture(ctx, rect: frontRect, opacity: 0.24, seed: 901)

                // Tactile stitched saddle trim inset cleanly inside the front flap
                drawStitching(
                    ctx,
                    rect: frontRect.insetBy(dx: 34, dy: 34),
                    cornerRadius: 34,
                    color: RGB(0xD4A83A, alpha: 0.52),
                    lineWidth: 4.0,
                    dash: [14, 12]
                )

                // Clean beveled gold upward arrow chevron crest (double fletched chevron + diamond head)
                let upperArrow = drawPolygonPath([
                    CGPoint(x: 512, y: 634),
                    CGPoint(x: 682, y: 404),
                    CGPoint(x: 602, y: 374),
                    CGPoint(x: 512, y: 498),
                    CGPoint(x: 422, y: 374),
                    CGPoint(x: 342, y: 404),
                ])
                let lowerChevron = drawPolygonPath([
                    CGPoint(x: 512, y: 432),
                    CGPoint(x: 644, y: 266),
                    CGPoint(x: 576, y: 238),
                    CGPoint(x: 512, y: 320),
                    CGPoint(x: 448, y: 238),
                    CGPoint(x: 380, y: 266),
                ])

                for path in [upperArrow, lowerChevron] {
                    // Deep pressed contact shadow against forest leather
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x000000, alpha: 0.56).cg)
                    ctx.addPath(path)
                    ctx.setFillColor(RGB(0xD4A128).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    // Split gold metallic bevel (left lit champagne gold, right antique gold)
                    ctx.saveGState()
                    ctx.addPath(path)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0xFFF09F), RGB(0xE0AE2F), RGB(0x9E6F10)],
                        locations: [0.0, 0.5, 1.0],
                        start: CGPoint(x: 512, y: 634),
                        end: CGPoint(x: 512, y: 238)
                    )
                    ctx.setFillColor(RGB(0x3B2504, alpha: 0.28).cg)
                    ctx.fill(CGRect(x: 512, y: 200, width: 260, height: 480))
                    ctx.setFillColor(RGB(0xFFF9D4, alpha: 0.24).cg)
                    ctx.fill(CGRect(x: 260, y: 200, width: 252, height: 480))
                    ctx.restoreGState()

                    // Crisp specular edge stroke
                    ctx.saveGState()
                    ctx.addPath(path)
                    ctx.setStrokeColor(RGB(0xFFE799, alpha: 0.55).cg)
                    ctx.setLineWidth(2.2)
                    ctx.strokePath()
                    ctx.restoreGState()
                }
            }
        )
    }

    // MARK: - 10. Solar Crest

    private static func renderSolarCrest() -> CGImage {
        makeHeroicFolder(
            backTop: RGB(0x205CC7),
            backBottom: RGB(0x0C2A6E),
            frontTop: RGB(0x215FD1),
            frontBottom: RGB(0x0B286B),
            insertColor: RGB(0xD4202C),
            insertGlow: RGB(0xF5C438),
            backRimAlpha: 0.30,
            frontTopHighlightAlpha: 0.48,
            frontBorderAlpha: 0.20,
            decorateBack: { ctx, _ in
                drawTwillPattern(ctx, rect: fullRect, lineColor: RGB(0xFFFFFF, alpha: 0.05), spacing: 10, lineWidth: 1.8, seed: 1001)
            },
            decorateFront: { ctx, _ in
                // Royal cobalt heroic sheen + warm solar rim glow behind diamond
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x3C82FF, alpha: 0.45), RGB(0x0B286B, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 520),
                    radius: 410
                )
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFBF2E, alpha: 0.22), RGB(0xD91E2A, alpha: 0.0)],
                    center: center,
                    radius: 300
                )
                drawTwillPattern(ctx, rect: frontRect, lineColor: RGB(0xFFFFFF, alpha: 0.055), spacing: 9, lineWidth: 1.8, seed: 1007)

                // Bold original geometric diamond crest (no letters / zero trademarked shapes)
                let outerDiamond = drawPolygonPath([
                    CGPoint(x: 512, y: 632),
                    CGPoint(x: 716, y: 454),
                    CGPoint(x: 512, y: 222),
                    CGPoint(x: 308, y: 454),
                ])
                let crimsonDiamond = drawPolygonPath([
                    CGPoint(x: 512, y: 598),
                    CGPoint(x: 680, y: 452),
                    CGPoint(x: 512, y: 262),
                    CGPoint(x: 344, y: 452),
                ])

                // Contact shadow + metallic gold outer diamond frame
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 32, color: RGB(0x000000, alpha: 0.56).cg)
                ctx.addPath(outerDiamond)
                ctx.setFillColor(RGB(0xE8B42A).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(outerDiamond)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFF3A8), RGB(0xF5BE2E), RGB(0xB87E10)],
                    locations: [0.0, 0.50, 1.0],
                    start: CGPoint(x: 360, y: 632),
                    end: CGPoint(x: 664, y: 222)
                )
                ctx.restoreGState()

                // Recessed crimson inner face
                ctx.saveGState()
                ctx.addPath(crimsonDiamond)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xF02834), RGB(0xC21622), RGB(0x750A14)],
                    locations: [0.0, 0.52, 1.0],
                    start: CGPoint(x: 512, y: 598),
                    end: CGPoint(x: 512, y: 262)
                )
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF7B59, alpha: 0.34), RGB(0x000000, alpha: 0.0)],
                    center: CGPoint(x: 470, y: 500),
                    radius: 175
                )
                ctx.restoreGState()

                // Crisp dark bevel seam around crimson inner face
                ctx.saveGState()
                ctx.addPath(crimsonDiamond)
                ctx.setStrokeColor(RGB(0x4D060B, alpha: 0.55).cg)
                ctx.setLineWidth(4.5)
                ctx.strokePath()
                ctx.restoreGState()

                // Bold nested gold geometric solar emblem inside the crimson diamond
                let innerGoldDiamond = drawPolygonPath([
                    CGPoint(x: 512, y: 536),
                    CGPoint(x: 608, y: 452),
                    CGPoint(x: 512, y: 342),
                    CGPoint(x: 416, y: 452),
                ])
                let solarHorizon = drawPolygonPath([
                    CGPoint(x: 368, y: 468),
                    CGPoint(x: 656, y: 468),
                    CGPoint(x: 656, y: 438),
                    CGPoint(x: 368, y: 438),
                ])

                ctx.saveGState()
                ctx.addPath(crimsonDiamond)
                ctx.clip()

                // Gold horizontal solar bar
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x000000, alpha: 0.42).cg)
                ctx.addPath(solarHorizon)
                ctx.setFillColor(RGB(0xF5BE2E).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(solarHorizon)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFF3A8), RGB(0xE8AE22), RGB(0xA6720E)],
                    start: CGPoint(x: 512, y: 468),
                    end: CGPoint(x: 512, y: 438)
                )
                ctx.restoreGState()

                // Central faceted gold diamond jewel
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: RGB(0x000000, alpha: 0.45).cg)
                ctx.addPath(innerGoldDiamond)
                ctx.setFillColor(RGB(0xF5C232).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(innerGoldDiamond)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFF7C2), RGB(0xF5BE2E), RGB(0x9E6B0C)],
                    start: CGPoint(x: 450, y: 536),
                    end: CGPoint(x: 574, y: 342)
                )
                // Clean 4-quadrant geometric facets for unmistakable crest polish
                ctx.setFillColor(RGB(0x4D2F02, alpha: 0.24).cg)
                ctx.fill(CGRect(x: 512, y: 320, width: 120, height: 240))
                ctx.setFillColor(RGB(0xFFFBE0, alpha: 0.28).cg)
                ctx.fill(CGRect(x: 400, y: 452, width: 112, height: 100))
                ctx.restoreGState()

                ctx.restoreGState() // end crimson diamond clip

                // Crisp rim gleam along outer gold diamond
                ctx.saveGState()
                ctx.addPath(outerDiamond)
                ctx.setStrokeColor(RGB(0xFFF6C8, alpha: 0.72).cg)
                ctx.setLineWidth(2.6)
                ctx.strokePath()
                ctx.restoreGState()

                addSubtleNoise(ctx, rect: frontRect, opacity: 0.035, seed: 1021)
            }
        )
    }
}
