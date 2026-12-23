import AppKit
import CoreGraphics
import Foundation

enum ArmoredTechPack {
    private static let packID = "pack-armored-tech"
    private static let categoryName = "Armored Tech"

    private struct IconDef {
        let id: String
        let name: String
        let render: () -> CGImage
    }

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let defs: [IconDef] = [
            IconDef(id: "armor-crimson", name: "Crimson Alloy", render: renderCrimsonAlloy),
            IconDef(id: "armor-tri-core", name: "Tri Core", render: renderTriCore),
            IconDef(id: "armor-stealth", name: "Stealth Carbon", render: renderStealthCarbon),
            IconDef(id: "armor-titanium", name: "Titanium Mark", render: renderTitaniumMark),
            IconDef(id: "armor-gold", name: "Solar Gold", render: renderSolarGold),
            IconDef(id: "armor-cobalt", name: "Cobalt Armor", render: renderCobaltArmor),
            IconDef(id: "armor-nano", name: "Nano Weave", render: renderNanoWeave),
            IconDef(id: "armor-copper", name: "Prototype Copper", render: renderPrototypeCopper),
            IconDef(id: "armor-hud", name: "Tactical HUD", render: renderTacticalHUD),
            IconDef(id: "armor-plasma", name: "Plasma Core", render: renderPlasmaCore),
        ]

        let iconDir = resourcesDir.appendingPathComponent("IconPacks/ArmoredTech")
        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for def in defs {
            let img = def.render()
            let fileURL = iconDir.appendingPathComponent("\(def.id).png")
            try savePNG(img, to: fileURL)

            specs.append(IconSpec(
                id: def.id,
                name: def.name,
                category: categoryName,
                packID: packID,
                imagePath: "IconPacks/ArmoredTech/\(def.id).png",
                isPaid: true
            ))
            rendered.append((def.id, img))
            byID[def.id] = img
        }

