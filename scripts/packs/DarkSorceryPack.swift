import AppKit
import CoreGraphics
import Foundation

enum DarkSorceryPack {
    private static let packID = "pack-dark-sorcery"
    private static let categoryName = "Dark Sorcery"

    private struct IconDef {
        let id: String
        let name: String
        let render: () -> CGImage
    }

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let defs: [IconDef] = [
            IconDef(id: "sorcery-grimoire", name: "Grimoire", render: renderGrimoire),
            IconDef(id: "sorcery-potion", name: "Elixir", render: renderPotion),
            IconDef(id: "sorcery-crystal", name: "Void Crystal", render: renderCrystal),
            IconDef(id: "sorcery-eclipse", name: "Blood Eclipse", render: renderEclipse),
            IconDef(id: "sorcery-portal", name: "Rift", render: renderPortal),
            IconDef(id: "sorcery-lantern", name: "Soul Lantern", render: renderLantern),
            IconDef(id: "sorcery-mirror", name: "Scrying Glass", render: renderMirror),
            IconDef(id: "sorcery-feather", name: "Raven Quill", render: renderFeather),
            IconDef(id: "sorcery-altar", name: "Rune Circle", render: renderAltar),
            IconDef(id: "sorcery-ember", name: "Cinder", render: renderEmber),
        ]

        let iconDir = resourcesDir.appendingPathComponent("IconPacks/DarkSorcery")
        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for def in defs {
            let img = def.render()
            try savePNG(img, to: iconDir.appendingPathComponent("\(def.id).png"))
            specs.append(IconSpec(
                id: def.id,
                name: def.name,
                category: categoryName,
                packID: packID,
                imagePath: "IconPacks/DarkSorcery/\(def.id).png",
                isPaid: true
            ))
            rendered.append((def.id, img))
            byID[def.id] = img
        }

        let coverImages = [byID["sorcery-portal"], byID["sorcery-grimoire"], byID["sorcery-eclipse"]].compactMap { $0 }
        let cover = renderDarkSorceryCover(images: coverImages)
        try savePNG(cover, to: coversDir.appendingPathComponent("dark-sorcery-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: categoryName,
            description: "Ten atmospheric arcane folders featuring spellbooks, runes, potions, crystals, eclipses, and shadow mist.",
            coverImagePath: "IconPacks/Covers/dark-sorcery-cover.png",
            isPaid: true,
            sortOrder: 19
        )

        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Shared Geometry & Utility Helpers

    private static let frontRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: folderFrontTop - folderBottom
    )

    private struct RNG {
        var state: UInt64

        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state
        }

        mutating func unit() -> CGFloat {
            CGFloat(next() >> 40) / CGFloat(1 << 24)
        }

