import AppKit
import CoreGraphics
import Foundation

enum LegendsTwoPack {
    private static let packID = "pack-legends-two"
    private static let categoryName = "Marvel Vol. 2"

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let folderDir = resourcesDir.appendingPathComponent("IconPacks/LegendsTwo")

        let specs: [(id: String, name: String, draw: () -> CGImage)] = [
            ("legend-quantum-shrink", "Ant-Man", renderQuantumScale),
            ("legend-amber-wings", "Wasp", renderAmberWings),
            ("legend-chaos-hex", "Scarlet Witch", renderChaosHex),
            ("legend-solar-synth", "Vision", renderSolarSynth),
            ("legend-sky-wings", "Falcon", renderSkyWings),
            ("legend-winter-arm", "Winter Soldier", renderWinterSteel),
            ("legend-adamantium", "Wolverine", renderTripleSlash),
            ("legend-tactical-duo", "Deadpool", renderCrimsonBlades),
            ("legend-star-outlaw", "Star-Lord", renderStarOutlaw),
            ("legend-ten-rings", "Shang-Chi", renderTenRings),
        ]

        var icons: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for item in specs {
            let image = item.draw()
            try savePNG(image, to: folderDir.appendingPathComponent("\(item.id).png"))

            icons.append(IconSpec(
                id: item.id,
                name: item.name,
                category: categoryName,
                packID: packID,
                imagePath: "IconPacks/LegendsTwo/\(item.id).png",
                isPaid: true
            ))
            rendered.append((item.id, image))
            byID[item.id] = image
        }

        let coverImages = [
            byID["legend-chaos-hex"],
            byID["legend-adamantium"],
            byID["legend-ten-rings"],
        ].compactMap { $0 }

        let cover = renderLegendsTwoCover(images: coverImages)
        try savePNG(cover, to: coversDir.appendingPathComponent("legends-two-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: categoryName,
            description: "Ten iconic hero folders including Ant-Man, Wasp, Scarlet Witch, Vision, Wolverine, Deadpool, Star-Lord, and Shang-Chi.",
            coverImagePath: "IconPacks/Covers/legends-two-cover.png",
            isPaid: true,
            sortOrder: 30
        )

        return PackOutput(pack: pack, icons: icons, rendered: rendered)
    }

    // MARK: - Shared Layout & Core Drawing Helpers

