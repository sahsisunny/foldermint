import AppKit
import CoreGraphics
import Foundation

enum SpacePack {
    private static let packID = "pack-space"
    private static let categoryName = "Space"

    private struct IconDef {
        let id: String
        let name: String
        let render: () -> CGImage
    }

    private struct CosmicShell {
        let backTop: RGB
        let backBottom: RGB
        let frontTop: RGB
        let frontMid: RGB
        let frontBottom: RGB
        let rimColor: RGB
        let backGlow: RGB
        let noiseSeed: UInt64
    }

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let defs: [IconDef] = [
            IconDef(id: "space-saturn", name: "Ringed Planet", render: renderSaturn),
            IconDef(id: "space-nebula", name: "Nebula", render: renderNebula),
            IconDef(id: "space-rocket", name: "Launch", render: renderRocket),
            IconDef(id: "space-moon", name: "Lunar Surface", render: renderMoon),
            IconDef(id: "space-comet", name: "Comet", render: renderComet),
            IconDef(id: "space-blackhole", name: "Singularity", render: renderBlackHole),
            IconDef(id: "space-mars", name: "Red Planet", render: renderMars),
            IconDef(id: "space-constellation", name: "Star Map", render: renderConstellation),
            IconDef(id: "space-orbit", name: "Satellite", render: renderOrbit),
            IconDef(id: "space-supernova", name: "Supernova", render: renderSupernova),
        ]