        mutating func range(_ lo: CGFloat, _ hi: CGFloat) -> CGFloat {
            lo + unit() * (hi - lo)
        }
    }

    private static func poly(_ points: [CGPoint], closed: Bool = true) -> CGPath {
        let p = CGMutablePath()
        guard let first = points.first else { return p }
        p.move(to: first)
        for pt in points.dropFirst() {
            p.addLine(to: pt)
        }
        if closed { p.closeSubpath() }
        return p
    }

    private static func drawFolderShell(
        _ ctx: CGContext,
        backColors: [RGB],
        frontColors: [RGB],
        rimAlpha: CGFloat = 0.24,
        frontTopGlow: RGB? = nil,
        frontTopGlowCenter: CGPoint = CGPoint(x: 512, y: 690),
        frontTopGlowRadius: CGFloat = 460,
        peekingSheets: Bool = true,
        sheetTint: RGB = RGB(0x221B2E),
        sheetEdgeGlow: RGB? = nil,
        frontDecor: (CGContext, CGPath) -> Void
    ) {
        drawAmbientFolderShadow(ctx)

        let back = folderBackPath()
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: backColors,
            start: CGPoint(x: 260, y: tabTopY),
            end: CGPoint(x: 780, y: folderBottom)
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.42)],
            center: CGPoint(x: 430, y: 650),
            radius: 620
        )
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: rimAlpha)

        // Inner pocket shadow band
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.56), RGB(0x000000, alpha: 0.0)],
            start: CGPoint(x: 512, y: folderFrontTop + 26),
            end: CGPoint(x: 512, y: folderFrontTop - 22)
        )
        ctx.restoreGState()

        if peekingSheets {
            let p1 = CGRect(x: 136, y: 600, width: 736, height: 158)
            ctx.saveGState()
            let sp1 = CGPath(roundedRect: p1, cornerWidth: 18, cornerHeight: 18, transform: nil)
            ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 10, color: RGB(0x000000, alpha: 0.45).cg)
            ctx.addPath(sp1)
            ctx.setFillColor(sheetTint.blended(with: RGB(0x000000), amount: 0.25).cg)
            ctx.fillPath()
            if let g = sheetEdgeGlow {
                ctx.addPath(sp1)
                ctx.setStrokeColor(g.alpha(0.32).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
            }
            ctx.restoreGState()

            let p2 = CGRect(x: 170, y: 606, width: 678, height: 138)
            ctx.saveGState()
            let sp2 = CGPath(roundedRect: p2, cornerWidth: 16, cornerHeight: 16, transform: nil)
            ctx.addPath(sp2)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [sheetTint.blended(with: RGB(0xFFFFFF), amount: 0.08), sheetTint],
                start: CGPoint(x: p2.midX, y: p2.maxY),
                end: CGPoint(x: p2.midX, y: p2.minY)
            )
            ctx.restoreGState()
            if let g = sheetEdgeGlow {
                ctx.saveGState()
                ctx.addPath(sp2)
                ctx.setStrokeColor(g.alpha(0.24).cg)
                ctx.setLineWidth(1.6)
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        let front = folderFrontPath()
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        drawLinearGradient(
            ctx,
            colors: frontColors,
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )

        if let glow = frontTopGlow {
            drawRadialGradient(
                ctx,
                colors: [glow, glow.alpha(0.0)],
                center: frontTopGlowCenter,
                radius: frontTopGlowRadius
            )
        }

        frontDecor(ctx, front)

        // Subtle vignette for moody depth
        drawRadialGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.34)],
            center: CGPoint(x: 512, y: 460),
            radius: 540
        )

        ctx.restoreGState()
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: rimAlpha, borderAlpha: rimAlpha * 0.55)
    }

    private static func drawGlowStroke(
        _ ctx: CGContext,
        path: CGPath,
        color: RGB,
        outerWidth: CGFloat,
        midWidth: CGFloat,
        coreWidth: CGFloat,
        outerAlpha: CGFloat = 0.22,
        midAlpha: CGFloat = 0.55,
        coreColor: RGB? = nil
    ) {
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        ctx.addPath(path)
        ctx.setStrokeColor(color.alpha(outerAlpha).cg)
        ctx.setLineWidth(outerWidth)
        ctx.strokePath()

        ctx.addPath(path)
        ctx.setStrokeColor(color.alpha(midAlpha).cg)
        ctx.setLineWidth(midWidth)
        ctx.strokePath()

        ctx.addPath(path)
        ctx.setStrokeColor((coreColor ?? color.blended(with: RGB(0xFFFFFF), amount: 0.65)).cg)
        ctx.setLineWidth(coreWidth)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawStardust(_ ctx: CGContext, rect: CGRect, count: Int, seed: UInt64, color: RGB, secondary: RGB? = nil) {
        var rng = RNG(state: seed)
        ctx.saveGState()
        for _ in 0..<count {
            let x = rng.range(rect.minX, rect.maxX)
            let y = rng.range(rect.minY, rect.maxY)
            let r = rng.range(1.2, 4.0)
            let a = rng.range(0.20, 0.85)
            let c = (secondary != nil && rng.unit() > 0.65) ? secondary! : color
            drawRadialGradient(
                ctx,
                colors: [c.alpha(a), c.alpha(0.0)],
                center: CGPoint(x: x, y: y),
                radius: r * 3.0
            )
            ctx.addEllipse(in: CGRect(x: x - r * 0.55, y: y - r * 0.55, width: r * 1.1, height: r * 1.1))
            ctx.setFillColor(RGB(0xFFFFFF, alpha: min(1.0, a * 0.9)).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()
    }

    private static func drawFourPointStar(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: RGB, alpha: CGFloat = 0.9) {
        let p = CGMutablePath()
        let inner = radius * 0.16
        for i in 0..<8 {
            let angle = CGFloat(i) * CGFloat.pi / 4.0
            let r = (i % 2 == 0) ? radius : inner
            let pt = CGPoint(x: center.x + cos(angle) * r, y: center.y + sin(angle) * r)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        ctx.saveGState()
        drawRadialGradient(
            ctx,
            colors: [color.alpha(alpha * 0.45), color.alpha(0.0)],
            center: center,
            radius: radius * 1.4
        )
        ctx.addPath(p)
        ctx.setFillColor(RGB(0xFFFFFF, alpha: alpha).cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawMistWisp(_ ctx: CGContext, center: CGPoint, width: CGFloat, height: CGFloat, color: RGB, alpha: CGFloat, rotation: CGFloat = 0) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: rotation)
        ctx.scaleBy(x: 1.0, y: height / max(1.0, width))
        drawRadialGradient(
            ctx,
            colors: [color.alpha(alpha), color.alpha(alpha * 0.35), color.alpha(0.0)],
            center: .zero,
            radius: width * 0.5
        )
        ctx.restoreGState()
    }

    // MARK: - 1. Grimoire (Oxblood/obsidian leather tome + brass corner clasps & glowing sigil)

    private static func renderGrimoire() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x311119), RGB(0x18070B)],
            frontColors: [RGB(0x471722), RGB(0x2B0C14), RGB(0x160509)],
            rimAlpha: 0.24,
            frontTopGlow: RGB(0xA63547, alpha: 0.24),
            frontTopGlowCenter: CGPoint(x: 512, y: 690),
            frontTopGlowRadius: 440,
            peekingSheets: true,
            sheetTint: RGB(0xCDB894),
            sheetEdgeGlow: RGB(0xE8C882)
        ) { ctx, _ in
            // Aged leather pebble texture
            drawPebbleLeatherTexture(ctx, rect: frontRect, opacity: 0.26, seed: 1901)

            // Recessed leather spine band on the left
            let spineRect = CGRect(x: folderLeft, y: folderBottom, width: 108, height: frontRect.height)
            drawLinearGradient(
                ctx,
                colors: [RGB(0x120408, alpha: 0.65), RGB(0x4E1B27, alpha: 0.30), RGB(0x100306, alpha: 0.55)],
                start: CGPoint(x: spineRect.minX, y: spineRect.midY),
                end: CGPoint(x: spineRect.maxX, y: spineRect.midY)
            )
            // Raised leather spine cords
            for cordY in [CGFloat(265), 375, 490, 600] {
                let cord = CGRect(x: folderLeft + 4, y: cordY - 11, width: 96, height: 22)
                let cp = CGPath(roundedRect: cord, cornerWidth: 8, cornerHeight: 8, transform: nil)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 6, color: RGB(0x000000, alpha: 0.62).cg)
                ctx.addPath(cp)
                ctx.setFillColor(RGB(0x2F0D15).cg)
                ctx.fillPath()
                ctx.restoreGState()
                ctx.saveGState()
                ctx.addPath(cp)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x7C2D3D, alpha: 0.6), RGB(0x20070D, alpha: 0.4)],
                    start: CGPoint(x: cord.midX, y: cord.maxY),
                    end: CGPoint(x: cord.midX, y: cord.minY)
                )
                ctx.restoreGState()
                // Gold leaf cord trim
                ctx.setStrokeColor(RGB(0xC99B49, alpha: 0.55).cg)
                ctx.setLineWidth(2.0)
                ctx.move(to: CGPoint(x: folderLeft + 10, y: cordY + 12))
                ctx.addLine(to: CGPoint(x: folderLeft + 94, y: cordY + 12))
                ctx.move(to: CGPoint(x: folderLeft + 10, y: cordY - 12))
                ctx.addLine(to: CGPoint(x: folderLeft + 94, y: cordY - 12))
                ctx.strokePath()
            }
            // Spine hinge groove
            ctx.setStrokeColor(RGB(0x0B0204, alpha: 0.78).cg)
            ctx.setLineWidth(5)
            ctx.move(to: CGPoint(x: folderLeft + 108, y: folderBottom))
            ctx.addLine(to: CGPoint(x: folderLeft + 108, y: folderFrontTop))
            ctx.strokePath()
            ctx.setStrokeColor(RGB(0x9C4454, alpha: 0.28).cg)
            ctx.setLineWidth(2)
            ctx.move(to: CGPoint(x: folderLeft + 112, y: folderBottom))
            ctx.addLine(to: CGPoint(x: folderLeft + 112, y: folderFrontTop))
            ctx.strokePath()

            // Debossed cover frame & antique gold stitching
            let frameRect = CGRect(x: 222, y: 192, width: 678, height: 480)
            let framePath = CGPath(roundedRect: frameRect, cornerWidth: 26, cornerHeight: 26, transform: nil)
            ctx.saveGState()
            ctx.addPath(framePath)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.55).cg)
            ctx.setLineWidth(8)
            ctx.strokePath()
            ctx.addPath(framePath)
            ctx.setStrokeColor(RGB(0xC99642, alpha: 0.62).cg)
            ctx.setLineWidth(2.6)
            ctx.strokePath()
            ctx.restoreGState()
            drawStitching(ctx, rect: frameRect.insetBy(dx: 16, dy: 16), cornerRadius: 18, color: RGB(0xB8873D, alpha: 0.65), lineWidth: 3.0, dash: [10, 9])

            // Ornate antique brass corner clasps
            let corners: [(CGPoint, CGFloat, CGFloat)] = [
                (CGPoint(x: folderRight - 14, y: folderFrontTop - 14), -1, -1),
                (CGPoint(x: folderRight - 14, y: folderBottom + 14), -1, 1),
                (CGPoint(x: 204, y: folderFrontTop - 14), 1, -1),
                (CGPoint(x: 204, y: folderBottom + 14), 1, 1),
            ]
            for (pt, sx, sy) in corners {
                let cp = poly([
                    pt,
                    CGPoint(x: pt.x + sx * 124, y: pt.y),
                    CGPoint(x: pt.x + sx * 102, y: pt.y + sy * 28),
                    CGPoint(x: pt.x + sx * 52, y: pt.y + sy * 52),
                    CGPoint(x: pt.x + sx * 28, y: pt.y + sy * 102),
                    CGPoint(x: pt.x, y: pt.y + sy * 124),
                ])
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x000000, alpha: 0.65).cg)
                ctx.addPath(cp)
                ctx.setFillColor(RGB(0xA4742E).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(cp)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xF5D280), RGB(0xB68032), RGB(0x5E3E12)],
                    start: CGPoint(x: pt.x + sx * 12, y: pt.y + sy * 12),
                    end: CGPoint(x: pt.x + sx * 110, y: pt.y + sy * 110)
                )
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(cp)
                ctx.setStrokeColor(RGB(0xFFE5A1, alpha: 0.48).cg)
                ctx.setLineWidth(1.8)
                ctx.strokePath()
                ctx.restoreGState()

                drawMetallicRivet(ctx, center: CGPoint(x: pt.x + sx * 24, y: pt.y + sy * 24), radius: 8.5, baseColor: 0xD2A04E)
                drawMetallicRivet(ctx, center: CGPoint(x: pt.x + sx * 86, y: pt.y + sy * 16), radius: 6.5, baseColor: 0xC4903E)
                drawMetallicRivet(ctx, center: CGPoint(x: pt.x + sx * 16, y: pt.y + sy * 86), radius: 6.5, baseColor: 0xC4903E)
            }

            // Center clasp strap on the right edge
            let strapRect = CGRect(x: folderRight - 142, y: 394, width: 146, height: 76)
            let sp = CGPath(roundedRect: strapRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: -4, height: -4), blur: 10, color: RGB(0x000000, alpha: 0.65).cg)
            ctx.addPath(sp)
            ctx.setFillColor(RGB(0x2F0D15).cg)
            ctx.fillPath()
            ctx.restoreGState()
            let buckle = CGRect(x: folderRight - 148, y: 400, width: 48, height: 64)
            let bp = CGPath(roundedRect: buckle, cornerWidth: 10, cornerHeight: 10, transform: nil)
            ctx.saveGState()
            ctx.addPath(bp)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xF6D482), RGB(0x9C6B24)], start: CGPoint(x: buckle.minX, y: buckle.maxY), end: CGPoint(x: buckle.maxX, y: buckle.minY))
            ctx.restoreGState()
            ctx.addEllipse(in: CGRect(x: buckle.midX - 10, y: buckle.midY - 10, width: 20, height: 20))
            ctx.setFillColor(RGB(0xFF4F5E).cg)
            ctx.fillPath()
            ctx.addEllipse(in: CGRect(x: buckle.midX - 4, y: buckle.midY - 2, width: 6, height: 6))
            ctx.setFillColor(RGB(0xFFE5DF, alpha: 0.85).cg)
            ctx.fillPath()

            // Glowing arcane sigil centered in the cover frame
            let sc = CGPoint(x: 560, y: 432)
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFF3E61, alpha: 0.42), RGB(0xC95C2E, alpha: 0.16), RGB(0x000000, alpha: 0.0)],
                center: sc,
                radius: 196
            )

            // Outer arcane rings
            let rOuter = CGMutablePath()
            rOuter.addEllipse(in: CGRect(x: sc.x - 134, y: sc.y - 134, width: 268, height: 268))
            drawGlowStroke(ctx, path: rOuter, color: RGB(0xF5B74C), outerWidth: 12, midWidth: 5.5, coreWidth: 2.2, outerAlpha: 0.24, midAlpha: 0.65, coreColor: RGB(0xFFEEC2))

            let rInner = CGMutablePath()
            rInner.addEllipse(in: CGRect(x: sc.x - 112, y: sc.y - 112, width: 224, height: 224))
            ctx.saveGState()
            ctx.addPath(rInner)
            ctx.setStrokeColor(RGB(0xF4B956, alpha: 0.72).cg)
            ctx.setLineWidth(2.4)
            ctx.setLineDash(phase: 0, lengths: [10, 8])
            ctx.strokePath()
            ctx.restoreGState()

            // Compass diamond sigil
            let d1 = poly([
                CGPoint(x: sc.x, y: sc.y + 112),
                CGPoint(x: sc.x + 80, y: sc.y),
                CGPoint(x: sc.x, y: sc.y - 112),
                CGPoint(x: sc.x - 80, y: sc.y),
            ])
            let d2 = poly([
                CGPoint(x: sc.x - 112, y: sc.y),
                CGPoint(x: sc.x, y: sc.y + 62),
                CGPoint(x: sc.x + 112, y: sc.y),
                CGPoint(x: sc.x, y: sc.y - 62),
            ])
            drawGlowStroke(ctx, path: d1, color: RGB(0xFF536B), outerWidth: 10, midWidth: 4.5, coreWidth: 2.0, outerAlpha: 0.28, midAlpha: 0.72, coreColor: RGB(0xFFE3C8))
            drawGlowStroke(ctx, path: d2, color: RGB(0xF5BC56), outerWidth: 8, midWidth: 3.6, coreWidth: 1.6, outerAlpha: 0.22, midAlpha: 0.62, coreColor: RGB(0xFFF3D1))

            // Central glowing occult eye
            let eyePath = CGMutablePath()
            eyePath.move(to: CGPoint(x: sc.x - 56, y: sc.y))
            eyePath.addQuadCurve(to: CGPoint(x: sc.x + 56, y: sc.y), control: CGPoint(x: sc.x, y: sc.y + 48))
            eyePath.addQuadCurve(to: CGPoint(x: sc.x - 56, y: sc.y), control: CGPoint(x: sc.x, y: sc.y - 48))
            eyePath.closeSubpath()
            ctx.saveGState()
            ctx.addPath(eyePath)
            ctx.clip()
            drawRadialGradient(ctx, colors: [RGB(0xFFF1CA), RGB(0xFF5C6C), RGB(0x4B091A)], center: sc, radius: 60)
            ctx.restoreGState()
            drawGlowStroke(ctx, path: eyePath, color: RGB(0xFFD06A), outerWidth: 9, midWidth: 4, coreWidth: 1.8, outerAlpha: 0.25, midAlpha: 0.7)

            // Vertical slit pupil
            let pupil = CGMutablePath()
            pupil.move(to: CGPoint(x: sc.x, y: sc.y + 24))
            pupil.addQuadCurve(to: CGPoint(x: sc.x, y: sc.y - 24), control: CGPoint(x: sc.x + 12, y: sc.y))
            pupil.addQuadCurve(to: CGPoint(x: sc.x, y: sc.y + 24), control: CGPoint(x: sc.x - 12, y: sc.y))
            pupil.closeSubpath()
            ctx.addPath(pupil)
            ctx.setFillColor(RGB(0x160308).cg)
            ctx.fillPath()
            ctx.addEllipse(in: CGRect(x: sc.x - 10, y: sc.y + 8, width: 7, height: 7))
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.92).cg)
            ctx.fillPath()

            drawStardust(ctx, rect: frameRect.insetBy(dx: 24, dy: 24), count: 22, seed: 1902, color: RGB(0xFFD68A), secondary: RGB(0xFF5973))
        }

        return ctx.makeImage()!
    }

    // MARK: - 2. Elixir (Swirling luminous emerald flask)

    private static func renderPotion() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x102824), RGB(0x071312)],
            frontColors: [RGB(0x152A2C), RGB(0x0B161B), RGB(0x070D12)],
            rimAlpha: 0.26,
            frontTopGlow: RGB(0x2EF2A4, alpha: 0.24),
            frontTopGlowCenter: CGPoint(x: 512, y: 500),
            frontTopGlowRadius: 430,
            peekingSheets: true,
            sheetTint: RGB(0x122624),
            sheetEdgeGlow: RGB(0x46F7AE)
        ) { ctx, _ in
            addSubtleNoise(ctx, rect: frontRect, opacity: 0.06, seed: 2001)

            // Ambient emerald vapor clouds
            drawMistWisp(ctx, center: CGPoint(x: 512, y: 390), width: 620, height: 390, color: RGB(0x1CE896), alpha: 0.24)
            drawMistWisp(ctx, center: CGPoint(x: 340, y: 270), width: 420, height: 150, color: RGB(0x0FD2A8), alpha: 0.16, rotation: 0.14)
            drawMistWisp(ctx, center: CGPoint(x: 685, y: 525), width: 340, height: 130, color: RGB(0x70FFBF), alpha: 0.12, rotation: -0.22)

            // Faint arcane measurement circles behind flask
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: 312, y: 214, width: 400, height: 400))
            ctx.setStrokeColor(RGB(0x4AF7AF, alpha: 0.14).cg)
            ctx.setLineWidth(2.0)
            ctx.setLineDash(phase: 0, lengths: [10, 14])
            ctx.strokePath()
            ctx.restoreGState()

            // Round-bottom potion flask silhouette
            let cx: CGFloat = 512
            let bulbCy: CGFloat = 354
            let bulbR: CGFloat = 152

            let flaskPath = CGMutablePath()
            flaskPath.move(to: CGPoint(x: cx - 44, y: 602))
            flaskPath.addLine(to: CGPoint(x: cx - 40, y: 500))
            flaskPath.addCurve(
                to: CGPoint(x: cx - bulbR, y: bulbCy),
                control1: CGPoint(x: cx - 40, y: 472),
                control2: CGPoint(x: cx - bulbR, y: 454)
            )
            flaskPath.addArc(center: CGPoint(x: cx, y: bulbCy), radius: bulbR, startAngle: .pi, endAngle: 0, clockwise: false)
            flaskPath.addCurve(
                to: CGPoint(x: cx + 40, y: 500),
                control1: CGPoint(x: cx + bulbR, y: 454),
                control2: CGPoint(x: cx + 40, y: 472)
            )
            flaskPath.addLine(to: CGPoint(x: cx + 44, y: 602))
            flaskPath.closeSubpath()

            // Cast shadow beneath bulb
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: cx - 138, y: 184, width: 276, height: 46))
            drawRadialGradient(ctx, colors: [RGB(0x16F29E, alpha: 0.28), RGB(0x000000, alpha: 0.0)], center: CGPoint(x: cx, y: 207), radius: 138)
            ctx.restoreGState()

            // Glass body backing
            ctx.saveGState()
            ctx.addPath(flaskPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0x28565E, alpha: 0.42), RGB(0x0D2428, alpha: 0.72), RGB(0x1B4A4A, alpha: 0.45)],
                start: CGPoint(x: cx - bulbR, y: bulbCy),
                end: CGPoint(x: cx + bulbR, y: bulbCy)
            )

            // Luminous swirling emerald liquid
            let liq = CGMutablePath()
            liq.move(to: CGPoint(x: cx - bulbR - 20, y: 392))
            liq.addCurve(
                to: CGPoint(x: cx + bulbR + 20, y: 386),
                control1: CGPoint(x: cx - 54, y: 424),
                control2: CGPoint(x: cx + 56, y: 356)
            )
            liq.addLine(to: CGPoint(x: cx + bulbR + 20, y: 180))
            liq.addLine(to: CGPoint(x: cx - bulbR - 20, y: 180))
            liq.closeSubpath()

            ctx.saveGState()
            ctx.addPath(liq)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xCEFFDF), RGB(0x37F7A0), RGB(0x0BA86B), RGB(0x054B37)],
                center: CGPoint(x: cx - 12, y: 326),
                radius: 175
            )
            // Swirling internal bright ribbons
            let swirl1 = CGMutablePath()
            swirl1.move(to: CGPoint(x: cx - 115, y: 280))
            swirl1.addCurve(to: CGPoint(x: cx + 115, y: 344), control1: CGPoint(x: cx - 34, y: 356), control2: CGPoint(x: cx + 38, y: 256))
            drawGlowStroke(ctx, path: swirl1, color: RGB(0x9CFFCA), outerWidth: 26, midWidth: 11, coreWidth: 4, outerAlpha: 0.30, midAlpha: 0.55)

            let swirl2 = CGMutablePath()
            swirl2.move(to: CGPoint(x: cx - 90, y: 236))
            swirl2.addCurve(to: CGPoint(x: cx + 88, y: 292), control1: CGPoint(x: cx + 12, y: 224), control2: CGPoint(x: cx + 54, y: 324))
            drawGlowStroke(ctx, path: swirl2, color: RGB(0x48FFC0), outerWidth: 16, midWidth: 6, coreWidth: 2.5, outerAlpha: 0.25, midAlpha: 0.55)

            // Bioluminescent bubbles inside liquid
            let bubbles: [(CGFloat, CGFloat, CGFloat)] = [
                (cx - 56, 268, 13), (cx + 26, 248, 9), (cx - 10, 312, 16),
                (cx + 68, 304, 11), (cx - 82, 344, 8), (cx + 12, 362, 10),
                (cx + 42, 376, 6.5), (cx - 32, 372, 7), (cx + 10, 286, 5.5),
            ]
            for (bx, by, br) in bubbles {
                ctx.addEllipse(in: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2))
                ctx.setStrokeColor(RGB(0xE8FFF4, alpha: 0.78).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.addEllipse(in: CGRect(x: bx - br * 0.45, y: by + br * 0.15, width: br * 0.55, height: br * 0.55))
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.85).cg)
                ctx.fillPath()
            }
            ctx.restoreGState()

            // Glowing meniscus top rim
            let meniscus = CGMutablePath()
            meniscus.move(to: CGPoint(x: cx - bulbR, y: 392))
            meniscus.addCurve(
                to: CGPoint(x: cx + bulbR, y: 386),
                control1: CGPoint(x: cx - 54, y: 424),
                control2: CGPoint(x: cx + 56, y: 356)
            )
            drawGlowStroke(ctx, path: meniscus, color: RGB(0x7DFFCB), outerWidth: 16, midWidth: 6, coreWidth: 2.5, outerAlpha: 0.35, midAlpha: 0.75, coreColor: RGB(0xF1FFF8))

            // Escaping mist bubbles in glass neck
            for (bx, by, br) in [(cx - 12, 434, 7.5), (cx + 14, 468, 5.5), (cx - 6, 510, 4.5), (cx + 8, 546, 6.0)] as [(CGFloat, CGFloat, CGFloat)] {
                ctx.addEllipse(in: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2))
                ctx.setFillColor(RGB(0x78FFCE, alpha: 0.48).cg)
                ctx.fillPath()
            }

            // Glass crescent specular reflections
            let specLeft = CGMutablePath()
            specLeft.move(to: CGPoint(x: cx - 118, y: 382))
            specLeft.addCurve(to: CGPoint(x: cx - 80, y: 248), control1: CGPoint(x: cx - 134, y: 332), control2: CGPoint(x: cx - 120, y: 278))
            ctx.addPath(specLeft)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.62).cg)
            ctx.setLineWidth(11)
            ctx.setLineCap(.round)
            ctx.strokePath()

            let specNeck = CGMutablePath()
            specNeck.move(to: CGPoint(x: cx - 26, y: 584))
            specNeck.addLine(to: CGPoint(x: cx - 24, y: 500))
            ctx.addPath(specNeck)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.42).cg)
            ctx.setLineWidth(6)
            ctx.strokePath()

            let specRight = CGMutablePath()
            specRight.move(to: CGPoint(x: cx + 118, y: 344))
            specRight.addQuadCurve(to: CGPoint(x: cx + 92, y: 266), control: CGPoint(x: cx + 124, y: 300))
            ctx.addPath(specRight)
            ctx.setStrokeColor(RGB(0x88FFCF, alpha: 0.42).cg)
            ctx.setLineWidth(6)
            ctx.strokePath()

            ctx.restoreGState()

            // Crisp glass rim outline
            ctx.saveGState()
            ctx.addPath(flaskPath)
            ctx.setStrokeColor(RGB(0x98FFE0, alpha: 0.56).cg)
            ctx.setLineWidth(3.2)
            ctx.strokePath()
            ctx.restoreGState()

            // Cork stopper
            let cork = poly([
                CGPoint(x: cx - 34, y: 656),
                CGPoint(x: cx + 34, y: 656),
                CGPoint(x: cx + 28, y: 598),
                CGPoint(x: cx - 28, y: 598),
            ])
            ctx.saveGState()
            ctx.addPath(cork)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xB88958), RGB(0x7B5330), RGB(0x4D321B)], start: CGPoint(x: cx - 34, y: 630), end: CGPoint(x: cx + 34, y: 630))
            ctx.restoreGState()

            // Glass lip ring
            let lip = CGPath(roundedRect: CGRect(x: cx - 56, y: 588, width: 112, height: 22), cornerWidth: 11, cornerHeight: 11, transform: nil)
            ctx.saveGState()
            ctx.addPath(lip)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xC9FFF0), RGB(0x3D807B), RGB(0x163839)], start: CGPoint(x: cx - 56, y: 600), end: CGPoint(x: cx + 56, y: 600))
            ctx.restoreGState()

            // Brass neck collar & dangling parchment tag
            let collar = CGPath(roundedRect: CGRect(x: cx - 47, y: 534, width: 94, height: 18), cornerWidth: 6, cornerHeight: 6, transform: nil)
            ctx.saveGState()
            ctx.addPath(collar)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xF6D27A), RGB(0x9C6B28)], start: CGPoint(x: cx - 47, y: 543), end: CGPoint(x: cx + 47, y: 543))
            ctx.restoreGState()

            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xD8AC5E, alpha: 0.9).cg)
            ctx.setLineWidth(2.6)
            ctx.move(to: CGPoint(x: cx + 42, y: 540))
            ctx.addQuadCurve(to: CGPoint(x: cx + 104, y: 478), control: CGPoint(x: cx + 82, y: 522))
            ctx.strokePath()
            ctx.translateBy(x: cx + 114, y: 454)
            ctx.rotate(by: -0.24)
            let tag = CGPath(roundedRect: CGRect(x: -24, y: -34, width: 48, height: 68), cornerWidth: 6, cornerHeight: 6, transform: nil)
            ctx.addPath(tag)
            ctx.setFillColor(RGB(0xD5C29B).cg)
            ctx.fillPath()
            ctx.setStrokeColor(RGB(0x6D5632).cg)
            ctx.setLineWidth(2.2)
            ctx.move(to: CGPoint(x: -10, y: 12))
            ctx.addLine(to: CGPoint(x: 10, y: -12))
            ctx.move(to: CGPoint(x: 0, y: 18))
            ctx.addLine(to: CGPoint(x: 0, y: -18))
            ctx.strokePath()
            ctx.restoreGState()

            drawStardust(ctx, rect: CGRect(x: 220, y: 200, width: 584, height: 470), count: 28, seed: 2002, color: RGB(0x52FFBA), secondary: RGB(0xE0FFF4))
        }

        return ctx.makeImage()!
    }

    // MARK: - 3. Void Crystal (Faceted amethyst shard cluster)

    private static func drawCrystalShard(
        _ ctx: CGContext,
        baseLeft: CGPoint,
        baseRight: CGPoint,
        midLeft: CGPoint,
        midRight: CGPoint,
        tip: CGPoint,
        ridgeMid: CGPoint,
        lightFacet: [RGB],
        darkFacet: [RGB],
        sideFacet: [RGB],
        rimGlow: RGB
    ) {
        let whole = poly([baseLeft, midLeft, tip, midRight, baseRight])
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x000000, alpha: 0.62).cg)
        ctx.addPath(whole)
        ctx.setFillColor(RGB(0x30104E).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Left lit facet
        let leftFace = poly([baseLeft, midLeft, tip, ridgeMid])
        ctx.saveGState()
        ctx.addPath(leftFace)
        ctx.clip()
        drawLinearGradient(ctx, colors: lightFacet, start: tip, end: baseLeft)
        ctx.restoreGState()

        // Right shadowed facet
        let rightFace = poly([ridgeMid, tip, midRight, baseRight])
        ctx.saveGState()
        ctx.addPath(rightFace)
        ctx.clip()
        drawLinearGradient(ctx, colors: darkFacet, start: tip, end: baseRight)
        ctx.restoreGState()

        // Inner triangular crown highlight
        let topCrown = poly([midLeft, tip, ridgeMid])
        ctx.saveGState()
        ctx.addPath(topCrown)
        ctx.clip()
        drawLinearGradient(ctx, colors: sideFacet, start: tip, end: ridgeMid)
        ctx.restoreGState()

        // Crisp glowing crystal edges
        let edges = CGMutablePath()
        edges.move(to: baseLeft)
        edges.addLine(to: midLeft)
        edges.addLine(to: tip)
        edges.addLine(to: midRight)
        edges.addLine(to: baseRight)
        edges.move(to: tip)
        edges.addLine(to: ridgeMid)
        edges.move(to: midLeft)
        edges.addLine(to: ridgeMid)
        edges.addLine(to: midRight)

        ctx.saveGState()
        ctx.addPath(edges)
        ctx.setStrokeColor(rimGlow.alpha(0.75).cg)
        ctx.setLineWidth(2.4)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Internal luminous core vein
        let vein = CGMutablePath()
        vein.move(to: CGPoint(x: (tip.x + ridgeMid.x) * 0.5, y: (tip.y + ridgeMid.y) * 0.5))
        vein.addLine(to: ridgeMid)
        drawGlowStroke(ctx, path: vein, color: rimGlow, outerWidth: 10, midWidth: 4, coreWidth: 1.5, outerAlpha: 0.25, midAlpha: 0.6)
    }

    private static func renderCrystal() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x28133D), RGB(0x10071B)],
            frontColors: [RGB(0x27123B), RGB(0x140822), RGB(0x0B0414)],
            rimAlpha: 0.28,
            frontTopGlow: RGB(0xB45CFF, alpha: 0.28),
            frontTopGlowCenter: CGPoint(x: 512, y: 520),
            frontTopGlowRadius: 430,
            peekingSheets: true,
            sheetTint: RGB(0x1B0D2A),
            sheetEdgeGlow: RGB(0xC278FF)
        ) { ctx, _ in
            addSubtleNoise(ctx, rect: frontRect, opacity: 0.06, seed: 2101)
            drawMistWisp(ctx, center: CGPoint(x: 512, y: 380), width: 640, height: 390, color: RGB(0x9E4BFF), alpha: 0.28)
            drawMistWisp(ctx, center: CGPoint(x: 512, y: 230), width: 520, height: 110, color: RGB(0xE18CFF), alpha: 0.18)

            // Back minor shards
            drawCrystalShard(
                ctx,
                baseLeft: CGPoint(x: 340, y: 235),
                baseRight: CGPoint(x: 438, y: 235),
                midLeft: CGPoint(x: 274, y: 422),
                midRight: CGPoint(x: 394, y: 446),
                tip: CGPoint(x: 294, y: 536),
                ridgeMid: CGPoint(x: 342, y: 392),
                lightFacet: [RGB(0xD89CFF), RGB(0x7B2AC2)],
                darkFacet: [RGB(0x6D20A6), RGB(0x250A45)],
                sideFacet: [RGB(0xF6D9FF), RGB(0x9D45DE)],
                rimGlow: RGB(0xE4AAFF)
            )
            drawCrystalShard(
                ctx,
                baseLeft: CGPoint(x: 584, y: 235),
                baseRight: CGPoint(x: 682, y: 235),
                midLeft: CGPoint(x: 632, y: 444),
                midRight: CGPoint(x: 742, y: 410),
                tip: CGPoint(x: 726, y: 526),
                ridgeMid: CGPoint(x: 682, y: 382),
                lightFacet: [RGB(0xCA84FF), RGB(0x7223B8)],
                darkFacet: [RGB(0x55168A), RGB(0x1E0738)],
                sideFacet: [RGB(0xECC2FF), RGB(0x9037D4)],
                rimGlow: RGB(0xDC9CFF)
            )

            // Main towering central amethyst spire
            drawCrystalShard(
                ctx,
                baseLeft: CGPoint(x: 428, y: 222),
                baseRight: CGPoint(x: 604, y: 222),
                midLeft: CGPoint(x: 420, y: 536),
                midRight: CGPoint(x: 598, y: 520),
                tip: CGPoint(x: 512, y: 662),
                ridgeMid: CGPoint(x: 506, y: 426),
                lightFacet: [RGB(0xF6D9FF), RGB(0xB85BFF), RGB(0x651D9E)],
                darkFacet: [RGB(0x9F47E8), RGB(0x4D1380), RGB(0x20073A)],
                sideFacet: [RGB(0xFFFFFF, alpha: 0.92), RGB(0xDC9CFF), RGB(0x882FD1)],
                rimGlow: RGB(0xF3D0FF)
            )

            // Foreground angled twin shards
            drawCrystalShard(
                ctx,
                baseLeft: CGPoint(x: 368, y: 210),
                baseRight: CGPoint(x: 472, y: 210),
                midLeft: CGPoint(x: 354, y: 368),
                midRight: CGPoint(x: 448, y: 378),
                tip: CGPoint(x: 388, y: 448),
                ridgeMid: CGPoint(x: 404, y: 318),
                lightFacet: [RGB(0xF2CEFF), RGB(0x9E43E6)],
                darkFacet: [RGB(0x6B20A8), RGB(0x2B0C4D)],
                sideFacet: [RGB(0xFFE9FF), RGB(0xB85EFF)],
                rimGlow: RGB(0xF1C9FF)
            )
            drawCrystalShard(
                ctx,
                baseLeft: CGPoint(x: 554, y: 210),
                baseRight: CGPoint(x: 668, y: 210),
                midLeft: CGPoint(x: 574, y: 376),
                midRight: CGPoint(x: 668, y: 344),
                tip: CGPoint(x: 642, y: 426),
                ridgeMid: CGPoint(x: 618, y: 304),
                lightFacet: [RGB(0xE8B4FF), RGB(0x8A33CE)],
                darkFacet: [RGB(0x521586), RGB(0x1E0636)],
                sideFacet: [RGB(0xFCE0FF), RGB(0xAE54F2)],
                rimGlow: RGB(0xEAB8FF)
            )

            // Obsidian rock base cradle
            let rock = poly([
                CGPoint(x: 308, y: 196),
                CGPoint(x: 344, y: 256),
                CGPoint(x: 428, y: 242),
                CGPoint(x: 512, y: 274),
                CGPoint(x: 604, y: 242),
                CGPoint(x: 688, y: 252),
                CGPoint(x: 720, y: 196),
            ])
            ctx.saveGState()
            ctx.addPath(rock)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0x472863), RGB(0x1C0E2B), RGB(0x0B0514)], start: CGPoint(x: 512, y: 274), end: CGPoint(x: 512, y: 196))
            ctx.restoreGState()
            ctx.addPath(rock)
            ctx.setStrokeColor(RGB(0xBF78FF, alpha: 0.4).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()

            drawFourPointStar(ctx, center: CGPoint(x: 512, y: 662), radius: 28, color: RGB(0xF6D9FF))
            drawFourPointStar(ctx, center: CGPoint(x: 294, y: 536), radius: 18, color: RGB(0xDE9CFF))
            drawFourPointStar(ctx, center: CGPoint(x: 726, y: 526), radius: 16, color: RGB(0xD28AFF))
            drawStardust(ctx, rect: CGRect(x: 200, y: 220, width: 624, height: 460), count: 36, seed: 2102, color: RGB(0xD89CFF), secondary: RGB(0xFFFFFF))
        }

        return ctx.makeImage()!
    }

    // MARK: - 4. Blood Eclipse (Pitch black disc + crimson-gold corona)

    private static func renderEclipse() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x2B0C10), RGB(0x0E0305)],
            frontColors: [RGB(0x1E080B), RGB(0x100406), RGB(0x080203)],
            rimAlpha: 0.25,
            frontTopGlow: RGB(0xFF3E30, alpha: 0.24),
            frontTopGlowCenter: CGPoint(x: 512, y: 448),
            frontTopGlowRadius: 430,
            peekingSheets: true,
            sheetTint: RGB(0x21080B),
            sheetEdgeGlow: RGB(0xFF4F3B)
        ) { ctx, _ in
            addSubtleNoise(ctx, rect: frontRect, opacity: 0.055, seed: 2201)
            drawStardust(ctx, rect: frontRect.insetBy(dx: 24, dy: 24), count: 44, seed: 2202, color: RGB(0xFFB39B), secondary: RGB(0xFF4F55))

            let ec = CGPoint(x: 512, y: 436)
            let discR: CGFloat = 148

            // Outer celestial astrolabe ring
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: ec.x - 246, y: ec.y - 246, width: 492, height: 492))
            ctx.setStrokeColor(RGB(0xFF8C54, alpha: 0.22).cg)
            ctx.setLineWidth(1.6)
            ctx.strokePath()
            for i in 0..<48 {
                let a = CGFloat(i) * (2.0 * CGFloat.pi / 48.0)
                let len: CGFloat = (i % 6 == 0) ? 18 : 8
                ctx.move(to: CGPoint(x: ec.x + cos(a) * (246 - len), y: ec.y + sin(a) * (246 - len)))
                ctx.addLine(to: CGPoint(x: ec.x + cos(a) * 246, y: ec.y + sin(a) * 246))
            }
            ctx.setStrokeColor(RGB(0xFFAE70, alpha: 0.26).cg)
            ctx.setLineWidth(1.8)
            ctx.strokePath()
            ctx.restoreGState()

            // Volumetric blood-gold corona glow
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFF0BE, alpha: 0.96), RGB(0xFF8F38, alpha: 0.85), RGB(0xE01B2B, alpha: 0.45), RGB(0x5B0512, alpha: 0.14), RGB(0x000000, alpha: 0.0)],
                center: ec,
                radius: 280
            )

            // Asymmetric flame plume flares around corona
            var rng = RNG(state: 2203)
            ctx.saveGState()
            for i in 0..<24 {
                let a = CGFloat(i) * (2.0 * CGFloat.pi / 24.0) + rng.range(-0.08, 0.08)
                let len = rng.range(180, 236)
                let spread: CGFloat = rng.range(0.08, 0.18)
                let p = CGMutablePath()
                p.move(to: CGPoint(x: ec.x + cos(a - spread) * (discR - 6), y: ec.y + sin(a - spread) * (discR - 6)))
                p.addQuadCurve(
                    to: CGPoint(x: ec.x + cos(a) * len, y: ec.y + sin(a) * len),
                    control: CGPoint(x: ec.x + cos(a - spread * 0.4) * (discR + 30), y: ec.y + sin(a - spread * 0.4) * (discR + 30))
                )
                p.addQuadCurve(
                    to: CGPoint(x: ec.x + cos(a + spread) * (discR - 6), y: ec.y + sin(a + spread) * (discR - 6)),
                    control: CGPoint(x: ec.x + cos(a + spread * 0.4) * (discR + 30), y: ec.y + sin(a + spread * 0.4) * (discR + 30))
                )
                p.closeSubpath()
                ctx.addPath(p)
                ctx.setFillColor(RGB(i % 2 == 0 ? 0xFF3E38 : 0xFFAC4A, alpha: 0.24).cg)
                ctx.fillPath()
            }
            ctx.restoreGState()

            // Crisp molten ring right at the limb
            let ring = CGMutablePath()
            ring.addEllipse(in: CGRect(x: ec.x - discR, y: ec.y - discR, width: discR * 2, height: discR * 2))
            drawGlowStroke(ctx, path: ring, color: RGB(0xFF4736), outerWidth: 28, midWidth: 12, coreWidth: 4.5, outerAlpha: 0.42, midAlpha: 0.85, coreColor: RGB(0xFFF3C9))

            // Pitch-black occult moon disc
            ctx.saveGState()
            ctx.addPath(ring)
            ctx.setFillColor(RGB(0x050203).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Subtle inner red limb bleed
            ctx.saveGState()
            ctx.addPath(ring)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.0), RGB(0xB81726, alpha: 0.28)],
                center: CGPoint(x: ec.x - 10, y: ec.y - 8),
                radius: discR
            )
            ctx.restoreGState()

            // Upper-right diamond ring flare
            let flare = CGPoint(x: ec.x + cos(0.76) * discR, y: ec.y + sin(0.76) * discR)
            drawFourPointStar(ctx, center: flare, radius: 66, color: RGB(0xFFD57D), alpha: 0.98)
            drawRadialGradient(ctx, colors: [RGB(0xFFFFFF, alpha: 0.95), RGB(0xFFAE42, alpha: 0.45), RGB(0x000000, alpha: 0.0)], center: flare, radius: 46)
        }

        return ctx.makeImage()!
    }

    // MARK: - 5. Rift (Swirling violet arcane concentric circles)

    private static func renderPortal() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x221048), RGB(0x0B041C)],
            frontColors: [RGB(0x1D0C3D), RGB(0x100526), RGB(0x080214)],
            rimAlpha: 0.28,
            frontTopGlow: RGB(0xC252FF, alpha: 0.30),
            frontTopGlowCenter: CGPoint(x: 512, y: 440),
            frontTopGlowRadius: 440,
            peekingSheets: true,
            sheetTint: RGB(0x160930),
            sheetEdgeGlow: RGB(0xD06DFF)
        ) { ctx, _ in
            addSubtleNoise(ctx, rect: frontRect, opacity: 0.055, seed: 2301)

            let pc = CGPoint(x: 512, y: 432)
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFCCFF, alpha: 0.72), RGB(0xB842FF, alpha: 0.56), RGB(0x5B18BA, alpha: 0.28), RGB(0x000000, alpha: 0.0)],
                center: pc,
                radius: 295
            )

            // Concentric swirling dashed & solid arcane rings
            let ringSpecs: [(CGFloat, RGB, CGFloat, [CGFloat])] = [
                (234, RGB(0x9A42FF), 2.4, [18, 12]),
                (204, RGB(0xD870FF), 3.2, []),
                (172, RGB(0x7B5CFF), 2.6, [8, 10]),
                (142, RGB(0xF080FF), 3.5, []),
                (108, RGB(0xB266FF), 2.4, [14, 7]),
                (76, RGB(0xFFD6FF), 2.8, []),
            ]
            for (idx, spec) in ringSpecs.enumerated() {
                let (rad, col, width, dash) = spec
                let rp = CGMutablePath()
                rp.addEllipse(in: CGRect(x: pc.x - rad, y: pc.y - rad, width: rad * 2, height: rad * 2))
                if dash.isEmpty {
                    drawGlowStroke(ctx, path: rp, color: col, outerWidth: width * 5.0, midWidth: width * 2.1, coreWidth: width * 0.8, outerAlpha: 0.22, midAlpha: 0.62)
                } else {
                    ctx.saveGState()
                    ctx.translateBy(x: pc.x, y: pc.y)
                    ctx.rotate(by: CGFloat(idx) * 0.45)
                    ctx.translateBy(x: -pc.x, y: -pc.y)
                    ctx.addPath(rp)
                    ctx.setStrokeColor(col.alpha(0.76).cg)
                    ctx.setLineWidth(width)
                    ctx.setLineDash(phase: 0, lengths: dash)
                    ctx.strokePath()
                    ctx.restoreGState()
                }
            }

            // Counter-rotating rune node dots on ring 204
            for i in 0..<12 {
                let a = CGFloat(i) * (2.0 * CGFloat.pi / 12.0)
                let pt = CGPoint(x: pc.x + cos(a) * 204, y: pc.y + sin(a) * 204)
                let d = poly([
                    CGPoint(x: pt.x, y: pt.y + 8),
                    CGPoint(x: pt.x + 8, y: pt.y),
                    CGPoint(x: pt.x, y: pt.y - 8),
                    CGPoint(x: pt.x - 8, y: pt.y),
                ])
                ctx.addPath(d)
                ctx.setFillColor(RGB(i % 2 == 0 ? 0xFFE3FF : 0xB86BFF).cg)
                ctx.fillPath()
            }

            // Swirling logarithmic spiral energy ribbons
            for arm in 0..<4 {
                let baseAngle = CGFloat(arm) * (.pi * 0.5)
                let spiral = CGMutablePath()
                let steps = 42
                for s in 0...steps {
                    let t = CGFloat(s) / CGFloat(steps)
                    let r = 18 + t * 212
                    let a = baseAngle + t * 2.35
                    let pt = CGPoint(x: pc.x + cos(a) * r, y: pc.y + sin(a) * r)
                    if s == 0 { spiral.move(to: pt) } else { spiral.addLine(to: pt) }
                }
                drawGlowStroke(
                    ctx,
                    path: spiral,
                    color: arm % 2 == 0 ? RGB(0xE075FF) : RGB(0x7B6DFF),
                    outerWidth: 18,
                    midWidth: 7,
                    coreWidth: 2.4,
                    outerAlpha: 0.24,
                    midAlpha: 0.58,
                    coreColor: RGB(0xFFFFFF, alpha: 0.85)
                )
            }

            // Blinding singularity core
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF), RGB(0xF6C9FF, alpha: 0.92), RGB(0xB94DFF, alpha: 0.35), RGB(0x000000, alpha: 0.0)],
                center: pc,
                radius: 56
            )
            drawFourPointStar(ctx, center: pc, radius: 52, color: RGB(0xFFFFFF), alpha: 0.95)
            drawStardust(ctx, rect: frontRect.insetBy(dx: 36, dy: 28), count: 32, seed: 2302, color: RGB(0xE5A3FF), secondary: RGB(0x8899FF))
        }

        return ctx.makeImage()!
    }

    // MARK: - 6. Soul Lantern (Wrought iron frame + pale cyan ghost flame)

    private static func renderLantern() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x13242E), RGB(0x070E14)],
            frontColors: [RGB(0x18212A), RGB(0x0E1319), RGB(0x070A0E)],
            rimAlpha: 0.26,
            frontTopGlow: RGB(0x63F0FF, alpha: 0.24),
            frontTopGlowCenter: CGPoint(x: 512, y: 430),
            frontTopGlowRadius: 430,
            peekingSheets: true,
            sheetTint: RGB(0x121F28),
            sheetEdgeGlow: RGB(0x6FF2FF)
        ) { ctx, _ in
            addSubtleNoise(ctx, rect: frontRect, opacity: 0.06, seed: 2401)

            let lx: CGFloat = 512
            // Cool ghostly teal ground fog
            drawMistWisp(ctx, center: CGPoint(x: 512, y: 222), width: 720, height: 150, color: RGB(0x52E6F2), alpha: 0.22)
            drawMistWisp(ctx, center: CGPoint(x: 512, y: 420), width: 460, height: 390, color: RGB(0x5CEEFF), alpha: 0.26)

            // Carry ring at top
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: lx - 32, y: 604, width: 64, height: 64))
            ctx.setStrokeColor(RGB(0x2D3842).cg)
            ctx.setLineWidth(11)
            ctx.strokePath()
            ctx.addEllipse(in: CGRect(x: lx - 32, y: 604, width: 64, height: 64))
            ctx.setStrokeColor(RGB(0x88E8F5, alpha: 0.42).cg)
            ctx.setLineWidth(2.5)
            ctx.strokePath()
            ctx.restoreGState()

            // Glowing glass housing inside cage
            let cage = poly([
                CGPoint(x: lx - 98, y: 516),
                CGPoint(x: lx + 98, y: 516),
                CGPoint(x: lx + 78, y: 282),
                CGPoint(x: lx - 78, y: 282),
            ])
            ctx.saveGState()
            ctx.addPath(cage)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xE8FFFF), RGB(0x6FF2FF, alpha: 0.88), RGB(0x1E697A, alpha: 0.72), RGB(0x0B242E, alpha: 0.90)],
                center: CGPoint(x: lx, y: 396),
                radius: 170
            )
            // Pale cyan ghost flame wisps
            let outerFlame = CGMutablePath()
            outerFlame.move(to: CGPoint(x: lx, y: 492))
            outerFlame.addCurve(to: CGPoint(x: lx + 44, y: 368), control1: CGPoint(x: lx + 26, y: 446), control2: CGPoint(x: lx + 56, y: 406))
            outerFlame.addCurve(to: CGPoint(x: lx, y: 312), control1: CGPoint(x: lx + 36, y: 328), control2: CGPoint(x: lx + 16, y: 312))
            outerFlame.addCurve(to: CGPoint(x: lx - 44, y: 368), control1: CGPoint(x: lx - 16, y: 312), control2: CGPoint(x: lx - 36, y: 328))
            outerFlame.addCurve(to: CGPoint(x: lx, y: 492), control1: CGPoint(x: lx - 56, y: 416), control2: CGPoint(x: lx - 16, y: 452))
            outerFlame.closeSubpath()
            ctx.addPath(outerFlame)
            ctx.setFillColor(RGB(0x75F8FF, alpha: 0.82).cg)
            ctx.fillPath()

            let innerFlame = CGMutablePath()
            innerFlame.move(to: CGPoint(x: lx - 4, y: 444))
            innerFlame.addCurve(to: CGPoint(x: lx + 22, y: 362), control1: CGPoint(x: lx + 16, y: 410), control2: CGPoint(x: lx + 28, y: 382))
            innerFlame.addQuadCurve(to: CGPoint(x: lx - 22, y: 362), control: CGPoint(x: lx, y: 322))
            innerFlame.addCurve(to: CGPoint(x: lx - 4, y: 444), control1: CGPoint(x: lx - 28, y: 386), control2: CGPoint(x: lx - 18, y: 414))
            innerFlame.closeSubpath()
            ctx.addPath(innerFlame)
            ctx.setFillColor(RGB(0xF5FFFF, alpha: 0.96).cg)
            ctx.fillPath()

            // Floating flame motes
            ctx.addEllipse(in: CGRect(x: lx - 22, y: 468, width: 9, height: 12))
            ctx.addEllipse(in: CGRect(x: lx + 18, y: 456, width: 7, height: 10))
            ctx.setFillColor(RGB(0xD8FFFF, alpha: 0.85).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Wrought iron cage frame & mullions
            let bars: [(CGPoint, CGPoint, CGFloat)] = [
                (CGPoint(x: lx - 98, y: 516), CGPoint(x: lx - 78, y: 282), 14),
                (CGPoint(x: lx + 98, y: 516), CGPoint(x: lx + 78, y: 282), 14),
                (CGPoint(x: lx - 34, y: 516), CGPoint(x: lx - 27, y: 282), 9),
                (CGPoint(x: lx + 34, y: 516), CGPoint(x: lx + 27, y: 282), 9),
                (CGPoint(x: lx - 92, y: 400), CGPoint(x: lx + 92, y: 400), 6),
            ]
            for (a, b, w) in bars {
                ctx.saveGState()
                ctx.setLineCap(.round)
                ctx.move(to: a)
                ctx.addLine(to: b)
                ctx.setStrokeColor(RGB(0x161D24).cg)
                ctx.setLineWidth(w)
                ctx.strokePath()
                ctx.move(to: a)
                ctx.addLine(to: b)
                ctx.setStrokeColor(RGB(0x7FEFFF, alpha: 0.25).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()
            }

            // Stepped iron roof cap
            let cap = poly([
                CGPoint(x: lx - 122, y: 516),
                CGPoint(x: lx - 84, y: 556),
                CGPoint(x: lx - 48, y: 598),
                CGPoint(x: lx + 48, y: 598),
                CGPoint(x: lx + 84, y: 556),
                CGPoint(x: lx + 122, y: 516),
            ])
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 12, color: RGB(0x000000, alpha: 0.65).cg)
            ctx.addPath(cap)
            ctx.setFillColor(RGB(0x1B222A).cg)
            ctx.fillPath()
            ctx.restoreGState()
            ctx.saveGState()
            ctx.addPath(cap)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0x3B4957), RGB(0x141A21)], start: CGPoint(x: lx - 120, y: 560), end: CGPoint(x: lx + 120, y: 560))
            // Underside cyan bounce light
            drawLinearGradient(ctx, colors: [RGB(0x75F4FF, alpha: 0.55), RGB(0x000000, alpha: 0.0)], start: CGPoint(x: lx, y: 516), end: CGPoint(x: lx, y: 540))
            ctx.restoreGState()

            let brim = CGPath(roundedRect: CGRect(x: lx - 134, y: 506, width: 268, height: 18), cornerWidth: 9, cornerHeight: 9, transform: nil)
            ctx.addPath(brim)
            ctx.setFillColor(RGB(0x1A222B).cg)
            ctx.fillPath()
            ctx.addPath(brim)
            ctx.setStrokeColor(RGB(0x88F0FF, alpha: 0.30).cg)
            ctx.setLineWidth(1.8)
            ctx.strokePath()

            // Molded base pedestal
            let baseTop = CGPath(roundedRect: CGRect(x: lx - 104, y: 266, width: 208, height: 22), cornerWidth: 8, cornerHeight: 8, transform: nil)
            let baseFoot = poly([
                CGPoint(x: lx - 96, y: 266),
                CGPoint(x: lx + 96, y: 266),
                CGPoint(x: lx + 114, y: 226),
                CGPoint(x: lx - 114, y: 226),
            ])
            ctx.addPath(baseFoot)
            ctx.setFillColor(RGB(0x141A21).cg)
            ctx.fillPath()
            ctx.addPath(baseTop)
            ctx.setFillColor(RGB(0x252F39).cg)
            ctx.fillPath()
            ctx.addPath(baseTop)
            ctx.setStrokeColor(RGB(0x82F3FF, alpha: 0.42).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()

            drawStardust(ctx, rect: CGRect(x: 240, y: 230, width: 544, height: 420), count: 26, seed: 2402, color: RGB(0x90FAFF), secondary: RGB(0xFFFFFF))
        }

        return ctx.makeImage()!
    }

    // MARK: - 7. Scrying Glass (Silver filigree oval + misty glow)

    private static func renderMirror() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x222B3B), RGB(0x0B0F18)],
            frontColors: [RGB(0x1F2736), RGB(0x111622), RGB(0x090C14)],
            rimAlpha: 0.30,
            frontTopGlow: RGB(0xBFD6FF, alpha: 0.22),
            frontTopGlowCenter: CGPoint(x: 512, y: 460),
            frontTopGlowRadius: 430,
            peekingSheets: true,
            sheetTint: RGB(0x181F2D),
            sheetEdgeGlow: RGB(0xCAD8F2)
        ) { ctx, _ in
            addSubtleNoise(ctx, rect: frontRect, opacity: 0.055, seed: 2501)

            let mc = CGPoint(x: 512, y: 434)
            let outerRect = CGRect(x: mc.x - 166, y: mc.y - 216, width: 332, height: 432)
            let innerRect = CGRect(x: mc.x - 132, y: mc.y - 180, width: 264, height: 360)

            // Soft silver glow behind mirror
            drawRadialGradient(
                ctx,
                colors: [RGB(0xCFE2FF, alpha: 0.38), RGB(0x8899C8, alpha: 0.16), RGB(0x000000, alpha: 0.0)],
                center: mc,
                radius: 260
            )

            // Ornate silver filigree crown & bottom finial
            let crown = poly([
                CGPoint(x: mc.x, y: outerRect.maxY + 42),
                CGPoint(x: mc.x + 28, y: outerRect.maxY + 12),
                CGPoint(x: mc.x + 68, y: outerRect.maxY - 6),
                CGPoint(x: mc.x + 24, y: outerRect.maxY - 24),
                CGPoint(x: mc.x - 24, y: outerRect.maxY - 24),
                CGPoint(x: mc.x - 68, y: outerRect.maxY - 6),
                CGPoint(x: mc.x - 28, y: outerRect.maxY + 12),
            ])
            let finial = poly([
                CGPoint(x: mc.x, y: outerRect.minY - 38),
                CGPoint(x: mc.x + 24, y: outerRect.minY - 8),
                CGPoint(x: mc.x + 56, y: outerRect.minY + 10),
                CGPoint(x: mc.x - 56, y: outerRect.minY + 10),
                CGPoint(x: mc.x - 24, y: outerRect.minY - 8),
            ])
            for ornament in [crown, finial] {
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x000000, alpha: 0.55).cg)
                ctx.addPath(ornament)
                ctx.setFillColor(RGB(0x9BA6BA).cg)
                ctx.fillPath()
                ctx.restoreGState()
                ctx.saveGState()
                ctx.addPath(ornament)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0xF2F6FF), RGB(0x8892A6), RGB(0x3B4252)], start: CGPoint(x: mc.x - 60, y: mc.y + 220), end: CGPoint(x: mc.x + 60, y: mc.y - 220))
                ctx.restoreGState()
            }

            // Outer sculpted silver oval frame
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: RGB(0x000000, alpha: 0.65).cg)
            ctx.addEllipse(in: outerRect)
            ctx.setFillColor(RGB(0x8894AA).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addEllipse(in: outerRect)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xF4F7FF), RGB(0x9EA9BE), RGB(0x475063), RGB(0xCAD4E6)],
                start: CGPoint(x: outerRect.minX, y: outerRect.maxY),
                end: CGPoint(x: outerRect.maxX, y: outerRect.minY)
            )
            ctx.restoreGState()

            // Beaded filigree pearl ring around the oval
            let rx = (outerRect.width + innerRect.width) * 0.25
            let ry = (outerRect.height + innerRect.height) * 0.25
            for i in 0..<28 {
                let a = CGFloat(i) * (2.0 * CGFloat.pi / 28.0)
                let bx = mc.x + cos(a) * rx
                let by = mc.y + sin(a) * ry
                ctx.addEllipse(in: CGRect(x: bx - 5.2, y: by - 5.2, width: 10.4, height: 10.4))
                ctx.setFillColor(RGB(0xEFF4FF, alpha: 0.85).cg)
                ctx.fillPath()
            }

            // Recessed scrying glass surface with misty glow
            ctx.saveGState()
            ctx.addEllipse(in: innerRect)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xEEF5FF), RGB(0x9BB2D6), RGB(0x3D4C6E), RGB(0x111729)],
                center: CGPoint(x: mc.x - 16, y: mc.y + 18),
                radius: 210
            )
            // Swirling internal silver fog clouds
            drawMistWisp(ctx, center: CGPoint(x: mc.x - 42, y: mc.y + 62), width: 230, height: 120, color: RGB(0xE8F1FF), alpha: 0.42, rotation: 0.36)
            drawMistWisp(ctx, center: CGPoint(x: mc.x + 38, y: mc.y - 42), width: 240, height: 118, color: RGB(0xB8C8FF), alpha: 0.36, rotation: -0.28)
            drawMistWisp(ctx, center: CGPoint(x: mc.x + 12, y: mc.y + 4), width: 160, height: 110, color: RGB(0xFFFFFF), alpha: 0.34, rotation: 0.1)

            // Diagonal glass reflection bands
            let glare = poly([
                CGPoint(x: innerRect.minX - 20, y: innerRect.minY + 120),
                CGPoint(x: innerRect.minX + 90, y: innerRect.maxY + 20),
                CGPoint(x: innerRect.minX + 148, y: innerRect.maxY + 20),
                CGPoint(x: innerRect.minX + 24, y: innerRect.minY + 60),
            ])
            ctx.addPath(glare)
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.14).cg)
            ctx.fillPath()

            drawFourPointStar(ctx, center: CGPoint(x: mc.x - 28, y: mc.y + 40), radius: 22, color: RGB(0xFFFFFF), alpha: 0.85)
            drawFourPointStar(ctx, center: CGPoint(x: mc.x + 42, y: mc.y - 54), radius: 14, color: RGB(0xD8E8FF), alpha: 0.72)
            ctx.restoreGState()

            ctx.addEllipse(in: innerRect)
            ctx.setStrokeColor(RGB(0x2B3345, alpha: 0.9).cg)
            ctx.setLineWidth(5.5)
            ctx.strokePath()
            ctx.addEllipse(in: innerRect)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.42).cg)
            ctx.setLineWidth(1.6)
            ctx.strokePath()

            // Sapphire top jewel
            ctx.addEllipse(in: CGRect(x: mc.x - 10, y: outerRect.maxY - 12, width: 20, height: 24))
            ctx.setFillColor(RGB(0x6FA3FF).cg)
            ctx.fillPath()
            ctx.addEllipse(in: CGRect(x: mc.x - 4, y: outerRect.maxY + 2, width: 6, height: 6))
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.9).cg)
            ctx.fillPath()
        }

        return ctx.makeImage()!
    }

    // MARK: - 8. Raven Quill (Midnight ink bottle + glowing feather)

    private static func renderFeather() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x1E233A), RGB(0x0B0E1D)],
            frontColors: [RGB(0x1D2034), RGB(0x101222), RGB(0x080A14)],
            rimAlpha: 0.28,
            frontTopGlow: RGB(0x7DA8FF, alpha: 0.22),
            frontTopGlowCenter: CGPoint(x: 560, y: 490),
            frontTopGlowRadius: 430,
            peekingSheets: true,
            sheetTint: RGB(0xD5C7A8),
            sheetEdgeGlow: RGB(0x88B2FF)
        ) { ctx, _ in
            addSubtleNoise(ctx, rect: frontRect, opacity: 0.055, seed: 2601)

            // Faint curved rune flourish on the lower-left backdrop
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: 248, y: 202, width: 320, height: 320))
            ctx.setStrokeColor(RGB(0x80A8FF, alpha: 0.14).cg)
            ctx.setLineWidth(2.0)
            ctx.setLineDash(phase: 0, lengths: [12, 10])
            ctx.strokePath()
            ctx.restoreGState()

            // Faceted midnight ink bottle
            let bcx: CGFloat = 416
            let bottle = poly([
                CGPoint(x: bcx - 36, y: 416),
                CGPoint(x: bcx + 36, y: 416),
                CGPoint(x: bcx + 42, y: 374),
                CGPoint(x: bcx + 106, y: 332),
                CGPoint(x: bcx + 92, y: 220),
                CGPoint(x: bcx - 92, y: 220),
                CGPoint(x: bcx - 106, y: 332),
                CGPoint(x: bcx - 42, y: 374),
            ])
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x000000, alpha: 0.65).cg)
            ctx.addPath(bottle)
            ctx.setFillColor(RGB(0x0F152B).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(bottle)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0x3B4A7C, alpha: 0.62), RGB(0x0D1124), RGB(0x28345C, alpha: 0.68)], start: CGPoint(x: bcx - 106, y: 320), end: CGPoint(x: bcx + 106, y: 320))
            // Shimmering midnight ink pool
            let inkRect = CGRect(x: bcx - 110, y: 215, width: 220, height: 108)
            drawLinearGradient(ctx, colors: [RGB(0x4558B0), RGB(0x161438), RGB(0x08071A)], start: CGPoint(x: bcx, y: inkRect.maxY), end: CGPoint(x: bcx, y: inkRect.minY))
            // Glowing ink meniscus
            ctx.addEllipse(in: CGRect(x: bcx - 92, y: 314, width: 184, height: 18))
            ctx.setFillColor(RGB(0x88A8FF, alpha: 0.42).cg)
            ctx.fillPath()
            // Facet bevel lines
            ctx.move(to: CGPoint(x: bcx - 36, y: 368))
            ctx.addLine(to: CGPoint(x: bcx - 54, y: 222))
            ctx.move(to: CGPoint(x: bcx + 36, y: 368))
            ctx.addLine(to: CGPoint(x: bcx + 54, y: 222))
            ctx.setStrokeColor(RGB(0xBACFFF, alpha: 0.25).cg)
            ctx.setLineWidth(2.4)
            ctx.strokePath()
            ctx.restoreGState()

            ctx.addPath(bottle)
            ctx.setStrokeColor(RGB(0xA6C0FF, alpha: 0.48).cg)
            ctx.setLineWidth(2.6)
            ctx.strokePath()

            // Brass bottle collar
            let collar = CGPath(roundedRect: CGRect(x: bcx - 42, y: 404, width: 84, height: 22), cornerWidth: 6, cornerHeight: 6, transform: nil)
            ctx.saveGState()
            ctx.addPath(collar)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xF5D282), RGB(0x9E6F2D), RGB(0x5B3C12)], start: CGPoint(x: bcx - 42, y: 415), end: CGPoint(x: bcx + 42, y: 415))
            ctx.restoreGState()

            // Sweeping raven feather quill dipped toward bottle neck
            ctx.saveGState()
            ctx.translateBy(x: 422, y: 412)
            ctx.rotate(by: -0.68)

            // Outer luminescent halo around feather
            drawMistWisp(ctx, center: CGPoint(x: 0, y: 180), width: 170, height: 340, color: RGB(0x7DA8FF), alpha: 0.28)

            let vane = CGMutablePath()
            vane.move(to: CGPoint(x: 0, y: 44))
            vane.addCurve(to: CGPoint(x: -54, y: 210), control1: CGPoint(x: -58, y: 92), control2: CGPoint(x: -74, y: 162))
            vane.addCurve(to: CGPoint(x: 0, y: 344), control1: CGPoint(x: -44, y: 268), control2: CGPoint(x: -22, y: 318))
            vane.addCurve(to: CGPoint(x: 50, y: 218), control1: CGPoint(x: 34, y: 312), control2: CGPoint(x: 62, y: 268))
            vane.addCurve(to: CGPoint(x: 0, y: 44), control1: CGPoint(x: 46, y: 148), control2: CGPoint(x: 24, y: 88))
            vane.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 14, color: RGB(0x000000, alpha: 0.55).cg)
            ctx.addPath(vane)
            ctx.setFillColor(RGB(0x161B38).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(vane)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0x5BD8FF), RGB(0x5E63E8), RGB(0x231A4E), RGB(0x0D0F24)],
                start: CGPoint(x: -44, y: 332),
                end: CGPoint(x: 48, y: 58)
            )
            // Subtle feather barb grooves
            ctx.setStrokeColor(RGB(0x0C0F21, alpha: 0.52).cg)
            ctx.setLineWidth(2.4)
            for i in 0..<18 {
                let fy = 74 + CGFloat(i) * 14
                ctx.move(to: CGPoint(x: 0, y: fy - 8))
                ctx.addLine(to: CGPoint(x: -64, y: fy + 20))
                ctx.move(to: CGPoint(x: 0, y: fy - 8))
                ctx.addLine(to: CGPoint(x: 58, y: fy + 16))
            }
            ctx.strokePath()
            ctx.restoreGState()

            // Luminous moonlit rim on feather vane
            drawGlowStroke(ctx, path: vane, color: RGB(0x7EC8FF), outerWidth: 8, midWidth: 3.4, coreWidth: 1.4, outerAlpha: 0.25, midAlpha: 0.65, coreColor: RGB(0xE8F6FF))

            // Central rachis shaft extending into nib
            let shaft = CGMutablePath()
            shaft.move(to: CGPoint(x: 0, y: -16))
            shaft.addQuadCurve(to: CGPoint(x: 0, y: 342), control: CGPoint(x: -6, y: 180))
            drawGlowStroke(ctx, path: shaft, color: RGB(0xDCEEFF), outerWidth: 7, midWidth: 4, coreWidth: 2.2, outerAlpha: 0.22, midAlpha: 0.85, coreColor: RGB(0xFFFFFF))
            ctx.restoreGState()

            drawFourPointStar(ctx, center: CGPoint(x: 642, y: 632), radius: 20, color: RGB(0xB8E0FF))
            drawStardust(ctx, rect: CGRect(x: 340, y: 260, width: 460, height: 390), count: 24, seed: 2602, color: RGB(0x94C6FF), secondary: RGB(0xFFFFFF))
        }

        return ctx.makeImage()!
    }

    // MARK: - 9. Rune Circle (Obsidian slate + geometric gold alchemy hexagram/ring)

    private static func renderAltar() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x282118), RGB(0x0E0B07)],
            frontColors: [RGB(0x1C1B1E), RGB(0x111013), RGB(0x080709)],
            rimAlpha: 0.26,
            frontTopGlow: RGB(0xF5BE4E, alpha: 0.22),
            frontTopGlowCenter: CGPoint(x: 512, y: 432),
            frontTopGlowRadius: 430,
            peekingSheets: true,
            sheetTint: RGB(0x1A1611),
            sheetEdgeGlow: RGB(0xE8B44A)
        ) { ctx, _ in
            addSubtleNoise(ctx, rect: frontRect, opacity: 0.085, seed: 2701)

            // Carved obsidian fracture seams
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.45).cg)
            ctx.setLineWidth(2.4)
            ctx.move(to: CGPoint(x: 112, y: 618))
            ctx.addLine(to: CGPoint(x: 186, y: 540))
            ctx.addLine(to: CGPoint(x: 244, y: 552))
            ctx.move(to: CGPoint(x: 912, y: 246))
            ctx.addLine(to: CGPoint(x: 822, y: 312))
            ctx.addLine(to: CGPoint(x: 786, y: 276))
            ctx.strokePath()
            ctx.restoreGState()

            let ac = CGPoint(x: 512, y: 432)
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFE07D, alpha: 0.34), RGB(0xCC7F22, alpha: 0.14), RGB(0x000000, alpha: 0.0)],
                center: ac,
                radius: 268
            )

            // Triple concentric alchemy rings
            for (r, w) in [(CGFloat(226), CGFloat(3.4)), (192, 2.2), (108, 2.6)] {
                let rp = CGMutablePath()
                rp.addEllipse(in: CGRect(x: ac.x - r, y: ac.y - r, width: r * 2, height: r * 2))
                drawGlowStroke(ctx, path: rp, color: RGB(0xF5BC47), outerWidth: w * 4.5, midWidth: w * 2.0, coreWidth: w * 0.85, outerAlpha: 0.22, midAlpha: 0.68, coreColor: RGB(0xFFF3C4))
            }

            // Degree tick marks between 192 and 226
            ctx.saveGState()
            for i in 0..<24 {
                let a = CGFloat(i) * (2.0 * CGFloat.pi / 24.0)
                ctx.move(to: CGPoint(x: ac.x + cos(a) * 195, y: ac.y + sin(a) * 195))
                ctx.addLine(to: CGPoint(x: ac.x + cos(a) * 223, y: ac.y + sin(a) * 223))
            }
            ctx.setStrokeColor(RGB(0xFFD575, alpha: 0.62).cg)
            ctx.setLineWidth(1.8)
            ctx.strokePath()
            ctx.restoreGState()

            // Interlocking gold hexagram (two equilateral triangles)
            let hexR: CGFloat = 190
            var triUp: [CGPoint] = []
            var triDown: [CGPoint] = []
            for i in 0..<3 {
                let a1: CGFloat = CGFloat.pi / 2.0 + CGFloat(i) * (2.0 * CGFloat.pi / 3.0)
                let a2: CGFloat = -CGFloat.pi / 2.0 + CGFloat(i) * (2.0 * CGFloat.pi / 3.0)
                triUp.append(CGPoint(x: ac.x + cos(a1) * hexR, y: ac.y + sin(a1) * hexR))
                triDown.append(CGPoint(x: ac.x + cos(a2) * hexR, y: ac.y + sin(a2) * hexR))
            }
            drawGlowStroke(ctx, path: poly(triUp), color: RGB(0xF2B844), outerWidth: 11, midWidth: 5, coreWidth: 2.2, outerAlpha: 0.24, midAlpha: 0.72, coreColor: RGB(0xFFF2BE))
            drawGlowStroke(ctx, path: poly(triDown), color: RGB(0xF2B844), outerWidth: 11, midWidth: 5, coreWidth: 2.2, outerAlpha: 0.24, midAlpha: 0.72, coreColor: RGB(0xFFF2BE))

            // 6 hexagram vertex seal circles
            for pt in triUp + triDown {
                ctx.addEllipse(in: CGRect(x: pt.x - 14, y: pt.y - 14, width: 28, height: 28))
                ctx.setFillColor(RGB(0x161417).cg)
                ctx.fillPath()
                ctx.addEllipse(in: CGRect(x: pt.x - 14, y: pt.y - 14, width: 28, height: 28))
                ctx.setStrokeColor(RGB(0xFFE08C).cg)
                ctx.setLineWidth(2.4)
                ctx.strokePath()
                ctx.addEllipse(in: CGRect(x: pt.x - 4.5, y: pt.y - 4.5, width: 9, height: 9))
                ctx.setFillColor(RGB(0xFFF4C8).cg)
                ctx.fillPath()
            }

            // Inner glowing diamond + sun dot
            let centerDia = poly([
                CGPoint(x: ac.x, y: ac.y + 62),
                CGPoint(x: ac.x + 62, y: ac.y),
                CGPoint(x: ac.x, y: ac.y - 62),
                CGPoint(x: ac.x - 62, y: ac.y),
            ])
            drawGlowStroke(ctx, path: centerDia, color: RGB(0xFFC24D), outerWidth: 10, midWidth: 4.5, coreWidth: 2.0, outerAlpha: 0.26, midAlpha: 0.72, coreColor: RGB(0xFFF7D6))
            drawFourPointStar(ctx, center: ac, radius: 42, color: RGB(0xFFE696), alpha: 0.96)
            drawStardust(ctx, rect: CGRect(x: 220, y: 200, width: 584, height: 470), count: 22, seed: 2702, color: RGB(0xFFE088))
        }

        return ctx.makeImage()!
    }

    // MARK: - 10. Cinder (Charred basalt cracks + glowing magenta-orange embers)

    private static func renderEmber() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x36141F), RGB(0x14060A)],
            frontColors: [RGB(0x231E22), RGB(0x141115), RGB(0x0B090C)],
            rimAlpha: 0.22,
            frontTopGlow: RGB(0xFF427A, alpha: 0.24),
            frontTopGlowCenter: CGPoint(x: 512, y: 410),
            frontTopGlowRadius: 430,
            peekingSheets: true,
            sheetTint: RGB(0x1F1218),
            sheetEdgeGlow: RGB(0xFF6B3D)
        ) { ctx, _ in
            addSubtleNoise(ctx, rect: frontRect, opacity: 0.11, seed: 2801)
            drawPebbleLeatherTexture(ctx, rect: frontRect, opacity: 0.14, seed: 2802)

            let hc = CGPoint(x: 512, y: 406)
            // Deep volcanic under-glow
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFF9F38, alpha: 0.45), RGB(0xFF2E6E, alpha: 0.28), RGB(0x000000, alpha: 0.0)],
                center: hc,
                radius: 300
            )

            // Branching fissure cracks radiating across charred basalt
            let fissures: [[CGPoint]] = [
                [hc, CGPoint(x: 462, y: 466), CGPoint(x: 382, y: 504), CGPoint(x: 312, y: 576), CGPoint(x: 244, y: 632)],
                [CGPoint(x: 382, y: 504), CGPoint(x: 332, y: 472), CGPoint(x: 256, y: 486)],
                [hc, CGPoint(x: 572, y: 454), CGPoint(x: 646, y: 516), CGPoint(x: 724, y: 562), CGPoint(x: 816, y: 584)],
                [CGPoint(x: 646, y: 516), CGPoint(x: 622, y: 588), CGPoint(x: 644, y: 646)],
                [hc, CGPoint(x: 446, y: 344), CGPoint(x: 356, y: 320), CGPoint(x: 274, y: 268), CGPoint(x: 196, y: 244)],
                [CGPoint(x: 356, y: 320), CGPoint(x: 342, y: 246)],
                [hc, CGPoint(x: 578, y: 348), CGPoint(x: 668, y: 324), CGPoint(x: 742, y: 264), CGPoint(x: 822, y: 226)],
                [CGPoint(x: 668, y: 324), CGPoint(x: 748, y: 368), CGPoint(x: 818, y: 362)],
                [hc, CGPoint(x: 522, y: 508), CGPoint(x: 496, y: 588), CGPoint(x: 518, y: 648)],
                [hc, CGPoint(x: 504, y: 314), CGPoint(x: 526, y: 236), CGPoint(x: 494, y: 184)],
            ]

            // Scorched dark crack lip
            for pts in fissures {
                let p = poly(pts, closed: false)
                ctx.saveGState()
                ctx.addPath(p)
                ctx.setStrokeColor(RGB(0x060407, alpha: 0.92).cg)
                ctx.setLineWidth(18)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                ctx.strokePath()
                ctx.restoreGState()
            }

            // Outer magenta glow bleed
            for (idx, pts) in fissures.enumerated() {
                let p = poly(pts, closed: false)
                drawGlowStroke(
                    ctx,
                    path: p,
                    color: idx % 2 == 0 ? RGB(0xFF2E6E) : RGB(0xFF6B2B),
                    outerWidth: 26,
                    midWidth: 9.5,
                    coreWidth: 3.4,
                    outerAlpha: 0.30,
                    midAlpha: 0.78,
                    coreColor: RGB(0xFFE8A3)
                )
            }

            // Glowing molten hearth core
            let heart = poly([
                CGPoint(x: hc.x - 36, y: hc.y + 18),
                CGPoint(x: hc.x + 8, y: hc.y + 42),
                CGPoint(x: hc.x + 42, y: hc.y - 6),
                CGPoint(x: hc.x + 12, y: hc.y - 36),
                CGPoint(x: hc.x - 30, y: hc.y - 18),
            ])
            ctx.saveGState()
            ctx.addPath(heart)
            ctx.clip()
            drawRadialGradient(ctx, colors: [RGB(0xFFF6C8), RGB(0xFF8C2B), RGB(0xFF296D)], center: hc, radius: 52)
            ctx.restoreGState()

            // Rising glowing ash embers
            var rng = RNG(state: 2803)
            for _ in 0..<42 {
                let ex = rng.range(180, 844)
                let ey = rng.range(220, 688)
                let er = rng.range(1.6, 5.2)
                let col = rng.unit() > 0.45 ? RGB(0xFF8F38) : RGB(0xFF3E78)
                drawRadialGradient(ctx, colors: [col.alpha(0.75), col.alpha(0.0)], center: CGPoint(x: ex, y: ey), radius: er * 3.4)
                ctx.addEllipse(in: CGRect(x: ex - er * 0.6, y: ey - er * 0.6, width: er * 1.2, height: er * 1.2))
                ctx.setFillColor(RGB(0xFFF3C9, alpha: 0.92).cg)
                ctx.fillPath()
            }
        }

        return ctx.makeImage()!
    }

    // MARK: - Cover Renderer (1200x720)

    private static func renderDarkSorceryCover(images: [CGImage]) -> CGImage {
        let w = 1200
        let h = 720
        let ctx = makeRectContext(width: w, height: h)

        drawLinearGradient(
            ctx,
            colors: [RGB(0x1C0E2B), RGB(0x0B0613)],
            start: CGPoint(x: 0, y: CGFloat(h)),
            end: CGPoint(x: CGFloat(w), y: 0)
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xB13EFF, alpha: 0.36), RGB(0xB13EFF, alpha: 0.0)],
            center: CGPoint(x: CGFloat(w) * 0.50, y: CGFloat(h) * 0.54),
            radius: 540
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFF3B5C, alpha: 0.22), RGB(0x000000, alpha: 0.0)],
            center: CGPoint(x: CGFloat(w) * 0.80, y: CGFloat(h) * 0.62),
            radius: 360
        )

        // Subtle giant arcane circle watermark behind folders
        let cc = CGPoint(x: CGFloat(w) * 0.5, y: CGFloat(h) * 0.5)
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: cc.x - 270, y: cc.y - 270, width: 540, height: 540))
        ctx.setStrokeColor(RGB(0xE8B465, alpha: 0.16).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.addEllipse(in: CGRect(x: cc.x - 246, y: cc.y - 246, width: 492, height: 492))
        ctx.setStrokeColor(RGB(0xCC7BFF, alpha: 0.18).cg)
        ctx.setLineWidth(1.5)
        ctx.setLineDash(phase: 0, lengths: [10, 14])
        ctx.strokePath()
        ctx.restoreGState()

        drawStardust(ctx, rect: CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h)), count: 48, seed: 2901, color: RGB(0xE7B8FF), secondary: RGB(0xFFD58C))

        let placements: [(x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
            (315, 318, 390, 0.14),
            (885, 318, 390, -0.14),
            (600, 358, 456, 0.0),
        ]
        for (idx, p) in placements.enumerated() where idx < images.count {
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: p.y)
            ctx.rotate(by: p.angle)
            ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 38, color: RGB(0x000000, alpha: 0.42).cg)
            ctx.draw(images[idx], in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
            ctx.restoreGState()
        }

        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h)), opacity: 0.04, seed: 2902)
        return ctx.makeImage()!
    }
}
