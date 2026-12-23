import AppKit
import CoreGraphics
import Foundation

enum NightCityPack {
    private static let packID = "pack-night-city"
    private static let categoryName = "Night City"

    private struct IconDef {
        let id: String
        let name: String
        let render: () -> CGImage
    }

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let defs: [IconDef] = [
            IconDef(id: "city-skyline", name: "Skyline", render: renderSkyline),
            IconDef(id: "city-synth", name: "Synthwave", render: renderSynthwave),
            IconDef(id: "city-neon", name: "Neon Alley", render: renderNeonAlley),
            IconDef(id: "city-metro", name: "Subway", render: renderMetro),
            IconDef(id: "city-bridge", name: "Harbor Bridge", render: renderBridge),
            IconDef(id: "city-rooftop", name: "Penthouse", render: renderRooftop),
            IconDef(id: "city-rain", name: "Midnight Rain", render: renderRain),
            IconDef(id: "city-highway", name: "Overpass", render: renderHighway),
            IconDef(id: "city-arcade", name: "Late Arcade", render: renderArcade),
            IconDef(id: "city-beacon", name: "Radio Tower", render: renderBeacon),
        ]

        let iconDir = resourcesDir.appendingPathComponent("IconPacks/NightCity")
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
                imagePath: "IconPacks/NightCity/\(def.id).png",
                isPaid: true
            ))
            rendered.append((def.id, img))
            byID[def.id] = img
        }

        let coverImages = [byID["city-skyline"], byID["city-neon"], byID["city-synth"]].compactMap { $0 }
        let cover = renderNightCityCover(images: coverImages)
        try savePNG(cover, to: coversDir.appendingPathComponent("night-city-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: categoryName,
            description: "Ten neon-lit urban folders inspired by rain-slicked rooftops, synthwave highways, transit maps, and midnight towers.",
            coverImagePath: "IconPacks/Covers/night-city-cover.png",
            isPaid: true,
            sortOrder: 20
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
        rimAlpha: CGFloat = 0.28,
        peekingSheets: Bool = true,
        sheetTint: RGB = RGB(0x161D35),
        sheetEdgeGlow: RGB? = nil,
        frontDecor: (CGContext) -> Void
    ) {
        drawAmbientFolderShadow(ctx)

        let back = folderBackPath()
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: backColors,
            start: CGPoint(x: 240, y: tabTopY),
            end: CGPoint(x: 780, y: folderBottom)
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.36)],
            center: CGPoint(x: 420, y: 660),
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
            colors: [RGB(0x000000, alpha: 0.50), RGB(0x000000, alpha: 0.0)],
            start: CGPoint(x: 512, y: folderFrontTop + 26),
            end: CGPoint(x: 512, y: folderFrontTop - 22)
        )
        ctx.restoreGState()

        if peekingSheets {
            let p1 = CGRect(x: 136, y: 600, width: 736, height: 158)
            let sp1 = CGPath(roundedRect: p1, cornerWidth: 18, cornerHeight: 18, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 10, color: RGB(0x000000, alpha: 0.42).cg)
            ctx.addPath(sp1)
            ctx.setFillColor(sheetTint.blended(with: RGB(0x000000), amount: 0.25).cg)
            ctx.fillPath()
            if let g = sheetEdgeGlow {
                ctx.addPath(sp1)
                ctx.setStrokeColor(g.alpha(0.36).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
            }
            ctx.restoreGState()

            let p2 = CGRect(x: 170, y: 606, width: 678, height: 138)
            let sp2 = CGPath(roundedRect: p2, cornerWidth: 16, cornerHeight: 16, transform: nil)
            ctx.saveGState()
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
                ctx.setStrokeColor(g.alpha(0.28).cg)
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
        frontDecor(ctx)
        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: rimAlpha, borderAlpha: rimAlpha * 0.55)
    }

    private static func drawNeonPath(
        _ ctx: CGContext,
        path: CGPath,
        color: RGB,
        outerWidth: CGFloat = 22,
        midWidth: CGFloat = 9,
        coreWidth: CGFloat = 3.2,
        coreColor: RGB = RGB(0xFFFFFF)
    ) {
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        ctx.addPath(path)
        ctx.setStrokeColor(color.alpha(0.22).cg)
        ctx.setLineWidth(outerWidth)
        ctx.strokePath()

        ctx.addPath(path)
        ctx.setStrokeColor(color.alpha(0.68).cg)
        ctx.setLineWidth(midWidth)
        ctx.strokePath()

        ctx.addPath(path)
        ctx.setStrokeColor(coreColor.cg)
        ctx.setLineWidth(coreWidth)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawStars(_ ctx: CGContext, rect: CGRect, count: Int, seed: UInt64, color: RGB = RGB(0xFFFFFF)) {
        var rng = RNG(state: seed)
        ctx.saveGState()
        for _ in 0..<count {
            let x = rng.range(rect.minX, rect.maxX)
            let y = rng.range(rect.minY, rect.maxY)
            let r = rng.range(1.0, 2.8)
            let a = rng.range(0.28, 0.90)
            ctx.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
            ctx.setFillColor(color.alpha(a).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()
    }

    private static func drawWindowGrid(
        _ ctx: CGContext,
        rect: CGRect,
        cols: Int,
        rows: Int,
        padX: CGFloat,
        padY: CGFloat,
        gapX: CGFloat,
        gapY: CGFloat,
        litProb: CGFloat,
        seed: UInt64,
        warm: RGB = RGB(0xFFD67A),
        cool: RGB = RGB(0x74ECFF)
    ) {
        let usableW = rect.width - padX * 2 - gapX * CGFloat(max(0, cols - 1))
        let usableH = rect.height - padY * 2 - gapY * CGFloat(max(0, rows - 1))
        guard cols > 0, rows > 0, usableW > 2, usableH > 2 else { return }
        let cellW = usableW / CGFloat(cols)
        let cellH = usableH / CGFloat(rows)
        var rng = RNG(state: seed)
        for r in 0..<rows {
            for c in 0..<cols {
                if rng.unit() < litProb {
                    let wx = rect.minX + padX + CGFloat(c) * (cellW + gapX)
                    let wy = rect.minY + padY + CGFloat(r) * (cellH + gapY)
                    let col = rng.unit() < 0.72 ? warm : cool
                    ctx.setFillColor(col.alpha(rng.range(0.55, 0.96)).cg)
                    ctx.fill(CGRect(x: wx, y: wy, width: cellW, height: cellH))
                }
            }
        }
    }

    // MARK: - 1. Skyline (Twilight skyscrapers + glowing lit window grids)

    private static func renderSkyline() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x281D52), RGB(0x100E2E)],
            frontColors: [RGB(0x151B3E), RGB(0x36205E), RGB(0xC94C7E)],
            rimAlpha: 0.30,
            peekingSheets: true,
            sheetTint: RGB(0x1B1A3B),
            sheetEdgeGlow: RGB(0xFF7BB5)
        ) { ctx in
            drawStars(ctx, rect: CGRect(x: folderLeft, y: 490, width: frontRect.width, height: 215), count: 44, seed: 3001)
            // Horizon dusk glow
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFF8C6B, alpha: 0.45), RGB(0x9E3EFF, alpha: 0.25), RGB(0x000000, alpha: 0.0)],
                center: CGPoint(x: 512, y: 292),
                radius: 470
            )

            let waterY: CGFloat = 248

            // Distant muted background towers
            let bgTowers: [(CGFloat, CGFloat, CGFloat, UInt32)] = [
                (96, 200, 90, 0x241E4A), (190, 278, 86, 0x1E1A42), (310, 310, 92, 0x221B47),
                (442, 340, 88, 0x201944), (558, 304, 96, 0x251D4A), (692, 326, 86, 0x1F1842),
                (808, 250, 108, 0x241C47),
            ]
            for (x, h, w, hex) in bgTowers {
                ctx.setFillColor(RGB(hex).cg)
                ctx.fill(CGRect(x: x, y: waterY, width: w, height: h))
            }

            // Foreground hero skyscrapers with spires & lit windows
            let towers: [(x: CGFloat, w: CGFloat, h: CGFloat, spire: CGFloat, col: UInt32, lit: CGFloat, seed: UInt64)] = [
                (76, 88, 240, 0, 0x0C1026, 0.34, 3011),
                (160, 104, 320, 48, 0x0F132D, 0.42, 3012),
                (260, 78, 218, 0, 0x0A0D20, 0.38, 3013),
                (334, 118, 372, 62, 0x0D1128, 0.46, 3014),
                (446, 128, 412, 86, 0x0A0E22, 0.50, 3015),
                (570, 96, 294, 0, 0x0E122B, 0.40, 3016),
                (662, 114, 356, 54, 0x0C1026, 0.44, 3017),
                (772, 92, 268, 26, 0x0F132C, 0.36, 3018),
                (860, 90, 224, 0, 0x0A0E22, 0.34, 3019),
            ]
            for t in towers {
                let rect = CGRect(x: t.x, y: waterY, width: t.w, height: t.h)
                ctx.setFillColor(RGB(t.col).cg)
                ctx.fill(rect)
                // Edge cyan/pink rim light
                ctx.setStrokeColor(RGB(0xFF7BB5, alpha: 0.24).cg)
                ctx.setLineWidth(1.8)
                ctx.move(to: CGPoint(x: rect.minX, y: rect.minY))
                ctx.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
                ctx.strokePath()
                ctx.setStrokeColor(RGB(0x52E6FF, alpha: 0.24).cg)
                ctx.move(to: CGPoint(x: rect.maxX, y: rect.minY))
                ctx.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
                ctx.strokePath()

                if t.spire > 0 {
                    // Stepped Art Deco crown + spire needle
                    let crown = CGRect(x: t.x + t.w * 0.2, y: waterY + t.h, width: t.w * 0.6, height: 22)
                    ctx.setFillColor(RGB(t.col).cg)
                    ctx.fill(crown)
                    ctx.setFillColor(RGB(t.col).cg)
                    ctx.fill(CGRect(x: rect.midX - 3, y: crown.maxY, width: 6, height: t.spire))
                    let tip = CGPoint(x: rect.midX, y: crown.maxY + t.spire)
                    drawRadialGradient(ctx, colors: [RGB(0xFF3E6C, alpha: 0.85), RGB(0x000000, alpha: 0.0)], center: tip, radius: 14)
                    ctx.addEllipse(in: CGRect(x: tip.x - 3.5, y: tip.y - 3.5, width: 7, height: 7))
                    ctx.setFillColor(RGB(0xFFE0E6).cg)
                    ctx.fillPath()
                }

                drawWindowGrid(
                    ctx,
                    rect: rect,
                    cols: max(3, Int(t.w / 18)),
                    rows: max(8, Int(t.h / 20)),
                    padX: 10,
                    padY: 14,
                    gapX: 6,
                    gapY: 8,
                    litProb: t.lit,
                    seed: t.seed
                )
            }

            // Waterfront mirror reflection strip
            let waterRect = CGRect(x: folderLeft, y: folderBottom, width: frontRect.width, height: waterY - folderBottom)
            ctx.saveGState()
            ctx.clip(to: waterRect)
            drawLinearGradient(
                ctx,
                colors: [RGB(0x3B1D5A), RGB(0x110F28), RGB(0x080716)],
                start: CGPoint(x: 512, y: waterY),
                end: CGPoint(x: 512, y: folderBottom)
            )
            ctx.restoreGState()
            var rng = RNG(state: 3025)
            for _ in 0..<64 {
                let rx = rng.range(folderLeft + 16, folderRight - 16)
                let ry = rng.range(folderBottom + 8, waterY - 8)
                let rw = rng.range(18, 92)
                let col: RGB = rng.unit() < 0.45 ? RGB(0xFFD166) : (rng.unit() < 0.5 ? RGB(0x52E6FF) : RGB(0xFF5EAA))
                ctx.setFillColor(col.alpha(rng.range(0.14, 0.42)).cg)
                ctx.fill(CGRect(x: rx - rw * 0.5, y: ry, width: rw, height: 3.2))
            }
            // Horizon separator gleam
            ctx.setFillColor(RGB(0xFF88C2, alpha: 0.48).cg)
            ctx.fill(CGRect(x: waterRect.minX, y: waterY - 2, width: waterRect.width, height: 4))
        }

        return ctx.makeImage()!
    }

    // MARK: - 2. Synthwave (Magenta grid horizon + glowing retro sliced sun)

    private static func renderSynthwave() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x381263), RGB(0x14062E)],
            frontColors: [RGB(0x1B073A), RGB(0x54116D), RGB(0xBF287B)],
            rimAlpha: 0.34,
            peekingSheets: true,
            sheetTint: RGB(0x280A4B),
            sheetEdgeGlow: RGB(0xFF47C2)
        ) { ctx in
            let horizonY: CGFloat = 356
            drawStars(ctx, rect: CGRect(x: folderLeft, y: horizonY + 40, width: frontRect.width, height: folderFrontTop - horizonY - 40), count: 52, seed: 3101)

            // Retro sliced sun glow & body
            let sc = CGPoint(x: 512, y: 454)
            let sunR: CGFloat = 166
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFF7B38, alpha: 0.62), RGB(0xFF2896, alpha: 0.30), RGB(0x000000, alpha: 0.0)],
                center: sc,
                radius: 310
            )

            // Widening horizontal synth scanline cutouts using even-odd clip so dusk sky shows seamlessly
            let cuts: [(CGFloat, CGFloat)] = [
                (sc.y - 18, 6), (sc.y - 44, 10), (sc.y - 74, 14),
                (sc.y - 108, 18), (sc.y - 144, 22),
            ]
            let sunMask = CGMutablePath()
            sunMask.addEllipse(in: CGRect(x: sc.x - sunR, y: sc.y - sunR, width: sunR * 2, height: sunR * 2))
            for (cy, ch) in cuts {
                sunMask.addRect(CGRect(x: sc.x - sunR - 2, y: cy - ch * 0.5, width: sunR * 2 + 4, height: ch))
            }

            ctx.saveGState()
            ctx.addPath(sunMask)
            ctx.clip(using: .evenOdd)
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFF375), RGB(0xFF9C2E), RGB(0xFF2B7A), RGB(0x9C1AA8)],
                start: CGPoint(x: sc.x, y: sc.y + sunR),
                end: CGPoint(x: sc.x, y: sc.y - sunR)
            )
            ctx.restoreGState()

            // Faceted purple mountain range silhouette along horizon
            let mtn = poly([
                CGPoint(x: folderLeft, y: horizonY),
                CGPoint(x: 170, y: horizonY + 86),
                CGPoint(x: 248, y: horizonY + 42),
                CGPoint(x: 332, y: horizonY + 112),
                CGPoint(x: 416, y: horizonY + 26),
                CGPoint(x: 492, y: horizonY + 6),
                CGPoint(x: 562, y: horizonY + 12),
                CGPoint(x: 642, y: horizonY + 98),
                CGPoint(x: 726, y: horizonY + 48),
                CGPoint(x: 822, y: horizonY + 108),
                CGPoint(x: folderRight, y: horizonY + 28),
                CGPoint(x: folderRight, y: horizonY),
            ])
            ctx.addPath(mtn)
            ctx.setFillColor(RGB(0x16052D).cg)
            ctx.fillPath()
            ctx.addPath(mtn)
            ctx.setStrokeColor(RGB(0x4DF3FF, alpha: 0.72).cg)
            ctx.setLineWidth(2.6)
            ctx.strokePath()

            // Floor plane gradient + perspective neon magenta grid
            let floorRect = CGRect(x: folderLeft, y: folderBottom, width: frontRect.width, height: horizonY - folderBottom)
            ctx.saveGState()
            ctx.clip(to: floorRect)
            drawLinearGradient(
                ctx,
                colors: [RGB(0x2D064C), RGB(0x120325)],
                start: CGPoint(x: 512, y: horizonY),
                end: CGPoint(x: 512, y: folderBottom)
            )
            ctx.restoreGState()
            // Horizontal receding lines (exponential spacing)
            let gridPath = CGMutablePath()
            for i in 1...10 {
                let t = pow(CGFloat(i) / 10.0, 2.05)
                let y = horizonY - t * floorRect.height
                gridPath.move(to: CGPoint(x: floorRect.minX, y: y))
                gridPath.addLine(to: CGPoint(x: floorRect.maxX, y: y))
            }
            // Vanishing perspective rays
            let vp = CGPoint(x: 512, y: horizonY + 10)
            for i in -7...7 {
                let bx = 512 + CGFloat(i) * 108
                gridPath.move(to: vp)
                gridPath.addLine(to: CGPoint(x: bx, y: folderBottom))
            }
            ctx.saveGState()
            ctx.addRect(floorRect)
            ctx.clip()
            drawNeonPath(ctx, path: gridPath, color: RGB(0xFF28B5), outerWidth: 10, midWidth: 4, coreWidth: 1.5, coreColor: RGB(0xFFC2F0))
            ctx.restoreGState()

            // Hot cyan horizon laser bar
            let hLine = CGMutablePath()
            hLine.move(to: CGPoint(x: folderLeft, y: horizonY))
            hLine.addLine(to: CGPoint(x: folderRight, y: horizonY))
            drawNeonPath(ctx, path: hLine, color: RGB(0x3CF7FF), outerWidth: 18, midWidth: 7, coreWidth: 2.5)
        }

        return ctx.makeImage()!
    }

    // MARK: - 3. Neon Alley (Deep navy rain streaks + glowing pink/cyan sign tubes)

    private static func renderNeonAlley() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x142048), RGB(0x060A1E)],
            frontColors: [RGB(0x0B1330), RGB(0x070B1E), RGB(0x040712)],
            rimAlpha: 0.30,
            peekingSheets: true,
            sheetTint: RGB(0x10183A),
            sheetEdgeGlow: RGB(0x3CF2FF)
        ) { ctx in
            // Alley side building silhouettes
            ctx.setFillColor(RGB(0x080D24).cg)
            ctx.fill(CGRect(x: folderLeft, y: folderBottom, width: 170, height: frontRect.height))
            ctx.fill(CGRect(x: folderRight - 170, y: folderBottom, width: 170, height: frontRect.height))

            // Ambient pink & cyan alley spill glow
            drawRadialGradient(ctx, colors: [RGB(0xFF2E97, alpha: 0.34), RGB(0x000000, alpha: 0.0)], center: CGPoint(x: 342, y: 492), radius: 290)
            drawRadialGradient(ctx, colors: [RGB(0x2BF0FF, alpha: 0.30), RGB(0x000000, alpha: 0.0)], center: CGPoint(x: 682, y: 446), radius: 290)

            // Vertical wet street floor with reflections
            let streetY: CGFloat = 248
            ctx.saveGState()
            ctx.clip(to: CGRect(x: folderLeft, y: folderBottom, width: frontRect.width, height: streetY - folderBottom))
            drawLinearGradient(
                ctx,
                colors: [RGB(0x161436), RGB(0x080716)],
                start: CGPoint(x: 512, y: streetY),
                end: CGPoint(x: 512, y: folderBottom)
            )
            ctx.restoreGState()
            // Pink & cyan wet puddle reflections
            drawRadialGradient(ctx, colors: [RGB(0xFF3DA6, alpha: 0.42), RGB(0x000000, alpha: 0.0)], center: CGPoint(x: 360, y: 200), radius: 190)
            drawRadialGradient(ctx, colors: [RGB(0x2CEEFF, alpha: 0.40), RGB(0x000000, alpha: 0.0)], center: CGPoint(x: 660, y: 196), radius: 190)

            // Dark steel sign housings
            let signLeft = CGRect(x: 222, y: 348, width: 112, height: 286)
            let signTop = CGRect(x: 392, y: 506, width: 288, height: 108)
            let signRight = CGRect(x: 696, y: 318, width: 106, height: 238)
            for s in [signLeft, signTop, signRight] {
                let sp = CGPath(roundedRect: s, cornerWidth: 16, cornerHeight: 16, transform: nil)
                ctx.addPath(sp)
                ctx.setFillColor(RGB(0x0D1124).cg)
                ctx.fillPath()
                ctx.addPath(sp)
                ctx.setStrokeColor(RGB(0x2B3354).cg)
                ctx.setLineWidth(4)
                ctx.strokePath()
            }

            // Neon tubes inside left vertical sign (Hot Pink)
            let pinkFrame = CGPath(roundedRect: signLeft.insetBy(dx: 12, dy: 12), cornerWidth: 10, cornerHeight: 10, transform: nil)
            drawNeonPath(ctx, path: pinkFrame, color: RGB(0xFF2896), outerWidth: 26, midWidth: 10, coreWidth: 3.4)
            let pinkGlyphs = CGMutablePath()
            for row in 0..<4 {
                let y = signLeft.maxY - 52 - CGFloat(row) * 58
                pinkGlyphs.move(to: CGPoint(x: signLeft.midX - 24, y: y))
                pinkGlyphs.addLine(to: CGPoint(x: signLeft.midX + 24, y: y))
                if row % 2 == 0 {
                    pinkGlyphs.move(to: CGPoint(x: signLeft.midX, y: y + 18))
                    pinkGlyphs.addLine(to: CGPoint(x: signLeft.midX, y: y - 18))
                } else {
                    pinkGlyphs.addEllipse(in: CGRect(x: signLeft.midX - 16, y: y - 16, width: 32, height: 32))
                }
            }
            drawNeonPath(ctx, path: pinkGlyphs, color: RGB(0xFF47B3), outerWidth: 16, midWidth: 6.5, coreWidth: 2.2)

            // Neon tubes inside center top sign (Electric Cyan)
            let cyanFrame = CGPath(roundedRect: signTop.insetBy(dx: 12, dy: 12), cornerWidth: 10, cornerHeight: 10, transform: nil)
            drawNeonPath(ctx, path: cyanFrame, color: RGB(0x24F2FF), outerWidth: 26, midWidth: 10, coreWidth: 3.4)
            let bars = CGMutablePath()
            bars.move(to: CGPoint(x: signTop.minX + 42, y: signTop.midY + 12))
            bars.addLine(to: CGPoint(x: signTop.maxX - 42, y: signTop.midY + 12))
            bars.move(to: CGPoint(x: signTop.minX + 42, y: signTop.midY - 14))
            bars.addLine(to: CGPoint(x: signTop.maxX - 96, y: signTop.midY - 14))
            drawNeonPath(ctx, path: bars, color: RGB(0x30F6FF), outerWidth: 16, midWidth: 7, coreWidth: 2.4)

            // Neon tubes inside right vertical sign (Amber-Pink)
            let rightFrame = CGPath(roundedRect: signRight.insetBy(dx: 12, dy: 12), cornerWidth: 10, cornerHeight: 10, transform: nil)
            drawNeonPath(ctx, path: rightFrame, color: RGB(0xFF7B3B), outerWidth: 22, midWidth: 9, coreWidth: 3.0)
            let arrow = poly([
                CGPoint(x: signRight.midX - 18, y: signRight.midY + 26),
                CGPoint(x: signRight.midX + 18, y: signRight.midY),
                CGPoint(x: signRight.midX - 18, y: signRight.midY - 26),
            ], closed: false)
            drawNeonPath(ctx, path: arrow, color: RGB(0xFF47C2), outerWidth: 18, midWidth: 7, coreWidth: 2.4)

            // Distant alley cyan center doorway glow
            let door = CGPath(roundedRect: CGRect(x: 454, y: streetY, width: 116, height: 158), cornerWidth: 8, cornerHeight: 8, transform: nil)
            drawNeonPath(ctx, path: door, color: RGB(0x7A5CFF), outerWidth: 18, midWidth: 7, coreWidth: 2.2)

            // Diagonal falling rain streaks catching neon glints
            var rng = RNG(state: 3201)
            ctx.saveGState()
            ctx.setLineCap(.round)
            for _ in 0..<72 {
                let x = rng.range(folderLeft + 10, folderRight - 10)
                let y = rng.range(folderBottom + 16, folderFrontTop - 10)
                let len = rng.range(26, 68)
                let col: RGB = x < 480 ? RGB(0xFFA8D6) : RGB(0x9BF6FF)
                ctx.setStrokeColor(col.alpha(rng.range(0.14, 0.34)).cg)
                ctx.setLineWidth(rng.range(1.2, 2.2))
                ctx.move(to: CGPoint(x: x, y: y))
                ctx.addLine(to: CGPoint(x: x - len * 0.16, y: y - len))
                ctx.strokePath()
            }
            ctx.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 4. Subway (Sleek obsidian + bright transit route lines)

    private static func renderMetro() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x1E2430), RGB(0x0B0E14)],
            frontColors: [RGB(0x161922), RGB(0x0E1017), RGB(0x080A0F)],
            rimAlpha: 0.28,
            peekingSheets: true,
            sheetTint: RGB(0x181C26),
            sheetEdgeGlow: RGB(0x38D9FF)
        ) { ctx in
            // Subtle architectural transit map grid
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.045).cg)
            ctx.setLineWidth(1.2)
            var gx = folderLeft + 44
            while gx < folderRight {
                ctx.move(to: CGPoint(x: gx, y: folderBottom))
                ctx.addLine(to: CGPoint(x: gx, y: folderFrontTop))
                gx += 56
            }
            var gy = folderBottom + 44
            while gy < folderFrontTop {
                ctx.move(to: CGPoint(x: folderLeft, y: gy))
                ctx.addLine(to: CGPoint(x: folderRight, y: gy))
                gy += 56
            }
            ctx.strokePath()
            ctx.restoreGState()

            let lines: [([CGPoint], RGB)] = [
                // Electric Cyan Express
                ([CGPoint(x: 92, y: 540), CGPoint(x: 312, y: 540), CGPoint(x: 424, y: 428), CGPoint(x: 696, y: 428), CGPoint(x: 822, y: 554), CGPoint(x: 938, y: 554)], RGB(0x18D8FF)),
                // Crimson Core Line
                ([CGPoint(x: 158, y: 692), CGPoint(x: 302, y: 548), CGPoint(x: 302, y: 316), CGPoint(x: 432, y: 186), CGPoint(x: 934, y: 186)], RGB(0xFF3E64)),
                // Amber Cross-Town
                ([CGPoint(x: 96, y: 298), CGPoint(x: 526, y: 298), CGPoint(x: 656, y: 428), CGPoint(x: 656, y: 688)], RGB(0xFFB72B)),
                // Emerald Loop Line
                ([CGPoint(x: 242, y: 162), CGPoint(x: 424, y: 344), CGPoint(x: 424, y: 576), CGPoint(x: 536, y: 688)], RGB(0x28E08A)),
                // Violet Airport Spur
                ([CGPoint(x: 532, y: 428), CGPoint(x: 662, y: 298), CGPoint(x: 932, y: 298)], RGB(0xB15EFF)),
            ]

            for (pts, col) in lines {
                let p = poly(pts, closed: false)
                ctx.saveGState()
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                ctx.addPath(p)
                ctx.setStrokeColor(col.alpha(0.24).cg)
                ctx.setLineWidth(30)
                ctx.strokePath()
                ctx.addPath(p)
                ctx.setStrokeColor(col.cg)
                ctx.setLineWidth(14)
                ctx.strokePath()
                ctx.restoreGState()
            }

            // White interchange rings at junctions
            let hubs: [(CGPoint, CGFloat)] = [
                (CGPoint(x: 302, y: 540), 22),
                (CGPoint(x: 424, y: 428), 24),
                (CGPoint(x: 656, y: 428), 22),
                (CGPoint(x: 424, y: 298), 19),
                (CGPoint(x: 532, y: 428), 18),
                (CGPoint(x: 662, y: 298), 18),
                (CGPoint(x: 302, y: 298), 18),
            ]
            for (pt, r) in hubs {
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 6, color: RGB(0x000000, alpha: 0.65).cg)
                ctx.addEllipse(in: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                ctx.setFillColor(RGB(0xFFFFFF).cg)
                ctx.fillPath()
                ctx.restoreGState()
                ctx.addEllipse(in: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                ctx.setStrokeColor(RGB(0x0B0E14).cg)
                ctx.setLineWidth(6)
                ctx.strokePath()
            }

            // Regular line station dots
            let stops: [(CGPoint, RGB)] = [
                (CGPoint(x: 190, y: 540), RGB(0x18D8FF)),
                (CGPoint(x: 878, y: 554), RGB(0x18D8FF)),
                (CGPoint(x: 230, y: 620), RGB(0xFF3E64)),
                (CGPoint(x: 786, y: 186), RGB(0xFF3E64)),
                (CGPoint(x: 656, y: 584), RGB(0xFFB72B)),
                (CGPoint(x: 424, y: 520), RGB(0x28E08A)),
                (CGPoint(x: 816, y: 298), RGB(0xB15EFF)),
            ]
            for (pt, col) in stops {
                ctx.addEllipse(in: CGRect(x: pt.x - 10, y: pt.y - 10, width: 20, height: 20))
                ctx.setFillColor(RGB(0x0E1017).cg)
                ctx.fillPath()
                ctx.addEllipse(in: CGRect(x: pt.x - 10, y: pt.y - 10, width: 20, height: 20))
                ctx.setStrokeColor(col.cg)
                ctx.setLineWidth(4.5)
                ctx.strokePath()
            }

            // Subtle corner transit line legend dots
            let badgeRect = CGRect(x: 120, y: 190, width: 146, height: 42)
            let bp = CGPath(roundedRect: badgeRect, cornerWidth: 12, cornerHeight: 12, transform: nil)
            ctx.addPath(bp)
            ctx.setFillColor(RGB(0x0B0D14, alpha: 0.85).cg)
            ctx.fillPath()
            ctx.addPath(bp)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.16).cg)
            ctx.setLineWidth(1.5)
            ctx.strokePath()
            for (i, c) in [0x18D8FF, 0xFF3E64, 0xFFB72B, 0x28E08A, 0xB15EFF].enumerated() {
                let dx = badgeRect.minX + 20 + CGFloat(i) * 26
                ctx.addEllipse(in: CGRect(x: dx - 7.5, y: badgeRect.midY - 7.5, width: 15, height: 15))
                ctx.setFillColor(RGB(UInt32(c)).cg)
                ctx.fillPath()
            }
        }

        return ctx.makeImage()!
    }

    // MARK: - 5. Harbor Bridge (Suspension cables + glowing water reflections)

    private static func renderBridge() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x162547), RGB(0x070C1F)],
            frontColors: [RGB(0x0A122C), RGB(0x191B45), RGB(0x2F1E4F)],
            rimAlpha: 0.28,
            peekingSheets: true,
            sheetTint: RGB(0x101836),
            sheetEdgeGlow: RGB(0xFFD06A)
        ) { ctx in
            let waterY: CGFloat = 294
            drawStars(ctx, rect: CGRect(x: folderLeft, y: 420, width: frontRect.width, height: 280), count: 40, seed: 3301)

            // Distant harbor horizon glow
            drawRadialGradient(ctx, colors: [RGB(0xFF9E58, alpha: 0.26), RGB(0x52C8FF, alpha: 0.14), RGB(0x000000, alpha: 0.0)], center: CGPoint(x: 512, y: waterY + 20), radius: 460)

            // Harbor water surface
            let waterRect = CGRect(x: folderLeft, y: folderBottom, width: frontRect.width, height: waterY - folderBottom)
            ctx.saveGState()
            ctx.clip(to: waterRect)
            drawLinearGradient(
                ctx,
                colors: [RGB(0x171F48), RGB(0x0A0E24), RGB(0x050712)],
                start: CGPoint(x: 512, y: waterY),
                end: CGPoint(x: 512, y: folderBottom)
            )
            ctx.restoreGState()

            // Suspension bridge main towers
            let t1X: CGFloat = 286
            let t2X: CGFloat = 738
            let deckY: CGFloat = 352
            let towerTopY: CGFloat = 602

            for tx in [t1X, t2X] {
                ctx.setFillColor(RGB(0x090C1E).cg)
                ctx.fill(CGRect(x: tx - 26, y: waterY, width: 14, height: towerTopY - waterY))
                ctx.fill(CGRect(x: tx + 12, y: waterY, width: 14, height: towerTopY - waterY))
                // Cross braces
                for by in [CGFloat(422), 498, 574] {
                    ctx.fill(CGRect(x: tx - 28, y: by, width: 56, height: 12))
                }
                // Aviation lamp on tower peak
                drawRadialGradient(ctx, colors: [RGB(0xFF5277, alpha: 0.85), RGB(0x000000, alpha: 0.0)], center: CGPoint(x: tx, y: towerTopY + 12), radius: 18)
                ctx.addEllipse(in: CGRect(x: tx - 4, y: towerTopY + 8, width: 8, height: 8))
                ctx.setFillColor(RGB(0xFFDDE5).cg)
                ctx.fillPath()
            }

            // Sweeping parabolic main suspension cables
            let cables = CGMutablePath()
            cables.move(to: CGPoint(x: folderLeft, y: 406))
            cables.addQuadCurve(to: CGPoint(x: t1X, y: towerTopY - 6), control: CGPoint(x: 186, y: 452))
            cables.addQuadCurve(to: CGPoint(x: t2X, y: towerTopY - 6), control: CGPoint(x: 512, y: 312))
            cables.addQuadCurve(to: CGPoint(x: folderRight, y: 406), control: CGPoint(x: 838, y: 452))

            drawNeonPath(ctx, path: cables, color: RGB(0xFFD16A), outerWidth: 12, midWidth: 5.5, coreWidth: 2.2, coreColor: RGB(0xFFF6D6))

            // Vertical suspender cables to deck
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xFFD884, alpha: 0.56).cg)
            ctx.setLineWidth(1.6)
            for i in 1..<22 {
                let x = folderLeft + CGFloat(i) * (frontRect.width / 22.0)
                if abs(x - t1X) < 16 || abs(x - t2X) < 16 { continue }
                let cy: CGFloat
                if x < t1X {
                    let t = (x - folderLeft) / (t1X - folderLeft)
                    cy = 406 * (1 - t) * (1 - t) + 2 * 452 * (1 - t) * t + (towerTopY - 6) * t * t
                } else if x < t2X {
                    let t = (x - t1X) / (t2X - t1X)
                    cy = (towerTopY - 6) * (1 - t) * (1 - t) + 2 * 312 * (1 - t) * t + (towerTopY - 6) * t * t
                } else {
                    let t = (x - t2X) / (folderRight - t2X)
                    cy = (towerTopY - 6) * (1 - t) * (1 - t) + 2 * 452 * (1 - t) * t + 406 * t * t
                }
                if cy > deckY {
                    ctx.move(to: CGPoint(x: x, y: cy))
                    ctx.addLine(to: CGPoint(x: x, y: deckY))
                }
            }
            ctx.strokePath()
            ctx.restoreGState()

            // Horizontal illuminated roadway deck
            ctx.setFillColor(RGB(0x090C1C).cg)
            ctx.fill(CGRect(x: folderLeft, y: deckY - 12, width: frontRect.width, height: 18))
            var lx = folderLeft + 26
            while lx < folderRight - 16 {
                drawRadialGradient(ctx, colors: [RGB(0xFFE08C, alpha: 0.85), RGB(0x000000, alpha: 0.0)], center: CGPoint(x: lx, y: deckY + 6), radius: 13)
                ctx.addEllipse(in: CGRect(x: lx - 3, y: deckY + 3, width: 6, height: 6))
                ctx.setFillColor(RGB(0xFFF6DC).cg)
                ctx.fillPath()
                lx += 42
            }

            // Rippled harbor reflections under towers and lamps
            var rng = RNG(state: 3302)
            for _ in 0..<78 {
                let rx = rng.range(folderLeft + 16, folderRight - 16)
                let ry = rng.range(waterRect.minY + 8, waterY - 8)
                let rw = rng.range(16, 86)
                let col: RGB = abs(rx - t1X) < 55 || abs(rx - t2X) < 55 ? RGB(0xFFD16A) : (rng.unit() < 0.45 ? RGB(0x64DCFF) : RGB(0xFF7CA8))
                ctx.setFillColor(col.alpha(rng.range(0.14, 0.44)).cg)
                ctx.fill(CGRect(x: rx - rw * 0.5, y: ry, width: rw, height: 3.4))
            }
        }

        return ctx.makeImage()!
    }

    // MARK: - 6. Penthouse (Midnight slate + warm amber horizon)

    private static func renderRooftop() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x2D2A38), RGB(0x131118)],
            frontColors: [RGB(0x1B1D29), RGB(0x3B2B44), RGB(0xD97D42), RGB(0xF6B76B)],
            rimAlpha: 0.28,
            peekingSheets: true,
            sheetTint: RGB(0x262230),
            sheetEdgeGlow: RGB(0xFFB56B)
        ) { ctx in
            let skyBottomY: CGFloat = 290
            drawStars(ctx, rect: CGRect(x: folderLeft, y: 500, width: frontRect.width, height: 205), count: 28, seed: 3401)
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFD47E, alpha: 0.65), RGB(0xF58547, alpha: 0.34), RGB(0x000000, alpha: 0.0)],
                center: CGPoint(x: 512, y: 318),
                radius: 440
            )

            // Tiered twilight distant city skyline
            let skyline: [(CGFloat, CGFloat, CGFloat)] = [
                (90, 96, 130), (190, 82, 180), (284, 112, 152), (402, 76, 224),
                (492, 128, 174), (632, 92, 206), (736, 108, 146), (852, 86, 124),
            ]
            for (x, w, h) in skyline {
                let r = CGRect(x: x, y: skyBottomY, width: w, height: h)
                ctx.setFillColor(RGB(0x1A1624).cg)
                ctx.fill(r)
                drawWindowGrid(ctx, rect: r, cols: 4, rows: max(4, Int(h / 24)), padX: 8, padY: 10, gapX: 6, gapY: 8, litProb: 0.38, seed: UInt64(3410 + Int(x)), warm: RGB(0xFFD884), cool: RGB(0xFFE7B8))
            }

            // Glass balcony balustrade deck below horizon
            ctx.saveGState()
            ctx.clip(to: CGRect(x: folderLeft, y: folderBottom, width: frontRect.width, height: skyBottomY - folderBottom))
            drawLinearGradient(ctx, colors: [RGB(0x231B29), RGB(0x0F0C14)], start: CGPoint(x: 512, y: skyBottomY), end: CGPoint(x: 512, y: folderBottom))
            ctx.restoreGState()
            ctx.setFillColor(RGB(0xFFB56B, alpha: 0.20).cg)
            ctx.fill(CGRect(x: folderLeft, y: 278, width: frontRect.width, height: 12))
            ctx.setStrokeColor(RGB(0xFFE1A8, alpha: 0.55).cg)
            ctx.setLineWidth(3.0)
            ctx.move(to: CGPoint(x: folderLeft, y: 290))
            ctx.addLine(to: CGPoint(x: folderRight, y: 290))
            ctx.strokePath()

            // Sleek architectural panoramic penthouse mullions
            let mullionColor = RGB(0x11121B)
            // Ceiling soffit & warm recessed Cove light strip
            ctx.setFillColor(mullionColor.cg)
            ctx.fill(CGRect(x: folderLeft, y: 626, width: frontRect.width, height: folderFrontTop - 626))
            drawNeonPath(
                ctx,
                path: poly([CGPoint(x: 162, y: 626), CGPoint(x: 862, y: 626)], closed: false),
                color: RGB(0xFFB561),
                outerWidth: 26,
                midWidth: 9,
                coreWidth: 3.0,
                coreColor: RGB(0xFFF3D4)
            )
            // Left/Right side walls and slim vertical mullions
            ctx.setFillColor(mullionColor.cg)
            ctx.fill(CGRect(x: folderLeft, y: folderBottom, width: 64, height: frontRect.height))
            ctx.fill(CGRect(x: folderRight - 64, y: folderBottom, width: 64, height: frontRect.height))
            for mx in [CGFloat(360), 664] {
                ctx.fill(CGRect(x: mx - 11, y: folderBottom, width: 22, height: 626 - folderBottom))
                ctx.setFillColor(RGB(0xFFBF78, alpha: 0.22).cg)
                ctx.fill(CGRect(x: mx + 9, y: skyBottomY, width: 3, height: 626 - skyBottomY))
                ctx.setFillColor(mullionColor.cg)
            }

            // Warm interior floor sheen lines
            for fx in [CGFloat(220), 512, 804] {
                drawRadialGradient(ctx, colors: [RGB(0xFFA952, alpha: 0.24), RGB(0x000000, alpha: 0.0)], center: CGPoint(x: fx, y: 196), radius: 130)
            }
        }

        return ctx.makeImage()!
    }

    // MARK: - 7. Midnight Rain (Dark blue glass + delicate neon bokeh droplets)

    private static func renderRain() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x163257), RGB(0x071226)],
            frontColors: [RGB(0x0C1C3A), RGB(0x12264C), RGB(0x0A152C)],
            rimAlpha: 0.34,
            peekingSheets: true,
            sheetTint: RGB(0x0E2242),
            sheetEdgeGlow: RGB(0x70D8FF)
        ) { ctx in
            // Out-of-focus neon city bokeh orbs behind wet glass
            let bokeh: [(CGFloat, CGFloat, CGFloat, UInt32, CGFloat)] = [
                (212, 536, 92, 0xFF3E9E, 0.26), (344, 420, 118, 0x2CE6FF, 0.24),
                (524, 512, 104, 0xFFB84D, 0.24), (694, 412, 126, 0xFF47C2, 0.26),
                (796, 560, 82, 0x38D6FF, 0.26), (264, 290, 96, 0x6B5CFF, 0.28),
                (612, 268, 108, 0xFFA64D, 0.22), (462, 326, 84, 0xFF4EA6, 0.24),
                (826, 292, 74, 0x32F0FF, 0.22),
            ]
            for (bx, by, br, hex, a) in bokeh {
                drawRadialGradient(ctx, colors: [RGB(hex, alpha: a), RGB(hex, alpha: a * 0.65), RGB(hex, alpha: 0.0)], center: CGPoint(x: bx, y: by), radius: br)
                ctx.addEllipse(in: CGRect(x: bx - br * 0.72, y: by - br * 0.72, width: br * 1.44, height: br * 1.44))
                ctx.setStrokeColor(RGB(hex, alpha: a * 0.55).cg)
                ctx.setLineWidth(3.0)
                ctx.strokePath()
            }

            // Diagonal wet glass reflection veil
            let glass = poly([
                CGPoint(x: folderLeft, y: 310),
                CGPoint(x: 420, y: folderFrontTop),
                CGPoint(x: 560, y: folderFrontTop),
                CGPoint(x: folderLeft + 80, y: folderBottom),
            ])
            ctx.addPath(glass)
            ctx.setFillColor(RGB(0xB8E4FF, alpha: 0.06).cg)
            ctx.fillPath()

            // Vertical running rain streaks
            var rng = RNG(state: 3501)
            for _ in 0..<24 {
                let sx = rng.range(folderLeft + 46, folderRight - 46)
                let topY = rng.range(420, folderFrontTop - 16)
                let len = rng.range(120, 320)
                ctx.saveGState()
                ctx.clip(to: CGRect(x: sx - 2, y: max(folderBottom + 20, topY - len), width: 4, height: len))
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xB8E8FF, alpha: 0.0), RGB(0xB8E8FF, alpha: 0.34)],
                    start: CGPoint(x: sx, y: topY),
                    end: CGPoint(x: sx, y: max(folderBottom + 20, topY - len))
                )
                ctx.restoreGState()
                ctx.setStrokeColor(RGB(0xD8F3FF, alpha: 0.24).cg)
                ctx.setLineWidth(2.4)
                ctx.move(to: CGPoint(x: sx, y: topY))
                ctx.addLine(to: CGPoint(x: sx, y: max(folderBottom + 20, topY - len)))
                ctx.strokePath()
            }

            // Delicate refractive rain droplets
            for _ in 0..<32 {
                let dx = rng.range(folderLeft + 40, folderRight - 40)
                let dy = rng.range(folderBottom + 36, folderFrontTop - 36)
                let dr = rng.range(6.5, 22.0)
                let rect = CGRect(x: dx - dr, y: dy - dr * 1.12, width: dr * 2, height: dr * 2.24)
                let tint: UInt32 = rng.unit() < 0.35 ? 0xFF7EC8 : (rng.unit() < 0.5 ? 0x70F0FF : 0xFFE08C)

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -dr * 0.25), blur: dr * 0.45, color: RGB(0x000000, alpha: 0.55).cg)
                ctx.addEllipse(in: rect)
                ctx.setFillColor(RGB(0x0A1A36, alpha: 0.36).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addEllipse(in: rect)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(tint, alpha: 0.72), RGB(0xFFFFFF, alpha: 0.08), RGB(0x030816, alpha: 0.55)],
                    center: CGPoint(x: dx + dr * 0.14, y: dy - dr * 0.55),
                    radius: dr * 1.4
                )
                ctx.restoreGState()

                ctx.addEllipse(in: rect)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.28).cg)
                ctx.setLineWidth(1.4)
                ctx.strokePath()

                // Crisp top-left droplet specular dot
                ctx.addEllipse(in: CGRect(x: dx - dr * 0.48, y: dy + dr * 0.28, width: dr * 0.38, height: dr * 0.32))
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.88).cg)
                ctx.fillPath()
            }
        }

        return ctx.makeImage()!
    }

    // MARK: - 8. Overpass (Sweeping curved crimson/cyan light trails)

    private static func renderHighway() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x1E202E), RGB(0x0B0C14)],
            frontColors: [RGB(0x101321), RGB(0x151424), RGB(0x080810)],
            rimAlpha: 0.26,
            peekingSheets: true,
            sheetTint: RGB(0x151828),
            sheetEdgeGlow: RGB(0xFF3E64)
        ) { ctx in
            // Distant nocturnal skyline bokeh pinpoints
            drawStars(ctx, rect: CGRect(x: folderLeft, y: 492, width: frontRect.width, height: 210), count: 36, seed: 3601, color: RGB(0xFFD68C))
            drawRadialGradient(ctx, colors: [RGB(0xFF385A, alpha: 0.26), RGB(0x000000, alpha: 0.0)], center: CGPoint(x: 340, y: 318), radius: 340)
            drawRadialGradient(ctx, colors: [RGB(0x28EEFF, alpha: 0.24), RGB(0x000000, alpha: 0.0)], center: CGPoint(x: 720, y: 430), radius: 340)

            // Smooth asphalt overpass ribbon sweeping S-curve from bottom-left to mid-right
            let ribbon = CGMutablePath()
            ribbon.move(to: CGPoint(x: folderLeft - 20, y: 274))
            ribbon.addCurve(to: CGPoint(x: folderRight + 20, y: 540), control1: CGPoint(x: 356, y: 184), control2: CGPoint(x: 590, y: 556))
            ribbon.addLine(to: CGPoint(x: folderRight + 20, y: 436))
            ribbon.addCurve(to: CGPoint(x: folderLeft - 20, y: 132), control1: CGPoint(x: 616, y: 446), control2: CGPoint(x: 382, y: 66))
            ribbon.closeSubpath()

            ctx.saveGState()
            ctx.addPath(ribbon)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0x282C3E), RGB(0x131521), RGB(0x2B2F42)], start: CGPoint(x: 200, y: 180), end: CGPoint(x: 820, y: 490))
            ctx.restoreGState()

            // Support concrete viaduct columns beneath curve
            ctx.setFillColor(RGB(0x0B0D16).cg)
            for cx in [CGFloat(296), 548, 792] {
                ctx.fill(CGRect(x: cx - 18, y: folderBottom, width: 36, height: cx * 0.34))
            }

            // Crimson taillight long-exposure trails (upper carriageway)
            for offset in [CGFloat(8), 28, 48] {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: folderLeft - 10, y: 208 + offset))
                p.addCurve(
                    to: CGPoint(x: folderRight + 10, y: 484 + offset * 0.72),
                    control1: CGPoint(x: 360, y: 136 + offset),
                    control2: CGPoint(x: 598, y: 500 + offset * 0.72)
                )
                drawNeonPath(ctx, path: p, color: RGB(0xFF2B52), outerWidth: 16, midWidth: 6.5, coreWidth: 2.2, coreColor: RGB(0xFFE0E5))
            }

            // Electric cyan headlight long-exposure trails (lower carriageway)
            for offset in [CGFloat(-44), -24, -6] {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: folderLeft - 10, y: 208 + offset))
                p.addCurve(
                    to: CGPoint(x: folderRight + 10, y: 484 + offset * 0.72),
                    control1: CGPoint(x: 360, y: 136 + offset),
                    control2: CGPoint(x: 598, y: 500 + offset * 0.72)
                )
                drawNeonPath(ctx, path: p, color: RGB(0x2BF0FF), outerWidth: 16, midWidth: 6.5, coreWidth: 2.2, coreColor: RGB(0xE8FFFF))
            }

            // Concrete center median white dashed divider
            let mid = CGMutablePath()
            mid.move(to: CGPoint(x: folderLeft - 10, y: 202))
            mid.addCurve(to: CGPoint(x: folderRight + 10, y: 478), control1: CGPoint(x: 360, y: 130), control2: CGPoint(x: 598, y: 494))
            ctx.saveGState()
            ctx.addPath(mid)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.45).cg)
            ctx.setLineWidth(3.0)
            ctx.setLineDash(phase: 0, lengths: [18, 16])
            ctx.strokePath()
            ctx.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 9. Late Arcade (Indigo-magenta pixel/grid gleam)

    private static func renderArcade() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x2F105A), RGB(0x110528)],
            frontColors: [RGB(0x180736), RGB(0x2E0D57), RGB(0x14062A)],
            rimAlpha: 0.34,
            peekingSheets: true,
            sheetTint: RGB(0x240A47),
            sheetEdgeGlow: RGB(0xFF3EC9)
        ) { ctx in
            // Central indigo-magenta radiance
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFF3EC9, alpha: 0.40), RGB(0x523BFF, alpha: 0.24), RGB(0x000000, alpha: 0.0)],
                center: CGPoint(x: 512, y: 446),
                radius: 420
            )

            // Crisp background arcade grid
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xFF52D2, alpha: 0.14).cg)
            ctx.setLineWidth(1.5)
            let cell: CGFloat = 40
            var gx = folderLeft
            while gx <= folderRight {
                ctx.move(to: CGPoint(x: gx, y: folderBottom))
                ctx.addLine(to: CGPoint(x: gx, y: folderFrontTop))
                gx += cell
            }
            var gy = folderBottom
            while gy <= folderFrontTop {
                ctx.move(to: CGPoint(x: folderLeft, y: gy))
                ctx.addLine(to: CGPoint(x: folderRight, y: gy))
                gy += cell
            }
            ctx.strokePath()
            ctx.restoreGState()

            // Luminous stepped neon arcade diamond + joystick/chevron pixel emblem
            let px: CGFloat = 34
            let originX: CGFloat = 512 - px * 6.5
            let originY: CGFloat = 290
            let pattern: [String] = [
                "...##...##...",
                "..####.####..",
                ".###########.",
                ".###########.",
                "..#########..",
                "...#######...",
                "....#####....",
                ".....###.....",
                "......#......",
            ]
            for (r, row) in pattern.reversed().enumerated() {
                for (c, ch) in row.enumerated() where ch == "#" {
                    let bx = originX + CGFloat(c) * px
                    let by = originY + CGFloat(r) * px
                    let rect = CGRect(x: bx + 3, y: by + 3, width: px - 6, height: px - 6)
                    let t = CGFloat(r) / CGFloat(pattern.count - 1)
                    let col = RGB(0x2BF0FF).blended(with: RGB(0xFF34C5), amount: t)

                    // Pixel neon bloom
                    drawRadialGradient(ctx, colors: [col.alpha(0.38), col.alpha(0.0)], center: CGPoint(x: rect.midX, y: rect.midY), radius: px * 0.95)
                    let rp = CGPath(roundedRect: rect, cornerWidth: 5, cornerHeight: 5, transform: nil)
                    ctx.addPath(rp)
                    ctx.setFillColor(col.cg)
                    ctx.fillPath()
                    // Crisp inner highlight bevel
                    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.45).cg)
                    ctx.fill(CGRect(x: rect.minX + 4, y: rect.maxY - 8, width: rect.width - 8, height: 4))
                }
            }

            // Floating scattered arcade sparkle pixels
            let sparkles: [(CGFloat, CGFloat, CGFloat, UInt32)] = [
                (176, 560, 22, 0x2BF0FF), (220, 496, 14, 0xFFE35C),
                (820, 588, 22, 0xFF3EC9), (776, 514, 16, 0x2BF0FF),
                (198, 286, 18, 0xFF3EC9), (836, 260, 20, 0xFFE35C),
                (312, 624, 16, 0xFFE35C), (704, 628, 18, 0x2BF0FF),
            ]
            for (sx, sy, sz, hex) in sparkles {
                let col = RGB(hex)
                drawRadialGradient(ctx, colors: [col.alpha(0.55), col.alpha(0.0)], center: CGPoint(x: sx, y: sy), radius: sz * 1.6)
                ctx.setFillColor(col.cg)
                ctx.fill(CGRect(x: sx - sz * 0.5, y: sy - sz * 0.5, width: sz, height: sz))
            }

            // Subtle retro CRT horizontal scanlines
            ctx.saveGState()
            ctx.setFillColor(RGB(0x000000, alpha: 0.16).cg)
            var sy = folderBottom
            while sy < folderFrontTop {
                ctx.fill(CGRect(x: folderLeft, y: sy, width: frontRect.width, height: 2.0))
                sy += 7.0
            }
            ctx.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 10. Radio Tower (Crisp spire silhouette + pulsing red/cyan rings)

    private static func renderBeacon() -> CGImage {
        let ctx = makeContext(size: Int(S))

        drawFolderShell(
            ctx,
            backColors: [RGB(0x19253B), RGB(0x080D18)],
            frontColors: [RGB(0x0E1629), RGB(0x151D36), RGB(0x0A0E1E)],
            rimAlpha: 0.30,
            peekingSheets: true,
            sheetTint: RGB(0x121C32),
            sheetEdgeGlow: RGB(0xFF3B66)
        ) { ctx in
            drawStars(ctx, rect: CGRect(x: folderLeft, y: 390, width: frontRect.width, height: 310), count: 46, seed: 3701)

            let tx: CGFloat = 512
            let beaconPt = CGPoint(x: tx, y: 586)

            // Pulsing red & cyan concentric radio broadcast waves
            let waves: [(CGFloat, RGB, CGFloat)] = [
                (52, RGB(0xFF385E), 0.85),
                (98, RGB(0xFF4770), 0.62),
                (148, RGB(0x2BF0FF), 0.50),
                (204, RGB(0x2BF0FF), 0.34),
                (266, RGB(0xFF385E), 0.22),
            ]
            for (r, col, a) in waves {
                let p = CGMutablePath()
                p.addArc(center: beaconPt, radius: r, startAngle: -0.35, endAngle: .pi + 0.35, clockwise: false)
                ctx.saveGState()
                ctx.addPath(p)
                ctx.setStrokeColor(col.alpha(a * 0.32).cg)
                ctx.setLineWidth(14)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.addPath(p)
                ctx.setStrokeColor(col.alpha(a).cg)
                ctx.setLineWidth(3.6)
                ctx.strokePath()
                ctx.restoreGState()
            }

            // Atmospheric low haze ground silhouette
            let hill = CGMutablePath()
            hill.move(to: CGPoint(x: folderLeft, y: folderBottom))
            hill.addLine(to: CGPoint(x: folderLeft, y: 214))
            hill.addQuadCurve(to: CGPoint(x: folderRight, y: 218), control: CGPoint(x: 512, y: 274))
            hill.addLine(to: CGPoint(x: folderRight, y: folderBottom))
            hill.closeSubpath()
            ctx.addPath(hill)
            ctx.setFillColor(RGB(0x060913).cg)
            ctx.fillPath()

            // Crisp latticed radio tower steel silhouette
            let topY: CGFloat = 532
            let botY: CGFloat = 196
            let topHW: CGFloat = 12
            let botHW: CGFloat = 92

            func legX(_ y: CGFloat, side: CGFloat) -> CGFloat {
                let t = (y - botY) / (topY - botY)
                let hw = botHW + (topHW - botHW) * t
                return tx + side * hw
            }

            ctx.saveGState()
            ctx.setStrokeColor(RGB(0x0B0F1A).cg)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)

            // Main outer legs (solid silhouette with subtle cyan edge highlight)
            let legs = CGMutablePath()
            legs.move(to: CGPoint(x: legX(botY, side: -1), y: botY))
            legs.addLine(to: CGPoint(x: legX(topY, side: -1), y: topY))
            legs.move(to: CGPoint(x: legX(botY, side: 1), y: botY))
            legs.addLine(to: CGPoint(x: legX(topY, side: 1), y: topY))
            // Antenna needle mast
            legs.move(to: CGPoint(x: tx, y: topY))
            legs.addLine(to: CGPoint(x: tx, y: beaconPt.y))

            ctx.addPath(legs)
            ctx.setStrokeColor(RGB(0xD8E8FF, alpha: 0.72).cg)
            ctx.setLineWidth(8)
            ctx.strokePath()
            ctx.addPath(legs)
            ctx.setStrokeColor(RGB(0x0E1322).cg)
            ctx.setLineWidth(4.5)
            ctx.strokePath()

            // Cross-bracing X-trusses
            let truss = CGMutablePath()
            let tiers: [CGFloat] = [212, 276, 340, 404, 468, 532]
            for i in 0..<(tiers.count - 1) {
                let y0 = tiers[i]
                let y1 = tiers[i + 1]
                let l0 = CGPoint(x: legX(y0, side: -1), y: y0)
                let r0 = CGPoint(x: legX(y0, side: 1), y: y0)
                let l1 = CGPoint(x: legX(y1, side: -1), y: y1)
                let r1 = CGPoint(x: legX(y1, side: 1), y: y1)
                truss.move(to: l0)
                truss.addLine(to: r1)
                truss.move(to: r0)
                truss.addLine(to: l1)
                truss.move(to: l1)
                truss.addLine(to: r1)
            }
            ctx.addPath(truss)
            ctx.setStrokeColor(RGB(0x94D8FF, alpha: 0.42).cg)
            ctx.setLineWidth(2.6)
            ctx.strokePath()

            // Maintenance platform balconies
            for py in [CGFloat(340), 468] {
                let hw = abs(legX(py, side: 1) - tx) + 18
                ctx.setFillColor(RGB(0x162138).cg)
                ctx.fill(CGRect(x: tx - hw, y: py - 5, width: hw * 2, height: 10))
                ctx.setStrokeColor(RGB(0x52E6FF, alpha: 0.55).cg)
                ctx.setLineWidth(1.8)
                ctx.stroke(CGRect(x: tx - hw, y: py - 5, width: hw * 2, height: 10))
            }
            ctx.restoreGState()

            // Intense crimson aviation warning beacon at spire tip
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF), RGB(0xFF385E, alpha: 0.90), RGB(0xFF2852, alpha: 0.28), RGB(0x000000, alpha: 0.0)],
                center: beaconPt,
                radius: 44
            )
            ctx.addEllipse(in: CGRect(x: beaconPt.x - 10, y: beaconPt.y - 10, width: 20, height: 20))
            ctx.setFillColor(RGB(0xFFE8ED).cg)
            ctx.fillPath()
        }

        return ctx.makeImage()!
    }

    // MARK: - Cover Renderer (1200x720)

    private static func renderNightCityCover(images: [CGImage]) -> CGImage {
        let w = 1200
        let h = 720
        let ctx = makeRectContext(width: w, height: h)

        drawLinearGradient(
            ctx,
            colors: [RGB(0x140E33), RGB(0x060818)],
            start: CGPoint(x: 0, y: CGFloat(h)),
            end: CGPoint(x: CGFloat(w), y: 0)
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFF389C, alpha: 0.34), RGB(0x000000, alpha: 0.0)],
            center: CGPoint(x: CGFloat(w) * 0.32, y: CGFloat(h) * 0.58),
            radius: 480
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0x28EEFF, alpha: 0.28), RGB(0x000000, alpha: 0.0)],
            center: CGPoint(x: CGFloat(w) * 0.72, y: CGFloat(h) * 0.56),
            radius: 460
        )

        // Subtle synthwave floor horizon lines
        let hy: CGFloat = 210
        ctx.saveGState()
        let grid = CGMutablePath()
        for i in 0...6 {
            let t = pow(CGFloat(i) / 6.0, 1.8)
            let y = hy - t * hy
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: CGFloat(w), y: y))
        }
        for i in -8...8 {
            grid.move(to: CGPoint(x: 600, y: hy + 20))
            grid.addLine(to: CGPoint(x: 600 + CGFloat(i) * 115, y: 0))
        }
        ctx.addRect(CGRect(x: 0, y: 0, width: CGFloat(w), height: hy))
        ctx.clip()
        ctx.addPath(grid)
        ctx.setStrokeColor(RGB(0xFF38B8, alpha: 0.22).cg)
        ctx.setLineWidth(1.5)
        ctx.strokePath()
        ctx.restoreGState()

        drawStars(ctx, rect: CGRect(x: 0, y: hy + 20, width: CGFloat(w), height: CGFloat(h) - hy - 20), count: 52, seed: 3901)

        let placements: [(x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
            (315, 318, 390, 0.14),
            (885, 318, 390, -0.14),
            (600, 358, 456, 0.0),
        ]
        for (idx, p) in placements.enumerated() where idx < images.count {
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: p.y)
            ctx.rotate(by: p.angle)
            ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 38, color: RGB(0x000000, alpha: 0.44).cg)
            ctx.draw(images[idx], in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
            ctx.restoreGState()
        }

        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h)), opacity: 0.04, seed: 3902)
        return ctx.makeImage()!
    }
}