        let iconDir = resourcesDir.appendingPathComponent("IconPacks/Space")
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
                imagePath: "IconPacks/Space/\(def.id).png",
                isPaid: true
            ))
            rendered.append((def.id, img))
            byID[def.id] = img
        }

        let coverImages = [
            byID["space-nebula"],
            byID["space-blackhole"],
            byID["space-saturn"],
        ].compactMap { $0 }
        let cover = renderCover(
            bgTop: 0x0A0E24,
            bgBottom: 0x03040B,
            accentGlow: 0x5B4AE6,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("space-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: categoryName,
            description: "Ten cosmic folders exploring ringed planets, nebulae, eclipses, rockets, comets, and deep starfields.",
            coverImagePath: "IconPacks/Covers/space-cover.png",
            isPaid: true,
            sortOrder: 24
        )
        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Shared Geometry & Cosmic Primitives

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

    private static func drawSparkleStar(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: RGB) {
        let inner = radius * 0.16
        let p = CGMutablePath()
        p.move(to: CGPoint(x: center.x, y: center.y + radius))
        p.addQuadCurve(to: CGPoint(x: center.x + radius, y: center.y), control: CGPoint(x: center.x + inner, y: center.y + inner))
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - radius), control: CGPoint(x: center.x + inner, y: center.y - inner))
        p.addQuadCurve(to: CGPoint(x: center.x - radius, y: center.y), control: CGPoint(x: center.x - inner, y: center.y - inner))
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + radius), control: CGPoint(x: center.x - inner, y: center.y + inner))
        p.closeSubpath()

        ctx.saveGState()
        drawRadialGradient(
            ctx,
            colors: [color.alpha(0.55), color.alpha(0.0)],
            center: center,
            radius: radius * 1.15
        )
        ctx.addPath(p)
        ctx.setFillColor(RGB(0xFFFFFF, alpha: min(1.0, color.a + 0.15)).cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawStarfield(
        _ ctx: CGContext,
        rect: CGRect,
        seed: UInt64,
        count: Int = 110,
        sparkles: Int = 6,
        tints: [UInt32] = [0xFFFFFF, 0xCFE8FF, 0xFFE9C4, 0xC4B5FD]
    ) {
        var rng = RNG(seed: seed)
        ctx.saveGState()
        for _ in 0..<count {
            let x = rng.range(rect.minX + 14, rect.maxX - 14)
            let y = rng.range(rect.minY + 14, rect.maxY - 14)
            let roll = rng.next()
            let r: CGFloat = roll > 0.90 ? rng.range(2.2, 3.6) : (roll > 0.60 ? rng.range(1.3, 2.2) : rng.range(0.7, 1.3))
            let tintHex = tints[Int(rng.next() * CGFloat(tints.count)) % tints.count]
            let a = rng.range(0.28, 0.95)
            if r > 2.2 {
                drawRadialGradient(ctx, colors: [RGB(tintHex, alpha: a * 0.45), RGB(tintHex, alpha: 0.0)], center: CGPoint(x: x, y: y), radius: r * 4.0)
            }
            ctx.setFillColor(RGB(tintHex, alpha: a).cg)
            ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
        }
        for _ in 0..<sparkles {
            let sx = rng.range(rect.minX + 44, rect.maxX - 44)
            let sy = rng.range(rect.minY + 44, rect.maxY - 44)
            let sr = rng.range(10, 22)
            let tintHex = tints[Int(rng.next() * CGFloat(tints.count)) % tints.count]
            drawSparkleStar(ctx, center: CGPoint(x: sx, y: sy), radius: sr, color: RGB(tintHex, alpha: 0.85))
        }
        ctx.restoreGState()
    }

    private static func drawCosmicShell(_ ctx: CGContext, shell: CosmicShell, peekColor: RGB, drawArt: (CGContext) -> Void) {
        drawAmbientFolderShadow(ctx)
        let back = folderBackPath()

        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [shell.backTop, shell.backBottom],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        drawRadialGradient(
            ctx,
            colors: [shell.backGlow, shell.backGlow.alpha(0.0)],
            center: CGPoint(x: 280, y: 800),
            radius: 360
        )
        drawStarfield(ctx, rect: CGRect(x: folderLeft, y: folderFrontTop, width: folderRight - folderLeft, height: tabTopY - folderFrontTop), seed: shell.noiseSeed &+ 3, count: 22, sparkles: 1)
        drawLinearGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.42)],
            start: CGPoint(x: 512, y: folderFrontTop + 44),
            end: CGPoint(x: 512, y: folderFrontTop)
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(back)
        ctx.setStrokeColor(shell.rimColor.alpha(0.32).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Subtle luminous horizon strip peeking above the front pocket edge
        ctx.saveGState()
        let peek = CGPath(roundedRect: CGRect(x: 140, y: 660, width: 744, height: 84), cornerWidth: 20, cornerHeight: 20, transform: nil)
        ctx.setShadow(offset: CGSize(width: 0, height: 0), blur: 18, color: peekColor.alpha(0.45).cg)
        ctx.addPath(peek)
        ctx.setFillColor(peekColor.alpha(0.18).cg)
        ctx.fillPath()
        ctx.restoreGState()

        let front = folderFrontPath()
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [shell.frontTop, shell.frontMid, shell.frontBottom],
            locations: [0.0, 0.50, 1.0],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        drawArt(ctx)
        addSubtleNoise(ctx, rect: frontRect, opacity: 0.032, seed: shell.noiseSeed)
        ctx.restoreGState()

        // Glassy cosmic lip highlight + subtle colored outer edge
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [shell.rimColor.alpha(0.48), shell.rimColor.alpha(0.0)],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderFrontTop - 22)
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(front)
        ctx.setStrokeColor(shell.rimColor.alpha(0.30).cg)
        ctx.setLineWidth(2.2)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 1. Ringed Planet (Saturn)

    private static func renderSaturn() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let shell = CosmicShell(
            backTop: RGB(0x1E203D),
            backBottom: RGB(0x0B0C1C),
            frontTop: RGB(0x10132A),
            frontMid: RGB(0x090A18),
            frontBottom: RGB(0x05060E),
            rimColor: RGB(0xF5D28A),
            backGlow: RGB(0xF5B951, alpha: 0.28),
            noiseSeed: 2401
        )

        drawCosmicShell(ctx, shell: shell, peekColor: RGB(0xF6C86E)) { c in
            let center = CGPoint(x: 512, y: 428)
            let planetR: CGFloat = 142
            let tilt: CGFloat = -0.27

            drawRadialGradient(c, colors: [RGB(0xF6BC54, alpha: 0.30), RGB(0x704523, alpha: 0.08), RGB(0x000000, alpha: 0.0)], center: center, radius: 360)
            drawStarfield(c, rect: frontRect, seed: 2405, count: 120, sparkles: 7, tints: [0xFFFFFF, 0xFFE9BE, 0xD6E8FF])

            func drawRings(frontHalf: Bool) {
                c.saveGState()
                c.translateBy(x: center.x, y: center.y)
                c.rotate(by: tilt)
                // Clip strictly to top half (back) or bottom half (front) of tilted ellipse plane
                let clipRect = frontHalf
                    ? CGRect(x: -440, y: -180, width: 880, height: 180)
                    : CGRect(x: -440, y: 0, width: 880, height: 180)
                c.clip(to: clipRect)

                let bands: [(rx: CGFloat, ry: CGFloat, lw: CGFloat, col: RGB)] = [
                    (332, 88, 22, RGB(0xD9C298, alpha: 0.62)),
                    (306, 81, 14, RGB(0xE8D2A6, alpha: 0.50)),
                    (278, 74, 8, RGB(0x0A0B16, alpha: 0.72)), // Cassini division gap
                    (250, 66, 30, RGB(0xF5DEAC, alpha: 0.88)),
                    (216, 57, 22, RGB(0xE0B46B, alpha: 0.78)),
                    (188, 50, 14, RGB(0xB8894B, alpha: 0.42)),
                ]
                for b in bands {
                    c.addEllipse(in: CGRect(x: -b.rx, y: -b.ry, width: b.rx * 2, height: b.ry * 2))
                    c.setStrokeColor(b.col.cg)
                    c.setLineWidth(b.lw)
                    c.strokePath()
                }
                // Warm golden sheen along illuminated front outer arc
                if frontHalf {
                    c.addEllipse(in: CGRect(x: -252, y: -67, width: 504, height: 134))
                    c.setStrokeColor(RGB(0xFFF3CE, alpha: 0.42).cg)
                    c.setLineWidth(6.0)
                    c.strokePath()
                }
                c.restoreGState()
            }

            // Back ring arc
            drawRings(frontHalf: false)

            // Saturn glowing golden sphere
            let planetRect = CGRect(x: center.x - planetR, y: center.y - planetR, width: planetR * 2, height: planetR * 2)
            c.saveGState()
            drawRadialGradient(c, colors: [RGB(0xF7CF79, alpha: 0.40), RGB(0xF7CF79, alpha: 0.0)], center: center, radius: planetR * 1.45)
            c.addEllipse(in: planetRect)
            c.clip()

            drawLinearGradient(
                c,
                colors: [RGB(0xFFF0C4), RGB(0xE5B664), RGB(0xB47936), RGB(0x3B2310)],
                locations: [0.0, 0.36, 0.72, 1.0],
                start: CGPoint(x: center.x - 104, y: center.y + 114),
                end: CGPoint(x: center.x + 112, y: center.y - 120)
            )

            // Atmospheric banded stripes tilted to match Saturn's axial tilt
            c.saveGState()
            c.translateBy(x: center.x, y: center.y)
            c.rotate(by: tilt)
            let stripeDefs: [(y: CGFloat, h: CGFloat, hex: UInt32, a: CGFloat)] = [
                (92, 22, 0xD9A45B, 0.36),
                (56, 20, 0xFFF3CE, 0.30),
                (22, 24, 0xB87B37, 0.42),
                (-18, 28, 0xF5D28A, 0.32),
                (-58, 20, 0x8F5A26, 0.38),
                (-92, 24, 0xCFA15E, 0.28),
            ]
            for s in stripeDefs {
                c.setFillColor(RGB(s.hex, alpha: s.a).cg)
                c.fill(CGRect(x: -planetR - 20, y: s.y - s.h * 0.5, width: (planetR + 20) * 2, height: s.h))
            }
            c.restoreGState()

            // Deep spherical terminator shadow on lower-right limb
            drawRadialGradient(
                c,
                colors: [RGB(0x000000, alpha: 0.0), RGB(0x08070F, alpha: 0.56), RGB(0x030308, alpha: 0.88)],
                center: CGPoint(x: center.x - 62, y: center.y + 68),
                radius: planetR * 1.65
            )
            c.restoreGState()

            // Crisp sunlit golden limb rim
            c.saveGState()
            c.addArc(center: center, radius: planetR - 1, startAngle: 1.45, endAngle: 3.35, clockwise: false)
            c.setStrokeColor(RGB(0xFFF3CA, alpha: 0.55).cg)
            c.setLineWidth(3.5)
            c.setLineCap(.round)
            c.strokePath()
            c.restoreGState()

            // Front ring arc passing cleanly across Saturn's equator
            drawRings(frontHalf: true)
        }

        return ctx.makeImage()!
    }

    // MARK: - 2. Nebula

    private static func renderNebula() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let shell = CosmicShell(
            backTop: RGB(0x2D164E),
            backBottom: RGB(0x0F0820),
            frontTop: RGB(0x140B29),
            frontMid: RGB(0x0A0518),
            frontBottom: RGB(0x04020C),
            rimColor: RGB(0xF472B6),
            backGlow: RGB(0xA855F7, alpha: 0.34),
            noiseSeed: 2411
        )

        drawCosmicShell(ctx, shell: shell, peekColor: RGB(0xEC4899)) { c in
            drawStarfield(c, rect: frontRect, seed: 2415, count: 140, sparkles: 5, tints: [0xFFFFFF, 0xFBCFE8, 0xA5F3FC, 0xDDD6FE])

            // Lush additive gas cloud blooms
            c.saveGState()
            c.setBlendMode(.screen)
            let clouds: [(pt: CGPoint, r: CGFloat, c0: UInt32, c1: UInt32, a: CGFloat)] = [
                (CGPoint(x: 340, y: 492), 290, 0xEC4899, 0x6D28D9, 0.72),
                (CGPoint(x: 682, y: 374), 310, 0x06B6D4, 0x1D4ED8, 0.70),
                (CGPoint(x: 496, y: 422), 250, 0xA855F7, 0x3B0764, 0.78),
                (CGPoint(x: 432, y: 356), 210, 0x2DD4BF, 0x0F766E, 0.56),
                (CGPoint(x: 618, y: 504), 220, 0xF43F5E, 0x7E22CE, 0.62),
                (CGPoint(x: 508, y: 434), 148, 0xFDE68A, 0xEC4899, 0.72),
                (CGPoint(x: 526, y: 444), 92, 0xFFFFFF, 0x67E8F9, 0.80),
            ]
            for cl in clouds {
                drawRadialGradient(
                    c,
                    colors: [RGB(cl.c0, alpha: cl.a), RGB(cl.c1, alpha: cl.a * 0.42), RGB(0x000000, alpha: 0.0)],
                    center: cl.pt,
                    radius: cl.r
                )
            }
            c.restoreGState()

            // Dramatic dark cosmic dust lanes carving depth through the glowing gas
            c.saveGState()
            let lane = CGMutablePath()
            lane.move(to: CGPoint(x: 196, y: 266))
            lane.addCurve(to: CGPoint(x: 626, y: 540), control1: CGPoint(x: 368, y: 318), control2: CGPoint(x: 416, y: 492))
            lane.addCurve(to: CGPoint(x: 842, y: 598), control1: CGPoint(x: 716, y: 558), control2: CGPoint(x: 774, y: 542))
            c.setStrokeColor(RGB(0x090415, alpha: 0.52).cg)
            c.setLineWidth(54)
            c.setLineCap(.round)
            c.addPath(lane)
            c.strokePath()
            c.setStrokeColor(RGB(0x090415, alpha: 0.34).cg)
            c.setLineWidth(98)
            c.addPath(lane)
            c.strokePath()
            c.restoreGState()

            // Luminous nebula star cluster & diffraction spikes
            drawSparkleStar(c, center: CGPoint(x: 526, y: 442), radius: 52, color: RGB(0xFEF3C7, alpha: 0.95))
            drawSparkleStar(c, center: CGPoint(x: 368, y: 512), radius: 28, color: RGB(0xFBCFE8, alpha: 0.88))
            drawSparkleStar(c, center: CGPoint(x: 668, y: 356), radius: 34, color: RGB(0xA5F3FC, alpha: 0.90))
            drawSparkleStar(c, center: CGPoint(x: 446, y: 316), radius: 20, color: RGB(0x67E8F9, alpha: 0.82))
            drawSparkleStar(c, center: CGPoint(x: 652, y: 536), radius: 18, color: RGB(0xE9D5FF, alpha: 0.82))
        }

        return ctx.makeImage()!
    }

    // MARK: - 3. Launch (Rocket)

    private static func renderRocket() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let shell = CosmicShell(
            backTop: RGB(0x1B2B52),
            backBottom: RGB(0x0A1024),
            frontTop: RGB(0x0C1530),
            frontMid: RGB(0x152242),
            frontBottom: RGB(0x0A0E1E),
            rimColor: RGB(0xFBBF24),
            backGlow: RGB(0x60A5FA, alpha: 0.25),
            noiseSeed: 2421
        )

        drawCosmicShell(ctx, shell: shell, peekColor: RGB(0xF59E0B)) { c in
            drawStarfield(c, rect: CGRect(x: folderLeft, y: 360, width: folderRight - folderLeft, height: folderFrontTop - 360), seed: 2425, count: 95, sparkles: 5)

            // Warm fiery atmospheric liftoff bloom from launch pad
            drawRadialGradient(
                c,
                colors: [RGB(0xFFF3C4, alpha: 0.85), RGB(0xF97316, alpha: 0.45), RGB(0x7C2D12, alpha: 0.14), RGB(0x000000, alpha: 0.0)],
                center: CGPoint(x: 512, y: 196),
                radius: 360
            )

            // Blazing golden exhaust plume tapering up to rocket nozzle
            let plumeOuter = CGMutablePath()
            plumeOuter.move(to: CGPoint(x: 484, y: 400))
            plumeOuter.addQuadCurve(to: CGPoint(x: 432, y: 168), control: CGPoint(x: 468, y: 274))
            plumeOuter.addLine(to: CGPoint(x: 592, y: 168))
            plumeOuter.addQuadCurve(to: CGPoint(x: 540, y: 400), control: CGPoint(x: 556, y: 274))
            plumeOuter.closeSubpath()
            c.saveGState()
            c.addPath(plumeOuter)
            c.clip()
            drawLinearGradient(
                c,
                colors: [RGB(0xFFFFFF), RGB(0xFDE047), RGB(0xF97316), RGB(0xEA580C, alpha: 0.55)],
                locations: [0.0, 0.25, 0.65, 1.0],
                start: CGPoint(x: 512, y: 400),
                end: CGPoint(x: 512, y: 170)
            )
            c.restoreGState()

            let plumeCore = CGMutablePath()
            plumeCore.move(to: CGPoint(x: 496, y: 398))
            plumeCore.addQuadCurve(to: CGPoint(x: 472, y: 222), control: CGPoint(x: 492, y: 300))
            plumeCore.addLine(to: CGPoint(x: 552, y: 222))
            plumeCore.addQuadCurve(to: CGPoint(x: 528, y: 398), control: CGPoint(x: 532, y: 300))
            plumeCore.closeSubpath()
            c.addPath(plumeCore)
            c.setFillColor(RGB(0xFFFBEB, alpha: 0.94).cg)
            c.fillPath()

            // Launch pad exhaust billowing smoke clouds along bottom horizon
            let clouds: [(x: CGFloat, y: CGFloat, r: CGFloat, col: RGB)] = [
                (218, 176, 98, RGB(0x47384F)),
                (318, 184, 92, RGB(0x8E5640)),
                (406, 172, 86, RGB(0xE09B5A)),
                (618, 172, 86, RGB(0xE09B5A)),
                (706, 184, 92, RGB(0x8E5640)),
                (806, 176, 98, RGB(0x47384F)),
                (476, 152, 76, RGB(0xFCE5B8)),
                (548, 152, 76, RGB(0xFCE5B8)),
            ]
            for cl in clouds {
                c.saveGState()
                drawRadialGradient(c, colors: [cl.col.alpha(0.95), cl.col.alpha(0.0)], center: CGPoint(x: cl.x, y: cl.y), radius: cl.r * 1.15)
                c.restoreGState()
            }

            // Crisp ascending rocket silhouette
            // Side fins
            let leftFin = polygonPath([CGPoint(x: 468, y: 462), CGPoint(x: 416, y: 376), CGPoint(x: 466, y: 396)])
            let rightFin = polygonPath([CGPoint(x: 556, y: 462), CGPoint(x: 608, y: 376), CGPoint(x: 558, y: 396)])
            c.addPath(leftFin); c.setFillColor(RGB(0xDC2626).cg); c.fillPath()
            c.addPath(rightFin); c.setFillColor(RGB(0x991B1B).cg); c.fillPath()

            // Nozzle bell
            let nozzle = polygonPath([CGPoint(x: 486, y: 400), CGPoint(x: 538, y: 400), CGPoint(x: 550, y: 374), CGPoint(x: 474, y: 374)])
            c.addPath(nozzle); c.setFillColor(RGB(0x475569).cg); c.fillPath()

            // Sleek fuselage body curving cleanly to nose cone
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 512, y: 636))
            body.addCurve(to: CGPoint(x: 560, y: 482), control1: CGPoint(x: 548, y: 590), control2: CGPoint(x: 560, y: 532))
            body.addLine(to: CGPoint(x: 552, y: 396))
            body.addLine(to: CGPoint(x: 472, y: 396))
            body.addLine(to: CGPoint(x: 464, y: 482))
            body.addCurve(to: CGPoint(x: 512, y: 636), control1: CGPoint(x: 464, y: 532), control2: CGPoint(x: 476, y: 590))
            body.closeSubpath()

            c.saveGState()
            c.addPath(body)
            c.clip()
            drawLinearGradient(
                c,
                colors: [RGB(0xF8FAFC), RGB(0xCBD5E1), RGB(0x64748B)],
                locations: [0.0, 0.48, 1.0],
                start: CGPoint(x: 464, y: 520),
                end: CGPoint(x: 562, y: 520)
            )
            // Warm fiery bounce glow on bottom fuselage from plume
            drawLinearGradient(
                c,
                colors: [RGB(0xFDBA74, alpha: 0.72), RGB(0xFDBA74, alpha: 0.0)],
                start: CGPoint(x: 512, y: 396),
                end: CGPoint(x: 512, y: 474)
            )
            // Crimson nose cone cap
            c.setFillColor(RGB(0xDC2626).cg)
            c.fill(CGRect(x: 450, y: 576, width: 124, height: 70))
            c.restoreGState()

            // Crisp porthole window
            let winRect = CGRect(x: 491, y: 496, width: 42, height: 42)
            c.saveGState()
            c.addEllipse(in: winRect); c.setFillColor(RGB(0x334155).cg); c.fillPath()
            let innerWin = winRect.insetBy(dx: 5, dy: 5)
            c.addEllipse(in: innerWin); c.clip()
            drawRadialGradient(c, colors: [RGB(0x7DD3FC), RGB(0x1D4ED8), RGB(0x0F172A)], center: CGPoint(x: 506, y: 524), radius: 22)
            c.restoreGState()

            // Floating fiery launch sparks
            var rng = RNG(seed: 2429)
            for _ in 0..<24 {
                let sx = rng.range(380, 644)
                let sy = rng.range(200, 380)
                let sr = rng.range(1.5, 4.0)
                c.setFillColor(RGB(rng.next() > 0.4 ? 0xFDE047 : 0xFB923C, alpha: rng.range(0.55, 0.95)).cg)
                c.fillEllipse(in: CGRect(x: sx, y: sy, width: sr, height: sr))
            }
        }

        return ctx.makeImage()!
    }

    // MARK: - 4. Lunar Surface (Moon)

    private static func renderMoon() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let shell = CosmicShell(
            backTop: RGB(0x1D2332),
            backBottom: RGB(0x0A0D16),
            frontTop: RGB(0x111622),
            frontMid: RGB(0x0A0D16),
            frontBottom: RGB(0x05070C),
            rimColor: RGB(0xCBD5E1),
            backGlow: RGB(0x94A3B8, alpha: 0.24),
            noiseSeed: 2431
        )

        drawCosmicShell(ctx, shell: shell, peekColor: RGB(0xE2E8F0)) { c in
            let center = CGPoint(x: 512, y: 428)
            let moonR: CGFloat = 178

            drawRadialGradient(c, colors: [RGB(0xDCE5F5, alpha: 0.26), RGB(0x64748B, alpha: 0.08), RGB(0x000000, alpha: 0.0)], center: center, radius: 340)
            drawStarfield(c, rect: frontRect, seed: 2435, count: 105, sparkles: 5, tints: [0xFFFFFF, 0xE2E8F0, 0xCBD5E1])

            let moonRect = CGRect(x: center.x - moonR, y: center.y - moonR, width: moonR * 2, height: moonR * 2)
            c.saveGState()
            c.addEllipse(in: moonRect)
            c.clip()

            drawRadialGradient(
                c,
                colors: [RGB(0xF8FAFC), RGB(0xCBD5E1), RGB(0x8E9BB0), RGB(0x475264), RGB(0x1E2534)],
                center: CGPoint(x: center.x - 74, y: center.y + 78),
                radius: moonR * 1.9
            )

            // Soft mottled lunar maria (seas)
            let maria: [(dx: CGFloat, dy: CGFloat, rx: CGFloat, ry: CGFloat, a: CGFloat)] = [
                (-66, 52, 86, 62, 0.22),
                (26, 66, 72, 54, 0.18),
                (64, -18, 92, 68, 0.26),
                (-38, -68, 68, 44, 0.20),
                (14, -16, 48, 38, 0.14),
            ]
            for m in maria {
                c.saveGState()
                drawRadialGradient(
                    c,
                    colors: [RGB(0x475569, alpha: m.a), RGB(0x475569, alpha: 0.0)],
                    center: CGPoint(x: center.x + m.dx, y: center.y + m.dy),
                    radius: max(m.rx, m.ry)
                )
                c.restoreGState()
            }

            // Crisp layered craters (interior shadow + bright opposite sunlit rim)
            let craters: [(dx: CGFloat, dy: CGFloat, r: CGFloat)] = [
                (-74, 34, 34), (-32, 88, 22), (46, 78, 26),
                (-18, -14, 42), (76, 16, 30), (32, -74, 38),
                (-88, -56, 20), (-26, -108, 16), (92, -62, 22),
                (-112, 8, 14), (8, 40, 15), (-54, -22, 12),
                (52, -26, 14), (112, 48, 12), (-4, 122, 14),
            ]
            for cr in craters {
                let cx = center.x + cr.dx
                let cy = center.y + cr.dy
                let crRect = CGRect(x: cx - cr.r, y: cy - cr.r, width: cr.r * 2, height: cr.r * 2)
                c.saveGState()
                c.addEllipse(in: crRect)
                c.clip()
                drawRadialGradient(
                    c,
                    colors: [RGB(0x334155, alpha: 0.45), RGB(0x64748B, alpha: 0.18), RGB(0xF8FAFC, alpha: 0.25)],
                    center: CGPoint(x: cx + cr.r * 0.28, y: cy - cr.r * 0.28),
                    radius: cr.r * 1.45
                )
                c.restoreGState()

                c.saveGState()
                c.addArc(center: CGPoint(x: cx, y: cy), radius: cr.r, startAngle: 1.7, endAngle: 3.8, clockwise: false)
                c.setStrokeColor(RGB(0x334155, alpha: 0.42).cg)
                c.setLineWidth(2.4)
                c.strokePath()
                c.addArc(center: CGPoint(x: cx, y: cy), radius: cr.r, startAngle: -1.3, endAngle: 0.85, clockwise: false)
                c.setStrokeColor(RGB(0xFFFFFF, alpha: 0.46).cg)
                c.setLineWidth(2.2)
                c.strokePath()
                c.restoreGState()
            }

            addSubtleNoise(c, rect: moonRect, opacity: 0.085, seed: 2439)
            c.restoreGState()

            // Luminous silver crescent rim highlight along sunlit limb
            c.saveGState()
            c.addArc(center: center, radius: moonR - 1, startAngle: 1.35, endAngle: 3.45, clockwise: false)
            c.setStrokeColor(RGB(0xFFFFFF, alpha: 0.58).cg)
            c.setLineWidth(3.5)
            c.setLineCap(.round)
            c.strokePath()
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 5. Comet

    private static func renderComet() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let shell = CosmicShell(
            backTop: RGB(0x0E233E),
            backBottom: RGB(0x060D1D),
            frontTop: RGB(0x09162D),
            frontMid: RGB(0x050C1C),
            frontBottom: RGB(0x030610),
            rimColor: RGB(0x67E8F9),
            backGlow: RGB(0x22D3EE, alpha: 0.28),
            noiseSeed: 2441
        )

        drawCosmicShell(ctx, shell: shell, peekColor: RGB(0x38BDF8)) { c in
            drawStarfield(c, rect: frontRect, seed: 2445, count: 130, sparkles: 5, tints: [0xFFFFFF, 0xBAE6FD, 0xA5F3FC])

            let head = CGPoint(x: 684, y: 526)

            // Sweeping dusty outer tail fanning toward bottom-left
            c.saveGState()
            c.setBlendMode(.screen)
            let dustTail = CGMutablePath()
            dustTail.move(to: CGPoint(x: head.x - 14, y: head.y + 38))
            dustTail.addQuadCurve(to: CGPoint(x: 118, y: 248), control: CGPoint(x: 382, y: 454))
            dustTail.addLine(to: CGPoint(x: 196, y: 158))
            dustTail.addQuadCurve(to: CGPoint(x: head.x + 28, y: head.y - 32), control: CGPoint(x: 472, y: 318))
            dustTail.closeSubpath()
            c.addPath(dustTail)
            c.clip()
            drawLinearGradient(
                c,
                colors: [RGB(0xE0F2FE, alpha: 0.56), RGB(0x38BDF8, alpha: 0.28), RGB(0x1D4ED8, alpha: 0.0)],
                start: head,
                end: CGPoint(x: 152, y: 204)
            )
            c.restoreGState()

            // Crisp razor-bright cyan-white plasma tail ribbons
            c.saveGState()
            c.setBlendMode(.screen)
            let streaks: [(end: CGPoint, w: CGFloat, a: CGFloat)] = [
                (CGPoint(x: 154, y: 212), 54, 0.72),
                (CGPoint(x: 206, y: 266), 24, 0.65),
                (CGPoint(x: 178, y: 174), 22, 0.50),
                (CGPoint(x: 254, y: 274), 10, 0.85),
            ]
            for st in streaks {
                let dx = st.end.x - head.x
                let dy = st.end.y - head.y
                let len = max(1, hypot(dx, dy))
                let nx = -dy / len * st.w * 0.5
                let ny = dx / len * st.w * 0.5
                let rib = polygonPath([
                    CGPoint(x: head.x + nx, y: head.y + ny),
                    CGPoint(x: st.end.x + nx * 0.1, y: st.end.y + ny * 0.1),
                    CGPoint(x: st.end.x - nx * 0.1, y: st.end.y - ny * 0.1),
                    CGPoint(x: head.x - nx, y: head.y - ny),
                ])
                c.saveGState()
                c.addPath(rib)
                c.clip()
                drawLinearGradient(
                    c,
                    colors: [RGB(0xFFFFFF, alpha: st.a), RGB(0x22D3EE, alpha: st.a * 0.55), RGB(0x0284C7, alpha: 0.0)],
                    start: head,
                    end: st.end
                )
                c.restoreGState()
            }
            c.restoreGState()

            // Glittering stardust trail motes
            var rng = RNG(seed: 2449)
            for _ in 0..<34 {
                let t = rng.next()
                let bx = head.x + (190 - head.x) * t + rng.range(-56, 56) * t
                let by = head.y + (226 - head.y) * t + rng.range(-56, 56) * t
                let r = rng.range(1.5, 4.4) * (1.0 - t * 0.55)
                c.setFillColor(RGB(rng.next() > 0.3 ? 0xE0F2FE : 0x67E8F9, alpha: (1.0 - t * 0.6) * 0.90).cg)
                c.fillEllipse(in: CGRect(x: bx - r, y: by - r, width: r * 2, height: r * 2))
            }

            // Luminous coma halo + blazing icy nucleus core
            c.saveGState()
            c.setBlendMode(.screen)
            drawRadialGradient(
                c,
                colors: [RGB(0xFFFFFF), RGB(0xA5F3FC, alpha: 0.82), RGB(0x06B6D4, alpha: 0.35), RGB(0x000000, alpha: 0.0)],
                center: head,
                radius: 112
            )
            c.restoreGState()
            c.setFillColor(RGB(0xFFFFFF).cg)
            c.fillEllipse(in: CGRect(x: head.x - 28, y: head.y - 28, width: 56, height: 56))
            drawSparkleStar(c, center: head, radius: 74, color: RGB(0x67E8F9, alpha: 0.92))
        }

        return ctx.makeImage()!
    }

    // MARK: - 6. Singularity (Black Hole)

    private static func renderBlackHole() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let shell = CosmicShell(
            backTop: RGB(0x1C100C),
            backBottom: RGB(0x060406),
            frontTop: RGB(0x080508),
            frontMid: RGB(0x040305),
            frontBottom: RGB(0x020203),
            rimColor: RGB(0xFB923C),
            backGlow: RGB(0xF97316, alpha: 0.25),
            noiseSeed: 2451
        )

        drawCosmicShell(ctx, shell: shell, peekColor: RGB(0xF97316)) { c in
            let center = CGPoint(x: 512, y: 428)
            let holeR: CGFloat = 104
            let tilt: CGFloat = -0.17

            drawStarfield(c, rect: frontRect, seed: 2455, count: 90, sparkles: 3, tints: [0xFFFFFF, 0xFFEDD5, 0xFED7AA])

            // Warm outer relativistic glow halo
            c.saveGState()
            c.setBlendMode(.screen)
            drawRadialGradient(
                c,
                colors: [RGB(0xF59E0B, alpha: 0.62), RGB(0xEA580C, alpha: 0.28), RGB(0x7C2D12, alpha: 0.08), RGB(0x000000, alpha: 0.0)],
                center: center,
                radius: 310
            )
            c.restoreGState()

            // Gravitationally lensed upper light arch bending over the top of the void
            c.saveGState()
            c.translateBy(x: center.x, y: center.y)
            c.rotate(by: tilt)
            c.clip(to: CGRect(x: -300, y: 0, width: 600, height: 220))
            let archBands: [(r: CGFloat, lw: CGFloat, col: RGB)] = [
                (142, 40, RGB(0xC2410C, alpha: 0.50)),
                (128, 24, RGB(0xF97316, alpha: 0.78)),
                (118, 12, RGB(0xFDE047, alpha: 0.90)),
                (111, 5, RGB(0xFFFBEB, alpha: 0.95)),
            ]
            for b in archBands {
                c.addEllipse(in: CGRect(x: -b.r, y: -b.r * 0.92, width: b.r * 2, height: b.r * 1.84))
                c.setStrokeColor(b.col.cg)
                c.setLineWidth(b.lw)
                c.strokePath()
            }
            c.restoreGState()

            // Subtle lower lensed rim glow beneath event horizon
            c.saveGState()
            c.translateBy(x: center.x, y: center.y)
            c.rotate(by: tilt)
            c.clip(to: CGRect(x: -260, y: -180, width: 520, height: 180))
            c.addEllipse(in: CGRect(x: -124, y: -116, width: 248, height: 232))
            c.setStrokeColor(RGB(0xF97316, alpha: 0.58).cg)
            c.setLineWidth(18)
            c.strokePath()
            c.addEllipse(in: CGRect(x: -112, y: -106, width: 224, height: 212))
            c.setStrokeColor(RGB(0xFEF3C7, alpha: 0.72).cg)
            c.setLineWidth(5)
            c.strokePath()
            c.restoreGState()

            // Pitch-black event horizon singularity void
            let holeRect = CGRect(x: center.x - holeR, y: center.y - holeR, width: holeR * 2, height: holeR * 2)
            c.setFillColor(RGB(0x000000).cg)
            c.fillEllipse(in: holeRect)
            // Razor photon ring
            c.addEllipse(in: holeRect)
            c.setStrokeColor(RGB(0xFFF3CE, alpha: 0.92).cg)
            c.setLineWidth(3.0)
            c.strokePath()

            // Blazing tilted front accretion disk sweeping across the equator
            c.saveGState()
            c.translateBy(x: center.x, y: center.y)
            c.rotate(by: tilt)
            c.clip(to: CGRect(x: -390, y: -110, width: 780, height: 120))
            c.setBlendMode(.screen)
            let diskBands: [(rx: CGFloat, ry: CGFloat, lw: CGFloat, col: RGB)] = [
                (308, 62, 34, RGB(0x9A3412, alpha: 0.65)),
                (268, 52, 30, RGB(0xEA580C, alpha: 0.80)),
                (224, 42, 24, RGB(0xF59E0B, alpha: 0.90)),
                (180, 32, 16, RGB(0xFDE047, alpha: 0.95)),
                (142, 24, 9, RGB(0xFFFBEB, alpha: 1.00)),
            ]
            for d in diskBands {
                c.addEllipse(in: CGRect(x: -d.rx, y: -d.ry, width: d.rx * 2, height: d.ry * 2))
                c.setStrokeColor(d.col.cg)
                c.setLineWidth(d.lw)
                c.strokePath()
            }
            // Doppler relativistic bright hotspot on approaching left side
            drawRadialGradient(c, colors: [RGB(0xFFFBEB, alpha: 0.90), RGB(0xF59E0B, alpha: 0.0)], center: CGPoint(x: -162, y: -16), radius: 112)
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 7. Red Planet (Mars)

    private static func renderMars() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let shell = CosmicShell(
            backTop: RGB(0x2D1312),
            backBottom: RGB(0x0E0607),
            frontTop: RGB(0x19090B),
            frontMid: RGB(0x0D0508),
            frontBottom: RGB(0x060305),
            rimColor: RGB(0xF08B64),
            backGlow: RGB(0xD95334, alpha: 0.28),
            noiseSeed: 2461
        )

        drawCosmicShell(ctx, shell: shell, peekColor: RGB(0xE06342)) { c in
            let center = CGPoint(x: 512, y: 428)
            let marsR: CGFloat = 172

            drawRadialGradient(c, colors: [RGB(0xEA6E47, alpha: 0.28), RGB(0x9A2B1C, alpha: 0.08), RGB(0x000000, alpha: 0.0)], center: center, radius: 340)
            drawStarfield(c, rect: frontRect, seed: 2465, count: 105, sparkles: 4, tints: [0xFFFFFF, 0xFFD9C7, 0xE2E8F0])

            // Distant tiny Phobos moon dot upper-right
            c.saveGState()
            c.fillEllipse(in: CGRect(x: 726, y: 580, width: 22, height: 18))
            c.addEllipse(in: CGRect(x: 726, y: 580, width: 22, height: 18))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0xE8D3C2), RGB(0x6B5449)], center: CGPoint(x: 733, y: 593), radius: 22)
            c.restoreGState()

            let marsRect = CGRect(x: center.x - marsR, y: center.y - marsR, width: marsR * 2, height: marsR * 2)
            c.saveGState()
            c.addEllipse(in: marsRect)
            c.clip()

            drawRadialGradient(
                c,
                colors: [RGB(0xF49264), RGB(0xD15633), RGB(0x96301D), RGB(0x3D120E), RGB(0x190707)],
                center: CGPoint(x: center.x - 66, y: center.y + 66),
                radius: marsR * 1.95
            )

            // Darker dusty basalt continent patches & equatorial Valles Marineris scar
            let patches: [(dx: CGFloat, dy: CGFloat, rx: CGFloat, ry: CGFloat, a: CGFloat)] = [
                (-54, -22, 86, 56, 0.34),
                (58, -42, 74, 48, 0.38),
                (-18, 52, 62, 34, 0.24),
                (28, 12, 96, 26, 0.42),
            ]
            for p in patches {
                drawRadialGradient(
                    c,
                    colors: [RGB(0x521912, alpha: p.a), RGB(0x521912, alpha: 0.0)],
                    center: CGPoint(x: center.x + p.dx, y: center.y + p.dy),
                    radius: max(p.rx, p.ry)
                )
            }
            // Rift canyon stroke
            c.saveGState()
            let rift = CGMutablePath()
            rift.move(to: CGPoint(x: center.x - 92, y: center.y - 6))
            rift.addCurve(to: CGPoint(x: center.x + 88, y: center.y - 24), control1: CGPoint(x: center.x - 18, y: center.y + 12), control2: CGPoint(x: center.x + 32, y: center.y - 36))
            c.addPath(rift)
            c.setStrokeColor(RGB(0x47150F, alpha: 0.55).cg)
            c.setLineWidth(14)
            c.setLineCap(.round)
            c.strokePath()
            c.restoreGState()

            // Crisp luminous icy northern polar cap
            c.saveGState()
            drawRadialGradient(
                c,
                colors: [RGB(0xFFF6F2, alpha: 0.96), RGB(0xFCE4DB, alpha: 0.78), RGB(0xF49E7F, alpha: 0.0)],
                center: CGPoint(x: center.x - 14, y: center.y + marsR - 14),
                radius: 78
            )
            c.restoreGState()

            addSubtleNoise(c, rect: marsRect, opacity: 0.08, seed: 2469)
            c.restoreGState()

            // Subtle dusty salmon atmospheric rim glow
            c.saveGState()
            c.addArc(center: center, radius: marsR, startAngle: 1.35, endAngle: 3.45, clockwise: false)
            c.setStrokeColor(RGB(0xFDBA8C, alpha: 0.62).cg)
            c.setLineWidth(4.0)
            c.setLineCap(.round)
            c.strokePath()
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 8. Star Map (Constellation)

    private static func renderConstellation() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let shell = CosmicShell(
            backTop: RGB(0x162C5B),
            backBottom: RGB(0x09142E),
            frontTop: RGB(0x0D1E42),
            frontMid: RGB(0x08132D),
            frontBottom: RGB(0x040917),
            rimColor: RGB(0x7DD3FC),
            backGlow: RGB(0x38BDF8, alpha: 0.25),
            noiseSeed: 2471
        )

        drawCosmicShell(ctx, shell: shell, peekColor: RGB(0x7DD3FC)) { c in
            let center = CGPoint(x: 512, y: 428)
            drawRadialGradient(c, colors: [RGB(0x1E3A8A, alpha: 0.42), RGB(0x000000, alpha: 0.0)], center: center, radius: 380)
            drawStarfield(c, rect: frontRect, seed: 2475, count: 120, sparkles: 2, tints: [0xFFFFFF, 0xBAE6FD, 0xE0F2FE])

            // Delicate celestial astrolabe coordinate rings & ticks
            c.saveGState()
            c.setStrokeColor(RGB(0x93C5FD, alpha: 0.20).cg)
            c.setLineWidth(1.5)
            for r in [120.0 as CGFloat, 206.0 as CGFloat, 272.0 as CGFloat] {
                c.addArc(center: center, radius: r, startAngle: 0, endAngle: .pi * 2, clockwise: false)
                c.strokePath()
            }
            // Crosshair axes
            c.move(to: CGPoint(x: center.x - 290, y: center.y)); c.addLine(to: CGPoint(x: center.x + 290, y: center.y))
            c.move(to: CGPoint(x: center.x, y: center.y - 260)); c.addLine(to: CGPoint(x: center.x, y: center.y + 260))
            c.strokePath()

            // Degree ticks around outer ring
            c.setStrokeColor(RGB(0xFDE68A, alpha: 0.28).cg)
            for i in 0..<48 {
                let a = CGFloat(i) / 48.0 * CGFloat.pi * 2
                let len: CGFloat = i % 4 == 0 ? 12 : 6
                let p0 = CGPoint(x: center.x + cos(a) * (272 - len), y: center.y + sin(a) * (272 - len))
                let p1 = CGPoint(x: center.x + cos(a) * 272, y: center.y + sin(a) * 272)
                c.move(to: p0); c.addLine(to: p1)
            }
            c.strokePath()
            c.restoreGState()

            // Crisp connected constellation star nodes
            let nodes: [(pt: CGPoint, mag: CGFloat)] = [
                (CGPoint(x: 294, y: 518), 16), // 0
                (CGPoint(x: 412, y: 572), 20), // 1
                (CGPoint(x: 528, y: 494), 14), // 2
                (CGPoint(x: 468, y: 418), 24), // 3
                (CGPoint(x: 586, y: 392), 18), // 4
                (CGPoint(x: 698, y: 472), 22), // 5
                (CGPoint(x: 746, y: 356), 14), // 6
                (CGPoint(x: 368, y: 318), 16), // 7
                (CGPoint(x: 534, y: 274), 20), // 8
            ]
            let edges: [(Int, Int)] = [
                (0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (4, 6), (3, 7), (7, 8), (4, 8), (1, 3),
            ]

            c.saveGState()
            c.setLineCap(.round)
            // Soft cyan line halo
            c.setStrokeColor(RGB(0x38BDF8, alpha: 0.32).cg)
            c.setLineWidth(7.5)
            for (i, j) in edges {
                c.move(to: nodes[i].pt); c.addLine(to: nodes[j].pt)
            }
            c.strokePath()
            // Crisp hairline star link
            c.setStrokeColor(RGB(0xE0F2FE, alpha: 0.88).cg)
            c.setLineWidth(2.4)
            for (i, j) in edges {
                c.move(to: nodes[i].pt); c.addLine(to: nodes[j].pt)
            }
            c.strokePath()
            c.restoreGState()

            for n in nodes {
                drawSparkleStar(c, center: n.pt, radius: n.mag * 1.45, color: RGB(0x7DD3FC, alpha: 0.92))
                c.setFillColor(RGB(0xFFFFFF).cg)
                c.fillEllipse(in: CGRect(x: n.pt.x - 5.5, y: n.pt.y - 5.5, width: 11, height: 11))
            }
        }

        return ctx.makeImage()!
    }

    // MARK: - 9. Satellite (Orbit)

    private static func renderOrbit() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let shell = CosmicShell(
            backTop: RGB(0x132A52),
            backBottom: RGB(0x071226),
            frontTop: RGB(0x0A1A38),
            frontMid: RGB(0x050E22),
            frontBottom: RGB(0x030814),
            rimColor: RGB(0x38BDF8),
            backGlow: RGB(0x0EA5E9, alpha: 0.28),
            noiseSeed: 2481
        )

        drawCosmicShell(ctx, shell: shell, peekColor: RGB(0x38BDF8)) { c in
            let center = CGPoint(x: 512, y: 422)
            let globeR: CGFloat = 108

            drawStarfield(c, rect: frontRect, seed: 2485, count: 100, sparkles: 4, tints: [0xFFFFFF, 0xBAE6FD, 0xC7D2FE])
            drawRadialGradient(c, colors: [RGB(0x0EA5E9, alpha: 0.34), RGB(0x1E3A8A, alpha: 0.12), RGB(0x000000, alpha: 0.0)], center: center, radius: 310)

            let orbits: [(rx: CGFloat, ry: CGFloat, angle: CGFloat, col: RGB, lw: CGFloat, dashed: Bool)] = [
                (296, 108, -0.34, RGB(0x38BDF8, alpha: 0.56), 2.5, true),
                (242, 92, 0.38, RGB(0x7DD3FC, alpha: 0.80), 3.0, false),
                (198, 178, -0.18, RGB(0x818CF8, alpha: 0.44), 2.0, true),
            ]

            func drawOrbitHalf(frontHalf: Bool) {
                for o in orbits {
                    c.saveGState()
                    c.translateBy(x: center.x, y: center.y)
                    c.rotate(by: o.angle)
                    c.clip(to: frontHalf ? CGRect(x: -340, y: -220, width: 680, height: 220) : CGRect(x: -340, y: 0, width: 680, height: 220))
                    if o.dashed { c.setLineDash(phase: 0, lengths: [10, 10]) }
                    c.addEllipse(in: CGRect(x: -o.rx, y: -o.ry, width: o.rx * 2, height: o.ry * 2))
                    c.setStrokeColor(o.col.cg)
                    c.setLineWidth(o.lw)
                    c.strokePath()
                    c.restoreGState()
                }
            }

            // Back halves behind globe
            drawOrbitHalf(frontHalf: false)

            // Central dark sapphire planet globe with crisp glowing atmospheric cyan rim
            let globeRect = CGRect(x: center.x - globeR, y: center.y - globeR, width: globeR * 2, height: globeR * 2)
            c.saveGState()
            drawRadialGradient(c, colors: [RGB(0x38BDF8, alpha: 0.48), RGB(0x38BDF8, alpha: 0.0)], center: center, radius: globeR * 1.4)
            c.addEllipse(in: globeRect)
            c.clip()
            drawRadialGradient(
                c,
                colors: [RGB(0x38BDF8), RGB(0x1D4ED8), RGB(0x0F172A), RGB(0x040712)],
                center: CGPoint(x: center.x - 42, y: center.y + 46),
                radius: globeR * 1.7
            )
            // Soft stylized ocean/cloud swirl bands
            c.setStrokeColor(RGB(0xE0F2FE, alpha: 0.25).cg)
            c.setLineWidth(14)
            c.setLineCap(.round)
            c.move(to: CGPoint(x: center.x - 84, y: center.y + 22))
            c.addQuadCurve(to: CGPoint(x: center.x + 62, y: center.y + 44), control: CGPoint(x: center.x - 10, y: center.y + 62))
            c.move(to: CGPoint(x: center.x - 44, y: center.y - 38))
            c.addQuadCurve(to: CGPoint(x: center.x + 86, y: center.y - 16), control: CGPoint(x: center.x + 22, y: center.y - 54))
            c.strokePath()
            c.restoreGState()

            c.saveGState()
            c.addArc(center: center, radius: globeR, startAngle: 1.15, endAngle: 3.65, clockwise: false)
            c.setStrokeColor(RGB(0xBAE6FD, alpha: 0.85).cg)
            c.setLineWidth(4.0)
            c.strokePath()
            c.restoreGState()

            // Front orbital arcs
            drawOrbitHalf(frontHalf: true)

            // Hero orbiting satellite capsule with tiny solar wing panels
            let satX = center.x + 188
            let satY = center.y + 18
            c.saveGState()
            c.translateBy(x: satX, y: satY)
            c.rotate(by: 0.36)
            // Solar wings
            c.setFillColor(RGB(0x0EA5E9).cg)
            let leftWing = CGPath(roundedRect: CGRect(x: -44, y: -8, width: 28, height: 16), cornerWidth: 3, cornerHeight: 3, transform: nil)
            let rightWing = CGPath(roundedRect: CGRect(x: 16, y: -8, width: 28, height: 16), cornerWidth: 3, cornerHeight: 3, transform: nil)
            c.addPath(leftWing); c.fillPath()
            c.addPath(rightWing); c.fillPath()
            c.setStrokeColor(RGB(0xE0F2FE, alpha: 0.65).cg)
            c.setLineWidth(1.5)
            c.addPath(leftWing); c.strokePath()
            c.addPath(rightWing); c.strokePath()
            // Capsule core
            c.setShadow(offset: .zero, blur: 12, color: RGB(0x7DD3FC, alpha: 0.90).cg)
            c.setFillColor(RGB(0xF8FAFC).cg)
            c.addPath(CGPath(roundedRect: CGRect(x: -11, y: -13, width: 22, height: 26), cornerWidth: 6, cornerHeight: 6, transform: nil))
            c.fillPath()
            c.restoreGState()

            // Secondary glowing capsule beacon dot on outer dashed ring
            let b1 = CGPoint(x: center.x - 248, y: center.y + 34)
            drawSparkleStar(c, center: b1, radius: 18, color: RGB(0xFDE68A, alpha: 0.92))
            c.setFillColor(RGB(0xFFFFFF).cg)
            c.fillEllipse(in: CGRect(x: b1.x - 6, y: b1.y - 6, width: 12, height: 12))

            let b2 = CGPoint(x: center.x + 84, y: center.y - 146)
            drawRadialGradient(c, colors: [RGB(0xA5B4FC, alpha: 0.90), RGB(0x6366F1, alpha: 0.0)], center: b2, radius: 22)
            c.setFillColor(RGB(0xFFFFFF).cg)
            c.fillEllipse(in: CGRect(x: b2.x - 5.5, y: b2.y - 5.5, width: 11, height: 11))
        }

        return ctx.makeImage()!
    }

    // MARK: - 10. Supernova

    private static func renderSupernova() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let shell = CosmicShell(
            backTop: RGB(0x1D1538),
            backBottom: RGB(0x090616),
            frontTop: RGB(0x0D0A22),
            frontMid: RGB(0x070514),
            frontBottom: RGB(0x03020B),
            rimColor: RGB(0x67E8F9),
            backGlow: RGB(0xFDE047, alpha: 0.25),
            noiseSeed: 2491
        )

        drawCosmicShell(ctx, shell: shell, peekColor: RGB(0x38BDF8)) { c in
            let center = CGPoint(x: 512, y: 428)
            drawStarfield(c, rect: frontRect, seed: 2495, count: 110, sparkles: 3, tints: [0xFFFFFF, 0xBAE6FD, 0xFEF08A])

            // Additive shockwave shells & radiant golden-cyan starburst
            c.saveGState()
            c.setBlendMode(.screen)

            // Outer shockwave rings
            drawRadialGradient(c, colors: [RGB(0x38BDF8, alpha: 0.45), RGB(0x8B5CF6, alpha: 0.25), RGB(0x000000, alpha: 0.0)], center: center, radius: 340)
            c.addArc(center: center, radius: 224, startAngle: 0, endAngle: .pi * 2, clockwise: false)
            c.setStrokeColor(RGB(0x22D3EE, alpha: 0.34).cg)
            c.setLineWidth(14)
            c.strokePath()
            c.addArc(center: center, radius: 162, startAngle: 0, endAngle: .pi * 2, clockwise: false)
            c.setStrokeColor(RGB(0xFBBF24, alpha: 0.38).cg)
            c.setLineWidth(10)
            c.strokePath()

            // Fanning tapered golden & cyan burst rays
            var rng = RNG(seed: 2497)
            let rayCount = 24
            for i in 0..<rayCount {
                let a = CGFloat(i) / CGFloat(rayCount) * CGFloat.pi * 2 + rng.range(-0.04, 0.04)
                let len = i % 2 == 0 ? rng.range(235, 315) : rng.range(140, 210)
                let halfW = i % 2 == 0 ? 0.055 : 0.036
                let wedge = polygonPath([
                    center,
                    CGPoint(x: center.x + cos(a - halfW) * len, y: center.y + sin(a - halfW) * len),
                    CGPoint(x: center.x + cos(a + halfW) * len, y: center.y + sin(a + halfW) * len),
                ])
                c.saveGState()
                c.addPath(wedge)
                c.clip()
                let isGold = i % 2 == 0
                drawLinearGradient(
                    c,
                    colors: [
                        RGB(0xFFFFFF, alpha: 0.85),
                        RGB(isGold ? 0xFDE047 : 0x22D3EE, alpha: 0.65),
                        RGB(isGold ? 0xF97316 : 0x38BDF8, alpha: 0.0),
                    ],
                    start: center,
                    end: CGPoint(x: center.x + cos(a) * len, y: center.y + sin(a) * len)
                )
                c.restoreGState()
            }

            // Intense cross-shaped diffraction spikes
            let hSpike = polygonPath([
                CGPoint(x: center.x - 320, y: center.y),
                CGPoint(x: center.x, y: center.y + 18),
                CGPoint(x: center.x + 320, y: center.y),
                CGPoint(x: center.x, y: center.y - 18),
            ])
            let vSpike = polygonPath([
                CGPoint(x: center.x, y: center.y - 252),
                CGPoint(x: center.x + 18, y: center.y),
                CGPoint(x: center.x, y: center.y + 252),
                CGPoint(x: center.x - 18, y: center.y),
            ])
            c.addPath(hSpike); c.setFillColor(RGB(0xE0F2FE, alpha: 0.90).cg); c.fillPath()
            c.addPath(vSpike); c.setFillColor(RGB(0xFEF3C7, alpha: 0.90).cg); c.fillPath()

            // Radiant golden-cyan heart bloom
            drawRadialGradient(
                c,
                colors: [RGB(0xFFFFFF), RGB(0xFEF08A, alpha: 0.96), RGB(0xF59E0B, alpha: 0.68), RGB(0x22D3EE, alpha: 0.30), RGB(0x000000, alpha: 0.0)],
                center: center,
                radius: 148
            )
            c.restoreGState()

            // Glowing ejecta embers radiating outward
            for _ in 0..<28 {
                let ang = rng.range(0, CGFloat.pi * 2)
                let dist = rng.range(110, 275)
                let ex = center.x + cos(ang) * dist
                let ey = center.y + sin(ang) * dist
                let r = rng.range(2.0, 4.8)
                c.setFillColor(RGB(rng.next() > 0.45 ? 0xFEF08A : 0x67E8F9, alpha: rng.range(0.65, 0.95)).cg)
                c.fillEllipse(in: CGRect(x: ex - r, y: ey - r, width: r * 2, height: r * 2))
            }
        }

        return ctx.makeImage()!
    }
}
