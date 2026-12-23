import AppKit
import CoreGraphics
import Foundation

enum IronManSuitsB {
    private static let packID = "pack-iron-man-suits"
    private static let categoryName = "Iron Man Suits"

    private struct IconDef {
        let id: String
        let name: String
        let render: () -> CGImage
    }

    static func generate(
        resourcesDir: URL,
        coversDir: URL,
        mark3: CGImage?,
        mark6: CGImage?,
        mark85: CGImage?
    ) throws -> PackOutput {
        let defs: [IconDef] = [
            IconDef(id: "im-mark-35", name: "Mark XXXV Red Snapper", render: renderMark35),
            IconDef(id: "im-mark-38", name: "Mark XXXVIII Igor", render: renderMark38),
            IconDef(id: "im-mark-39", name: "Mark XXXIX Starboost", render: renderMark39),
            IconDef(id: "im-mark-41", name: "Mark XLI Bones", render: renderMark41),
            IconDef(id: "im-mark-42", name: "Mark XLII", render: renderMark42),
            IconDef(id: "im-mark-43", name: "Mark XLIII", render: renderMark43),
            IconDef(id: "im-mark-44", name: "Mark XLIV Hulkbuster", render: renderMark44),
            IconDef(id: "im-mark-46", name: "Mark XLVI", render: renderMark46),
            IconDef(id: "im-mark-50", name: "Mark L Bleeding Edge", render: renderMark50),
            IconDef(id: "im-mark-85", name: "Mark LXXXV", render: renderMark85),
        ]

        let iconDir = resourcesDir.appendingPathComponent("IconPacks/IronManSuits")
        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for def in defs {
            let image = def.render()
            try savePNG(image, to: iconDir.appendingPathComponent("\(def.id).png"))

            specs.append(IconSpec(
                id: def.id,
                name: def.name,
                category: categoryName,
                packID: packID,
                imagePath: "IconPacks/IronManSuits/\(def.id).png",
                isPaid: true
            ))
            rendered.append((def.id, image))
            byID[def.id] = image
        }

        let leftHero = mark6 ?? byID["im-mark-42"]
        let rightHero = mark85 ?? byID["im-mark-85"] ?? byID["im-mark-44"]
        let centerHero = mark3 ?? byID["im-mark-44"] ?? byID["im-mark-85"]
        let coverImages = [leftHero, rightHero, centerHero].compactMap { $0 }

        let cover = renderIronManCover(images: coverImages)
        try savePNG(cover, to: coversDir.appendingPathComponent("iron-man-suits-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: categoryName,
            description: "Twenty iconic armor folders spanning Mark I to Mark LXXXV, Hulkbuster, Silver Centurion, Starboost, and more.",
            coverImagePath: "IconPacks/Covers/iron-man-suits-cover.png",
            isPaid: true,
            sortOrder: 31
        )

        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Shared Geometry & Utility Helpers

    private static let rtCenter = CGPoint(x: 512, y: 438)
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

    private static func nextRand(_ state: inout UInt64) -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((state >> 40) & 0xFFFFFF) / CGFloat(0x1000000)
    }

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
        let start = CGPoint(
            x: (points[count - 1].x + points[0].x) * 0.5,
            y: (points[count - 1].y + points[0].y) * 0.5
        )
        p.move(to: start)
        for i in 0..<count {
            let curr = points[i]
            let next = points[(i + 1) % count]
            p.addArc(tangent1End: curr, tangent2End: next, radius: radius)
        }
        p.closeSubpath()
        return p
    }