        let coverImages = [byID["armor-titanium"], byID["armor-hud"], byID["armor-crimson"]].compactMap { $0 }
        let cover = renderArmoredCover(images: coverImages)
        try savePNG(cover, to: coversDir.appendingPathComponent("armored-tech-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: categoryName,
            description: "Ten precision-machined armor folders featuring brushed alloy plating, carbon weaves, and luminous energy cores.",
            coverImagePath: "IconPacks/Covers/armored-tech-cover.png",
            isPaid: true,
            sortOrder: 6
        )

        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Shared Geometry & Machining Primitives

    private static let frontRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: folderFrontTop - folderBottom
    )
    private static let fullFolderRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: tabTopY - folderBottom
    )
    private static let coreCenter = CGPoint(x: 512, y: 432)

    private static func polygonPath(_ points: [CGPoint], close: Bool = true) -> CGPath {
        let p = CGMutablePath()
        guard let first = points.first else { return p }
        p.move(to: first)
        for pt in points.dropFirst() {
            p.addLine(to: pt)
        }
        if close { p.closeSubpath() }
        return p
    }

    private static func roundedPolygonPath(_ points: [CGPoint], radius: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let count = points.count
        guard count >= 3 else { return polygonPath(points) }
        let firstMid = CGPoint(
            x: (points[count - 1].x + points[0].x) * 0.5,
            y: (points[count - 1].y + points[0].y) * 0.5
        )
        p.move(to: firstMid)
        for i in 0..<count {
            let curr = points[i]
            let next = points[(i + 1) % count]
            p.addArc(tangent1End: curr, tangent2End: next, radius: radius)
        }
        p.closeSubpath()
        return p
    }

    private static func drawBrushedMetal(
        _ ctx: CGContext,
        rect: CGRect,
        opacity: CGFloat = 0.085,
        seed: UInt64 = 101,
        horizontal: Bool = true,
        streakCount: Int = 260
    ) {
        ctx.saveGState()
        var s = seed &+ 0x9E3779B97F4A7C15
        func nextUnit() -> CGFloat {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat((s >> 40) & 0xFFFFFF) / CGFloat(0x1000000)
        }

        for _ in 0..<streakCount {
            let isBright = nextUnit() > 0.48
            let alpha = opacity * (0.28 + nextUnit() * 0.92)
            let lineW = 0.6 + nextUnit() * 1.9
            ctx.setStrokeColor(RGB(isBright ? 0xFFFFFF : 0x000000, alpha: alpha).cg)
            ctx.setLineWidth(lineW)
            if horizontal {
                let y = rect.minY + nextUnit() * rect.height
                let len = rect.width * (0.25 + nextUnit() * 0.78)
                let x0 = rect.minX + nextUnit() * (rect.width - len * 0.4) - len * 0.2
                ctx.move(to: CGPoint(x: x0, y: y))
                ctx.addLine(to: CGPoint(x: x0 + len, y: y))
            } else {
                let x = rect.minX + nextUnit() * rect.width
                let len = rect.height * (0.25 + nextUnit() * 0.78)
                let y0 = rect.minY + nextUnit() * (rect.height - len * 0.4) - len * 0.2
                ctx.move(to: CGPoint(x: x, y: y0))
                ctx.addLine(to: CGPoint(x: x, y: y0 + len))
            }
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawHexGridTexture(
        _ ctx: CGContext,
        rect: CGRect,
        radius: CGFloat = 15,
        strokeColor: RGB,
        lineWidth: CGFloat = 1.2,
        fillHighlight: RGB? = nil,
        seed: UInt64 = 77
    ) {
        ctx.saveGState()
        let dx = radius * 1.5
        let dy = radius * sqrt(3.0)
        var s = seed &+ 0x517CC1B727220A95

        var col = -1
        var x = rect.minX - radius
        while x < rect.maxX + radius {
            let yOffset: CGFloat = (abs(col) % 2 == 1) ? dy * 0.5 : 0
            var y = rect.minY - dy + yOffset
            while y < rect.maxY + dy {
                let hex = CGMutablePath()
                for i in 0..<6 {
                    let angle = CGFloat(i) * (CGFloat.pi / 3.0)
                    let pt = CGPoint(x: x + cos(angle) * (radius - 1.1), y: y + sin(angle) * (radius - 1.1))
                    if i == 0 { hex.move(to: pt) } else { hex.addLine(to: pt) }
                }
                hex.closeSubpath()

                if let hi = fillHighlight {
                    s = s &* 6364136223846793005 &+ 1442695040888963407
                    let tone = CGFloat((s >> 52) & 0xFF) / 255.0
                    let fillAlpha = hi.a * (0.25 + tone * 0.75)
                    ctx.addPath(hex)
                    ctx.setFillColor(RGB(r: hi.r, g: hi.g, b: hi.b, a: fillAlpha).cg)
                    ctx.fillPath()
                }

                ctx.addPath(hex)
                ctx.setStrokeColor(strokeColor.cg)
                ctx.setLineWidth(lineWidth)
                ctx.strokePath()

                y += dy
            }
            x += dx
            col += 1
        }
        ctx.restoreGState()
    }

    private static func drawDiagonalSheen(
        _ ctx: CGContext,
        rect: CGRect,
        alpha: CGFloat = 0.14,
        tint: RGB = RGB(0xFFFFFF),
        bandWidth: CGFloat = 170
    ) {
        ctx.saveGState()
        let xMid = rect.midX - 110
        let sheen = polygonPath([
            CGPoint(x: xMid - bandWidth * 0.6, y: rect.minY - 20),
            CGPoint(x: xMid + bandWidth * 0.4, y: rect.minY - 20),
            CGPoint(x: xMid + bandWidth * 1.4, y: rect.maxY + 20),
            CGPoint(x: xMid + bandWidth * 0.25, y: rect.maxY + 20),
        ])
        ctx.addPath(sheen)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [tint.alpha(0.0), tint.alpha(alpha), tint.alpha(0.0)],
            start: CGPoint(x: xMid - bandWidth * 0.2, y: rect.midY),
            end: CGPoint(x: xMid + bandWidth * 0.9, y: rect.midY)
        )
        ctx.restoreGState()
    }

    private static func drawChamferedPanel(
        _ ctx: CGContext,
        path: CGPath,
        colors: [RGB],
        start: CGPoint,
        end: CGPoint,
        highlightColor: RGB = RGB(0xFFFFFF, alpha: 0.42),
        shadowColor: RGB = RGB(0x000000, alpha: 0.58),
        seamWidth: CGFloat = 3.2,
        brushOpacity: CGFloat = 0.06,
        brushSeed: UInt64 = 211,
        castShadow: Bool = true
    ) {
        if castShadow {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 11, color: RGB(0x000000, alpha: 0.42).cg)
            ctx.addPath(path)
            ctx.setFillColor(RGB(0x000000, alpha: 0.9).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        let bounds = path.boundingBoxOfPath
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(ctx, colors: colors, start: start, end: end)
        if brushOpacity > 0 {
            drawBrushedMetal(ctx, rect: bounds, opacity: brushOpacity, seed: brushSeed, horizontal: true, streakCount: 95)
        }
        // Upper chamfer catchlight & lower edge shadow
        ctx.setStrokeColor(highlightColor.cg)
        ctx.setLineWidth(seamWidth * 2.1)
        ctx.translateBy(x: 0, y: -2.0)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        ctx.setStrokeColor(shadowColor.cg)
        ctx.setLineWidth(seamWidth * 1.9)
        ctx.translateBy(x: 0, y: 2.2)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()

        // Crisp recessed outer seam groove
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(shadowColor.alpha(min(1.0, shadowColor.a * 1.15)).cg)
        ctx.setLineWidth(seamWidth)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawPanelSeam(
        _ ctx: CGContext,
        points: [CGPoint],
        width: CGFloat = 3.2,
        grooveAlpha: CGFloat = 0.68,
        bevelAlpha: CGFloat = 0.28,
        glowColor: RGB? = nil
    ) {
        guard points.count >= 2 else { return }
        let line = polygonPath(points, close: false)

        if let glow = glowColor {
            ctx.saveGState()
            ctx.addPath(line)
            ctx.setShadow(offset: .zero, blur: width * 3.5, color: glow.alpha(0.75).cg)
            ctx.setStrokeColor(glow.alpha(0.55).cg)
            ctx.setLineWidth(width * 1.8)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Specular catchlight offset
        ctx.saveGState()
        ctx.translateBy(x: 0, y: -1.8)
        ctx.addPath(line)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: bevelAlpha).cg)
        ctx.setLineWidth(width * 0.65)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Deep engraved groove
        ctx.saveGState()
        ctx.addPath(line)
        ctx.setStrokeColor(RGB(0x000000, alpha: grooveAlpha).cg)
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()

        if let glow = glowColor {
            ctx.saveGState()
            ctx.addPath(line)
            ctx.setStrokeColor(glow.cg)
            ctx.setLineWidth(max(1.4, width * 0.52))
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    private static func drawHexBolt(
        _ ctx: CGContext,
        center: CGPoint,
        radius: CGFloat = 11.5,
        metalColor: UInt32 = 0x9CA6B4,
        rotation: CGFloat = 0.0
    ) {
        let base = RGB(metalColor)
        let wellR = radius * 1.28
        let wellRect = CGRect(x: center.x - wellR, y: center.y - wellR, width: wellR * 2, height: wellR * 2)

        // Countersunk circular recess
        ctx.saveGState()
        ctx.addEllipse(in: wellRect)
        ctx.setFillColor(RGB(0x000000, alpha: 0.58).cg)
        ctx.fillPath()
        ctx.addEllipse(in: wellRect)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.22).cg)
        ctx.setLineWidth(1.3)
        ctx.strokePath()
        ctx.restoreGState()

        // Hexagonal machined head
        let hex = CGMutablePath()
        for i in 0..<6 {
            let angle = rotation + CGFloat(i) * (CGFloat.pi / 3.0)
            let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            if i == 0 { hex.move(to: pt) } else { hex.addLine(to: pt) }
        }
        hex.closeSubpath()

        ctx.saveGState()
        ctx.addPath(hex)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [base.blended(with: RGB(0xFFFFFF), amount: 0.56), base, base.blended(with: RGB(0x000000), amount: 0.45)],
            center: CGPoint(x: center.x - radius * 0.3, y: center.y + radius * 0.32),
            radius: radius * 1.55
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(hex)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.28).cg)
        ctx.setLineWidth(1.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Inner hex wrench socket
        let innerR = radius * 0.46
        let inner = CGMutablePath()
        for i in 0..<6 {
            let angle = rotation + CGFloat(i) * (CGFloat.pi / 3.0)
            let pt = CGPoint(x: center.x + cos(angle) * innerR, y: center.y + sin(angle) * innerR)
            if i == 0 { inner.move(to: pt) } else { inner.addLine(to: pt) }
        }
        inner.closeSubpath()
        ctx.saveGState()
        ctx.addPath(inner)
        ctx.setFillColor(RGB(0x000000, alpha: 0.56).cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawEnergyGlow(
        _ ctx: CGContext,
        center: CGPoint,
        radius: CGFloat,
        coreColor: RGB,
        midColor: RGB,
        outerColor: RGB,
        intensity: CGFloat = 1.0
    ) {
        ctx.saveGState()
        ctx.setBlendMode(.screen)
        drawRadialGradient(
            ctx,
            colors: [
                outerColor.alpha(0.55 * intensity),
                outerColor.alpha(0.20 * intensity),
                outerColor.alpha(0.0),
            ],
            center: center,
            radius: radius * 1.95
        )
        drawRadialGradient(
            ctx,
            colors: [
                coreColor.alpha(0.95 * intensity),
                midColor.alpha(0.75 * intensity),
                outerColor.alpha(0.0),
            ],
            center: center,
            radius: radius
        )
        ctx.restoreGState()
    }

    private static func drawSegmentedRing(
        _ ctx: CGContext,
        center: CGPoint,
        radius: CGFloat,
        thickness: CGFloat,
        segments: Int,
        gapAngle: CGFloat,
        rotation: CGFloat = 0,
        color: RGB,
        glowColor: RGB? = nil,
        glowBlur: CGFloat = 14
    ) {
        let step = (CGFloat.pi * 2.0) / CGFloat(segments)
        let span = max(0.02, step - gapAngle)

        if let glow = glowColor {
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: glowBlur, color: glow.cg)
            ctx.setStrokeColor(glow.alpha(0.85).cg)
            ctx.setLineWidth(thickness + 2.5)
            ctx.setLineCap(.butt)
            for i in 0..<segments {
                let start = rotation + CGFloat(i) * step + gapAngle * 0.5
                ctx.addArc(center: center, radius: radius, startAngle: start, endAngle: start + span, clockwise: false)
                ctx.strokePath()
            }
            ctx.restoreGState()
        }

        ctx.saveGState()
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(thickness)
        ctx.setLineCap(.butt)
        for i in 0..<segments {
            let start = rotation + CGFloat(i) * step + gapAngle * 0.5
            ctx.addArc(center: center, radius: radius, startAngle: start, endAngle: start + span, clockwise: false)
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawSlottedVents(
        _ ctx: CGContext,
        rect: CGRect,
        count: Int,
        slant: CGFloat,
        darkFill: RGB,
        glowColor: RGB?,
        borderHighlight: RGB
    ) {
        let gap: CGFloat = 10
        let totalHeight = rect.height - CGFloat(count - 1) * gap
        let slotH = max(8, totalHeight / CGFloat(count))
        for i in 0..<count {
            let y0 = rect.minY + CGFloat(i) * (slotH + gap)
            let slot = roundedPolygonPath([
                CGPoint(x: rect.minX + slant, y: y0),
                CGPoint(x: rect.maxX + slant, y: y0),
                CGPoint(x: rect.maxX, y: y0 + slotH),
                CGPoint(x: rect.minX, y: y0 + slotH),
            ], radius: 4)

            if let glow = glowColor {
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 16, color: glow.alpha(0.75).cg)
                ctx.addPath(slot)
                ctx.setFillColor(darkFill.cg)
                ctx.fillPath()
                ctx.restoreGState()
            }

            ctx.saveGState()
            ctx.addPath(slot)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: glowColor != nil
                    ? [glowColor!.blended(with: RGB(0xFFFFFF), amount: 0.48), glowColor!, darkFill]
                    : [darkFill.blended(with: RGB(0x000000), amount: 0.55), darkFill],
                start: CGPoint(x: rect.midX, y: y0),
                end: CGPoint(x: rect.midX, y: y0 + slotH)
            )
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(slot)
            ctx.setStrokeColor(borderHighlight.cg)
            ctx.setLineWidth(1.6)
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    private static func drawFolderBackAndInsert(
        _ ctx: CGContext,
        backTop: RGB,
        backBottom: RGB,
        tabAccent: RGB? = nil,
        insertColor: RGB? = nil,
        insertEdgeColor: RGB? = nil,
        brushSeed: UInt64 = 17,
        carbonOverlay: Bool = false
    ) {
        drawAmbientFolderShadow(ctx)

        let back = folderBackPath()
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [backTop, backBottom],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        drawBrushedMetal(ctx, rect: fullFolderRect, opacity: 0.06, seed: brushSeed, horizontal: true, streakCount: 160)
        if carbonOverlay {
            drawCarbonWeave(ctx, rect: fullFolderRect, cellSize: 12, opacity: 0.30)
        }
        // Subtle machined groove across tab base
        drawPanelSeam(ctx, points: [
            CGPoint(x: folderLeft + 26, y: folderBackTop - 16),
            CGPoint(x: tabEndTopX + 26, y: folderBackTop - 16),
        ], width: 2.5, grooveAlpha: 0.45, bevelAlpha: 0.22)

        if let accent = tabAccent {
            let strip = CGRect(x: folderLeft + 34, y: tabTopY - 26, width: tabEndTopX - folderLeft - 68, height: 8)
            let stripPath = CGPath(roundedRect: strip, cornerWidth: 4, cornerHeight: 4, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 8, color: accent.alpha(0.55).cg)
            ctx.addPath(stripPath)
            ctx.setFillColor(accent.cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
        addSubtleNoise(ctx, rect: fullFolderRect, opacity: 0.04, seed: brushSeed &+ 3)
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: 0.26)

        if let sheet = insertColor {
            let plateRect = CGRect(x: 124, y: 650, width: 776, height: 106)
            let platePath = CGPath(roundedRect: plateRect, cornerWidth: 20, cornerHeight: 20, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 10, color: RGB(0x000000, alpha: 0.36).cg)
            ctx.addPath(platePath)
            ctx.setFillColor(sheet.cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(platePath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [sheet.blended(with: RGB(0xFFFFFF), amount: 0.22), sheet.blended(with: RGB(0x000000), amount: 0.25)],
                start: CGPoint(x: plateRect.midX, y: plateRect.maxY),
                end: CGPoint(x: plateRect.midX, y: plateRect.minY)
            )
            if let edge = insertEdgeColor {
                ctx.setFillColor(edge.cg)
                ctx.fill(CGRect(x: plateRect.minX, y: plateRect.maxY - 6, width: plateRect.width, height: 6))
            }
            ctx.restoreGState()
        }
    }

    private static func drawFrontBase(
        _ ctx: CGContext,
        colors: [RGB],
        locations: [CGFloat]? = nil,
        brushOpacity: CGFloat = 0.08,
        seed: UInt64 = 33,
        drawContent: (CGContext, CGPath) -> Void
    ) {
        let front = folderFrontPath()
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: colors,
            locations: locations,
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        if brushOpacity > 0 {
            drawBrushedMetal(ctx, rect: frontRect, opacity: brushOpacity, seed: seed, horizontal: true, streakCount: 250)
        }
        drawContent(ctx, front)
        addSubtleNoise(ctx, rect: frontRect, opacity: 0.045, seed: seed &+ 19)
        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.38, borderAlpha: 0.20)
    }

    // MARK: - 1. Crimson Alloy

    private static func renderCrimsonAlloy() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawFolderBackAndInsert(
            ctx,
            backTop: RGB(0x700F16),
            backBottom: RGB(0x3D060A),
            tabAccent: RGB(0xE8BA54),
            insertColor: RGB(0xC9983A),
            insertEdgeColor: RGB(0xFFE08C),
            brushSeed: 1001
        )

        drawFrontBase(
            ctx,
            colors: [RGB(0xB41A23), RGB(0x7F0D14), RGB(0x460509)],
            locations: [0.0, 0.56, 1.0],
            brushOpacity: 0.075,
            seed: 1011
        ) { c, _ in
            // Brushed gold side cheek armor plates
            let leftCheek = polygonPath([
                CGPoint(x: 74, y: 632),
                CGPoint(x: 248, y: 556),
                CGPoint(x: 298, y: 400),
                CGPoint(x: 252, y: 246),
                CGPoint(x: 74, y: 186),
            ])
            let rightCheek = polygonPath([
                CGPoint(x: 950, y: 632),
                CGPoint(x: 776, y: 556),
                CGPoint(x: 726, y: 400),
                CGPoint(x: 772, y: 246),
                CGPoint(x: 950, y: 186),
            ])
            let goldPalette = [RGB(0xF6D276), RGB(0xC4902D), RGB(0x7F5410)]
            drawChamferedPanel(c, path: leftCheek, colors: goldPalette, start: CGPoint(x: 74, y: 620), end: CGPoint(x: 298, y: 200), highlightColor: RGB(0xFFF3C4, alpha: 0.55), brushSeed: 102)
            drawChamferedPanel(c, path: rightCheek, colors: goldPalette, start: CGPoint(x: 950, y: 620), end: CGPoint(x: 726, y: 200), highlightColor: RGB(0xFFF3C4, alpha: 0.55), brushSeed: 103)

            // Upper crimson brow plate
            let brow = polygonPath([
                CGPoint(x: 196, y: 716),
                CGPoint(x: 828, y: 716),
                CGPoint(x: 760, y: 618),
                CGPoint(x: 616, y: 618),
                CGPoint(x: 564, y: 644),
                CGPoint(x: 460, y: 644),
                CGPoint(x: 408, y: 618),
                CGPoint(x: 264, y: 618),
            ])
            drawChamferedPanel(c, path: brow, colors: [RGB(0xCF222C), RGB(0x8E1018)], start: CGPoint(x: 512, y: 716), end: CGPoint(x: 512, y: 618), brushSeed: 104)

            // Lower chin bumper plate
            let chin = polygonPath([
                CGPoint(x: 262, y: 148),
                CGPoint(x: 762, y: 148),
                CGPoint(x: 718, y: 238),
                CGPoint(x: 604, y: 238),
                CGPoint(x: 566, y: 214),
                CGPoint(x: 458, y: 214),
                CGPoint(x: 420, y: 238),
                CGPoint(x: 306, y: 238),
            ])
            drawChamferedPanel(c, path: chin, colors: [RGB(0x5B080E), RGB(0x310306)], start: CGPoint(x: 512, y: 240), end: CGPoint(x: 512, y: 148), brushSeed: 105)

            // Side seam detail lines
            drawPanelSeam(c, points: [CGPoint(x: 118, y: 546), CGPoint(x: 216, y: 500), CGPoint(x: 248, y: 398)], width: 2.8)
            drawPanelSeam(c, points: [CGPoint(x: 906, y: 546), CGPoint(x: 808, y: 500), CGPoint(x: 776, y: 398)], width: 2.8)

            // Cooling vents on chin
            for i in -2...2 {
                let vx = 512 + CGFloat(i) * 28 - 4
                let vent = CGPath(roundedRect: CGRect(x: vx, y: 168, width: 8, height: 32), cornerWidth: 3, cornerHeight: 3, transform: nil)
                c.addPath(vent)
                c.setFillColor(RGB(0x1B0204, alpha: 0.78).cg)
                c.fillPath()
            }

            // Gold hex bolts
            drawHexBolt(c, center: CGPoint(x: 142, y: 268), radius: 11, metalColor: 0xD9A844)
            drawHexBolt(c, center: CGPoint(x: 882, y: 268), radius: 11, metalColor: 0xD9A844)
            drawHexBolt(c, center: CGPoint(x: 344, y: 192), radius: 10, metalColor: 0xD9A844)
            drawHexBolt(c, center: CGPoint(x: 680, y: 192), radius: 10, metalColor: 0xD9A844)

            drawDiagonalSheen(c, rect: frontRect, alpha: 0.12, tint: RGB(0xFFEBD0), bandWidth: 180)

            // Glowing ice-cyan circular core reactor
            let ctr = CGPoint(x: 512, y: 438)
            drawEnergyGlow(c, center: ctr, radius: 158, coreColor: RGB(0xFFFFFF), midColor: RGB(0x98EEFF), outerColor: RGB(0x28C4FF), intensity: 0.90)

            // Recessed gunmetal housing bezel
            c.saveGState()
            c.addEllipse(in: CGRect(x: ctr.x - 134, y: ctr.y - 134, width: 268, height: 268))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0x6D7684), RGB(0x2C313A), RGB(0x13161B)], center: CGPoint(x: ctr.x - 24, y: ctr.y + 30), radius: 165)
            c.restoreGState()
            c.saveGState()
            c.addEllipse(in: CGRect(x: ctr.x - 134, y: ctr.y - 134, width: 268, height: 268))
            c.setStrokeColor(RGB(0xF6D276, alpha: 0.55).cg)
            c.setLineWidth(4.0)
            c.strokePath()
            c.restoreGState()

            // Dark interior cavity
            c.addEllipse(in: CGRect(x: ctr.x - 110, y: ctr.y - 110, width: 220, height: 220))
            c.setFillColor(RGB(0x0B1520).cg)
            c.fillPath()

            // Segmented ice-cyan coil ring
            drawSegmentedRing(c, center: ctr, radius: 88, thickness: 24, segments: 10, gapAngle: 0.13, rotation: 0.15, color: RGB(0xDDF9FF), glowColor: RGB(0x36CCFF), glowBlur: 18)
            drawSegmentedRing(c, center: ctr, radius: 88, thickness: 24, segments: 10, gapAngle: 0.50, rotation: 0.15, color: RGB(0x1C2836, alpha: 0.72), glowColor: nil)

            // Crisp bright inner ring + blazing center
            c.saveGState()
            c.setShadow(offset: .zero, blur: 18, color: RGB(0x70E8FF).cg)
            c.addEllipse(in: CGRect(x: ctr.x - 56, y: ctr.y - 56, width: 112, height: 112))
            c.setStrokeColor(RGB(0xE8FCFF).cg)
            c.setLineWidth(10)
            c.strokePath()
            c.restoreGState()

            c.saveGState()
            c.addEllipse(in: CGRect(x: ctr.x - 46, y: ctr.y - 46, width: 92, height: 92))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0xFFFFFF), RGB(0xC2F5FF), RGB(0x4AD4FF)], center: ctr, radius: 48)
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 2. Tri Core

    private static func renderTriCore() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawFolderBackAndInsert(
            ctx,
            backTop: RGB(0x5B0B17),
            backBottom: RGB(0x2D040B),
            tabAccent: RGB(0xE3B656),
            insertColor: RGB(0x34292B),
            insertEdgeColor: RGB(0xCFA042),
            brushSeed: 2001
        )

        drawFrontBase(
            ctx,
            colors: [RGB(0x8D1224), RGB(0x560915), RGB(0x2D030A)],
            locations: [0.0, 0.52, 1.0],
            brushOpacity: 0.08,
            seed: 2011
        ) { c, _ in
            // Central dark recessed cradle behind chevron
            let cradle = polygonPath([
                CGPoint(x: 242, y: 716),
                CGPoint(x: 782, y: 716),
                CGPoint(x: 686, y: 312),
                CGPoint(x: 512, y: 208),
                CGPoint(x: 338, y: 312),
            ])
            c.saveGState()
            c.addPath(cradle)
            c.clip()
            drawLinearGradient(c, colors: [RGB(0x22262E), RGB(0x111318)], start: CGPoint(x: 512, y: 716), end: CGPoint(x: 512, y: 210))
            drawBrushedMetal(c, rect: frontRect, opacity: 0.06, seed: 2019, horizontal: false, streakCount: 120)
            c.restoreGState()

            // Sweeping gold chevron armor plates
            let leftChevron = polygonPath([
                CGPoint(x: 74, y: 716),
                CGPoint(x: 256, y: 716),
                CGPoint(x: 368, y: 326),
                CGPoint(x: 512, y: 234),
                CGPoint(x: 512, y: 148),
                CGPoint(x: 266, y: 148),
                CGPoint(x: 74, y: 386),
            ])
            let rightChevron = polygonPath([
                CGPoint(x: 950, y: 716),
                CGPoint(x: 768, y: 716),
                CGPoint(x: 656, y: 326),
                CGPoint(x: 512, y: 234),
                CGPoint(x: 512, y: 148),
                CGPoint(x: 758, y: 148),
                CGPoint(x: 950, y: 386),
            ])
            let goldColors = [RGB(0xF5D27B), RGB(0xC28D2C), RGB(0x744D0F)]
            drawChamferedPanel(c, path: leftChevron, colors: goldColors, start: CGPoint(x: 74, y: 690), end: CGPoint(x: 490, y: 160), highlightColor: RGB(0xFFF3C4, alpha: 0.52), brushSeed: 203)
            drawChamferedPanel(c, path: rightChevron, colors: goldColors, start: CGPoint(x: 950, y: 690), end: CGPoint(x: 534, y: 160), highlightColor: RGB(0xFFF3C4, alpha: 0.52), brushSeed: 204)

            // Outer lower burgundy flank armor plates
            let leftFlank = polygonPath([
                CGPoint(x: 74, y: 398),
                CGPoint(x: 264, y: 148),
                CGPoint(x: 74, y: 148),
            ])
            let rightFlank = polygonPath([
                CGPoint(x: 950, y: 398),
                CGPoint(x: 760, y: 148),
                CGPoint(x: 950, y: 148),
            ])
            let burgColors = [RGB(0x8E1426), RGB(0x4A0610)]
            drawChamferedPanel(c, path: leftFlank, colors: burgColors, start: CGPoint(x: 74, y: 380), end: CGPoint(x: 200, y: 148), brushSeed: 205)
            drawChamferedPanel(c, path: rightFlank, colors: burgColors, start: CGPoint(x: 950, y: 380), end: CGPoint(x: 824, y: 148), brushSeed: 206)

            // Inner burgundy shoulder accent strips
            drawPanelSeam(c, points: [CGPoint(x: 142, y: 668), CGPoint(x: 282, y: 296), CGPoint(x: 446, y: 196)], width: 3.4)
            drawPanelSeam(c, points: [CGPoint(x: 882, y: 668), CGPoint(x: 742, y: 296), CGPoint(x: 578, y: 196)], width: 3.4)

            drawHexBolt(c, center: CGPoint(x: 142, y: 650), radius: 11, metalColor: 0xDFB04F)
            drawHexBolt(c, center: CGPoint(x: 882, y: 650), radius: 11, metalColor: 0xDFB04F)
            drawHexBolt(c, center: CGPoint(x: 146, y: 214), radius: 11, metalColor: 0xDFB04F)
            drawHexBolt(c, center: CGPoint(x: 878, y: 214), radius: 11, metalColor: 0xDFB04F)

            // Inverted triangular reactor housing
            let triOuter = roundedPolygonPath([
                CGPoint(x: 342, y: 574),
                CGPoint(x: 682, y: 574),
                CGPoint(x: 512, y: 290),
            ], radius: 26)
            let triWell = roundedPolygonPath([
                CGPoint(x: 376, y: 554),
                CGPoint(x: 648, y: 554),
                CGPoint(x: 512, y: 326),
            ], radius: 18)
            let triRing = roundedPolygonPath([
                CGPoint(x: 406, y: 536),
                CGPoint(x: 618, y: 536),
                CGPoint(x: 512, y: 358),
            ], radius: 12)
            let triCore = roundedPolygonPath([
                CGPoint(x: 438, y: 518),
                CGPoint(x: 586, y: 518),
                CGPoint(x: 512, y: 392),
            ], radius: 8)

            drawEnergyGlow(c, center: CGPoint(x: 512, y: 472), radius: 165, coreColor: RGB(0xFFFFFF), midColor: RGB(0x9EF0FF), outerColor: RGB(0x1EC0FF), intensity: 0.92)

            drawChamferedPanel(c, path: triOuter, colors: [RGB(0xF6D47D), RGB(0xA4731E), RGB(0x4D330A)], start: CGPoint(x: 342, y: 574), end: CGPoint(x: 682, y: 290), highlightColor: RGB(0xFFF6D4, alpha: 0.65), seamWidth: 3.5, brushOpacity: 0.04)

            c.addPath(triWell)
            c.setFillColor(RGB(0x0B1622).cg)
            c.fillPath()

            c.saveGState()
            c.setShadow(offset: .zero, blur: 20, color: RGB(0x42D8FF).cg)
            c.addPath(triRing)
            c.setStrokeColor(RGB(0xD8F9FF).cg)
            c.setLineWidth(14)
            c.setLineJoin(.round)
            c.strokePath()
            c.restoreGState()

            c.saveGState()
            c.setShadow(offset: .zero, blur: 16, color: RGB(0x88EEFF).cg)
            c.addPath(triCore)
            c.clip()
            drawRadialGradient(c, colors: [RGB(0xFFFFFF), RGB(0xCCF7FF), RGB(0x52D8FF)], center: CGPoint(x: 512, y: 476), radius: 98)
            c.restoreGState()

            // Corner energy struts inside triangle
            let triCenter = CGPoint(x: 512, y: 476)
            drawPanelSeam(c, points: [CGPoint(x: 382, y: 550), triCenter], width: 4.5, grooveAlpha: 0.72, bevelAlpha: 0.0)
            drawPanelSeam(c, points: [CGPoint(x: 642, y: 550), triCenter], width: 4.5, grooveAlpha: 0.72, bevelAlpha: 0.0)
            drawPanelSeam(c, points: [CGPoint(x: 512, y: 332), triCenter], width: 4.5, grooveAlpha: 0.72, bevelAlpha: 0.0)
        }

        return ctx.makeImage()!
    }

    // MARK: - 3. Stealth Carbon

    private static func renderStealthCarbon() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawFolderBackAndInsert(
            ctx,
            backTop: RGB(0x21252C),
            backBottom: RGB(0x101216),
            tabAccent: RGB(0x9E2028),
            insertColor: RGB(0x1B1F26),
            insertEdgeColor: RGB(0x7B1820),
            brushSeed: 3001,
            carbonOverlay: true
        )

        drawFrontBase(
            ctx,
            colors: [RGB(0x2A2F38), RGB(0x1A1E24), RGB(0x0D0F13)],
            locations: [0.0, 0.55, 1.0],
            brushOpacity: 0.03,
            seed: 3011
        ) { c, _ in
            drawCarbonWeave(c, rect: frontRect, cellSize: 12, opacity: 0.36)

            // Subtle faceted stealth panels
            let leftWing = polygonPath([
                CGPoint(x: 74, y: 650),
                CGPoint(x: 336, y: 540),
                CGPoint(x: 312, y: 320),
                CGPoint(x: 74, y: 204),
            ])
            let rightWing = polygonPath([
                CGPoint(x: 950, y: 650),
                CGPoint(x: 688, y: 540),
                CGPoint(x: 712, y: 320),
                CGPoint(x: 950, y: 204),
            ])
            drawChamferedPanel(c, path: leftWing, colors: [RGB(0x2D323C, alpha: 0.72), RGB(0x16191F, alpha: 0.85)], start: CGPoint(x: 74, y: 630), end: CGPoint(x: 320, y: 220), highlightColor: RGB(0xFFFFFF, alpha: 0.14), shadowColor: RGB(0x000000, alpha: 0.78), brushOpacity: 0.02)
            drawChamferedPanel(c, path: rightWing, colors: [RGB(0x2D323C, alpha: 0.72), RGB(0x16191F, alpha: 0.85)], start: CGPoint(x: 950, y: 630), end: CGPoint(x: 704, y: 220), highlightColor: RGB(0xFFFFFF, alpha: 0.14), shadowColor: RGB(0x000000, alpha: 0.78), brushOpacity: 0.02)

            // Re-apply subtle carbon sheen across wings
            c.saveGState()
            c.addPath(leftWing)
            c.addPath(rightWing)
            c.clip()
            drawCarbonWeave(c, rect: frontRect, cellSize: 12, opacity: 0.24)
            c.restoreGState()

            // Lower center stealth cowling
            let lowerCenter = polygonPath([
                CGPoint(x: 244, y: 148),
                CGPoint(x: 780, y: 148),
                CGPoint(x: 710, y: 274),
                CGPoint(x: 562, y: 248),
                CGPoint(x: 462, y: 248),
                CGPoint(x: 314, y: 274),
            ])
            drawChamferedPanel(c, path: lowerCenter, colors: [RGB(0x242830), RGB(0x121419)], start: CGPoint(x: 512, y: 274), end: CGPoint(x: 512, y: 148), highlightColor: RGB(0xFFFFFF, alpha: 0.12), shadowColor: RGB(0x000000, alpha: 0.80), brushOpacity: 0.03)

            // Muted crimson hairline armor seams
            let crimsonLine = RGB(0xB82932, alpha: 0.88)
            drawPanelSeam(c, points: [CGPoint(x: 112, y: 632), CGPoint(x: 336, y: 540), CGPoint(x: 444, y: 560)], width: 2.6, glowColor: crimsonLine)
            drawPanelSeam(c, points: [CGPoint(x: 912, y: 632), CGPoint(x: 688, y: 540), CGPoint(x: 580, y: 560)], width: 2.6, glowColor: crimsonLine)
            drawPanelSeam(c, points: [CGPoint(x: 210, y: 266), CGPoint(x: 314, y: 274), CGPoint(x: 462, y: 248), CGPoint(x: 562, y: 248), CGPoint(x: 710, y: 274), CGPoint(x: 814, y: 266)], width: 2.4, glowColor: RGB(0xA4222A, alpha: 0.72))

            // Recessed dim-cyan twin slit visor glow
            let leftSlit = polygonPath([
                CGPoint(x: 268, y: 484),
                CGPoint(x: 472, y: 454),
                CGPoint(x: 466, y: 432),
                CGPoint(x: 292, y: 456),
            ])
            let rightSlit = polygonPath([
                CGPoint(x: 756, y: 484),
                CGPoint(x: 552, y: 454),
                CGPoint(x: 558, y: 432),
                CGPoint(x: 732, y: 456),
            ])
            drawEnergyGlow(c, center: CGPoint(x: 372, y: 458), radius: 115, coreColor: RGB(0x98F2FF), midColor: RGB(0x38B4D4), outerColor: RGB(0x165E7E), intensity: 0.45)
            drawEnergyGlow(c, center: CGPoint(x: 652, y: 458), radius: 115, coreColor: RGB(0x98F2FF), midColor: RGB(0x38B4D4), outerColor: RGB(0x165E7E), intensity: 0.45)

            for slit in [leftSlit, rightSlit] {
                c.saveGState()
                c.setShadow(offset: .zero, blur: 16, color: RGB(0x38C6E8, alpha: 0.80).cg)
                c.addPath(slit)
                c.setFillColor(RGB(0x6CE4FA, alpha: 0.82).cg)
                c.fillPath()
                c.restoreGState()

                c.saveGState()
                c.addPath(slit)
                c.clip()
                drawLinearGradient(c, colors: [RGB(0xD8FAFF, alpha: 0.90), RGB(0x34AECA, alpha: 0.72)], start: CGPoint(x: 512, y: 480), end: CGPoint(x: 512, y: 432))
                c.restoreGState()
            }

            // Subtle lower center dim cyan indicator bar
            let indRect = CGRect(x: 472, y: 214, width: 80, height: 6)
            c.saveGState()
            c.setShadow(offset: .zero, blur: 10, color: RGB(0x32C0E0, alpha: 0.75).cg)
            c.addPath(CGPath(roundedRect: indRect, cornerWidth: 3, cornerHeight: 3, transform: nil))
            c.setFillColor(RGB(0x5EDCF2, alpha: 0.75).cg)
            c.fillPath()
            c.restoreGState()

            // Black anodized corner bolts
            drawHexBolt(c, center: CGPoint(x: 132, y: 224), radius: 10.5, metalColor: 0x3D434D)
            drawHexBolt(c, center: CGPoint(x: 892, y: 224), radius: 10.5, metalColor: 0x3D434D)
            drawHexBolt(c, center: CGPoint(x: 136, y: 616), radius: 10.5, metalColor: 0x3D434D)
            drawHexBolt(c, center: CGPoint(x: 888, y: 616), radius: 10.5, metalColor: 0x3D434D)
        }

        return ctx.makeImage()!
    }

    // MARK: - 4. Titanium Mark

    private static func renderTitaniumMark() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawFolderBackAndInsert(
            ctx,
            backTop: RGB(0xA6B0BD),
            backBottom: RGB(0x6D7683),
            tabAccent: RGB(0x88C8F2),
            insertColor: RGB(0xC6CDD8),
            insertEdgeColor: RGB(0xE8EEF6),
            brushSeed: 4001
        )

        drawFrontBase(
            ctx,
            colors: [RGB(0xE0E5EC), RGB(0xB4BCC8), RGB(0x7B8594)],
            locations: [0.0, 0.54, 1.0],
            brushOpacity: 0.11,
            seed: 4011
        ) { c, _ in
            // Side machined bolster plates
            let leftBolster = polygonPath([
                CGPoint(x: 74, y: 660),
                CGPoint(x: 204, y: 626),
                CGPoint(x: 238, y: 554),
                CGPoint(x: 238, y: 298),
                CGPoint(x: 204, y: 226),
                CGPoint(x: 74, y: 196),
            ])
            let rightBolster = polygonPath([
                CGPoint(x: 950, y: 660),
                CGPoint(x: 820, y: 626),
                CGPoint(x: 786, y: 554),
                CGPoint(x: 786, y: 298),
                CGPoint(x: 820, y: 226),
                CGPoint(x: 950, y: 196),
            ])
            let steelPlate = [RGB(0xCED5DF), RGB(0x9BA4B2)]
            drawChamferedPanel(c, path: leftBolster, colors: steelPlate, start: CGPoint(x: 74, y: 640), end: CGPoint(x: 238, y: 210), highlightColor: RGB(0xFFFFFF, alpha: 0.65), shadowColor: RGB(0x1E2530, alpha: 0.55), brushOpacity: 0.09, brushSeed: 402)
            drawChamferedPanel(c, path: rightBolster, colors: steelPlate, start: CGPoint(x: 950, y: 640), end: CGPoint(x: 786, y: 210), highlightColor: RGB(0xFFFFFF, alpha: 0.65), shadowColor: RGB(0x1E2530, alpha: 0.55), brushOpacity: 0.09, brushSeed: 403)

            // Raised upper header rail & lower sill bar
            let header = polygonPath([
                CGPoint(x: 226, y: 716),
                CGPoint(x: 798, y: 716),
                CGPoint(x: 752, y: 636),
                CGPoint(x: 272, y: 636),
            ])
            let sill = polygonPath([
                CGPoint(x: 226, y: 148),
                CGPoint(x: 798, y: 148),
                CGPoint(x: 752, y: 224),
                CGPoint(x: 272, y: 224),
            ])
            drawChamferedPanel(c, path: header, colors: [RGB(0xE8ECF2), RGB(0xBDC5D0)], start: CGPoint(x: 512, y: 716), end: CGPoint(x: 512, y: 636), highlightColor: RGB(0xFFFFFF, alpha: 0.72), shadowColor: RGB(0x262D38, alpha: 0.48), brushOpacity: 0.08)
            drawChamferedPanel(c, path: sill, colors: [RGB(0xB4BCC8), RGB(0x8892A0)], start: CGPoint(x: 512, y: 224), end: CGPoint(x: 512, y: 148), highlightColor: RGB(0xFFFFFF, alpha: 0.55), shadowColor: RGB(0x1D232C, alpha: 0.55), brushOpacity: 0.08)

            // Engraved precision groove seams around center bay
            drawPanelSeam(c, points: [CGPoint(x: 256, y: 586), CGPoint(x: 344, y: 586)], width: 2.6, grooveAlpha: 0.45, bevelAlpha: 0.45)
            drawPanelSeam(c, points: [CGPoint(x: 680, y: 586), CGPoint(x: 768, y: 586)], width: 2.6, grooveAlpha: 0.45, bevelAlpha: 0.45)
            drawPanelSeam(c, points: [CGPoint(x: 256, y: 278), CGPoint(x: 344, y: 278)], width: 2.6, grooveAlpha: 0.45, bevelAlpha: 0.45)
            drawPanelSeam(c, points: [CGPoint(x: 680, y: 278), CGPoint(x: 768, y: 278)], width: 2.6, grooveAlpha: 0.45, bevelAlpha: 0.45)

            // Flush machined corner hex bolts
            let cornerBolts: [CGPoint] = [
                CGPoint(x: 136, y: 650), CGPoint(x: 888, y: 650),
                CGPoint(x: 136, y: 214), CGPoint(x: 888, y: 214),
                CGPoint(x: 146, y: 432), CGPoint(x: 878, y: 432),
            ]
            for pt in cornerBolts {
                drawHexBolt(c, center: pt, radius: 13, metalColor: 0xB8C1CE)
            }

            // Pale blue core ring assembly
            let ctr = CGPoint(x: 512, y: 432)
            drawEnergyGlow(c, center: ctr, radius: 150, coreColor: RGB(0xFFFFFF), midColor: RGB(0xB8E2FF), outerColor: RGB(0x64B2F2), intensity: 0.62)

            // Outer chamfered machined housing
            c.saveGState()
            c.addEllipse(in: CGRect(x: ctr.x - 142, y: ctr.y - 142, width: 284, height: 284))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0xF0F4F8), RGB(0x98A2B0), RGB(0x464E59)], center: CGPoint(x: ctr.x - 32, y: ctr.y + 36), radius: 195)
            c.restoreGState()

            // Dark steel turbine ring well
            c.addEllipse(in: CGRect(x: ctr.x - 118, y: ctr.y - 118, width: 236, height: 236))
            c.setFillColor(RGB(0x28303B).cg)
            c.fillPath()

            // Radial turbine groove ticks
            c.saveGState()
            c.setStrokeColor(RGB(0x707C8C, alpha: 0.55).cg)
            c.setLineWidth(2.2)
            for i in 0..<36 {
                let a = CGFloat(i) * (CGFloat.pi * 2.0 / 36.0)
                c.move(to: CGPoint(x: ctr.x + cos(a) * 98, y: ctr.y + sin(a) * 98))
                c.addLine(to: CGPoint(x: ctr.x + cos(a) * 116, y: ctr.y + sin(a) * 116))
            }
            c.strokePath()
            c.restoreGState()

            // Glowing pale blue ring
            c.saveGState()
            c.setShadow(offset: .zero, blur: 18, color: RGB(0x7AC4FA).cg)
            c.addEllipse(in: CGRect(x: ctr.x - 84, y: ctr.y - 84, width: 168, height: 168))
            c.setStrokeColor(RGB(0xD8F0FF).cg)
            c.setLineWidth(14)
            c.strokePath()
            c.restoreGState()

            // Inner metallic hub cap
            c.saveGState()
            c.addEllipse(in: CGRect(x: ctr.x - 56, y: ctr.y - 56, width: 112, height: 112))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0xEEF3F8), RGB(0x9EA8B6), RGB(0x525A66)], center: CGPoint(x: ctr.x - 14, y: ctr.y + 18), radius: 74)
            c.restoreGState()

            c.saveGState()
            c.setShadow(offset: .zero, blur: 10, color: RGB(0x9AD8FF).cg)
            c.addEllipse(in: CGRect(x: ctr.x - 20, y: ctr.y - 20, width: 40, height: 40))
            c.setFillColor(RGB(0xE6F6FF).cg)
            c.fillPath()
            c.restoreGState()

            // 4 tiny bolts around housing bezel
            for i in 0..<4 {
                let a = CGFloat.pi * 0.25 + CGFloat(i) * (CGFloat.pi * 0.5)
                drawHexBolt(c, center: CGPoint(x: ctr.x + cos(a) * 128, y: ctr.y + sin(a) * 128), radius: 6.5, metalColor: 0xC4CCD8)
            }
        }

        return ctx.makeImage()!
    }

    // MARK: - 5. Solar Gold

    private static func renderSolarGold() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawFolderBackAndInsert(
            ctx,
            backTop: RGB(0xBC8E34),
            backBottom: RGB(0x704E12),
            tabAccent: RGB(0xFFF0BE),
            insertColor: RGB(0x2A2F37),
            insertEdgeColor: RGB(0xE2BA5A),
            brushSeed: 5001
        )

        drawFrontBase(
            ctx,
            colors: [RGB(0xF8DF94), RGB(0xD4A138), RGB(0x8D6017)],
            locations: [0.0, 0.52, 1.0],
            brushOpacity: 0.085,
            seed: 5011
        ) { c, _ in
            // Deep gunmetal recessed vertical seam channel running top to bottom
            let seamChannel = polygonPath([
                CGPoint(x: 424, y: 716),
                CGPoint(x: 600, y: 716),
                CGPoint(x: 600, y: 558),
                CGPoint(x: 636, y: 518),
                CGPoint(x: 636, y: 344),
                CGPoint(x: 600, y: 304),
                CGPoint(x: 600, y: 148),
                CGPoint(x: 424, y: 148),
                CGPoint(x: 424, y: 304),
                CGPoint(x: 388, y: 344),
                CGPoint(x: 388, y: 518),
                CGPoint(x: 424, y: 558),
            ])
            c.saveGState()
            c.addPath(seamChannel)
            c.clip()
            drawLinearGradient(c, colors: [RGB(0x343A44), RGB(0x1E2228), RGB(0x13161B)], start: CGPoint(x: 512, y: 716), end: CGPoint(x: 512, y: 148))
            drawBrushedMetal(c, rect: frontRect, opacity: 0.08, seed: 5019, horizontal: false, streakCount: 140)
            c.restoreGState()

            c.saveGState()
            c.addPath(seamChannel)
            c.setStrokeColor(RGB(0x000000, alpha: 0.65).cg)
            c.setLineWidth(4.0)
            c.strokePath()
            c.restoreGState()

            // Horizontal satin champagne shoulder plates overlapping slightly
            let leftPlate = polygonPath([
                CGPoint(x: 74, y: 658),
                CGPoint(x: 396, y: 658),
                CGPoint(x: 396, y: 560),
                CGPoint(x: 344, y: 506),
                CGPoint(x: 344, y: 356),
                CGPoint(x: 396, y: 302),
                CGPoint(x: 396, y: 204),
                CGPoint(x: 74, y: 204),
            ])
            let rightPlate = polygonPath([
                CGPoint(x: 950, y: 658),
                CGPoint(x: 628, y: 658),
                CGPoint(x: 628, y: 560),
                CGPoint(x: 680, y: 506),
                CGPoint(x: 680, y: 356),
                CGPoint(x: 628, y: 302),
                CGPoint(x: 628, y: 204),
                CGPoint(x: 950, y: 204),
            ])
            let champagne = [RGB(0xFAE5A5), RGB(0xD8A742), RGB(0x9E6F1E)]
            drawChamferedPanel(c, path: leftPlate, colors: champagne, start: CGPoint(x: 74, y: 640), end: CGPoint(x: 380, y: 220), highlightColor: RGB(0xFFF8DF, alpha: 0.62), shadowColor: RGB(0x47300A, alpha: 0.52), brushSeed: 503)
            drawChamferedPanel(c, path: rightPlate, colors: champagne, start: CGPoint(x: 950, y: 640), end: CGPoint(x: 644, y: 220), highlightColor: RGB(0xFFF8DF, alpha: 0.62), shadowColor: RGB(0x47300A, alpha: 0.52), brushSeed: 504)

            // Crisp diagonal gold engraved micro-seams
            drawPanelSeam(c, points: [CGPoint(x: 118, y: 530), CGPoint(x: 288, y: 530), CGPoint(x: 332, y: 486)], width: 2.5, grooveAlpha: 0.45, bevelAlpha: 0.52)
            drawPanelSeam(c, points: [CGPoint(x: 906, y: 530), CGPoint(x: 736, y: 530), CGPoint(x: 692, y: 486)], width: 2.5, grooveAlpha: 0.45, bevelAlpha: 0.52)
            drawPanelSeam(c, points: [CGPoint(x: 118, y: 334), CGPoint(x: 288, y: 334), CGPoint(x: 332, y: 378)], width: 2.5, grooveAlpha: 0.45, bevelAlpha: 0.52)
            drawPanelSeam(c, points: [CGPoint(x: 906, y: 334), CGPoint(x: 736, y: 334), CGPoint(x: 692, y: 378)], width: 2.5, grooveAlpha: 0.45, bevelAlpha: 0.52)

            drawHexBolt(c, center: CGPoint(x: 132, y: 604), radius: 10.5, metalColor: 0xDFB454)
            drawHexBolt(c, center: CGPoint(x: 892, y: 604), radius: 10.5, metalColor: 0xDFB454)
            drawHexBolt(c, center: CGPoint(x: 132, y: 260), radius: 10.5, metalColor: 0xDFB454)
            drawHexBolt(c, center: CGPoint(x: 892, y: 260), radius: 10.5, metalColor: 0xDFB454)

            drawDiagonalSheen(c, rect: frontRect, alpha: 0.16, tint: RGB(0xFFF6D6), bandWidth: 165)

            // Warm white-cyan reactor core
            let ctr = CGPoint(x: 512, y: 432)
            drawEnergyGlow(c, center: ctr, radius: 160, coreColor: RGB(0xFFFDF5), midColor: RGB(0xBDF2FF), outerColor: RGB(0x52C8E8), intensity: 0.88)

            c.saveGState()
            c.addEllipse(in: CGRect(x: ctr.x - 126, y: ctr.y - 126, width: 252, height: 252))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0x5C6470), RGB(0x282D36), RGB(0x12151B)], center: CGPoint(x: ctr.x - 22, y: ctr.y + 26), radius: 155)
            c.restoreGState()

            c.saveGState()
            c.addEllipse(in: CGRect(x: ctr.x - 126, y: ctr.y - 126, width: 252, height: 252))
            c.setStrokeColor(RGB(0xF6D986, alpha: 0.72).cg)
            c.setLineWidth(5.0)
            c.strokePath()
            c.restoreGState()

            drawSegmentedRing(c, center: ctr, radius: 84, thickness: 18, segments: 6, gapAngle: 0.18, rotation: 0.25, color: RGB(0xF6FDFF), glowColor: RGB(0x88E8FF), glowBlur: 18)

            c.saveGState()
            c.addEllipse(in: CGRect(x: ctr.x - 58, y: ctr.y - 58, width: 116, height: 116))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0xFFFFFF), RGB(0xE8FAFF), RGB(0x74DCFA)], center: ctr, radius: 60)
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 6. Cobalt Armor

    private static func renderCobaltArmor() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawFolderBackAndInsert(
            ctx,
            backTop: RGB(0x3D495C),
            backBottom: RGB(0x1D2532),
            tabAccent: RGB(0x3AAEFF),
            insertColor: RGB(0x1D4886),
            insertEdgeColor: RGB(0x5CC0FF),
            brushSeed: 6001
        )

        drawFrontBase(
            ctx,
            colors: [RGB(0x516075), RGB(0x303B4B), RGB(0x1A212C)],
            locations: [0.0, 0.56, 1.0],
            brushOpacity: 0.09,
            seed: 6011
        ) { c, _ in
            // Heavy chamfered cobalt-blue armor shoulder blocks
            let leftArmor = polygonPath([
                CGPoint(x: 74, y: 716),
                CGPoint(x: 332, y: 716),
                CGPoint(x: 374, y: 632),
                CGPoint(x: 316, y: 556),
                CGPoint(x: 316, y: 310),
                CGPoint(x: 376, y: 234),
                CGPoint(x: 326, y: 148),
                CGPoint(x: 74, y: 148),
            ])
            let rightArmor = polygonPath([
                CGPoint(x: 950, y: 716),
                CGPoint(x: 692, y: 716),
                CGPoint(x: 650, y: 632),
                CGPoint(x: 708, y: 556),
                CGPoint(x: 708, y: 310),
                CGPoint(x: 648, y: 234),
                CGPoint(x: 698, y: 148),
                CGPoint(x: 950, y: 148),
            ])
            let cobalt = [RGB(0x3072C8), RGB(0x1A498A), RGB(0x0E2A54)]
            drawChamferedPanel(c, path: leftArmor, colors: cobalt, start: CGPoint(x: 74, y: 690), end: CGPoint(x: 360, y: 160), highlightColor: RGB(0x88CCFF, alpha: 0.48), brushSeed: 602)
            drawChamferedPanel(c, path: rightArmor, colors: cobalt, start: CGPoint(x: 950, y: 690), end: CGPoint(x: 664, y: 160), highlightColor: RGB(0x88CCFF, alpha: 0.48), brushSeed: 603)

            // Luminous electric blue bevel accent lines
            drawPanelSeam(c, points: [CGPoint(x: 108, y: 602), CGPoint(x: 274, y: 534), CGPoint(x: 274, y: 332), CGPoint(x: 108, y: 262)], width: 2.8, glowColor: RGB(0x3AB4FF, alpha: 0.72))
            drawPanelSeam(c, points: [CGPoint(x: 916, y: 602), CGPoint(x: 750, y: 534), CGPoint(x: 750, y: 332), CGPoint(x: 916, y: 262)], width: 2.8, glowColor: RGB(0x3AB4FF, alpha: 0.72))

            // Top and bottom gunmetal louver caps
            for idx in 0..<3 {
                let y = CGFloat(642 + idx * 18)
                let bar = CGPath(roundedRect: CGRect(x: 422, y: y, width: 180, height: 8), cornerWidth: 3, cornerHeight: 3, transform: nil)
                c.addPath(bar)
                c.setFillColor(RGB(0x0F151E, alpha: 0.76).cg)
                c.fillPath()
            }
            for idx in 0..<3 {
                let y = CGFloat(174 + idx * 18)
                let bar = CGPath(roundedRect: CGRect(x: 422, y: y, width: 180, height: 8), cornerWidth: 3, cornerHeight: 3, transform: nil)
                c.addPath(bar)
                c.setFillColor(RGB(0x0F151E, alpha: 0.76).cg)
                c.fillPath()
            }

            drawHexBolt(c, center: CGPoint(x: 138, y: 654), radius: 11.5, metalColor: 0x99A9BE)
            drawHexBolt(c, center: CGPoint(x: 886, y: 654), radius: 11.5, metalColor: 0x99A9BE)
            drawHexBolt(c, center: CGPoint(x: 138, y: 208), radius: 11.5, metalColor: 0x99A9BE)
            drawHexBolt(c, center: CGPoint(x: 886, y: 208), radius: 11.5, metalColor: 0x99A9BE)

            // Electric blue segmented ring reactor
            let ctr = CGPoint(x: 512, y: 432)
            drawEnergyGlow(c, center: ctr, radius: 168, coreColor: RGB(0xFFFFFF), midColor: RGB(0x6CD2FF), outerColor: RGB(0x1680FF), intensity: 0.94)

            c.saveGState()
            c.addEllipse(in: CGRect(x: ctr.x - 138, y: ctr.y - 138, width: 276, height: 276))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0x6B7A90), RGB(0x283242), RGB(0x101620)], center: CGPoint(x: ctr.x - 26, y: ctr.y + 30), radius: 170)
            c.restoreGState()

            c.addEllipse(in: CGRect(x: ctr.x - 118, y: ctr.y - 118, width: 236, height: 236))
            c.setFillColor(RGB(0x071324).cg)
            c.fillPath()

            drawSegmentedRing(c, center: ctr, radius: 98, thickness: 18, segments: 8, gapAngle: 0.14, rotation: 0.2, color: RGB(0xA8ECFF), glowColor: RGB(0x229CFF), glowBlur: 18)
            drawSegmentedRing(c, center: ctr, radius: 68, thickness: 10, segments: 12, gapAngle: 0.18, rotation: 0.06, color: RGB(0xE6F8FF), glowColor: RGB(0x38B4FF), glowBlur: 14)

            c.saveGState()
            c.setShadow(offset: .zero, blur: 18, color: RGB(0x4AC2FF).cg)
            c.addEllipse(in: CGRect(x: ctr.x - 36, y: ctr.y - 36, width: 72, height: 72))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0xFFFFFF), RGB(0x98E4FF), RGB(0x1C88FF)], center: ctr, radius: 38)
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 7. Nano Weave

    private static func renderNanoWeave() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawFolderBackAndInsert(
            ctx,
            backTop: RGB(0x741016),
            backBottom: RGB(0x3B0509),
            tabAccent: RGB(0xF0C562),
            insertColor: RGB(0x4E0A10),
            insertEdgeColor: RGB(0xE2B24C),
            brushSeed: 7001
        )

        drawFrontBase(
            ctx,
            colors: [RGB(0xC21D27), RGB(0x881018), RGB(0x460509)],
            locations: [0.0, 0.56, 1.0],
            brushOpacity: 0.05,
            seed: 7011
        ) { c, _ in
            // Dense micro-hex crimson nano armor texture
            drawHexGridTexture(
                c,
                rect: frontRect,
                radius: 17,
                strokeColor: RGB(0x280204, alpha: 0.52),
                lineWidth: 1.8,
                fillHighlight: RGB(0xFF6B70, alpha: 0.14),
                seed: 7022
            )

            // Subtle radial shading vignette over hexes
            c.saveGState()
            drawRadialGradient(c, colors: [RGB(0xFFFFFF, alpha: 0.08), RGB(0x000000, alpha: 0.34)], center: CGPoint(x: 512, y: 452), radius: 520)
            c.restoreGState()

            // Sculpted diagonal golden ribs converging toward core
            let goldRib = [RGB(0xF8D980), RGB(0xC8932E), RGB(0x7D5210)]
            let ribs: [CGPath] = [
                // Upper left rib
                roundedPolygonPath([
                    CGPoint(x: 74, y: 660),
                    CGPoint(x: 150, y: 660),
                    CGPoint(x: 416, y: 500),
                    CGPoint(x: 392, y: 468),
                    CGPoint(x: 74, y: 584),
                ], radius: 10),
                // Upper right rib
                roundedPolygonPath([
                    CGPoint(x: 950, y: 660),
                    CGPoint(x: 874, y: 660),
                    CGPoint(x: 608, y: 500),
                    CGPoint(x: 632, y: 468),
                    CGPoint(x: 950, y: 584),
                ], radius: 10),
                // Lower left rib
                roundedPolygonPath([
                    CGPoint(x: 74, y: 248),
                    CGPoint(x: 158, y: 196),
                    CGPoint(x: 422, y: 374),
                    CGPoint(x: 390, y: 406),
                    CGPoint(x: 74, y: 320),
                ], radius: 10),
                // Lower right rib
                roundedPolygonPath([
                    CGPoint(x: 950, y: 248),
                    CGPoint(x: 866, y: 196),
                    CGPoint(x: 602, y: 374),
                    CGPoint(x: 634, y: 406),
                    CGPoint(x: 950, y: 320),
                ], radius: 10),
                // Center lower spine rib
                roundedPolygonPath([
                    CGPoint(x: 486, y: 318),
                    CGPoint(x: 538, y: 318),
                    CGPoint(x: 556, y: 148),
                    CGPoint(x: 468, y: 148),
                ], radius: 8),
                // Center upper spine rib
                roundedPolygonPath([
                    CGPoint(x: 488, y: 556),
                    CGPoint(x: 536, y: 556),
                    CGPoint(x: 558, y: 716),
                    CGPoint(x: 466, y: 716),
                ], radius: 8),
            ]
            for (idx, rib) in ribs.enumerated() {
                drawChamferedPanel(
                    c,
                    path: rib,
                    colors: goldRib,
                    start: CGPoint(x: 512, y: 690),
                    end: CGPoint(x: 512, y: 160),
                    highlightColor: RGB(0xFFF6D6, alpha: 0.62),
                    shadowColor: RGB(0x2D1604, alpha: 0.68),
                    seamWidth: 2.8,
                    brushOpacity: 0.06,
                    brushSeed: UInt64(710 + idx)
                )
            }

            // Sculpted hexagonal core bezel
            let ctr = CGPoint(x: 512, y: 438)
            func hexPath(r: CGFloat) -> CGPath {
                let p = CGMutablePath()
                for i in 0..<6 {
                    let a = CGFloat(i) * (CGFloat.pi / 3.0) + CGFloat.pi / 6.0
                    let pt = CGPoint(x: ctr.x + cos(a) * r, y: ctr.y + sin(a) * r)
                    if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                }
                p.closeSubpath()
                return p
            }

            drawEnergyGlow(c, center: ctr, radius: 170, coreColor: RGB(0xFFFFFF), midColor: RGB(0x9EF0FF), outerColor: RGB(0x2CB8FF), intensity: 0.96)

            drawChamferedPanel(c, path: hexPath(r: 130), colors: [RGB(0xF8DA82), RGB(0x9E6D1B), RGB(0x4D3208)], start: CGPoint(x: ctr.x - 100, y: ctr.y + 100), end: CGPoint(x: ctr.x + 100, y: ctr.y - 100), highlightColor: RGB(0xFFF7DC, alpha: 0.68), seamWidth: 3.4, brushOpacity: 0.04)

            c.addPath(hexPath(r: 102))
            c.setFillColor(RGB(0x0B1522).cg)
            c.fillPath()

            c.saveGState()
            c.setShadow(offset: .zero, blur: 18, color: RGB(0x4AD2FF).cg)
            c.addPath(hexPath(r: 82))
            c.setStrokeColor(RGB(0xD8F8FF).cg)
            c.setLineWidth(12)
            c.setLineJoin(.round)
            c.strokePath()
            c.restoreGState()

            // Radiating white-blue pulse rays
            c.saveGState()
            c.setBlendMode(.screen)
            c.setStrokeColor(RGB(0xCCF7FF, alpha: 0.85).cg)
            c.setLineWidth(3.0)
            c.setLineCap(.round)
            for i in 0..<12 {
                let a = CGFloat(i) * (CGFloat.pi * 2.0 / 12.0)
                c.move(to: CGPoint(x: ctr.x + cos(a) * 34, y: ctr.y + sin(a) * 34))
                c.addLine(to: CGPoint(x: ctr.x + cos(a) * 76, y: ctr.y + sin(a) * 76))
            }
            c.strokePath()
            c.restoreGState()

            c.saveGState()
            c.addEllipse(in: CGRect(x: ctr.x - 42, y: ctr.y - 42, width: 84, height: 84))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0xFFFFFF), RGB(0xC8F6FF), RGB(0x42CAFF)], center: ctr, radius: 44)
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 8. Prototype Copper

    private static func renderPrototypeCopper() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawFolderBackAndInsert(
            ctx,
            backTop: RGB(0x74442A),
            backBottom: RGB(0x3D2113),
            tabAccent: RGB(0xFFAE42),
            insertColor: RGB(0x3C261A),
            insertEdgeColor: RGB(0xD88854),
            brushSeed: 8001
        )

        drawFrontBase(
            ctx,
            colors: [RGB(0xCF7F4E), RGB(0x9C552C), RGB(0x5E2F16)],
            locations: [0.0, 0.54, 1.0],
            brushOpacity: 0.13,
            seed: 8011
        ) { c, _ in
            // Dark bronze armored frame plates
            let topFrame = polygonPath([
                CGPoint(x: 74, y: 716),
                CGPoint(x: 950, y: 716),
                CGPoint(x: 950, y: 598),
                CGPoint(x: 794, y: 598),
                CGPoint(x: 726, y: 644),
                CGPoint(x: 298, y: 644),
                CGPoint(x: 230, y: 598),
                CGPoint(x: 74, y: 598),
            ])
            let botFrame = polygonPath([
                CGPoint(x: 74, y: 148),
                CGPoint(x: 950, y: 148),
                CGPoint(x: 950, y: 256),
                CGPoint(x: 802, y: 256),
                CGPoint(x: 734, y: 214),
                CGPoint(x: 290, y: 214),
                CGPoint(x: 222, y: 256),
                CGPoint(x: 74, y: 256),
            ])
            let bronze = [RGB(0x523728), RGB(0x2F1E15)]
            drawChamferedPanel(c, path: topFrame, colors: bronze, start: CGPoint(x: 512, y: 716), end: CGPoint(x: 512, y: 598), highlightColor: RGB(0xF5B582, alpha: 0.34), brushSeed: 802)
            drawChamferedPanel(c, path: botFrame, colors: bronze, start: CGPoint(x: 512, y: 256), end: CGPoint(x: 512, y: 148), highlightColor: RGB(0xF5B582, alpha: 0.28), brushSeed: 803)

            // Warm amber glow spilling behind flank thruster vents
            drawEnergyGlow(c, center: CGPoint(x: 212, y: 428), radius: 132, coreColor: RGB(0xFFE088), midColor: RGB(0xFF9C24), outerColor: RGB(0xE05A0A), intensity: 0.42)
            drawEnergyGlow(c, center: CGPoint(x: 812, y: 428), radius: 132, coreColor: RGB(0xFFE088), midColor: RGB(0xFF9C24), outerColor: RGB(0xE05A0A), intensity: 0.42)

            // Twin banks of diagonal thruster vents
            drawSlottedVents(
                c,
                rect: CGRect(x: 130, y: 318, width: 142, height: 216),
                count: 5,
                slant: 22,
                darkFill: RGB(0x261208),
                glowColor: RGB(0xFFA02E),
                borderHighlight: RGB(0xFFCC80, alpha: 0.45)
            )
            drawSlottedVents(
                c,
                rect: CGRect(x: 728, y: 318, width: 142, height: 216),
                count: 5,
                slant: -22,
                darkFill: RGB(0x261208),
                glowColor: RGB(0xFFA02E),
                borderHighlight: RGB(0xFFCC80, alpha: 0.45)
            )

            // Heavy copper rivets / hex bolts
            let bolts: [CGPoint] = [
                CGPoint(x: 132, y: 660), CGPoint(x: 892, y: 660),
                CGPoint(x: 132, y: 202), CGPoint(x: 892, y: 202),
                CGPoint(x: 342, y: 676), CGPoint(x: 682, y: 676),
                CGPoint(x: 342, y: 182), CGPoint(x: 682, y: 182),
            ]
            for pt in bolts {
                drawHexBolt(c, center: pt, radius: 11.5, metalColor: 0xDC905B)
            }

            // Prototype amber furnace core gauge
            let ctr = CGPoint(x: 512, y: 428)
            drawEnergyGlow(c, center: ctr, radius: 150, coreColor: RGB(0xFFF3C4), midColor: RGB(0xFFB43B), outerColor: RGB(0xD85A0E), intensity: 0.85)

            c.saveGState()
            c.addEllipse(in: CGRect(x: ctr.x - 122, y: ctr.y - 122, width: 244, height: 244))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0x704832), RGB(0x382216), RGB(0x180E08)], center: CGPoint(x: ctr.x - 22, y: ctr.y + 24), radius: 150)
            c.restoreGState()

            c.addEllipse(in: CGRect(x: ctr.x - 98, y: ctr.y - 98, width: 196, height: 196))
            c.setFillColor(RGB(0x1E0D04).cg)
            c.fillPath()

            drawSegmentedRing(c, center: ctr, radius: 74, thickness: 20, segments: 6, gapAngle: 0.20, rotation: 0.0, color: RGB(0xFFD97C), glowColor: RGB(0xFF8C1A), glowBlur: 18)

            c.saveGState()
            c.addEllipse(in: CGRect(x: ctr.x - 42, y: ctr.y - 42, width: 84, height: 84))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0xFFFBE6), RGB(0xFFC854), RGB(0xE86A10)], center: ctr, radius: 44)
            c.restoreGState()

            // Industrial dark bronze retaining crosshair struts
            c.saveGState()
            c.setStrokeColor(RGB(0x2E1C12, alpha: 0.88).cg)
            c.setLineWidth(10)
            c.move(to: CGPoint(x: ctr.x - 96, y: ctr.y))
            c.addLine(to: CGPoint(x: ctr.x - 36, y: ctr.y))
            c.move(to: CGPoint(x: ctr.x + 36, y: ctr.y))
            c.addLine(to: CGPoint(x: ctr.x + 96, y: ctr.y))
            c.move(to: CGPoint(x: ctr.x, y: ctr.y - 96))
            c.addLine(to: CGPoint(x: ctr.x, y: ctr.y - 36))
            c.move(to: CGPoint(x: ctr.x, y: ctr.y + 36))
            c.addLine(to: CGPoint(x: ctr.x, y: ctr.y + 96))
            c.strokePath()
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 9. Tactical HUD

    private static func renderTacticalHUD() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawFolderBackAndInsert(
            ctx,
            backTop: RGB(0x1D2842),
            backBottom: RGB(0x0D1322),
            tabAccent: RGB(0x4EE8FF),
            insertColor: RGB(0x152B44),
            insertEdgeColor: RGB(0x52E8FF),
            brushSeed: 9001
        )

        drawFrontBase(
            ctx,
            colors: [RGB(0x192844), RGB(0x0E182C), RGB(0x080E1B)],
            locations: [0.0, 0.56, 1.0],
            brushOpacity: 0.025,
            seed: 9011
        ) { c, front in
            // Subtle holographic square coordinate grid
            c.saveGState()
            c.setStrokeColor(RGB(0x44DCFF, alpha: 0.075).cg)
            c.setLineWidth(1.0)
            var gx = frontRect.minX + 36
            while gx < frontRect.maxX {
                c.move(to: CGPoint(x: gx, y: frontRect.minY))
                c.addLine(to: CGPoint(x: gx, y: frontRect.maxY))
                gx += 48
            }
            var gy = frontRect.minY + 32
            while gy < frontRect.maxY {
                c.move(to: CGPoint(x: frontRect.minX, y: gy))
                c.addLine(to: CGPoint(x: frontRect.maxX, y: gy))
                gy += 48
            }
            c.strokePath()
            c.restoreGState()

            // Crisp luminous glass edge border
            c.saveGState()
            c.addPath(front)
            c.setStrokeColor(RGB(0x4CE2FF, alpha: 0.52).cg)
            c.setLineWidth(6.0)
            c.strokePath()
            c.restoreGState()

            // Corner tactical framing brackets
            let bColor = RGB(0x58E8FF, alpha: 0.85)
            c.saveGState()
            c.setShadow(offset: .zero, blur: 10, color: RGB(0x38CCFF, alpha: 0.72).cg)
            c.setStrokeColor(bColor.cg)
            c.setLineWidth(4.5)
            c.setLineCap(.square)
            let bx0: CGFloat = 136, bx1: CGFloat = 888
            let by0: CGFloat = 206, by1: CGFloat = 658
            let bl: CGFloat = 46
            let brackets: [[CGPoint]] = [
                [CGPoint(x: bx0, y: by1 - bl), CGPoint(x: bx0, y: by1), CGPoint(x: bx0 + bl, y: by1)],
                [CGPoint(x: bx1 - bl, y: by1), CGPoint(x: bx1, y: by1), CGPoint(x: bx1, y: by1 - bl)],
                [CGPoint(x: bx0, y: by0 + bl), CGPoint(x: bx0, y: by0), CGPoint(x: bx0 + bl, y: by0)],
                [CGPoint(x: bx1 - bl, y: by0), CGPoint(x: bx1, y: by0), CGPoint(x: bx1, y: by0 + bl)],
            ]
            for pts in brackets {
                c.addPath(polygonPath(pts, close: false))
                c.strokePath()
            }
            c.restoreGState()

            // Side telemetry equalizer bars (abstract geometry only, no text)
            let leftBarWidths: [CGFloat] = [74, 48, 92, 56, 82, 42]
            for (i, w) in leftBarWidths.enumerated() {
                let y = CGFloat(354 + i * 26)
                c.saveGState()
                c.setFillColor(RGB(0x4EE6FF, alpha: i == 2 ? 0.85 : 0.42).cg)
                c.fill(CGRect(x: 152, y: y, width: w, height: 8))
                c.setFillColor(RGB(0x4EE6FF, alpha: i == 3 ? 0.85 : 0.42).cg)
                c.fill(CGRect(x: 872 - w, y: y, width: w, height: 8))
                c.restoreGState()
            }

            // Concentric luminous cyan HUD arcs & tick marks
            let ctr = CGPoint(x: 512, y: 432)
            drawEnergyGlow(c, center: ctr, radius: 225, coreColor: RGB(0xB8F8FF), midColor: RGB(0x2CCBFF), outerColor: RGB(0x0B5CA8), intensity: 0.58)

            // Outer delicate arc segments
            drawSegmentedRing(c, center: ctr, radius: 196, thickness: 4.5, segments: 4, gapAngle: 0.46, rotation: 0.35, color: RGB(0x70EEFF, alpha: 0.86), glowColor: RGB(0x24C8FF), glowBlur: 12)

            // Thick asymmetric HUD data arcs
            c.saveGState()
            c.setShadow(offset: .zero, blur: 14, color: RGB(0x32D0FF).cg)
            c.setStrokeColor(RGB(0x88F2FF).cg)
            c.setLineWidth(11)
            c.setLineCap(.butt)
            c.addArc(center: ctr, radius: 164, startAngle: 0.25, endAngle: 1.95, clockwise: false)
            c.strokePath()
            c.addArc(center: ctr, radius: 164, startAngle: 2.55, endAngle: 4.45, clockwise: false)
            c.strokePath()
            c.addArc(center: ctr, radius: 164, startAngle: 4.85, endAngle: 5.85, clockwise: false)
            c.strokePath()
            c.restoreGState()

            // Precision radial tick ring
            c.saveGState()
            for i in 0..<60 {
                let a = CGFloat(i) * (CGFloat.pi * 2.0 / 60.0)
                let major = (i % 5 == 0)
                let rIn: CGFloat = major ? 124 : 132
                let rOut: CGFloat = 144
                c.setStrokeColor(RGB(0x6CEEFF, alpha: major ? 0.92 : 0.48).cg)
                c.setLineWidth(major ? 3.2 : 1.6)
                c.move(to: CGPoint(x: ctr.x + cos(a) * rIn, y: ctr.y + sin(a) * rIn))
                c.addLine(to: CGPoint(x: ctr.x + cos(a) * rOut, y: ctr.y + sin(a) * rOut))
                c.strokePath()
            }
            c.restoreGState()

            // Inner reticle rings
            drawSegmentedRing(c, center: ctr, radius: 98, thickness: 6.0, segments: 6, gapAngle: 0.24, rotation: 0.12, color: RGB(0xB8F8FF), glowColor: RGB(0x36D2FF), glowBlur: 14)

            c.saveGState()
            c.setShadow(offset: .zero, blur: 12, color: RGB(0x4EE8FF).cg)
            c.addEllipse(in: CGRect(x: ctr.x - 56, y: ctr.y - 56, width: 112, height: 112))
            c.setStrokeColor(RGB(0xE0FCFF).cg)
            c.setLineWidth(3.5)
            c.strokePath()
            c.restoreGState()

            // Crosshair ticks leaving center clear
            c.saveGState()
            c.setStrokeColor(RGB(0xA4F4FF, alpha: 0.88).cg)
            c.setLineWidth(3.0)
            c.move(to: CGPoint(x: ctr.x - 116, y: ctr.y))
            c.addLine(to: CGPoint(x: ctr.x - 30, y: ctr.y))
            c.move(to: CGPoint(x: ctr.x + 30, y: ctr.y))
            c.addLine(to: CGPoint(x: ctr.x + 116, y: ctr.y))
            c.move(to: CGPoint(x: ctr.x, y: ctr.y - 116))
            c.addLine(to: CGPoint(x: ctr.x, y: ctr.y - 30))
            c.move(to: CGPoint(x: ctr.x, y: ctr.y + 30))
            c.addLine(to: CGPoint(x: ctr.x, y: ctr.y + 116))
            c.strokePath()
            c.restoreGState()

            // Center luminous target pip
            c.saveGState()
            c.setShadow(offset: .zero, blur: 14, color: RGB(0x64EEFF).cg)
            c.addEllipse(in: CGRect(x: ctr.x - 12, y: ctr.y - 12, width: 24, height: 24))
            c.setFillColor(RGB(0xFFFFFF).cg)
            c.fillPath()
            c.restoreGState()

            // Glass panel diagonal reflection sheen
            drawDiagonalSheen(c, rect: frontRect, alpha: 0.13, tint: RGB(0xBCEEFF), bandWidth: 195)
        }

        return ctx.makeImage()!
    }

    // MARK: - 10. Plasma Core

    private static func renderPlasmaCore() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawFolderBackAndInsert(
            ctx,
            backTop: RGB(0x363D49),
            backBottom: RGB(0x191D24),
            tabAccent: RGB(0x98F2FF),
            insertColor: RGB(0x212936),
            insertEdgeColor: RGB(0x66D8FA),
            brushSeed: 10001
        )

        drawFrontBase(
            ctx,
            colors: [RGB(0x454D5C), RGB(0x2A303B), RGB(0x14181F)],
            locations: [0.0, 0.56, 1.0],
            brushOpacity: 0.085,
            seed: 10011
        ) { c, _ in
            let ctr = CGPoint(x: 512, y: 432)

            // Broad glowing plasma bed beneath shield seams
            drawEnergyGlow(c, center: ctr, radius: 290, coreColor: RGB(0xFFFFFF), midColor: RGB(0x96EEFF), outerColor: RGB(0x20A8FF), intensity: 0.85)

            // 4 symmetrical radial blast-shield armor plates leaving glowing diagonal expansion seams
            let qTL = polygonPath([
                CGPoint(x: 74, y: 716),
                CGPoint(x: 492, y: 716),
                CGPoint(x: 492, y: 586),
                CGPoint(x: 356, y: 500),
                CGPoint(x: 332, y: 454),
                CGPoint(x: 74, y: 454),
            ])
            let qTR = polygonPath([
                CGPoint(x: 950, y: 716),
                CGPoint(x: 532, y: 716),
                CGPoint(x: 532, y: 586),
                CGPoint(x: 668, y: 500),
                CGPoint(x: 692, y: 454),
                CGPoint(x: 950, y: 454),
            ])
            let qBL = polygonPath([
                CGPoint(x: 74, y: 148),
                CGPoint(x: 492, y: 148),
                CGPoint(x: 492, y: 278),
                CGPoint(x: 356, y: 364),
                CGPoint(x: 332, y: 410),
                CGPoint(x: 74, y: 410),
            ])
            let qBR = polygonPath([
                CGPoint(x: 950, y: 148),
                CGPoint(x: 532, y: 148),
                CGPoint(x: 532, y: 278),
                CGPoint(x: 668, y: 364),
                CGPoint(x: 692, y: 410),
                CGPoint(x: 950, y: 410),
            ])
            let slateTop = [RGB(0x4B5566), RGB(0x2B313D)]
            let slateBot = [RGB(0x363E4D), RGB(0x1C212A)]
            drawChamferedPanel(c, path: qTL, colors: slateTop, start: CGPoint(x: 74, y: 716), end: CGPoint(x: 480, y: 454), highlightColor: RGB(0xB8F0FF, alpha: 0.34), shadowColor: RGB(0x0A0D12, alpha: 0.72), seamWidth: 3.4, brushSeed: 1002)
            drawChamferedPanel(c, path: qTR, colors: slateTop, start: CGPoint(x: 950, y: 716), end: CGPoint(x: 544, y: 454), highlightColor: RGB(0xB8F0FF, alpha: 0.34), shadowColor: RGB(0x0A0D12, alpha: 0.72), seamWidth: 3.4, brushSeed: 1003)
            drawChamferedPanel(c, path: qBL, colors: slateBot, start: CGPoint(x: 74, y: 410), end: CGPoint(x: 480, y: 148), highlightColor: RGB(0xB8F0FF, alpha: 0.30), shadowColor: RGB(0x0A0D12, alpha: 0.78), seamWidth: 3.4, brushSeed: 1004)
            drawChamferedPanel(c, path: qBR, colors: slateBot, start: CGPoint(x: 950, y: 410), end: CGPoint(x: 544, y: 148), highlightColor: RGB(0xB8F0FF, alpha: 0.30), shadowColor: RGB(0x0A0D12, alpha: 0.78), seamWidth: 3.4, brushSeed: 1005)

            // Glowing plasma energy leaking along the four expansion seams
            let leakColor = RGB(0x98F2FF, alpha: 0.90)
            drawPanelSeam(c, points: [CGPoint(x: 74, y: 432), CGPoint(x: 342, y: 432)], width: 4.5, grooveAlpha: 0.25, bevelAlpha: 0.0, glowColor: leakColor)
            drawPanelSeam(c, points: [CGPoint(x: 950, y: 432), CGPoint(x: 682, y: 432)], width: 4.5, grooveAlpha: 0.25, bevelAlpha: 0.0, glowColor: leakColor)
            drawPanelSeam(c, points: [CGPoint(x: 512, y: 716), CGPoint(x: 512, y: 584)], width: 4.5, grooveAlpha: 0.25, bevelAlpha: 0.0, glowColor: leakColor)
            drawPanelSeam(c, points: [CGPoint(x: 512, y: 148), CGPoint(x: 512, y: 280)], width: 4.5, grooveAlpha: 0.25, bevelAlpha: 0.0, glowColor: leakColor)

            // Corner hex bolts on each blast shield
            drawHexBolt(c, center: CGPoint(x: 138, y: 654), radius: 11.5, metalColor: 0x8F9BA8)
            drawHexBolt(c, center: CGPoint(x: 886, y: 654), radius: 11.5, metalColor: 0x8F9BA8)
            drawHexBolt(c, center: CGPoint(x: 138, y: 210), radius: 11.5, metalColor: 0x8F9BA8)
            drawHexBolt(c, center: CGPoint(x: 886, y: 210), radius: 11.5, metalColor: 0x8F9BA8)

            // Dramatic multi-ring white-cyan repulsor energy bloom radiating outward
            drawEnergyGlow(c, center: ctr, radius: 220, coreColor: RGB(0xFFFFFF), midColor: RGB(0x98EEFF), outerColor: RGB(0x28AEFF), intensity: 1.0)

            let ringSpecs: [(r: CGFloat, lw: CGFloat, color: RGB, glow: RGB)] = [
                (158, 5.0, RGB(0x64DCFF, alpha: 0.72), RGB(0x20A6FF)),
                (122, 8.0, RGB(0x9CEEFF, alpha: 0.88), RGB(0x30C0FF)),
                (86, 11.5, RGB(0xD8FAFF, alpha: 0.96), RGB(0x62DCFF)),
                (52, 8.0, RGB(0xFFFFFF), RGB(0xA4F2FF)),
            ]
            for spec in ringSpecs {
                c.saveGState()
                c.setShadow(offset: .zero, blur: 22, color: spec.glow.cg)
                c.addEllipse(in: CGRect(x: ctr.x - spec.r, y: ctr.y - spec.r, width: spec.r * 2, height: spec.r * 2))
                c.setStrokeColor(spec.color.cg)
                c.setLineWidth(spec.lw)
                c.strokePath()
                c.restoreGState()
            }

            // Soft radial flare rays
            c.saveGState()
            c.setBlendMode(.screen)
            c.setLineCap(.round)
            for i in 0..<8 {
                let a = CGFloat(i) * (CGFloat.pi * 0.25)
                let outerR: CGFloat = (i % 2 == 0) ? 210 : 148
                c.setStrokeColor(RGB(0xE8FCFF, alpha: (i % 2 == 0) ? 0.55 : 0.34).cg)
                c.setLineWidth((i % 2 == 0) ? 4.0 : 2.5)
                c.move(to: CGPoint(x: ctr.x + cos(a) * 40, y: ctr.y + sin(a) * 40))
                c.addLine(to: CGPoint(x: ctr.x + cos(a) * outerR, y: ctr.y + sin(a) * outerR))
                c.strokePath()
            }
            c.restoreGState()

            // White-hot plasma core center
            c.saveGState()
            c.setShadow(offset: .zero, blur: 26, color: RGB(0x88EEFF).cg)
            c.addEllipse(in: CGRect(x: ctr.x - 42, y: ctr.y - 42, width: 84, height: 84))
            c.clip()
            drawRadialGradient(c, colors: [RGB(0xFFFFFF), RGB(0xFFFFFF), RGB(0x98EEFF)], center: ctr, radius: 44)
            c.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - Cover Renderer (1200x720 dark brushed steel)

    private static func renderArmoredCover(images: [CGImage]) -> CGImage {
        let w = 1200
        let h = 720
        let rect = CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h))
        let ctx = makeRectContext(width: w, height: h)

        drawLinearGradient(
            ctx,
            colors: [RGB(0x2F3642), RGB(0x1B2028), RGB(0x0E1116)],
            locations: [0.0, 0.52, 1.0],
            start: CGPoint(x: 0, y: CGFloat(h)),
            end: CGPoint(x: CGFloat(w), y: 0)
        )
        drawBrushedMetal(ctx, rect: rect, opacity: 0.085, seed: 11101, horizontal: true, streakCount: 380)

        // Subtle machined architectural panel lines across backdrop
        drawPanelSeam(ctx, points: [CGPoint(x: 0, y: 616), CGPoint(x: 240, y: 616), CGPoint(x: 320, y: 720)], width: 2.5, grooveAlpha: 0.55, bevelAlpha: 0.14)
        drawPanelSeam(ctx, points: [CGPoint(x: 1200, y: 110), CGPoint(x: 940, y: 110), CGPoint(x: 850, y: 0)], width: 2.5, grooveAlpha: 0.55, bevelAlpha: 0.14)

        // Corner industrial bolts on backdrop plate
        drawHexBolt(ctx, center: CGPoint(x: 42, y: 678), radius: 10, metalColor: 0x626C7A)
        drawHexBolt(ctx, center: CGPoint(x: 1158, y: 678), radius: 10, metalColor: 0x626C7A)
        drawHexBolt(ctx, center: CGPoint(x: 42, y: 42), radius: 10, metalColor: 0x626C7A)
        drawHexBolt(ctx, center: CGPoint(x: 1158, y: 42), radius: 10, metalColor: 0x626C7A)

        // Dual ambient glows matching cyan core & crimson alloy warmth
        drawRadialGradient(
            ctx,
            colors: [RGB(0x38CCFF, alpha: 0.28), RGB(0x38CCFF, alpha: 0.0)],
            center: CGPoint(x: 820, y: 410),
            radius: 430
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xD42A32, alpha: 0.26), RGB(0xD42A32, alpha: 0.0)],
            center: CGPoint(x: 590, y: 340),
            radius: 420
        )

        // Fanning titanium (left), hud (right), crimson (center)
        let placements: [(x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
            (310, 326, 392, 0.14),
            (890, 326, 392, -0.14),
            (600, 358, 456, 0.0),
        ]
        for (idx, p) in placements.enumerated() where idx < images.count {
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: p.y)
            ctx.rotate(by: p.angle)
            ctx.setShadow(offset: CGSize(width: 0, height: -22), blur: 40, color: RGB(0x000000, alpha: 0.48).cg)
            ctx.draw(images[idx], in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
            ctx.restoreGState()
        }

        addSubtleNoise(ctx, rect: rect, opacity: 0.035, seed: 11111)
        return ctx.makeImage()!
    }
}
