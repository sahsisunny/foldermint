import AppKit
import CoreGraphics
import Foundation

enum PaperCraftPack {
    private static let packID = "pack-paper-craft"
    private static let categoryName = "Paper & Craft"

    private struct IconDef {
        let id: String
        let name: String
        let render: () -> CGImage
    }

    private struct PaperShellPalette {
        let backTop: RGB
        let backBottom: RGB
        let frontTop: RGB
        let frontMid: RGB
        let frontBottom: RGB
        let topHighlightAlpha: CGFloat
        let outerDarkBorderAlpha: CGFloat
        let innerRimAlpha: CGFloat
        let noiseOpacity: CGFloat
        let noiseSeed: UInt64
        let backRimAlpha: CGFloat
    }

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let defs: [IconDef] = [
            IconDef(id: "craft-kraft", name: "Kraft Paper", render: renderKraftPaper),
            IconDef(id: "craft-washi", name: "Washi Tape", render: renderWashiTape),
            IconDef(id: "craft-origami", name: "Origami", render: renderOrigami),
            IconDef(id: "craft-waxseal", name: "Wax Seal", render: renderWaxSeal),
            IconDef(id: "craft-grid", name: "Graph Pad", render: renderGraphPad),
            IconDef(id: "craft-dot", name: "Dot Journal", render: renderDotJournal),
            IconDef(id: "craft-corrugated", name: "Cardboard", render: renderCardboard),
            IconDef(id: "craft-manila", name: "Classic Manila", render: renderClassicManila),
            IconDef(id: "craft-polaroid", name: "Scrapbook", render: renderScrapbook),
            IconDef(id: "craft-blueprint", name: "Tracing Paper", render: renderTracingPaper),
        ]