    private static func circlePath(center: CGPoint, radius: CGFloat) -> CGPath {
        CGPath(
            ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2),
            transform: nil
        )
    }

    private static func ringPath(center: CGPoint, outerRadius: CGFloat, innerRadius: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.addEllipse(in: CGRect(
            x: center.x - outerRadius,
            y: center.y - outerRadius,
            width: outerRadius * 2,
            height: outerRadius * 2
        ))
        p.addEllipse(in: CGRect(
            x: center.x - innerRadius,
            y: center.y - innerRadius,
            width: innerRadius * 2,
            height: innerRadius * 2
        ))
        return p
    }

    private static func regularPolygonPath(center: CGPoint, radius: CGFloat, sides: Int, rotation: CGFloat = 0) -> CGPath {
        var pts: [CGPoint] = []
        for i in 0..<sides {
            let a = rotation + (CGFloat(i) / CGFloat(sides)) * (.pi * 2)
            pts.append(CGPoint(x: center.x + cos(a) * radius, y: center.y + sin(a) * radius))
        }
        return polygonPath(pts)
    }

    private static func roundedRegularPolygonPath(
        center: CGPoint,
        radius: CGFloat,
        sides: Int,
        rotation: CGFloat = 0,
        cornerRadius: CGFloat = 14
    ) -> CGPath {
        var pts: [CGPoint] = []
        for i in 0..<sides {
            let a = rotation + (CGFloat(i) / CGFloat(sides)) * (.pi * 2)
            pts.append(CGPoint(x: center.x + cos(a) * radius, y: center.y + sin(a) * radius))
        }
        return roundedPolygonPath(pts, radius: cornerRadius)
    }

    private static func sectorArcPath(
        center: CGPoint,
        outerRadius: CGFloat,
        innerRadius: CGFloat,
        startAngle: CGFloat,
        endAngle: CGFloat
    ) -> CGPath {
        let p = CGMutablePath()
        p.addArc(center: center, radius: outerRadius, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        p.addArc(center: center, radius: innerRadius, startAngle: endAngle, endAngle: startAngle, clockwise: true)
        p.closeSubpath()
        return p
    }

    private static func capsulePath(from p0: CGPoint, to p1: CGPoint, thickness: CGFloat) -> CGPath {
        let dx = p1.x - p0.x
        let dy = p1.y - p0.y
        let len = hypot(dx, dy)
        let angle = atan2(dy, dx)
        let rect = CGRect(x: -thickness * 0.5, y: -thickness * 0.5, width: len + thickness, height: thickness)
        var t = CGAffineTransform(translationX: p0.x, y: p0.y).rotated(by: angle)
        return CGPath(roundedRect: rect, cornerWidth: thickness * 0.5, cornerHeight: thickness * 0.5, transform: &t)
    }

    private static func mirrorX(_ points: [CGPoint], around axis: CGFloat = 512) -> [CGPoint] {
        points.map { CGPoint(x: axis * 2 - $0.x, y: $0.y) }
    }

    // MARK: - Procedural Metal & Surface Finishes

    private static func drawBrushedMetal(
        _ ctx: CGContext,
        rect: CGRect,
        opacity: CGFloat = 0.085,
        seed: UInt64 = 101,
        horizontal: Bool = true,
        streaks: Int = 250
    ) {
        ctx.saveGState()
        ctx.clip(to: rect)
        var s = seed &+ 0x9E3779B97F4A7C15
        for _ in 0..<streaks {
            let bright = nextRand(&s) > 0.48
            let alpha = opacity * (0.24 + nextRand(&s) * 0.92)
            ctx.setStrokeColor(RGB(bright ? 0xFFFFFF : 0x000000, alpha: alpha).cg)
            ctx.setLineWidth(0.6 + nextRand(&s) * 1.7)
            if horizontal {
                let y = rect.minY + nextRand(&s) * rect.height
                let len = rect.width * (0.25 + nextRand(&s) * 0.9)
                let x0 = rect.minX - len * 0.2 + nextRand(&s) * rect.width * 0.72
                ctx.move(to: CGPoint(x: x0, y: y))
                ctx.addLine(to: CGPoint(x: x0 + len, y: y))
            } else {
                let x = rect.minX + nextRand(&s) * rect.width
                let len = rect.height * (0.25 + nextRand(&s) * 0.9)
                let y0 = rect.minY - len * 0.2 + nextRand(&s) * rect.height * 0.72
                ctx.move(to: CGPoint(x: x, y: y0))
                ctx.addLine(to: CGPoint(x: x, y: y0 + len))
            }
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawRadialLathe(
        _ ctx: CGContext,
        center: CGPoint,
        innerRadius: CGFloat,
        outerRadius: CGFloat,
        rings: Int = 40,
        opacity: CGFloat = 0.12,
        seed: UInt64 = 77
    ) {
        ctx.saveGState()
        var s = seed &+ 0x517CC1B727220A95
        let step = (outerRadius - innerRadius) / CGFloat(max(1, rings))
        for i in 0..<rings {
            let r = innerRadius + (CGFloat(i) + 0.5) * step
            let bright = nextRand(&s) > 0.45
            ctx.setStrokeColor(RGB(bright ? 0xFFFFFF : 0x000000, alpha: opacity * (0.2 + nextRand(&s) * 0.85)).cg)
            ctx.setLineWidth(0.7 + nextRand(&s) * 1.2)
            ctx.addPath(circlePath(center: center, radius: r))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawNanoHexMesh(
        _ ctx: CGContext,
        rect: CGRect,
        hexRadius: CGFloat = 18,
        strokeColor: RGB = RGB(0xFFFFFF, alpha: 0.08),
        lineWidth: CGFloat = 1.0
    ) {
        ctx.saveGState()
        ctx.clip(to: rect)
        ctx.setStrokeColor(strokeColor.cg)
        ctx.setLineWidth(lineWidth)
        let dx = hexRadius * 1.5
        let dy = hexRadius * sqrt(3.0)
        var col = 0
        var x = rect.minX - hexRadius
        while x < rect.maxX + hexRadius * 2 {
            let yOffset: CGFloat = (col % 2 == 0) ? 0 : dy * 0.5
            var y = rect.minY - hexRadius + yOffset
            while y < rect.maxY + hexRadius * 2 {
                ctx.addPath(regularPolygonPath(center: CGPoint(x: x, y: y), radius: hexRadius, sides: 6, rotation: 0))
                y += dy
            }
            x += dx
            col += 1
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawClearcoatSheen(
        _ ctx: CGContext,
        path: CGPath,
        rect: CGRect,
        alpha: CGFloat = 0.22,
        tilt: CGFloat = 0.42
    ) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        let start = CGPoint(x: rect.minX + rect.width * 0.08, y: rect.maxY)
        let end = CGPoint(x: rect.minX + rect.width * (0.08 + tilt), y: rect.minY)
        drawLinearGradient(
            ctx,
            colors: [
                RGB(0xFFFFFF, alpha: 0.0),
                RGB(0xFFFFFF, alpha: alpha * 0.42),
                RGB(0xFFFFFF, alpha: alpha),
                RGB(0xFFFFFF, alpha: alpha * 0.14),
                RGB(0xFFFFFF, alpha: 0.0),
            ],
            locations: [0.0, 0.24, 0.36, 0.48, 0.72],
            start: start,
            end: end
        )
        ctx.restoreGState()
    }

    private static func drawEdgeScuffs(
        _ ctx: CGContext,
        rect: CGRect,
        count: Int = 24,
        opacity: CGFloat = 0.16,
        seed: UInt64 = 44
    ) {
        ctx.saveGState()
        ctx.clip(to: rect)
        var s = seed &+ 0xF00DCAFE12345678
        ctx.setLineCap(.round)
        for _ in 0..<count {
            let x = rect.minX + nextRand(&s) * rect.width
            let y = rect.minY + nextRand(&s) * rect.height
            let angle = nextRand(&s) * .pi
            let len = 8 + nextRand(&s) * 28
            ctx.setStrokeColor(RGB(0xE8EEF6, alpha: opacity * (0.35 + nextRand(&s) * 0.65)).cg)
            ctx.setLineWidth(0.8 + nextRand(&s) * 1.4)
            ctx.move(to: CGPoint(x: x, y: y))
            ctx.addLine(to: CGPoint(x: x + cos(angle) * len, y: y + sin(angle) * len))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawHazardStripes(
        _ ctx: CGContext,
        in path: CGPath,
        bounds: CGRect,
        yellowTop: RGB = RGB(0xF8C928),
        yellowBottom: RGB = RGB(0xCF9106),
        stripeWidth: CGFloat = 18,
        angleRight: Bool = true
    ) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()

        drawLinearGradient(
            ctx,
            colors: [yellowTop, yellowBottom],
            start: CGPoint(x: bounds.midX, y: bounds.maxY),
            end: CGPoint(x: bounds.midX, y: bounds.minY)
        )

        ctx.setFillColor(RGB(0x181A1F).cg)
        let span = bounds.width + bounds.height * 2
        var offset: CGFloat = -bounds.height
        while offset < span {
            let p: CGPath
            if angleRight {
                p = polygonPath([
                    CGPoint(x: bounds.minX + offset, y: bounds.minY - 8),
                    CGPoint(x: bounds.minX + offset + stripeWidth, y: bounds.minY - 8),
                    CGPoint(x: bounds.minX + offset + stripeWidth + bounds.height, y: bounds.maxY + 8),
                    CGPoint(x: bounds.minX + offset + bounds.height, y: bounds.maxY + 8),
                ])
            } else {
                p = polygonPath([
                    CGPoint(x: bounds.minX + offset, y: bounds.minY - 8),
                    CGPoint(x: bounds.minX + offset + stripeWidth, y: bounds.minY - 8),
                    CGPoint(x: bounds.minX + offset + stripeWidth - bounds.height, y: bounds.maxY + 8),
                    CGPoint(x: bounds.minX + offset - bounds.height, y: bounds.maxY + 8),
                ])
            }
            ctx.addPath(p)
            ctx.fillPath()
            offset += stripeWidth * 2.0
        }

        // Recessed top/bottom inner vignette
        drawLinearGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.44), RGB(0x000000, alpha: 0.0), RGB(0xFFFFFF, alpha: 0.16)],
            locations: [0.0, 0.25, 1.0],
            start: CGPoint(x: bounds.midX, y: bounds.maxY),
            end: CGPoint(x: bounds.midX, y: bounds.minY)
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.72).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - Machined Panel, Seam & Bolt Primitives

    private static func drawPanelSeam(
        _ ctx: CGContext,
        points: [CGPoint],
        width: CGFloat = 4.0,
        grooveAlpha: CGFloat = 0.72,
        bevelAlpha: CGFloat = 0.30,
        bevelOffset: CGSize = CGSize(width: 1.5, height: -2.0),
        close: Bool = false
    ) {
        let base = polygonPath(points, close: close)
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.translateBy(x: bevelOffset.width, y: bevelOffset.height)
        ctx.addPath(base)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: bevelAlpha).cg)
        ctx.setLineWidth(max(1.2, width * 0.55))
        ctx.strokePath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.addPath(base)
        ctx.setStrokeColor(RGB(0x000000, alpha: grooveAlpha).cg)
        ctx.setLineWidth(width)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawCurvedSeam(
        _ ctx: CGContext,
        path: CGPath,
        width: CGFloat = 4.0,
        grooveColor: RGB = RGB(0x000000, alpha: 0.70),
        bevelColor: RGB = RGB(0xFFFFFF, alpha: 0.28),
        bevelOffset: CGSize = CGSize(width: 0, height: -2.2)
    ) {
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.translateBy(x: bevelOffset.width, y: bevelOffset.height)
        ctx.addPath(path)
        ctx.setStrokeColor(bevelColor.cg)
        ctx.setLineWidth(max(1.2, width * 0.52))
        ctx.strokePath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.addPath(path)
        ctx.setStrokeColor(grooveColor.cg)
        ctx.setLineWidth(width)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawChamferPlate(
        _ ctx: CGContext,
        path: CGPath,
        colors: [RGB],
        locations: [CGFloat]? = nil,
        start: CGPoint,
        end: CGPoint,
        shadowColor: RGB = RGB(0x000000, alpha: 0.52),
        shadowOffset: CGSize = CGSize(width: 0, height: -5),
        shadowBlur: CGFloat = 12,
        rimColor: RGB = RGB(0xFFFFFF, alpha: 0.34),
        rimWidth: CGFloat = 2.0,
        grooveColor: RGB = RGB(0x000000, alpha: 0.72),
        grooveWidth: CGFloat = 3.2,
        texture: ((CGContext) -> Void)? = nil
    ) {
        // Outer cast shadow
        ctx.saveGState()
        ctx.setShadow(offset: shadowOffset, blur: shadowBlur, color: shadowColor.cg)
        ctx.addPath(path)
        ctx.setFillColor(colors.first?.cg ?? RGB(0x333333).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Gradient fill + texture clipped inside plate
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(ctx, colors: colors, locations: locations, start: start, end: end)
        texture?(ctx)

        // Subtle inner highlight stroke along top-left bevel
        ctx.translateBy(x: 1.0, y: -1.8)
        ctx.addPath(path)
        ctx.setStrokeColor(rimColor.cg)
        ctx.setLineWidth(rimWidth)
        ctx.strokePath()
        ctx.restoreGState()

        // Crisp outer seam groove
        if grooveWidth > 0 {
            ctx.saveGState()
            ctx.addPath(path)
            ctx.setStrokeColor(grooveColor.cg)
            ctx.setLineWidth(grooveWidth)
            ctx.setLineJoin(.round)
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    private static func drawHexBolt(
        _ ctx: CGContext,
        center: CGPoint,
        radius: CGFloat,
        metal: RGB = RGB(0x9BA3B0),
        recessed: Bool = true
    ) {
        if recessed {
            ctx.saveGState()
            ctx.addPath(circlePath(center: center, radius: radius * 1.28))
            ctx.setFillColor(RGB(0x000000, alpha: 0.54).cg)
            ctx.fillPath()
            ctx.addPath(circlePath(center: center, radius: radius * 1.28))
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.14).cg)
            ctx.setLineWidth(1.2)
            ctx.strokePath()
            ctx.restoreGState()
        }

        let head = regularPolygonPath(center: center, radius: radius, sides: 6, rotation: .pi / 6)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -1.5), blur: 3, color: RGB(0x000000, alpha: 0.5).cg)
        ctx.addPath(head)
        ctx.setFillColor(metal.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(head)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [
                metal.blended(with: RGB(0xFFFFFF), amount: 0.48),
                metal,
                metal.blended(with: RGB(0x000000), amount: 0.56),
            ],
            start: CGPoint(x: center.x - radius, y: center.y + radius),
            end: CGPoint(x: center.x + radius, y: center.y - radius)
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(head)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.30).cg)
        ctx.setLineWidth(1.1)
        ctx.strokePath()
        ctx.addPath(regularPolygonPath(center: center, radius: radius * 0.44, sides: 6, rotation: .pi / 6))
        ctx.setFillColor(RGB(0x000000, alpha: 0.48).cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawHydraulicPiston(
        _ ctx: CGContext,
        from p0: CGPoint,
        to p1: CGPoint,
        width: CGFloat,
        barrelColor: RGB,
        rodColor: RGB = RGB(0xE8EEF5),
        barrelFraction: CGFloat = 0.54
    ) {
        let dx = p1.x - p0.x
        let dy = p1.y - p0.y
        let len = hypot(dx, dy)
        let angle = atan2(dy, dx)

        ctx.saveGState()
        ctx.translateBy(x: p0.x, y: p0.y)
        ctx.rotate(by: angle)

        // Inner chrome rod shadow & rod
        let rodRect = CGRect(x: 0, y: -width * 0.30, width: len, height: width * 0.60)
        let rodPath = CGPath(roundedRect: rodRect, cornerWidth: width * 0.25, cornerHeight: width * 0.25, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: RGB(0x000000, alpha: 0.58).cg)
        ctx.addPath(rodPath)
        ctx.setFillColor(rodColor.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(rodPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [
                rodColor.blended(with: RGB(0x000000), amount: 0.48),
                rodColor.blended(with: RGB(0xFFFFFF), amount: 0.35),
                rodColor.blended(with: RGB(0x000000), amount: 0.55),
            ],
            locations: [0.0, 0.38, 1.0],
            start: CGPoint(x: 0, y: rodRect.maxY),
            end: CGPoint(x: 0, y: rodRect.minY)
        )
        ctx.restoreGState()

        // Ribbed metallic sleeve barrel
        let bLen = len * barrelFraction
        let bRect = CGRect(x: 0, y: -width * 0.5, width: bLen, height: width)
        let bPath = CGPath(roundedRect: bRect, cornerWidth: width * 0.16, cornerHeight: width * 0.16, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: RGB(0x000000, alpha: 0.55).cg)
        ctx.addPath(bPath)
        ctx.setFillColor(barrelColor.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [
                barrelColor.blended(with: RGB(0x000000), amount: 0.38),
                barrelColor.blended(with: RGB(0xFFFFFF), amount: 0.42),
                barrelColor,
                barrelColor.blended(with: RGB(0x000000), amount: 0.62),
            ],
            locations: [0.0, 0.30, 0.58, 1.0],
            start: CGPoint(x: 0, y: bRect.maxY),
            end: CGPoint(x: 0, y: bRect.minY)
        )
        // Compression collar bands
        var rx: CGFloat = bLen * 0.22
        while rx < bLen - 8 {
            ctx.setFillColor(RGB(0x000000, alpha: 0.42).cg)
            ctx.fill(CGRect(x: rx, y: -width * 0.5, width: 3.5, height: width))
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.25).cg)
            ctx.fill(CGRect(x: rx + 3.5, y: -width * 0.5, width: 2.0, height: width))
            rx += 18
        }
        ctx.restoreGState()

        // Heavy end collar ring
        let collar = CGRect(x: bLen - 10, y: -width * 0.58, width: 14, height: width * 1.16)
        let collarPath = CGPath(roundedRect: collar, cornerWidth: 4, cornerHeight: 4, transform: nil)
        ctx.saveGState()
        ctx.addPath(collarPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x454B56), RGB(0xAEB6C2), RGB(0x282C33)],
            start: CGPoint(x: collar.midX, y: collar.maxY),
            end: CGPoint(x: collar.midX, y: collar.minY)
        )
        ctx.restoreGState()

        // Clevis pivot caps at ends
        drawHexBolt(ctx, center: CGPoint(x: 8, y: 0), radius: width * 0.30, metal: barrelColor.blended(with: RGB(0xFFFFFF), amount: 0.25), recessed: true)
        drawHexBolt(ctx, center: CGPoint(x: len - 8, y: 0), radius: width * 0.28, metal: RGB(0xB8C0CB), recessed: true)

        ctx.restoreGState()
    }

    // MARK: - Glowing LED & Arc Reactor Library

    private static func drawGlowingLED(
        _ ctx: CGContext,
        from p0: CGPoint,
        to p1: CGPoint,
        width: CGFloat = 10,
        glowColor: RGB = RGB(0x5AE6FF),
        coreColor: RGB = RGB(0xF2FDFF),
        trayPadding: CGFloat = 5.0
    ) {
        // Recessed dark armor tray
        let tray = capsulePath(from: p0, to: p1, thickness: width + trayPadding * 2)
        ctx.saveGState()
        ctx.addPath(tray)
        ctx.setFillColor(RGB(0x05080D, alpha: 0.88).cg)
        ctx.fillPath()
        ctx.addPath(tray)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.16).cg)
        ctx.setLineWidth(1.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Wide ambient glow bloom
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setShadow(offset: .zero, blur: width * 2.2, color: glowColor.alpha(0.95).cg)
        ctx.setStrokeColor(glowColor.alpha(0.85).cg)
        ctx.setLineWidth(width * 1.15)
        ctx.move(to: p0)
        ctx.addLine(to: p1)
        ctx.strokePath()
        ctx.restoreGState()

        // Bright cyan lens body
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setStrokeColor(glowColor.blended(with: coreColor, amount: 0.52).cg)
        ctx.setLineWidth(width * 0.78)
        ctx.move(to: p0)
        ctx.addLine(to: p1)
        ctx.strokePath()

        // White-hot inner filament
        ctx.setStrokeColor(coreColor.cg)
        ctx.setLineWidth(max(2.0, width * 0.36))
        ctx.move(to: p0)
        ctx.addLine(to: p1)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawCircularRT(
        _ ctx: CGContext,
        center: CGPoint,
        outerRadius: CGFloat,
        bezelOuter: RGB,
        bezelInner: RGB,
        glowColor: RGB = RGB(0x4CD9FF),
        coreTint: RGB = RGB(0xF6FDFF),
        segments: Int = 10,
        boltCount: Int = 0,
        boltColor: RGB = RGB(0x9BA3B0),
        cageBars: Int = 0,
        clampTabs: Int = 0
    ) {
        // Wide ambient energy bounce onto surrounding chest armor
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: outerRadius * 2.2))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [glowColor.alpha(0.32), glowColor.alpha(0.10), glowColor.alpha(0.0)],
            center: center,
            radius: outerRadius * 2.2
        )
        ctx.restoreGState()

        // Deep recessed socket shadow
        let socketR = outerRadius * 1.13
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: socketR))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.85), RGB(0x000000, alpha: 0.35), RGB(0x000000, alpha: 0.0)],
            center: center,
            radius: socketR
        )
        ctx.restoreGState()

        // Outer metallic bezel flange
        let bezelPath = circlePath(center: center, radius: outerRadius)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 14, color: RGB(0x000000, alpha: 0.65).cg)
        ctx.addPath(bezelPath)
        ctx.setFillColor(bezelOuter.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bezelPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [
                bezelOuter.blended(with: RGB(0xFFFFFF), amount: 0.36),
                bezelOuter,
                bezelOuter.blended(with: RGB(0x000000), amount: 0.52),
            ],
            start: CGPoint(x: center.x - outerRadius * 0.7, y: center.y + outerRadius * 0.85),
            end: CGPoint(x: center.x + outerRadius * 0.7, y: center.y - outerRadius * 0.85)
        )
        drawRadialLathe(ctx, center: center, innerRadius: outerRadius * 0.66, outerRadius: outerRadius, rings: 26, opacity: 0.14, seed: 303)
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bezelPath)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.28).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Inner chamfered collar ring
        let midR = outerRadius * 0.83
        let midRing = ringPath(center: center, outerRadius: midR, innerRadius: outerRadius * 0.71)
        ctx.saveGState()
        ctx.addPath(midRing)
        ctx.clip(using: .evenOdd)
        drawLinearGradient(
            ctx,
            colors: [
                bezelInner.blended(with: RGB(0x000000), amount: 0.45),
                bezelInner.blended(with: RGB(0xFFFFFF), amount: 0.35),
                bezelInner.blended(with: RGB(0x000000), amount: 0.35),
            ],
            start: CGPoint(x: center.x - midR, y: center.y + midR),
            end: CGPoint(x: center.x + midR, y: center.y - midR)
        )
        ctx.restoreGState()

        // Dark glowing glass chamber
        let lensR = outerRadius * 0.72
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: lensR))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [coreTint, glowColor.blended(with: coreTint, amount: 0.48), glowColor, glowColor.blended(with: RGB(0x06192C), amount: 0.74)],
            center: center,
            radius: lensR
        )

        // Glowing segmented palladium/arc coil ring
        let coilOuter = lensR * 0.90
        let coilInner = lensR * 0.60
        let gap: CGFloat = 0.09
        for i in 0..<segments {
            let a0 = (CGFloat(i) / CGFloat(segments)) * (.pi * 2) + gap
            let a1 = (CGFloat(i + 1) / CGFloat(segments)) * (.pi * 2) - gap
            let seg = sectorArcPath(center: center, outerRadius: coilOuter, innerRadius: coilInner, startAngle: a0, endAngle: a1)
            ctx.saveGState()
            ctx.addPath(seg)
            ctx.setFillColor(RGB(0x0B2438, alpha: 0.56).cg)
            ctx.fillPath()
            ctx.addPath(seg)
            ctx.setStrokeColor(coreTint.alpha(0.68).cg)
            ctx.setLineWidth(1.6)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Crisp dark machined divider spokes
        ctx.setStrokeColor(RGB(0x0A1C2B, alpha: 0.72).cg)
        ctx.setLineWidth(3.2)
        for i in 0..<segments {
            let a = (CGFloat(i) / CGFloat(segments)) * (.pi * 2)
            ctx.move(to: CGPoint(x: center.x + cos(a) * (lensR * 0.46), y: center.y + sin(a) * (lensR * 0.46)))
            ctx.addLine(to: CGPoint(x: center.x + cos(a) * lensR, y: center.y + sin(a) * lensR))
        }
        ctx.strokePath()

        // Inner ring filament glow
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 18, color: glowColor.cg)
        ctx.addPath(circlePath(center: center, radius: lensR * 0.52))
        ctx.setStrokeColor(coreTint.cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()
        ctx.restoreGState()

        // White-hot reactor core
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: lensR * 0.46))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF), coreTint, glowColor],
            center: center,
            radius: lensR * 0.48
        )
        ctx.restoreGState()

        // Curved lens specular reflection
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - lensR * 0.62, y: center.y + lensR * 0.16, width: lensR * 1.24, height: lensR * 0.54))
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.36), RGB(0xFFFFFF, alpha: 0.0)],
            start: CGPoint(x: center.x, y: center.y + lensR * 0.70),
            end: CGPoint(x: center.x, y: center.y + lensR * 0.16)
        )
        ctx.restoreGState()

        ctx.restoreGState() // end lens clip

        // Optional bezel hex bolts
        if boltCount > 0 {
            let br = outerRadius * 0.91
            for i in 0..<boltCount {
                let a = (CGFloat(i) / CGFloat(boltCount)) * (.pi * 2) + .pi / CGFloat(boltCount)
                drawHexBolt(
                    ctx,
                    center: CGPoint(x: center.x + cos(a) * br, y: center.y + sin(a) * br),
                    radius: max(5.5, outerRadius * 0.068),
                    metal: boltColor,
                    recessed: true
                )
            }
        }

        // Optional armored cage ribs (Mark XXXVIII Igor)
        if cageBars > 0 {
            ctx.saveGState()
            for i in 0..<cageBars {
                let a = (CGFloat(i) / CGFloat(cageBars)) * (.pi * 2) + .pi / 4
                let p0 = CGPoint(x: center.x + cos(a) * (lensR * 0.36), y: center.y + sin(a) * (lensR * 0.36))
                let p1 = CGPoint(x: center.x + cos(a) * (outerRadius * 0.98), y: center.y + sin(a) * (outerRadius * 0.98))
                let rib = capsulePath(from: p0, to: p1, thickness: outerRadius * 0.12)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 6, color: RGB(0x000000, alpha: 0.72).cg)
                ctx.addPath(rib)
                ctx.setFillColor(RGB(0x525A66).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(rib)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xB8C1CC), RGB(0x636C79), RGB(0x2B3038)],
                    start: CGPoint(x: p0.x, y: p0.y + 18),
                    end: CGPoint(x: p1.x, y: p1.y - 18)
                )
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(rib)
                ctx.setStrokeColor(RGB(0x000000, alpha: 0.7).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()
            }
            // Inner guard ring holding cage ribs together
            let innerGuard = ringPath(center: center, outerRadius: lensR * 0.44, innerRadius: lensR * 0.30)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 6, color: RGB(0x000000, alpha: 0.65).cg)
            ctx.addPath(innerGuard)
            ctx.setFillColor(RGB(0x707885).cg)
            ctx.fillPath(using: .evenOdd)
            ctx.restoreGState()
            ctx.addPath(innerGuard)
            ctx.setStrokeColor(RGB(0xDCE4ED, alpha: 0.32).cg)
            ctx.setLineWidth(1.4)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Optional radial clamping tabs (Mark XXXV Red Snapper)
        if clampTabs > 0 {
            for i in 0..<clampTabs {
                let a = (CGFloat(i) / CGFloat(clampTabs)) * (.pi * 2) + .pi / 4
                ctx.saveGState()
                ctx.translateBy(x: center.x + cos(a) * (outerRadius * 0.87), y: center.y + sin(a) * (outerRadius * 0.87))
                ctx.rotate(by: a)
                let tab = polygonPath([
                    CGPoint(x: -outerRadius * 0.24, y: -11),
                    CGPoint(x: outerRadius * 0.22, y: -19),
                    CGPoint(x: outerRadius * 0.22, y: 19),
                    CGPoint(x: -outerRadius * 0.24, y: 11),
                ])
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 6, color: RGB(0x000000, alpha: 0.6).cg)
                ctx.addPath(tab)
                ctx.setFillColor(RGB(0x9BA3AD).cg)
                ctx.fillPath()
                ctx.restoreGState()
                ctx.saveGState()
                ctx.addPath(tab)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xD8DFE8), RGB(0x7B838E), RGB(0x3D434D)],
                    start: CGPoint(x: 0, y: 19),
                    end: CGPoint(x: 0, y: -19)
                )
                ctx.restoreGState()
                ctx.addPath(tab)
                ctx.setStrokeColor(RGB(0x000000, alpha: 0.68).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()
            }
        }
    }

    // MARK: - Suit Folder Scaffold

    private static func makeSuitFolder(
        backTop: RGB,
        backBottom: RGB,
        frontTop: RGB,
        frontBottom: RGB,
        frontStart: CGPoint = CGPoint(x: 240, y: folderFrontTop),
        frontEnd: CGPoint = CGPoint(x: 780, y: folderBottom),
        insertRect: CGRect = CGRect(x: 132, y: folderFrontTop - 74, width: 760, height: 114),
        insertTop: RGB? = nil,
        insertBottom: RGB? = nil,
        backRimAlpha: CGFloat = 0.28,
        backBorderColor: RGB? = nil,
        backBorderWidth: CGFloat = 2.0,
        frontBorderColor: RGB? = nil,
        frontBorderWidth: CGFloat = 2.0,
        frontTopHighlightAlpha: CGFloat = 0.42,
        frontLipBorderAlpha: CGFloat = 0.16,
        decorateBack: ((CGContext) -> Void)? = nil,
        decorateInsert: ((CGContext, CGRect) -> Void)? = nil,
        decorateFront: (CGContext) -> Void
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
        decorateBack?(ctx)
        ctx.restoreGState()

        if backRimAlpha > 0 {
            drawBackLipRim(ctx, path: back, alpha: backRimAlpha)
        }
        if let bb = backBorderColor {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(bb.cg)
            ctx.setLineWidth(backBorderWidth)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Peeking collar / structural neck-plate insert
        if let iTop = insertTop, let iBottom = insertBottom {
            let sheetPath = CGPath(roundedRect: insertRect, cornerWidth: 24, cornerHeight: 24, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 12, color: RGB(0x000000, alpha: 0.42).cg)
            ctx.addPath(sheetPath)
            ctx.setFillColor(iTop.cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(sheetPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [iTop, iBottom],
                start: CGPoint(x: insertRect.midX, y: insertRect.maxY),
                end: CGPoint(x: insertRect.midX, y: insertRect.minY)
            )
            decorateInsert?(ctx, insertRect)
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(sheetPath)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.24).cg)
            ctx.setLineWidth(1.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Front drop shadow & plate
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(ctx, colors: [frontTop, frontBottom], start: frontStart, end: frontEnd)
        decorateFront(ctx)
        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: frontTopHighlightAlpha, borderAlpha: frontLipBorderAlpha)

        if let fb = frontBorderColor {
            ctx.saveGState()
            ctx.addPath(front)
            ctx.setStrokeColor(fb.cg)
            ctx.setLineWidth(frontBorderWidth)
            ctx.strokePath()
            ctx.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 1. Mark XXXV Red Snapper

    private static func renderMark35() -> CGImage {
        makeSuitFolder(
            backTop: RGB(0x9E1E24),
            backBottom: RGB(0x4E0C10),
            frontTop: RGB(0xA82026),
            frontBottom: RGB(0x520C10),
            insertTop: RGB(0x3B404A),
            insertBottom: RGB(0x1B1E24),
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullRect, opacity: 0.08, seed: 3501, horizontal: true, streaks: 180)
                let tabBand = polygonPath([
                    CGPoint(x: 92, y: 786), CGPoint(x: 376, y: 786),
                    CGPoint(x: 394, y: 816), CGPoint(x: 92, y: 816),
                ])
                drawChamferPlate(
                    ctx,
                    path: tabBand,
                    colors: [RGB(0xD2D8E0), RGB(0x7D8591)],
                    start: CGPoint(x: 240, y: 816),
                    end: CGPoint(x: 240, y: 786),
                    rimWidth: 1.5,
                    grooveWidth: 2.0
                )
            },
            decorateInsert: { ctx, rect in
                drawHazardStripes(
                    ctx,
                    in: CGPath(rect: CGRect(x: rect.minX + 18, y: rect.maxY - 38, width: 220, height: 22), transform: nil),
                    bounds: CGRect(x: rect.minX + 18, y: rect.maxY - 38, width: 220, height: 22),
                    stripeWidth: 16,
                    angleRight: true
                )
                drawHazardStripes(
                    ctx,
                    in: CGPath(rect: CGRect(x: rect.maxX - 238, y: rect.maxY - 38, width: 220, height: 22), transform: nil),
                    bounds: CGRect(x: rect.maxX - 238, y: rect.maxY - 38, width: 220, height: 22),
                    stripeWidth: 16,
                    angleRight: false
                )
                drawBrushedMetal(ctx, rect: rect, opacity: 0.09, seed: 3502, streaks: 60)
            },
            decorateFront: { ctx in
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.085, seed: 3503, horizontal: true, streaks: 260)
                drawEdgeScuffs(ctx, rect: frontRect, count: 20, opacity: 0.14, seed: 3504)

                // Dark recessed industrial sternum bay
                let sternum = roundedPolygonPath([
                    CGPoint(x: 344, y: 716), CGPoint(x: 680, y: 716),
                    CGPoint(x: 640, y: 200), CGPoint(x: 384, y: 200),
                ], radius: 20)
                drawChamferPlate(
                    ctx,
                    path: sternum,
                    colors: [RGB(0x2F343D), RGB(0x16191F)],
                    start: CGPoint(x: 512, y: 716),
                    end: CGPoint(x: 512, y: 200),
                    shadowOffset: .zero,
                    shadowBlur: 0,
                    rimColor: RGB(0xFFFFFF, alpha: 0.12),
                    grooveWidth: 4.5
                )

                // Deep crimson grapple-flank armor plates (left & right)
                let leftPlatePts: [CGPoint] = [
                    CGPoint(x: 74, y: 716), CGPoint(x: 348, y: 716),
                    CGPoint(x: 392, y: 500), CGPoint(x: 364, y: 376),
                    CGPoint(x: 416, y: 148), CGPoint(x: 74, y: 148),
                ]
                for pts in [leftPlatePts, mirrorX(leftPlatePts)] {
                    drawChamferPlate(
                        ctx,
                        path: roundedPolygonPath(pts, radius: 18),
                        colors: [RGB(0xC2282F), RGB(0x8D161C), RGB(0x520B0F)],
                        locations: [0.0, 0.48, 1.0],
                        start: CGPoint(x: 180, y: 716),
                        end: CGPoint(x: 320, y: 180),
                        rimColor: RGB(0xFF9EA2, alpha: 0.28),
                        grooveWidth: 4.0,
                        texture: { c in
                            drawBrushedMetal(c, rect: frontRect, opacity: 0.075, seed: 3505, streaks: 100)
                        }
                    )
                }

                // Matte silver rescue structural ribs radiating from sternum
                let ribLeftPts = [
                    CGPoint(x: 104, y: 492), CGPoint(x: 362, y: 470),
                    CGPoint(x: 354, y: 422), CGPoint(x: 104, y: 438),
                ]
                let lowerRibLeft = [
                    CGPoint(x: 126, y: 342), CGPoint(x: 374, y: 358),
                    CGPoint(x: 368, y: 312), CGPoint(x: 126, y: 286),
                ]
                for pts in [ribLeftPts, mirrorX(ribLeftPts), lowerRibLeft, mirrorX(lowerRibLeft)] {
                    drawChamferPlate(
                        ctx,
                        path: roundedPolygonPath(pts, radius: 8),
                        colors: [RGB(0xD6DCE4), RGB(0x9BA3AF), RGB(0x59626E)],
                        locations: [0.0, 0.45, 1.0],
                        start: CGPoint(x: 512, y: 500),
                        end: CGPoint(x: 512, y: 280),
                        shadowBlur: 10,
                        rimColor: RGB(0xFFFFFF, alpha: 0.50),
                        grooveWidth: 3.0
                    )
                }

                // Black & yellow diagonal safety hazard stripe bars flanking upper chest & lower edge
                let hazLeft = roundedPolygonPath([
                    CGPoint(x: 112, y: 656), CGPoint(x: 332, y: 656),
                    CGPoint(x: 348, y: 584), CGPoint(x: 112, y: 584),
                ], radius: 8)
                let hazRight = roundedPolygonPath(mirrorX([
                    CGPoint(x: 112, y: 656), CGPoint(x: 332, y: 656),
                    CGPoint(x: 348, y: 584), CGPoint(x: 112, y: 584),
                ]), radius: 8)
                drawHazardStripes(ctx, in: hazLeft, bounds: CGRect(x: 112, y: 584, width: 236, height: 72), stripeWidth: 20, angleRight: true)
                drawHazardStripes(ctx, in: hazRight, bounds: CGRect(x: 676, y: 584, width: 236, height: 72), stripeWidth: 20, angleRight: false)

                // Slim silver bezel trays around hazard bars + bolts
                for x in [124, 318, 706, 900] as [CGFloat] {
                    drawHexBolt(ctx, center: CGPoint(x: x, y: 620), radius: 7.5, metal: RGB(0xBCC4CF))
                }

                // Lower rescue bumper hazard bar
                let lowerHazLeft = roundedPolygonPath([
                    CGPoint(x: 120, y: 238), CGPoint(x: 378, y: 238),
                    CGPoint(x: 386, y: 194), CGPoint(x: 120, y: 194),
                ], radius: 7)
                let lowerHazRight = roundedPolygonPath(mirrorX([
                    CGPoint(x: 120, y: 238), CGPoint(x: 378, y: 238),
                    CGPoint(x: 386, y: 194), CGPoint(x: 120, y: 194),
                ]), radius: 7)
                drawHazardStripes(ctx, in: lowerHazLeft, bounds: CGRect(x: 120, y: 194, width: 266, height: 44), stripeWidth: 16, angleRight: false)
                drawHazardStripes(ctx, in: lowerHazRight, bounds: CGRect(x: 638, y: 194, width: 266, height: 44), stripeWidth: 16, angleRight: true)

                // Silver corner claw-bracket bolts & industrial vent slits
                let silverPlateBottom = roundedPolygonPath([
                    CGPoint(x: 410, y: 242), CGPoint(x: 614, y: 242),
                    CGPoint(x: 636, y: 148), CGPoint(x: 388, y: 148),
                ], radius: 10)
                drawChamferPlate(
                    ctx,
                    path: silverPlateBottom,
                    colors: [RGB(0xBAC2CD), RGB(0x6D7582)],
                    start: CGPoint(x: 512, y: 242),
                    end: CGPoint(x: 512, y: 148),
                    grooveWidth: 3.5
                )
                for vy in [172, 192, 212] as [CGFloat] {
                    ctx.setFillColor(RGB(0x13161B, alpha: 0.78).cg)
                    ctx.addPath(CGPath(roundedRect: CGRect(x: 444, y: vy, width: 136, height: 9), cornerWidth: 4.5, cornerHeight: 4.5, transform: nil))
                    ctx.fillPath()
                }

                // Vertical rescue index dashes
                for i in 0..<3 {
                    let y = CGFloat(514 + i * 18)
                    ctx.setFillColor(RGB(0xE8EDF4, alpha: 0.62).cg)
                    ctx.fill(CGRect(x: 132, y: y, width: 42 - CGFloat(i * 9), height: 5))
                    ctx.fill(CGRect(x: 892 - (42 - CGFloat(i * 9)), y: y, width: 42 - CGFloat(i * 9), height: 5))
                }

                for pt in [CGPoint(x: 204, y: 454), CGPoint(x: 820, y: 454), CGPoint(x: 214, y: 320), CGPoint(x: 810, y: 320)] {
                    drawHexBolt(ctx, center: pt, radius: 9.0, metal: RGB(0x9BA3B0))
                }

                // Recessed circular white-blue RT with clamping tabs
                drawCircularRT(
                    ctx,
                    center: rtCenter,
                    outerRadius: 126,
                    bezelOuter: RGB(0xA4ACB8),
                    bezelInner: RGB(0x3D434D),
                    glowColor: RGB(0x52C8FF),
                    coreTint: RGB(0xF8FDFF),
                    segments: 12,
                    boltCount: 8,
                    boltColor: RGB(0xCDD4DE),
                    clampTabs: 4
                )

                drawClearcoatSheen(ctx, path: folderFrontPath(), rect: frontRect, alpha: 0.14)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.045, seed: 3599)
            }
        )
    }

    // MARK: - 2. Mark XXXVIII Igor

    private static func renderMark38() -> CGImage {
        makeSuitFolder(
            backTop: RGB(0x285490),
            backBottom: RGB(0x112746),
            frontTop: RGB(0x2A5896),
            frontBottom: RGB(0x102442),
            insertTop: RGB(0xB8C1CC),
            insertBottom: RGB(0x5B6470),
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullRect, opacity: 0.09, seed: 3801, horizontal: false, streaks: 200)
                drawPanelSeam(ctx, points: [CGPoint(x: 224, y: 860), CGPoint(x: 224, y: 740)], width: 4.0)
                drawPanelSeam(ctx, points: [CGPoint(x: 786, y: 788), CGPoint(x: 786, y: 700)], width: 4.0)
            },
            decorateInsert: { ctx, rect in
                drawBrushedMetal(ctx, rect: rect, opacity: 0.12, seed: 3802, streaks: 120)
                // Heavy manifold ribs across peeking silver bar
                var x = rect.minX + 54
                while x < rect.maxX - 40 {
                    ctx.setFillColor(RGB(0x1F252E, alpha: 0.52).cg)
                    ctx.fill(CGRect(x: x, y: rect.minY, width: 12, height: rect.height))
                    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.25).cg)
                    ctx.fill(CGRect(x: x + 12, y: rect.minY, width: 3, height: rect.height))
                    x += 74
                }
            },
            decorateFront: { ctx in
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.085, seed: 3803, horizontal: true, streaks: 260)
                drawEdgeScuffs(ctx, rect: frontRect, count: 30, opacity: 0.18, seed: 3804)

                // Dark heavy industrial steel core recess
                let recess = roundedPolygonPath([
                    CGPoint(x: 256, y: 690), CGPoint(x: 768, y: 690),
                    CGPoint(x: 740, y: 170), CGPoint(x: 284, y: 170),
                ], radius: 22)
                drawChamferPlate(
                    ctx,
                    path: recess,
                    colors: [RGB(0x28303B), RGB(0x13171D)],
                    start: CGPoint(x: 512, y: 690),
                    end: CGPoint(x: 512, y: 170),
                    shadowBlur: 0,
                    rimColor: RGB(0xFFFFFF, alpha: 0.12),
                    grooveWidth: 5.0
                )

                // Broad cobalt-steel side armor bulkheads
                let sideLeft: [CGPoint] = [
                    CGPoint(x: 74, y: 716), CGPoint(x: 280, y: 716),
                    CGPoint(x: 318, y: 580), CGPoint(x: 274, y: 392),
                    CGPoint(x: 312, y: 148), CGPoint(x: 74, y: 148),
                ]
                for pts in [sideLeft, mirrorX(sideLeft)] {
                    drawChamferPlate(
                        ctx,
                        path: roundedPolygonPath(pts, radius: 14),
                        colors: [RGB(0x3B70B3), RGB(0x22497E), RGB(0x12284A)],
                        locations: [0.0, 0.5, 1.0],
                        start: CGPoint(x: 512, y: 716),
                        end: CGPoint(x: 512, y: 148),
                        shadowBlur: 14,
                        rimColor: RGB(0xA6C8F5, alpha: 0.34),
                        grooveWidth: 4.5,
                        texture: { c in
                            drawBrushedMetal(c, rect: frontRect, opacity: 0.08, seed: 3805, horizontal: false, streaks: 100)
                        }
                    )
                }

                // Heavy top girder beam spanning shoulder-to-shoulder
                let topBeam = roundedPolygonPath([
                    CGPoint(x: 108, y: 700), CGPoint(x: 916, y: 700),
                    CGPoint(x: 882, y: 626), CGPoint(x: 142, y: 626),
                ], radius: 12)
                drawChamferPlate(
                    ctx,
                    path: topBeam,
                    colors: [RGB(0xC2CBD6), RGB(0x7E8896), RGB(0x454D58)],
                    locations: [0.0, 0.52, 1.0],
                    start: CGPoint(x: 512, y: 700),
                    end: CGPoint(x: 512, y: 626),
                    rimColor: RGB(0xFFFFFF, alpha: 0.50),
                    grooveWidth: 3.8
                )

                // Heavy bottom cobalt & silver reinforced bumper beam
                let botBeam = roundedPolygonPath([
                    CGPoint(x: 112, y: 242), CGPoint(x: 912, y: 242),
                    CGPoint(x: 928, y: 162), CGPoint(x: 96, y: 162),
                ], radius: 12)
                drawChamferPlate(
                    ctx,
                    path: botBeam,
                    colors: [RGB(0x4578B8), RGB(0x214575), RGB(0x112541)],
                    start: CGPoint(x: 512, y: 242),
                    end: CGPoint(x: 512, y: 162),
                    rimColor: RGB(0xA4C7F2, alpha: 0.32),
                    grooveWidth: 4.0
                )

                // Heavy matte industrial silver A-frame hydraulic brace struts flanking RT
                drawHydraulicPiston(ctx, from: CGPoint(x: 180, y: 214), to: CGPoint(x: 348, y: 624), width: 34, barrelColor: RGB(0x88929E), barrelFraction: 0.56)
                drawHydraulicPiston(ctx, from: CGPoint(x: 844, y: 214), to: CGPoint(x: 676, y: 624), width: 34, barrelColor: RGB(0x88929E), barrelFraction: 0.56)
                drawHydraulicPiston(ctx, from: CGPoint(x: 168, y: 518), to: CGPoint(x: 332, y: 462), width: 22, barrelColor: RGB(0x526173), barrelFraction: 0.50)
                drawHydraulicPiston(ctx, from: CGPoint(x: 856, y: 518), to: CGPoint(x: 692, y: 462), width: 22, barrelColor: RGB(0x526173), barrelFraction: 0.50)

                // Chunky corner silver gusset plates & bolts
                let gussetTL = roundedPolygonPath([
                    CGPoint(x: 92, y: 694), CGPoint(x: 204, y: 694), CGPoint(x: 92, y: 582),
                ], radius: 10)
                let gussetTR = roundedPolygonPath(mirrorX([
                    CGPoint(x: 92, y: 694), CGPoint(x: 204, y: 694), CGPoint(x: 92, y: 582),
                ]), radius: 10)
                for g in [gussetTL, gussetTR] {
                    drawChamferPlate(
                        ctx,
                        path: g,
                        colors: [RGB(0xB8C2CE), RGB(0x616B78)],
                        start: CGPoint(x: 512, y: 694),
                        end: CGPoint(x: 512, y: 582),
                        grooveWidth: 3.0
                    )
                }

                // Bolt arrays across top beam & bottom bumper
                for bx in stride(from: CGFloat(190), through: CGFloat(834), by: 107) {
                    drawHexBolt(ctx, center: CGPoint(x: bx, y: 663), radius: 10, metal: RGB(0xA8B2BE))
                    drawHexBolt(ctx, center: CGPoint(x: bx, y: 202), radius: 10, metal: RGB(0x9BA6B3))
                }
                for pt in [CGPoint(x: 128, y: 656), CGPoint(x: 896, y: 656), CGPoint(x: 132, y: 392), CGPoint(x: 892, y: 392)] {
                    drawHexBolt(ctx, center: pt, radius: 11, metal: RGB(0xB0BAC6))
                }

                // Tiny amber industrial warning lamps on outer bulkheads
                for lx in [168, 856] as [CGFloat] {
                    drawGlowingLED(
                        ctx,
                        from: CGPoint(x: lx - 14, y: 590),
                        to: CGPoint(x: lx + 14, y: 590),
                        width: 7.5,
                        glowColor: RGB(0xFFB42B),
                        coreColor: RGB(0xFFF6D6),
                        trayPadding: 4.0
                    )
                }

                // Thick caged circular RT
                drawCircularRT(
                    ctx,
                    center: rtCenter,
                    outerRadius: 138,
                    bezelOuter: RGB(0x88929F),
                    bezelInner: RGB(0x323942),
                    glowColor: RGB(0x4AD4FF),
                    coreTint: RGB(0xF5FCFF),
                    segments: 12,
                    boltCount: 8,
                    boltColor: RGB(0xC2CBD6),
                    cageBars: 4
                )

                drawClearcoatSheen(ctx, path: folderFrontPath(), rect: frontRect, alpha: 0.12)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.05, seed: 3899)
            }
        )
    }

    // MARK: - 3. Mark XXXIX Starboost

    private static func renderMark39() -> CGImage {
        let lightBorder = RGB(0x000000, alpha: 0.08)
        return makeSuitFolder(
            backTop: RGB(0xFAFBFD),
            backBottom: RGB(0xDCE1E8),
            frontTop: RGB(0xFFFFFF),
            frontBottom: RGB(0xD8DEE6),
            frontStart: CGPoint(x: 320, y: folderFrontTop),
            frontEnd: CGPoint(x: 700, y: folderBottom),
            insertTop: RGB(0x232730),
            insertBottom: RGB(0x0F1217),
            backRimAlpha: 0.45,
            backBorderColor: lightBorder,
            backBorderWidth: 2.0,
            frontBorderColor: lightBorder,
            frontBorderWidth: 2.0,
            frontTopHighlightAlpha: 0.72,
            frontLipBorderAlpha: 0.25,
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullRect, opacity: 0.035, seed: 3901, horizontal: true, streaks: 180)
                // Obsidian tab stripe + gold visor pinstripe
                let tabStripe = polygonPath([
                    CGPoint(x: 74, y: 804), CGPoint(x: 410, y: 804),
                    CGPoint(x: 428, y: 786), CGPoint(x: 74, y: 786),
                ])
                ctx.addPath(tabStripe)
                ctx.setFillColor(RGB(0x1E222A).cg)
                ctx.fillPath()
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xC9A458).cg)
                ctx.setLineWidth(3.5)
                ctx.move(to: CGPoint(x: 74, y: 808))
                ctx.addLine(to: CGPoint(x: 408, y: 808))
                ctx.strokePath()
                ctx.restoreGState()
            },
            decorateInsert: { ctx, rect in
                drawNanoHexMesh(ctx, rect: rect, hexRadius: 16, strokeColor: RGB(0x8CA0BE, alpha: 0.14), lineWidth: 1.0)
                ctx.setStrokeColor(RGB(0xCFA95B, alpha: 0.85).cg)
                ctx.setLineWidth(4.0)
                ctx.move(to: CGPoint(x: rect.minX + 26, y: rect.maxY - 12))
                ctx.addLine(to: CGPoint(x: rect.maxX - 26, y: rect.maxY - 12))
                ctx.strokePath()
            },
            decorateFront: { ctx in
                // Subtle satin pearl luster
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.032, seed: 3902, horizontal: true, streaks: 200)

                // Dark obsidian charcoal thermal flank bays
                let flankLeft: [CGPoint] = [
                    CGPoint(x: 74, y: 650), CGPoint(x: 248, y: 650),
                    CGPoint(x: 298, y: 500), CGPoint(x: 242, y: 312),
                    CGPoint(x: 274, y: 148), CGPoint(x: 74, y: 148),
                ]
                for pts in [flankLeft, mirrorX(flankLeft)] {
                    let fp = roundedPolygonPath(pts, radius: 18)
                    drawChamferPlate(
                        ctx,
                        path: fp,
                        colors: [RGB(0x282D37), RGB(0x16191F), RGB(0x0D0F14)],
                        locations: [0.0, 0.52, 1.0],
                        start: CGPoint(x: 512, y: 650),
                        end: CGPoint(x: 512, y: 148),
                        shadowOffset: CGSize(width: 0, height: -2),
                        shadowBlur: 6,
                        rimColor: RGB(0xFFFFFF, alpha: 0.16),
                        grooveColor: RGB(0x000000, alpha: 0.55),
                        grooveWidth: 3.0,
                        texture: { c in
                            drawNanoHexMesh(c, rect: frontRect, hexRadius: 15, strokeColor: RGB(0xFFFFFF, alpha: 0.065), lineWidth: 0.9)
                        }
                    )
                }

                // Sculpted aerodynamic pearl-white upper chest cowls overlapping flanks
                let cowlLeft: [CGPoint] = [
                    CGPoint(x: 74, y: 716), CGPoint(x: 458, y: 716),
                    CGPoint(x: 422, y: 576), CGPoint(x: 266, y: 534),
                    CGPoint(x: 164, y: 626), CGPoint(x: 74, y: 626),
                ]
                for pts in [cowlLeft, mirrorX(cowlLeft)] {
                    drawChamferPlate(
                        ctx,
                        path: roundedPolygonPath(pts, radius: 18),
                        colors: [RGB(0xFFFFFF), RGB(0xEEF2F7), RGB(0xD4DBE4)],
                        locations: [0.0, 0.55, 1.0],
                        start: CGPoint(x: 512, y: 716),
                        end: CGPoint(x: 512, y: 534),
                        shadowColor: RGB(0x1F2733, alpha: 0.28),
                        shadowBlur: 12,
                        rimColor: RGB(0xFFFFFF, alpha: 0.92),
                        grooveColor: RGB(0x707B8B, alpha: 0.42),
                        grooveWidth: 2.5
                    )
                }

                // Pearl-white lower sternum abdominal aero-plate
                let sternum = roundedPolygonPath([
                    CGPoint(x: 342, y: 344), CGPoint(x: 682, y: 344),
                    CGPoint(x: 734, y: 148), CGPoint(x: 290, y: 148),
                ], radius: 20)
                drawChamferPlate(
                    ctx,
                    path: sternum,
                    colors: [RGB(0xF8FAFC), RGB(0xE0E5EC), RGB(0xC5CDD8)],
                    locations: [0.0, 0.58, 1.0],
                    start: CGPoint(x: 512, y: 344),
                    end: CGPoint(x: 512, y: 148),
                    shadowColor: RGB(0x1A202B, alpha: 0.25),
                    shadowBlur: 10,
                    rimColor: RGB(0xFFFFFF, alpha: 0.85),
                    grooveColor: RGB(0x6C7788, alpha: 0.36),
                    grooveWidth: 2.4
                )

                // Muted champagne-gold visor trim ribbons sweeping diagonally toward reactor
                let goldTrimLeft = roundedPolygonPath([
                    CGPoint(x: 196, y: 598), CGPoint(x: 392, y: 546),
                    CGPoint(x: 410, y: 522), CGPoint(x: 214, y: 572),
                ], radius: 6)
                let goldTrimRight = roundedPolygonPath(mirrorX([
                    CGPoint(x: 196, y: 598), CGPoint(x: 392, y: 546),
                    CGPoint(x: 410, y: 522), CGPoint(x: 214, y: 572),
                ]), radius: 6)
                for g in [goldTrimLeft, goldTrimRight] {
                    drawChamferPlate(
                        ctx,
                        path: g,
                        colors: [RGB(0xE7C980), RGB(0xC49F52), RGB(0x8B6C2D)],
                        start: CGPoint(x: 512, y: 600),
                        end: CGPoint(x: 512, y: 520),
                        shadowBlur: 8,
                        rimColor: RGB(0xFFF3D4, alpha: 0.55),
                        grooveColor: RGB(0x3D2D12, alpha: 0.55),
                        grooveWidth: 2.0
                    )
                }

                // Aerospace panel seams across pearl shell
                drawPanelSeam(ctx, points: [CGPoint(x: 512, y: 716), CGPoint(x: 512, y: 576)], width: 2.4, grooveAlpha: 0.28, bevelAlpha: 0.65)
                drawPanelSeam(ctx, points: [CGPoint(x: 356, y: 266), CGPoint(x: 668, y: 266)], width: 2.2, grooveAlpha: 0.26, bevelAlpha: 0.65)
                drawPanelSeam(ctx, points: [CGPoint(x: 332, y: 204), CGPoint(x: 692, y: 204)], width: 2.2, grooveAlpha: 0.26, bevelAlpha: 0.65)

                // Sleek obsidian vertical attitude vents + tiny cool-blue telemetry pips on flanks
                for x in [164, 860] as [CGFloat] {
                    for i in 0..<3 {
                        let y = CGFloat(390 + i * 36)
                        let vent = CGPath(roundedRect: CGRect(x: x - 34, y: y, width: 68, height: 11), cornerWidth: 5.5, cornerHeight: 5.5, transform: nil)
                        ctx.addPath(vent)
                        ctx.setFillColor(RGB(0x090B0F, alpha: 0.85).cg)
                        ctx.fillPath()
                        ctx.addPath(vent)
                        ctx.setStrokeColor(RGB(0xB9A062, alpha: 0.52).cg)
                        ctx.setLineWidth(1.2)
                        ctx.strokePath()
                    }
                    drawGlowingLED(
                        ctx,
                        from: CGPoint(x: x - 18, y: 238),
                        to: CGPoint(x: x + 18, y: 238),
                        width: 6.0,
                        glowColor: RGB(0x49B6FF),
                        coreColor: RGB(0xF2FBFF),
                        trayPadding: 3.5
                    )
                }

                // Obsidian double-stepped reactor collar ringed with muted gold chamfer
                let obsRing = circlePath(center: rtCenter, radius: 146)
                drawChamferPlate(
                    ctx,
                    path: obsRing,
                    colors: [RGB(0x2D333E), RGB(0x13161C)],
                    start: CGPoint(x: 410, y: 556),
                    end: CGPoint(x: 614, y: 320),
                    shadowColor: RGB(0x151B24, alpha: 0.34),
                    shadowBlur: 14,
                    rimColor: RGB(0xD8B466, alpha: 0.72),
                    rimWidth: 3.0,
                    grooveColor: RGB(0x1C2129, alpha: 0.75),
                    grooveWidth: 3.0
                )

                // Cool blue circular RT with muted gold inner bezel
                drawCircularRT(
                    ctx,
                    center: rtCenter,
                    outerRadius: 118,
                    bezelOuter: RGB(0xC9A458),
                    bezelInner: RGB(0x1F252F),
                    glowColor: RGB(0x2BA4FF),
                    coreTint: RGB(0xF2FAFF),
                    segments: 12,
                    boltCount: 0
                )

                drawClearcoatSheen(ctx, path: folderFrontPath(), rect: frontRect, alpha: 0.24)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.024, seed: 3999)
            }
        )
    }

    // MARK: - 4. Mark XLI Bones

    private static func renderMark41() -> CGImage {
        makeSuitFolder(
            backTop: RGB(0x2D323A),
            backBottom: RGB(0x121418),
            frontTop: RGB(0x252930),
            frontBottom: RGB(0x0E1014),
            insertTop: RGB(0xD9B155),
            insertBottom: RGB(0x7B5916),
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullRect, opacity: 0.08, seed: 4101, horizontal: true, streaks: 220)
                // Gold skeletonized spine bars visible behind back tab cutout
                let cutout = roundedPolygonPath([
                    CGPoint(x: 142, y: 828), CGPoint(x: 344, y: 828),
                    CGPoint(x: 356, y: 786), CGPoint(x: 130, y: 786),
                ], radius: 10)
                ctx.saveGState()
                ctx.addPath(cutout)
                ctx.setFillColor(RGB(0x0A0B0E).cg)
                ctx.fillPath()
                ctx.clip()
                for sx in stride(from: CGFloat(154), through: CGFloat(332), by: 28) {
                    let bar = CGRect(x: sx, y: 784, width: 12, height: 48)
                    ctx.saveGState()
                    ctx.clip(to: bar)
                    drawLinearGradient(ctx, colors: [RGB(0xF3CE72), RGB(0xB38328), RGB(0x6D4B0C)], start: CGPoint(x: sx, y: 830), end: CGPoint(x: sx + 12, y: 784))
                    ctx.restoreGState()
                }
                ctx.restoreGState()
                ctx.addPath(cutout)
                ctx.setStrokeColor(RGB(0x474E5A, alpha: 0.65).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
            },
            decorateInsert: { ctx, rect in
                drawBrushedMetal(ctx, rect: rect, opacity: 0.14, seed: 4102, horizontal: false, streaks: 120)
                var x = rect.minX + 38
                while x < rect.maxX - 30 {
                    ctx.setFillColor(RGB(0x16120B, alpha: 0.72).cg)
                    ctx.fill(CGRect(x: x, y: rect.minY, width: 18, height: rect.height))
                    x += 58
                }
            },
            decorateFront: { ctx in
                // Deep dark endoskeleton chassis cavity
                let innerBay = CGRect(x: 108, y: 178, width: 808, height: 506)
                ctx.saveGState()
                ctx.addPath(CGPath(roundedRect: innerBay, cornerWidth: 36, cornerHeight: 36, transform: nil))
                ctx.setFillColor(RGB(0x090A0D).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Exposed brushed gold internal anatomical ribs, struts & spine cables
                for i in 0..<5 {
                    let y = CGFloat(244 + i * 82)
                    let ribL = polygonPath([
                        CGPoint(x: 112, y: y + 26), CGPoint(x: 422, y: y - 16),
                        CGPoint(x: 422, y: y - 40), CGPoint(x: 112, y: y + 2),
                    ])
                    let ribR = polygonPath(mirrorX([
                        CGPoint(x: 112, y: y + 26), CGPoint(x: 422, y: y - 16),
                        CGPoint(x: 422, y: y - 40), CGPoint(x: 112, y: y + 2),
                    ]))
                    for rib in [ribL, ribR] {
                        drawChamferPlate(
                            ctx,
                            path: rib,
                            colors: [RGB(0xF6D57E), RGB(0xC59432), RGB(0x6E4C0E)],
                            locations: [0.0, 0.48, 1.0],
                            start: CGPoint(x: 512, y: y + 26),
                            end: CGPoint(x: 512, y: y - 40),
                            shadowColor: RGB(0x000000, alpha: 0.72),
                            shadowBlur: 10,
                            rimColor: RGB(0xFFF0BE, alpha: 0.56),
                            grooveColor: RGB(0x2B1C06, alpha: 0.8),
                            grooveWidth: 2.0,
                            texture: { c in
                                drawBrushedMetal(c, rect: innerBay, opacity: 0.12, seed: UInt64(4110 + i), streaks: 60)
                            }
                        )
                    }
                }

                // Exposed vertical gold spinal rods + diagonal gold hydraulic pistons
                drawHydraulicPiston(ctx, from: CGPoint(x: 236, y: 204), to: CGPoint(x: 344, y: 668), width: 28, barrelColor: RGB(0xC99836), rodColor: RGB(0xF4DA92), barrelFraction: 0.52)
                drawHydraulicPiston(ctx, from: CGPoint(x: 788, y: 204), to: CGPoint(x: 680, y: 668), width: 28, barrelColor: RGB(0xC99836), rodColor: RGB(0xF4DA92), barrelFraction: 0.52)
                drawHydraulicPiston(ctx, from: CGPoint(x: 512, y: 158), to: CGPoint(x: 512, y: 312), width: 26, barrelColor: RGB(0xD2A03D), rodColor: RGB(0xF5DD99), barrelFraction: 0.55)

                // Floating skeletonized matte gunmetal-black outer armor plates casting shadow onto gold ribs
                let upperLeftGun: [CGPoint] = [
                    CGPoint(x: 74, y: 716), CGPoint(x: 428, y: 716),
                    CGPoint(x: 396, y: 586), CGPoint(x: 268, y: 598),
                    CGPoint(x: 238, y: 492), CGPoint(x: 74, y: 512),
                ]
                let lowerLeftGun: [CGPoint] = [
                    CGPoint(x: 74, y: 388), CGPoint(x: 212, y: 388),
                    CGPoint(x: 286, y: 256), CGPoint(x: 420, y: 244),
                    CGPoint(x: 432, y: 148), CGPoint(x: 74, y: 148),
                ]
                for pts in [upperLeftGun, mirrorX(upperLeftGun), lowerLeftGun, mirrorX(lowerLeftGun)] {
                    drawChamferPlate(
                        ctx,
                        path: roundedPolygonPath(pts, radius: 14),
                        colors: [RGB(0x3B4049), RGB(0x21242A), RGB(0x111317)],
                        locations: [0.0, 0.5, 1.0],
                        start: CGPoint(x: 512, y: 716),
                        end: CGPoint(x: 512, y: 148),
                        shadowColor: RGB(0x000000, alpha: 0.85),
                        shadowOffset: CGSize(width: 0, height: -8),
                        shadowBlur: 18,
                        rimColor: RGB(0x9BA4B5, alpha: 0.30),
                        grooveColor: RGB(0x000000, alpha: 0.86),
                        grooveWidth: 3.5,
                        texture: { c in
                            drawBrushedMetal(c, rect: frontRect, opacity: 0.065, seed: 4141, streaks: 100)
                            addSubtleNoise(c, rect: frontRect, opacity: 0.055, seed: 4142)
                        }
                    )
                }

                // Brushed gold mounting pin rivets on floating gunmetal shells
                for pt in [
                    CGPoint(x: 118, y: 658), CGPoint(x: 378, y: 652),
                    CGPoint(x: 906, y: 658), CGPoint(x: 646, y: 652),
                    CGPoint(x: 122, y: 204), CGPoint(x: 372, y: 198),
                    CGPoint(x: 902, y: 204), CGPoint(x: 652, y: 198),
                ] {
                    drawHexBolt(ctx, center: pt, radius: 8.5, metal: RGB(0xDFB454))
                }

                // Skeletal gold outer turbine cradle holding bright cyan RT
                let cradle = ringPath(center: rtCenter, outerRadius: 152, innerRadius: 122)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: RGB(0x000000, alpha: 0.72).cg)
                ctx.addPath(cradle)
                ctx.setFillColor(RGB(0xB8882C).cg)
                ctx.fillPath(using: .evenOdd)
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(cradle)
                ctx.clip(using: .evenOdd)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xF7D782), RGB(0xBD8B2D), RGB(0x6D4C10)],
                    start: CGPoint(x: 360, y: 580),
                    end: CGPoint(x: 664, y: 296)
                )
                ctx.restoreGState()

                // Bright recessed cyan circular RT
                drawCircularRT(
                    ctx,
                    center: rtCenter,
                    outerRadius: 120,
                    bezelOuter: RGB(0x363B44),
                    bezelInner: RGB(0xD2A03F),
                    glowColor: RGB(0x4FF2FF),
                    coreTint: RGB(0xFAFFFF),
                    segments: 10,
                    boltCount: 6,
                    boltColor: RGB(0xECC363)
                )

                drawClearcoatSheen(ctx, path: folderFrontPath(), rect: frontRect, alpha: 0.10)
            }
        )
    }

    // MARK: - 5. Mark XLII (Predominantly Champagne Gold)

    private static func renderMark42() -> CGImage {
        makeSuitFolder(
            backTop: RGB(0xF2D89C),
            backBottom: RGB(0xA67F38),
            frontTop: RGB(0xF4DA9F),
            frontBottom: RGB(0xA27A33),
            insertTop: RGB(0x9E1C22),
            insertBottom: RGB(0x4F0B0E),
            backRimAlpha: 0.40,
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullRect, opacity: 0.065, seed: 4201, horizontal: true, streaks: 220)
                // Narrow crimson collar accent strip along tab base
                let tabTrim = polygonPath([
                    CGPoint(x: 74, y: 800), CGPoint(x: 416, y: 800),
                    CGPoint(x: 432, y: 774), CGPoint(x: 74, y: 774),
                ])
                drawChamferPlate(
                    ctx,
                    path: tabTrim,
                    colors: [RGB(0xB92028), RGB(0x6D0D12)],
                    start: CGPoint(x: 240, y: 800),
                    end: CGPoint(x: 240, y: 774),
                    grooveWidth: 2.2
                )
            },
            decorateInsert: { ctx, rect in
                drawBrushedMetal(ctx, rect: rect, opacity: 0.09, seed: 4202, streaks: 90)
                let centerGold = roundedPolygonPath([
                    CGPoint(x: rect.midX - 180, y: rect.maxY), CGPoint(x: rect.midX + 180, y: rect.maxY),
                    CGPoint(x: rect.midX + 150, y: rect.minY), CGPoint(x: rect.midX - 150, y: rect.minY),
                ], radius: 12)
                drawChamferPlate(
                    ctx,
                    path: centerGold,
                    colors: [RGB(0xF5DCA2), RGB(0xC2994C)],
                    start: CGPoint(x: rect.midX, y: rect.maxY),
                    end: CGPoint(x: rect.midX, y: rect.minY),
                    grooveWidth: 2.5
                )
            },
            decorateFront: { ctx in
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.075, seed: 4203, horizontal: true, streaks: 260)

                // Deep crimson outer collar wings & flank accent plates (crimson is strictly accent!)
                let collarWingLeft: [CGPoint] = [
                    CGPoint(x: 74, y: 716), CGPoint(x: 268, y: 716),
                    CGPoint(x: 212, y: 604), CGPoint(x: 74, y: 540),
                ]
                let flankAccentLeft: [CGPoint] = [
                    CGPoint(x: 74, y: 404), CGPoint(x: 196, y: 368),
                    CGPoint(x: 248, y: 216), CGPoint(x: 186, y: 148),
                    CGPoint(x: 74, y: 148),
                ]
                for pts in [collarWingLeft, mirrorX(collarWingLeft), flankAccentLeft, mirrorX(flankAccentLeft)] {
                    drawChamferPlate(
                        ctx,
                        path: roundedPolygonPath(pts, radius: 14),
                        colors: [RGB(0xBE2027), RGB(0x881116), RGB(0x4C080B)],
                        locations: [0.0, 0.5, 1.0],
                        start: CGPoint(x: 512, y: 716),
                        end: CGPoint(x: 512, y: 148),
                        shadowBlur: 12,
                        rimColor: RGB(0xFF9EA2, alpha: 0.30),
                        grooveColor: RGB(0x28130B, alpha: 0.72),
                        grooveWidth: 3.8,
                        texture: { c in
                            drawBrushedMetal(c, rect: frontRect, opacity: 0.06, seed: 4204, streaks: 80)
                        }
                    )
                }

                // Broad sculpted champagne-gold central chest armor panels (Mark XLII signature!)
                let centerChest = roundedPolygonPath([
                    CGPoint(x: 264, y: 716), CGPoint(x: 760, y: 716),
                    CGPoint(x: 842, y: 528), CGPoint(x: 782, y: 344),
                    CGPoint(x: 696, y: 148), CGPoint(x: 328, y: 148),
                    CGPoint(x: 242, y: 344), CGPoint(x: 182, y: 528),
                ], radius: 22)
                drawChamferPlate(
                    ctx,
                    path: centerChest,
                    colors: [RGB(0xFBE7B5), RGB(0xE8C882), RGB(0xC29A4E), RGB(0x9A732E)],
                    locations: [0.0, 0.34, 0.72, 1.0],
                    start: CGPoint(x: 300, y: 716),
                    end: CGPoint(x: 724, y: 148),
                    shadowColor: RGB(0x3B2608, alpha: 0.45),
                    shadowBlur: 16,
                    rimColor: RGB(0xFFF6DE, alpha: 0.62),
                    grooveColor: RGB(0x3B290E, alpha: 0.68),
                    grooveWidth: 3.8,
                    texture: { c in
                        drawBrushedMetal(c, rect: frontRect, opacity: 0.075, seed: 4205, horizontal: true, streaks: 180)
                    }
                )

                // Interlocking snap-on armor seam grooves (subtle modular Mark XLII DNA)
                drawPanelSeam(ctx, points: [CGPoint(x: 212, y: 546), CGPoint(x: 382, y: 520), CGPoint(x: 422, y: 492)], width: 3.4, grooveAlpha: 0.62, bevelAlpha: 0.48)
                drawPanelSeam(ctx, points: [CGPoint(x: 812, y: 546), CGPoint(x: 642, y: 520), CGPoint(x: 602, y: 492)], width: 3.4, grooveAlpha: 0.62, bevelAlpha: 0.48)
                drawPanelSeam(ctx, points: [CGPoint(x: 244, y: 368), CGPoint(x: 396, y: 332), CGPoint(x: 628, y: 332), CGPoint(x: 780, y: 368)], width: 3.2, grooveAlpha: 0.58, bevelAlpha: 0.46)
                drawPanelSeam(ctx, points: [CGPoint(x: 342, y: 266), CGPoint(x: 682, y: 266)], width: 2.8, grooveAlpha: 0.52, bevelAlpha: 0.42)
                drawPanelSeam(ctx, points: [CGPoint(x: 364, y: 204), CGPoint(x: 660, y: 204)], width: 2.8, grooveAlpha: 0.52, bevelAlpha: 0.42)
                drawPanelSeam(ctx, points: [CGPoint(x: 512, y: 716), CGPoint(x: 512, y: 562)], width: 3.0, grooveAlpha: 0.55, bevelAlpha: 0.42)

                // Small crimson inset notch framing the reactor base
                let crimsonCollar = ringPath(center: rtCenter, outerRadius: 142, innerRadius: 120)
                ctx.saveGState()
                ctx.addPath(crimsonCollar)
                ctx.clip(using: .evenOdd)
                drawLinearGradient(ctx, colors: [RGB(0xBA2027), RGB(0x6D0D12)], start: CGPoint(x: 370, y: 570), end: CGPoint(x: 650, y: 300))
                ctx.restoreGState()

                // Tiny titanium latch pins along modular seams
                for pt in [CGPoint(x: 298, y: 534), CGPoint(x: 726, y: 534), CGPoint(x: 316, y: 348), CGPoint(x: 708, y: 348)] {
                    drawHexBolt(ctx, center: pt, radius: 6.5, metal: RGB(0xE8CF96))
                }

                // Bright cyan circular RT
                drawCircularRT(
                    ctx,
                    center: rtCenter,
                    outerRadius: 122,
                    bezelOuter: RGB(0xE8C884),
                    bezelInner: RGB(0x6E4E1B),
                    glowColor: RGB(0x4EE2FF),
                    coreTint: RGB(0xF8FFFF),
                    segments: 10
                )

                drawClearcoatSheen(ctx, path: folderFrontPath(), rect: frontRect, alpha: 0.20)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.032, seed: 4299)
            }
        )
    }

    // MARK: - 6. Mark XLIII (Inverse of Mark XLII: Crimson Dominant + Champagne Gold Core Trim)

    private static func renderMark43() -> CGImage {
        makeSuitFolder(
            backTop: RGB(0xB81D24),
            backBottom: RGB(0x52090D),
            frontTop: RGB(0xBF2028),
            frontBottom: RGB(0x4E090D),
            insertTop: RGB(0xEDD191),
            insertBottom: RGB(0xA47E35),
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullRect, opacity: 0.075, seed: 4301, horizontal: true, streaks: 220)
                // Champagne gold tab trim stripe
                let tabTrim = polygonPath([
                    CGPoint(x: 74, y: 800), CGPoint(x: 416, y: 800),
                    CGPoint(x: 432, y: 774), CGPoint(x: 74, y: 774),
                ])
                drawChamferPlate(
                    ctx,
                    path: tabTrim,
                    colors: [RGB(0xF6DE9F), RGB(0xBC9246)],
                    start: CGPoint(x: 240, y: 800),
                    end: CGPoint(x: 240, y: 774),
                    grooveWidth: 2.2
                )
            },
            decorateInsert: { ctx, rect in
                drawBrushedMetal(ctx, rect: rect, opacity: 0.09, seed: 4302, streaks: 90)
                let centerCrimson = roundedPolygonPath([
                    CGPoint(x: rect.midX - 180, y: rect.maxY), CGPoint(x: rect.midX + 180, y: rect.maxY),
                    CGPoint(x: rect.midX + 150, y: rect.minY), CGPoint(x: rect.midX - 150, y: rect.minY),
                ], radius: 12)
                drawChamferPlate(
                    ctx,
                    path: centerCrimson,
                    colors: [RGB(0xBC1F26), RGB(0x6B0B10)],
                    start: CGPoint(x: rect.midX, y: rect.maxY),
                    end: CGPoint(x: rect.midX, y: rect.minY),
                    grooveWidth: 2.5
                )
            },
            decorateFront: { ctx in
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.075, seed: 4303, horizontal: true, streaks: 260)

                // Champagne gold collar wings & lower side trim (matching inverse of Mark XLII)
                let goldCollarLeft: [CGPoint] = [
                    CGPoint(x: 74, y: 716), CGPoint(x: 268, y: 716),
                    CGPoint(x: 212, y: 604), CGPoint(x: 74, y: 540),
                ]
                let goldFlankLeft: [CGPoint] = [
                    CGPoint(x: 74, y: 404), CGPoint(x: 196, y: 368),
                    CGPoint(x: 248, y: 216), CGPoint(x: 186, y: 148),
                    CGPoint(x: 74, y: 148),
                ]
                for pts in [goldCollarLeft, mirrorX(goldCollarLeft), goldFlankLeft, mirrorX(goldFlankLeft)] {
                    drawChamferPlate(
                        ctx,
                        path: roundedPolygonPath(pts, radius: 14),
                        colors: [RGB(0xF8E3B0), RGB(0xD9B56B), RGB(0x9E752E)],
                        locations: [0.0, 0.5, 1.0],
                        start: CGPoint(x: 512, y: 716),
                        end: CGPoint(x: 512, y: 148),
                        shadowBlur: 12,
                        rimColor: RGB(0xFFF6DF, alpha: 0.55),
                        grooveColor: RGB(0x3B1A0D, alpha: 0.72),
                        grooveWidth: 3.6,
                        texture: { c in
                            drawBrushedMetal(c, rect: frontRect, opacity: 0.07, seed: 4304, streaks: 80)
                        }
                    )
                }

                // Dominant deep metallic crimson central shell
                let centerCrimson = roundedPolygonPath([
                    CGPoint(x: 264, y: 716), CGPoint(x: 760, y: 716),
                    CGPoint(x: 842, y: 528), CGPoint(x: 782, y: 344),
                    CGPoint(x: 696, y: 148), CGPoint(x: 328, y: 148),
                    CGPoint(x: 242, y: 344), CGPoint(x: 182, y: 528),
                ], radius: 22)
                drawChamferPlate(
                    ctx,
                    path: centerCrimson,
                    colors: [RGB(0xCE262E), RGB(0x99151B), RGB(0x630B10), RGB(0x410609)],
                    locations: [0.0, 0.34, 0.74, 1.0],
                    start: CGPoint(x: 300, y: 716),
                    end: CGPoint(x: 724, y: 148),
                    shadowColor: RGB(0x1E0305, alpha: 0.52),
                    shadowBlur: 16,
                    rimColor: RGB(0xFF9EA2, alpha: 0.36),
                    grooveColor: RGB(0x28080A, alpha: 0.72),
                    grooveWidth: 3.8,
                    texture: { c in
                        drawBrushedMetal(c, rect: frontRect, opacity: 0.07, seed: 4305, horizontal: true, streaks: 180)
                    }
                )

                // Champagne gold core trim chevrons flanking upper chest & waist V-inlay
                let chevronLeft = roundedPolygonPath([
                    CGPoint(x: 218, y: 556), CGPoint(x: 374, y: 530),
                    CGPoint(x: 392, y: 506), CGPoint(x: 234, y: 530),
                ], radius: 6)
                let chevronRight = roundedPolygonPath(mirrorX([
                    CGPoint(x: 218, y: 556), CGPoint(x: 374, y: 530),
                    CGPoint(x: 392, y: 506), CGPoint(x: 234, y: 530),
                ]), radius: 6)
                let waistTrimLeft = roundedPolygonPath([
                    CGPoint(x: 278, y: 342), CGPoint(x: 416, y: 318),
                    CGPoint(x: 404, y: 294), CGPoint(x: 292, y: 316),
                ], radius: 5)
                let waistTrimRight = roundedPolygonPath(mirrorX([
                    CGPoint(x: 278, y: 342), CGPoint(x: 416, y: 318),
                    CGPoint(x: 404, y: 294), CGPoint(x: 292, y: 316),
                ]), radius: 5)
                for p in [chevronLeft, chevronRight, waistTrimLeft, waistTrimRight] {
                    drawChamferPlate(
                        ctx,
                        path: p,
                        colors: [RGB(0xF8E2AB), RGB(0xC99E4E), RGB(0x8D6622)],
                        start: CGPoint(x: 512, y: 560),
                        end: CGPoint(x: 512, y: 290),
                        shadowBlur: 7,
                        rimColor: RGB(0xFFF5D8, alpha: 0.52),
                        grooveWidth: 2.2
                    )
                }

                // Matching modular seams
                drawPanelSeam(ctx, points: [CGPoint(x: 342, y: 262), CGPoint(x: 682, y: 262)], width: 2.8, grooveAlpha: 0.65, bevelAlpha: 0.30)
                drawPanelSeam(ctx, points: [CGPoint(x: 364, y: 202), CGPoint(x: 660, y: 202)], width: 2.8, grooveAlpha: 0.65, bevelAlpha: 0.30)
                drawPanelSeam(ctx, points: [CGPoint(x: 512, y: 716), CGPoint(x: 512, y: 564)], width: 3.0, grooveAlpha: 0.68, bevelAlpha: 0.30)

                // Champagne gold reactor collar notch
                let goldOuterCollar = ringPath(center: rtCenter, outerRadius: 142, innerRadius: 120)
                ctx.saveGState()
                ctx.addPath(goldOuterCollar)
                ctx.clip(using: .evenOdd)
                drawLinearGradient(ctx, colors: [RGB(0xF7DFA2), RGB(0xC49B4E), RGB(0x876220)], start: CGPoint(x: 370, y: 570), end: CGPoint(x: 650, y: 300))
                ctx.restoreGState()

                // Sleek circular cyan RT
                drawCircularRT(
                    ctx,
                    center: rtCenter,
                    outerRadius: 122,
                    bezelOuter: RGB(0xE8C77F),
                    bezelInner: RGB(0x3D2912),
                    glowColor: RGB(0x4EE2FF),
                    coreTint: RGB(0xF8FFFF),
                    segments: 10
                )

                drawClearcoatSheen(ctx, path: folderFrontPath(), rect: frontRect, alpha: 0.22)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.032, seed: 4399)
            }
        )
    }

    // MARK: - 7. Mark XLIV Hulkbuster

    private static func renderMark44() -> CGImage {
        makeSuitFolder(
            backTop: RGB(0x9E171D),
            backBottom: RGB(0x3E0508),
            frontTop: RGB(0xA4181F),
            frontBottom: RGB(0x3A0508),
            insertRect: CGRect(x: 112, y: folderFrontTop - 68, width: 800, height: 118),
            insertTop: RGB(0xD9AE50),
            insertBottom: RGB(0x7C5612),
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullRect, opacity: 0.09, seed: 4401, horizontal: true, streaks: 240)
                drawEdgeScuffs(ctx, rect: fullRect, count: 16, opacity: 0.14, seed: 4402)
                // Heavy gold dome rim peeking across tab
                let tabCowl = roundedPolygonPath([
                    CGPoint(x: 88, y: 842), CGPoint(x: 368, y: 842),
                    CGPoint(x: 392, y: 786), CGPoint(x: 88, y: 786),
                ], radius: 14)
                drawChamferPlate(
                    ctx,
                    path: tabCowl,
                    colors: [RGB(0xECC468), RGB(0xB3832C), RGB(0x6D4A10)],
                    start: CGPoint(x: 240, y: 842),
                    end: CGPoint(x: 240, y: 786),
                    grooveWidth: 3.0
                )
            },
            decorateInsert: { ctx, rect in
                drawBrushedMetal(ctx, rect: rect, opacity: 0.10, seed: 4403, streaks: 100)
                drawPanelSeam(ctx, points: [CGPoint(x: rect.minX + 180, y: rect.maxY), CGPoint(x: rect.minX + 180, y: rect.minY)], width: 4.0)
                drawPanelSeam(ctx, points: [CGPoint(x: rect.maxX - 180, y: rect.maxY), CGPoint(x: rect.maxX - 180, y: rect.minY)], width: 4.0)
            },
            decorateFront: { ctx in
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.085, seed: 4404, horizontal: true, streaks: 280)
                drawEdgeScuffs(ctx, rect: frontRect, count: 28, opacity: 0.16, seed: 4405)

                // Dark heavy under-chassis armor cavity
                let cavity = roundedPolygonPath([
                    CGPoint(x: 204, y: 690), CGPoint(x: 820, y: 690),
                    CGPoint(x: 782, y: 170), CGPoint(x: 242, y: 170),
                ], radius: 26)
                drawChamferPlate(
                    ctx,
                    path: cavity,
                    colors: [RGB(0x282124), RGB(0x130E10)],
                    start: CGPoint(x: 512, y: 690),
                    end: CGPoint(x: 512, y: 170),
                    shadowBlur: 0,
                    grooveWidth: 5.5
                )

                // Heavy thick crimson outer shoulder blocks
                let blockLeft: [CGPoint] = [
                    CGPoint(x: 74, y: 716), CGPoint(x: 318, y: 716),
                    CGPoint(x: 264, y: 540), CGPoint(x: 256, y: 310),
                    CGPoint(x: 320, y: 148), CGPoint(x: 74, y: 148),
                ]
                for pts in [blockLeft, mirrorX(blockLeft)] {
                    drawChamferPlate(
                        ctx,
                        path: roundedPolygonPath(pts, radius: 18),
                        colors: [RGB(0xC22026), RGB(0x881217), RGB(0x47070A)],
                        locations: [0.0, 0.52, 1.0],
                        start: CGPoint(x: 512, y: 716),
                        end: CGPoint(x: 512, y: 148),
                        shadowBlur: 18,
                        rimColor: RGB(0xFF9C9F, alpha: 0.30),
                        grooveWidth: 5.0
                    )
                }

                // Massive satin-gold bull-bar chest cage wrapping around reactor bay
                let bullBarOuter = roundedPolygonPath([
                    CGPoint(x: 214, y: 694), CGPoint(x: 810, y: 694),
                    CGPoint(x: 856, y: 526), CGPoint(x: 808, y: 266),
                    CGPoint(x: 682, y: 178), CGPoint(x: 342, y: 178),
                    CGPoint(x: 216, y: 266), CGPoint(x: 168, y: 526),
                ], radius: 34)
                let bullBarInner = roundedPolygonPath([
                    CGPoint(x: 306, y: 618), CGPoint(x: 718, y: 618),
                    CGPoint(x: 752, y: 498), CGPoint(x: 712, y: 326),
                    CGPoint(x: 626, y: 258), CGPoint(x: 398, y: 258),
                    CGPoint(x: 312, y: 326), CGPoint(x: 272, y: 498),
                ], radius: 28)
                let bullBar = CGMutablePath()
                bullBar.addPath(bullBarOuter)
                bullBar.addPath(bullBarInner)

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x000000, alpha: 0.72).cg)
                ctx.addPath(bullBar)
                ctx.setFillColor(RGB(0xC9983B).cg)
                ctx.fillPath(using: .evenOdd)
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(bullBar)
                ctx.clip(using: .evenOdd)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xF5D57E), RGB(0xD3A447), RGB(0x9D6E20), RGB(0x63420D)],
                    locations: [0.0, 0.36, 0.72, 1.0],
                    start: CGPoint(x: 300, y: 694),
                    end: CGPoint(x: 724, y: 178)
                )
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.09, seed: 4406, horizontal: true, streaks: 180)
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(bullBarOuter)
                ctx.setStrokeColor(RGB(0x281207, alpha: 0.82).cg)
                ctx.setLineWidth(4.5)
                ctx.strokePath()
                ctx.addPath(bullBarInner)
                ctx.setStrokeColor(RGB(0xFFF0C6, alpha: 0.42).cg)
                ctx.setLineWidth(2.8)
                ctx.strokePath()
                ctx.restoreGState()

                // Heavy crimson shock-absorber struts bracing across top/bottom of cage
                let topCap = roundedPolygonPath([
                    CGPoint(x: 392, y: 716), CGPoint(x: 632, y: 716),
                    CGPoint(x: 602, y: 622), CGPoint(x: 422, y: 622),
                ], radius: 12)
                let botCap = roundedPolygonPath([
                    CGPoint(x: 398, y: 266), CGPoint(x: 626, y: 266),
                    CGPoint(x: 656, y: 148), CGPoint(x: 368, y: 148),
                ], radius: 12)
                for cap in [topCap, botCap] {
                    drawChamferPlate(
                        ctx,
                        path: cap,
                        colors: [RGB(0xB91E24), RGB(0x6C0B10)],
                        start: CGPoint(x: 512, y: 716),
                        end: CGPoint(x: 512, y: 148),
                        rimColor: RGB(0xFFA2A6, alpha: 0.28),
                        grooveWidth: 4.5
                    )
                }

                // Thick chamfered hex corner bolts on Hulkbuster bull-bar cage
                for pt in [
                    CGPoint(x: 248, y: 648), CGPoint(x: 776, y: 648),
                    CGPoint(x: 214, y: 500), CGPoint(x: 810, y: 500),
                    CGPoint(x: 248, y: 294), CGPoint(x: 776, y: 294),
                    CGPoint(x: 358, y: 218), CGPoint(x: 666, y: 218),
                    CGPoint(x: 132, y: 230), CGPoint(x: 892, y: 230),
                ] {
                    drawHexBolt(ctx, center: pt, radius: 12.5, metal: RGB(0xD8B058))
                }

                // Twin subtle side optic lamp nodes in satin-gold armored pods
                for lx in [136, 888] as [CGFloat] {
                    let podCenter = CGPoint(x: lx, y: 598)
                    drawChamferPlate(
                        ctx,
                        path: circlePath(center: podCenter, radius: 32),
                        colors: [RGB(0xEBC266), RGB(0x9A6E22)],
                        start: CGPoint(x: lx - 22, y: 626),
                        end: CGPoint(x: lx + 22, y: 570),
                        grooveWidth: 3.5
                    )
                    ctx.saveGState()
                    ctx.setShadow(offset: .zero, blur: 18, color: RGB(0x70E6FF, alpha: 0.9).cg)
                    ctx.addPath(circlePath(center: podCenter, radius: 18))
                    ctx.clip()
                    drawRadialGradient(
                        ctx,
                        colors: [RGB(0xFFFFFF), RGB(0xC6F6FF), RGB(0x3DBFFF)],
                        center: podCenter,
                        radius: 20
                    )
                    ctx.restoreGState()
                    ctx.addPath(circlePath(center: podCenter, radius: 18))
                    ctx.setStrokeColor(RGB(0x1D2530, alpha: 0.85).cg)
                    ctx.setLineWidth(2.5)
                    ctx.strokePath()
                }

                // Oversized heavy circular Hulkbuster RT
                drawCircularRT(
                    ctx,
                    center: rtCenter,
                    outerRadius: 152,
                    bezelOuter: RGB(0xCFA040),
                    bezelInner: RGB(0x38281A),
                    glowColor: RGB(0x52DCFF),
                    coreTint: RGB(0xFFFFFF),
                    segments: 12,
                    boltCount: 10,
                    boltColor: RGB(0x6E7682)
                )

                drawClearcoatSheen(ctx, path: folderFrontPath(), rect: frontRect, alpha: 0.16)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.048, seed: 4499)
            }
        )
    }

    // MARK: - 8. Mark XLVI (Civil War Segmented Armor + Mini Ice-Cyan LED Slits)

    private static func renderMark46() -> CGImage {
        makeSuitFolder(
            backTop: RGB(0xB81C24),
            backBottom: RGB(0x4D080D),
            frontTop: RGB(0xBC1D25),
            frontBottom: RGB(0x48070B),
            insertTop: RGB(0x23262E),
            insertBottom: RGB(0x111318),
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullRect, opacity: 0.068, seed: 4601, horizontal: true, streaks: 220)
                let tabGold = polygonPath([
                    CGPoint(x: 92, y: 786), CGPoint(x: 382, y: 786),
                    CGPoint(x: 396, y: 814), CGPoint(x: 92, y: 814),
                ])
                drawChamferPlate(
                    ctx,
                    path: tabGold,
                    colors: [RGB(0xF0CA6C), RGB(0xA87C28)],
                    start: CGPoint(x: 240, y: 814),
                    end: CGPoint(x: 240, y: 786),
                    grooveWidth: 2.2
                )
            },
            decorateInsert: { ctx, rect in
                drawNanoHexMesh(ctx, rect: rect, hexRadius: 12, strokeColor: RGB(0xFFFFFF, alpha: 0.06))
                drawGlowingLED(ctx, from: CGPoint(x: rect.minX + 74, y: rect.maxY - 22), to: CGPoint(x: rect.minX + 168, y: rect.maxY - 22), width: 6, glowColor: RGB(0x52E6FF))
                drawGlowingLED(ctx, from: CGPoint(x: rect.maxX - 168, y: rect.maxY - 22), to: CGPoint(x: rect.maxX - 74, y: rect.maxY - 22), width: 6, glowColor: RGB(0x52E6FF))
            },
            decorateFront: { ctx in
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.065, seed: 4602, horizontal: true, streaks: 260)

                // Dark carbon-graphite inner muscle frame beneath V-tapered Civil War armor plates
                let frame = roundedPolygonPath([
                    CGPoint(x: 112, y: 696), CGPoint(x: 912, y: 696),
                    CGPoint(x: 840, y: 170), CGPoint(x: 184, y: 170),
                ], radius: 22)
                ctx.addPath(frame)
                ctx.setFillColor(RGB(0x16181F).cg)
                ctx.fillPath()

                // Segmented aggressive V-tapered crimson pectoral plates
                let pecLeft: [CGPoint] = [
                    CGPoint(x: 74, y: 716), CGPoint(x: 498, y: 716),
                    CGPoint(x: 472, y: 582), CGPoint(x: 342, y: 526),
                    CGPoint(x: 204, y: 540), CGPoint(x: 74, y: 604),
                ]
                let midLeft: [CGPoint] = [
                    CGPoint(x: 74, y: 546), CGPoint(x: 196, y: 492),
                    CGPoint(x: 326, y: 472), CGPoint(x: 356, y: 368),
                    CGPoint(x: 162, y: 392), CGPoint(x: 74, y: 432),
                ]
                let ribLeft: [CGPoint] = [
                    CGPoint(x: 74, y: 378), CGPoint(x: 168, y: 342),
                    CGPoint(x: 376, y: 318), CGPoint(x: 396, y: 148),
                    CGPoint(x: 74, y: 148),
                ]
                for pts in [pecLeft, mirrorX(pecLeft), midLeft, mirrorX(midLeft), ribLeft, mirrorX(ribLeft)] {
                    drawChamferPlate(
                        ctx,
                        path: roundedPolygonPath(pts, radius: 12),
                        colors: [RGB(0xD42730), RGB(0x9A141C), RGB(0x52090E)],
                        locations: [0.0, 0.50, 1.0],
                        start: CGPoint(x: 512, y: 716),
                        end: CGPoint(x: 512, y: 148),
                        shadowColor: RGB(0x000000, alpha: 0.72),
                        shadowBlur: 12,
                        rimColor: RGB(0xFF9EA2, alpha: 0.34),
                        grooveColor: RGB(0x160709, alpha: 0.85),
                        grooveWidth: 3.4
                    )
                }

                // Sculpted gold abdominal & outer rib inlays
                let absGold = roundedPolygonPath([
                    CGPoint(x: 416, y: 304), CGPoint(x: 608, y: 304),
                    CGPoint(x: 642, y: 148), CGPoint(x: 382, y: 148),
                ], radius: 12)
                drawChamferPlate(
                    ctx,
                    path: absGold,
                    colors: [RGB(0xF5D47C), RGB(0xC29336), RGB(0x7D5714)],
                    start: CGPoint(x: 512, y: 304),
                    end: CGPoint(x: 512, y: 148),
                    rimColor: RGB(0xFFF3CE, alpha: 0.50),
                    grooveWidth: 3.4
                )
                drawPanelSeam(ctx, points: [CGPoint(x: 404, y: 244), CGPoint(x: 620, y: 244)], width: 3.0)
                drawPanelSeam(ctx, points: [CGPoint(x: 394, y: 194), CGPoint(x: 630, y: 194)], width: 3.0)

                let goldCollarLeft = roundedPolygonPath([
                    CGPoint(x: 204, y: 696), CGPoint(x: 368, y: 696),
                    CGPoint(x: 318, y: 616), CGPoint(x: 172, y: 626),
                ], radius: 10)
                let goldCollarRight = roundedPolygonPath(mirrorX([
                    CGPoint(x: 204, y: 696), CGPoint(x: 368, y: 696),
                    CGPoint(x: 318, y: 616), CGPoint(x: 172, y: 626),
                ]), radius: 10)
                for gc in [goldCollarLeft, goldCollarRight] {
                    drawChamferPlate(
                        ctx,
                        path: gc,
                        colors: [RGB(0xF7D782), RGB(0xBE8E32)],
                        start: CGPoint(x: 512, y: 696),
                        end: CGPoint(x: 512, y: 616),
                        grooveWidth: 2.8
                    )
                }

                // Iconic Civil War glowing mini ice-cyan LED slits across upper chest, collarbone & ribs!
                // (a) Collarbone angled LED bars
                drawGlowingLED(ctx, from: CGPoint(x: 214, y: 646), to: CGPoint(x: 310, y: 636), width: 7.5, glowColor: RGB(0x52E6FF), coreColor: RGB(0xF6FFFF))
                drawGlowingLED(ctx, from: CGPoint(x: 810, y: 646), to: CGPoint(x: 714, y: 636), width: 7.5, glowColor: RGB(0x52E6FF), coreColor: RGB(0xF6FFFF))
                // (b) Upper outer shoulder micro-slits
                drawGlowingLED(ctx, from: CGPoint(x: 112, y: 652), to: CGPoint(x: 158, y: 630), width: 6.5, glowColor: RGB(0x52E6FF), coreColor: RGB(0xF6FFFF))
                drawGlowingLED(ctx, from: CGPoint(x: 912, y: 652), to: CGPoint(x: 866, y: 630), width: 6.5, glowColor: RGB(0x52E6FF), coreColor: RGB(0xF6FFFF))
                // (c) Flanking pectoral micro-LED bars
                drawGlowingLED(ctx, from: CGPoint(x: 180, y: 516), to: CGPoint(x: 316, y: 496), width: 8.0, glowColor: RGB(0x5CE8FF), coreColor: RGB(0xFAFFFF))
                drawGlowingLED(ctx, from: CGPoint(x: 844, y: 516), to: CGPoint(x: 708, y: 496), width: 8.0, glowColor: RGB(0x5CE8FF), coreColor: RGB(0xFAFFFF))
                // (d) Symmetrical oblique rib mini-LED slits
                drawGlowingLED(ctx, from: CGPoint(x: 162, y: 368), to: CGPoint(x: 238, y: 354), width: 6.5, glowColor: RGB(0x52E6FF), coreColor: RGB(0xF6FFFF))
                drawGlowingLED(ctx, from: CGPoint(x: 862, y: 368), to: CGPoint(x: 786, y: 354), width: 6.5, glowColor: RGB(0x52E6FF), coreColor: RGB(0xF6FFFF))
                drawGlowingLED(ctx, from: CGPoint(x: 252, y: 266), to: CGPoint(x: 326, y: 250), width: 6.5, glowColor: RGB(0x52E6FF), coreColor: RGB(0xF6FFFF))
                drawGlowingLED(ctx, from: CGPoint(x: 772, y: 266), to: CGPoint(x: 698, y: 250), width: 6.5, glowColor: RGB(0x52E6FF), coreColor: RGB(0xF6FFFF))
                // (e) Tiny center-top sternum LED slit
                drawGlowingLED(ctx, from: CGPoint(x: 472, y: 658), to: CGPoint(x: 552, y: 658), width: 6.5, glowColor: RGB(0x5AE8FF), coreColor: RGB(0xFAFFFF))

                // Sharp angular faceted bezel framing the circular RT
                let angBezel = regularPolygonPath(center: rtCenter, radius: 148, sides: 8, rotation: .pi / 8)
                drawChamferPlate(
                    ctx,
                    path: angBezel,
                    colors: [RGB(0xF2CE74), RGB(0x9E7324), RGB(0x2D2212)],
                    start: CGPoint(x: 380, y: 580),
                    end: CGPoint(x: 644, y: 296),
                    shadowBlur: 16,
                    rimColor: RGB(0xFFF3D1, alpha: 0.56),
                    grooveColor: RGB(0x160E07, alpha: 0.88),
                    grooveWidth: 4.0
                )

                // Sharp angular circular RT with 6 machined inner fangs
                drawCircularRT(
                    ctx,
                    center: rtCenter,
                    outerRadius: 116,
                    bezelOuter: RGB(0x3A414D),
                    bezelInner: RGB(0x1A1E26),
                    glowColor: RGB(0x5AE8FF),
                    coreTint: RGB(0xFAFFFF),
                    segments: 6,
                    clampTabs: 6
                )

                drawClearcoatSheen(ctx, path: folderFrontPath(), rect: frontRect, alpha: 0.22)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.032, seed: 4699)
            }
        )
    }

    // MARK: - 9. Mark L Bleeding Edge (Liquid Nanotech + Triangle-Inside-Hex RT)

    private static func renderMark50() -> CGImage {
        makeSuitFolder(
            backTop: RGB(0xCC222D),
            backBottom: RGB(0x4F080E),
            frontTop: RGB(0xD1232E),
            frontBottom: RGB(0x49070D),
            insertTop: RGB(0xE8BF62),
            insertBottom: RGB(0x9A6D1E),
            decorateBack: { ctx in
                drawNanoHexMesh(ctx, rect: fullRect, hexRadius: 20, strokeColor: RGB(0xFF9EA6, alpha: 0.08), lineWidth: 1.0)
                // Organic curved gold tab sweep
                let curve = CGMutablePath()
                curve.move(to: CGPoint(x: 74, y: 794))
                curve.addCurve(to: CGPoint(x: 422, y: 788), control1: CGPoint(x: 196, y: 836), control2: CGPoint(x: 312, y: 760))
                drawCurvedSeam(ctx, path: curve, width: 6.0, grooveColor: RGB(0xF6D376, alpha: 0.85), bevelColor: RGB(0x3A090E, alpha: 0.7), bevelOffset: CGSize(width: 0, height: -3))
            },
            decorateInsert: { ctx, rect in
                drawNanoHexMesh(ctx, rect: rect, hexRadius: 12, strokeColor: RGB(0xFFF3D4, alpha: 0.14), lineWidth: 0.9)
            },
            decorateFront: { ctx in
                // Ultra-fine iridescent nanotech micro-hex glint across liquid crimson hull
                drawNanoHexMesh(ctx, rect: frontRect, hexRadius: 19, strokeColor: RGB(0xFF98A0, alpha: 0.075), lineWidth: 0.95)

                // Sculpted organic liquid-crimson contoured shading
                ctx.saveGState()
                ctx.addPath(circlePath(center: CGPoint(x: 320, y: 580), radius: 290))
                ctx.clip()
                drawRadialGradient(ctx, colors: [RGB(0xFF6B72, alpha: 0.36), RGB(0xC91F29, alpha: 0.0)], center: CGPoint(x: 320, y: 580), radius: 290)
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(circlePath(center: CGPoint(x: 710, y: 580), radius: 280))
                ctx.clip()
                drawRadialGradient(ctx, colors: [RGB(0xFF5D65, alpha: 0.24), RGB(0xC91F29, alpha: 0.0)], center: CGPoint(x: 710, y: 580), radius: 280)
                ctx.restoreGState()

                // Flowing organic liquid-gold shoulder/collar arcs
                let leftGoldArc = CGMutablePath()
                leftGoldArc.move(to: CGPoint(x: 74, y: 632))
                leftGoldArc.addCurve(to: CGPoint(x: 368, y: 716), control1: CGPoint(x: 168, y: 618), control2: CGPoint(x: 274, y: 648))
                leftGoldArc.addLine(to: CGPoint(x: 312, y: 716))
                leftGoldArc.addCurve(to: CGPoint(x: 74, y: 668), control1: CGPoint(x: 238, y: 682), control2: CGPoint(x: 156, y: 658))
                leftGoldArc.closeSubpath()

                let rightGoldArc = CGMutablePath()
                rightGoldArc.move(to: CGPoint(x: 950, y: 632))
                rightGoldArc.addCurve(to: CGPoint(x: 656, y: 716), control1: CGPoint(x: 856, y: 618), control2: CGPoint(x: 750, y: 648))
                rightGoldArc.addLine(to: CGPoint(x: 712, y: 716))
                rightGoldArc.addCurve(to: CGPoint(x: 950, y: 668), control1: CGPoint(x: 786, y: 682), control2: CGPoint(x: 868, y: 658))
                rightGoldArc.closeSubpath()

                // Sweeping curved lower waist liquid-gold ribbons
                let leftWaistGold = CGMutablePath()
                leftWaistGold.move(to: CGPoint(x: 74, y: 318))
                leftWaistGold.addCurve(to: CGPoint(x: 392, y: 148), control1: CGPoint(x: 222, y: 298), control2: CGPoint(x: 318, y: 232))
                leftWaistGold.addLine(to: CGPoint(x: 324, y: 148))
                leftWaistGold.addCurve(to: CGPoint(x: 74, y: 266), control1: CGPoint(x: 242, y: 196), control2: CGPoint(x: 162, y: 244))
                leftWaistGold.closeSubpath()

                let rightWaistGold = CGMutablePath()
                rightWaistGold.move(to: CGPoint(x: 950, y: 318))
                rightWaistGold.addCurve(to: CGPoint(x: 632, y: 148), control1: CGPoint(x: 802, y: 298), control2: CGPoint(x: 706, y: 232))
                rightWaistGold.addLine(to: CGPoint(x: 700, y: 148))
                rightWaistGold.addCurve(to: CGPoint(x: 950, y: 266), control1: CGPoint(x: 782, y: 196), control2: CGPoint(x: 862, y: 244))
                rightWaistGold.closeSubpath()

                for p in [leftGoldArc, rightGoldArc, leftWaistGold, rightWaistGold] {
                    drawChamferPlate(
                        ctx,
                        path: p,
                        colors: [RGB(0xFCE49A), RGB(0xDDA946), RGB(0x8D6017)],
                        locations: [0.0, 0.45, 1.0],
                        start: CGPoint(x: 512, y: 716),
                        end: CGPoint(x: 512, y: 148),
                        shadowColor: RGB(0x2E060A, alpha: 0.55),
                        shadowBlur: 12,
                        rimColor: RGB(0xFFF6DC, alpha: 0.65),
                        grooveColor: RGB(0x30080C, alpha: 0.62),
                        grooveWidth: 2.4
                    )
                }

                // Organic sculpted curved rib seams arcing seamlessly around core
                for i in 0..<3 {
                    let dy = CGFloat(i * 68)
                    let leftRib = CGMutablePath()
                    leftRib.move(to: CGPoint(x: 112 + CGFloat(i * 18), y: 548 - dy))
                    leftRib.addCurve(
                        to: CGPoint(x: 416 - CGFloat(i * 10), y: 392 - dy * 0.85),
                        control1: CGPoint(x: 232, y: 522 - dy * 0.9),
                        control2: CGPoint(x: 332, y: 462 - dy * 0.85)
                    )
                    let rightRib = CGMutablePath()
                    rightRib.move(to: CGPoint(x: 912 - CGFloat(i * 18), y: 548 - dy))
                    rightRib.addCurve(
                        to: CGPoint(x: 608 + CGFloat(i * 10), y: 392 - dy * 0.85),
                        control1: CGPoint(x: 792, y: 522 - dy * 0.9),
                        control2: CGPoint(x: 692, y: 462 - dy * 0.85)
                    )
                    drawCurvedSeam(ctx, path: leftRib, width: 3.6, grooveColor: RGB(0x2B0408, alpha: 0.72), bevelColor: RGB(0xFF9EA6, alpha: 0.34))
                    drawCurvedSeam(ctx, path: rightRib, width: 3.6, grooveColor: RGB(0x2B0408, alpha: 0.72), bevelColor: RGB(0xFF9EA6, alpha: 0.34))
                }

                // Center curved nano sternum ridge
                let sternumSeam = CGMutablePath()
                sternumSeam.move(to: CGPoint(x: 512, y: 716))
                sternumSeam.addLine(to: CGPoint(x: 512, y: 576))
                drawCurvedSeam(ctx, path: sternumSeam, width: 3.2, grooveColor: RGB(0x2B0408, alpha: 0.68), bevelColor: RGB(0xFF9EA6, alpha: 0.32))

                // Subtle integrated nanotech curved chest energy pips
                drawGlowingLED(ctx, from: CGPoint(x: 242, y: 586), to: CGPoint(x: 298, y: 562), width: 6.0, glowColor: RGB(0x5AE6FF), coreColor: RGB(0xF6FFFF))
                drawGlowingLED(ctx, from: CGPoint(x: 782, y: 586), to: CGPoint(x: 726, y: 562), width: 6.0, glowColor: RGB(0x5AE6FF), coreColor: RGB(0xF6FFFF))

                // Ambient energy bounce behind Bleeding Edge RT
                ctx.saveGState()
                ctx.addPath(circlePath(center: rtCenter, radius: 260))
                ctx.clip()
                drawRadialGradient(ctx, colors: [RGB(0x5EE8FF, alpha: 0.34), RGB(0x5EE8FF, alpha: 0.08), RGB(0x5EE8FF, alpha: 0.0)], center: rtCenter, radius: 260)
                ctx.restoreGState()

                // Sleek glowing triangular-inside-hex energy node
                let hexOuter = roundedRegularPolygonPath(center: rtCenter, radius: 148, sides: 6, rotation: .pi / 6, cornerRadius: 22)
                drawChamferPlate(
                    ctx,
                    path: hexOuter,
                    colors: [RGB(0xF8DA84), RGB(0xC08C2D), RGB(0x452D0C)],
                    start: CGPoint(x: 380, y: 586),
                    end: CGPoint(x: 644, y: 290),
                    shadowColor: RGB(0x000000, alpha: 0.68),
                    shadowBlur: 18,
                    rimColor: RGB(0xFFF3CF, alpha: 0.62),
                    grooveColor: RGB(0x1E080B, alpha: 0.85),
                    grooveWidth: 3.5
                )

                // Dark obsidian inner hex housing
                let hexInner = roundedRegularPolygonPath(center: rtCenter, radius: 124, sides: 6, rotation: .pi / 6, cornerRadius: 18)
                drawChamferPlate(
                    ctx,
                    path: hexInner,
                    colors: [RGB(0x282E3A), RGB(0x0C1018)],
                    start: CGPoint(x: 400, y: 566),
                    end: CGPoint(x: 624, y: 310),
                    shadowBlur: 0,
                    rimColor: RGB(0x70E6FF, alpha: 0.35),
                    grooveColor: RGB(0x060A10, alpha: 0.9),
                    grooveWidth: 2.5
                )

                // Inverted rounded glowing triangle energy core (point down)
                let triCenter = CGPoint(x: rtCenter.x, y: rtCenter.y + 2)
                let triOuter = roundedRegularPolygonPath(center: triCenter, radius: 98, sides: 3, rotation: -.pi / 2, cornerRadius: 16)
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 28, color: RGB(0x4EE4FF, alpha: 0.95).cg)
                ctx.addPath(triOuter)
                ctx.setFillColor(RGB(0x88EEFF).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(triOuter)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xCFF8FF), RGB(0x48D4FF), RGB(0x1680D8)],
                    center: CGPoint(x: rtCenter.x, y: rtCenter.y + 2),
                    radius: 108
                )
                ctx.restoreGState()

                // Inner precision dark triangular frame line + blazing heart
                let triMid = roundedRegularPolygonPath(center: triCenter, radius: 66, sides: 3, rotation: -.pi / 2, cornerRadius: 10)
                ctx.saveGState()
                ctx.addPath(triMid)
                ctx.setStrokeColor(RGB(0x114570, alpha: 0.56).cg)
                ctx.setLineWidth(4.5)
                ctx.strokePath()
                ctx.addPath(triMid)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.92).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()

                let triHeart = roundedRegularPolygonPath(center: triCenter, radius: 42, sides: 3, rotation: -.pi / 2, cornerRadius: 8)
                ctx.saveGState()
                ctx.addPath(triHeart)
                ctx.setFillColor(RGB(0xFFFFFF).cg)
                ctx.fillPath()
                ctx.restoreGState()

                drawClearcoatSheen(ctx, path: folderFrontPath(), rect: frontRect, alpha: 0.25, tilt: 0.36)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.025, seed: 5099)
            }
        )
    }

    // MARK: - 10. Mark LXXXV (Endgame Classic Gold Shoulders + Crimson Chest + Pent/Hex RT)

    private static func renderMark85() -> CGImage {
        makeSuitFolder(
            backTop: RGB(0xF0C866),
            backBottom: RGB(0x9C6E1D),
            frontTop: RGB(0xBF1C24),
            frontBottom: RGB(0x49070B),
            insertTop: RGB(0xB81C24),
            insertBottom: RGB(0x52090D),
            backRimAlpha: 0.38,
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullRect, opacity: 0.068, seed: 8501, horizontal: true, streaks: 220)
                // Crisp crimson lower back strip transitioning from classic gold shoulders
                let lowerBack = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: 590)
                ctx.saveGState()
                ctx.clip(to: lowerBack)
                drawLinearGradient(ctx, colors: [RGB(0xA4171E), RGB(0x48070B)], start: CGPoint(x: 512, y: 738), end: CGPoint(x: 512, y: 148))
                ctx.restoreGState()
                drawPanelSeam(ctx, points: [CGPoint(x: 74, y: 738), CGPoint(x: 950, y: 738)], width: 4.0)
            },
            decorateInsert: { ctx, rect in
                drawNanoHexMesh(ctx, rect: rect, hexRadius: 14, strokeColor: RGB(0xFF9EA2, alpha: 0.08))
                let collarGold = roundedPolygonPath([
                    CGPoint(x: rect.midX - 240, y: rect.maxY), CGPoint(x: rect.midX + 240, y: rect.maxY),
                    CGPoint(x: rect.midX + 190, y: rect.minY), CGPoint(x: rect.midX - 190, y: rect.minY),
                ], radius: 14)
                drawChamferPlate(
                    ctx,
                    path: collarGold,
                    colors: [RGB(0xF6D376), RGB(0xBC8C2D)],
                    start: CGPoint(x: rect.midX, y: rect.maxY),
                    end: CGPoint(x: rect.midX, y: rect.minY),
                    grooveWidth: 2.5
                )
            },
            decorateFront: { ctx in
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.065, seed: 8502, horizontal: true, streaks: 240)
                drawNanoHexMesh(ctx, rect: frontRect, hexRadius: 20, strokeColor: RGB(0xFF9EA2, alpha: 0.06), lineWidth: 0.85)

                // Bold sculpted classic-gold shoulder & upper-chest armor plates sweeping inward!
                let goldShoulderLeft: [CGPoint] = [
                    CGPoint(x: 74, y: 716), CGPoint(x: 416, y: 716),
                    CGPoint(x: 348, y: 586), CGPoint(x: 244, y: 508),
                    CGPoint(x: 196, y: 392), CGPoint(x: 74, y: 356),
                ]
                for pts in [goldShoulderLeft, mirrorX(goldShoulderLeft)] {
                    drawChamferPlate(
                        ctx,
                        path: roundedPolygonPath(pts, radius: 22),
                        colors: [RGB(0xFCE298), RGB(0xE2B652), RGB(0xB48224), RGB(0x7B5410)],
                        locations: [0.0, 0.36, 0.72, 1.0],
                        start: CGPoint(x: 512, y: 716),
                        end: CGPoint(x: 512, y: 356),
                        shadowColor: RGB(0x2B0509, alpha: 0.62),
                        shadowBlur: 16,
                        rimColor: RGB(0xFFF6DB, alpha: 0.64),
                        grooveColor: RGB(0x2C0D0C, alpha: 0.78),
                        grooveWidth: 3.8,
                        texture: { c in
                            drawBrushedMetal(c, rect: frontRect, opacity: 0.075, seed: 8503, streaks: 120)
                        }
                    )
                }

                // Bold crimson muscular central sternum & armored pectoral bay
                let centralChest = roundedPolygonPath([
                    CGPoint(x: 382, y: 716), CGPoint(x: 642, y: 716),
                    CGPoint(x: 778, y: 552), CGPoint(x: 760, y: 378),
                    CGPoint(x: 656, y: 274), CGPoint(x: 368, y: 274),
                    CGPoint(x: 264, y: 378), CGPoint(x: 246, y: 552),
                ], radius: 24)
                drawChamferPlate(
                    ctx,
                    path: centralChest,
                    colors: [RGB(0xCE222A), RGB(0x961219), RGB(0x4E080C)],
                    locations: [0.0, 0.48, 1.0],
                    start: CGPoint(x: 512, y: 716),
                    end: CGPoint(x: 512, y: 274),
                    shadowColor: RGB(0x000000, alpha: 0.56),
                    shadowBlur: 16,
                    rimColor: RGB(0xFF9EA6, alpha: 0.36),
                    grooveColor: RGB(0x2A080A, alpha: 0.76),
                    grooveWidth: 3.6,
                    texture: { c in
                        drawNanoHexMesh(c, rect: frontRect, hexRadius: 16, strokeColor: RGB(0xFFAEB4, alpha: 0.06), lineWidth: 0.85)
                    }
                )

                // Classic sculpted gold abdominal side flank strips framing lower crimson core
                let absGoldLeft = roundedPolygonPath([
                    CGPoint(x: 74, y: 298), CGPoint(x: 248, y: 278),
                    CGPoint(x: 312, y: 148), CGPoint(x: 74, y: 148),
                ], radius: 16)
                let absGoldRight = roundedPolygonPath(mirrorX([
                    CGPoint(x: 74, y: 298), CGPoint(x: 248, y: 278),
                    CGPoint(x: 312, y: 148), CGPoint(x: 74, y: 148),
                ]), radius: 16)
                for p in [absGoldLeft, absGoldRight] {
                    drawChamferPlate(
                        ctx,
                        path: p,
                        colors: [RGB(0xF6D376), RGB(0xC29132), RGB(0x7D5712)],
                        start: CGPoint(x: 512, y: 298),
                        end: CGPoint(x: 512, y: 148),
                        rimColor: RGB(0xFFF3CF, alpha: 0.54),
                        grooveColor: RGB(0x2C0F0B, alpha: 0.75),
                        grooveWidth: 3.4
                    )
                }

                // Classic curved gold collarbone rib accents sweeping gently toward RT
                let ribGoldL = CGMutablePath()
                ribGoldL.move(to: CGPoint(x: 192, y: 542))
                ribGoldL.addCurve(to: CGPoint(x: 382, y: 500), control1: CGPoint(x: 266, y: 540), control2: CGPoint(x: 326, y: 526))
                let ribGoldR = CGMutablePath()
                ribGoldR.move(to: CGPoint(x: 832, y: 542))
                ribGoldR.addCurve(to: CGPoint(x: 642, y: 500), control1: CGPoint(x: 758, y: 540), control2: CGPoint(x: 698, y: 526))
                drawCurvedSeam(ctx, path: ribGoldL, width: 6.5, grooveColor: RGB(0x2B0C0B, alpha: 0.75), bevelColor: RGB(0xF5D276, alpha: 0.90), bevelOffset: CGSize(width: 0, height: -2.0))
                drawCurvedSeam(ctx, path: ribGoldR, width: 6.5, grooveColor: RGB(0x2B0C0B, alpha: 0.75), bevelColor: RGB(0xF5D276, alpha: 0.90), bevelOffset: CGSize(width: 0, height: -2.0))

                // Lower crimson abdominal horizontal segment grooves
                drawPanelSeam(ctx, points: [CGPoint(x: 364, y: 232), CGPoint(x: 660, y: 232)], width: 3.0, grooveAlpha: 0.65, bevelAlpha: 0.30)
                drawPanelSeam(ctx, points: [CGPoint(x: 376, y: 184), CGPoint(x: 648, y: 184)], width: 3.0, grooveAlpha: 0.65, bevelAlpha: 0.30)
                drawPanelSeam(ctx, points: [CGPoint(x: 512, y: 716), CGPoint(x: 512, y: 586)], width: 3.0, grooveAlpha: 0.65, bevelAlpha: 0.30)

                // Subtle Endgame LED accent bars tucked along shoulder seams & lower obliques
                drawGlowingLED(ctx, from: CGPoint(x: 242, y: 616), to: CGPoint(x: 318, y: 598), width: 5.5, glowColor: RGB(0x6EEBFF), coreColor: RGB(0xFAFFFF), trayPadding: 3.5)
                drawGlowingLED(ctx, from: CGPoint(x: 782, y: 616), to: CGPoint(x: 706, y: 598), width: 5.5, glowColor: RGB(0x6EEBFF), coreColor: RGB(0xFAFFFF), trayPadding: 3.5)
                drawGlowingLED(ctx, from: CGPoint(x: 158, y: 316), to: CGPoint(x: 222, y: 304), width: 5.0, glowColor: RGB(0x6EEBFF), coreColor: RGB(0xFAFFFF), trayPadding: 3.0)
                drawGlowingLED(ctx, from: CGPoint(x: 866, y: 316), to: CGPoint(x: 802, y: 304), width: 5.0, glowColor: RGB(0x6EEBFF), coreColor: RGB(0xFAFFFF), trayPadding: 3.0)

                // Ambient reactor bounce onto crimson/gold plates
                ctx.saveGState()
                ctx.addPath(circlePath(center: rtCenter, radius: 265))
                ctx.clip()
                drawRadialGradient(ctx, colors: [RGB(0x62E2FF, alpha: 0.34), RGB(0x62E2FF, alpha: 0.08), RGB(0x62E2FF, alpha: 0.0)], center: rtCenter, radius: 265)
                ctx.restoreGState()

                // Iconic Endgame pentagonal/hexagonal hybrid white-blue reactor housing
                let outerShieldPts: [CGPoint] = [
                    CGPoint(x: 416, y: 562), CGPoint(x: 608, y: 562),
                    CGPoint(x: 660, y: 452), CGPoint(x: 616, y: 342),
                    CGPoint(x: 512, y: 294), CGPoint(x: 408, y: 342),
                    CGPoint(x: 364, y: 452),
                ]
                let outerShield = roundedPolygonPath(outerShieldPts, radius: 20)
                drawChamferPlate(
                    ctx,
                    path: outerShield,
                    colors: [RGB(0xF8DC88), RGB(0xC69332), RGB(0x52390D)],
                    start: CGPoint(x: 390, y: 562),
                    end: CGPoint(x: 634, y: 294),
                    shadowColor: RGB(0x000000, alpha: 0.72),
                    shadowBlur: 18,
                    rimColor: RGB(0xFFF5D8, alpha: 0.64),
                    grooveColor: RGB(0x1E080A, alpha: 0.88),
                    grooveWidth: 4.0
                )

                let innerShieldPts: [CGPoint] = [
                    CGPoint(x: 428, y: 540), CGPoint(x: 596, y: 540),
                    CGPoint(x: 636, y: 450), CGPoint(x: 598, y: 360),
                    CGPoint(x: 512, y: 320), CGPoint(x: 426, y: 360),
                    CGPoint(x: 388, y: 450),
                ]
                let innerShield = roundedPolygonPath(innerShieldPts, radius: 16)
                drawChamferPlate(
                    ctx,
                    path: innerShield,
                    colors: [RGB(0x28303D), RGB(0x0C1118)],
                    start: CGPoint(x: 410, y: 540),
                    end: CGPoint(x: 614, y: 320),
                    shadowBlur: 0,
                    rimColor: RGB(0x88EEFF, alpha: 0.36),
                    grooveColor: RGB(0x080C12, alpha: 0.9),
                    grooveWidth: 2.5
                )

                let crystalPts: [CGPoint] = [
                    CGPoint(x: 444, y: 518), CGPoint(x: 580, y: 518),
                    CGPoint(x: 612, y: 448), CGPoint(x: 580, y: 378),
                    CGPoint(x: 512, y: 348), CGPoint(x: 444, y: 378),
                    CGPoint(x: 412, y: 448),
                ]
                let crystal = roundedPolygonPath(crystalPts, radius: 12)
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 24, color: RGB(0x5AE2FF, alpha: 0.95).cg)
                ctx.addPath(crystal)
                ctx.setFillColor(RGB(0x96EDFF).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(crystal)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xDCF8FF), RGB(0x5AD6FF), RGB(0x1E8EE0)],
                    center: CGPoint(x: 512, y: 442),
                    radius: 112
                )
                // Crisp subtle internal crystal facet lines meeting center
                let hub = CGPoint(x: 512, y: 442)
                ctx.setStrokeColor(RGB(0x155280, alpha: 0.42).cg)
                ctx.setLineWidth(3.0)
                for pt in crystalPts {
                    ctx.move(to: hub)
                    ctx.addLine(to: pt)
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Bright white-blue faceted core heart
                let coreHex = roundedPolygonPath([
                    CGPoint(x: 478, y: 478), CGPoint(x: 546, y: 478),
                    CGPoint(x: 562, y: 442), CGPoint(x: 546, y: 406),
                    CGPoint(x: 512, y: 392), CGPoint(x: 478, y: 406),
                    CGPoint(x: 462, y: 442),
                ], radius: 8)
                ctx.saveGState()
                ctx.addPath(coreHex)
                ctx.setFillColor(RGB(0xFFFFFF).cg)
                ctx.fillPath()
                ctx.restoreGState()

                drawClearcoatSheen(ctx, path: folderFrontPath(), rect: frontRect, alpha: 0.23)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.026, seed: 8599)
            }
        )
    }

    // MARK: - Pack Cover Renderer (1200x720 Dramatic Dark Crimson-Gold Radial Brushed Backdrop)

    private static func renderIronManCover(images: [CGImage]) -> CGImage {
        let w = 1200
        let h = 720
        let rect = CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h))
        let center = CGPoint(x: CGFloat(w) * 0.5, y: CGFloat(h) * 0.52)
        let ctx = makeRectContext(width: w, height: h)

        // Base deep obsidian-crimson backdrop
        drawLinearGradient(
            ctx,
            colors: [RGB(0x2E0A0E), RGB(0x160508), RGB(0x090305)],
            locations: [0.0, 0.54, 1.0],
            start: CGPoint(x: 0, y: CGFloat(h)),
            end: CGPoint(x: CGFloat(w), y: 0)
        )

        // Dramatic molten gold & deep crimson radial ambient glows
        ctx.saveGState()
        ctx.clip(to: rect)
        drawRadialGradient(
            ctx,
            colors: [RGB(0xF0BA4A, alpha: 0.34), RGB(0xA61E24, alpha: 0.16), RGB(0x000000, alpha: 0.0)],
            center: center,
            radius: 560
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xD8242C, alpha: 0.26), RGB(0xD8242C, alpha: 0.0)],
            center: CGPoint(x: 240, y: 460),
            radius: 420
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0x4BD8FF, alpha: 0.20), RGB(0x4BD8FF, alpha: 0.0)],
            center: CGPoint(x: 920, y: 420),
            radius: 360
        )
        ctx.restoreGState()

        // Radial sunburst brushed metallic rays emanating from center
        ctx.saveGState()
        ctx.clip(to: rect)
        var s: UInt64 = 0x5741524B41524D4F
        for i in 0..<180 {
            let angle = (CGFloat(i) / 180.0) * (.pi * 2) + (nextRand(&s) - 0.5) * 0.015
            let isGold = i % 3 == 0
            let alpha = 0.02 + nextRand(&s) * 0.055
            ctx.setStrokeColor((isGold ? RGB(0xF6D276, alpha: alpha) : RGB(0xFFFFFF, alpha: alpha * 0.55)).cg)
            ctx.setLineWidth(1.0 + nextRand(&s) * 2.4)
            let rInner = 40 + nextRand(&s) * 90
            let rOuter: CGFloat = 860
            ctx.move(to: CGPoint(x: center.x + cos(angle) * rInner, y: center.y + sin(angle) * rInner))
            ctx.addLine(to: CGPoint(x: center.x + cos(angle) * rOuter, y: center.y + sin(angle) * rOuter))
            ctx.strokePath()
        }
        ctx.restoreGState()

        // Fine horizontal workshop brushing
        drawBrushedMetal(ctx, rect: rect, opacity: 0.055, seed: 9901, horizontal: true, streaks: 240)

        // Subtle dark-gold corner brackets & Hall-of-Armor machined lines
        drawPanelSeam(ctx, points: [CGPoint(x: 0, y: 616), CGPoint(x: 210, y: 616), CGPoint(x: 294, y: 720)], width: 2.2, grooveAlpha: 0.65, bevelAlpha: 0.22)
        drawPanelSeam(ctx, points: [CGPoint(x: 1200, y: 108), CGPoint(x: 980, y: 108), CGPoint(x: 896, y: 0)], width: 2.2, grooveAlpha: 0.65, bevelAlpha: 0.22)
        for pt in [CGPoint(x: 42, y: 678), CGPoint(x: 1158, y: 678), CGPoint(x: 42, y: 42), CGPoint(x: 1158, y: 42)] {
            drawHexBolt(ctx, center: pt, radius: 9.0, metal: RGB(0xC99E4E))
        }

        // Subtle radial stage spotlight beneath fanned hero folders
        ctx.saveGState()
        let floorEllipse = CGRect(x: 190, y: 68, width: 820, height: 110)
        ctx.addEllipse(in: floorEllipse)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.62), RGB(0x000000, alpha: 0.0)],
            center: CGPoint(x: 600, y: 123),
            radius: 400
        )
        ctx.restoreGState()

        // Fanning left (mark6 / fallback), right (mark85 / fallback), center hero (mark3 / fallback)
        let placements: [(x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
            (300, 330, 396, 0.14),
            (900, 330, 396, -0.14),
            (600, 366, 462, 0.0),
        ]
        for (idx, p) in placements.enumerated() where idx < images.count {
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: p.y)
            ctx.rotate(by: p.angle)
            ctx.setShadow(offset: CGSize(width: 0, height: -24), blur: 44, color: RGB(0x000000, alpha: 0.56).cg)
            ctx.draw(images[idx], in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
            ctx.restoreGState()
        }

        addSubtleNoise(ctx, rect: rect, opacity: 0.032, seed: 9999)
        return ctx.makeImage()!
    }
}