    private static let center = CGPoint(x: 512, y: 432)
    private static let frontRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: folderFrontTop - folderBottom
    )
    private static let fullRect = CGRect(x: 0, y: 0, width: S, height: S)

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

    private static func hexagonPath(center c: CGPoint, radius: CGFloat, rotation: CGFloat = CGFloat.pi / 6) -> CGPath {
        let pts = (0..<6).map { i -> CGPoint in
            let a = rotation + CGFloat(i) * (CGFloat.pi / 3)
            return CGPoint(x: c.x + cos(a) * radius, y: c.y + sin(a) * radius)
        }
        return poly(pts, closed: true)
    }

    private static func diamondPath(center c: CGPoint, rx: CGFloat, ry: CGFloat) -> CGPath {
        poly([
            CGPoint(x: c.x, y: c.y + ry),
            CGPoint(x: c.x + rx, y: c.y),
            CGPoint(x: c.x, y: c.y - ry),
            CGPoint(x: c.x - rx, y: c.y),
        ], closed: true)
    }

    private static func fourPointStarPath(center c: CGPoint, outer: CGFloat, inner: CGFloat, rotation: CGFloat = 0) -> CGPath {
        let p = CGMutablePath()
        for i in 0..<8 {
            let r = i % 2 == 0 ? outer : inner
            let a = rotation + CGFloat(i) * (CGFloat.pi / 4)
            let pt = CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    private static func ellipsePath(center c: CGPoint, rx: CGFloat, ry: CGFloat, rotation: CGFloat = 0) -> CGPath {
        var t = CGAffineTransform(translationX: c.x, y: c.y)
        if rotation != 0 {
            t = t.rotated(by: rotation)
        }
        let rect = CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)
        return CGPath(ellipseIn: rect, transform: &t)
    }

    private static func drawBrushedMetal(
        _ ctx: CGContext,
        rect: CGRect,
        horizontal: Bool = true,
        lightAlpha: CGFloat = 0.055,
        darkAlpha: CGFloat = 0.075,
        step: CGFloat = 2.6,
        seed: UInt64 = 101
    ) {
        ctx.saveGState()
        ctx.clip(to: rect)
        var rng = RNG(state: seed)
        if horizontal {
            var y = rect.minY
            while y <= rect.maxY {
                let bright = rng.unit() > 0.48
                let a = bright ? rng.range(lightAlpha * 0.25, lightAlpha) : rng.range(darkAlpha * 0.25, darkAlpha)
                ctx.setStrokeColor(RGB(bright ? 0xFFFFFF : 0x000000, alpha: a).cg)
                ctx.setLineWidth(rng.range(0.7, 1.9))
                let sx = rect.minX - rng.range(0, 40)
                let ex = rect.maxX + rng.range(0, 40)
                ctx.move(to: CGPoint(x: sx, y: y))
                ctx.addLine(to: CGPoint(x: ex, y: y))
                ctx.strokePath()
                y += step + rng.range(0, 1.8)
            }
        } else {
            var x = rect.minX
            while x <= rect.maxX {
                let bright = rng.unit() > 0.48
                let a = bright ? rng.range(lightAlpha * 0.25, lightAlpha) : rng.range(darkAlpha * 0.25, darkAlpha)
                ctx.setStrokeColor(RGB(bright ? 0xFFFFFF : 0x000000, alpha: a).cg)
                ctx.setLineWidth(rng.range(0.7, 1.9))
                let sy = rect.minY - rng.range(0, 40)
                let ey = rect.maxY + rng.range(0, 40)
                ctx.move(to: CGPoint(x: x, y: sy))
                ctx.addLine(to: CGPoint(x: x, y: ey))
                ctx.strokePath()
                x += step + rng.range(0, 1.8)
            }
        }
        ctx.restoreGState()
    }

    private static func drawGlowStroke(
        _ ctx: CGContext,
        path: CGPath,
        color: RGB,
        outerWidth: CGFloat,
        midWidth: CGFloat,
        coreWidth: CGFloat,
        outerAlpha: CGFloat = 0.22,
        midAlpha: CGFloat = 0.56,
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
        ctx.setStrokeColor((coreColor ?? color.blended(with: RGB(0xFFFFFF), amount: 0.72)).cg)
        ctx.setLineWidth(coreWidth)
        ctx.strokePath()

        ctx.restoreGState()
    }

    private static func drawBeveledPath(
        _ ctx: CGContext,
        path: CGPath,
        darkWidth: CGFloat = 4.6,
        lightWidth: CGFloat = 1.6,
        darkAlpha: CGFloat = 0.62,
        lightAlpha: CGFloat = 0.28,
        lightOffset: CGPoint = CGPoint(x: 0, y: -2.0)
    ) {
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0x000000, alpha: darkAlpha).cg)
        ctx.setLineWidth(darkWidth)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.translateBy(x: lightOffset.x, y: lightOffset.y)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: lightAlpha).cg)
        ctx.setLineWidth(lightWidth)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawBeveledSegment(
        _ ctx: CGContext,
        from a: CGPoint,
        to b: CGPoint,
        darkWidth: CGFloat = 4.2,
        lightWidth: CGFloat = 1.5,
        darkAlpha: CGFloat = 0.62,
        lightAlpha: CGFloat = 0.26,
        lightOffset: CGPoint = CGPoint(x: 1.4, y: -1.8)
    ) {
        drawBeveledPath(
            ctx,
            path: poly([a, b], closed: false),
            darkWidth: darkWidth,
            lightWidth: lightWidth,
            darkAlpha: darkAlpha,
            lightAlpha: lightAlpha,
            lightOffset: lightOffset
        )
    }

    private static func drawDiagonalSheen(_ ctx: CGContext, alpha: CGFloat = 0.14) {
        let ribbon = poly([
            CGPoint(x: 140, y: folderFrontTop + 40),
            CGPoint(x: 410, y: folderFrontTop + 40),
            CGPoint(x: 190, y: folderBottom - 20),
            CGPoint(x: 50, y: folderBottom - 20),
        ])
        ctx.saveGState()
        ctx.addPath(ribbon)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [
                RGB(0xFFFFFF, alpha: alpha),
                RGB(0xFFFFFF, alpha: alpha * 0.18),
                RGB(0xFFFFFF, alpha: 0.0),
            ],
            start: CGPoint(x: 220, y: folderFrontTop),
            end: CGPoint(x: 260, y: folderBottom)
        )
        ctx.restoreGState()
    }

    private static func drawFolderShell(
        backTop: RGB,
        backBottom: RGB,
        frontTop: RGB,
        frontBottom: RGB,
        frontStart: CGPoint = CGPoint(x: 512, y: folderFrontTop),
        frontEnd: CGPoint = CGPoint(x: 512, y: folderBottom),
        insertColor: RGB? = nil,
        insertBottomColor: RGB? = nil,
        insertGlow: RGB? = nil,
        backRimAlpha: CGFloat = 0.24,
        frontTopHighlightAlpha: CGFloat = 0.42,
        frontBorderAlpha: CGFloat = 0.16,
        outerStrokeColor: RGB? = nil,
        outerStrokeWidth: CGFloat = 2.0,
        vignetteAlpha: CGFloat = 0.24,
        decorateBack: ((CGContext, CGPath) -> Void)? = nil,
        decorateInsert: ((CGContext, CGRect) -> Void)? = nil,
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
            start: CGPoint(x: 340, y: tabTopY),
            end: CGPoint(x: 680, y: folderBottom)
        )
        decorateBack?(ctx, back)
        // Soft inner pocket crease shadow
        drawLinearGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.46), RGB(0x000000, alpha: 0.0)],
            start: CGPoint(x: 512, y: folderFrontTop + 26),
            end: CGPoint(x: 512, y: folderFrontTop - 16)
        )
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: backRimAlpha)

        if let sc = outerStrokeColor {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(sc.cg)
            ctx.setLineWidth(outerStrokeWidth)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Optional peeking metallic/energy card between back & front flaps
        if let ic = insertColor {
            let sheetRect = CGRect(x: 120, y: folderFrontTop - 72, width: 784, height: 112)
            let sheetPath = CGPath(roundedRect: sheetRect, cornerWidth: 24, cornerHeight: 24, transform: nil)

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
                colors: [
                    ic.blended(with: RGB(0xFFFFFF), amount: 0.28),
                    insertBottomColor ?? ic.blended(with: RGB(0x000000), amount: 0.28),
                ],
                start: CGPoint(x: sheetRect.midX, y: sheetRect.maxY),
                end: CGPoint(x: sheetRect.midX, y: sheetRect.minY)
            )
            decorateInsert?(ctx, sheetRect)
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(sheetPath)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.22).cg)
            ctx.setLineWidth(1.6)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Front plate drop shadow & body
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [frontTop, frontBottom],
            start: frontStart,
            end: frontEnd
        )

        decorateFront(ctx, front)

        if vignetteAlpha > 0 {
            drawRadialGradient(
                ctx,
                colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: vignetteAlpha)],
                center: CGPoint(x: 512, y: 452),
                radius: 560
            )
        }
        ctx.restoreGState()

        drawFrontLipHighlights(
            ctx,
            path: front,
            topHighlightAlpha: frontTopHighlightAlpha,
            borderAlpha: frontBorderAlpha
        )

        if let sc = outerStrokeColor {
            ctx.saveGState()
            ctx.addPath(front)
            ctx.setStrokeColor(sc.cg)
            ctx.setLineWidth(outerStrokeWidth)
            ctx.strokePath()
            ctx.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 1. Quantum Scale (legend-quantum-shrink)

    private static func renderQuantumScale() -> CGImage {
        drawFolderShell(
            backTop: RGB(0x464C59),
            backBottom: RGB(0x1D212A),
            frontTop: RGB(0x343A47),
            frontBottom: RGB(0x151921),
            insertColor: RGB(0xB31E30),
            insertBottomColor: RGB(0x5B0D18),
            insertGlow: RGB(0x36E8FF),
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.45,
            frontBorderAlpha: 0.18,
            vignetteAlpha: 0.28,
            decorateBack: { ctx, _ in
                drawBrushedMetal(ctx, rect: fullRect, horizontal: true, lightAlpha: 0.06, darkAlpha: 0.08, seed: 201)
                let tabStripe = poly([
                    CGPoint(x: folderLeft, y: tabTopY - 22),
                    CGPoint(x: tabEndTopX + 20, y: tabTopY - 22),
                    CGPoint(x: tabEndTopX + 60, y: tabTopY - 46),
                    CGPoint(x: folderLeft, y: tabTopY - 46),
                ])
                ctx.saveGState()
                ctx.addPath(tabStripe)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xD92B3E), RGB(0x7B111E)],
                    start: CGPoint(x: folderLeft, y: tabTopY - 22),
                    end: CGPoint(x: tabEndTopX + 40, y: tabTopY - 46)
                )
                ctx.restoreGState()
            },
            decorateInsert: { ctx, r in
                drawBrushedMetal(ctx, rect: r, horizontal: true, lightAlpha: 0.08, darkAlpha: 0.09, seed: 202)
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x4AEFFF, alpha: 0.65).cg)
                ctx.setLineWidth(3.0)
                ctx.move(to: CGPoint(x: r.minX + 40, y: r.maxY - 12))
                ctx.addLine(to: CGPoint(x: r.maxX - 40, y: r.maxY - 12))
                ctx.strokePath()
                ctx.restoreGState()
            },
            decorateFront: { ctx, _ in
                // Brushed dark titanium chassis
                drawBrushedMetal(ctx, rect: frontRect, horizontal: true, lightAlpha: 0.065, darkAlpha: 0.085, seed: 203)
                drawCarbonWeave(ctx, rect: frontRect, cellSize: 18, opacity: 0.08)

                // Deep recessed quantum well behind the rings
                let wellPath = ellipsePath(center: center, rx: 300, ry: 228)
                ctx.saveGState()
                ctx.addPath(wellPath)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [
                        RGB(0x7BF6FF, alpha: 0.90),
                        RGB(0x0E7E9C, alpha: 0.72),
                        RGB(0x4A0C1D, alpha: 0.88),
                        RGB(0x090C12, alpha: 0.98),
                    ],
                    center: center,
                    radius: 300
                )

                // Perspective tunnel grid rays converging to the singularity
                for i in 0..<12 {
                    let a = CGFloat(i) * (CGFloat.pi * 2 / 12)
                    let outerPt = CGPoint(x: center.x + cos(a) * 320, y: center.y + sin(a) * 245)
                    let innerPt = CGPoint(x: center.x + cos(a) * 18, y: center.y + sin(a) * 14)
                    ctx.saveGState()
                    ctx.move(to: outerPt)
                    ctx.addLine(to: innerPt)
                    ctx.setStrokeColor(RGB(i % 2 == 0 ? 0x45EEFF : 0xFF3E55, alpha: 0.24).cg)
                    ctx.setLineWidth(i % 3 == 0 ? 2.6 : 1.5)
                    ctx.strokePath()
                    ctx.restoreGState()
                }
                ctx.restoreGState()

                // Ambient glow spillover onto titanium plating
                ctx.saveGState()
                ctx.addPath(folderFrontPath())
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF2842, alpha: 0.26), RGB(0x28DCFF, alpha: 0.14), RGB(0x000000, alpha: 0.0)],
                    center: center,
                    radius: 390
                )
                ctx.restoreGState()

                // Metallic crimson left & right armor wing plates framing the aperture
                let leftWing = poly([
                    CGPoint(x: folderLeft - 10, y: folderFrontTop + 10),
                    CGPoint(x: 248, y: folderFrontTop + 10),
                    CGPoint(x: 318, y: 575),
                    CGPoint(x: 232, y: 432),
                    CGPoint(x: 318, y: 289),
                    CGPoint(x: 248, y: folderBottom - 10),
                    CGPoint(x: folderLeft - 10, y: folderBottom - 10),
                ])
                let rightWing = poly([
                    CGPoint(x: folderRight + 10, y: folderFrontTop + 10),
                    CGPoint(x: 776, y: folderFrontTop + 10),
                    CGPoint(x: 706, y: 575),
                    CGPoint(x: 792, y: 432),
                    CGPoint(x: 706, y: 289),
                    CGPoint(x: 776, y: folderBottom - 10),
                    CGPoint(x: folderRight + 10, y: folderBottom - 10),
                ])
                for (wing, isLeft) in [(leftWing, true), (rightWing, false)] {
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: isLeft ? 8 : -8, height: -4), blur: 18, color: RGB(0x000000, alpha: 0.55).cg)
                    ctx.addPath(wing)
                    ctx.setFillColor(RGB(0x8E1625).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(wing)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0xDE3347), RGB(0x9E1929), RGB(0x520B15)],
                        start: CGPoint(x: isLeft ? 100 : 924, y: folderFrontTop),
                        end: CGPoint(x: isLeft ? 290 : 734, y: folderBottom)
                    )
                    drawBrushedMetal(ctx, rect: frontRect, horizontal: true, lightAlpha: 0.06, darkAlpha: 0.07, seed: isLeft ? 210 : 211)
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(wing)
                    ctx.setStrokeColor(RGB(0xFF9EA8, alpha: 0.34).cg)
                    ctx.setLineWidth(2.4)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Brushed titanium upper & lower collar chevron plates
                let topCollar = poly([
                    CGPoint(x: 342, y: folderFrontTop + 10),
                    CGPoint(x: 682, y: folderFrontTop + 10),
                    CGPoint(x: 616, y: 632),
                    CGPoint(x: 512, y: 604),
                    CGPoint(x: 408, y: 632),
                ])
                let botCollar = poly([
                    CGPoint(x: 342, y: folderBottom - 10),
                    CGPoint(x: 682, y: folderBottom - 10),
                    CGPoint(x: 616, y: 232),
                    CGPoint(x: 512, y: 260),
                    CGPoint(x: 408, y: 232),
                ])
                for (collar, isTop) in [(topCollar, true), (botCollar, false)] {
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: isTop ? -6 : 6), blur: 14, color: RGB(0x000000, alpha: 0.5).cg)
                    ctx.addPath(collar)
                    ctx.setFillColor(RGB(0x3A414E).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(collar)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0x6D7788), RGB(0x383F4B), RGB(0x20252E)],
                        start: CGPoint(x: 512, y: isTop ? folderFrontTop : 260),
                        end: CGPoint(x: 512, y: isTop ? 604 : folderBottom)
                    )
                    ctx.restoreGState()
                    drawBeveledPath(ctx, path: collar, darkWidth: 3.4, lightWidth: 1.6, darkAlpha: 0.55, lightAlpha: 0.34, lightOffset: CGPoint(x: 0, y: isTop ? -1.5 : 1.5))
                }

                // Subtle crimson armor seam accent notches & rivets
                drawBeveledSegment(ctx, from: CGPoint(x: 118, y: 540), to: CGPoint(x: 245, y: 515), darkWidth: 4.5, lightWidth: 1.5)
                drawBeveledSegment(ctx, from: CGPoint(x: 118, y: 324), to: CGPoint(x: 245, y: 349), darkWidth: 4.5, lightWidth: 1.5)
                drawBeveledSegment(ctx, from: CGPoint(x: 906, y: 540), to: CGPoint(x: 779, y: 515), darkWidth: 4.5, lightWidth: 1.5)
                drawBeveledSegment(ctx, from: CGPoint(x: 906, y: 324), to: CGPoint(x: 779, y: 349), darkWidth: 4.5, lightWidth: 1.5)
                for pt in [
                    CGPoint(x: 152, y: 636), CGPoint(x: 152, y: 228),
                    CGPoint(x: 872, y: 636), CGPoint(x: 872, y: 228),
                ] {
                    drawMetallicRivet(ctx, center: pt, radius: 11, baseColor: 0x9098A6)
                }

                // Outer titanium aperture bevel ring
                let outerBevel = ellipsePath(center: center, rx: 288, ry: 218)
                drawBeveledPath(ctx, path: outerBevel, darkWidth: 12, lightWidth: 2.5, darkAlpha: 0.72, lightAlpha: 0.32, lightOffset: CGPoint(x: 0, y: 2.2))

                // 9 shrinking concentric perspective quantum rings alternating crimson & cyan
                let ringSpecs: [(rx: CGFloat, ry: CGFloat, isCyan: Bool, ow: CGFloat, mw: CGFloat, cw: CGFloat, rot: CGFloat)] = [
                    (272, 206, false, 28, 12, 3.8, 0.0),
                    (218, 165, true,  24, 10, 3.4, -0.04),
                    (172, 130, false, 20, 8.5, 3.0, 0.05),
                    (134, 101, true,  18, 7.2, 2.7, -0.05),
                    (102, 77,  false, 15, 6.2, 2.4, 0.04),
                    (76,  57,  true,  13, 5.2, 2.1, -0.04),
                    (55,  41,  false, 11, 4.4, 1.8, 0.02),
                    (38,  29,  true,  9,  3.5, 1.5, 0.0),
                    (23,  17,  true,  7,  2.8, 1.3, 0.0),
                ]
                for (idx, rs) in ringSpecs.enumerated() {
                    let ringPath = ellipsePath(center: center, rx: rs.rx, ry: rs.ry, rotation: rs.rot)
                    let base = rs.isCyan ? RGB(0x2AEBFF) : RGB(0xFF2D48)
                    let core = rs.isCyan ? RGB(0xE8FDFF) : RGB(0xFFD6DC)
                    drawGlowStroke(
                        ctx,
                        path: ringPath,
                        color: base,
                        outerWidth: rs.ow,
                        midWidth: rs.mw,
                        coreWidth: rs.cw,
                        outerAlpha: 0.24 + CGFloat(idx) * 0.025,
                        midAlpha: 0.62,
                        coreColor: core
                    )

                    // Subtle telemetry dash ticks on outer 3 rings
                    if idx < 3 {
                        ctx.saveGState()
                        ctx.addPath(ellipsePath(center: center, rx: rs.rx - 14, ry: rs.ry - 10, rotation: rs.rot))
                        ctx.setStrokeColor(base.alpha(0.55).cg)
                        ctx.setLineWidth(2.4)
                        ctx.setLineDash(phase: CGFloat(idx * 17), lengths: [16, 22])
                        ctx.strokePath()
                        ctx.restoreGState()
                    }
                }

                // Bright central quantum singularity orb & glint flare
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: center.x - 42, y: center.y - 42, width: 84, height: 84))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0x88F8FF, alpha: 0.92), RGB(0x20D6FF, alpha: 0.0)],
                    center: center,
                    radius: 42
                )
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(fourPointStarPath(center: center, outer: 48, inner: 4.5))
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.92).cg)
                ctx.fillPath()
                ctx.restoreGState()

                addSubtleNoise(ctx, rect: frontRect, opacity: 0.045, seed: 299)
            }
        )
    }

    // MARK: - 2. Amber Wings (legend-amber-wings)

    private static func renderAmberWings() -> CGImage {
        drawFolderShell(
            backTop: RGB(0x26252B),
            backBottom: RGB(0x0D0E12),
            frontTop: RGB(0x202127),
            frontBottom: RGB(0x0A0B0E),
            insertColor: RGB(0xD2A042),
            insertBottomColor: RGB(0x755016),
            insertGlow: RGB(0xFFBE3B),
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.42,
            frontBorderAlpha: 0.20,
            vignetteAlpha: 0.30,
            decorateBack: { ctx, _ in
                drawBrushedMetal(ctx, rect: fullRect, horizontal: true, lightAlpha: 0.03, darkAlpha: 0.05, seed: 301)
                let tabBar = CGPath(roundedRect: CGRect(x: folderLeft + 46, y: tabTopY - 46, width: 260, height: 10), cornerWidth: 5, cornerHeight: 5, transform: nil)
                ctx.saveGState()
                ctx.addPath(tabBar)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFE08C), RGB(0xBA842A)],
                    start: CGPoint(x: folderLeft + 46, y: tabTopY - 36),
                    end: CGPoint(x: folderLeft + 306, y: tabTopY - 46)
                )
                ctx.restoreGState()
            },
            decorateInsert: { ctx, r in
                drawBrushedMetal(ctx, rect: r, horizontal: true, lightAlpha: 0.09, darkAlpha: 0.08, seed: 302)
            },
            decorateFront: { ctx, _ in
                // Satin obsidian sheen + subtle hex lattice etch
                drawDiagonalSheen(ctx, alpha: 0.09)
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xD8A84E, alpha: 0.065).cg)
                ctx.setLineWidth(1.5)
                let hr: CGFloat = 34
                var row = 0
                var y = folderBottom - hr
                while y <= folderFrontTop + hr {
                    let xOff: CGFloat = row % 2 == 0 ? 0 : hr * 0.866
                    var x = folderLeft - hr + xOff
                    while x <= folderRight + hr {
                        ctx.addPath(hexagonPath(center: CGPoint(x: x, y: y), radius: hr - 1.5, rotation: CGFloat.pi / 6))
                        x += hr * 1.732
                    }
                    y += hr * 1.5
                    row += 1
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Warm amber aura behind the geometric wing blades
                ctx.saveGState()
                ctx.addPath(folderFrontPath())
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFCB47, alpha: 0.36), RGB(0xC97D16, alpha: 0.14), RGB(0x000000, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 465),
                    radius: 400
                )
                ctx.restoreGState()

                // Antique gold perimeter chassis frame lines & lower chevron V-trim
                let lowerTrim = poly([
                    CGPoint(x: folderLeft - 8, y: 270),
                    CGPoint(x: 374, y: 196),
                    CGPoint(x: 512, y: 162),
                    CGPoint(x: 650, y: 196),
                    CGPoint(x: folderRight + 8, y: 270),
                    CGPoint(x: folderRight + 8, y: folderBottom - 10),
                    CGPoint(x: folderLeft - 8, y: folderBottom - 10),
                ])
                ctx.saveGState()
                ctx.addPath(lowerTrim)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x8D631D), RGB(0xD5A243), RGB(0x5E3E10)],
                    start: CGPoint(x: 512, y: 270),
                    end: CGPoint(x: 512, y: folderBottom)
                )
                ctx.restoreGState()
                let lowerInner = poly([
                    CGPoint(x: folderLeft - 8, y: 254),
                    CGPoint(x: 378, y: 184),
                    CGPoint(x: 512, y: 152),
                    CGPoint(x: 646, y: 184),
                    CGPoint(x: folderRight + 8, y: 254),
                    CGPoint(x: folderRight + 8, y: folderBottom - 10),
                    CGPoint(x: folderLeft - 8, y: folderBottom - 10),
                ])
                ctx.saveGState()
                ctx.addPath(lowerInner)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x1E1F25), RGB(0x0B0C0F)],
                    start: CGPoint(x: 512, y: 260),
                    end: CGPoint(x: 512, y: folderBottom)
                )
                ctx.restoreGState()

                // Antique gold corner trim lines
                drawBeveledSegment(ctx, from: CGPoint(x: 112, y: 660), to: CGPoint(x: 240, y: 660), darkWidth: 4, lightWidth: 1.5, darkAlpha: 0.5, lightAlpha: 0.4)
                drawBeveledSegment(ctx, from: CGPoint(x: 784, y: 660), to: CGPoint(x: 912, y: 660), darkWidth: 4, lightWidth: 1.5, darkAlpha: 0.5, lightAlpha: 0.4)

                // Helper to draw symmetrical translucent iridescent geometric wing blades
                func drawWingBlade(points: [CGPoint], ribStart: CGPoint, ribEnd: CGPoint, iridescentTint: RGB, alphaScale: CGFloat) {
                    let path = poly(points)
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 18, color: RGB(0xFFB830, alpha: 0.30 * alphaScale).cg)
                    ctx.addPath(path)
                    ctx.setFillColor(RGB(0xE8A82A, alpha: 0.32 * alphaScale).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(path)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [
                            RGB(0xFFF0AD, alpha: 0.62 * alphaScale),
                            RGB(0xF5B538, alpha: 0.46 * alphaScale),
                            iridescentTint.alpha(0.32 * alphaScale),
                            RGB(0xA45C10, alpha: 0.42 * alphaScale),
                        ],
                        start: points[0],
                        end: points[2]
                    )
                    // Translucent angled inner glass facet
                    let facet = poly([points[0], points[1], ribEnd])
                    ctx.addPath(facet)
                    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.16 * alphaScale).cg)
                    ctx.fillPath()

                    // Geometric internal structural ribs
                    ctx.setStrokeColor(RGB(0xFFEFA8, alpha: 0.46 * alphaScale).cg)
                    ctx.setLineWidth(1.8)
                    ctx.move(to: ribStart)
                    ctx.addLine(to: ribEnd)
                    let mid = CGPoint(x: (ribStart.x + ribEnd.x) * 0.5, y: (ribStart.y + ribEnd.y) * 0.5)
                    ctx.move(to: mid)
                    ctx.addLine(to: points[1])
                    ctx.move(to: mid)
                    ctx.addLine(to: points[3])
                    ctx.strokePath()
                    ctx.restoreGState()

                    // Crisp glowing rim outline
                    drawGlowStroke(
                        ctx,
                        path: path,
                        color: RGB(0xFFD15C),
                        outerWidth: 8.5,
                        midWidth: 3.6,
                        coreWidth: 1.5,
                        outerAlpha: 0.22 * alphaScale,
                        midAlpha: 0.58 * alphaScale,
                        coreColor: RGB(0xFFF7D6)
                    )
                }

                // Mirror left and right wing blades (4 crisp angular feather tiers per side)
                let wingTiers: [(pts: [(CGFloat, CGFloat)], ribA: (CGFloat, CGFloat), ribB: (CGFloat, CGFloat), tint: RGB, a: CGFloat)] = [
                    // Inner lower winglet
                    ([(478, 412), (350, 290), (262, 240), (414, 386)], (472, 405), (308, 272), RGB(0xFF8C52), 0.78),
                    // Mid-lower feather blade
                    ([(474, 434), (274, 360), (156, 336), (366, 444)], (468, 432), (218, 355), RGB(0x5AE6D2), 0.85),
                    // Mid-upper primary blade
                    ([(472, 466), (254, 492), (118, 488), (344, 536)], (466, 470), (178, 492), RGB(0xFFD86B), 0.94),
                    // Sweeping top crest wing blade
                    ([(480, 502), (314, 616), (112, 650), (250, 558)], (470, 510), (168, 622), RGB(0x74E8E0), 1.00),
                ]

                for tier in wingTiers {
                    let leftPts = tier.pts.map { CGPoint(x: $0.0, y: $0.1) }
                    let rightPts = tier.pts.map { CGPoint(x: 1024 - $0.0, y: $0.1) }
                    drawWingBlade(
                        points: leftPts,
                        ribStart: CGPoint(x: tier.ribA.0, y: tier.ribA.1),
                        ribEnd: CGPoint(x: tier.ribB.0, y: tier.ribB.1),
                        iridescentTint: tier.tint,
                        alphaScale: tier.a
                    )
                    drawWingBlade(
                        points: rightPts,
                        ribStart: CGPoint(x: 1024 - tier.ribA.0, y: tier.ribA.1),
                        ribEnd: CGPoint(x: 1024 - tier.ribB.0, y: tier.ribB.1),
                        iridescentTint: tier.tint,
                        alphaScale: tier.a
                    )
                }

                // Central obsidian & antique gold dorsal thorax shield
                let bodyOuter = poly([
                    CGPoint(x: 512, y: 586),
                    CGPoint(x: 562, y: 516),
                    CGPoint(x: 546, y: 374),
                    CGPoint(x: 512, y: 274),
                    CGPoint(x: 478, y: 374),
                    CGPoint(x: 462, y: 516),
                ])
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: RGB(0x000000, alpha: 0.72).cg)
                ctx.addPath(bodyOuter)
                ctx.setFillColor(RGB(0xC9963A).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(bodyOuter)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFE194), RGB(0xC89436), RGB(0x6D4A14)],
                    start: CGPoint(x: 462, y: 586),
                    end: CGPoint(x: 562, y: 274)
                )
                ctx.restoreGState()

                let bodyInner = poly([
                    CGPoint(x: 512, y: 566),
                    CGPoint(x: 548, y: 508),
                    CGPoint(x: 534, y: 382),
                    CGPoint(x: 512, y: 300),
                    CGPoint(x: 490, y: 382),
                    CGPoint(x: 476, y: 508),
                ])
                ctx.saveGState()
                ctx.addPath(bodyInner)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x2F3038), RGB(0x0E0F14)],
                    start: CGPoint(x: 476, y: 566),
                    end: CGPoint(x: 548, y: 300)
                )
                ctx.restoreGState()

                // Luminous amber vertical core gem & lower chevron vents
                let coreGem = diamondPath(center: CGPoint(x: 512, y: 490), rx: 20, ry: 44)
                ctx.saveGState()
                ctx.addPath(coreGem)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xFFD559), RGB(0xD47C12)],
                    start: CGPoint(x: 512, y: 534),
                    end: CGPoint(x: 512, y: 446)
                )
                ctx.restoreGState()
                drawGlowStroke(ctx, path: coreGem, color: RGB(0xFFBE38), outerWidth: 14, midWidth: 5, coreWidth: 1.6, outerAlpha: 0.32, midAlpha: 0.65, coreColor: RGB(0xFFF6D2))

                for i in 0..<3 {
                    let cy = 412 - CGFloat(i) * 34
                    let hw = 20 - CGFloat(i) * 4
                    let chev = poly([
                        CGPoint(x: 512 - hw, y: cy + 8),
                        CGPoint(x: 512, y: cy - 8),
                        CGPoint(x: 512 + hw, y: cy + 8),
                    ], closed: false)
                    drawGlowStroke(ctx, path: chev, color: RGB(0xFFCA48), outerWidth: 8, midWidth: 3.4, coreWidth: 1.4, outerAlpha: 0.25, midAlpha: 0.62, coreColor: RGB(0xFFF4C8))
                }

                // Subtle golden wingtip sparkle motes
                var rng = RNG(state: 333)
                for _ in 0..<18 {
                    let mx = rng.range(120, 904)
                    let my = rng.range(240, 668)
                    let mr = rng.range(2.2, 5.2)
                    ctx.saveGState()
                    ctx.addEllipse(in: CGRect(x: mx - mr, y: my - mr, width: mr * 2, height: mr * 2))
                    ctx.setFillColor(RGB(0xFFE799, alpha: rng.range(0.32, 0.78)).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }
            }
        )
    }

    // MARK: - 3. Chaos Hex (legend-chaos-hex)

    private static func renderChaosHex() -> CGImage {
        drawFolderShell(
            backTop: RGB(0x6D0F24),
            backBottom: RGB(0x24030B),
            frontTop: RGB(0x5B0B1E),
            frontBottom: RGB(0x1B0208),
            insertColor: RGB(0xC91A38),
            insertBottomColor: RGB(0x4E0614),
            insertGlow: RGB(0xFF2B4B),
            backRimAlpha: 0.26,
            frontTopHighlightAlpha: 0.42,
            frontBorderAlpha: 0.18,
            vignetteAlpha: 0.34,
            decorateBack: { ctx, _ in
                addSubtleNoise(ctx, rect: fullRect, opacity: 0.05, seed: 401)
                // Faint glowing hex etch on upper-right back flap
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xFF3352, alpha: 0.20).cg)
                ctx.setLineWidth(2.0)
                ctx.addPath(hexagonPath(center: CGPoint(x: 780, y: 745), radius: 52, rotation: 0))
                ctx.addPath(hexagonPath(center: CGPoint(x: 848, y: 706), radius: 38, rotation: 0))
                ctx.strokePath()
                ctx.restoreGState()
            },
            decorateInsert: { ctx, r in
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xFF8CA0, alpha: 0.70).cg)
                ctx.setLineWidth(2.6)
                ctx.move(to: CGPoint(x: r.minX + 50, y: r.maxY - 12))
                ctx.addLine(to: CGPoint(x: r.maxX - 50, y: r.maxY - 12))
                ctx.strokePath()
                ctx.restoreGState()
            },
            decorateFront: { ctx, _ in
                // Deep velvet texture + central scarlet bloom
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.075, seed: 402, blend: .softLight)
                ctx.saveGState()
                ctx.addPath(folderFrontPath())
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [
                        RGB(0xFF2848, alpha: 0.56),
                        RGB(0xC21030, alpha: 0.28),
                        RGB(0x3D0412, alpha: 0.0),
                    ],
                    center: CGPoint(x: 512, y: 440),
                    radius: 430
                )
                ctx.restoreGState()

                // Expanding subtle hexagon barrier lattice across the velvet base
                let hr: CGFloat = 58
                var row = 0
                var y = folderBottom - hr
                while y <= folderFrontTop + hr {
                    let xOff: CGFloat = row % 2 == 0 ? 0 : hr * 0.866
                    var x = folderLeft - hr + xOff
                    while x <= folderRight + hr {
                        let dist = hypot(x - 512, y - 436)
                        let fade = max(0.0, 1.0 - dist / 465.0)
                        if fade > 0.04 {
                            let hex = hexagonPath(center: CGPoint(x: x, y: y), radius: hr - 3.5, rotation: CGFloat.pi / 6)
                            ctx.saveGState()
                            ctx.addPath(hex)
                            ctx.setStrokeColor(RGB(0xFF3352, alpha: 0.08 + fade * 0.28).cg)
                            ctx.setLineWidth(1.4 + fade * 1.4)
                            ctx.strokePath()
                            if dist < 245 {
                                ctx.addPath(hex)
                                ctx.setFillColor(RGB(0xFF1F42, alpha: fade * 0.06).cg)
                                ctx.fillPath()
                            }
                            ctx.restoreGState()
                        }
                        x += hr * 1.732
                    }
                    y += hr * 1.5
                    row += 1
                }

                // Three concentric glowing scarlet hex barrier frames + connecting corner struts
                let hexCenter = CGPoint(x: 512, y: 432)
                let hOuter = hexagonPath(center: hexCenter, radius: 244, rotation: CGFloat.pi / 6)
                let hMid = hexagonPath(center: hexCenter, radius: 196, rotation: CGFloat.pi / 6)
                let hInner = hexagonPath(center: hexCenter, radius: 148, rotation: CGFloat.pi / 6)

                for i in 0..<6 {
                    let a = CGFloat.pi / 6 + CGFloat(i) * (CGFloat.pi / 3)
                    let pOut = CGPoint(x: hexCenter.x + cos(a) * 244, y: hexCenter.y + sin(a) * 244)
                    let pMid = CGPoint(x: hexCenter.x + cos(a) * 196, y: hexCenter.y + sin(a) * 196)
                    drawGlowStroke(
                        ctx,
                        path: poly([pOut, pMid], closed: false),
                        color: RGB(0xFF2848),
                        outerWidth: 10,
                        midWidth: 4.5,
                        coreWidth: 1.8,
                        outerAlpha: 0.22,
                        midAlpha: 0.56,
                        coreColor: RGB(0xFFD6DC)
                    )
                    // Corner hex barrier node
                    ctx.saveGState()
                    ctx.addEllipse(in: CGRect(x: pMid.x - 6, y: pMid.y - 6, width: 12, height: 12))
                    ctx.setFillColor(RGB(0xFFDCE2).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                drawGlowStroke(ctx, path: hOuter, color: RGB(0xFF1F42), outerWidth: 18, midWidth: 7.0, coreWidth: 2.2, outerAlpha: 0.22, midAlpha: 0.52, coreColor: RGB(0xFFB8C4))
                drawGlowStroke(ctx, path: hMid, color: RGB(0xFF2B4C), outerWidth: 24, midWidth: 10.0, coreWidth: 3.0, outerAlpha: 0.30, midAlpha: 0.72, coreColor: RGB(0xFFE4E8))
                drawGlowStroke(ctx, path: hInner, color: RGB(0xFF3A58), outerWidth: 12, midWidth: 4.5, coreWidth: 1.6, outerAlpha: 0.20, midAlpha: 0.48, coreColor: RGB(0xFFD2DA))

                // Floating radiant chevron crown energy crest at center
                let crownShape = poly([
                    CGPoint(x: 512, y: 468), // top inner brow notch
                    CGPoint(x: 586, y: 582), // right peak outer
                    CGPoint(x: 642, y: 546), // right flare tip
                    CGPoint(x: 626, y: 416), // right cheek outer
                    CGPoint(x: 562, y: 318), // right jaw point
                    CGPoint(x: 556, y: 368), // right inner chin
                    CGPoint(x: 590, y: 422), // right inner cheek
                    CGPoint(x: 570, y: 504), // right inner horn
                    CGPoint(x: 512, y: 424), // central downward V tip
                    CGPoint(x: 454, y: 504), // left inner horn
                    CGPoint(x: 434, y: 422), // left inner cheek
                    CGPoint(x: 468, y: 368), // left inner chin
                    CGPoint(x: 462, y: 318), // left jaw point
                    CGPoint(x: 398, y: 416), // left cheek outer
                    CGPoint(x: 382, y: 546), // left flare tip
                    CGPoint(x: 438, y: 582), // left peak outer
                ])

                // Sweeping outer crown energy aura
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 32, color: RGB(0xFF1F42, alpha: 0.85).cg)
                ctx.addPath(crownShape)
                ctx.setFillColor(RGB(0xFF2848).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(crownShape)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFD6DE), RGB(0xFF3352), RGB(0xA60C28)],
                    start: CGPoint(x: 512, y: 586),
                    end: CGPoint(x: 512, y: 318)
                )
                ctx.restoreGState()

                drawGlowStroke(
                    ctx,
                    path: crownShape,
                    color: RGB(0xFF3A58),
                    outerWidth: 18,
                    midWidth: 6.5,
                    coreWidth: 2.2,
                    outerAlpha: 0.34,
                    midAlpha: 0.72,
                    coreColor: RGB(0xFFF0F2)
                )

                // Floating upper-center energy diamond hovering above the brow notch
                let crestDiamond = diamondPath(center: CGPoint(x: 512, y: 526), rx: 22, ry: 34)
                ctx.saveGState()
                ctx.addPath(crestDiamond)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xFF8AA0), RGB(0xFF1F42)],
                    start: CGPoint(x: 512, y: 560),
                    end: CGPoint(x: 512, y: 492)
                )
                ctx.restoreGState()
                drawGlowStroke(ctx, path: crestDiamond, color: RGB(0xFF3B5A), outerWidth: 16, midWidth: 6, coreWidth: 1.8, outerAlpha: 0.36, midAlpha: 0.72, coreColor: RGB(0xFFFFFF))

                // Lower floating subtle chevron crest echo anchoring the hex
                let lowerChev = poly([
                    CGPoint(x: 422, y: 332),
                    CGPoint(x: 512, y: 274),
                    CGPoint(x: 602, y: 332),
                ], closed: false)
                drawGlowStroke(ctx, path: lowerChev, color: RGB(0xFF2848), outerWidth: 14, midWidth: 5.5, coreWidth: 2.0, outerAlpha: 0.28, midAlpha: 0.65, coreColor: RGB(0xFFD6DE))

                // Floating scarlet chaos wisps & spark motes
                var rng = RNG(state: 456)
                for _ in 0..<24 {
                    let ang = rng.range(0, CGFloat.pi * 2)
                    let rad = rng.range(160, 320)
                    let pt = CGPoint(x: hexCenter.x + cos(ang) * rad, y: hexCenter.y + sin(ang) * rad * 0.85)
                    let sz = rng.range(2.2, 5.5)
                    ctx.saveGState()
                    ctx.addEllipse(in: CGRect(x: pt.x - sz, y: pt.y - sz, width: sz * 2, height: sz * 2))
                    ctx.setFillColor(RGB(rng.unit() > 0.35 ? 0xFF4764 : 0xFFE0E6, alpha: rng.range(0.35, 0.82)).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }
            }
        )
    }

    // MARK: - 4. Solar Synth (legend-solar-synth)

    private static func renderSolarSynth() -> CGImage {
        drawFolderShell(
            backTop: RGB(0x255C63),
            backBottom: RGB(0x0E282C),
            frontTop: RGB(0x21545B),
            frontBottom: RGB(0x0C2327),
            insertColor: RGB(0xD9AB52),
            insertBottomColor: RGB(0x7B561B),
            insertGlow: RGB(0xFFBC38),
            backRimAlpha: 0.26,
            frontTopHighlightAlpha: 0.44,
            frontBorderAlpha: 0.18,
            vignetteAlpha: 0.24,
            decorateBack: { ctx, _ in
                drawBrushedMetal(ctx, rect: fullRect, horizontal: false, lightAlpha: 0.055, darkAlpha: 0.065, seed: 501)
                let goldInlay = CGRect(x: folderLeft, y: tabTopY - 38, width: 328, height: 10)
                ctx.saveGState()
                ctx.clip(to: goldInlay)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xF6D47D), RGB(0xB8842C)],
                    start: CGPoint(x: goldInlay.minX, y: goldInlay.midY),
                    end: CGPoint(x: goldInlay.maxX, y: goldInlay.midY)
                )
                ctx.restoreGState()
            },
            decorateInsert: { ctx, r in
                drawBrushedMetal(ctx, rect: r, horizontal: true, lightAlpha: 0.08, darkAlpha: 0.08, seed: 502)
            },
            decorateFront: { ctx, _ in
                // Brushed vertical deep-teal base flanks
                drawBrushedMetal(ctx, rect: frontRect, horizontal: false, lightAlpha: 0.06, darkAlpha: 0.075, seed: 503)

                // Subtle vertical gold outer flank rib seams
                for x in [218 as CGFloat, 806 as CGFloat] {
                    let stripe = CGRect(x: x - 6, y: folderBottom, width: 12, height: folderFrontTop - folderBottom)
                    ctx.saveGState()
                    ctx.clip(to: stripe)
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0x6D4B16), RGB(0xE8BE63), RGB(0x7D571D)],
                        start: CGPoint(x: stripe.minX, y: stripe.midY),
                        end: CGPoint(x: stripe.maxX, y: stripe.midY)
                    )
                    ctx.restoreGState()
                    drawBeveledSegment(ctx, from: CGPoint(x: x - 7, y: folderBottom), to: CGPoint(x: x - 7, y: folderFrontTop), darkWidth: 3.0, lightWidth: 1.0, lightOffset: CGPoint(x: -1.5, y: 0))
                    drawBeveledSegment(ctx, from: CGPoint(x: x + 7, y: folderBottom), to: CGPoint(x: x + 7, y: folderFrontTop), darkWidth: 3.0, lightWidth: 1.0, lightOffset: CGPoint(x: 1.5, y: 0))
                }

                // Tapered central muted crimson synthetic panel
                let crimsonCenter = poly([
                    CGPoint(x: 294, y: folderFrontTop + 10),
                    CGPoint(x: 730, y: folderFrontTop + 10),
                    CGPoint(x: 652, y: folderBottom - 10),
                    CGPoint(x: 372, y: folderBottom - 10),
                ])
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 16, color: RGB(0x000000, alpha: 0.48).cg)
                ctx.addPath(crimsonCenter)
                ctx.setFillColor(RGB(0x7C1F30).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(crimsonCenter)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x9E2B3E), RGB(0x6B1826), RGB(0x3E0D17)],
                    start: CGPoint(x: 512, y: folderFrontTop),
                    end: CGPoint(x: 512, y: folderBottom)
                )
                drawBrushedMetal(ctx, rect: frontRect, horizontal: false, lightAlpha: 0.055, darkAlpha: 0.07, seed: 504)
                ctx.restoreGState()

                // Gold sculpted vertical synth seam channels flanking crimson center
                for isLeft in [true, false] {
                    let topX: CGFloat = isLeft ? 294 : 730
                    let botX: CGFloat = isLeft ? 372 : 652
                    let dx: CGFloat = isLeft ? -18 : 18
                    let seamBand = poly([
                        CGPoint(x: topX, y: folderFrontTop + 10),
                        CGPoint(x: topX + dx, y: folderFrontTop + 10),
                        CGPoint(x: botX + dx, y: folderBottom - 10),
                        CGPoint(x: botX, y: folderBottom - 10),
                    ])
                    ctx.saveGState()
                    ctx.addPath(seamBand)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0xFCE08B), RGB(0xC99536), RGB(0x734E17)],
                        start: CGPoint(x: topX, y: folderFrontTop),
                        end: CGPoint(x: botX + dx, y: folderBottom)
                    )
                    ctx.restoreGState()
                    drawBeveledPath(ctx, path: seamBand, darkWidth: 2.8, lightWidth: 1.2, darkAlpha: 0.55, lightAlpha: 0.34, lightOffset: CGPoint(x: isLeft ? 1.2 : -1.2, y: 0))
                }

                // Sweeping arched gold collar seams converging toward center gem
                for isLeft in [true, false] {
                    let sx: CGFloat = isLeft ? 110 : 914
                    let cx: CGFloat = isLeft ? 290 : 734
                    let ex: CGFloat = isLeft ? 452 : 572
                    let collar = CGMutablePath()
                    collar.move(to: CGPoint(x: sx, y: 618))
                    collar.addQuadCurve(to: CGPoint(x: ex, y: 468), control: CGPoint(x: cx, y: 586))
                    ctx.saveGState()
                    ctx.addPath(collar)
                    ctx.setStrokeColor(RGB(0x000000, alpha: 0.50).cg)
                    ctx.setLineWidth(14)
                    ctx.setLineCap(.round)
                    ctx.strokePath()
                    ctx.addPath(collar)
                    ctx.setStrokeColor(RGB(0xD8A84E).cg)
                    ctx.setLineWidth(9)
                    ctx.strokePath()
                    ctx.addPath(collar)
                    ctx.setStrokeColor(RGB(0xFFF0B8, alpha: 0.65).cg)
                    ctx.setLineWidth(2.4)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Vertical central synth circuit spine down to bottom
                drawBeveledSegment(ctx, from: CGPoint(x: 512, y: 318), to: CGPoint(x: 512, y: folderBottom), darkWidth: 7.0, lightWidth: 1.6, darkAlpha: 0.58, lightAlpha: 0.25, lightOffset: CGPoint(x: 2.0, y: 0))
                drawBeveledSegment(ctx, from: CGPoint(x: 472, y: 342), to: CGPoint(x: 446, y: folderBottom), darkWidth: 4.0, lightWidth: 1.2, darkAlpha: 0.45, lightAlpha: 0.20)
                drawBeveledSegment(ctx, from: CGPoint(x: 552, y: 342), to: CGPoint(x: 578, y: folderBottom), darkWidth: 4.0, lightWidth: 1.2, darkAlpha: 0.45, lightAlpha: 0.20)

                // Radiant ambient solar bloom behind the central diamond gem
                let gemCenter = CGPoint(x: 512, y: 458)
                ctx.saveGState()
                ctx.addPath(folderFrontPath())
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [
                        RGB(0xFFE073, alpha: 0.62),
                        RGB(0xF29B1D, alpha: 0.24),
                        RGB(0x000000, alpha: 0.0),
                    ],
                    center: gemCenter,
                    radius: 255
                )
                ctx.restoreGState()

                // Machined brushed-gold outer bezel cradle
                let bezelOuter = diamondPath(center: gemCenter, rx: 108, ry: 146)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x000000, alpha: 0.62).cg)
                ctx.addPath(bezelOuter)
                ctx.setFillColor(RGB(0xC99536).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(bezelOuter)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFF0B0), RGB(0xC89332), RGB(0x5E3E10)],
                    start: CGPoint(x: gemCenter.x - 108, y: gemCenter.y + 146),
                    end: CGPoint(x: gemCenter.x + 108, y: gemCenter.y - 146)
                )
                ctx.restoreGState()

                let bezelRecess = diamondPath(center: gemCenter, rx: 88, ry: 122)
                ctx.saveGState()
                ctx.addPath(bezelRecess)
                ctx.setFillColor(RGB(0x2E1A04).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Faceted radiant amber-gold diamond gem
                let top = CGPoint(x: gemCenter.x, y: gemCenter.y + 114)
                let right = CGPoint(x: gemCenter.x + 80, y: gemCenter.y)
                let bot = CGPoint(x: gemCenter.x, y: gemCenter.y - 114)
                let left = CGPoint(x: gemCenter.x - 80, y: gemCenter.y)
                let tTop = CGPoint(x: gemCenter.x, y: gemCenter.y + 56)
                let tRight = CGPoint(x: gemCenter.x + 38, y: gemCenter.y)
                let tBot = CGPoint(x: gemCenter.x, y: gemCenter.y - 56)
                let tLeft = CGPoint(x: gemCenter.x - 38, y: gemCenter.y)

                let facets: [([CGPoint], RGB, RGB)] = [
                    ([top, right, tRight, tTop], RGB(0xFFF4B8), RGB(0xF6B229)),
                    ([right, bot, tBot, tRight], RGB(0xE89212), RGB(0x9E4804)),
                    ([bot, left, tLeft, tBot], RGB(0xC86B0A), RGB(0x7B3204)),
                    ([left, top, tTop, tLeft], RGB(0xFFFFE2), RGB(0xFFD24D)),
                    ([tTop, tRight, tBot, tLeft], RGB(0xFFFFFF), RGB(0xFFBE2E)),
                ]
                for (pts, cA, cB) in facets {
                    let fp = poly(pts)
                    ctx.saveGState()
                    ctx.addPath(fp)
                    ctx.clip()
                    drawLinearGradient(ctx, colors: [cA, cB], start: pts[0], end: pts[2])
                    ctx.restoreGState()
                    ctx.saveGState()
                    ctx.addPath(fp)
                    ctx.setStrokeColor(RGB(0xFFF9DE, alpha: 0.48).cg)
                    ctx.setLineWidth(1.5)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Crisp central starburst glint
                ctx.saveGState()
                ctx.addPath(fourPointStarPath(center: CGPoint(x: gemCenter.x - 10, y: gemCenter.y + 24), outer: 52, inner: 4.5))
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.90).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 5. Sky Wings (legend-sky-wings)

    private static func renderSkyWings() -> CGImage {
        drawFolderShell(
            backTop: RGB(0xD8DEE6),
            backBottom: RGB(0x9AA5B4),
            frontTop: RGB(0xF7F7F5),
            frontBottom: RGB(0xE3E6EA),
            insertColor: RGB(0xC22230),
            insertBottomColor: RGB(0x7D111A),
            backRimAlpha: 0.55,
            frontTopHighlightAlpha: 0.65,
            frontBorderAlpha: 0.25,
            outerStrokeColor: RGB(0x000000, alpha: 0.08),
            outerStrokeWidth: 2.0,
            vignetteAlpha: 0.08,
            decorateBack: { ctx, _ in
                drawBrushedMetal(ctx, rect: fullRect, horizontal: true, lightAlpha: 0.04, darkAlpha: 0.035, seed: 601)
                let redPin = poly([
                    CGPoint(x: folderLeft, y: tabTopY - 26),
                    CGPoint(x: tabEndTopX + 24, y: tabTopY - 26),
                    CGPoint(x: tabEndTopX + 54, y: tabTopY - 40),
                    CGPoint(x: folderLeft, y: tabTopY - 40),
                ])
                ctx.saveGState()
                ctx.addPath(redPin)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0xD82936), RGB(0x961420)], start: CGPoint(x: folderLeft, y: tabTopY - 26), end: CGPoint(x: tabEndTopX + 40, y: tabTopY - 40))
                ctx.restoreGState()
            },
            decorateInsert: { ctx, r in
                drawBrushedMetal(ctx, rect: r, horizontal: true, lightAlpha: 0.07, darkAlpha: 0.06, seed: 602)
            },
            decorateFront: { ctx, _ in
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.03, seed: 603)

                // Crisp slate tactical shoulder yokes
                for isLeft in [true, false] {
                    let shoulder = poly([
                        CGPoint(x: isLeft ? folderLeft - 8 : folderRight + 8, y: folderFrontTop + 10),
                        CGPoint(x: isLeft ? 326 : 698, y: folderFrontTop + 10),
                        CGPoint(x: isLeft ? 248 : 776, y: 634),
                        CGPoint(x: isLeft ? folderLeft - 8 : folderRight + 8, y: 634),
                    ])
                    ctx.saveGState()
                    ctx.addPath(shoulder)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0x4E5866), RGB(0x2F3640)],
                        start: CGPoint(x: 512, y: folderFrontTop),
                        end: CGPoint(x: 512, y: 634)
                    )
                    ctx.restoreGState()
                }

                // Bottom tactical crimson & slate V-trim anchor
                let botRed = poly([
                    CGPoint(x: folderLeft - 8, y: 210),
                    CGPoint(x: 344, y: 210),
                    CGPoint(x: 512, y: 158),
                    CGPoint(x: 680, y: 210),
                    CGPoint(x: folderRight + 8, y: 210),
                    CGPoint(x: folderRight + 8, y: folderBottom - 10),
                    CGPoint(x: folderLeft - 8, y: folderBottom - 10),
                ])
                ctx.saveGState()
                ctx.addPath(botRed)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xD42634), RGB(0x88121B)],
                    start: CGPoint(x: 512, y: 210),
                    end: CGPoint(x: 512, y: folderBottom)
                )
                ctx.restoreGState()

                let botSlate = poly([
                    CGPoint(x: 318, y: folderBottom - 10),
                    CGPoint(x: 390, y: 184),
                    CGPoint(x: 512, y: 152),
                    CGPoint(x: 634, y: 184),
                    CGPoint(x: 706, y: folderBottom - 10),
                ])
                ctx.saveGState()
                ctx.addPath(botSlate)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0x4B5563), RGB(0x282F38)], start: CGPoint(x: 512, y: 184), end: CGPoint(x: 512, y: folderBottom))
                ctx.restoreGState()

                // Recessed tactical panel seam lines across ivory shell
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x363E48, alpha: 0.14).cg)
                ctx.setLineWidth(2.4)
                ctx.move(to: CGPoint(x: 512, y: folderFrontTop))
                ctx.addLine(to: CGPoint(x: 512, y: 158))
                ctx.move(to: CGPoint(x: 112, y: 256))
                ctx.addLine(to: CGPoint(x: 374, y: 256))
                ctx.move(to: CGPoint(x: 650, y: 256))
                ctx.addLine(to: CGPoint(x: 912, y: 256))
                ctx.strokePath()
                ctx.restoreGState()

                // Sweeping wide mechanical crimson-silver wing chevrons
                func drawWingChevron(leftPts: [CGPoint], colors: [RGB], strokeColor: RGB) {
                    for isLeft in [true, false] {
                        let pts = isLeft ? leftPts : leftPts.map { CGPoint(x: 1024 - $0.x, y: $0.y) }
                        let p = poly(pts)
                        ctx.saveGState()
                        ctx.setShadow(offset: CGSize(width: 0, height: -7), blur: 14, color: RGB(0x161D28, alpha: 0.24).cg)
                        ctx.addPath(p)
                        ctx.setFillColor(colors[0].cg)
                        ctx.fillPath()
                        ctx.restoreGState()

                        ctx.saveGState()
                        ctx.addPath(p)
                        ctx.clip()
                        drawLinearGradient(
                            ctx,
                            colors: colors,
                            start: CGPoint(x: isLeft ? 100 : 924, y: 610),
                            end: CGPoint(x: 512, y: 310)
                        )
                        drawBrushedMetal(ctx, rect: frontRect, horizontal: true, lightAlpha: 0.06, darkAlpha: 0.05, seed: isLeft ? 611 : 612)
                        ctx.restoreGState()

                        ctx.saveGState()
                        ctx.addPath(p)
                        ctx.setStrokeColor(strokeColor.cg)
                        ctx.setLineWidth(2.0)
                        ctx.strokePath()
                        ctx.restoreGState()
                    }
                }

                // Upper primary leading wing blade (crimson anodized)
                drawWingChevron(
                    leftPts: [
                        CGPoint(x: 492, y: 500),
                        CGPoint(x: 102, y: 604),
                        CGPoint(x: 146, y: 526),
                        CGPoint(x: 482, y: 448),
                    ],
                    colors: [RGB(0xE02F3D), RGB(0xBA1E2C), RGB(0x7E1019)],
                    strokeColor: RGB(0xFFFFFF, alpha: 0.45)
                )
                // Middle mechanical alloy blade (silver-slate)
                drawWingChevron(
                    leftPts: [
                        CGPoint(x: 484, y: 432),
                        CGPoint(x: 174, y: 504),
                        CGPoint(x: 214, y: 432),
                        CGPoint(x: 482, y: 382),
                    ],
                    colors: [RGB(0xDCE2E9), RGB(0x9AA6B4), RGB(0x525D6B)],
                    strokeColor: RGB(0x2D3540, alpha: 0.25)
                )
                // Lower swept inner blade (deep crimson)
                drawWingChevron(
                    leftPts: [
                        CGPoint(x: 486, y: 366),
                        CGPoint(x: 244, y: 416),
                        CGPoint(x: 294, y: 348),
                        CGPoint(x: 486, y: 318),
                    ],
                    colors: [RGB(0xCC2432), RGB(0x8D131D)],
                    strokeColor: RGB(0xFFFFFF, alpha: 0.30)
                )

                // Sleek central slate-silver wing fuselage shield emblem
                let shield = poly([
                    CGPoint(x: 512, y: 562),
                    CGPoint(x: 568, y: 502),
                    CGPoint(x: 552, y: 332),
                    CGPoint(x: 512, y: 274),
                    CGPoint(x: 472, y: 332),
                    CGPoint(x: 456, y: 502),
                ])
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x141920, alpha: 0.32).cg)
                ctx.addPath(shield)
                ctx.setFillColor(RGB(0x363F4C).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(shield)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0x586475), RGB(0x2A313B)], start: CGPoint(x: 512, y: 562), end: CGPoint(x: 512, y: 274))
                ctx.restoreGState()

                // Crisp ivory-silver & crimson twin V-crest inside the fuselage
                let vTop = poly([
                    CGPoint(x: 474, y: 488),
                    CGPoint(x: 512, y: 418),
                    CGPoint(x: 550, y: 488),
                    CGPoint(x: 542, y: 514),
                    CGPoint(x: 512, y: 454),
                    CGPoint(x: 482, y: 514),
                ])
                ctx.saveGState()
                ctx.addPath(vTop)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0xFFFFFF), RGB(0xC9D2DC)], start: CGPoint(x: 512, y: 514), end: CGPoint(x: 512, y: 418))
                ctx.restoreGState()

                let vBot = poly([
                    CGPoint(x: 484, y: 392),
                    CGPoint(x: 512, y: 318),
                    CGPoint(x: 540, y: 392),
                    CGPoint(x: 512, y: 356),
                ])
                ctx.saveGState()
                ctx.addPath(vBot)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0xEE3340), RGB(0x9E1420)], start: CGPoint(x: 512, y: 392), end: CGPoint(x: 512, y: 318))
                ctx.restoreGState()

                // Crisp subtle white visor beacon strip
                let beacon = CGPath(roundedRect: CGRect(x: 492, y: 516, width: 40, height: 8), cornerWidth: 4, cornerHeight: 4, transform: nil)
                ctx.saveGState()
                ctx.addPath(beacon)
                ctx.setFillColor(RGB(0xE8F6FF).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 6. Winter Steel (legend-winter-arm)

    private static func renderWinterSteel() -> CGImage {
        drawFolderShell(
            backTop: RGB(0x707A88),
            backBottom: RGB(0x2F3640),
            frontTop: RGB(0x313842),
            frontBottom: RGB(0x161B22),
            insertColor: RGB(0xA4AFBC),
            insertBottomColor: RGB(0x525C68),
            backRimAlpha: 0.34,
            frontTopHighlightAlpha: 0.45,
            frontBorderAlpha: 0.22,
            vignetteAlpha: 0.22,
            decorateBack: { ctx, _ in
                drawBrushedMetal(ctx, rect: fullRect, horizontal: true, lightAlpha: 0.07, darkAlpha: 0.08, seed: 701)
                drawBeveledSegment(ctx, from: CGPoint(x: folderLeft, y: tabTopY - 62), to: CGPoint(x: tabEndTopX + 80, y: tabTopY - 62), darkWidth: 5, lightWidth: 1.8)
            },
            decorateInsert: { ctx, r in
                drawBrushedMetal(ctx, rect: r, horizontal: true, lightAlpha: 0.09, darkAlpha: 0.08, seed: 702)
            },
            decorateFront: { ctx, _ in
                // Helper to paint an overlapping brushed gunmetal-silver armor plate segment
                func drawPlate(_ pts: [CGPoint], light: RGB, mid: RGB, dark: RGB, seed: UInt64, shadowOffset: CGSize = CGSize(width: 0, height: -8)) {
                    let p = poly(pts)
                    ctx.saveGState()
                    ctx.setShadow(offset: shadowOffset, blur: 16, color: RGB(0x000000, alpha: 0.62).cg)
                    ctx.addPath(p)
                    ctx.setFillColor(mid.cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [light, mid, dark],
                        start: CGPoint(x: 240, y: 690),
                        end: CGPoint(x: 780, y: 180)
                    )
                    drawBrushedMetal(ctx, rect: frontRect, horizontal: true, lightAlpha: 0.085, darkAlpha: 0.09, seed: seed)
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.30).cg)
                    ctx.setLineWidth(2.2)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Bottom outer diagonal gunmetal plates (furthest back)
                drawPlate([
                    CGPoint(x: folderLeft - 10, y: 312),
                    CGPoint(x: 342, y: 246),
                    CGPoint(x: 300, y: folderBottom - 10),
                    CGPoint(x: folderLeft - 10, y: folderBottom - 10),
                ], light: RGB(0x7E8896), mid: RGB(0x525B67), dark: RGB(0x2F3640), seed: 710)

                drawPlate([
                    CGPoint(x: folderRight + 10, y: 312),
                    CGPoint(x: 682, y: 246),
                    CGPoint(x: 724, y: folderBottom - 10),
                    CGPoint(x: folderRight + 10, y: folderBottom - 10),
                ], light: RGB(0x7E8896), mid: RGB(0x525B67), dark: RGB(0x2F3640), seed: 711)

                drawPlate([
                    CGPoint(x: 356, y: 266),
                    CGPoint(x: 668, y: 266),
                    CGPoint(x: 708, y: folderBottom - 10),
                    CGPoint(x: 316, y: folderBottom - 10),
                ], light: RGB(0x9BA6B4), mid: RGB(0x697482), dark: RGB(0x3B434E), seed: 712)

                // Mid-left & mid-right interlocking mechanical arm segments
                drawPlate([
                    CGPoint(x: folderLeft - 10, y: 554),
                    CGPoint(x: 294, y: 500),
                    CGPoint(x: 294, y: 340),
                    CGPoint(x: folderLeft - 10, y: 296),
                ], light: RGB(0x9BA5B2), mid: RGB(0x697380), dark: RGB(0x3C444F), seed: 713, shadowOffset: CGSize(width: 6, height: -4))

                drawPlate([
                    CGPoint(x: folderRight + 10, y: 554),
                    CGPoint(x: 730, y: 500),
                    CGPoint(x: 730, y: 340),
                    CGPoint(x: folderRight + 10, y: 296),
                ], light: RGB(0x9BA5B2), mid: RGB(0x697380), dark: RGB(0x3C444F), seed: 714, shadowOffset: CGSize(width: -6, height: -4))

                // Upper shoulder overlapping collar segments
                drawPlate([
                    CGPoint(x: folderLeft - 10, y: folderFrontTop + 10),
                    CGPoint(x: 378, y: folderFrontTop + 10),
                    CGPoint(x: 300, y: 544),
                    CGPoint(x: folderLeft - 10, y: 572),
                ], light: RGB(0xB4BECA), mid: RGB(0x7F8A98), dark: RGB(0x47505C), seed: 715)

                drawPlate([
                    CGPoint(x: folderRight + 10, y: folderFrontTop + 10),
                    CGPoint(x: 646, y: folderFrontTop + 10),
                    CGPoint(x: 724, y: 544),
                    CGPoint(x: folderRight + 10, y: 572),
                ], light: RGB(0xB4BECA), mid: RGB(0x7F8A98), dark: RGB(0x47505C), seed: 716)

                drawPlate([
                    CGPoint(x: 394, y: folderFrontTop + 10),
                    CGPoint(x: 630, y: folderFrontTop + 10),
                    CGPoint(x: 666, y: 598),
                    CGPoint(x: 358, y: 598),
                ], light: RGB(0xB8C2CE), mid: RGB(0x828D9B), dark: RGB(0x48515E), seed: 717)

                // Main prominent central pauldron plate (largest brushed steel shield)
                let mainPlate = poly([
                    CGPoint(x: 348, y: 584),
                    CGPoint(x: 676, y: 584),
                    CGPoint(x: 718, y: 454),
                    CGPoint(x: 672, y: 282),
                    CGPoint(x: 352, y: 282),
                    CGPoint(x: 306, y: 454),
                ])
                drawPlate([
                    CGPoint(x: 348, y: 584),
                    CGPoint(x: 676, y: 584),
                    CGPoint(x: 718, y: 454),
                    CGPoint(x: 672, y: 282),
                    CGPoint(x: 352, y: 282),
                    CGPoint(x: 306, y: 454),
                ], light: RGB(0xCDD5DF), mid: RGB(0x929CA9), dark: RGB(0x525B68), seed: 720, shadowOffset: CGSize(width: 0, height: -10))

                // Subtle machined bevel seam lines inside the main plate
                drawBeveledSegment(ctx, from: CGPoint(x: 316, y: 446), to: CGPoint(x: 386, y: 446), darkWidth: 3.4, lightWidth: 1.4, darkAlpha: 0.45, lightAlpha: 0.30)
                drawBeveledSegment(ctx, from: CGPoint(x: 638, y: 446), to: CGPoint(x: 708, y: 446), darkWidth: 3.4, lightWidth: 1.4, darkAlpha: 0.45, lightAlpha: 0.30)
                ctx.saveGState()
                ctx.addPath(mainPlate)
                ctx.setStrokeColor(RGB(0x000000, alpha: 0.34).cg)
                ctx.setLineWidth(5.5)
                ctx.strokePath()
                ctx.restoreGState()

                // Machined articulation rivets on corner plate joints
                for pt in [
                    CGPoint(x: 158, y: 632), CGPoint(x: 866, y: 632),
                    CGPoint(x: 158, y: 218), CGPoint(x: 866, y: 218),
                    CGPoint(x: 374, y: 552), CGPoint(x: 650, y: 552),
                    CGPoint(x: 374, y: 316), CGPoint(x: 650, y: 316),
                ] {
                    drawMetallicRivet(ctx, center: pt, radius: 11, baseColor: 0x7A8491)
                }

                // Recessed dark bevel star socket on the main steel plate
                let starCenter = CGPoint(x: 512, y: 438)
                let starSocket = drawStarPath(center: starCenter, outerRadius: 120, innerRadius: 48, points: 5)
                ctx.saveGState()
                ctx.addPath(starSocket)
                ctx.setFillColor(RGB(0x161B22).cg)
                ctx.fillPath()
                ctx.addPath(starSocket)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.35).cg)
                ctx.setLineWidth(2.4)
                ctx.strokePath()
                ctx.restoreGState()

                // Crisp crimson metallic 5-point star inset
                let outerR: CGFloat = 109
                let innerR: CGFloat = 44
                let starPath = drawStarPath(center: starCenter, outerRadius: outerR, innerRadius: innerR, points: 5)
                ctx.saveGState()
                ctx.addPath(starPath)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xE82A38), RGB(0xB81824), RGB(0x730B14)],
                    start: CGPoint(x: starCenter.x - outerR, y: starCenter.y + outerR),
                    end: CGPoint(x: starCenter.x + outerR, y: starCenter.y - outerR)
                )
                ctx.restoreGState()

                // Alternating bright/dark 3D faceted half-rays for unmistakable metallic pop
                let step = CGFloat.pi / 5
                let startAngle = CGFloat.pi / 2
                for i in 0..<5 {
                    let aTip = startAngle + CGFloat(i * 2) * step
                    let aLeft = aTip + step
                    let aRight = aTip - step
                    let pTip = CGPoint(x: starCenter.x + cos(aTip) * outerR, y: starCenter.y + sin(aTip) * outerR)
                    let pLeft = CGPoint(x: starCenter.x + cos(aLeft) * innerR, y: starCenter.y + sin(aLeft) * innerR)
                    let pRight = CGPoint(x: starCenter.x + cos(aRight) * innerR, y: starCenter.y + sin(aRight) * innerR)

                    ctx.saveGState()
                    ctx.addPath(poly([starCenter, pTip, pLeft]))
                    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.16).cg)
                    ctx.fillPath()
                    ctx.addPath(poly([starCenter, pTip, pRight]))
                    ctx.setFillColor(RGB(0x000000, alpha: 0.22).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                ctx.saveGState()
                ctx.addPath(starPath)
                ctx.setStrokeColor(RGB(0xFF9EA6, alpha: 0.45).cg)
                ctx.setLineWidth(1.8)
                ctx.strokePath()
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 7. Triple Slash (legend-adamantium)

    private static func renderTripleSlash() -> CGImage {
        drawFolderShell(
            backTop: RGB(0x213A6E),
            backBottom: RGB(0x0B152C),
            frontTop: RGB(0xFFD22B),
            frontBottom: RGB(0xD88D08),
            insertColor: RGB(0x162A56),
            insertBottomColor: RGB(0x091328),
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.50,
            frontBorderAlpha: 0.22,
            vignetteAlpha: 0.16,
            decorateBack: { ctx, _ in
                drawBrushedMetal(ctx, rect: fullRect, horizontal: true, lightAlpha: 0.04, darkAlpha: 0.05, seed: 801)
                let goldAccent = poly([
                    CGPoint(x: folderLeft, y: tabTopY - 24),
                    CGPoint(x: tabEndTopX + 18, y: tabTopY - 24),
                    CGPoint(x: tabEndTopX + 54, y: tabTopY - 46),
                    CGPoint(x: folderLeft, y: tabTopY - 46),
                ])
                ctx.saveGState()
                ctx.addPath(goldAccent)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0xFFE04C), RGB(0xE09C08)], start: CGPoint(x: folderLeft, y: tabTopY - 24), end: CGPoint(x: tabEndTopX + 40, y: tabTopY - 46))
                ctx.restoreGState()
            },
            decorateFront: { ctx, _ in
                drawBrushedMetal(ctx, rect: frontRect, horizontal: true, lightAlpha: 0.05, darkAlpha: 0.05, seed: 802)

                // Bold midnight-blue armored side chevrons & sweeping tiger-stripe blades
                func drawNavyPlate(_ pts: [CGPoint]) {
                    let p = poly(pts)
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x000000, alpha: 0.35).cg)
                    ctx.addPath(p)
                    ctx.setFillColor(RGB(0x13244A).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0x27427A), RGB(0x13254C), RGB(0x091328)],
                        start: CGPoint(x: 512, y: folderFrontTop),
                        end: CGPoint(x: 512, y: folderBottom)
                    )
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.setStrokeColor(RGB(0x6D94E0, alpha: 0.28).cg)
                    ctx.setLineWidth(2.0)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Sweeping side navy armor flanks
                for isLeft in [true, false] {
                    let edge: CGFloat = isLeft ? folderLeft - 10 : folderRight + 10
                    let dir: CGFloat = isLeft ? 1 : -1

                    // Upper sweeping shoulder chevron blade
                    drawNavyPlate([
                        CGPoint(x: edge, y: folderFrontTop + 10),
                        CGPoint(x: edge + dir * 210, y: folderFrontTop + 10),
                        CGPoint(x: edge + dir * 130, y: 590),
                        CGPoint(x: edge + dir * 290, y: 536),
                        CGPoint(x: edge + dir * 110, y: 492),
                        CGPoint(x: edge, y: 526),
                    ])
                    // Mid inward tactical stripe blade
                    drawNavyPlate([
                        CGPoint(x: edge, y: 468),
                        CGPoint(x: edge + dir * 255, y: 416),
                        CGPoint(x: edge + dir * 88, y: 374),
                        CGPoint(x: edge, y: 392),
                    ])
                }

                // Bold lower armored midnight-blue V-belt chevron
                drawNavyPlate([
                    CGPoint(x: folderLeft - 10, y: 294),
                    CGPoint(x: 344, y: 240),
                    CGPoint(x: 512, y: 196),
                    CGPoint(x: 680, y: 240),
                    CGPoint(x: folderRight + 10, y: 294),
                    CGPoint(x: folderRight + 10, y: folderBottom - 10),
                    CGPoint(x: folderLeft - 10, y: folderBottom - 10),
                ])

                // Center crimson-gold micro badge inset at bottom belt tip
                let beltBadge = diamondPath(center: CGPoint(x: 512, y: 196), rx: 34, ry: 22)
                ctx.saveGState()
                ctx.addPath(beltBadge)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0xFFE048), RGB(0xB97A08)], start: CGPoint(x: 512, y: 218), end: CGPoint(x: 512, y: 174))
                ctx.restoreGState()

                // Three razor-sharp gleaming silver diagonal claw slashes with dark bevel gouge depth
                func drawClawSlash(start s: CGPoint, end e: CGPoint, width: CGFloat, curveOffset: CGFloat) {
                    let dx = e.x - s.x
                    let dy = e.y - s.y
                    let len = max(1, hypot(dx, dy))
                    let nx = -dy / len
                    let ny = dx / len
                    let mid = CGPoint(x: (s.x + e.x) * 0.5 + nx * curveOffset, y: (s.y + e.y) * 0.5 + ny * curveOffset)

                    func ribbon(w: CGFloat, shiftN: CGFloat = 0) -> CGPath {
                        let c1 = CGPoint(x: mid.x + nx * (w * 0.5 + shiftN), y: mid.y + ny * (w * 0.5 + shiftN))
                        let c2 = CGPoint(x: mid.x + nx * (-w * 0.5 + shiftN), y: mid.y + ny * (-w * 0.5 + shiftN))
                        let p = CGMutablePath()
                        p.move(to: s)
                        p.addQuadCurve(to: e, control: c1)
                        p.addQuadCurve(to: s, control: c2)
                        p.closeSubpath()
                        return p
                    }

                    // 1. Subtle bright torn-armor bevel rim highlighting the upper lip
                    let lipRim = ribbon(w: width + 18, shiftN: 5)
                    ctx.saveGState()
                    ctx.addPath(lipRim)
                    ctx.setFillColor(RGB(0xFFF6C2, alpha: 0.55).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    // 2. Dark deep recessed claw gouge trench
                    let trench = ribbon(w: width + 10, shiftN: -2)
                    ctx.saveGState()
                    ctx.addPath(trench)
                    ctx.setFillColor(RGB(0x060A14).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    // 3. Gleaming razor-steel silver interior slash edge
                    let steel = ribbon(w: width * 0.68, shiftN: 1.5)
                    ctx.saveGState()
                    ctx.addPath(steel)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [
                            RGB(0x8899AE),
                            RGB(0xFFFFFF),
                            RGB(0xD8E4F0),
                            RGB(0x6D7E94),
                        ],
                        start: CGPoint(x: mid.x - nx * width * 0.5, y: mid.y - ny * width * 0.5),
                        end: CGPoint(x: mid.x + nx * width * 0.5, y: mid.y + ny * width * 0.5)
                    )
                    ctx.restoreGState()

                    // 4. Razor white-hot leading glint core
                    let core = ribbon(w: width * 0.24, shiftN: width * 0.14)
                    ctx.saveGState()
                    ctx.addPath(core)
                    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.96).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Angled parallel slashes cutting cleanly across yellow & blue armor
                drawClawSlash(start: CGPoint(x: 196, y: 266), end: CGPoint(x: 696, y: 656), width: 32, curveOffset: 24)
                drawClawSlash(start: CGPoint(x: 266, y: 214), end: CGPoint(x: 782, y: 616), width: 38, curveOffset: 28)
                drawClawSlash(start: CGPoint(x: 344, y: 174), end: CGPoint(x: 842, y: 556), width: 32, curveOffset: 24)

                // Sharp gleaming steel spark glints at slash peaks
                for sp in [
                    (CGPoint(x: 470, y: 492), 28 as CGFloat),
                    (CGPoint(x: 560, y: 454), 34 as CGFloat),
                    (CGPoint(x: 604, y: 388), 24 as CGFloat),
                ] {
                    ctx.saveGState()
                    ctx.addPath(fourPointStarPath(center: sp.0, outer: sp.1, inner: 2.8))
                    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.92).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }
            }
        )
    }

    // MARK: - 8. Crimson Blades (legend-tactical-duo)

    private static func renderCrimsonBlades() -> CGImage {
        drawFolderShell(
            backTop: RGB(0x30333A),
            backBottom: RGB(0x14161A),
            frontTop: RGB(0xAA1F2B),
            frontBottom: RGB(0x5E0D15),
            insertColor: RGB(0x282B32),
            insertBottomColor: RGB(0x101216),
            backRimAlpha: 0.22,
            frontTopHighlightAlpha: 0.34,
            frontBorderAlpha: 0.16,
            vignetteAlpha: 0.26,
            decorateBack: { ctx, _ in
                drawPebbleLeatherTexture(ctx, rect: fullRect, opacity: 0.24, seed: 901)
                let tabStitch = CGRect(x: folderLeft + 24, y: tabTopY - 62, width: 300, height: 40)
                drawStitching(ctx, rect: tabStitch, cornerRadius: 16, color: RGB(0xC93440, alpha: 0.72), lineWidth: 3.4, dash: [11, 9])
            },
            decorateInsert: { ctx, r in
                drawPebbleLeatherTexture(ctx, rect: r, opacity: 0.22, seed: 902)
            },
            decorateFront: { ctx, _ in
                // Rich matte crimson pebbled leather body
                drawPebbleLeatherTexture(ctx, rect: frontRect, opacity: 0.26, seed: 903)

                // Dark charcoal stitched leather side bolster panels
                for isLeft in [true, false] {
                    let bolster = poly([
                        CGPoint(x: isLeft ? folderLeft - 8 : folderRight + 8, y: folderFrontTop + 8),
                        CGPoint(x: isLeft ? 236 : 788, y: folderFrontTop + 8),
                        CGPoint(x: isLeft ? 196 : 828, y: folderBottom - 8),
                        CGPoint(x: isLeft ? folderLeft - 8 : folderRight + 8, y: folderBottom - 8),
                    ])
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: isLeft ? 5 : -5, height: -2), blur: 12, color: RGB(0x000000, alpha: 0.45).cg)
                    ctx.addPath(bolster)
                    ctx.setFillColor(RGB(0x23262C).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(bolster)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0x343841), RGB(0x16181D)],
                        start: CGPoint(x: isLeft ? folderLeft : folderRight, y: folderFrontTop),
                        end: CGPoint(x: isLeft ? 236 : 788, y: folderBottom)
                    )
                    drawPebbleLeatherTexture(ctx, rect: frontRect, opacity: 0.22, seed: isLeft ? 904 : 905)
                    ctx.restoreGState()

                    // Seam stitch along bolster edge
                    let seamLine = poly([
                        CGPoint(x: isLeft ? 218 : 806, y: folderFrontTop - 18),
                        CGPoint(x: isLeft ? 178 : 846, y: folderBottom + 18),
                    ], closed: false)
                    ctx.saveGState()
                    ctx.addPath(seamLine)
                    ctx.setStrokeColor(RGB(0xD85C66, alpha: 0.72).cg)
                    ctx.setLineWidth(3.6)
                    ctx.setLineCap(.round)
                    ctx.setLineDash(phase: 0, lengths: [11, 10])
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Horizontal dark charcoal leather harness belt across center
                let strapRect = CGRect(x: folderLeft, y: 394, width: folderRight - folderLeft, height: 76)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 12, color: RGB(0x000000, alpha: 0.48).cg)
                ctx.fill(strapRect)
                ctx.restoreGState()

                ctx.saveGState()
                ctx.clip(to: strapRect)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x383C46), RGB(0x1A1D22), RGB(0x111318)],
                    start: CGPoint(x: 512, y: strapRect.maxY),
                    end: CGPoint(x: 512, y: strapRect.minY)
                )
                drawPebbleLeatherTexture(ctx, rect: strapRect, opacity: 0.22, seed: 906)
                ctx.restoreGState()

                for sy in [strapRect.minY + 10, strapRect.maxY - 10] {
                    ctx.saveGState()
                    ctx.move(to: CGPoint(x: folderLeft + 26, y: sy))
                    ctx.addLine(to: CGPoint(x: folderRight - 26, y: sy))
                    ctx.setStrokeColor(RGB(0xD85C66, alpha: 0.68).cg)
                    ctx.setLineWidth(3.0)
                    ctx.setLineCap(.round)
                    ctx.setLineDash(phase: 0, lengths: [10, 9])
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Outer stitched leather perimeter
                let stitchRect = frontRect.insetBy(dx: 24, dy: 24)
                drawStitching(ctx, rect: stitchRect, cornerRadius: 36, color: RGB(0xE8B4B8, alpha: 0.68), lineWidth: 3.8, dash: [13, 10])

                // Twin crossed sleek steel katana blades behind the center buckle
                func drawKatana(angle: CGFloat) {
                    ctx.saveGState()
                    ctx.translateBy(x: 512, y: 432)
                    ctx.rotate(by: angle)

                    // Grounded drop shadow onto leather
                    let fullBlade = poly([
                        CGPoint(x: -140, y: -15),
                        CGPoint(x: 246, y: -12),
                        CGPoint(x: 292, y: 12), // razor kissaki tip
                        CGPoint(x: 236, y: 16),
                        CGPoint(x: -140, y: 14),
                    ])
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 14, color: RGB(0x000000, alpha: 0.56).cg)
                    ctx.addPath(fullBlade)
                    ctx.setFillColor(RGB(0xC2CDD9).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    // Clipped steel blade gradient (bright razor ha + brushed gunmetal spine mune)
                    ctx.saveGState()
                    ctx.addPath(fullBlade)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0x5B6674), RGB(0x9EAAB8), RGB(0xFFFFFF), RGB(0xD8E2EC)],
                        start: CGPoint(x: 0, y: 16),
                        end: CGPoint(x: 0, y: -16)
                    )
                    drawBrushedMetal(ctx, rect: CGRect(x: -150, y: -20, width: 460, height: 40), horizontal: true, lightAlpha: 0.08, darkAlpha: 0.08, seed: 910)
                    ctx.restoreGState()

                    // Crisp shinogi ridge line
                    ctx.saveGState()
                    ctx.move(to: CGPoint(x: -138, y: 2))
                    ctx.addLine(to: CGPoint(x: 254, y: 2))
                    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.85).cg)
                    ctx.setLineWidth(1.5)
                    ctx.strokePath()
                    ctx.restoreGState()

                    // Metallic collar habaki
                    let habaki = CGRect(x: -160, y: -17, width: 24, height: 34)
                    ctx.saveGState()
                    ctx.clip(to: habaki)
                    drawLinearGradient(ctx, colors: [RGB(0xE8C26B), RGB(0x8C6320)], start: CGPoint(x: -160, y: 17), end: CGPoint(x: -136, y: -17))
                    ctx.restoreGState()

                    // Handguard tsuba
                    let tsuba = CGPath(roundedRect: CGRect(x: -172, y: -36, width: 14, height: 72), cornerWidth: 5, cornerHeight: 5, transform: nil)
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 6, color: RGB(0x000000, alpha: 0.55).cg)
                    ctx.addPath(tsuba)
                    ctx.setFillColor(RGB(0x23262E).cg)
                    ctx.fillPath()
                    ctx.addPath(tsuba)
                    ctx.setStrokeColor(RGB(0x9EA8B4, alpha: 0.45).cg)
                    ctx.setLineWidth(1.6)
                    ctx.strokePath()
                    ctx.restoreGState()

                    // Dark charcoal wrapped hilt tsuka with crimson diamond peeks
                    let hilt = CGPath(roundedRect: CGRect(x: -310, y: -17, width: 140, height: 34), cornerWidth: 6, cornerHeight: 6, transform: nil)
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x000000, alpha: 0.55).cg)
                    ctx.addPath(hilt)
                    ctx.setFillColor(RGB(0x16181D).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(hilt)
                    ctx.clip()
                    for i in 0..<5 {
                        let cx = -292 + CGFloat(i) * 26
                        ctx.addPath(diamondPath(center: CGPoint(x: cx, y: 0), rx: 9, ry: 10))
                        ctx.setFillColor(RGB(0xB8222F).cg)
                        ctx.fillPath()
                    }
                    ctx.restoreGState()

                    ctx.restoreGState()
                }

                // Cross blades cleanly behind the center buckle
                drawKatana(angle: 0.62)
                drawKatana(angle: CGFloat.pi - 0.62)

                // Subtle sculpted center tactical buckle
                let buckleOuter = CGPath(roundedRect: CGRect(x: 454, y: 376, width: 116, height: 112), cornerWidth: 20, cornerHeight: 20, transform: nil)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x000000, alpha: 0.62).cg)
                ctx.addPath(buckleOuter)
                ctx.setFillColor(RGB(0x2D323B).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(buckleOuter)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0x5B6370), RGB(0x2A2E37), RGB(0x14171D)], start: CGPoint(x: 454, y: 488), end: CGPoint(x: 570, y: 376))
                drawBrushedMetal(ctx, rect: CGRect(x: 454, y: 376, width: 116, height: 112), horizontal: true, lightAlpha: 0.08, darkAlpha: 0.08, seed: 912)
                ctx.restoreGState()

                let buckleInner = CGPath(roundedRect: CGRect(x: 472, y: 394, width: 80, height: 76), cornerWidth: 12, cornerHeight: 12, transform: nil)
                ctx.saveGState()
                ctx.addPath(buckleInner)
                ctx.setFillColor(RGB(0x16181E).cg)
                ctx.fillPath()
                ctx.addPath(buckleInner)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.22).cg)
                ctx.setLineWidth(1.8)
                ctx.strokePath()
                ctx.restoreGState()

                // Central brushed steel buckle clasp bar with subtle crimson accent stripe
                let barRect = CGRect(x: 484, y: 423, width: 56, height: 18)
                ctx.saveGState()
                ctx.clip(to: barRect)
                drawLinearGradient(ctx, colors: [RGB(0xE8EDF2), RGB(0x7F8A98)], start: CGPoint(x: 512, y: barRect.maxY), end: CGPoint(x: 512, y: barRect.minY))
                ctx.restoreGState()

                for pt in [
                    CGPoint(x: 468, y: 474), CGPoint(x: 556, y: 474),
                    CGPoint(x: 468, y: 390), CGPoint(x: 556, y: 390),
                ] {
                    drawMetallicRivet(ctx, center: pt, radius: 5.5, baseColor: 0x8C95A2)
                }

                // Anchor leather belt corner rivets
                for pt in [CGPoint(x: 138, y: 432), CGPoint(x: 886, y: 432)] {
                    drawMetallicRivet(ctx, center: pt, radius: 13, baseColor: 0x8C95A2)
                }
            }
        )
    }

    // MARK: - 9. Star Outlaw (legend-star-outlaw)

    private static func renderStarOutlaw() -> CGImage {
        drawFolderShell(
            backTop: RGB(0x7D1F30),
            backBottom: RGB(0x360912),
            frontTop: RGB(0x882436),
            frontBottom: RGB(0x3A0A14),
            insertColor: RGB(0xC6CDD6),
            insertBottomColor: RGB(0x6D7784),
            backRimAlpha: 0.24,
            frontTopHighlightAlpha: 0.36,
            frontBorderAlpha: 0.16,
            vignetteAlpha: 0.28,
            decorateBack: { ctx, _ in
                drawPebbleLeatherTexture(ctx, rect: fullRect, opacity: 0.26, seed: 1001)
                drawMetallicRivet(ctx, center: CGPoint(x: 152, y: 806), radius: 12, baseColor: 0xC8964A)
            },
            decorateInsert: { ctx, r in
                drawBrushedMetal(ctx, rect: r, horizontal: true, lightAlpha: 0.08, darkAlpha: 0.08, seed: 1002)
                let stripe = CGRect(x: r.minX + 60, y: r.maxY - 22, width: r.width - 120, height: 10)
                ctx.saveGState()
                ctx.clip(to: stripe)
                drawLinearGradient(ctx, colors: [RGB(0xE06A28), RGB(0xF6B352)], start: CGPoint(x: stripe.minX, y: stripe.midY), end: CGPoint(x: stripe.maxX, y: stripe.midY))
                ctx.restoreGState()
            },
            decorateFront: { ctx, _ in
                // Warm heritage burgundy pebble leather grain + patina
                drawPebbleLeatherTexture(ctx, rect: frontRect, opacity: 0.28, seed: 1003)
                ctx.saveGState()
                ctx.addPath(folderFrontPath())
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xC24856, alpha: 0.26), RGB(0x3E0B16, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 580),
                    radius: 460
                )
                ctx.restoreGState()

                // Outer jacket tan-gold saddle stitching
                drawStitching(ctx, rect: frontRect.insetBy(dx: 24, dy: 24), cornerRadius: 36, color: RGB(0xE0B674, alpha: 0.72), lineWidth: 3.6, dash: [13, 10])

                // Center jacket zipper placket shadow line
                drawBeveledSegment(ctx, from: CGPoint(x: 512, y: 566), to: CGPoint(x: 512, y: folderBottom + 24), darkWidth: 8.0, lightWidth: 1.8, darkAlpha: 0.50, lightAlpha: 0.18, lightOffset: CGPoint(x: 2.0, y: 0))

                // Folded burgundy leather jacket lapels (symmetrical left & right)
                for isLeft in [true, false] {
                    let lapel = poly([
                        CGPoint(x: isLeft ? 136 : 888, y: folderFrontTop + 10),
                        CGPoint(x: isLeft ? 426 : 598, y: folderFrontTop + 10),
                        CGPoint(x: isLeft ? 506 : 518, y: 564),
                        CGPoint(x: isLeft ? 344 : 680, y: 604),
                        CGPoint(x: isLeft ? 216 : 808, y: 540),
                        CGPoint(x: isLeft ? 248 : 776, y: 622),
                    ])
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: isLeft ? 4 : -4, height: -8), blur: 16, color: RGB(0x000000, alpha: 0.54).cg)
                    ctx.addPath(lapel)
                    ctx.setFillColor(RGB(0x6D1827).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(lapel)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0xA83344), RGB(0x6D1827), RGB(0x3B0A14)],
                        start: CGPoint(x: isLeft ? 200 : 824, y: folderFrontTop),
                        end: CGPoint(x: isLeft ? 490 : 534, y: 564)
                    )
                    drawPebbleLeatherTexture(ctx, rect: frontRect, opacity: 0.24, seed: isLeft ? 1004 : 1005)
                    ctx.restoreGState()

                    // Stitched tan-gold seam tracking each lapel contour
                    let lapelStitch = poly([
                        CGPoint(x: isLeft ? 244 : 780, y: 558),
                        CGPoint(x: isLeft ? 346 : 678, y: 618),
                        CGPoint(x: isLeft ? 488 : 536, y: 580),
                    ], closed: false)
                    ctx.saveGState()
                    ctx.addPath(lapelStitch)
                    ctx.setStrokeColor(RGB(0xDFB674, alpha: 0.78).cg)
                    ctx.setLineWidth(3.0)
                    ctx.setLineCap(.round)
                    ctx.setLineDash(phase: 0, lengths: [10, 9])
                    ctx.strokePath()
                    ctx.restoreGState()

                    // Antique brass jacket collar snap button
                    drawMetallicRivet(ctx, center: CGPoint(x: isLeft ? 276 : 748, y: 598), radius: 13, baseColor: 0xC8964A)
                }

                // Vintage brushed chrome twin-reel cassette emblem
                let cassRect = CGRect(x: 280, y: 266, width: 464, height: 294)
                let cassPath = CGPath(roundedRect: cassRect, cornerWidth: 28, cornerHeight: 28, transform: nil)

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: RGB(0x000000, alpha: 0.62).cg)
                ctx.addPath(cassPath)
                ctx.setFillColor(RGB(0xC6CDD6).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(cassPath)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xF0F4F8), RGB(0xB8C1CC), RGB(0x6E7886)],
                    start: CGPoint(x: cassRect.minX, y: cassRect.maxY),
                    end: CGPoint(x: cassRect.maxX, y: cassRect.minY)
                )
                drawBrushedMetal(ctx, rect: cassRect, horizontal: true, lightAlpha: 0.08, darkAlpha: 0.08, seed: 1010)
                ctx.restoreGState()

                // Inner chamfer lip border on cassette housing
                ctx.saveGState()
                ctx.addPath(cassPath)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.65).cg)
                ctx.setLineWidth(2.6)
                ctx.strokePath()
                ctx.restoreGState()

                // Vintage burnt-orange & cream label strip (zero text, pure retro geometry)
                let labelRect = CGRect(x: cassRect.minX + 34, y: cassRect.minY + 86, width: cassRect.width - 68, height: 170)
                let labelPath = CGPath(roundedRect: labelRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
                ctx.saveGState()
                ctx.addPath(labelPath)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xF4ECDC), RGB(0xDFD2B8)],
                    start: CGPoint(x: labelRect.midX, y: labelRect.maxY),
                    end: CGPoint(x: labelRect.midX, y: labelRect.minY)
                )
                let orangeBand = CGRect(x: labelRect.minX, y: labelRect.minY, width: labelRect.width, height: 48)
                ctx.saveGState()
                ctx.clip(to: orangeBand)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xE86C28), RGB(0xBD4214)],
                    start: CGPoint(x: orangeBand.minX, y: orangeBand.midY),
                    end: CGPoint(x: orangeBand.maxX, y: orangeBand.midY)
                )
                ctx.restoreGState()
                ctx.restoreGState()

                // Thin retro gold accent stripe above orange band
                ctx.saveGState()
                ctx.setFillColor(RGB(0xE8A830).cg)
                ctx.fill(CGRect(x: labelRect.minX, y: labelRect.minY + 48, width: labelRect.width, height: 8))
                ctx.restoreGState()

                // Recessed dark smoked acrylic twin-reel window
                let winRect = CGRect(x: cassRect.minX + 86, y: cassRect.minY + 124, width: cassRect.width - 172, height: 88)
                let winPath = CGPath(roundedRect: winRect, cornerWidth: 44, cornerHeight: 44, transform: nil)
                ctx.saveGState()
                ctx.addPath(winPath)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x161920), RGB(0x2E333E)],
                    start: CGPoint(x: winRect.midX, y: winRect.maxY),
                    end: CGPoint(x: winRect.midX, y: winRect.minY)
                )
                ctx.restoreGState()

                // Left & right precision tape reels
                for (rx, tapeR) in [(winRect.minX + 66, 38 as CGFloat), (winRect.maxX - 66, 29 as CGFloat)] {
                    let rc = CGPoint(x: rx, y: winRect.midY)
                    // Brown magnetic tape spool ring
                    ctx.saveGState()
                    ctx.addEllipse(in: CGRect(x: rc.x - tapeR, y: rc.y - tapeR, width: tapeR * 2, height: tapeR * 2))
                    ctx.setFillColor(RGB(0x462312).cg)
                    ctx.fillPath()
                    // Outer chrome reel rim
                    ctx.addEllipse(in: CGRect(x: rc.x - 24, y: rc.y - 24, width: 48, height: 48))
                    ctx.setFillColor(RGB(0xEBF0F5).cg)
                    ctx.fillPath()
                    // Inner dark axle cavity
                    ctx.addEllipse(in: CGRect(x: rc.x - 14, y: rc.y - 14, width: 28, height: 28))
                    ctx.setFillColor(RGB(0x1D2129).cg)
                    ctx.fillPath()
                    // 6 crisp white gear teeth pointing inward
                    for i in 0..<6 {
                        let a = CGFloat(i) * (CGFloat.pi / 3) + 0.2
                        ctx.move(to: CGPoint(x: rc.x + cos(a) * 14, y: rc.y + sin(a) * 14))
                        ctx.addLine(to: CGPoint(x: rc.x + cos(a) * 8, y: rc.y + sin(a) * 8))
                    }
                    ctx.setStrokeColor(RGB(0xDCE4EC).cg)
                    ctx.setLineWidth(4.0)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Subtle diagonal glass glare across cassette window
                ctx.saveGState()
                ctx.addPath(winPath)
                ctx.clip()
                ctx.addPath(poly([
                    CGPoint(x: winRect.minX + 90, y: winRect.maxY),
                    CGPoint(x: winRect.minX + 148, y: winRect.maxY),
                    CGPoint(x: winRect.minX + 112, y: winRect.minY),
                    CGPoint(x: winRect.minX + 54, y: winRect.minY),
                ]))
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.14).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Raised bottom trapezoid tape-head bridge
                let bridge = poly([
                    CGPoint(x: cassRect.minX + 82, y: cassRect.minY),
                    CGPoint(x: cassRect.maxX - 82, y: cassRect.minY),
                    CGPoint(x: cassRect.maxX - 104, y: cassRect.minY + 62),
                    CGPoint(x: cassRect.minX + 104, y: cassRect.minY + 62),
                ])
                ctx.saveGState()
                ctx.addPath(bridge)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0x9FAAB8), RGB(0x6D7784)], start: CGPoint(x: 512, y: cassRect.minY + 62), end: CGPoint(x: 512, y: cassRect.minY))
                ctx.restoreGState()
                ctx.saveGState()
                ctx.addPath(bridge)
                ctx.setStrokeColor(RGB(0x000000, alpha: 0.35).cg)
                ctx.setLineWidth(2.4)
                ctx.strokePath()
                ctx.restoreGState()

                for hx in [cassRect.minX + 148, cassRect.minX + 196, cassRect.maxX - 196, cassRect.maxX - 148] {
                    ctx.saveGState()
                    ctx.addEllipse(in: CGRect(x: hx - 8, y: cassRect.minY + 22, width: 16, height: 16))
                    ctx.setFillColor(RGB(0x1C1E24).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // 4 tiny corner chrome screws on cassette shell
                for pt in [
                    CGPoint(x: cassRect.minX + 22, y: cassRect.maxY - 22),
                    CGPoint(x: cassRect.maxX - 22, y: cassRect.maxY - 22),
                    CGPoint(x: cassRect.minX + 22, y: cassRect.minY + 22),
                    CGPoint(x: cassRect.maxX - 22, y: cassRect.minY + 22),
                ] {
                    drawMetallicRivet(ctx, center: pt, radius: 6.5, baseColor: 0x8E98A6)
                }

                // Playful tiny golden star glint perched at upper-right cassette corner
                let glintCenter = CGPoint(x: cassRect.maxX - 10, y: cassRect.maxY + 6)
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 16, color: RGB(0xFFD559, alpha: 0.85).cg)
                ctx.addPath(fourPointStarPath(center: glintCenter, outer: 42, inner: 7.5))
                ctx.setFillColor(RGB(0xFFE988).cg)
                ctx.fillPath()
                ctx.addPath(fourPointStarPath(center: glintCenter, outer: 24, inner: 4.5))
                ctx.setFillColor(RGB(0xFFFFFF).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(fourPointStarPath(center: CGPoint(x: cassRect.maxX - 58, y: cassRect.maxY + 26), outer: 15, inner: 2.8))
                ctx.setFillColor(RGB(0xFFE580, alpha: 0.88).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 10. Ten Rings (legend-ten-rings)

    private static func renderTenRings() -> CGImage {
        drawFolderShell(
            backTop: RGB(0x881624),
            backBottom: RGB(0x3A0710),
            frontTop: RGB(0x741220),
            frontBottom: RGB(0x0B3C37),
            frontStart: CGPoint(x: 240, y: folderFrontTop),
            frontEnd: CGPoint(x: 780, y: folderBottom),
            insertColor: RGB(0x136058),
            insertBottomColor: RGB(0x082A27),
            insertGlow: RGB(0xFFBC38),
            backRimAlpha: 0.34,
            frontTopHighlightAlpha: 0.56,
            frontBorderAlpha: 0.24,
            vignetteAlpha: 0.20,
            decorateBack: { ctx, _ in
                drawDiagonalSheen(ctx, alpha: 0.12)
                let goldLine = CGPath(roundedRect: CGRect(x: folderLeft + 34, y: tabTopY - 40, width: 274, height: 6), cornerWidth: 3, cornerHeight: 3, transform: nil)
                ctx.saveGState()
                ctx.addPath(goldLine)
                ctx.clip()
                drawLinearGradient(ctx, colors: [RGB(0xFFE699), RGB(0xBA8222)], start: CGPoint(x: folderLeft + 34, y: tabTopY - 37), end: CGPoint(x: folderLeft + 308, y: tabTopY - 37))
                ctx.restoreGState()
            },
            decorateInsert: { ctx, r in
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xFFD559, alpha: 0.55).cg)
                ctx.setLineWidth(2.6)
                ctx.move(to: CGPoint(x: r.minX + 46, y: r.maxY - 11))
                ctx.addLine(to: CGPoint(x: r.maxX - 46, y: r.maxY - 11))
                ctx.strokePath()
                ctx.restoreGState()
            },
            decorateFront: { ctx, _ in
                // Rich glossy jade-emerald lacquer sweeping upward across lower right half
                let jadeSweep = CGMutablePath()
                jadeSweep.move(to: CGPoint(x: folderLeft - 10, y: 318))
                jadeSweep.addCurve(
                    to: CGPoint(x: folderRight + 10, y: 556),
                    control1: CGPoint(x: 340, y: 248),
                    control2: CGPoint(x: 680, y: 590)
                )
                jadeSweep.addLine(to: CGPoint(x: folderRight + 10, y: folderBottom - 10))
                jadeSweep.addLine(to: CGPoint(x: folderLeft - 10, y: folderBottom - 10))
                jadeSweep.closeSubpath()

                ctx.saveGState()
                ctx.addPath(jadeSweep)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x166A60), RGB(0x0B443E), RGB(0x041F1D)],
                    start: CGPoint(x: 560, y: 570),
                    end: CGPoint(x: 512, y: folderBottom)
                )
                ctx.restoreGState()

                // Delicate gilded lacquer wave seam dividing crimson & jade
                let waveSeam = CGMutablePath()
                waveSeam.move(to: CGPoint(x: folderLeft - 10, y: 318))
                waveSeam.addCurve(
                    to: CGPoint(x: folderRight + 10, y: 556),
                    control1: CGPoint(x: 340, y: 248),
                    control2: CGPoint(x: 680, y: 590)
                )
                drawGlowStroke(
                    ctx,
                    path: waveSeam,
                    color: RGB(0xE8B442),
                    outerWidth: 10,
                    midWidth: 3.6,
                    coreWidth: 1.4,
                    outerAlpha: 0.16,
                    midAlpha: 0.42,
                    coreColor: RGB(0xFFE8A0)
                )

                // Whisper-subtle concentric engraved golden-jade rings etched into the lacquer
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xFFD878, alpha: 0.08).cg)
                ctx.setLineWidth(1.8)
                for r in [120 as CGFloat, 180, 240, 300] {
                    ctx.addEllipse(in: CGRect(x: center.x - r, y: center.y - r * 0.72, width: r * 2, height: r * 1.44))
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Glossy lacquer diagonal reflection sheen
                drawDiagonalSheen(ctx, alpha: 0.15)

                // Subtle golden lacquer inner fillet frame
                let fillet = CGPath(roundedRect: frontRect.insetBy(dx: 22, dy: 22), cornerWidth: 38, cornerHeight: 38, transform: nil)
                ctx.saveGState()
                ctx.addPath(fillet)
                ctx.setStrokeColor(RGB(0xE8BC5A, alpha: 0.28).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()

                // Mystical warm golden-amber radial aura cast across the lacquer behind all ten rings
                ctx.saveGState()
                ctx.addPath(folderFrontPath())
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [
                        RGB(0xFFE07D, alpha: 0.42),
                        RGB(0xE88D14, alpha: 0.20),
                        RGB(0x000000, alpha: 0.0),
                    ],
                    center: center,
                    radius: 360
                )
                ctx.restoreGState()

                // Ten distinct luminous glowing interlocked golden-amber aura rings orbiting evenly by arc length
                let orbitA: CGFloat = 248
                let orbitB: CGFloat = 152
                let count = 10

                let samples = 720
                var cumLen = [CGFloat](repeating: 0, count: samples + 1)
                var prevPt = CGPoint(x: cos(CGFloat.pi * 0.5) * orbitA, y: sin(CGFloat.pi * 0.5) * orbitB)
                for s in 1...samples {
                    let t = CGFloat.pi * 0.5 + CGFloat(s) * (CGFloat.pi * 2 / CGFloat(samples))
                    let pt = CGPoint(x: cos(t) * orbitA, y: sin(t) * orbitB)
                    cumLen[s] = cumLen[s - 1] + hypot(pt.x - prevPt.x, pt.y - prevPt.y)
                    prevPt = pt
                }
                let totalLen = cumLen[samples]

                struct RingGeom {
                    let center: CGPoint
                    let rx: CGFloat
                    let ry: CGFloat
                    let rotation: CGFloat
                }

                let rings: [RingGeom] = (0..<count).map { i in
                    let target = totalLen * CGFloat(i) / CGFloat(count)
                    var idx = 0
                    while idx < samples && cumLen[idx + 1] < target {
                        idx += 1
                    }
                    let segLen = max(0.0001, cumLen[idx + 1] - cumLen[idx])
                    let frac = (target - cumLen[idx]) / segLen
                    let t = CGFloat.pi * 0.5 + (CGFloat(idx) + frac) * (CGFloat.pi * 2 / CGFloat(samples))
                    let cx = center.x + cos(t) * orbitA
                    let cy = center.y + sin(t) * orbitB
                    // Tangent angle so each ring tilts smoothly around the floating constellation
                    let tx = -sin(t) * orbitA
                    let ty = cos(t) * orbitB
                    let rot = atan2(ty, tx)
                    return RingGeom(center: CGPoint(x: cx, y: cy), rx: 78, ry: 46, rotation: rot)
                }

                func drawRingArc(_ r: RingGeom, startAngle: CGFloat, endAngle: CGFloat, full: Bool) -> CGPath {
                    var transform = CGAffineTransform(translationX: r.center.x, y: r.center.y).rotated(by: r.rotation)
                    let p = CGMutablePath()
                    if full {
                        p.addEllipse(in: CGRect(x: -r.rx, y: -r.ry, width: r.rx * 2, height: r.ry * 2))
                    } else {
                        let steps = 28
                        for s in 0...steps {
                            let u = startAngle + (endAngle - startAngle) * CGFloat(s) / CGFloat(steps)
                            let pt = CGPoint(x: cos(u) * r.rx, y: sin(u) * r.ry)
                            if s == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                        }
                    }
                    return p.copy(using: &transform) ?? p
                }

                // Pass 1: Cast soft floating drop shadow + wide amber ambient glow behind each ring
                for r in rings {
                    let rp = drawRingArc(r, startAngle: 0, endAngle: CGFloat.pi * 2, full: true)
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: RGB(0x000000, alpha: 0.45).cg)
                    ctx.addPath(rp)
                    ctx.setStrokeColor(RGB(0xFF9E1B, alpha: 0.30).cg)
                    ctx.setLineWidth(24)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Pass 2: Full luminous sculpted golden-amber torus rings
                for r in rings {
                    let rp = drawRingArc(r, startAngle: 0, endAngle: CGFloat.pi * 2, full: true)
                    drawGlowStroke(
                        ctx,
                        path: rp,
                        color: RGB(0xFFB324),
                        outerWidth: 20,
                        midWidth: 11.5,
                        coreWidth: 3.4,
                        outerAlpha: 0.28,
                        midAlpha: 0.88,
                        coreColor: RGB(0xFFF6CC)
                    )
                    // Specular white-gold inner rim line for sleek metallic volume
                    ctx.saveGState()
                    ctx.addPath(rp)
                    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.72).cg)
                    ctx.setLineWidth(1.4)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Pass 3: Cyclic over/under weave so every ring's forward arc cleanly passes over the next ring
                for r in rings {
                    let arcFront = drawRingArc(r, startAngle: -0.95, endAngle: 0.95, full: false)
                    ctx.saveGState()
                    ctx.setShadow(offset: .zero, blur: 8, color: RGB(0x160904, alpha: 0.55).cg)
                    ctx.setLineCap(.round)
                    ctx.addPath(arcFront)
                    ctx.setStrokeColor(RGB(0xFFB324).cg)
                    ctx.setLineWidth(12)
                    ctx.strokePath()
                    ctx.restoreGState()

                    drawGlowStroke(
                        ctx,
                        path: arcFront,
                        color: RGB(0xFFB829),
                        outerWidth: 18,
                        midWidth: 11.5,
                        coreWidth: 3.5,
                        outerAlpha: 0.22,
                        midAlpha: 0.92,
                        coreColor: RGB(0xFFFBE0)
                    )
                }

                // Central floating golden ember motes radiating between the ten rings
                var rng = RNG(state: 1111)
                for _ in 0..<22 {
                    let ang = rng.range(0, CGFloat.pi * 2)
                    let rad = rng.range(45, 295)
                    let mx = center.x + cos(ang) * rad
                    let my = center.y + sin(ang) * rad * 0.66
                    let mr = rng.range(2.0, 4.8)
                    ctx.saveGState()
                    ctx.addEllipse(in: CGRect(x: mx - mr, y: my - mr, width: mr * 2, height: mr * 2))
                    ctx.setFillColor(RGB(rng.unit() > 0.3 ? 0xFFE680 : 0xFFFFFF, alpha: rng.range(0.35, 0.85)).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }
            }
        )
    }

    // MARK: - Pack Cover (1200x720)

    private static func renderLegendsTwoCover(images: [CGImage]) -> CGImage {
        let w = 1200
        let h = 720
        let ctx = makeRectContext(width: w, height: h)

        // Sleek deep obsidian-crimson backdrop
        drawLinearGradient(
            ctx,
            colors: [RGB(0x16090D), RGB(0x2B0912), RGB(0x09070A)],
            start: CGPoint(x: 0, y: CGFloat(h)),
            end: CGPoint(x: CGFloat(w), y: 0)
        )

        ctx.saveGState()
        ctx.clip(to: CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h)))
        drawRadialGradient(
            ctx,
            colors: [RGB(0xD9203A, alpha: 0.42), RGB(0xFF9F1C, alpha: 0.14), RGB(0x000000, alpha: 0.0)],
            center: CGPoint(x: CGFloat(w) * 0.50, y: CGFloat(h) * 0.54),
            radius: 560
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFBB33, alpha: 0.18), RGB(0x000000, alpha: 0.0)],
            center: CGPoint(x: CGFloat(w) * 0.50, y: CGFloat(h) * 0.62),
            radius: 340
        )

        // Subtle sweeping diagonal brushed highlight band
        let sheen = poly([
            CGPoint(x: 180, y: CGFloat(h) + 20),
            CGPoint(x: 540, y: CGFloat(h) + 20),
            CGPoint(x: 920, y: -20),
            CGPoint(x: 560, y: -20),
        ])
        ctx.addPath(sheen)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.0), RGB(0xFFFFFF, alpha: 0.045), RGB(0xFFFFFF, alpha: 0.0)],
            start: CGPoint(x: 340, y: CGFloat(h)),
            end: CGPoint(x: 780, y: 0)
        )
        ctx.restoreGState()

        // Fanned 3 hero icons
        let placements: [(x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
            (310, 318, 396, 0.15),
            (890, 318, 396, -0.15),
            (600, 360, 464, 0.0),
        ]
        for (idx, p) in placements.enumerated() where idx < images.count {
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: p.y)
            ctx.rotate(by: p.angle)
            ctx.setShadow(offset: CGSize(width: 0, height: -22), blur: 40, color: RGB(0x000000, alpha: 0.45).cg)
            ctx.draw(images[idx], in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
            ctx.restoreGState()
        }

        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h)), opacity: 0.035, seed: 1200)
        return ctx.makeImage()!
    }
}