        let iconDir = resourcesDir.appendingPathComponent("IconPacks/PaperCraft")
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
                imagePath: "IconPacks/PaperCraft/\(def.id).png",
                isPaid: true
            ))
            rendered.append((def.id, img))
            byID[def.id] = img
        }

        let coverImages = [
            byID["craft-kraft"],
            byID["craft-origami"],
            byID["craft-waxseal"],
        ].compactMap { $0 }
        let cover = renderCover(
            bgTop: 0x5B4736,
            bgBottom: 0x2B1F16,
            accentGlow: 0xE0B179,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("paper-craft-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: categoryName,
            description: "Ten tactile stationery folders made with kraft paper, washi tape, wax seals, origami folds, and grid pads.",
            coverImagePath: "IconPacks/Covers/paper-craft-cover.png",
            isPaid: true,
            sortOrder: 23
        )
        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Shared Geometry & RNG

    private static let frontRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: folderFrontTop - folderBottom
    )
    private static let fullRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: tabTopY - folderBottom
    )

    private struct RNG {
        var state: UInt64
        init(seed: UInt64) { self.state = seed &+ 0x9E3779B97F4A7C15 }
        mutating func next() -> CGFloat {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat((state >> 40) & 0xFFFFFF) / CGFloat(0x1000000)
        }
        mutating func range(_ lo: CGFloat, _ hi: CGFloat) -> CGFloat {
            lo + next() * (hi - lo)
        }
    }

    private static func polygonPath(_ pts: [CGPoint], close: Bool = true) -> CGPath {
        let p = CGMutablePath()
        guard let first = pts.first else { return p }
        p.move(to: first)
        for pt in pts.dropFirst() { p.addLine(to: pt) }
        if close { p.closeSubpath() }
        return p
    }

    private static func drawSubtleDarkBorder(_ ctx: CGContext, path: CGPath, alpha: CGFloat = 0.08, width: CGFloat = 2.0) {
        guard alpha > 0 else { return }
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0x000000, alpha: alpha).cg)
        ctx.setLineWidth(width)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawPaperBack(_ ctx: CGContext, palette: PaperShellPalette, drawDetails: ((CGContext) -> Void)? = nil) -> CGPath {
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
            colors: [RGB(0xFFFFFF, alpha: 0.16), RGB(0xFFFFFF, alpha: 0.0)],
            center: CGPoint(x: 310, y: 810),
            radius: 360
        )
        addSubtleNoise(ctx, rect: fullRect, opacity: palette.noiseOpacity * 0.85, seed: palette.noiseSeed &+ 7)
        drawDetails?(ctx)
        // Soft crease shadow behind the front flap lip
        drawLinearGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.16)],
            start: CGPoint(x: 512, y: folderFrontTop + 42),
            end: CGPoint(x: 512, y: folderFrontTop)
        )
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: palette.backRimAlpha)
        drawSubtleDarkBorder(ctx, path: back, alpha: palette.outerDarkBorderAlpha, width: 2.0)
        return back
    }

    private static func drawPaperFront(_ ctx: CGContext, palette: PaperShellPalette, drawSurface: (CGContext) -> Void) -> CGPath {
        let front = folderFrontPath()
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [palette.frontTop, palette.frontMid, palette.frontBottom],
            locations: [0.0, 0.52, 1.0],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        // Subtle warm paper bounce glow from top-left
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.22), RGB(0xFFFFFF, alpha: 0.0)],
            center: CGPoint(x: 280, y: 660),
            radius: 540
        )
        addSubtleNoise(ctx, rect: frontRect, opacity: palette.noiseOpacity, seed: palette.noiseSeed)
        drawSurface(ctx)

        // Tactile edge vignette along sides and bottom
        drawLinearGradient(
            ctx,
            colors: [RGB(0x3D2C1A, alpha: 0.0), RGB(0x3D2C1A, alpha: 0.08)],
            start: CGPoint(x: 512, y: folderBottom + 64),
            end: CGPoint(x: 512, y: folderBottom)
        )
        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: palette.topHighlightAlpha, borderAlpha: palette.innerRimAlpha)
        drawSubtleDarkBorder(ctx, path: front, alpha: palette.outerDarkBorderAlpha, width: 2.0)
        return front
    }

    private static func drawPaperFibers(
        _ ctx: CGContext,
        rect: CGRect,
        seed: UInt64,
        fiberCount: Int = 220,
        speckCount: Int = 180,
        lightColor: RGB = RGB(0xFFF6E6, alpha: 0.22),
        darkColor: RGB = RGB(0x52371D, alpha: 0.22)
    ) {
        var rng = RNG(seed: seed)
        ctx.saveGState()
        ctx.setLineCap(.round)
        for _ in 0..<fiberCount {
            let x = rng.range(rect.minX, rect.maxX)
            let y = rng.range(rect.minY, rect.maxY)
            let len = rng.range(8, 28)
            let ang = rng.range(0, CGFloat.pi * 2)
            let bend = rng.range(-5, 5)
            let ex = x + cos(ang) * len
            let ey = y + sin(ang) * len
            let cx = (x + ex) * 0.5 - sin(ang) * bend
            let cy = (y + ey) * 0.5 + cos(ang) * bend
            ctx.setStrokeColor((rng.next() > 0.45 ? darkColor : lightColor).cg)
            ctx.setLineWidth(rng.range(0.6, 1.5))
            ctx.move(to: CGPoint(x: x, y: y))
            ctx.addQuadCurve(to: CGPoint(x: ex, y: ey), control: CGPoint(x: cx, y: cy))
            ctx.strokePath()
        }
        for _ in 0..<speckCount {
            let x = rng.range(rect.minX, rect.maxX)
            let y = rng.range(rect.minY, rect.maxY)
            let rw = rng.range(1.2, 4.0)
            let rh = rng.range(1.0, 2.8)
            let col = rng.next() > 0.25 ? darkColor.alpha(rng.range(0.10, 0.34)) : lightColor.alpha(rng.range(0.12, 0.28))
            ctx.setFillColor(col.cg)
            ctx.fillEllipse(in: CGRect(x: x, y: y, width: rw, height: rh))
        }
        ctx.restoreGState()
    }

    private static func drawLinenWeave(_ ctx: CGContext, rect: CGRect, opacity: CGFloat = 0.06) {
        ctx.saveGState()
        let step: CGFloat = 7
        var x = rect.minX
        var col = 0
        while x < rect.maxX {
            ctx.setStrokeColor(RGB(col % 2 == 0 ? 0xFFFFFF : 0x6E5D48, alpha: opacity * (col % 2 == 0 ? 0.9 : 0.7)).cg)
            ctx.setLineWidth(1.2)
            ctx.move(to: CGPoint(x: x, y: rect.minY))
            ctx.addLine(to: CGPoint(x: x, y: rect.maxY))
            ctx.strokePath()
            x += step
            col += 1
        }
        var y = rect.minY
        var row = 0
        while y < rect.maxY {
            ctx.setStrokeColor(RGB(row % 2 == 0 ? 0xFFFFFF : 0x6E5D48, alpha: opacity * (row % 2 == 0 ? 0.75 : 0.65)).cg)
            ctx.setLineWidth(1.1)
            ctx.move(to: CGPoint(x: rect.minX, y: y))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
            ctx.strokePath()
            y += step
            row += 1
        }
        ctx.restoreGState()
    }

    private static func drawTornTapePath(length: CGFloat, thickness: CGFloat, seed: UInt64) -> CGPath {
        var rng = RNG(seed: seed)
        let hw = length * 0.5
        let hh = thickness * 0.5
        let steps = 8
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -hw + rng.range(-5, 5), y: -hh))
        p.addLine(to: CGPoint(x: hw + rng.range(-5, 5), y: -hh))
        for i in 1...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let jitter = (i == steps) ? 0 : rng.range(-10, 7)
            p.addLine(to: CGPoint(x: hw + jitter, y: -hh + t * thickness))
        }
        p.addLine(to: CGPoint(x: -hw + rng.range(-4, 4), y: hh))
        for i in 1..<steps {
            let t = CGFloat(i) / CGFloat(steps)
            let jitter = rng.range(-7, 10)
            p.addLine(to: CGPoint(x: -hw + jitter, y: hh - t * thickness))
        }
        p.closeSubpath()
        return p
    }

    private static func drawPeekingCard(
        _ ctx: CGContext,
        rect: CGRect,
        tint: RGB,
        corner: CGFloat = 18,
        angle: CGFloat = 0,
        borderAlpha: CGFloat = 0.08
    ) {
        ctx.saveGState()
        let cx = rect.midX
        let cy = rect.midY
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: angle)
        let local = CGRect(x: -rect.width * 0.5, y: -rect.height * 0.5, width: rect.width, height: rect.height)
        let p = CGPath(roundedRect: local, cornerWidth: corner, cornerHeight: corner, transform: nil)
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 12, color: RGB(0x000000, alpha: 0.16).cg)
        ctx.addPath(p)
        ctx.setFillColor(tint.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: angle)
        ctx.addPath(p)
        ctx.setStrokeColor(RGB(0x000000, alpha: borderAlpha).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 1. Kraft Paper

    private static func renderKraftPaper() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = PaperShellPalette(
            backTop: RGB(0xB58856),
            backBottom: RGB(0x8D6339),
            frontTop: RGB(0xCFA776),
            frontMid: RGB(0xBA8E5B),
            frontBottom: RGB(0xA37646),
            topHighlightAlpha: 0.34,
            outerDarkBorderAlpha: 0.08,
            innerRimAlpha: 0.14,
            noiseOpacity: 0.095,
            noiseSeed: 2301,
            backRimAlpha: 0.24
        )

        _ = drawPaperBack(ctx, palette: palette) { c in
            drawPaperFibers(c, rect: fullRect, seed: 2309, fiberCount: 160, speckCount: 120)
        }

        // Peeking cream ruled index card
        drawPeekingCard(ctx, rect: CGRect(x: 154, y: 660, width: 650, height: 118), tint: RGB(0xF6EFE1), corner: 16, angle: -0.014)
        ctx.saveGState()
        ctx.translateBy(x: 479, y: 719)
        ctx.rotate(by: -0.014)
        ctx.setStrokeColor(RGB(0x5E829C, alpha: 0.35).cg)
        ctx.setLineWidth(2.0)
        ctx.move(to: CGPoint(x: -280, y: 20)); ctx.addLine(to: CGPoint(x: 280, y: 20))
        ctx.move(to: CGPoint(x: -280, y: 38)); ctx.addLine(to: CGPoint(x: 180, y: 38))
        ctx.strokePath()
        ctx.setStrokeColor(RGB(0xC95248, alpha: 0.42).cg)
        ctx.move(to: CGPoint(x: -280, y: 2)); ctx.addLine(to: CGPoint(x: 280, y: 2))
        ctx.strokePath()
        ctx.restoreGState()

        _ = drawPaperFront(ctx, palette: palette) { c in
            // Faint vertical grain banding typical of recycled kraft stock
            var rng = RNG(seed: 2311)
            c.saveGState()
            for _ in 0..<44 {
                let y = rng.range(folderBottom, folderFrontTop)
                let h = rng.range(2, 10)
                c.setFillColor(RGB(rng.next() > 0.5 ? 0x6B4725 : 0xF5E0BD, alpha: rng.range(0.02, 0.05)).cg)
                c.fill(CGRect(x: folderLeft, y: y, width: folderRight - folderLeft, height: h))
            }
            c.restoreGState()

            drawPaperFibers(
                c,
                rect: frontRect,
                seed: 2317,
                fiberCount: 380,
                speckCount: 340,
                lightColor: RGB(0xF6E1BD, alpha: 0.28),
                darkColor: RGB(0x4E3216, alpha: 0.28)
            )

            // Subtle top folded reinforce band
            let creaseY = folderFrontTop - 42
            c.saveGState()
            c.setStrokeColor(RGB(0x5B3B1B, alpha: 0.14).cg)
            c.setLineWidth(2.0)
            c.move(to: CGPoint(x: folderLeft + 26, y: creaseY))
            c.addLine(to: CGPoint(x: folderRight - 26, y: creaseY))
            c.strokePath()
            c.setStrokeColor(RGB(0xFFF0D4, alpha: 0.18).cg)
            c.setLineWidth(1.5)
            c.move(to: CGPoint(x: folderLeft + 26, y: creaseY + 2.5))
            c.addLine(to: CGPoint(x: folderRight - 26, y: creaseY + 2.5))
            c.strokePath()
            c.restoreGState()

            // Crisp stamped red postal/archive seal
            c.saveGState()
            c.translateBy(x: 526, y: 422)
            c.rotate(by: -0.15)
            let ink = RGB(0xB32B24, alpha: 0.88)
            let outerR: CGFloat = 148
            let innerR: CGFloat = 114
            let midR: CGFloat = 132

            // Outer thick ring
            c.setStrokeColor(ink.cg)
            c.setLineWidth(8.5)
            c.addArc(center: .zero, radius: outerR, startAngle: 0, endAngle: .pi * 2, clockwise: false)
            c.strokePath()

            // Middle dashed ring
            c.setLineWidth(2.5)
            c.setLineDash(phase: 0, lengths: [10, 7])
            c.addArc(center: .zero, radius: midR, startAngle: 0, endAngle: .pi * 2, clockwise: false)
            c.strokePath()
            c.setLineDash(phase: 0, lengths: [])

            // Inner ring
            c.setLineWidth(5.0)
            c.addArc(center: .zero, radius: innerR, startAngle: 0, endAngle: .pi * 2, clockwise: false)
            c.strokePath()

            // Horizontal ribbon bar slicing through stamp center
            let barH: CGFloat = 54
            c.setFillColor(RGB(0xBF9461, alpha: 0.92).cg)
            c.fill(CGRect(x: -outerR - 22, y: -barH * 0.5, width: (outerR + 22) * 2, height: barH))
            c.setStrokeColor(ink.cg)
            c.setLineWidth(4.5)
            c.stroke(CGRect(x: -outerR - 22, y: -barH * 0.5, width: (outerR + 22) * 2, height: barH))
            // Simulated bold geometric stamp lettering bars
            c.setFillColor(ink.cg)
            let barWidths: [CGFloat] = [34, 18, 28, 12, 32, 22, 26]
            var bx: CGFloat = -114
            for (i, w) in barWidths.enumerated() {
                let bh: CGFloat = (i % 2 == 0) ? 20 : 14
                c.addPath(CGPath(roundedRect: CGRect(x: bx, y: -bh * 0.5, width: w, height: bh), cornerWidth: 3, cornerHeight: 3, transform: nil))
                c.fillPath()
                bx += w + 10
            }

            // Stars top and bottom inside stamp
            let topStar = drawStarPath(center: CGPoint(x: 0, y: 74), outerRadius: 24, innerRadius: 10, points: 5)
            c.addPath(topStar); c.fillPath()
            let botStar = drawStarPath(center: CGPoint(x: 0, y: -74), outerRadius: 24, innerRadius: 10, points: 5)
            c.addPath(botStar); c.fillPath()
            for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
                c.addPath(drawStarPath(center: CGPoint(x: side * 48, y: 60), outerRadius: 10, innerRadius: 4.5, points: 5))
                c.fillPath()
                c.addPath(drawStarPath(center: CGPoint(x: side * 48, y: -60), outerRadius: 10, innerRadius: 4.5, points: 5))
                c.fillPath()
            }

            // Distressed ink sponge specks over stamp so it looks genuinely hand-stamped
            var srng = RNG(seed: 2399)
            for _ in 0..<240 {
                let px = srng.range(-180, 180)
                let py = srng.range(-165, 165)
                if px * px + py * py > 180 * 180 { continue }
                let r = srng.range(1.0, 3.6)
                c.setFillColor(RGB(0xBC905E, alpha: srng.range(0.18, 0.55)).cg)
                c.fillEllipse(in: CGRect(x: px, y: py, width: r * 1.4, height: r))
            }
            c.restoreGState()

            // Subtle twine corner stitching at bottom-left
            c.saveGState()
            c.setStrokeColor(RGB(0x6C4422, alpha: 0.42).cg)
            c.setLineWidth(3.0)
            c.setLineCap(.round)
            c.setLineDash(phase: 0, lengths: [10, 9])
            c.addPath(CGPath(roundedRect: frontRect.insetBy(dx: 28, dy: 28), cornerWidth: 36, cornerHeight: 36, transform: nil))
            c.strokePath()
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 2. Washi Tape

    private static func renderWashiTape() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = PaperShellPalette(
            backTop: RGB(0xEAE0CE),
            backBottom: RGB(0xD8CAB2),
            frontTop: RGB(0xFBF6EC),
            frontMid: RGB(0xF2EADC),
            frontBottom: RGB(0xE6DBCA),
            topHighlightAlpha: 0.65,
            outerDarkBorderAlpha: 0.08,
            innerRimAlpha: 0.35,
            noiseOpacity: 0.05,
            noiseSeed: 2321,
            backRimAlpha: 0.45
        )

        _ = drawPaperBack(ctx, palette: palette)

        // Peeking pastel memo inserts
        drawPeekingCard(ctx, rect: CGRect(x: 158, y: 672, width: 320, height: 112), tint: RGB(0xF8D9D6), corner: 16, angle: -0.028)
        drawPeekingCard(ctx, rect: CGRect(x: 472, y: 668, width: 360, height: 120), tint: RGB(0xD4E8DF), corner: 16, angle: 0.018)

        _ = drawPaperFront(ctx, palette: palette) { c in
            drawPaperFibers(
                c,
                rect: frontRect,
                seed: 2325,
                fiberCount: 150,
                speckCount: 95,
                lightColor: RGB(0xFFFFFF, alpha: 0.35),
                darkColor: RGB(0x9D8B70, alpha: 0.14)
            )

            // Subtle blank taped cream note card in center
            c.saveGState()
            c.translateBy(x: 512, y: 422)
            c.rotate(by: -0.035)
            let cardRect = CGRect(x: -215, y: -150, width: 430, height: 300)
            let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
            c.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x4E3F2E, alpha: 0.18).cg)
            c.addPath(cardPath)
            c.setFillColor(RGB(0xFFFDF8).cg)
            c.fillPath()
            c.restoreGState()

            c.saveGState()
            c.translateBy(x: 512, y: 422)
            c.rotate(by: -0.035)
            c.addPath(cardPath)
            c.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            c.setLineWidth(2.0)
            c.strokePath()
            // Faint stationery ruled lines on note card
            c.setStrokeColor(RGB(0x9EB4B8, alpha: 0.30).cg)
            c.setLineWidth(2.0)
            for row in 0..<5 {
                let ly = -82 + CGFloat(row) * 42
                c.move(to: CGPoint(x: -165, y: ly))
                c.addLine(to: CGPoint(x: 165, y: ly))
            }
            c.strokePath()
            // Two soft graphite strokes
            c.setStrokeColor(RGB(0x6D6A64, alpha: 0.48).cg)
            c.setLineWidth(4.0)
            c.setLineCap(.round)
            c.move(to: CGPoint(x: -150, y: 54)); c.addLine(to: CGPoint(x: 34, y: 54))
            c.move(to: CGPoint(x: -150, y: 12)); c.addLine(to: CGPoint(x: -12, y: 12))
            c.move(to: CGPoint(x: -150, y: -30)); c.addLine(to: CGPoint(x: 78, y: -30))
            c.strokePath()
            c.restoreGState()

            // Diagonal Washi Tape #1 (top-left, blush coral diagonal candy-stripes)
            drawWashiStrip(
                c,
                center: CGPoint(x: 318, y: 558),
                length: 256,
                thickness: 68,
                angle: 0.56,
                base: RGB(0xF096A6, alpha: 0.86),
                seed: 2331
            ) { tc, len, thick in
                tc.setStrokeColor(RGB(0xFFF6F7, alpha: 0.72).cg)
                tc.setLineWidth(14)
                var sx = -len * 0.75
                while sx < len * 0.85 {
                    tc.move(to: CGPoint(x: sx, y: -thick))
                    tc.addLine(to: CGPoint(x: sx + thick * 1.1, y: thick))
                    sx += 34
                }
                tc.strokePath()
            }

            // Diagonal Washi Tape #2 (bottom-right, soft sage mint polka-dots & diamonds)
            drawWashiStrip(
                c,
                center: CGPoint(x: 702, y: 282),
                length: 264,
                thickness: 68,
                angle: 0.52,
                base: RGB(0x88C4AA, alpha: 0.86),
                seed: 2337
            ) { tc, len, thick in
                var dx = -len * 0.45
                var colIdx = 0
                while dx <= len * 0.45 {
                    let rowCount = colIdx % 2 == 0 ? 2 : 1
                    for r in 0..<rowCount {
                        let py = rowCount == 2 ? (r == 0 ? -15.0 : 15.0) : 0.0
                        if colIdx % 2 == 0 {
                            tc.setFillColor(RGB(0xFFFFFF, alpha: 0.75).cg)
                            tc.fillEllipse(in: CGRect(x: dx - 6.5, y: py - 6.5, width: 13, height: 13))
                        } else {
                            tc.setFillColor(RGB(0xE8F6EF, alpha: 0.80).cg)
                            let d = polygonPath([
                                CGPoint(x: dx, y: py + 8),
                                CGPoint(x: dx + 7, y: py),
                                CGPoint(x: dx, y: py - 8),
                                CGPoint(x: dx - 7, y: py),
                            ])
                            tc.addPath(d); tc.fillPath()
                        }
                    }
                    dx += 30
                    colIdx += 1
                }
                _ = thick
            }
        }

        return ctx.makeImage()!
    }

    private static func drawWashiStrip(
        _ ctx: CGContext,
        center: CGPoint,
        length: CGFloat,
        thickness: CGFloat,
        angle: CGFloat,
        base: RGB,
        seed: UInt64,
        drawPattern: (CGContext, CGFloat, CGFloat) -> Void
    ) {
        let tape = drawTornTapePath(length: length, thickness: thickness, seed: seed)

        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: angle)
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x3D2E20, alpha: 0.22).cg)
        ctx.addPath(tape)
        ctx.setFillColor(base.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: angle)
        ctx.addPath(tape)
        ctx.clip()
        drawPattern(ctx, length, thickness)
        // Translucent rice-paper sheen gradient across tape
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.24), RGB(0xFFFFFF, alpha: 0.0), RGB(0x000000, alpha: 0.08)],
            start: CGPoint(x: 0, y: thickness * 0.5),
            end: CGPoint(x: 0, y: -thickness * 0.5)
        )
        addSubtleNoise(ctx, rect: CGRect(x: -length * 0.6, y: -thickness * 0.6, width: length * 1.2, height: thickness * 1.2), opacity: 0.06, seed: seed &+ 13)
        ctx.restoreGState()

        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: angle)
        ctx.addPath(tape)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
        ctx.setLineWidth(1.5)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 3. Origami

    private static func renderOrigami() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = PaperShellPalette(
            backTop: RGB(0xDDE3EC),
            backBottom: RGB(0xC5CEDB),
            frontTop: RGB(0xF6F7FA),
            frontMid: RGB(0xE8ECF3),
            frontBottom: RGB(0xD8DFEB),
            topHighlightAlpha: 0.72,
            outerDarkBorderAlpha: 0.08,
            innerRimAlpha: 0.42,
            noiseOpacity: 0.032,
            noiseSeed: 2341,
            backRimAlpha: 0.50
        )

        _ = drawPaperBack(ctx, palette: palette)

        // Peeking vermilion folded sheet accent
        drawPeekingCard(ctx, rect: CGRect(x: 520, y: 668, width: 320, height: 112), tint: RGB(0xEF6C5B), corner: 12, angle: 0.045)

        _ = drawPaperFront(ctx, palette: palette) { c in
            // Subtle crisp mountain/valley background origami fold lines
            let foldLines: [(CGPoint, CGPoint, Bool)] = [
                (CGPoint(x: folderLeft, y: folderFrontTop), CGPoint(x: 512, y: 422), true),
                (CGPoint(x: folderRight, y: folderFrontTop), CGPoint(x: 512, y: 422), false),
                (CGPoint(x: folderLeft, y: folderBottom), CGPoint(x: 512, y: 422), false),
                (CGPoint(x: folderRight, y: folderBottom), CGPoint(x: 512, y: 422), true),
                (CGPoint(x: 512, y: folderFrontTop), CGPoint(x: 512, y: folderBottom), true),
            ]
            // Gentle plane shading tints from crease geometry
            c.saveGState()
            c.addPath(polygonPath([CGPoint(x: folderLeft, y: folderFrontTop), CGPoint(x: 512, y: 422), CGPoint(x: folderLeft, y: folderBottom)]))
            c.setFillColor(RGB(0xB8C5D8, alpha: 0.16).cg)
            c.fillPath()
            c.addPath(polygonPath([CGPoint(x: folderRight, y: folderFrontTop), CGPoint(x: 512, y: 422), CGPoint(x: folderRight, y: folderBottom)]))
            c.setFillColor(RGB(0xFFFFFF, alpha: 0.22).cg)
            c.fillPath()
            c.addPath(polygonPath([CGPoint(x: folderLeft, y: folderBottom), CGPoint(x: 512, y: 422), CGPoint(x: folderRight, y: folderBottom)]))
            c.setFillColor(RGB(0x9BAAC0, alpha: 0.18).cg)
            c.fillPath()
            c.restoreGState()

            for (a, b, bright) in foldLines {
                c.saveGState()
                c.setStrokeColor(RGB(bright ? 0xFFFFFF : 0x6F7E94, alpha: bright ? 0.55 : 0.16).cg)
                c.setLineWidth(2.0)
                c.move(to: a); c.addLine(to: b); c.strokePath()
                c.setStrokeColor(RGB(bright ? 0x6F7E94 : 0xFFFFFF, alpha: bright ? 0.10 : 0.35).cg)
                c.setLineWidth(1.5)
                c.move(to: CGPoint(x: a.x + 2, y: a.y - 2))
                c.addLine(to: CGPoint(x: b.x + 2, y: b.y - 2))
                c.strokePath()
                c.restoreGState()
            }

            // Soft cast shadow under folded paper crane
            let shadowPath = polygonPath([
                CGPoint(x: 318, y: 432),
                CGPoint(x: 492, y: 316),
                CGPoint(x: 726, y: 472),
                CGPoint(x: 616, y: 548),
                CGPoint(x: 436, y: 500),
            ])
            c.saveGState()
            c.translateBy(x: 0, y: -24)
            c.setShadow(offset: CGSize(width: 0, height: -8), blur: 26, color: RGB(0x2F3B4F, alpha: 0.24).cg)
            c.addPath(shadowPath)
            c.setFillColor(RGB(0x2F3B4F, alpha: 0.08).cg)
            c.fillPath()
            c.restoreGState()

            // Crisp faceted Origami Crane (vermilion coral + warm ivory undersides)
            func drawFacet(_ pts: [CGPoint], c0: RGB, c1: RGB, strokeAlpha: CGFloat = 0.09) {
                let p = polygonPath(pts)
                c.saveGState()
                c.addPath(p)
                c.clip()
                let bb = p.boundingBox
                drawLinearGradient(
                    c,
                    colors: [c0, c1],
                    start: CGPoint(x: bb.minX, y: bb.maxY),
                    end: CGPoint(x: bb.maxX, y: bb.minY)
                )
                c.restoreGState()
                c.saveGState()
                c.addPath(p)
                c.setStrokeColor(RGB(0x4E1A14, alpha: strokeAlpha).cg)
                c.setLineWidth(1.5)
                c.strokePath()
                c.restoreGState()
            }

            // Back wing
            drawFacet(
                [CGPoint(x: 468, y: 422), CGPoint(x: 344, y: 612), CGPoint(x: 548, y: 474)],
                c0: RGB(0xDA4C3B),
                c1: RGB(0xB83628),
                strokeAlpha: 0.14
            )
            // Tail
            drawFacet(
                [CGPoint(x: 454, y: 392), CGPoint(x: 294, y: 526), CGPoint(x: 416, y: 356)],
                c0: RGB(0xEE6654),
                c1: RGB(0xCC4434)
            )
            // Tail underside crease
            drawFacet(
                [CGPoint(x: 454, y: 392), CGPoint(x: 416, y: 356), CGPoint(x: 500, y: 332)],
                c0: RGB(0xB83325),
                c1: RGB(0x9A261A)
            )
            // Neck rising right
            drawFacet(
                [CGPoint(x: 536, y: 426), CGPoint(x: 686, y: 572), CGPoint(x: 590, y: 368)],
                c0: RGB(0xF0715E),
                c1: RGB(0xCF4637)
            )
            // Neck front edge bevel
            drawFacet(
                [CGPoint(x: 590, y: 368), CGPoint(x: 686, y: 572), CGPoint(x: 650, y: 582), CGPoint(x: 554, y: 418)],
                c0: RGB(0xFBE4DE),
                c1: RGB(0xF3B0A3)
            )
            // Beak tip
            drawFacet(
                [CGPoint(x: 686, y: 572), CGPoint(x: 738, y: 544), CGPoint(x: 650, y: 582)],
                c0: RGB(0xF78F7E),
                c1: RGB(0xD84B3A)
            )
            // Main folded diamond chest/body
            drawFacet(
                [CGPoint(x: 416, y: 356), CGPoint(x: 500, y: 332), CGPoint(x: 590, y: 368), CGPoint(x: 514, y: 456)],
                c0: RGB(0xE85745),
                c1: RGB(0xC63A2B)
            )
            // Central belly highlight triangle
            drawFacet(
                [CGPoint(x: 416, y: 356), CGPoint(x: 514, y: 456), CGPoint(x: 500, y: 332)],
                c0: RGB(0xF9CDC4),
                c1: RGB(0xEA8A7B)
            )
            // Hero foreground wing sweeping dramatically up-left
            drawFacet(
                [CGPoint(x: 468, y: 422), CGPoint(x: 514, y: 456), CGPoint(x: 590, y: 368), CGPoint(x: 314, y: 274)],
                c0: RGB(0xFF9C8B),
                c1: RGB(0xEC5B48),
                strokeAlpha: 0.12
            )
            // Wing inner crease glint
            c.saveGState()
            c.setStrokeColor(RGB(0xFFF5F2, alpha: 0.68).cg)
            c.setLineWidth(2.0)
            c.move(to: CGPoint(x: 514, y: 456))
            c.addLine(to: CGPoint(x: 314, y: 274))
            c.strokePath()
            c.restoreGState()

            // Crisp corner dog-ear fold detail at bottom-right
            let foldTri = polygonPath([
                CGPoint(x: folderRight - 96, y: folderBottom),
                CGPoint(x: folderRight, y: folderBottom + 96),
                CGPoint(x: folderRight - 88, y: folderBottom + 88),
            ])
            c.saveGState()
            c.setShadow(offset: CGSize(width: -3, height: 3), blur: 10, color: RGB(0x2F3B4F, alpha: 0.20).cg)
            c.addPath(foldTri)
            c.setFillColor(RGB(0xFFFFFF).cg)
            c.fillPath()
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 4. Wax Seal

    private static func renderWaxSeal() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = PaperShellPalette(
            backTop: RGB(0xE8E0D1),
            backBottom: RGB(0xD3C9B6),
            frontTop: RGB(0xFAF6EE),
            frontMid: RGB(0xF1EBDF),
            frontBottom: RGB(0xE5DCCB),
            topHighlightAlpha: 0.68,
            outerDarkBorderAlpha: 0.08,
            innerRimAlpha: 0.35,
            noiseOpacity: 0.048,
            noiseSeed: 2351,
            backRimAlpha: 0.48
        )

        _ = drawPaperBack(ctx, palette: palette) { c in
            drawLinenWeave(c, rect: fullRect, opacity: 0.055)
        }

        // Peeking gold-edged invitation card
        drawPeekingCard(ctx, rect: CGRect(x: 162, y: 668, width: 700, height: 108), tint: RGB(0xFFFDF8), corner: 12)
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xC9A45E, alpha: 0.65).cg)
        ctx.setLineWidth(3.0)
        ctx.move(to: CGPoint(x: 186, y: 760)); ctx.addLine(to: CGPoint(x: 838, y: 760))
        ctx.strokePath()
        ctx.restoreGState()

        _ = drawPaperFront(ctx, palette: palette) { c in
            drawLinenWeave(c, rect: frontRect, opacity: 0.068)

            // Fine luxury gold inset frame
            c.saveGState()
            c.addPath(CGPath(roundedRect: frontRect.insetBy(dx: 28, dy: 28), cornerWidth: 38, cornerHeight: 38, transform: nil))
            c.setStrokeColor(RGB(0xC8A563, alpha: 0.40).cg)
            c.setLineWidth(2.0)
            c.strokePath()
            c.restoreGState()

            // Classic pointed stationery envelope flap shading & bevel lines
            let flapTip = CGPoint(x: 512, y: 404)
            let flap = CGMutablePath()
            flap.move(to: CGPoint(x: folderLeft, y: folderFrontTop))
            flap.addLine(to: CGPoint(x: folderRight, y: folderFrontTop))
            flap.addLine(to: CGPoint(x: flapTip.x + 34, y: flapTip.y + 18))
            flap.addQuadCurve(to: CGPoint(x: flapTip.x - 34, y: flapTip.y + 18), control: flapTip)
            flap.closeSubpath()

            c.saveGState()
            c.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x5B4A34, alpha: 0.16).cg)
            c.addPath(flap)
            c.setFillColor(RGB(0xFBF8F1).cg)
            c.fillPath()
            c.restoreGState()

            c.saveGState()
            c.addPath(flap)
            c.clip()
            drawLinearGradient(
                c,
                colors: [RGB(0xFFFDF8), RGB(0xEFE8DA)],
                start: CGPoint(x: 512, y: folderFrontTop),
                end: CGPoint(x: 512, y: flapTip.y)
            )
            drawLinenWeave(c, rect: frontRect, opacity: 0.055)
            c.restoreGState()
            drawSubtleDarkBorder(c, path: flap, alpha: 0.08, width: 2.0)

            // Burgundy satin ribbon tails tucked underneath the wax seal
            c.saveGState()
            c.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x3B0A0C, alpha: 0.25).cg)
            let leftTail = polygonPath([
                CGPoint(x: 494, y: 402),
                CGPoint(x: 438, y: 244),
                CGPoint(x: 468, y: 256),
                CGPoint(x: 492, y: 230),
                CGPoint(x: 520, y: 392),
            ])
            c.addPath(leftTail); c.setFillColor(RGB(0x8E1E24).cg); c.fillPath()
            let rightTail = polygonPath([
                CGPoint(x: 530, y: 402),
                CGPoint(x: 590, y: 256),
                CGPoint(x: 560, y: 268),
                CGPoint(x: 538, y: 240),
                CGPoint(x: 506, y: 392),
            ])
            c.addPath(rightTail); c.setFillColor(RGB(0x70151A).cg); c.fillPath()
            c.restoreGState()

            // Organic melted crimson wax seal disc
            let cx: CGFloat = 512
            let cy: CGFloat = 414
            let waxBlob = CGMutablePath()
            let pts = 32
            let baseR: CGFloat = 98
            for i in 0..<pts {
                let a = CGFloat(i) / CGFloat(pts) * CGFloat.pi * 2
                let wave = sin(a * 5 + 0.4) * 7.5 + cos(a * 3 - 0.8) * 5.0 + sin(a * 7) * 2.5
                let r = baseR + wave
                let pt = CGPoint(x: cx + cos(a) * r, y: cy + sin(a) * r)
                if i == 0 { waxBlob.move(to: pt) } else { waxBlob.addLine(to: pt) }
            }
            waxBlob.closeSubpath()

            // Cast drop shadow
            c.saveGState()
            c.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x470F12, alpha: 0.40).cg)
            c.addPath(waxBlob)
            c.setFillColor(RGB(0x9E1C22).cg)
            c.fillPath()
            c.restoreGState()

            // Molten rim gradient
            c.saveGState()
            c.addPath(waxBlob)
            c.clip()
            drawRadialGradient(
                c,
                colors: [RGB(0xD94542), RGB(0xA61E24), RGB(0x6D1014)],
                center: CGPoint(x: cx - 28, y: cy + 32),
                radius: 138
            )
            c.restoreGState()

            // Raised smooth wax specular highlight arc on outer rim
            c.saveGState()
            c.addArc(center: CGPoint(x: cx, y: cy), radius: 84, startAngle: 1.9, endAngle: 2.95, clockwise: false)
            c.setStrokeColor(RGB(0xFF9E94, alpha: 0.55).cg)
            c.setLineWidth(7.0)
            c.setLineCap(.round)
            c.strokePath()
            c.restoreGState()

            // Recessed inner stamp bowl
            let bowlR: CGFloat = 66
            let bowlRect = CGRect(x: cx - bowlR, y: cy - bowlR, width: bowlR * 2, height: bowlR * 2)
            c.saveGState()
            c.addEllipse(in: bowlRect)
            c.clip()
            drawRadialGradient(
                c,
                colors: [RGB(0x7A1216), RGB(0x9B1C22), RGB(0x5E0C10)],
                center: CGPoint(x: cx + 18, y: cy - 18),
                radius: 86
            )
            c.restoreGState()

            // Bowl rim bevel
            c.saveGState()
            c.addEllipse(in: bowlRect)
            c.setStrokeColor(RGB(0xE05550, alpha: 0.45).cg)
            c.setLineWidth(3.0)
            c.strokePath()
            c.restoreGState()

            // Embossed heraldic rosette / 8-point crest in center of wax
            let emblem = drawStarPath(center: CGPoint(x: cx, y: cy), outerRadius: 38, innerRadius: 17, points: 8)
            c.saveGState()
            c.translateBy(x: 0, y: -2.5)
            c.addPath(emblem)
            c.setFillColor(RGB(0x47090C, alpha: 0.65).cg)
            c.fillPath()
            c.restoreGState()

            c.saveGState()
            c.addPath(emblem)
            c.setFillColor(RGB(0xCC3C39).cg)
            c.fillPath()
            c.setStrokeColor(RGB(0xF78D86, alpha: 0.45).cg)
            c.setLineWidth(1.5)
            c.strokePath()
            c.fillEllipse(in: CGRect(x: cx - 10, y: cy - 10, width: 20, height: 20))
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 5. Graph Pad

    private static func renderGraphPad() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = PaperShellPalette(
            backTop: RGB(0xDCE6E1),
            backBottom: RGB(0xC2D2CB),
            frontTop: RGB(0xF7FAF8),
            frontMid: RGB(0xECF3EF),
            frontBottom: RGB(0xDFEAE4),
            topHighlightAlpha: 0.68,
            outerDarkBorderAlpha: 0.08,
            innerRimAlpha: 0.35,
            noiseOpacity: 0.036,
            noiseSeed: 2361,
            backRimAlpha: 0.48
        )

        _ = drawPaperBack(ctx, palette: palette) { c in
            // Subtle sage cloth reinforcement band across back tab top
            drawLinearGradient(
                c,
                colors: [RGB(0x4D7A72, alpha: 0.14), RGB(0x4D7A72, alpha: 0.0)],
                start: CGPoint(x: 512, y: tabTopY),
                end: CGPoint(x: 512, y: folderFrontTop)
            )
        }

        // Peeking sage drafting ruler card with tick marks
        drawPeekingCard(ctx, rect: CGRect(x: 500, y: 672, width: 344, height: 112), tint: RGB(0xE0ECE6), corner: 12, angle: 0.015)
        ctx.saveGState()
        ctx.translateBy(x: 672, y: 728)
        ctx.rotate(by: 0.015)
        ctx.setStrokeColor(RGB(0x3F6F6D, alpha: 0.55).cg)
        ctx.setLineWidth(2.0)
        for i in 0..<19 {
            let tx = -148 + CGFloat(i) * 16
            let th: CGFloat = (i % 4 == 0) ? 24 : 13
            ctx.move(to: CGPoint(x: tx, y: 56))
            ctx.addLine(to: CGPoint(x: tx, y: 56 - th))
        }
        ctx.strokePath()
        ctx.restoreGState()

        _ = drawPaperFront(ctx, palette: palette) { c in
            // Sage-blue cloth header binding strip at top edge of front sheet
            let headerRect = CGRect(x: folderLeft, y: folderFrontTop - 44, width: folderRight - folderLeft, height: 44)
            c.saveGState()
            c.saveGState()
            c.clip(to: headerRect)
            drawLinearGradient(
                c,
                colors: [RGB(0x5B867F), RGB(0x456B65)],
                start: CGPoint(x: 512, y: headerRect.maxY),
                end: CGPoint(x: 512, y: headerRect.minY)
            )
            c.restoreGState()
            // Soft bottom shadow under cloth strip
            c.saveGState()
            c.clip(to: CGRect(x: folderLeft, y: headerRect.minY - 14, width: folderRight - folderLeft, height: 14))
            drawLinearGradient(
                c,
                colors: [RGB(0x000000, alpha: 0.16), RGB(0x000000, alpha: 0.0)],
                start: CGPoint(x: 512, y: headerRect.minY),
                end: CGPoint(x: 512, y: headerRect.minY - 14)
            )
            c.restoreGState()
            // Perforated tear dots right beneath binding
            c.setFillColor(RGB(0x3F6560, alpha: 0.38).cg)
            var px = folderLeft + 24
            while px < folderRight - 18 {
                c.fillEllipse(in: CGRect(x: px - 2, y: headerRect.minY - 7, width: 4, height: 4))
                px += 16
            }
            c.restoreGState()

            // Crisp 5mm sage/blue drafting grid
            let gridRect = CGRect(x: folderLeft + 34, y: folderBottom + 32, width: folderRight - folderLeft - 68, height: folderFrontTop - folderBottom - 98)
            let cell: CGFloat = 28
            c.saveGState()
            c.setLineWidth(1.0)
            var gx = gridRect.minX
            var col = 0
            while gx <= gridRect.maxX + 0.5 {
                c.setStrokeColor(RGB(col % 4 == 0 ? 0x457C80 : 0x6AA0A0, alpha: col % 4 == 0 ? 0.38 : 0.20).cg)
                c.setLineWidth(col % 4 == 0 ? 1.6 : 1.0)
                c.move(to: CGPoint(x: gx, y: gridRect.minY))
                c.addLine(to: CGPoint(x: gx, y: gridRect.maxY))
                c.strokePath()
                gx += cell
                col += 1
            }
            var gy = gridRect.minY
            var row = 0
            while gy <= gridRect.maxY + 0.5 {
                c.setStrokeColor(RGB(row % 4 == 0 ? 0x457C80 : 0x6AA0A0, alpha: row % 4 == 0 ? 0.38 : 0.20).cg)
                c.setLineWidth(row % 4 == 0 ? 1.6 : 1.0)
                c.move(to: CGPoint(x: gridRect.minX, y: gy))
                c.addLine(to: CGPoint(x: gridRect.maxX, y: gy))
                c.strokePath()
                gy += cell
                row += 1
            }
            // Subtle coral left margin line
            c.setStrokeColor(RGB(0xD46B6B, alpha: 0.42).cg)
            c.setLineWidth(2.0)
            c.move(to: CGPoint(x: folderLeft + 146, y: gridRect.minY))
            c.addLine(to: CGPoint(x: folderLeft + 146, y: gridRect.maxY))
            c.strokePath()
            c.restoreGState()

            // Minimalist graphite drafting triangle & compass arc sketch in center-right
            c.saveGState()
            let tri = polygonPath([CGPoint(x: 424, y: 292), CGPoint(x: 694, y: 292), CGPoint(x: 424, y: 516)])
            c.addPath(tri)
            c.setFillColor(RGB(0x558B8C, alpha: 0.10).cg)
            c.fillPath()
            c.addPath(tri)
            c.setStrokeColor(RGB(0x2D5256, alpha: 0.65).cg)
            c.setLineWidth(3.5)
            c.setLineJoin(.round)
            c.strokePath()
            // Right angle symbol
            c.setLineWidth(2.5)
            c.move(to: CGPoint(x: 424, y: 320)); c.addLine(to: CGPoint(x: 452, y: 320)); c.addLine(to: CGPoint(x: 452, y: 292))
            c.strokePath()
            // Compass arc & faint vertex dots
            c.setStrokeColor(RGB(0x2D5256, alpha: 0.38).cg)
            c.setLineWidth(2.0)
            c.setLineDash(phase: 0, lengths: [8, 7])
            c.addArc(center: CGPoint(x: 424, y: 292), radius: 196, startAngle: 0, endAngle: .pi * 0.5, clockwise: false)
            c.strokePath()
            c.setLineDash(phase: 0, lengths: [])
            c.setFillColor(RGB(0x2D5256, alpha: 0.72).cg)
            for pt in [CGPoint(x: 424, y: 292), CGPoint(x: 694, y: 292), CGPoint(x: 424, y: 516)] {
                c.fillEllipse(in: CGRect(x: pt.x - 5, y: pt.y - 5, width: 10, height: 10))
            }
            c.restoreGState()

            // Classic 3-ring loose-leaf punch holes along left margin
            let holeYs: [CGFloat] = [560, 412, 264]
            let holeX: CGFloat = folderLeft + 74
            for hy in holeYs {
                let hr: CGFloat = 20
                let hrRect = CGRect(x: holeX - hr, y: hy - hr, width: hr * 2, height: hr * 2)
                c.saveGState()
                c.addEllipse(in: hrRect)
                c.clip()
                drawRadialGradient(
                    c,
                    colors: [RGB(0xBCC9C4), RGB(0xDCE6E1), RGB(0x8FA29B)],
                    center: CGPoint(x: holeX + 5, y: hy - 5),
                    radius: hr * 1.4
                )
                c.restoreGState()
                c.saveGState()
                c.addEllipse(in: hrRect)
                c.setStrokeColor(RGB(0x000000, alpha: 0.14).cg)
                c.setLineWidth(2.0)
                c.strokePath()
                c.addArc(center: CGPoint(x: holeX, y: hy), radius: hr, startAngle: 3.4, endAngle: 6.1, clockwise: false)
                c.setStrokeColor(RGB(0xFFFFFF, alpha: 0.65).cg)
                c.setLineWidth(2.0)
                c.strokePath()
                c.restoreGState()
            }
        }

        return ctx.makeImage()!
    }

    // MARK: - 6. Dot Journal

    private static func renderDotJournal() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = PaperShellPalette(
            backTop: RGB(0xE9E0CE),
            backBottom: RGB(0xD4C7B0),
            frontTop: RGB(0xF9F4E9),
            frontMid: RGB(0xF1E9D9),
            frontBottom: RGB(0xE6DBC6),
            topHighlightAlpha: 0.66,
            outerDarkBorderAlpha: 0.08,
            innerRimAlpha: 0.34,
            noiseOpacity: 0.044,
            noiseSeed: 2371,
            backRimAlpha: 0.46
        )

        _ = drawPaperBack(ctx, palette: palette)

        // Peeking muted ochre & slate index tabs
        drawPeekingCard(ctx, rect: CGRect(x: 618, y: 678, width: 148, height: 100), tint: RGB(0xDDA94B), corner: 14)
        drawPeekingCard(ctx, rect: CGRect(x: 716, y: 668, width: 120, height: 96), tint: RGB(0x6C8798), corner: 14)

        _ = drawPaperFront(ctx, palette: palette) { c in
            // Warm sewn spine groove shadow on left
            drawLinearGradient(
                c,
                colors: [RGB(0x705B42, alpha: 0.14), RGB(0x705B42, alpha: 0.0)],
                start: CGPoint(x: folderLeft + 44, y: 432),
                end: CGPoint(x: folderLeft + 108, y: 432)
            )
            c.saveGState()
            c.setStrokeColor(RGB(0x6E5B46, alpha: 0.22).cg)
            c.setLineWidth(2.0)
            c.setLineDash(phase: 0, lengths: [14, 16])
            c.move(to: CGPoint(x: folderLeft + 48, y: folderBottom + 36))
            c.addLine(to: CGPoint(x: folderLeft + 48, y: folderFrontTop - 36))
            c.strokePath()
            c.restoreGState()

            // Crisp warm bone dot-grid matrix
            let startX = folderLeft + 114
            let endX = folderRight - 64
            let startY = folderBottom + 56
            let endY = folderFrontTop - 56
            let spacing: CGFloat = 34
            c.saveGState()
            c.setFillColor(RGB(0x8C7E6A, alpha: 0.44).cg)
            var y = startY
            while y <= endY + 0.5 {
                var x = startX
                while x <= endX + 0.5 {
                    c.fillEllipse(in: CGRect(x: x - 2.6, y: y - 2.6, width: 5.2, height: 5.2))
                    x += spacing
                }
                y += spacing
            }
            c.restoreGState()

            // Minimalist ochre highlighter bar & bullet checkboxes on left side
            c.saveGState()
            let hiRect = CGRect(x: startX - 10, y: 534, width: 280, height: 34)
            c.addPath(CGPath(roundedRect: hiRect, cornerWidth: 8, cornerHeight: 8, transform: nil))
            c.setFillColor(RGB(0xE8BC66, alpha: 0.34).cg)
            c.fillPath()

            c.setStrokeColor(RGB(0x52483C, alpha: 0.55).cg)
            c.setFillColor(RGB(0x52483C, alpha: 0.55).cg)
            c.setLineWidth(3.5)
            c.setLineCap(.round)
            c.move(to: CGPoint(x: startX + 2, y: 551)); c.addLine(to: CGPoint(x: startX + 190, y: 551)); c.strokePath()

            let rowYs: [CGFloat] = [466, 398, 330]
            let lineLens: [CGFloat] = [235, 192, 260]
            for (i, ry) in rowYs.enumerated() {
                let box = CGRect(x: startX + 2, y: ry - 11, width: 22, height: 22)
                c.addPath(CGPath(roundedRect: box, cornerWidth: 5, cornerHeight: 5, transform: nil))
                c.setLineWidth(2.6)
                c.strokePath()
                if i == 0 {
                    c.setStrokeColor(RGB(0xB84A3E, alpha: 0.85).cg)
                    c.move(to: CGPoint(x: startX + 7, y: ry - 1))
                    c.addLine(to: CGPoint(x: startX + 12, y: ry - 6))
                    c.addLine(to: CGPoint(x: startX + 22, y: ry + 7))
                    c.strokePath()
                    c.setStrokeColor(RGB(0x52483C, alpha: 0.50).cg)
                }
                c.setLineWidth(3.0)
                c.move(to: CGPoint(x: startX + 42, y: ry))
                c.addLine(to: CGPoint(x: startX + 42 + lineLens[i], y: ry))
                c.strokePath()
            }
            c.restoreGState()

            // Woven terracotta-burgundy ribbon bookmark with swallowtail notch
            let rx: CGFloat = 716
            let rw: CGFloat = 78
            let ribbonTop = folderFrontTop + 4
            let ribbonBottom = folderBottom + 36
            let ribbon = CGMutablePath()
            ribbon.move(to: CGPoint(x: rx, y: ribbonTop))
            ribbon.addLine(to: CGPoint(x: rx + rw, y: ribbonTop))
            ribbon.addLine(to: CGPoint(x: rx + rw, y: ribbonBottom))
            ribbon.addLine(to: CGPoint(x: rx + rw * 0.5, y: ribbonBottom + 42))
            ribbon.addLine(to: CGPoint(x: rx, y: ribbonBottom))
            ribbon.closeSubpath()

            c.saveGState()
            c.setShadow(offset: CGSize(width: -4, height: -8), blur: 18, color: RGB(0x47231C, alpha: 0.30).cg)
            c.addPath(ribbon)
            c.setFillColor(RGB(0xB84A3E).cg)
            c.fillPath()
            c.restoreGState()

            c.saveGState()
            c.addPath(ribbon)
            c.clip()
            drawLinearGradient(
                c,
                colors: [RGB(0xCA5B4D), RGB(0xA63B30), RGB(0x882E25)],
                start: CGPoint(x: rx, y: 460),
                end: CGPoint(x: rx + rw, y: 460)
            )
            // Subtle woven grosgrain rib sheen
            c.setStrokeColor(RGB(0xFFFFFF, alpha: 0.08).cg)
            c.setLineWidth(1.5)
            var gy = ribbonBottom
            while gy < ribbonTop {
                c.move(to: CGPoint(x: rx, y: gy))
                c.addLine(to: CGPoint(x: rx + rw, y: gy))
                gy += 6
            }
            c.strokePath()
            // Fine gold-ivory stitched borders along ribbon edges
            c.setStrokeColor(RGB(0xF6D9BE, alpha: 0.35).cg)
            c.setLineWidth(2.0)
            c.move(to: CGPoint(x: rx + 7, y: ribbonTop)); c.addLine(to: CGPoint(x: rx + 7, y: ribbonBottom + 12))
            c.move(to: CGPoint(x: rx + rw - 7, y: ribbonTop)); c.addLine(to: CGPoint(x: rx + rw - 7, y: ribbonBottom + 12))
            c.strokePath()
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 7. Cardboard

    private static func renderCardboard() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = PaperShellPalette(
            backTop: RGB(0xAE8254),
            backBottom: RGB(0x865E38),
            frontTop: RGB(0xC99F6E),
            frontMid: RGB(0xB48757),
            frontBottom: RGB(0x9C7144),
            topHighlightAlpha: 0.24,
            outerDarkBorderAlpha: 0.10,
            innerRimAlpha: 0.12,
            noiseOpacity: 0.10,
            noiseSeed: 2381,
            backRimAlpha: 0.20
        )

        _ = drawPaperBack(ctx, palette: palette) { c in
            drawPaperFibers(c, rect: fullRect, seed: 2383, fiberCount: 160, speckCount: 140)
        }

        // Peeking ivory parcel shipping manifest sticker
        drawPeekingCard(ctx, rect: CGRect(x: 204, y: 668, width: 390, height: 112), tint: RGB(0xFBF6EC), corner: 10, angle: -0.02)
        ctx.saveGState()
        ctx.translateBy(x: 399, y: 724)
        ctx.rotate(by: -0.02)
        ctx.setFillColor(RGB(0x2B241E, alpha: 0.72).cg)
        var bx: CGFloat = -152
        var rng = RNG(seed: 2385)
        while bx < 100 {
            let bw = rng.range(3, 9)
            ctx.fill(CGRect(x: bx, y: 12, width: bw, height: 34))
            bx += bw + rng.range(3, 6)
        }
        ctx.restoreGState()

        _ = drawPaperFront(ctx, palette: palette) { c in
            // Ribbed horizontal corrugated fluting bands
            var ry = folderBottom
            let flutePitch: CGFloat = 18
            while ry < folderFrontTop {
                c.saveGState()
                c.clip(to: CGRect(x: folderLeft, y: ry, width: folderRight - folderLeft, height: flutePitch))
                drawLinearGradient(
                    c,
                    colors: [RGB(0x52351A, alpha: 0.11), RGB(0xF3D9B2, alpha: 0.08), RGB(0x52351A, alpha: 0.07)],
                    start: CGPoint(x: 512, y: ry),
                    end: CGPoint(x: 512, y: ry + flutePitch)
                )
                c.restoreGState()
                ry += flutePitch
            }

            // Exposed wavy corrugated edge lining along very top lip
            let waveY = folderFrontTop - 11
            c.saveGState()
            c.setFillColor(RGB(0x6E4826, alpha: 0.45).cg)
            c.fill(CGRect(x: folderLeft, y: folderFrontTop - 22, width: folderRight - folderLeft, height: 22))
            let wave = CGMutablePath()
            var wx = folderLeft
            wave.move(to: CGPoint(x: wx, y: waveY))
            while wx < folderRight + 24 {
                wave.addQuadCurve(to: CGPoint(x: wx + 18, y: waveY), control: CGPoint(x: wx + 9, y: waveY + 12))
                wave.addQuadCurve(to: CGPoint(x: wx + 36, y: waveY), control: CGPoint(x: wx + 27, y: waveY - 12))
                wx += 36
            }
            c.addPath(wave)
            c.setStrokeColor(RGB(0xE0BE90, alpha: 0.72).cg)
            c.setLineWidth(3.0)
            c.strokePath()
            c.restoreGState()

            drawPaperFibers(
                c,
                rect: frontRect,
                seed: 2387,
                fiberCount: 340,
                speckCount: 310,
                lightColor: RGB(0xF3DCBA, alpha: 0.24),
                darkColor: RGB(0x472E16, alpha: 0.28)
            )

            // Glossy translucent amber packing tape strip across upper-middle
            drawWashiStrip(
                c,
                center: CGPoint(x: 512, y: 512),
                length: 636,
                thickness: 122,
                angle: 0.015,
                base: RGB(0xDFBD82, alpha: 0.62),
                seed: 2389
            ) { tc, len, thick in
                drawLinearGradient(
                    tc,
                    colors: [RGB(0xFFFFFF, alpha: 0.34), RGB(0xFFFFFF, alpha: 0.04), RGB(0x9C6D37, alpha: 0.12)],
                    start: CGPoint(x: -len * 0.2, y: thick * 0.5),
                    end: CGPoint(x: len * 0.2, y: -thick * 0.5)
                )
                // Diagonal glossy glare bands
                tc.setFillColor(RGB(0xFFFFFF, alpha: 0.20).cg)
                tc.addPath(polygonPath([
                    CGPoint(x: -160, y: -thick),
                    CGPoint(x: -88, y: -thick),
                    CGPoint(x: -24, y: thick),
                    CGPoint(x: -96, y: thick),
                ]))
                tc.fillPath()
                tc.setFillColor(RGB(0xFFFFFF, alpha: 0.12).cg)
                tc.addPath(polygonPath([
                    CGPoint(x: -54, y: -thick),
                    CGPoint(x: -26, y: -thick),
                    CGPoint(x: 38, y: thick),
                    CGPoint(x: 10, y: thick),
                ]))
                tc.fillPath()
            }

            // Minimalist dark-ink parcel handling stamps (bottom-left)
            c.saveGState()
            let ink = RGB(0x3D2A1A, alpha: 0.64)
            c.setStrokeColor(ink.cg)
            c.setFillColor(ink.cg)
            c.setLineWidth(4.5)
            c.setLineCap(.round)
            c.setLineJoin(.round)

            // This-Side-Up arrows icon
            for ax in [210.0 as CGFloat, 250.0 as CGFloat] {
                c.move(to: CGPoint(x: ax, y: 266)); c.addLine(to: CGPoint(x: ax, y: 332))
                c.move(to: CGPoint(x: ax - 14, y: 314)); c.addLine(to: CGPoint(x: ax, y: 332)); c.addLine(to: CGPoint(x: ax + 14, y: 314))
            }
            c.strokePath()
            c.move(to: CGPoint(x: 192, y: 252)); c.addLine(to: CGPoint(x: 268, y: 252)); c.strokePath()

            // Fragile glass outline box
            let gBox = CGPath(roundedRect: CGRect(x: 306, y: 242, width: 92, height: 104), cornerWidth: 10, cornerHeight: 10, transform: nil)
            c.addPath(gBox); c.strokePath()
            c.move(to: CGPoint(x: 334, y: 264)); c.addLine(to: CGPoint(x: 370, y: 264))
            c.move(to: CGPoint(x: 352, y: 264)); c.addLine(to: CGPoint(x: 352, y: 294))
            c.strokePath()
            let cup = CGMutablePath()
            cup.move(to: CGPoint(x: 332, y: 328))
            cup.addLine(to: CGPoint(x: 372, y: 328))
            cup.addLine(to: CGPoint(x: 368, y: 306))
            cup.addQuadCurve(to: CGPoint(x: 336, y: 306), control: CGPoint(x: 352, y: 288))
            cup.closeSubpath()
            c.addPath(cup); c.fillPath()

            // Compact barcode block bottom-right
            var bcx: CGFloat = 656
            var bcrng = RNG(seed: 2393)
            while bcx < 840 {
                let w = bcrng.range(3.5, 11)
                c.fill(CGRect(x: bcx, y: 246, width: w, height: 58))
                bcx += w + bcrng.range(4, 8)
            }
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 8. Classic Manila

    private static func renderClassicManila() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = PaperShellPalette(
            backTop: RGB(0xD8B46E),
            backBottom: RGB(0xB8914B),
            frontTop: RGB(0xEFD59B),
            frontMid: RGB(0xE1C17C),
            frontBottom: RGB(0xCEA860),
            topHighlightAlpha: 0.56,
            outerDarkBorderAlpha: 0.08,
            innerRimAlpha: 0.28,
            noiseOpacity: 0.058,
            noiseSeed: 2401,
            backRimAlpha: 0.36
        )

        _ = drawPaperBack(ctx, palette: palette) { c in
            drawPaperFibers(c, rect: fullRect, seed: 2405, fiberCount: 150, speckCount: 110, lightColor: RGB(0xFFF6D9, alpha: 0.25), darkColor: RGB(0x7B5B25, alpha: 0.16))
        }

        // Peeking crisp typed dossier page
        drawPeekingCard(ctx, rect: CGRect(x: 162, y: 668, width: 690, height: 108), tint: RGB(0xFCFAF3), corner: 12)

        _ = drawPaperFront(ctx, palette: palette) { c in
            drawPaperFibers(
                c,
                rect: frontRect,
                seed: 2409,
                fiberCount: 220,
                speckCount: 160,
                lightColor: RGB(0xFFF6D6, alpha: 0.24),
                darkColor: RGB(0x765420, alpha: 0.18)
            )

            // Nostalgic horizontal manila envelope flap across the top
            let flapBottomY: CGFloat = 534
            let flap = CGMutablePath()
            flap.move(to: CGPoint(x: folderLeft, y: folderFrontTop))
            flap.addLine(to: CGPoint(x: folderRight, y: folderFrontTop))
            flap.addLine(to: CGPoint(x: folderRight, y: flapBottomY + 42))
            flap.addArc(tangent1End: CGPoint(x: folderRight, y: flapBottomY), tangent2End: CGPoint(x: folderRight - 42, y: flapBottomY), radius: 42)
            flap.addLine(to: CGPoint(x: folderLeft + 42, y: flapBottomY))
            flap.addArc(tangent1End: CGPoint(x: folderLeft, y: flapBottomY), tangent2End: CGPoint(x: folderLeft, y: flapBottomY + 42), radius: 42)
            flap.closeSubpath()

            c.saveGState()
            c.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x5E4114, alpha: 0.22).cg)
            c.addPath(flap)
            c.setFillColor(RGB(0xF1D9A0).cg)
            c.fillPath()
            c.restoreGState()

            c.saveGState()
            c.addPath(flap)
            c.clip()
            drawLinearGradient(
                c,
                colors: [RGB(0xF4DEAC), RGB(0xE0BE78)],
                start: CGPoint(x: 512, y: folderFrontTop),
                end: CGPoint(x: 512, y: flapBottomY)
            )
            drawPaperFibers(c, rect: CGRect(x: folderLeft, y: flapBottomY, width: folderRight - folderLeft, height: folderFrontTop - flapBottomY), seed: 2411, fiberCount: 90, speckCount: 60, lightColor: RGB(0xFFF6D6, alpha: 0.20), darkColor: RGB(0x765420, alpha: 0.14))
            c.restoreGState()
            drawSubtleDarkBorder(c, path: flap, alpha: 0.09, width: 2.0)

            // Twin-button kraft-and-brass clasp + figure-8 braided twine string
            let topBtn = CGPoint(x: 512, y: 572)
            let botBtn = CGPoint(x: 512, y: 360)

            // Twine figure-8 loop cast shadow
            let twine = CGMutablePath()
            twine.move(to: CGPoint(x: topBtn.x - 16, y: topBtn.y + 8))
            twine.addCurve(to: CGPoint(x: botBtn.x + 26, y: botBtn.y - 6), control1: CGPoint(x: 556, y: 500), control2: CGPoint(x: 472, y: 428))
            twine.addArc(center: botBtn, radius: 26, startAngle: 0, endAngle: .pi, clockwise: true)
            twine.addCurve(to: CGPoint(x: topBtn.x + 24, y: topBtn.y + 8), control1: CGPoint(x: 548, y: 432), control2: CGPoint(x: 468, y: 506))
            twine.addArc(center: topBtn, radius: 24, startAngle: 0, endAngle: .pi, clockwise: false)

            func drawCardboardWasher(center: CGPoint) {
                let r: CGFloat = 46
                let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                c.saveGState()
                c.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x5A3B12, alpha: 0.30).cg)
                c.addEllipse(in: rect)
                c.setFillColor(RGB(0xB4493B).cg)
                c.fillPath()
                c.restoreGState()

                c.saveGState()
                c.addEllipse(in: rect)
                c.clip()
                drawRadialGradient(
                    c,
                    colors: [RGB(0xD26554), RGB(0xAA4133), RGB(0x7E2A20)],
                    center: CGPoint(x: center.x - 12, y: center.y + 14),
                    radius: r * 1.4
                )
                c.restoreGState()

                c.saveGState()
                c.addEllipse(in: rect)
                c.setStrokeColor(RGB(0x000000, alpha: 0.14).cg)
                c.setLineWidth(2.0)
                c.strokePath()
                c.restoreGState()

                // Brass eyelet grommet in center
                drawMetallicRivet(c, center: center, radius: 15, baseColor: 0xD2A74F)
            }

            drawCardboardWasher(center: topBtn)
            drawCardboardWasher(center: botBtn)

            // Draw braided natural hemp twine over buttons
            c.saveGState()
            c.setShadow(offset: CGSize(width: 2, height: -4), blur: 6, color: RGB(0x4D320E, alpha: 0.30).cg)
            c.addPath(twine)
            c.setStrokeColor(RGB(0xEDE2C7).cg)
            c.setLineWidth(9.0)
            c.setLineCap(.round)
            c.setLineJoin(.round)
            c.strokePath()
            c.restoreGState()

            c.saveGState()
            c.addPath(twine)
            c.setStrokeColor(RGB(0xAE966A, alpha: 0.65).cg)
            c.setLineWidth(3.0)
            c.setLineDash(phase: 0, lengths: [6, 8])
            c.strokePath()
            c.restoreGState()

            // Re-stamp brass grommet caps slightly above loop wraps
            drawMetallicRivet(c, center: topBtn, radius: 13, baseColor: 0xD7AE57)
            drawMetallicRivet(c, center: botBtn, radius: 13, baseColor: 0xD7AE57)

            // Faint classic stamped "CONFIDENTIAL / ARCHIVE" ruled address lines bottom-left
            c.saveGState()
            c.setStrokeColor(RGB(0x8D6E35, alpha: 0.38).cg)
            c.setLineWidth(2.0)
            for i in 0..<3 {
                let ly = 236 + CGFloat(i) * 28
                c.move(to: CGPoint(x: 162, y: ly))
                c.addLine(to: CGPoint(x: 374, y: ly))
            }
            c.strokePath()
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 9. Scrapbook

    private static func renderScrapbook() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = PaperShellPalette(
            backTop: RGB(0xB88A5A),
            backBottom: RGB(0x8C6138),
            frontTop: RGB(0xC99E6F),
            frontMid: RGB(0xB18354),
            frontBottom: RGB(0x966B3F),
            topHighlightAlpha: 0.28,
            outerDarkBorderAlpha: 0.09,
            innerRimAlpha: 0.14,
            noiseOpacity: 0.085,
            noiseSeed: 2421,
            backRimAlpha: 0.24
        )

        _ = drawPaperBack(ctx, palette: palette) { c in
            drawCorkTexture(c, rect: fullRect, seed: 2423, count: 420)
        }

        // Peeking pastel scrapbook cardstock layers
        drawPeekingCard(ctx, rect: CGRect(x: 168, y: 668, width: 320, height: 112), tint: RGB(0xD2E4EC), corner: 10, angle: -0.025)
        drawPeekingCard(ctx, rect: CGRect(x: 472, y: 672, width: 332, height: 112), tint: RGB(0xF6D9D1), corner: 10, angle: 0.022)

        _ = drawPaperFront(ctx, palette: palette) { c in
            drawCorkTexture(c, rect: frontRect, seed: 2427, count: 880)

            // Tilted blank instant-photo frame
            let cx: CGFloat = 512
            let cy: CGFloat = 426
            let angle: CGFloat = -0.075
            let frameRect = CGRect(x: -172, y: -194, width: 344, height: 388)
            let framePath = CGPath(roundedRect: frameRect, cornerWidth: 10, cornerHeight: 10, transform: nil)

            c.saveGState()
            c.translateBy(x: cx, y: cy)
            c.rotate(by: angle)
            c.setShadow(offset: CGSize(width: 4, height: -14), blur: 28, color: RGB(0x3B230E, alpha: 0.36).cg)
            c.addPath(framePath)
            c.setFillColor(RGB(0xFBF8F1).cg)
            c.fillPath()
            c.restoreGState()

            c.saveGState()
            c.translateBy(x: cx, y: cy)
            c.rotate(by: angle)
            c.addPath(framePath)
            c.clip()
            drawLinearGradient(
                c,
                colors: [RGB(0xFFFFFF), RGB(0xEFE8DA)],
                start: CGPoint(x: 0, y: 194),
                end: CGPoint(x: 0, y: -194)
            )
            // Blank instant-photo inner well (classic thick bottom chin!)
            let wellRect = CGRect(x: -146, y: -102, width: 292, height: 268)
            c.saveGState()
            let wellPath = CGPath(roundedRect: wellRect, cornerWidth: 4, cornerHeight: 4, transform: nil)
            c.addPath(wellPath)
            c.clip()
            drawLinearGradient(
                c,
                colors: [RGB(0x5B7B85), RGB(0x7DA1A4), RGB(0xB8C7BA)],
                start: CGPoint(x: -80, y: 166),
                end: CGPoint(x: 80, y: -102)
            )
            // Subtle glossy film reflection diagonal
            c.setFillColor(RGB(0xFFFFFF, alpha: 0.16).cg)
            c.addPath(polygonPath([
                CGPoint(x: -150, y: 10),
                CGPoint(x: -40, y: 168),
                CGPoint(x: 42, y: 168),
                CGPoint(x: -150, y: -96),
            ]))
            c.fillPath()
            c.restoreGState()
            // Recessed inner frame bevel
            c.addPath(wellPath)
            c.setStrokeColor(RGB(0x000000, alpha: 0.16).cg)
            c.setLineWidth(2.0)
            c.strokePath()
            c.restoreGState()

            c.saveGState()
            c.translateBy(x: cx, y: cy)
            c.rotate(by: angle)
            c.addPath(framePath)
            c.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            c.setLineWidth(2.0)
            c.strokePath()
            c.restoreGState()

            // Two masking tape strips pinning the blank frame corners
            drawWashiStrip(
                c,
                center: CGPoint(x: 344, y: 590),
                length: 146,
                thickness: 44,
                angle: 0.62,
                base: RGB(0xEFE1BE, alpha: 0.88),
                seed: 2431
            ) { tc, len, thick in
                drawLinearGradient(tc, colors: [RGB(0xFFFFFF, alpha: 0.25), RGB(0x000000, alpha: 0.05)], start: CGPoint(x: 0, y: thick * 0.5), end: CGPoint(x: 0, y: -thick * 0.5))
                _ = len
            }
            drawWashiStrip(
                c,
                center: CGPoint(x: 688, y: 274),
                length: 146,
                thickness: 44,
                angle: 0.64,
                base: RGB(0xE8B4A7, alpha: 0.86),
                seed: 2433
            ) { tc, len, thick in
                tc.setFillColor(RGB(0xFFFFFF, alpha: 0.52).cg)
                var sx = -len * 0.42
                while sx < len * 0.44 {
                    tc.fillEllipse(in: CGRect(x: sx - 4, y: -4, width: 8, height: 8))
                    sx += 22
                }
                _ = thick
            }

            // Shiny brass thumbtack in top-right cork corner
            drawMetallicRivet(c, center: CGPoint(x: 842, y: 626), radius: 19, baseColor: 0xD7A44E)
        }

        return ctx.makeImage()!
    }

    private static func drawCorkTexture(_ ctx: CGContext, rect: CGRect, seed: UInt64, count: Int) {
        var rng = RNG(seed: seed)
        ctx.saveGState()
        for _ in 0..<count {
            let x = rng.range(rect.minX, rect.maxX)
            let y = rng.range(rect.minY, rect.maxY)
            let rw = rng.range(4, 15)
            let rh = rng.range(3, 11)
            let pick = rng.next()
            let col: RGB
            if pick < 0.34 {
                col = RGB(0x6D4624, alpha: rng.range(0.14, 0.30))
            } else if pick < 0.68 {
                col = RGB(0xE6BF8D, alpha: rng.range(0.14, 0.28))
            } else {
                col = RGB(0x9C6B3B, alpha: rng.range(0.18, 0.34))
            }
            ctx.saveGState()
            ctx.translateBy(x: x, y: y)
            ctx.rotate(by: rng.range(0, CGFloat.pi))
            ctx.setFillColor(col.cg)
            ctx.addPath(CGPath(roundedRect: CGRect(x: -rw * 0.5, y: -rh * 0.5, width: rw, height: rh), cornerWidth: 2, cornerHeight: 2, transform: nil))
            ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.restoreGState()
    }

    // MARK: - 10. Tracing Paper

    private static func renderTracingPaper() -> CGImage {
        let ctx = makeContext(size: Int(S))
        // Cool muted slate-blue architectural backing showing through frosted translucent vellum front
        let palette = PaperShellPalette(
            backTop: RGB(0x4D7294),
            backBottom: RGB(0x2E4B68),
            frontTop: RGB(0xF0F4F8, alpha: 0.90),
            frontMid: RGB(0xE5ECF3, alpha: 0.88),
            frontBottom: RGB(0xD8E2EC, alpha: 0.92),
            topHighlightAlpha: 0.78,
            outerDarkBorderAlpha: 0.08,
            innerRimAlpha: 0.45,
            noiseOpacity: 0.032,
            noiseSeed: 2441,
            backRimAlpha: 0.36
        )

        _ = drawPaperBack(ctx, palette: palette) { c in
            // Faint crisp white drafting grid on the slate backing folder
            c.saveGState()
            c.setStrokeColor(RGB(0xD8ECFA, alpha: 0.20).cg)
            c.setLineWidth(1.5)
            var x = folderLeft
            while x <= folderRight {
                c.move(to: CGPoint(x: x, y: folderFrontTop - 20))
                c.addLine(to: CGPoint(x: x, y: tabTopY))
                x += 36
            }
            var y = folderFrontTop
            while y <= tabTopY {
                c.move(to: CGPoint(x: folderLeft, y: y))
                c.addLine(to: CGPoint(x: folderRight, y: y))
                y += 36
            }
            c.strokePath()
            c.restoreGState()
        }

        // Underlying crisp slate drafting blueprint visible behind translucent vellum
        let front = folderFrontPath()
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x456A8E), RGB(0x305070)],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        // Architectural circles & crosshairs softly peeking through vellum
        ctx.setStrokeColor(RGB(0xE6F4FF, alpha: 0.38).cg)
        ctx.setLineWidth(2.5)
        ctx.addArc(center: CGPoint(x: 472, y: 428), radius: 170, startAngle: 0, endAngle: .pi * 2, clockwise: false)
        ctx.strokePath()
        ctx.setLineWidth(1.5)
        ctx.addArc(center: CGPoint(x: 472, y: 428), radius: 112, startAngle: 0, endAngle: .pi * 2, clockwise: false)
        ctx.strokePath()
        ctx.move(to: CGPoint(x: 160, y: 428)); ctx.addLine(to: CGPoint(x: 840, y: 428))
        ctx.move(to: CGPoint(x: 472, y: 200)); ctx.addLine(to: CGPoint(x: 472, y: 660))
        ctx.strokePath()

        // Frosted translucent vellum overlay sheet 1
        drawLinearGradient(
            ctx,
            colors: [RGB(0xF6F9FC, alpha: 0.80), RGB(0xE6EEF6, alpha: 0.78), RGB(0xDCE6F0, alpha: 0.82)],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        addSubtleNoise(ctx, rect: frontRect, opacity: 0.036, seed: 2445)

        // Second angled overlapping tracing-paper sheet with folded corner edge
        ctx.saveGState()
        let vellumSheet = polygonPath([
            CGPoint(x: 196, y: 240),
            CGPoint(x: 786, y: 288),
            CGPoint(x: 742, y: 626),
            CGPoint(x: 234, y: 584),
        ])
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: RGB(0x1D3248, alpha: 0.16).cg)
        ctx.addPath(vellumSheet)
        ctx.setFillColor(RGB(0xF9FBFD, alpha: 0.64).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(vellumSheet)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.85).cg)
        ctx.setLineWidth(2.5)
        ctx.strokePath()
        ctx.addPath(vellumSheet)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
        ctx.setLineWidth(1.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Crisp black/indigo technical ink drafting marks drawn right on top of the vellum
        ctx.saveGState()
        let ink = RGB(0x1E2F42, alpha: 0.84)
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(3.0)
        ctx.setLineCap(.round)
        ctx.addArc(center: CGPoint(x: 472, y: 428), radius: 132, startAngle: 0.35, endAngle: 4.55, clockwise: false)
        ctx.strokePath()
        ctx.setLineWidth(2.0)
        ctx.setLineDash(phase: 0, lengths: [9, 8])
        ctx.addArc(center: CGPoint(x: 472, y: 428), radius: 132, startAngle: 4.55, endAngle: 6.63, clockwise: false)
        ctx.strokePath()
        ctx.setLineDash(phase: 0, lengths: [])
        // Crosshair tick mark & radius vector
        ctx.move(to: CGPoint(x: 452, y: 428)); ctx.addLine(to: CGPoint(x: 492, y: 428))
        ctx.move(to: CGPoint(x: 472, y: 408)); ctx.addLine(to: CGPoint(x: 472, y: 448))
        ctx.move(to: CGPoint(x: 472, y: 428)); ctx.addLine(to: CGPoint(x: 564, y: 522))
        ctx.strokePath()
        ctx.setFillColor(RGB(0x2B5B84, alpha: 0.90).cg)
        ctx.fillEllipse(in: CGRect(x: 558, y: 516, width: 12, height: 12))
        ctx.restoreGState()

        // Sleek sharpened wooden cedar drafting pencil resting across the corner
        ctx.saveGState()
        ctx.translateBy(x: 646, y: 428)
        ctx.rotate(by: -0.76)
        ctx.setShadow(offset: CGSize(width: 4, height: -10), blur: 16, color: RGB(0x162436, alpha: 0.24).cg)
        let body = CGPath(roundedRect: CGRect(x: -116, y: -15, width: 224, height: 30), cornerWidth: 4, cornerHeight: 4, transform: nil)
        ctx.addPath(body)
        ctx.setFillColor(RGB(0xD89B4C).cg)
        ctx.fillPath()
        // Faceted pencil stripes
        ctx.saveGState()
        ctx.addPath(body); ctx.clip()
        ctx.setFillColor(RGB(0xF0BA68).cg); ctx.fill(CGRect(x: -116, y: 5, width: 224, height: 10))
        ctx.setFillColor(RGB(0xB87A32).cg); ctx.fill(CGRect(x: -116, y: -15, width: 224, height: 10))
        ctx.restoreGState()
        // Sharpened cone wood + graphite tip
        ctx.addPath(polygonPath([CGPoint(x: -116, y: -15), CGPoint(x: -162, y: 0), CGPoint(x: -116, y: 15)]))
        ctx.setFillColor(RGB(0xEAD0A8).cg); ctx.fillPath()
        ctx.addPath(polygonPath([CGPoint(x: -146, y: -5.5), CGPoint(x: -162, y: 0), CGPoint(x: -146, y: 5.5)]))
        ctx.setFillColor(RGB(0x2A2E35).cg); ctx.fillPath()
        // Silver ferrule & dusty rose eraser
        ctx.setFillColor(RGB(0xC2CAD4).cg); ctx.fill(CGRect(x: 96, y: -15.5, width: 24, height: 31))
        ctx.setFillColor(RGB(0xE08E8E).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: 118, y: -14, width: 26, height: 28), cornerWidth: 7, cornerHeight: 7, transform: nil))
        ctx.fillPath()
        ctx.restoreGState()

        ctx.restoreGState()
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: palette.topHighlightAlpha, borderAlpha: palette.innerRimAlpha)
        drawSubtleDarkBorder(ctx, path: front, alpha: 0.08, width: 2.0)

        return ctx.makeImage()!
    }
}
