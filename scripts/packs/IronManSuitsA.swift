import AppKit
import CoreGraphics
import Foundation

enum IronManSuitsA {
    private static let packID = "pack-iron-man-suits"
    private static let categoryName = "Iron Man Suits"
    private static let folderSubpath = "IconPacks/IronManSuits"

    private struct IconDef {
        let id: String
        let name: String
        let render: () -> CGImage
    }

    static func generate(resourcesDir: URL) throws -> (specs: [IconSpec], rendered: [(String, CGImage)]) {
        let defs: [IconDef] = [
            IconDef(id: "im-mark-1", name: "Mark I", render: renderMark1),
            IconDef(id: "im-mark-2", name: "Mark II", render: renderMark2),
            IconDef(id: "im-mark-3", name: "Mark III", render: renderMark3),
            IconDef(id: "im-mark-4", name: "Mark IV", render: renderMark4),
            IconDef(id: "im-mark-5", name: "Mark V", render: renderMark5),
            IconDef(id: "im-mark-6", name: "Mark VI", render: renderMark6),
            IconDef(id: "im-mark-7", name: "Mark VII", render: renderMark7),
            IconDef(id: "im-mark-17", name: "Mark XVII Heartbreaker", render: renderMark17),
            IconDef(id: "im-mark-21", name: "Mark XXI Midas", render: renderMark21),
            IconDef(id: "im-mark-33", name: "Mark XXXIII Silver Centurion", render: renderMark33),
        ]

        let outDir = resourcesDir.appendingPathComponent(folderSubpath)
        try ensureDir(outDir)

        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []

        for def in defs {
            let img = def.render()
            try savePNG(img, to: outDir.appendingPathComponent("\(def.id).png"))
            specs.append(IconSpec(
                id: def.id,
                name: def.name,
                category: categoryName,
                packID: packID,
                imagePath: "\(folderSubpath)/\(def.id).png",
                isPaid: true
            ))
            rendered.append((def.id, img))
        }

        return (specs: specs, rendered: rendered)
    }

    // MARK: - Shared Geometry

    private static let midX: CGFloat = 512
    private static let frontMidY: CGFloat = (folderBottom + folderFrontTop) * 0.5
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

    private static func nextUnit(_ state: inout UInt64) -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((state >> 40) & 0xFFFFFF) / CGFloat(0x1000000)
    }

    private static func mirrorX(_ points: [CGPoint], axis: CGFloat = 512) -> [CGPoint] {
        points.map { CGPoint(x: axis * 2 - $0.x, y: $0.y) }
    }

    private static func poly(_ points: [CGPoint], close: Bool = true) -> CGPath {
        let p = CGMutablePath()
        guard let first = points.first else { return p }
        p.move(to: first)
        for pt in points.dropFirst() {
            p.addLine(to: pt)
        }
        if close { p.closeSubpath() }
        return p
    }

    private static func roundedPoly(_ points: [CGPoint], radius: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let count = points.count
        guard count >= 3 else { return poly(points) }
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

    private static func stadiumPath(rect: CGRect) -> CGPath {
        let r = min(rect.width, rect.height) * 0.5
        return CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil)
    }

    private static func invertedTrianglePoints(
        center: CGPoint,
        topWidth: CGFloat,
        height: CGFloat,
        bottomFlatHalf: CGFloat = 0
    ) -> [CGPoint] {
        let halfW = topWidth * 0.5
        let topY = center.y + height * 0.44
        let botY = center.y - height * 0.56
        if bottomFlatHalf > 0.5 {
            return [
                CGPoint(x: center.x - halfW, y: topY),
                CGPoint(x: center.x + halfW, y: topY),
                CGPoint(x: center.x + bottomFlatHalf, y: botY),
                CGPoint(x: center.x - bottomFlatHalf, y: botY),
            ]
        }
        return [
            CGPoint(x: center.x - halfW, y: topY),
            CGPoint(x: center.x + halfW, y: topY),
            CGPoint(x: center.x, y: botY),
        ]
    }

    private static func invertedTrianglePath(
        center: CGPoint,
        topWidth: CGFloat,
        height: CGFloat,
        cornerRadius: CGFloat,
        bottomFlatHalf: CGFloat = 0
    ) -> CGPath {
        roundedPoly(
            invertedTrianglePoints(
                center: center,
                topWidth: topWidth,
                height: height,
                bottomFlatHalf: bottomFlatHalf
            ),
            radius: cornerRadius
        )
    }

    private static func regularPolygonPath(center: CGPoint, radius: CGFloat, sides: Int, rotation: CGFloat = 0) -> CGPath {
        let p = CGMutablePath()
        for i in 0..<sides {
            let a = rotation + CGFloat(i) * (2 * .pi / CGFloat(sides))
            let pt = CGPoint(x: center.x + cos(a) * radius, y: center.y + sin(a) * radius)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    // MARK: - Surface & Material Textures

    private static func drawAngledBrushedMetal(
        _ ctx: CGContext,
        rect: CGRect,
        angleDeg: CGFloat,
        opacity: CGFloat = 0.08,
        seed: UInt64 = 101,
        streaks: Int = 260,
        widthRange: ClosedRange<CGFloat> = 0.55...1.8
    ) {
        ctx.saveGState()
        ctx.clip(to: rect)
        ctx.translateBy(x: rect.midX, y: rect.midY)
        ctx.rotate(by: angleDeg * .pi / 180.0)

        let diag = hypot(rect.width, rect.height)
        let halfW = diag * 0.55
        let halfH = diag * 0.55
        var s = seed &+ 0x9E3779B97F4A7C15

        for _ in 0..<streaks {
            let bright = nextUnit(&s) > 0.46
            let alpha = opacity * (0.22 + nextUnit(&s) * 0.92)
            let w = widthRange.lowerBound + nextUnit(&s) * (widthRange.upperBound - widthRange.lowerBound)
            let y = -halfH + nextUnit(&s) * (halfH * 2)
            let len = diag * (0.24 + nextUnit(&s) * 0.85)
            let x0 = -halfW + nextUnit(&s) * (halfW * 2 - len * 0.3)

            ctx.setStrokeColor(RGB(bright ? 0xFFFFFF : 0x000000, alpha: alpha).cg)
            ctx.setLineWidth(w)
            ctx.move(to: CGPoint(x: x0, y: y))
            ctx.addLine(to: CGPoint(x: x0 + len, y: y))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawRadialLatheLines(
        _ ctx: CGContext,
        center: CGPoint,
        innerR: CGFloat,
        outerR: CGFloat,
        rings: Int = 38,
        opacity: CGFloat = 0.11,
        seed: UInt64 = 71
    ) {
        ctx.saveGState()
        let clipPath = CGMutablePath()
        clipPath.addEllipse(in: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2))
        clipPath.addEllipse(in: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2))
        ctx.addPath(clipPath)
        ctx.clip(using: .evenOdd)

        var s = seed &+ 0x517CC1B727220A95
        let step = (outerR - innerR) / CGFloat(max(1, rings))
        for i in 0..<rings {
            let r = innerR + (CGFloat(i) + 0.5) * step
            let bright = nextUnit(&s) > 0.45
            let alpha = opacity * (0.20 + nextUnit(&s) * 0.80)
            ctx.setStrokeColor(RGB(bright ? 0xFFFFFF : 0x000000, alpha: alpha).cg)
            ctx.setLineWidth(0.65 + nextUnit(&s) * 1.15)
            ctx.addPath(circlePath(center: center, radius: r))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawHammeredIronTexture(
        _ ctx: CGContext,
        rect: CGRect,
        count: Int = 220,
        opacity: CGFloat = 0.24,
        seed: UInt64 = 19
    ) {
        var s = seed &+ 0xD1B54A32D192ED03
        for _ in 0..<count {
            let cx = rect.minX + nextUnit(&s) * rect.width
            let cy = rect.minY + nextUnit(&s) * rect.height
            let rx = 12 + nextUnit(&s) * 34
            let ry = rx * (0.68 + nextUnit(&s) * 0.52)
            let ang = nextUnit(&s) * .pi
            let depth = 0.45 + nextUnit(&s) * 0.75

            ctx.saveGState()
            ctx.translateBy(x: cx, y: cy)
            ctx.rotate(by: ang)
            let dimple = CGPath(ellipseIn: CGRect(x: -rx * 0.5, y: -ry * 0.5, width: rx, height: ry), transform: nil)
            ctx.addPath(dimple)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [
                    RGB(0x000000, alpha: opacity * depth * 0.72),
                    RGB(0x302C29, alpha: opacity * depth * 0.22),
                    RGB(0xD8DCE0, alpha: opacity * depth * 0.42),
                ],
                center: CGPoint(x: rx * 0.14, y: -ry * 0.12),
                radius: max(rx, ry) * 0.72
            )
            ctx.restoreGState()
        }
    }

    private static func drawScratches(
        _ ctx: CGContext,
        rect: CGRect,
        count: Int = 65,
        opacity: CGFloat = 0.18,
        color: RGB = RGB(0xE8EEF5),
        seed: UInt64 = 307
    ) {
        ctx.saveGState()
        ctx.clip(to: rect)
        var s = seed &+ 0x94D049BB133111EB
        ctx.setLineCap(.round)
        for _ in 0..<count {
            let x0 = rect.minX + nextUnit(&s) * rect.width
            let y0 = rect.minY + nextUnit(&s) * rect.height
            let len = 14 + nextUnit(&s) * 90
            let ang = nextUnit(&s) * .pi * 2
            let x1 = x0 + cos(ang) * len
            let y1 = y0 + sin(ang) * len
            let w = 0.7 + nextUnit(&s) * 1.4
            let a = opacity * (0.25 + nextUnit(&s) * 0.85)
            // Dark micro-groove under bright burr
            ctx.setStrokeColor(RGB(0x000000, alpha: a * 0.65).cg)
            ctx.setLineWidth(w + 0.7)
            ctx.move(to: CGPoint(x: x0, y: y0 - 0.8))
            ctx.addLine(to: CGPoint(x: x1, y: y1 - 0.8))
            ctx.strokePath()

            ctx.setStrokeColor(color.alpha(a).cg)
            ctx.setLineWidth(w)
            ctx.move(to: CGPoint(x: x0, y: y0))
            ctx.addLine(to: CGPoint(x: x1, y: y1))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawSootSpots(
        _ ctx: CGContext,
        spots: [(center: CGPoint, radius: CGFloat, alpha: CGFloat, tint: RGB)]
    ) {
        for spot in spots {
            let path = circlePath(center: spot.center, radius: spot.radius)
            ctx.saveGState()
            ctx.addPath(path)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [
                    spot.tint.alpha(spot.alpha),
                    spot.tint.alpha(spot.alpha * 0.42),
                    spot.tint.alpha(0.0),
                ],
                center: spot.center,
                radius: spot.radius
            )
            ctx.restoreGState()
        }
    }

    private static func drawSpecularSweep(
        _ ctx: CGContext,
        rect: CGRect,
        centerX: CGFloat,
        width: CGFloat,
        tilt: CGFloat = 150,
        alpha: CGFloat = 0.16,
        tint: RGB = RGB(0xFFFFFF)
    ) {
        let band = poly([
            CGPoint(x: centerX - width * 0.5 - tilt * 0.5, y: rect.minY - 30),
            CGPoint(x: centerX + width * 0.5 - tilt * 0.5, y: rect.minY - 30),
            CGPoint(x: centerX + width * 0.5 + tilt * 0.5, y: rect.maxY + 30),
            CGPoint(x: centerX - width * 0.5 + tilt * 0.5, y: rect.maxY + 30),
        ])
        ctx.saveGState()
        ctx.addPath(band)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [tint.alpha(0.0), tint.alpha(alpha * 0.55), tint.alpha(alpha), tint.alpha(alpha * 0.45), tint.alpha(0.0)],
            locations: [0.0, 0.25, 0.5, 0.72, 1.0],
            start: CGPoint(x: centerX - width * 0.5, y: rect.midY),
            end: CGPoint(x: centerX + width * 0.5, y: rect.midY)
        )
        ctx.restoreGState()
    }

    private static func drawConicMetalSheen(
        _ ctx: CGContext,
        center: CGPoint,
        innerR: CGFloat,
        outerR: CGFloat,
        alpha: CGFloat = 0.18
    ) {
        let ring = CGMutablePath()
        ring.addEllipse(in: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2))
        ring.addEllipse(in: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2))

        ctx.saveGState()
        ctx.addPath(ring)
        ctx.clip(using: .evenOdd)

        let slices = 36
        for i in 0..<slices {
            let a0 = CGFloat(i) * (2 * .pi / CGFloat(slices))
            let a1 = a0 + (2 * .pi / CGFloat(slices)) + 0.012
            let wave = cos((a0 - .pi * 0.75) * 2.0)
            let isBright = wave > 0
            let a = abs(wave) * alpha
            if a < 0.004 { continue }
            ctx.beginPath()
            ctx.move(to: center)
            ctx.addArc(center: center, radius: outerR + 4, startAngle: a0, endAngle: a1, clockwise: false)
            ctx.closePath()
            ctx.setFillColor(RGB(isBright ? 0xFFFFFF : 0x000000, alpha: a).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()
    }

    // MARK: - Plates, Seams, Vents & Fasteners

    private static func drawArmorPlate(
        _ ctx: CGContext,
        path: CGPath,
        colors: [RGB],
        locations: [CGFloat]? = nil,
        start: CGPoint,
        end: CGPoint,
        brushAngle: CGFloat? = nil,
        brushOpacity: CGFloat = 0.055,
        brushSeed: UInt64 = 11,
        edgeHighlight: RGB = RGB(0xFFFFFF, alpha: 0.42),
        edgeShadow: RGB = RGB(0x000000, alpha: 0.62),
        bevelWidth: CGFloat = 3.0,
        castShadow: Bool = true,
        shadowBlur: CGFloat = 12,
        shadowOffsetY: CGFloat = -5
    ) {
        if castShadow {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: shadowOffsetY), blur: shadowBlur, color: RGB(0x000000, alpha: 0.48).cg)
            ctx.addPath(path)
            ctx.setFillColor(RGB(0x000000, alpha: 0.85).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        let bounds = path.boundingBoxOfPath
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(ctx, colors: colors, locations: locations, start: start, end: end)
        if let angle = brushAngle {
            drawAngledBrushedMetal(ctx, rect: bounds, angleDeg: angle, opacity: brushOpacity, seed: brushSeed, streaks: 110)
        }
        addSubtleNoise(ctx, rect: bounds, opacity: 0.04, seed: brushSeed &+ 37, blend: .softLight)

        // Inner bevel catch-light (upper-left shifted) and lower shade
        ctx.saveGState()
        ctx.translateBy(x: 1.8, y: -2.0)
        ctx.addPath(path)
        ctx.setStrokeColor(edgeHighlight.cg)
        ctx.setLineWidth(bevelWidth * 1.4)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.translateBy(x: -1.8, y: 2.2)
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0x000000, alpha: edgeShadow.a * 0.46).cg)
        ctx.setLineWidth(bevelWidth * 1.5)
        ctx.strokePath()
        ctx.restoreGState()
        ctx.restoreGState()

        // Crisp outer seam trough
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(edgeShadow.cg)
        ctx.setLineWidth(bevelWidth)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawPanelSeam(
        _ ctx: CGContext,
        path: CGPath,
        width: CGFloat = 3.8,
        grooveAlpha: CGFloat = 0.72,
        highlightOffset: CGSize = CGSize(width: 0, height: -2.2),
        highlightAlpha: CGFloat = 0.28,
        highlightColor: RGB = RGB(0xFFFFFF)
    ) {
        ctx.saveGState()
        ctx.translateBy(x: highlightOffset.width, y: highlightOffset.height)
        ctx.addPath(path)
        ctx.setStrokeColor(highlightColor.alpha(highlightAlpha).cg)
        ctx.setLineWidth(max(1.2, width * 0.56))
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0x000000, alpha: grooveAlpha).cg)
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawWeldBead(_ ctx: CGContext, from a: CGPoint, to b: CGPoint, thickness: CGFloat = 8.0, seed: UInt64 = 5) {
        var s = seed &+ 0xABCDEF0123456789
        let dx = b.x - a.x
        let dy = b.y - a.y
        let dist = hypot(dx, dy)
        let steps = max(4, Int(dist / (thickness * 0.78)))
        let nx = -dy / max(1, dist)
        let ny = dx / max(1, dist)

        // Scorched backing streak
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0x0D0906, alpha: 0.72).cg)
        ctx.setLineWidth(thickness * 2.1)
        ctx.setLineCap(.round)
        ctx.move(to: a)
        ctx.addLine(to: b)
        ctx.strokePath()
        ctx.restoreGState()

        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let jitter = (nextUnit(&s) - 0.5) * 2.6
            let cx = a.x + dx * t + nx * jitter
            let cy = a.y + dy * t + ny * jitter
            let r = thickness * (0.48 + nextUnit(&s) * 0.30)
            let bead = circlePath(center: CGPoint(x: cx, y: cy), radius: r)

            ctx.saveGState()
            ctx.addPath(bead)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0x8D8A86), RGB(0x4D4945), RGB(0x1D1A18)],
                center: CGPoint(x: cx - r * 0.28, y: cy + r * 0.32),
                radius: r * 1.35
            )
            ctx.restoreGState()
        }
    }

    private enum BoltStyle {
        case flushRivet
        case domedRivet
        case hexBolt
        case socketHex
        case slottedScrew(angle: CGFloat)
    }

    private static func drawBolt(
        _ ctx: CGContext,
        center: CGPoint,
        radius: CGFloat,
        style: BoltStyle,
        color: RGB
    ) {
        let well = circlePath(center: center, radius: radius * 1.24)
        switch style {
        case .flushRivet:
            ctx.saveGState()
            ctx.addPath(circlePath(center: center, radius: radius * 1.12))
            ctx.setFillColor(RGB(0x000000, alpha: 0.34).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(circlePath(center: center, radius: radius))
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [color.blended(with: RGB(0xFFFFFF), amount: 0.42), color, color.blended(with: RGB(0x000000), amount: 0.44)],
                center: CGPoint(x: center.x - radius * 0.28, y: center.y + radius * 0.32),
                radius: radius * 1.4
            )
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(circlePath(center: center, radius: radius))
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.28).cg)
            ctx.setLineWidth(max(0.9, radius * 0.16))
            ctx.strokePath()
            ctx.restoreGState()

        case .domedRivet:
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -radius * 0.25), blur: radius * 0.45, color: RGB(0x000000, alpha: 0.56).cg)
            ctx.addPath(circlePath(center: center, radius: radius))
            ctx.setFillColor(color.cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(circlePath(center: center, radius: radius))
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [color.blended(with: RGB(0xFFFFFF), amount: 0.65), color, color.blended(with: RGB(0x000000), amount: 0.62)],
                center: CGPoint(x: center.x - radius * 0.30, y: center.y + radius * 0.34),
                radius: radius * 1.45
            )
            ctx.restoreGState()

        case .hexBolt:
            ctx.saveGState()
            ctx.addPath(well)
            ctx.setFillColor(RGB(0x000000, alpha: 0.56).cg)
            ctx.fillPath()
            ctx.restoreGState()

            let head = regularPolygonPath(center: center, radius: radius, sides: 6, rotation: .pi / 6)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -radius * 0.2), blur: radius * 0.38, color: RGB(0x000000, alpha: 0.62).cg)
            ctx.addPath(head)
            ctx.setFillColor(color.cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(head)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [color.blended(with: RGB(0xFFFFFF), amount: 0.46), color, color.blended(with: RGB(0x000000), amount: 0.58)],
                start: CGPoint(x: center.x - radius, y: center.y + radius),
                end: CGPoint(x: center.x + radius, y: center.y - radius)
            )
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(head)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.24).cg)
            ctx.setLineWidth(max(1.0, radius * 0.12))
            ctx.strokePath()
            ctx.restoreGState()

        case .socketHex:
            ctx.saveGState()
            ctx.addPath(well)
            ctx.setFillColor(RGB(0x000000, alpha: 0.60).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(circlePath(center: center, radius: radius))
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [color.blended(with: RGB(0xFFFFFF), amount: 0.42), color, color.blended(with: RGB(0x000000), amount: 0.58)],
                start: CGPoint(x: center.x - radius, y: center.y + radius),
                end: CGPoint(x: center.x + radius, y: center.y - radius)
            )
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(regularPolygonPath(center: center, radius: radius * 0.52, sides: 6, rotation: 0))
            ctx.setFillColor(RGB(0x0A0C10, alpha: 0.85).cg)
            ctx.fillPath()
            ctx.restoreGState()

        case .slottedScrew(let angle):
            ctx.saveGState()
            ctx.addPath(well)
            ctx.setFillColor(RGB(0x000000, alpha: 0.56).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(circlePath(center: center, radius: radius))
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [color.blended(with: RGB(0xFFFFFF), amount: 0.52), color, color.blended(with: RGB(0x000000), amount: 0.55)],
                center: CGPoint(x: center.x - radius * 0.25, y: center.y + radius * 0.28),
                radius: radius * 1.4
            )
            ctx.restoreGState()

            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.rotate(by: angle)
            ctx.setStrokeColor(RGB(0x080706, alpha: 0.82).cg)
            ctx.setLineWidth(max(1.8, radius * 0.28))
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: -radius * 0.72, y: 0))
            ctx.addLine(to: CGPoint(x: radius * 0.72, y: 0))
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    private static func drawRivetRow(
        _ ctx: CGContext,
        from a: CGPoint,
        to b: CGPoint,
        count: Int,
        radius: CGFloat,
        style: BoltStyle,
        color: RGB
    ) {
        guard count > 0 else { return }
        if count == 1 {
            drawBolt(ctx, center: a, radius: radius, style: style, color: color)
            return
        }
        for i in 0..<count {
            let t = CGFloat(i) / CGFloat(count - 1)
            let pt = CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
            drawBolt(ctx, center: pt, radius: radius, style: style, color: color)
        }
    }

    private static func drawRecessedVent(
        _ ctx: CGContext,
        rect: CGRect,
        slats: Int,
        cornerRadius: CGFloat,
        frameColor: RGB,
        horizontal: Bool = true,
        glow: RGB? = nil
    ) {
        let outer = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
        ctx.saveGState()
        ctx.addPath(outer)
        ctx.setFillColor(RGB(0x090A0C, alpha: 0.90).cg)
        ctx.fillPath()
        ctx.restoreGState()

        if let g = glow {
            ctx.saveGState()
            ctx.addPath(outer)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [g.alpha(0.65), g.alpha(0.18), g.alpha(0.0)],
                center: CGPoint(x: rect.midX, y: rect.midY),
                radius: max(rect.width, rect.height) * 0.65
            )
            ctx.restoreGState()
        }

        ctx.saveGState()
        ctx.addPath(outer)
        ctx.clip()
        if horizontal {
            let gap = rect.height / CGFloat(slats + 1)
            for i in 1...slats {
                let y = rect.minY + CGFloat(i) * gap
                let slatRect = CGRect(x: rect.minX + 3, y: y - gap * 0.24, width: rect.width - 6, height: gap * 0.42)
                ctx.saveGState()
                ctx.clip(to: slatRect)
                drawLinearGradient(
                    ctx,
                    colors: [
                        frameColor.blended(with: RGB(0xFFFFFF), amount: 0.30),
                        frameColor,
                        frameColor.blended(with: RGB(0x000000), amount: 0.58),
                    ],
                    start: CGPoint(x: slatRect.midX, y: slatRect.maxY),
                    end: CGPoint(x: slatRect.midX, y: slatRect.minY)
                )
                ctx.restoreGState()
            }
        } else {
            let gap = rect.width / CGFloat(slats + 1)
            for i in 1...slats {
                let x = rect.minX + CGFloat(i) * gap
                let slatRect = CGRect(x: x - gap * 0.24, y: rect.minY + 3, width: gap * 0.42, height: rect.height - 6)
                ctx.saveGState()
                ctx.clip(to: slatRect)
                drawLinearGradient(
                    ctx,
                    colors: [
                        frameColor.blended(with: RGB(0xFFFFFF), amount: 0.28),
                        frameColor,
                        frameColor.blended(with: RGB(0x000000), amount: 0.62),
                    ],
                    start: CGPoint(x: slatRect.minX, y: slatRect.midY),
                    end: CGPoint(x: slatRect.maxX, y: slatRect.midY)
                )
                ctx.restoreGState()
            }
        }
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(outer)
        ctx.setStrokeColor(frameColor.blended(with: RGB(0xFFFFFF), amount: 0.16).alpha(0.55).cg)
        ctx.setLineWidth(2.4)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - Folder Base Wrapper

    private static func drawSuitFolder(
        backColors: [RGB],
        frontColors: [RGB],
        backBrushAngle: CGFloat,
        frontBrushAngle: CGFloat,
        backBrushOpacity: CGFloat = 0.07,
        frontBrushOpacity: CGFloat = 0.07,
        seed: UInt64,
        innerStripColors: [RGB],
        innerStripHeight: CGFloat = 34,
        innerGlow: RGB? = nil,
        frontRimAlpha: CGFloat = 0.42,
        frontBorderAlpha: CGFloat = 0.16,
        drawBackOverlay: ((CGContext, CGPath) -> Void)? = nil,
        drawFrontOverlay: (CGContext, CGPath) -> Void
    ) -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawAmbientFolderShadow(ctx)

        // Back shell
        let back = folderBackPath()
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: backColors,
            start: CGPoint(x: midX, y: tabTopY),
            end: CGPoint(x: midX, y: folderBottom)
        )
        drawAngledBrushedMetal(ctx, rect: fullRect, angleDeg: backBrushAngle, opacity: backBrushOpacity, seed: seed &+ 13, streaks: 220)
        addSubtleNoise(ctx, rect: fullRect, opacity: 0.045, seed: seed &+ 29, blend: .softLight)
        drawBackOverlay?(ctx, back)
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.28)

        // Recessed inner armor collar strip peeking between back and front so the macOS folder silhouette stays iconic
        let stripRect = CGRect(x: folderLeft + 28, y: folderFrontTop - 16, width: (folderRight - folderLeft) - 56, height: innerStripHeight + 16)
        let stripPath = CGPath(roundedRect: stripRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x000000, alpha: 0.35).cg)
        ctx.addPath(stripPath)
        ctx.setFillColor(innerStripColors.first?.cg ?? RGB(0x20242A).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(stripPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: innerStripColors,
            start: CGPoint(x: stripRect.minX, y: stripRect.midY),
            end: CGPoint(x: stripRect.maxX, y: stripRect.midY)
        )
        if let glow = innerGlow {
            drawRadialGradient(
                ctx,
                colors: [glow.alpha(0.75), glow.alpha(0.20), glow.alpha(0.0)],
                center: CGPoint(x: midX, y: folderFrontTop + 2),
                radius: 260
            )
        }
        ctx.restoreGState()

        // Front plate shadow & shell
        let front = folderFrontPath()
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: frontColors,
            start: CGPoint(x: midX - 80, y: folderFrontTop),
            end: CGPoint(x: midX + 80, y: folderBottom)
        )
        drawAngledBrushedMetal(ctx, rect: frontRect, angleDeg: frontBrushAngle, opacity: frontBrushOpacity, seed: seed &+ 53, streaks: 320)
        addSubtleNoise(ctx, rect: frontRect, opacity: 0.04, seed: seed &+ 97, blend: .softLight)

        drawFrontOverlay(ctx, front)

        // Subtle inner vignette along folder edges for 3D cylindrical torso volume
        let sideLeft = CGRect(x: folderLeft, y: folderBottom, width: 72, height: frontRect.height)
        ctx.saveGState()
        ctx.clip(to: sideLeft)
        drawLinearGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.28), RGB(0x000000, alpha: 0.0)],
            start: CGPoint(x: folderLeft, y: frontMidY),
            end: CGPoint(x: folderLeft + 72, y: frontMidY)
        )
        ctx.restoreGState()

        let sideRight = CGRect(x: folderRight - 72, y: folderBottom, width: 72, height: frontRect.height)
        ctx.saveGState()
        ctx.clip(to: sideRight)
        drawLinearGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.28)],
            start: CGPoint(x: folderRight - 72, y: frontMidY),
            end: CGPoint(x: folderRight, y: frontMidY)
        )
        ctx.restoreGState()

        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: frontRimAlpha, borderAlpha: frontBorderAlpha)
        return ctx.makeImage()!
    }

    // MARK: - Arc Reactor Renderers

    private struct ReactorPalette {
        let bezelLight: RGB
        let bezelMid: RGB
        let bezelDark: RGB
        let moatColor: RGB
        let coreWhite: RGB
        let plasmaBright: RGB
        let plasmaMid: RGB
        let plasmaDeep: RGB
        let glowOuter: RGB
        let segments: Int
        let innerDarkRingRatio: CGFloat
        let ringThicknessRatio: CGFloat
        let raisedCollar: Bool
        let lockingLugs: Bool
        let notchCount: Int
        let horizontalFlare: Bool
        let bronzeWarmth: Bool
    }

    private static func drawCircularArcReactor(
        _ ctx: CGContext,
        center: CGPoint,
        outerRadius: CGFloat,
        palette: ReactorPalette
    ) {
        // Volumetric ambient glow spill onto surrounding armor (clipped by caller's front path)
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: outerRadius * 2.05))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [
                palette.glowOuter.alpha(0.46),
                palette.glowOuter.alpha(0.18),
                palette.glowOuter.alpha(0.05),
                palette.glowOuter.alpha(0.0),
            ],
            center: center,
            radius: outerRadius * 2.05
        )
        ctx.restoreGState()

        // Heavy collar cast shadow for raised bezel designs (Mk VII)
        if palette.raisedCollar {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x000000, alpha: 0.72).cg)
            ctx.addPath(circlePath(center: center, radius: outerRadius * 1.11))
            ctx.setFillColor(RGB(0x000000, alpha: 0.9).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Outer chamfered raised ring
            let collarR = outerRadius * 1.11
            ctx.saveGState()
            ctx.addPath(circlePath(center: center, radius: collarR))
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [palette.bezelLight, palette.bezelMid, palette.bezelDark],
                start: CGPoint(x: center.x - collarR * 0.7, y: center.y + collarR * 0.8),
                end: CGPoint(x: center.x + collarR * 0.7, y: center.y - collarR * 0.8)
            )
            ctx.restoreGState()
            drawConicMetalSheen(ctx, center: center, innerR: outerRadius * 0.92, outerR: collarR, alpha: 0.24)
            drawRadialLatheLines(ctx, center: center, innerR: outerRadius * 0.92, outerR: collarR, rings: 18, opacity: 0.14, seed: 401)

            // Machined notch grooves on raised collar
            for i in 0..<palette.notchCount {
                let a = CGFloat(i) * (2 * .pi / CGFloat(palette.notchCount)) + .pi / 6
                ctx.saveGState()
                ctx.translateBy(x: center.x, y: center.y)
                ctx.rotate(by: a)
                let notch = CGRect(x: outerRadius * 0.95, y: -7.5, width: outerRadius * 0.19, height: 15)
                ctx.addPath(CGPath(roundedRect: notch, cornerWidth: 3, cornerHeight: 3, transform: nil))
                ctx.setFillColor(RGB(0x161920, alpha: 0.72).cg)
                ctx.fillPath()
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.22).cg)
                ctx.setLineWidth(1.2)
                ctx.strokePath()
                ctx.restoreGState()
            }

            ctx.saveGState()
            ctx.addPath(circlePath(center: center, radius: collarR))
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.65).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Primary recessed housing shadow
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: RGB(0x000000, alpha: 0.65).cg)
        ctx.addPath(circlePath(center: center, radius: outerRadius))
        ctx.setFillColor(palette.bezelDark.cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Outer metallic bezel
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: outerRadius))
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [palette.bezelLight, palette.bezelMid, palette.bezelDark, palette.bezelMid],
            locations: [0.0, 0.35, 0.72, 1.0],
            start: CGPoint(x: center.x - outerRadius * 0.75, y: center.y + outerRadius * 0.85),
            end: CGPoint(x: center.x + outerRadius * 0.75, y: center.y - outerRadius * 0.85)
        )
        ctx.restoreGState()
        drawConicMetalSheen(ctx, center: center, innerR: outerRadius * 0.82, outerR: outerRadius, alpha: 0.22)
        drawRadialLatheLines(ctx, center: center, innerR: outerRadius * 0.82, outerR: outerRadius, rings: 22, opacity: 0.14, seed: 419)

        // Optional armored locking lugs (Mark V)
        if palette.lockingLugs {
            for i in 0..<4 {
                let a = CGFloat(i) * (.pi * 0.5) + .pi * 0.25
                ctx.saveGState()
                ctx.translateBy(x: center.x, y: center.y)
                ctx.rotate(by: a)
                let lug = roundedPoly([
                    CGPoint(x: outerRadius * 0.79, y: -15),
                    CGPoint(x: outerRadius * 1.15, y: -20),
                    CGPoint(x: outerRadius * 1.15, y: 20),
                    CGPoint(x: outerRadius * 0.79, y: 15),
                ], radius: 4)
                ctx.addPath(lug)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [palette.bezelLight, palette.bezelMid, palette.bezelDark],
                    start: CGPoint(x: outerRadius * 0.9, y: 20),
                    end: CGPoint(x: outerRadius * 0.9, y: -20)
                )
                ctx.restoreGState()

                ctx.saveGState()
                ctx.translateBy(x: center.x, y: center.y)
                ctx.rotate(by: a)
                let lugStroke = roundedPoly([
                    CGPoint(x: outerRadius * 0.79, y: -15),
                    CGPoint(x: outerRadius * 1.15, y: -20),
                    CGPoint(x: outerRadius * 1.15, y: 20),
                    CGPoint(x: outerRadius * 0.79, y: 15),
                ], radius: 4)
                ctx.addPath(lugStroke)
                ctx.setStrokeColor(RGB(0x000000, alpha: 0.65).cg)
                ctx.setLineWidth(2.6)
                ctx.strokePath()
                drawBolt(ctx, center: CGPoint(x: outerRadius * 1.00, y: 0), radius: 5.5, style: .socketHex, color: palette.bezelMid)
                ctx.restoreGState()
            }
        }

        // Deep dark recessed moat
        let moatR = outerRadius * 0.85
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: moatR))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [palette.plasmaDeep.alpha(0.35), palette.moatColor, RGB(0x05070A)],
            center: center,
            radius: moatR
        )
        ctx.restoreGState()

        // Inner bevel cyan bounce light
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: moatR))
        ctx.setStrokeColor(palette.plasmaBright.alpha(0.35).cg)
        ctx.setLineWidth(3.2)
        ctx.strokePath()
        ctx.restoreGState()

        // Luminous glowing ring annulus
        let ringOuterR = outerRadius * 0.79
        let ringInnerR = outerRadius * (0.79 - palette.ringThicknessRatio)
        let ringPath = CGMutablePath()
        ringPath.addEllipse(in: CGRect(x: center.x - ringOuterR, y: center.y - ringOuterR, width: ringOuterR * 2, height: ringOuterR * 2))
        ringPath.addEllipse(in: CGRect(x: center.x - ringInnerR, y: center.y - ringInnerR, width: ringInnerR * 2, height: ringInnerR * 2))

        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: ringOuterR * 1.15))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [palette.plasmaBright.alpha(0.75), palette.plasmaMid.alpha(0.42), palette.plasmaDeep.alpha(0.0)],
            center: center,
            radius: ringOuterR * 1.15
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(ringPath)
        ctx.clip(using: .evenOdd)
        drawRadialGradient(
            ctx,
            colors: [palette.coreWhite, palette.plasmaBright, palette.plasmaMid, palette.plasmaDeep],
            center: center,
            radius: ringOuterR * 1.02
        )
        ctx.restoreGState()

        // Dark coil divider segments wrapping the luminous ring
        let segColor = palette.bronzeWarmth ? RGB(0x2F200D) : RGB(0x161D28)
        let segHighlight = palette.bronzeWarmth ? RGB(0xD6A954, alpha: 0.48) : RGB(0xB8D8EA, alpha: 0.40)
        for i in 0..<palette.segments {
            let a = CGFloat(i) * (2 * .pi / CGFloat(palette.segments)) + (.pi / CGFloat(palette.segments))
            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.rotate(by: a)
            let halfInner: CGFloat = palette.segments >= 12 ? 3.2 : 5.4
            let halfOuter: CGFloat = palette.segments >= 12 ? 4.8 : 8.6
            let seg = poly([
                CGPoint(x: ringInnerR - 3, y: -halfInner),
                CGPoint(x: ringOuterR + 4, y: -halfOuter),
                CGPoint(x: ringOuterR + 4, y: halfOuter),
                CGPoint(x: ringInnerR - 3, y: halfInner),
            ])
            ctx.addPath(seg)
            ctx.setFillColor(segColor.cg)
            ctx.fillPath()
            ctx.setStrokeColor(segHighlight.cg)
            ctx.setLineWidth(1.2)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Inner dark contrast collar (very iconic on Mark II & VII)
        let darkRingR = outerRadius * palette.innerDarkRingRatio
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: darkRingR))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [palette.plasmaBright.alpha(0.32), palette.moatColor.blended(with: RGB(0x000000), amount: 0.35), RGB(0x070B10)],
            center: center,
            radius: darkRingR
        )
        ctx.restoreGState()

        // Delicate spider struts bridging inner ring to center core
        for i in 0..<3 {
            let a = CGFloat(i) * (2 * .pi / 3) - .pi * 0.5
            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.rotate(by: a)
            ctx.setFillColor(palette.bezelDark.blended(with: RGB(0x000000), amount: 0.2).cg)
            ctx.fill(CGRect(x: 0, y: -4.2, width: darkRingR, height: 8.4))
            ctx.setStrokeColor(palette.plasmaBright.alpha(0.28).cg)
            ctx.setLineWidth(1.0)
            ctx.stroke(CGRect(x: 0, y: -4.2, width: darkRingR, height: 8.4))
            ctx.restoreGState()
        }

        // Central blazing core dome
        let coreR = darkRingR * 0.64
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: coreR * 1.38))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [palette.coreWhite.alpha(0.95), palette.plasmaBright.alpha(0.55), palette.plasmaMid.alpha(0.0)],
            center: center,
            radius: coreR * 1.38
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: coreR))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF), palette.coreWhite, palette.plasmaBright, palette.plasmaMid],
            center: CGPoint(x: center.x - coreR * 0.14, y: center.y + coreR * 0.16),
            radius: coreR * 1.15
        )
        ctx.restoreGState()

        // Crisp concentric metallic micro-rim around central core
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: coreR))
        ctx.setStrokeColor(palette.bezelDark.alpha(0.52).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Curved glass dome reflection glint
        let glassR = moatR * 0.94
        let glint = CGMutablePath()
        glint.addEllipse(in: CGRect(x: center.x - glassR * 0.66, y: center.y + glassR * 0.08, width: glassR * 1.32, height: glassR * 0.72))
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: glassR))
        ctx.clip()
        ctx.addPath(glint)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.34), RGB(0xFFFFFF, alpha: 0.0)],
            start: CGPoint(x: center.x, y: center.y + glassR * 0.8),
            end: CGPoint(x: center.x, y: center.y + glassR * 0.08)
        )
        ctx.restoreGState()

        // Optional clean horizontal optical flare streak (Mark IV / VII)
        if palette.horizontalFlare {
            let flareRect = CGRect(x: center.x - outerRadius * 1.75, y: center.y - 5.5, width: outerRadius * 3.5, height: 11)
            ctx.saveGState()
            ctx.clip(to: flareRect)
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF, alpha: 0.75), palette.plasmaBright.alpha(0.32), palette.plasmaBright.alpha(0.0)],
                center: center,
                radius: outerRadius * 1.75
            )
            ctx.restoreGState()
        }

        // Crisp perimeter seam line
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: outerRadius))
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.70).cg)
        ctx.setLineWidth(3.2)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawTriangularArcReactor(
        _ ctx: CGContext,
        center: CGPoint,
        topWidth: CGFloat,
        height: CGFloat,
        bezelColors: [RGB],
        accentColor: RGB,
        plasmaBright: RGB,
        plasmaMid: RGB,
        plasmaDeep: RGB,
        sharpCenturion: Bool
    ) {
        // Outer ambient cyan spill
        let haloR = max(topWidth, height) * 1.05
        ctx.saveGState()
        ctx.addPath(circlePath(center: center, radius: haloR))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [plasmaBright.alpha(0.45), plasmaMid.alpha(0.18), plasmaDeep.alpha(0.0)],
            center: center,
            radius: haloR
        )
        ctx.restoreGState()

        let outerCorner: CGFloat = sharpCenturion ? 18 : 26
        let outerPath = invertedTrianglePath(
            center: center,
            topWidth: topWidth * 1.16,
            height: height * 1.16,
            cornerRadius: outerCorner,
            bottomFlatHalf: sharpCenturion ? 6 : 16
        )
        drawArmorPlate(
            ctx,
            path: outerPath,
            colors: bezelColors,
            start: CGPoint(x: center.x - topWidth * 0.5, y: center.y + height * 0.55),
            end: CGPoint(x: center.x + topWidth * 0.5, y: center.y - height * 0.58),
            brushAngle: sharpCenturion ? 18 : -10,
            brushOpacity: 0.08,
            brushSeed: sharpCenturion ? 911 : 611,
            edgeHighlight: RGB(0xFFFFFF, alpha: 0.58),
            edgeShadow: RGB(0x000000, alpha: 0.78),
            bevelWidth: 3.6,
            shadowBlur: 18,
            shadowOffsetY: -8
        )

        // Inner recessed dark bezel frame
        let moatPath = invertedTrianglePath(
            center: center,
            topWidth: topWidth * 0.94,
            height: height * 0.94,
            cornerRadius: sharpCenturion ? 13 : 20,
            bottomFlatHalf: sharpCenturion ? 4 : 11
        )
        ctx.saveGState()
        ctx.addPath(moatPath)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [plasmaDeep.alpha(0.55), RGB(0x0A121C), RGB(0x04070B)],
            center: center,
            radius: topWidth * 0.65
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(moatPath)
        ctx.setStrokeColor(accentColor.alpha(0.50).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Glowing triangular plasma aperture
        let glowPath = invertedTrianglePath(
            center: center,
            topWidth: topWidth * 0.80,
            height: height * 0.80,
            cornerRadius: sharpCenturion ? 10 : 16,
            bottomFlatHalf: sharpCenturion ? 3 : 8
        )
        ctx.saveGState()
        ctx.addPath(glowPath)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF), plasmaBright, plasmaMid, plasmaDeep],
            center: CGPoint(x: center.x, y: center.y + height * 0.04),
            radius: topWidth * 0.52
        )
        ctx.restoreGState()

        // Crisp inner triangular dark baffle ring so the reactor reads cleanly as a layered triangle even at 32px!
        let midFramePath = invertedTrianglePath(
            center: CGPoint(x: center.x, y: center.y + height * 0.015),
            topWidth: topWidth * 0.50,
            height: height * 0.50,
            cornerRadius: sharpCenturion ? 6 : 10,
            bottomFlatHalf: sharpCenturion ? 2 : 5
        )
        ctx.saveGState()
        ctx.addPath(midFramePath)
        ctx.setStrokeColor(RGB(0x0D1A26, alpha: 0.72).cg)
        ctx.setLineWidth(sharpCenturion ? 6.5 : 8.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Inner blazing core triangle
        let innerCorePath = invertedTrianglePath(
            center: CGPoint(x: center.x, y: center.y + height * 0.018),
            topWidth: topWidth * 0.36,
            height: height * 0.36,
            cornerRadius: sharpCenturion ? 5 : 8,
            bottomFlatHalf: sharpCenturion ? 1 : 3
        )
        ctx.saveGState()
        ctx.addPath(innerCorePath)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF), RGB(0xE8FCFF), plasmaBright],
            center: CGPoint(x: center.x, y: center.y + height * 0.03),
            radius: topWidth * 0.25
        )
        ctx.restoreGState()

        // Thin chamfered rib connectors at triangle vertices
        let outerPts = invertedTrianglePoints(center: center, topWidth: topWidth * 0.84, height: height * 0.84)
        let innerPts = invertedTrianglePoints(center: CGPoint(x: center.x, y: center.y + height * 0.015), topWidth: topWidth * 0.46, height: height * 0.46)
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0x0E1B28, alpha: 0.65).cg)
        ctx.setLineWidth(sharpCenturion ? 5.0 : 6.0)
        ctx.setLineCap(.round)
        for i in 0..<3 {
            ctx.move(to: outerPts[i])
            ctx.addLine(to: innerPts[i])
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Diagonal crystal glass sheen across top half of aperture
        ctx.saveGState()
        ctx.addPath(glowPath)
        ctx.clip()
        let sheen = poly([
            CGPoint(x: center.x - topWidth * 0.48, y: center.y + height * 0.42),
            CGPoint(x: center.x + topWidth * 0.48, y: center.y + height * 0.42),
            CGPoint(x: center.x + topWidth * 0.16, y: center.y - height * 0.02),
            CGPoint(x: center.x - topWidth * 0.24, y: center.y + height * 0.12),
        ])
        ctx.addPath(sheen)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.40), RGB(0xFFFFFF, alpha: 0.0)],
            start: CGPoint(x: center.x, y: center.y + height * 0.42),
            end: CGPoint(x: center.x, y: center.y)
        )
        ctx.restoreGState()

        // Inner edge crisp cyan glow rim
        ctx.saveGState()
        ctx.addPath(glowPath)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.72).cg)
        ctx.setLineWidth(2.6)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 1. Mark I ("im-mark-1")

    private static func renderMark1() -> CGImage {
        drawSuitFolder(
            backColors: [RGB(0x524F4B), RGB(0x363330), RGB(0x1E1C1A)],
            frontColors: [RGB(0x63605B), RGB(0x43403D), RGB(0x282624)],
            backBrushAngle: 6,
            frontBrushAngle: -4,
            backBrushOpacity: 0.10,
            frontBrushOpacity: 0.11,
            seed: 1001,
            innerStripColors: [RGB(0x1A100A), RGB(0x5A2308), RGB(0xFF7B1F), RGB(0xFFE07D), RGB(0xFF7B1F), RGB(0x5A2308), RGB(0x1A100A)],
            innerStripHeight: 28,
            innerGlow: RGB(0xFF7B1F),
            frontRimAlpha: 0.28,
            frontBorderAlpha: 0.18,
            drawBackOverlay: { ctx, _ in
                drawHammeredIronTexture(ctx, rect: fullRect, count: 90, opacity: 0.26, seed: 1011)
                drawSootSpots(ctx, spots: [
                    (CGPoint(x: 240, y: 805), 140, 0.42, RGB(0x14100D)),
                    (CGPoint(x: 780, y: 740), 170, 0.35, RGB(0x18130F)),
                ])
                drawBolt(ctx, center: CGPoint(x: 132, y: 812), radius: 13, style: .hexBolt, color: RGB(0x6C6660))
                drawBolt(ctx, center: CGPoint(x: 344, y: 812), radius: 11, style: .slottedScrew(angle: 0.6), color: RGB(0x665F58))
            },
            drawFrontOverlay: { ctx, _ in
                // Hammered base iron texture + rust hints
                drawHammeredIronTexture(ctx, rect: frontRect, count: 230, opacity: 0.26, seed: 1021)

                // Overlapped crude salvage plates (deliberately asymmetric!)
                let upperLeftPlate = poly([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 428, y: 722),
                    CGPoint(x: 416, y: 545),
                    CGPoint(x: 360, y: 498),
                    CGPoint(x: 68, y: 508),
                ])
                drawArmorPlate(
                    ctx, path: upperLeftPlate,
                    colors: [RGB(0x74706A), RGB(0x524E4A), RGB(0x312F2C)],
                    start: CGPoint(x: 100, y: 716), end: CGPoint(x: 420, y: 500),
                    brushAngle: 8, brushOpacity: 0.10, brushSeed: 1031,
                    edgeHighlight: RGB(0xD2CCC3, alpha: 0.32),
                    edgeShadow: RGB(0x0E0C0B, alpha: 0.85),
                    bevelWidth: 4.0, shadowBlur: 14, shadowOffsetY: -6
                )

                let upperRightPlate = poly([
                    CGPoint(x: 590, y: 722),
                    CGPoint(x: 956, y: 722),
                    CGPoint(x: 956, y: 496),
                    CGPoint(x: 642, y: 512),
                    CGPoint(x: 598, y: 562),
                ])
                drawArmorPlate(
                    ctx, path: upperRightPlate,
                    colors: [RGB(0x6B6863), RGB(0x494541), RGB(0x2D2A27)],
                    start: CGPoint(x: 600, y: 718), end: CGPoint(x: 940, y: 496),
                    brushAngle: -11, brushOpacity: 0.10, brushSeed: 1041,
                    edgeHighlight: RGB(0xCBC4BB, alpha: 0.30),
                    edgeShadow: RGB(0x0E0C0B, alpha: 0.85),
                    bevelWidth: 4.0, shadowBlur: 14, shadowOffsetY: -6
                )

                let lowerLeftPatch = poly([
                    CGPoint(x: 68, y: 468),
                    CGPoint(x: 344, y: 454),
                    CGPoint(x: 368, y: 142),
                    CGPoint(x: 68, y: 142),
                ])
                drawArmorPlate(
                    ctx, path: lowerLeftPatch,
                    colors: [RGB(0x5E5953), RGB(0x423E3A), RGB(0x262422)],
                    start: CGPoint(x: 120, y: 462), end: CGPoint(x: 330, y: 148),
                    brushAngle: 3, brushOpacity: 0.09, brushSeed: 1051,
                    edgeHighlight: RGB(0xBFB7AE, alpha: 0.25),
                    edgeShadow: RGB(0x0B0908, alpha: 0.86),
                    bevelWidth: 4.2, shadowBlur: 15, shadowOffsetY: -5
                )

                let lowerRightPatch = poly([
                    CGPoint(x: 676, y: 462),
                    CGPoint(x: 956, y: 472),
                    CGPoint(x: 956, y: 142),
                    CGPoint(x: 648, y: 142),
                ])
                drawArmorPlate(
                    ctx, path: lowerRightPatch,
                    colors: [RGB(0x635F5A), RGB(0x403D3A), RGB(0x252220)],
                    start: CGPoint(x: 700, y: 470), end: CGPoint(x: 920, y: 148),
                    brushAngle: -6, brushOpacity: 0.09, brushSeed: 1061,
                    edgeHighlight: RGB(0xC2BAB0, alpha: 0.26),
                    edgeShadow: RGB(0x0B0908, alpha: 0.86),
                    bevelWidth: 4.2, shadowBlur: 15, shadowOffsetY: -5
                )

                // Central scrap collar strap overlapped across top middle
                let collarStrap = roundedPoly([
                    CGPoint(x: 376, y: 696),
                    CGPoint(x: 650, y: 696),
                    CGPoint(x: 642, y: 616),
                    CGPoint(x: 382, y: 618),
                ], radius: 8)
                drawArmorPlate(
                    ctx, path: collarStrap,
                    colors: [RGB(0x706B65), RGB(0x4C4844), RGB(0x2F2C29)],
                    start: CGPoint(x: 512, y: 696), end: CGPoint(x: 512, y: 616),
                    brushAngle: 0, brushOpacity: 0.12, brushSeed: 1071,
                    edgeHighlight: RGB(0xDCD5CB, alpha: 0.28),
                    edgeShadow: RGB(0x0B0A08, alpha: 0.85),
                    bevelWidth: 3.8, shadowBlur: 12, shadowOffsetY: -5
                )

                // Glowing furnace slit seam inside collar strap!
                let slitRect = CGRect(x: 422, y: 646, width: 180, height: 18)
                let slitPath = CGPath(roundedRect: slitRect, cornerWidth: 6, cornerHeight: 6, transform: nil)
                ctx.saveGState()
                ctx.addPath(circlePath(center: CGPoint(x: 512, y: 655), radius: 135))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF7B1F, alpha: 0.50), RGB(0xFF5500, alpha: 0.14), RGB(0xFF5500, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 655),
                    radius: 135
                )
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(slitPath)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x7F1D02), RGB(0xFF6A0E), RGB(0xFFE07A), RGB(0xFFFFFF), RGB(0xFFE07A), RGB(0xFF6A0E), RGB(0x7F1D02)],
                    start: CGPoint(x: slitRect.minX, y: slitRect.midY),
                    end: CGPoint(x: slitRect.maxX, y: slitRect.midY)
                )
                ctx.restoreGState()
                ctx.saveGState()
                ctx.addPath(slitPath)
                ctx.setStrokeColor(RGB(0x0D0907, alpha: 0.90).cg)
                ctx.setLineWidth(3.2)
                ctx.strokePath()
                ctx.restoreGState()

                // Lower horizontal reinforcement bar bolted across base
                let bottomBar = roundedPoly([
                    CGPoint(x: 320, y: 244),
                    CGPoint(x: 706, y: 238),
                    CGPoint(x: 702, y: 186),
                    CGPoint(x: 324, y: 192),
                ], radius: 6)
                drawArmorPlate(
                    ctx, path: bottomBar,
                    colors: [RGB(0x6C6762), RGB(0x45423E), RGB(0x282523)],
                    start: CGPoint(x: 512, y: 244), end: CGPoint(x: 512, y: 186),
                    brushAngle: 1.5, brushOpacity: 0.12, brushSeed: 1081,
                    edgeHighlight: RGB(0xC8C1B8, alpha: 0.25),
                    edgeShadow: RGB(0x0B0908, alpha: 0.88),
                    bevelWidth: 3.6, shadowBlur: 12, shadowOffsetY: -5
                )

                // Crude welded seams joining salvage plates
                drawWeldBead(ctx, from: CGPoint(x: 112, y: 506), to: CGPoint(x: 358, y: 498), thickness: 8.5, seed: 11)
                drawWeldBead(ctx, from: CGPoint(x: 644, y: 512), to: CGPoint(x: 912, y: 496), thickness: 8.5, seed: 22)
                drawWeldBead(ctx, from: CGPoint(x: 344, y: 452), to: CGPoint(x: 365, y: 256), thickness: 7.5, seed: 33)
                drawWeldBead(ctx, from: CGPoint(x: 676, y: 458), to: CGPoint(x: 652, y: 250), thickness: 7.5, seed: 44)

                // Heavy rough vents on lower outer flanks
                drawRecessedVent(ctx, rect: CGRect(x: 138, y: 214, width: 146, height: 84), slats: 4, cornerRadius: 8, frameColor: RGB(0x5A554F), horizontal: true, glow: RGB(0xFF5D14, alpha: 0.22))
                drawRecessedVent(ctx, rect: CGRect(x: 742, y: 214, width: 146, height: 84), slats: 4, cornerRadius: 8, frameColor: RGB(0x5A554F), horizontal: true, glow: RGB(0xFF5D14, alpha: 0.22))

                // Heavy uneven weathering: soot, rust blooms, battle scratches
                drawHammeredIronTexture(ctx, rect: frontRect, count: 120, opacity: 0.16, seed: 1091)
                drawScratches(ctx, rect: frontRect, count: 95, opacity: 0.26, color: RGB(0xC5C2BC), seed: 1099)
                drawSootSpots(ctx, spots: [
                    (CGPoint(x: 128, y: 690), 175, 0.44, RGB(0x130E0B)),
                    (CGPoint(x: 904, y: 676), 190, 0.40, RGB(0x140F0C)),
                    (CGPoint(x: 220, y: 240), 160, 0.45, RGB(0x2D1B10)),
                    (CGPoint(x: 820, y: 250), 170, 0.42, RGB(0x120E0B)),
                    (CGPoint(x: 512, y: 422), 230, 0.30, RGB(0x0D0A08)),
                    (CGPoint(x: 680, y: 580), 120, 0.34, RGB(0x472816)),
                ])

                // Mismatched crude bolts, hex nuts & slotted screws
                let hexColor = RGB(0x7C766E)
                let hexPositions: [CGPoint] = [
                    CGPoint(x: 124, y: 672), CGPoint(x: 262, y: 676), CGPoint(x: 382, y: 668),
                    CGPoint(x: 632, y: 668), CGPoint(x: 758, y: 678), CGPoint(x: 896, y: 666),
                    CGPoint(x: 126, y: 540), CGPoint(x: 898, y: 536),
                    CGPoint(x: 122, y: 424), CGPoint(x: 312, y: 422),
                    CGPoint(x: 706, y: 424), CGPoint(x: 898, y: 430),
                    CGPoint(x: 356, y: 218), CGPoint(x: 670, y: 212),
                ]
                for (idx, pt) in hexPositions.enumerated() {
                    let r: CGFloat = idx % 3 == 0 ? 13.5 : 11.5
                    let style: BoltStyle = idx % 4 == 1 ? .slottedScrew(angle: CGFloat(idx) * 0.72) : .hexBolt
                    drawBolt(ctx, center: pt, radius: r, style: style, color: hexColor)
                }

                // Bare bulb circular furnace lamp with iconic wire cage crossbars!
                let lampCenter = CGPoint(x: 512, y: 416)
                let lampR: CGFloat = 148

                // Cool white-blue glow spill onto surrounding hammered iron
                ctx.saveGState()
                ctx.addPath(circlePath(center: lampCenter, radius: lampR * 2.15))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xE8FAFF, alpha: 0.42), RGB(0x88DCFF, alpha: 0.20), RGB(0x4DA6D6, alpha: 0.0)],
                    center: lampCenter,
                    radius: lampR * 2.15
                )
                ctx.restoreGState()

                // Rough welded flange ring
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x000000, alpha: 0.78).cg)
                ctx.addPath(circlePath(center: lampCenter, radius: lampR))
                ctx.setFillColor(RGB(0x3D3A36).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(circlePath(center: lampCenter, radius: lampR))
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x857F77), RGB(0x524D47), RGB(0x272421), RGB(0x4B4640)],
                    start: CGPoint(x: lampCenter.x - lampR, y: lampCenter.y + lampR),
                    end: CGPoint(x: lampCenter.x + lampR, y: lampCenter.y - lampR)
                )
                drawHammeredIronTexture(ctx, rect: CGRect(x: lampCenter.x - lampR, y: lampCenter.y - lampR, width: lampR * 2, height: lampR * 2), count: 35, opacity: 0.22, seed: 1111)
                ctx.restoreGState()

                // 8 flange bolts unevenly angled around lamp collar
                for i in 0..<8 {
                    let a = CGFloat(i) * (.pi / 4.0) + 0.18
                    let bp = CGPoint(x: lampCenter.x + cos(a) * (lampR * 0.87), y: lampCenter.y + sin(a) * (lampR * 0.87))
                    drawBolt(ctx, center: bp, radius: 9.5, style: i % 2 == 0 ? .hexBolt : .slottedScrew(angle: a + 0.5), color: RGB(0x827B72))
                }

                // Dark recessed socket well
                let bulbWellR = lampR * 0.74
                ctx.saveGState()
                ctx.addPath(circlePath(center: lampCenter, radius: bulbWellR))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x1E262E), RGB(0x0E1115), RGB(0x050608)],
                    center: lampCenter,
                    radius: bulbWellR
                )
                ctx.restoreGState()

                // Glowing bare white-blue incandescent / arc bulb
                let bulbR = lampR * 0.66
                ctx.saveGState()
                ctx.addPath(circlePath(center: lampCenter, radius: bulbR))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xF0FDFF), RGB(0xB8F0FF), RGB(0x52B8E8), RGB(0x1C5B7A)],
                    center: CGPoint(x: lampCenter.x - 8, y: lampCenter.y + 10),
                    radius: bulbR * 1.05
                )
                ctx.restoreGState()

                // Specular glass bulb reflection arc
                ctx.saveGState()
                ctx.addPath(circlePath(center: lampCenter, radius: bulbR * 0.90))
                ctx.clip()
                let glint = circlePath(center: CGPoint(x: lampCenter.x - 24, y: lampCenter.y + 34), radius: bulbR * 0.44)
                ctx.addPath(glint)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.72), RGB(0xFFFFFF, alpha: 0.0)],
                    center: CGPoint(x: lampCenter.x - 24, y: lampCenter.y + 34),
                    radius: bulbR * 0.44
                )
                ctx.restoreGState()

                // Heavy dark iron wire cage crossbars over the bulb (iconic Mark I silhouette!)
                let cageR = lampR * 0.75
                ctx.saveGState()
                ctx.addPath(circlePath(center: lampCenter, radius: cageR))
                ctx.clip()

                // Shadow under wires
                ctx.saveGState()
                ctx.translateBy(x: 0, y: -4.5)
                ctx.setStrokeColor(RGB(0x0B151D, alpha: 0.56).cg)
                ctx.setLineWidth(14.5)
                ctx.move(to: CGPoint(x: lampCenter.x - cageR, y: lampCenter.y))
                ctx.addLine(to: CGPoint(x: lampCenter.x + cageR, y: lampCenter.y))
                ctx.move(to: CGPoint(x: lampCenter.x, y: lampCenter.y - cageR))
                ctx.addLine(to: CGPoint(x: lampCenter.x, y: lampCenter.y + cageR))
                ctx.strokePath()
                ctx.restoreGState()

                // Heavy dark steel crossbars + concentric inner wire loop
                ctx.setStrokeColor(RGB(0x1B1A18).cg)
                ctx.setLineWidth(12.5)
                ctx.move(to: CGPoint(x: lampCenter.x - cageR, y: lampCenter.y))
                ctx.addLine(to: CGPoint(x: lampCenter.x + cageR, y: lampCenter.y))
                ctx.move(to: CGPoint(x: lampCenter.x, y: lampCenter.y - cageR))
                ctx.addLine(to: CGPoint(x: lampCenter.x, y: lampCenter.y + cageR))
                ctx.strokePath()

                ctx.setStrokeColor(RGB(0x23211E).cg)
                ctx.setLineWidth(9.0)
                ctx.addPath(circlePath(center: lampCenter, radius: bulbR * 0.52))
                ctx.strokePath()

                // Fine highlight ridge on wires
                ctx.setStrokeColor(RGB(0x9FA6AD, alpha: 0.52).cg)
                ctx.setLineWidth(2.6)
                ctx.move(to: CGPoint(x: lampCenter.x - cageR, y: lampCenter.y + 3.0))
                ctx.addLine(to: CGPoint(x: lampCenter.x + cageR, y: lampCenter.y + 3.0))
                ctx.move(to: CGPoint(x: lampCenter.x - 3.0, y: lampCenter.y - cageR))
                ctx.addLine(to: CGPoint(x: lampCenter.x - 3.0, y: lampCenter.y + cageR))
                ctx.strokePath()
                ctx.restoreGState()

                // Outer iron bezel rim stroke
                ctx.saveGState()
                ctx.addPath(circlePath(center: lampCenter, radius: cageR))
                ctx.setStrokeColor(RGB(0x191714).cg)
                ctx.setLineWidth(8.5)
                ctx.strokePath()
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 2. Mark II ("im-mark-2")

    private static func renderMark2() -> CGImage {
        drawSuitFolder(
            backColors: [RGB(0xB4C0CE), RGB(0x8895A5), RGB(0x5B6777)],
            frontColors: [RGB(0xE8EFF7), RGB(0xC2CDD9), RGB(0x8D9AAA), RGB(0xB4C0CE)],
            backBrushAngle: 2,
            frontBrushAngle: 0,
            backBrushOpacity: 0.08,
            frontBrushOpacity: 0.095,
            seed: 2002,
            innerStripColors: [RGB(0x6D7B8B), RGB(0xCBD7E4), RGB(0xEFF5FC), RGB(0xCBD7E4), RGB(0x6D7B8B)],
            innerStripHeight: 28,
            innerGlow: RGB(0x8CD8FF),
            frontRimAlpha: 0.65,
            frontBorderAlpha: 0.24,
            drawBackOverlay: { ctx, _ in
                drawRivetRow(ctx, from: CGPoint(x: 112, y: 822), to: CGPoint(x: 364, y: 822), count: 8, radius: 5.5, style: .flushRivet, color: RGB(0xCBD5E1))
                drawRivetRow(ctx, from: CGPoint(x: 506, y: 758), to: CGPoint(x: 904, y: 758), count: 12, radius: 5.0, style: .flushRivet, color: RGB(0xB7C3D1))
            },
            drawFrontOverlay: { ctx, _ in
                // Mirror-chrome aircraft fuselage reflections
                drawSpecularSweep(ctx, rect: frontRect, centerX: 332, width: 220, tilt: 165, alpha: 0.26, tint: RGB(0xFFFFFF))
                drawSpecularSweep(ctx, rect: frontRect, centerX: 736, width: 110, tilt: 165, alpha: 0.16, tint: RGB(0xE0F2FF))

                // Aviation chrome pectoral & fuselage panel plates
                let leftWing = roundedPoly([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 356, y: 722),
                    CGPoint(x: 312, y: 542),
                    CGPoint(x: 68, y: 472),
                ], radius: 14)
                let rightWing = roundedPoly(mirrorX([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 356, y: 722),
                    CGPoint(x: 312, y: 542),
                    CGPoint(x: 68, y: 472),
                ]), radius: 14)

                drawArmorPlate(
                    ctx, path: leftWing,
                    colors: [RGB(0xF0F5FA), RGB(0xC8D3DF), RGB(0x98A6B6)],
                    start: CGPoint(x: 120, y: 716), end: CGPoint(x: 320, y: 472),
                    brushAngle: -10, brushOpacity: 0.085, brushSeed: 2011,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.65),
                    edgeShadow: RGB(0x2D3744, alpha: 0.56),
                    bevelWidth: 2.8, shadowBlur: 10, shadowOffsetY: -4
                )
                drawArmorPlate(
                    ctx, path: rightWing,
                    colors: [RGB(0xE6EDF5), RGB(0xBDCAE0).blended(with: RGB(0xC8D3DF), amount: 0.7), RGB(0x8D9BAC)],
                    start: CGPoint(x: 700, y: 716), end: CGPoint(x: 910, y: 472),
                    brushAngle: 10, brushOpacity: 0.085, brushSeed: 2021,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.60),
                    edgeShadow: RGB(0x2D3744, alpha: 0.56),
                    bevelWidth: 2.8, shadowBlur: 10, shadowOffsetY: -4
                )

                // Lower fuselage flank curves
                let lowerLeft = roundedPoly([
                    CGPoint(x: 68, y: 446),
                    CGPoint(x: 306, y: 492),
                    CGPoint(x: 378, y: 246),
                    CGPoint(x: 312, y: 142),
                    CGPoint(x: 68, y: 142),
                ], radius: 16)
                let lowerRight = roundedPoly(mirrorX([
                    CGPoint(x: 68, y: 446),
                    CGPoint(x: 306, y: 492),
                    CGPoint(x: 378, y: 246),
                    CGPoint(x: 312, y: 142),
                    CGPoint(x: 68, y: 142),
                ]), radius: 16)

                drawArmorPlate(
                    ctx, path: lowerLeft,
                    colors: [RGB(0xDBE4EE), RGB(0xB4C0CE), RGB(0x8391A1)],
                    start: CGPoint(x: 120, y: 480), end: CGPoint(x: 340, y: 148),
                    brushAngle: -3, brushOpacity: 0.085, brushSeed: 2031,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.56),
                    edgeShadow: RGB(0x2A3340, alpha: 0.56),
                    bevelWidth: 2.8, shadowBlur: 10, shadowOffsetY: -4
                )
                drawArmorPlate(
                    ctx, path: lowerRight,
                    colors: [RGB(0xD3DDE8), RGB(0xAAB7C6), RGB(0x7C8A9A)],
                    start: CGPoint(x: 700, y: 480), end: CGPoint(x: 910, y: 148),
                    brushAngle: 3, brushOpacity: 0.085, brushSeed: 2041,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.52),
                    edgeShadow: RGB(0x2A3340, alpha: 0.56),
                    bevelWidth: 2.8, shadowBlur: 10, shadowOffsetY: -4
                )

                // Crisp central aircraft skin seam lines
                drawPanelSeam(ctx, path: poly([CGPoint(x: 356, y: 696), CGPoint(x: 668, y: 696)], close: false), width: 2.8, grooveAlpha: 0.45, highlightAlpha: 0.55)
                drawPanelSeam(ctx, path: poly([CGPoint(x: 368, y: 242), CGPoint(x: 656, y: 242)], close: false), width: 2.8, grooveAlpha: 0.45, highlightAlpha: 0.55)
                drawPanelSeam(ctx, path: poly([CGPoint(x: 512, y: 716), CGPoint(x: 512, y: 584)], close: false), width: 2.4, grooveAlpha: 0.42, highlightAlpha: 0.50)
                drawPanelSeam(ctx, path: poly([CGPoint(x: 512, y: 274), CGPoint(x: 512, y: 148)], close: false), width: 2.4, grooveAlpha: 0.42, highlightAlpha: 0.50)

                // Subtle glossy diagonal aviation reflection sweeping over everything
                drawSpecularSweep(ctx, rect: frontRect, centerX: 520, width: 150, tilt: 165, alpha: 0.14, tint: RGB(0xFFFFFF))

                // Signature dense neat perimeter aircraft rivets!
                let rvCol = RGB(0xD8E2ED)
                let rvR: CGFloat = 5.2
                // Top & bottom borders
                drawRivetRow(ctx, from: CGPoint(x: 136, y: 688), to: CGPoint(x: 888, y: 688), count: 19, radius: rvR, style: .flushRivet, color: rvCol)
                drawRivetRow(ctx, from: CGPoint(x: 140, y: 176), to: CGPoint(x: 884, y: 176), count: 19, radius: rvR, style: .flushRivet, color: rvCol)
                // Left & right vertical borders
                drawRivetRow(ctx, from: CGPoint(x: 102, y: 642), to: CGPoint(x: 102, y: 222), count: 11, radius: rvR, style: .flushRivet, color: rvCol)
                drawRivetRow(ctx, from: CGPoint(x: 922, y: 642), to: CGPoint(x: 922, y: 222), count: 11, radius: rvR, style: .flushRivet, color: rvCol)
                // Diagonal pectoral seam rivets
                drawRivetRow(ctx, from: CGPoint(x: 332, y: 672), to: CGPoint(x: 294, y: 548), count: 5, radius: 4.8, style: .flushRivet, color: rvCol)
                drawRivetRow(ctx, from: CGPoint(x: 692, y: 672), to: CGPoint(x: 730, y: 548), count: 5, radius: 4.8, style: .flushRivet, color: rvCol)
                drawRivetRow(ctx, from: CGPoint(x: 128, y: 468), to: CGPoint(x: 288, y: 510), count: 6, radius: 4.8, style: .flushRivet, color: rvCol)
                drawRivetRow(ctx, from: CGPoint(x: 896, y: 468), to: CGPoint(x: 736, y: 510), count: 6, radius: 4.8, style: .flushRivet, color: rvCol)
                drawRivetRow(ctx, from: CGPoint(x: 298, y: 458), to: CGPoint(x: 356, y: 256), count: 7, radius: 4.8, style: .flushRivet, color: rvCol)
                drawRivetRow(ctx, from: CGPoint(x: 726, y: 458), to: CGPoint(x: 668, y: 256), count: 7, radius: 4.8, style: .flushRivet, color: rvCol)

                // Crisp circular recessed ice-blue Arc Reactor with dark inner ring
                drawCircularArcReactor(
                    ctx,
                    center: CGPoint(x: 512, y: 432),
                    outerRadius: 146,
                    palette: ReactorPalette(
                        bezelLight: RGB(0xF6FAFF),
                        bezelMid: RGB(0xB4C2D2),
                        bezelDark: RGB(0x526171),
                        moatColor: RGB(0x101822),
                        coreWhite: RGB(0xF2FDFF),
                        plasmaBright: RGB(0x88ECFF),
                        plasmaMid: RGB(0x2EA6DA),
                        plasmaDeep: RGB(0x11527A),
                        glowOuter: RGB(0x6CE0FF),
                        segments: 10,
                        innerDarkRingRatio: 0.45,
                        ringThicknessRatio: 0.23,
                        raisedCollar: false,
                        lockingLugs: false,
                        notchCount: 0,
                        horizontalFlare: false,
                        bronzeWarmth: false
                    )
                )
            }
        )
    }

    // MARK: - 3. Mark III ("im-mark-3")

    private static func renderMark3() -> CGImage {
        drawSuitFolder(
            backColors: [RGB(0xA6141A), RGB(0x76090F), RGB(0x470408)],
            frontColors: [RGB(0xD41D22), RGB(0x9E0E14), RGB(0x5C060A)],
            backBrushAngle: -2,
            frontBrushAngle: 0,
            backBrushOpacity: 0.06,
            frontBrushOpacity: 0.065,
            seed: 3003,
            innerStripColors: [RGB(0x9B6610), RGB(0xE8B944), RGB(0xFFF09E), RGB(0xE8B944), RGB(0x9B6610)],
            innerStripHeight: 30,
            innerGlow: RGB(0x66ECFF),
            frontRimAlpha: 0.50,
            frontBorderAlpha: 0.18,
            drawFrontOverlay: { ctx, _ in
                // Classic hot-rod clearcoat sheen across crimson
                drawSpecularSweep(ctx, rect: frontRect, centerX: 356, width: 190, tilt: 145, alpha: 0.16, tint: RGB(0xFFD8D8))

                // Iconic satin-gold upper cheek/collar armor plates
                let leftCollar = roundedPoly([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 344, y: 722),
                    CGPoint(x: 290, y: 586),
                    CGPoint(x: 112, y: 528),
                    CGPoint(x: 68, y: 556),
                ], radius: 18)
                let rightCollar = roundedPoly(mirrorX([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 344, y: 722),
                    CGPoint(x: 290, y: 586),
                    CGPoint(x: 112, y: 528),
                    CGPoint(x: 68, y: 556),
                ]), radius: 18)

                drawArmorPlate(
                    ctx, path: leftCollar,
                    colors: [RGB(0xFBE184), RGB(0xD89E28), RGB(0x8C580B)],
                    start: CGPoint(x: 110, y: 716), end: CGPoint(x: 290, y: 528),
                    brushAngle: -16, brushOpacity: 0.08, brushSeed: 3011,
                    edgeHighlight: RGB(0xFFF6C8, alpha: 0.62),
                    edgeShadow: RGB(0x3D1E03, alpha: 0.72),
                    bevelWidth: 3.4, shadowBlur: 14, shadowOffsetY: -6
                )
                drawArmorPlate(
                    ctx, path: rightCollar,
                    colors: [RGB(0xF6D872), RGB(0xCD9321), RGB(0x7E4D08)],
                    start: CGPoint(x: 720, y: 716), end: CGPoint(x: 910, y: 528),
                    brushAngle: 16, brushOpacity: 0.08, brushSeed: 3021,
                    edgeHighlight: RGB(0xFFF2BC, alpha: 0.56),
                    edgeShadow: RGB(0x3D1E03, alpha: 0.72),
                    bevelWidth: 3.4, shadowBlur: 14, shadowOffsetY: -6
                )

                // Classic rounded sculpted crimson pectoral lobes flanking center
                let leftPec = roundedPoly([
                    CGPoint(x: 114, y: 514),
                    CGPoint(x: 312, y: 568),
                    CGPoint(x: 380, y: 492),
                    CGPoint(x: 334, y: 312),
                    CGPoint(x: 138, y: 278),
                    CGPoint(x: 96, y: 360),
                ], radius: 24)
                let rightPec = roundedPoly(mirrorX([
                    CGPoint(x: 114, y: 514),
                    CGPoint(x: 312, y: 568),
                    CGPoint(x: 380, y: 492),
                    CGPoint(x: 334, y: 312),
                    CGPoint(x: 138, y: 278),
                    CGPoint(x: 96, y: 360),
                ]), radius: 24)

                drawArmorPlate(
                    ctx, path: leftPec,
                    colors: [RGB(0xDC2228), RGB(0xA61117), RGB(0x64060B)],
                    start: CGPoint(x: 180, y: 560), end: CGPoint(x: 320, y: 280),
                    brushAngle: -6, brushOpacity: 0.05, brushSeed: 3031,
                    edgeHighlight: RGB(0xFF9C9E, alpha: 0.36),
                    edgeShadow: RGB(0x2B0204, alpha: 0.72),
                    bevelWidth: 3.2, shadowBlur: 12, shadowOffsetY: -5
                )
                drawArmorPlate(
                    ctx, path: rightPec,
                    colors: [RGB(0xD21D23), RGB(0x9C0E14), RGB(0x5A0509)],
                    start: CGPoint(x: 700, y: 560), end: CGPoint(x: 880, y: 280),
                    brushAngle: 6, brushOpacity: 0.05, brushSeed: 3041,
                    edgeHighlight: RGB(0xFF9498, alpha: 0.32),
                    edgeShadow: RGB(0x2B0204, alpha: 0.72),
                    bevelWidth: 3.2, shadowBlur: 12, shadowOffsetY: -5
                )

                // Satin-gold lower oblique rib accents
                let leftRib = roundedPoly([
                    CGPoint(x: 98, y: 244),
                    CGPoint(x: 298, y: 278),
                    CGPoint(x: 342, y: 174),
                    CGPoint(x: 122, y: 162),
                ], radius: 14)
                let rightRib = roundedPoly(mirrorX([
                    CGPoint(x: 98, y: 244),
                    CGPoint(x: 298, y: 278),
                    CGPoint(x: 342, y: 174),
                    CGPoint(x: 122, y: 162),
                ]), radius: 14)

                drawArmorPlate(
                    ctx, path: leftRib,
                    colors: [RGB(0xF6D872), RGB(0xCF9421), RGB(0x804F08)],
                    start: CGPoint(x: 140, y: 276), end: CGPoint(x: 300, y: 162),
                    brushAngle: 12, brushOpacity: 0.075, brushSeed: 3051,
                    edgeHighlight: RGB(0xFFF3BF, alpha: 0.56),
                    edgeShadow: RGB(0x3D1E03, alpha: 0.70),
                    bevelWidth: 3.0, shadowBlur: 10, shadowOffsetY: -4
                )
                drawArmorPlate(
                    ctx, path: rightRib,
                    colors: [RGB(0xF1CE64), RGB(0xC58A1B), RGB(0x744606)],
                    start: CGPoint(x: 720, y: 276), end: CGPoint(x: 890, y: 162),
                    brushAngle: -12, brushOpacity: 0.075, brushSeed: 3061,
                    edgeHighlight: RGB(0xFFEFA8, alpha: 0.50),
                    edgeShadow: RGB(0x3D1E03, alpha: 0.70),
                    bevelWidth: 3.0, shadowBlur: 10, shadowOffsetY: -4
                )

                // Sculpted crimson ab bevel seam
                drawPanelSeam(ctx, path: poly([
                    CGPoint(x: 368, y: 242),
                    CGPoint(x: 512, y: 206),
                    CGPoint(x: 656, y: 242),
                ], close: false), width: 3.8, grooveAlpha: 0.65, highlightAlpha: 0.30, highlightColor: RGB(0xFF9C9E))
                drawPanelSeam(ctx, path: poly([
                    CGPoint(x: 334, y: 690),
                    CGPoint(x: 512, y: 636),
                    CGPoint(x: 690, y: 690),
                ], close: false), width: 3.4, grooveAlpha: 0.60, highlightAlpha: 0.28, highlightColor: RGB(0xFFB3B5))

                // Small clean recessed corner fasteners inside gold collar
                drawBolt(ctx, center: CGPoint(x: 126, y: 654), radius: 7.0, style: .socketHex, color: RGB(0xB8821D))
                drawBolt(ctx, center: CGPoint(x: 898, y: 654), radius: 7.0, style: .socketHex, color: RGB(0xB8821D))

                // Iconic bright 10-segment Mark III circular Arc Reactor
                drawCircularArcReactor(
                    ctx,
                    center: CGPoint(x: 512, y: 432),
                    outerRadius: 152,
                    palette: ReactorPalette(
                        bezelLight: RGB(0xF0F5FA),
                        bezelMid: RGB(0xA7B3C0),
                        bezelDark: RGB(0x454F5C),
                        moatColor: RGB(0x0B1520),
                        coreWhite: RGB(0xFFFFFF),
                        plasmaBright: RGB(0x88F4FF),
                        plasmaMid: RGB(0x1EA8EE),
                        plasmaDeep: RGB(0x0B568A),
                        glowOuter: RGB(0x44D6FF),
                        segments: 10,
                        innerDarkRingRatio: 0.42,
                        ringThicknessRatio: 0.27,
                        raisedCollar: false,
                        lockingLugs: false,
                        notchCount: 0,
                        horizontalFlare: false,
                        bronzeWarmth: false
                    )
                )
            }
        )
    }

    // MARK: - 4. Mark IV ("im-mark-4")

    private static func renderMark4() -> CGImage {
        drawSuitFolder(
            backColors: [RGB(0xB8181D), RGB(0x810A10), RGB(0x4B0408)],
            frontColors: [RGB(0xE8262A), RGB(0xA81016), RGB(0x63050A)],
            backBrushAngle: 8,
            frontBrushAngle: -8,
            backBrushOpacity: 0.045,
            frontBrushOpacity: 0.045,
            seed: 4004,
            innerStripColors: [RGB(0x8E5E0E), RGB(0xF5C954), RGB(0xFFF6C2), RGB(0xF5C954), RGB(0x8E5E0E)],
            innerStripHeight: 26,
            innerGlow: RGB(0x7EF4FF),
            frontRimAlpha: 0.62,
            frontBorderAlpha: 0.22,
            drawFrontOverlay: { ctx, _ in
                // Twin high-gloss showroom candy-red reflections
                drawSpecularSweep(ctx, rect: frontRect, centerX: 294, width: 150, tilt: 205, alpha: 0.22, tint: RGB(0xFFFFFF))
                drawSpecularSweep(ctx, rect: frontRect, centerX: 678, width: 110, tilt: 205, alpha: 0.14, tint: RGB(0xFFE8E8))

                // Sleek angular Mark IV gold boomerang collarbone plates sweeping further inward
                let leftBoom = roundedPoly([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 422, y: 722),
                    CGPoint(x: 378, y: 634),
                    CGPoint(x: 242, y: 604),
                    CGPoint(x: 68, y: 492),
                ], radius: 12)
                let rightBoom = roundedPoly(mirrorX([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 422, y: 722),
                    CGPoint(x: 378, y: 634),
                    CGPoint(x: 242, y: 604),
                    CGPoint(x: 68, y: 492),
                ]), radius: 12)

                drawArmorPlate(
                    ctx, path: leftBoom,
                    colors: [RGB(0xFFF0A2), RGB(0xE0A82C), RGB(0x96600D)],
                    start: CGPoint(x: 130, y: 720), end: CGPoint(x: 320, y: 500),
                    brushAngle: -22, brushOpacity: 0.06, brushSeed: 4011,
                    edgeHighlight: RGB(0xFFFBE0, alpha: 0.72),
                    edgeShadow: RGB(0x3B1D04, alpha: 0.70),
                    bevelWidth: 2.8, shadowBlur: 12, shadowOffsetY: -5
                )
                drawArmorPlate(
                    ctx, path: rightBoom,
                    colors: [RGB(0xFCE892), RGB(0xD49B24), RGB(0x885409)],
                    start: CGPoint(x: 680, y: 720), end: CGPoint(x: 900, y: 500),
                    brushAngle: 22, brushOpacity: 0.06, brushSeed: 4021,
                    edgeHighlight: RGB(0xFFF8D0, alpha: 0.66),
                    edgeShadow: RGB(0x3B1D04, alpha: 0.70),
                    bevelWidth: 2.8, shadowBlur: 12, shadowOffsetY: -5
                )

                // Sharp faceted glossy crimson pectoral shields
                let leftFacet = roundedPoly([
                    CGPoint(x: 82, y: 454),
                    CGPoint(x: 256, y: 572),
                    CGPoint(x: 392, y: 540),
                    CGPoint(x: 368, y: 318),
                    CGPoint(x: 170, y: 266),
                    CGPoint(x: 82, y: 332),
                ], radius: 10)
                let rightFacet = roundedPoly(mirrorX([
                    CGPoint(x: 82, y: 454),
                    CGPoint(x: 256, y: 572),
                    CGPoint(x: 392, y: 540),
                    CGPoint(x: 368, y: 318),
                    CGPoint(x: 170, y: 266),
                    CGPoint(x: 82, y: 332),
                ]), radius: 10)

                drawArmorPlate(
                    ctx, path: leftFacet,
                    colors: [RGB(0xF03034), RGB(0xB8141A), RGB(0x6D060B)],
                    start: CGPoint(x: 190, y: 568), end: CGPoint(x: 330, y: 270),
                    brushAngle: -14, brushOpacity: 0.035, brushSeed: 4031,
                    edgeHighlight: RGB(0xFFB4B6, alpha: 0.44),
                    edgeShadow: RGB(0x2F0205, alpha: 0.68),
                    bevelWidth: 2.8, shadowBlur: 10, shadowOffsetY: -4
                )
                drawArmorPlate(
                    ctx, path: rightFacet,
                    colors: [RGB(0xE8282D), RGB(0xAC1117), RGB(0x620509)],
                    start: CGPoint(x: 700, y: 568), end: CGPoint(x: 860, y: 270),
                    brushAngle: 14, brushOpacity: 0.035, brushSeed: 4041,
                    edgeHighlight: RGB(0xFFA8AA, alpha: 0.38),
                    edgeShadow: RGB(0x2F0205, alpha: 0.68),
                    bevelWidth: 2.8, shadowBlur: 10, shadowOffsetY: -4
                )

                // Slender swept gold oblique rib blades
                let leftBlade = roundedPoly([
                    CGPoint(x: 76, y: 278),
                    CGPoint(x: 204, y: 248),
                    CGPoint(x: 344, y: 158),
                    CGPoint(x: 158, y: 142),
                    CGPoint(x: 76, y: 174),
                ], radius: 10)
                let rightBlade = roundedPoly(mirrorX([
                    CGPoint(x: 76, y: 278),
                    CGPoint(x: 204, y: 248),
                    CGPoint(x: 344, y: 158),
                    CGPoint(x: 158, y: 142),
                    CGPoint(x: 76, y: 174),
                ]), radius: 10)

                drawArmorPlate(
                    ctx, path: leftBlade,
                    colors: [RGB(0xFFE98E), RGB(0xD69D26), RGB(0x88530A)],
                    start: CGPoint(x: 120, y: 272), end: CGPoint(x: 310, y: 152),
                    brushAngle: 20, brushOpacity: 0.055, brushSeed: 4051,
                    edgeHighlight: RGB(0xFFFAD8, alpha: 0.65),
                    edgeShadow: RGB(0x3B1D04, alpha: 0.68),
                    bevelWidth: 2.6, shadowBlur: 10, shadowOffsetY: -4
                )
                drawArmorPlate(
                    ctx, path: rightBlade,
                    colors: [RGB(0xFBE07D), RGB(0xCB921E), RGB(0x7B4907)],
                    start: CGPoint(x: 720, y: 272), end: CGPoint(x: 890, y: 152),
                    brushAngle: -20, brushOpacity: 0.055, brushSeed: 4061,
                    edgeHighlight: RGB(0xFFF4C4, alpha: 0.58),
                    edgeShadow: RGB(0x3B1D04, alpha: 0.68),
                    bevelWidth: 2.6, shadowBlur: 10, shadowOffsetY: -4
                )

                // Sharp sculpted lower V-ridge crease beneath reactor
                drawPanelSeam(ctx, path: poly([
                    CGPoint(x: 368, y: 292),
                    CGPoint(x: 512, y: 230),
                    CGPoint(x: 656, y: 292),
                ], close: false), width: 3.0, grooveAlpha: 0.58, highlightAlpha: 0.36, highlightColor: RGB(0xFFC2C4))
                drawPanelSeam(ctx, path: poly([
                    CGPoint(x: 392, y: 196),
                    CGPoint(x: 512, y: 162),
                    CGPoint(x: 632, y: 196),
                ], close: false), width: 2.8, grooveAlpha: 0.56, highlightAlpha: 0.32, highlightColor: RGB(0xFFC2C4))

                // Sleek clean Mark IV bright circular cyan reactor + subtle horizontal flare
                drawCircularArcReactor(
                    ctx,
                    center: CGPoint(x: 512, y: 444),
                    outerRadius: 158,
                    palette: ReactorPalette(
                        bezelLight: RGB(0xFFFFFF),
                        bezelMid: RGB(0xBCC9D6),
                        bezelDark: RGB(0x4E5B68),
                        moatColor: RGB(0x0B1824),
                        coreWhite: RGB(0xFFFFFF),
                        plasmaBright: RGB(0x9CFFFF),
                        plasmaMid: RGB(0x28C4FA),
                        plasmaDeep: RGB(0x0E68A6),
                        glowOuter: RGB(0x52E8FF),
                        segments: 10,
                        innerDarkRingRatio: 0.38,
                        ringThicknessRatio: 0.29,
                        raisedCollar: false,
                        lockingLugs: false,
                        notchCount: 0,
                        horizontalFlare: true,
                        bronzeWarmth: false
                    )
                )
            }
        )
    }

    // MARK: - 5. Mark V ("im-mark-5")

    private static func renderMark5() -> CGImage {
        drawSuitFolder(
            backColors: [RGB(0xB8C2CE), RGB(0x8893A1), RGB(0x56606C)],
            frontColors: [RGB(0xD4DCE6), RGB(0x9BA6B4), RGB(0x636E7C)],
            backBrushAngle: 90,
            frontBrushAngle: 0,
            backBrushOpacity: 0.08,
            frontBrushOpacity: 0.085,
            seed: 5005,
            innerStripColors: [RGB(0x7B0C12), RGB(0xE02127), RGB(0xFF666A), RGB(0xE02127), RGB(0x7B0C12)],
            innerStripHeight: 28,
            innerGlow: RGB(0x6CF2FF),
            frontRimAlpha: 0.56,
            frontBorderAlpha: 0.20,
            drawBackOverlay: { ctx, _ in
                // Suitcase vertical ribbing on folder tab
                for i in 0..<4 {
                    let x = 136 + CGFloat(i) * 58
                    drawPanelSeam(ctx, path: poly([CGPoint(x: x, y: 842), CGPoint(x: x, y: 740)], close: false), width: 3.4, grooveAlpha: 0.36, highlightAlpha: 0.42)
                }
            },
            drawFrontOverlay: { ctx, _ in
                // Iconic Suitcase Armor alternating crimson & metallic silver ribbed accordion stripes!
                let stripeTops: [(y: CGFloat, h: CGFloat, isCrimson: Bool)] = [
                    (674, 42, true),
                    (622, 42, false),
                    (570, 42, true),
                    (518, 42, false),
                    (466, 42, true),
                    (414, 42, false),
                    (362, 42, true),
                    (310, 42, false),
                ]
                for (idx, s) in stripeTops.enumerated() {
                    let slope: CGFloat = 22
                    let lPath = roundedPoly([
                        CGPoint(x: 68, y: s.y + slope),
                        CGPoint(x: 344, y: s.y),
                        CGPoint(x: 344, y: s.y - s.h),
                        CGPoint(x: 68, y: s.y - s.h + slope),
                    ], radius: 5)
                    let rPath = roundedPoly(mirrorX([
                        CGPoint(x: 68, y: s.y + slope),
                        CGPoint(x: 344, y: s.y),
                        CGPoint(x: 344, y: s.y - s.h),
                        CGPoint(x: 68, y: s.y - s.h + slope),
                    ]), radius: 5)

                    let colors: [RGB] = s.isCrimson
                        ? [RGB(0xEC2A2F), RGB(0xB61218), RGB(0x6D060B)]
                        : [RGB(0xF0F5FA), RGB(0xC2CDD9), RGB(0x7B8796)]
                    let hi = s.isCrimson ? RGB(0xFFA8AA, alpha: 0.44) : RGB(0xFFFFFF, alpha: 0.62)

                    drawArmorPlate(
                        ctx, path: lPath, colors: colors,
                        start: CGPoint(x: 200, y: s.y + slope), end: CGPoint(x: 200, y: s.y - s.h),
                        brushAngle: -5, brushOpacity: 0.06, brushSeed: UInt64(5010 + idx),
                        edgeHighlight: hi, edgeShadow: RGB(0x13161B, alpha: 0.72),
                        bevelWidth: 2.6, shadowBlur: 6, shadowOffsetY: -3
                    )
                    drawArmorPlate(
                        ctx, path: rPath, colors: colors,
                        start: CGPoint(x: 824, y: s.y + slope), end: CGPoint(x: 824, y: s.y - s.h),
                        brushAngle: 5, brushOpacity: 0.06, brushSeed: UInt64(5050 + idx),
                        edgeHighlight: hi, edgeShadow: RGB(0x13161B, alpha: 0.72),
                        bevelWidth: 2.6, shadowBlur: 6, shadowOffsetY: -3
                    )
                }

                // Bold crimson center spine chassis holding the compact reactor
                let centerSpine = roundedPoly([
                    CGPoint(x: 326, y: 722),
                    CGPoint(x: 698, y: 722),
                    CGPoint(x: 676, y: 266),
                    CGPoint(x: 348, y: 266),
                ], radius: 16)
                drawArmorPlate(
                    ctx, path: centerSpine,
                    colors: [RGB(0xEE2B30), RGB(0xB81118), RGB(0x6D060A)],
                    start: CGPoint(x: 512, y: 718), end: CGPoint(x: 512, y: 266),
                    brushAngle: 0, brushOpacity: 0.06, brushSeed: 5091,
                    edgeHighlight: RGB(0xFFA0A2, alpha: 0.45),
                    edgeShadow: RGB(0x280204, alpha: 0.76),
                    bevelWidth: 3.4, shadowBlur: 14, shadowOffsetY: -5
                )

                // Heavy diagonal silver suitcase corner clasp plates
                let leftClasp = roundedPoly([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 244, y: 722),
                    CGPoint(x: 196, y: 626),
                    CGPoint(x: 68, y: 656),
                ], radius: 8)
                let rightClasp = roundedPoly(mirrorX([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 244, y: 722),
                    CGPoint(x: 196, y: 626),
                    CGPoint(x: 68, y: 656),
                ]), radius: 8)
                drawArmorPlate(
                    ctx, path: leftClasp,
                    colors: [RGB(0xF6F9FD), RGB(0xC5D0DC), RGB(0x7E8A98)],
                    start: CGPoint(x: 120, y: 720), end: CGPoint(x: 180, y: 626),
                    brushAngle: 0, brushOpacity: 0.09, brushSeed: 5101,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.65), edgeShadow: RGB(0x1B2128, alpha: 0.70),
                    bevelWidth: 3.0, shadowBlur: 9, shadowOffsetY: -4
                )
                drawArmorPlate(
                    ctx, path: rightClasp,
                    colors: [RGB(0xF6F9FD), RGB(0xC5D0DC), RGB(0x7E8A98)],
                    start: CGPoint(x: 840, y: 720), end: CGPoint(x: 880, y: 626),
                    brushAngle: 0, brushOpacity: 0.09, brushSeed: 5111,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.65), edgeShadow: RGB(0x1B2128, alpha: 0.70),
                    bevelWidth: 3.0, shadowBlur: 9, shadowOffsetY: -4
                )
                drawBolt(ctx, center: CGPoint(x: 142, y: 680), radius: 8.0, style: .socketHex, color: RGB(0x8C98A6))
                drawBolt(ctx, center: CGPoint(x: 882, y: 680), radius: 8.0, style: .socketHex, color: RGB(0x8C98A6))

                // Heavy silver horizontal interlocking belt bars across lower third!
                let topBelt = roundedPoly([
                    CGPoint(x: 68, y: 274),
                    CGPoint(x: 956, y: 274),
                    CGPoint(x: 956, y: 218),
                    CGPoint(x: 68, y: 218),
                ], radius: 8)
                drawArmorPlate(
                    ctx, path: topBelt,
                    colors: [RGB(0xF5F8FC), RGB(0xC3CEDB), RGB(0x798594)],
                    start: CGPoint(x: 512, y: 274), end: CGPoint(x: 512, y: 218),
                    brushAngle: 0, brushOpacity: 0.10, brushSeed: 5121,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.68), edgeShadow: RGB(0x161B22, alpha: 0.78),
                    bevelWidth: 3.2, shadowBlur: 11, shadowOffsetY: -5
                )

                let botBelt = roundedPoly([
                    CGPoint(x: 68, y: 204),
                    CGPoint(x: 956, y: 204),
                    CGPoint(x: 956, y: 144),
                    CGPoint(x: 68, y: 144),
                ], radius: 8)
                drawArmorPlate(
                    ctx, path: botBelt,
                    colors: [RGB(0xDFE6F0), RGB(0xA6B2C0), RGB(0x636E7C)],
                    start: CGPoint(x: 512, y: 204), end: CGPoint(x: 512, y: 144),
                    brushAngle: 0, brushOpacity: 0.10, brushSeed: 5131,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.56), edgeShadow: RGB(0x13171D, alpha: 0.78),
                    bevelWidth: 3.2, shadowBlur: 10, shadowOffsetY: -4
                )

                // Central briefcase latch notch straddling the belt bars
                let buckle = roundedPoly([
                    CGPoint(x: 422, y: 284),
                    CGPoint(x: 602, y: 284),
                    CGPoint(x: 586, y: 192),
                    CGPoint(x: 438, y: 192),
                ], radius: 10)
                drawArmorPlate(
                    ctx, path: buckle,
                    colors: [RGB(0xE8262A), RGB(0xAE1116), RGB(0x6A060A)],
                    start: CGPoint(x: 512, y: 284), end: CGPoint(x: 512, y: 192),
                    brushAngle: 0, brushOpacity: 0.06, brushSeed: 5141,
                    edgeHighlight: RGB(0xFFA6A8, alpha: 0.45), edgeShadow: RGB(0x280204, alpha: 0.78),
                    bevelWidth: 3.0, shadowBlur: 10, shadowOffsetY: -4
                )

                // Exposed hinge bolts along both belt bars
                for x in [124.0, 224.0, 326.0, 698.0, 800.0, 900.0] {
                    drawBolt(ctx, center: CGPoint(x: CGFloat(x), y: 246), radius: 7.5, style: .socketHex, color: RGB(0x9BA6B4))
                }
                for x in [156.0, 276.0, 748.0, 868.0] {
                    drawBolt(ctx, center: CGPoint(x: CGFloat(x), y: 176), radius: 7.0, style: .socketHex, color: RGB(0x8894A2))
                }

                // Compact high-contrast circular reactor with 4 armored diagonal locking lugs
                drawCircularArcReactor(
                    ctx,
                    center: CGPoint(x: 512, y: 486),
                    outerRadius: 124,
                    palette: ReactorPalette(
                        bezelLight: RGB(0xF5F8FC),
                        bezelMid: RGB(0xAEBAC8),
                        bezelDark: RGB(0x46515E),
                        moatColor: RGB(0x0D1620),
                        coreWhite: RGB(0xFFFFFF),
                        plasmaBright: RGB(0x88F6FF),
                        plasmaMid: RGB(0x22AEF2),
                        plasmaDeep: RGB(0x0D578A),
                        glowOuter: RGB(0x4CE2FF),
                        segments: 8,
                        innerDarkRingRatio: 0.40,
                        ringThicknessRatio: 0.28,
                        raisedCollar: false,
                        lockingLugs: true,
                        notchCount: 0,
                        horizontalFlare: false,
                        bronzeWarmth: false
                    )
                )
            }
        )
    }

    // MARK: - 6. Mark VI ("im-mark-6")

    private static func renderMark6() -> CGImage {
        drawSuitFolder(
            backColors: [RGB(0x8E0D14), RGB(0x5E060B), RGB(0x360205)],
            frontColors: [RGB(0xB8141A), RGB(0x7C090F), RGB(0x450307)],
            backBrushAngle: -4,
            frontBrushAngle: 2,
            backBrushOpacity: 0.055,
            frontBrushOpacity: 0.06,
            seed: 6006,
            innerStripColors: [RGB(0x7D4F09), RGB(0xE8B43C), RGB(0xFFF09E), RGB(0xE8B43C), RGB(0x7D4F09)],
            innerStripHeight: 30,
            innerGlow: RGB(0x64F2FF),
            frontRimAlpha: 0.48,
            frontBorderAlpha: 0.18,
            drawFrontOverlay: { ctx, _ in
                drawSpecularSweep(ctx, rect: frontRect, centerX: 332, width: 175, tilt: 160, alpha: 0.14, tint: RGB(0xFFD6D8))

                // Bold satin-gold angled shoulder/collar plates converging toward triangle frame
                let leftGold = roundedPoly([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 378, y: 722),
                    CGPoint(x: 312, y: 582),
                    CGPoint(x: 112, y: 492),
                    CGPoint(x: 68, y: 518),
                ], radius: 14)
                let rightGold = roundedPoly(mirrorX([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 378, y: 722),
                    CGPoint(x: 312, y: 582),
                    CGPoint(x: 112, y: 492),
                    CGPoint(x: 68, y: 518),
                ]), radius: 14)

                drawArmorPlate(
                    ctx, path: leftGold,
                    colors: [RGB(0xFBE07D), RGB(0xCE9220), RGB(0x7B4B08)],
                    start: CGPoint(x: 120, y: 716), end: CGPoint(x: 300, y: 492),
                    brushAngle: -18, brushOpacity: 0.075, brushSeed: 6011,
                    edgeHighlight: RGB(0xFFF5C4, alpha: 0.62), edgeShadow: RGB(0x361903, alpha: 0.76),
                    bevelWidth: 3.4, shadowBlur: 14, shadowOffsetY: -6
                )
                drawArmorPlate(
                    ctx, path: rightGold,
                    colors: [RGB(0xF5D56A), RGB(0xC2871A), RGB(0x704206)],
                    start: CGPoint(x: 700, y: 716), end: CGPoint(x: 900, y: 492),
                    brushAngle: 18, brushOpacity: 0.075, brushSeed: 6021,
                    edgeHighlight: RGB(0xFFEFA8, alpha: 0.56), edgeShadow: RGB(0x361903, alpha: 0.76),
                    bevelWidth: 3.4, shadowBlur: 14, shadowOffsetY: -6
                )

                // Sculpted crimson pectoral armor planes flanking the inverted triangle
                let leftWing = roundedPoly([
                    CGPoint(x: 88, y: 472),
                    CGPoint(x: 318, y: 562),
                    CGPoint(x: 416, y: 296),
                    CGPoint(x: 168, y: 244),
                    CGPoint(x: 88, y: 318),
                ], radius: 18)
                let rightWing = roundedPoly(mirrorX([
                    CGPoint(x: 88, y: 472),
                    CGPoint(x: 318, y: 562),
                    CGPoint(x: 416, y: 296),
                    CGPoint(x: 168, y: 244),
                    CGPoint(x: 88, y: 318),
                ]), radius: 18)

                drawArmorPlate(
                    ctx, path: leftWing,
                    colors: [RGB(0xCE1A20), RGB(0x8F0B12), RGB(0x520408)],
                    start: CGPoint(x: 180, y: 556), end: CGPoint(x: 330, y: 250),
                    brushAngle: -10, brushOpacity: 0.05, brushSeed: 6031,
                    edgeHighlight: RGB(0xFF969A, alpha: 0.34), edgeShadow: RGB(0x280204, alpha: 0.76),
                    bevelWidth: 3.2, shadowBlur: 12, shadowOffsetY: -5
                )
                drawArmorPlate(
                    ctx, path: rightWing,
                    colors: [RGB(0xC6161C), RGB(0x87090F), RGB(0x4A0307)],
                    start: CGPoint(x: 700, y: 556), end: CGPoint(x: 860, y: 250),
                    brushAngle: 10, brushOpacity: 0.05, brushSeed: 6041,
                    edgeHighlight: RGB(0xFF8E92, alpha: 0.30), edgeShadow: RGB(0x280204, alpha: 0.76),
                    bevelWidth: 3.2, shadowBlur: 12, shadowOffsetY: -5
                )

                // Lower brushed-silver & gold waist accent wedge trims
                let leftTrim = roundedPoly([
                    CGPoint(x: 126, y: 214),
                    CGPoint(x: 368, y: 248),
                    CGPoint(x: 448, y: 158),
                    CGPoint(x: 168, y: 152),
                ], radius: 10)
                let rightTrim = roundedPoly(mirrorX([
                    CGPoint(x: 126, y: 214),
                    CGPoint(x: 368, y: 248),
                    CGPoint(x: 448, y: 158),
                    CGPoint(x: 168, y: 152),
                ]), radius: 10)
                drawArmorPlate(
                    ctx, path: leftTrim,
                    colors: [RGB(0xDCE4EC), RGB(0x9BA6B2), RGB(0x55606C)],
                    start: CGPoint(x: 170, y: 244), end: CGPoint(x: 350, y: 152),
                    brushAngle: 12, brushOpacity: 0.075, brushSeed: 6051,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.48), edgeShadow: RGB(0x1E0808, alpha: 0.74),
                    bevelWidth: 3.0, shadowBlur: 10, shadowOffsetY: -4
                )
                drawArmorPlate(
                    ctx, path: rightTrim,
                    colors: [RGB(0xD4DCE6), RGB(0x929DAA), RGB(0x4E5965)],
                    start: CGPoint(x: 700, y: 244), end: CGPoint(x: 860, y: 152),
                    brushAngle: -12, brushOpacity: 0.075, brushSeed: 6061,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.44), edgeShadow: RGB(0x1E0808, alpha: 0.74),
                    bevelWidth: 3.0, shadowBlur: 10, shadowOffsetY: -4
                )

                // Recessed cooling gill vents on lower flanks
                drawRecessedVent(ctx, rect: CGRect(x: 166, y: 312, width: 96, height: 50), slats: 3, cornerRadius: 6, frameColor: RGB(0x701014))
                drawRecessedVent(ctx, rect: CGRect(x: 762, y: 312, width: 96, height: 50), slats: 3, cornerRadius: 6, frameColor: RGB(0x701014))

                // Converging seam lines aimed straight into the inverted triangle
                drawPanelSeam(ctx, path: poly([CGPoint(x: 416, y: 240), CGPoint(x: 512, y: 174), CGPoint(x: 608, y: 240)], close: false), width: 3.4, grooveAlpha: 0.65, highlightAlpha: 0.30, highlightColor: RGB(0xF6D272))

                // Iconic beveled inverted TRIANGULAR Mark VI Arc Reactor!
                drawTriangularArcReactor(
                    ctx,
                    center: CGPoint(x: 512, y: 448),
                    topWidth: 274,
                    height: 248,
                    bezelColors: [RGB(0xE8EEF5), RGB(0x8D99A6), RGB(0x3B4450)],
                    accentColor: RGB(0xF2C24D),
                    plasmaBright: RGB(0x8CF6FF),
                    plasmaMid: RGB(0x1BAEF0),
                    plasmaDeep: RGB(0x094C80),
                    sharpCenturion: false
                )
            }
        )
    }

    // MARK: - 7. Mark VII ("im-mark-7")

    private static func renderMark7() -> CGImage {
        drawSuitFolder(
            backColors: [RGB(0x96141A), RGB(0x64090F), RGB(0x3A0407)],
            frontColors: [RGB(0xC81A20), RGB(0x8E0D14), RGB(0x520509)],
            backBrushAngle: -3,
            frontBrushAngle: 0,
            backBrushOpacity: 0.065,
            frontBrushOpacity: 0.065,
            seed: 7007,
            innerStripColors: [RGB(0x596573), RGB(0xC7D2DF), RGB(0xEEF4FA), RGB(0xC7D2DF), RGB(0x596573)],
            innerStripHeight: 32,
            innerGlow: RGB(0x5AE8FF),
            frontRimAlpha: 0.54,
            frontBorderAlpha: 0.20,
            drawBackOverlay: { ctx, _ in
                // Heavy upper shoulder hinge bar tabs peeking behind lip
                drawPanelSeam(ctx, path: poly([CGPoint(x: 112, y: 760), CGPoint(x: 368, y: 760)], close: false), width: 3.4, grooveAlpha: 0.45, highlightAlpha: 0.30)
                drawPanelSeam(ctx, path: poly([CGPoint(x: 656, y: 760), CGPoint(x: 912, y: 760)], close: false), width: 3.4, grooveAlpha: 0.45, highlightAlpha: 0.30)
            },
            drawFrontOverlay: { ctx, _ in
                drawSpecularSweep(ctx, rect: frontRect, centerX: 318, width: 170, tilt: 155, alpha: 0.14, tint: RGB(0xFFE8E8))

                // Heavy stepped shoulder pod bevel notches on upper flanks (signature Mark VII armor!)
                let leftPod = roundedPoly([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 288, y: 722),
                    CGPoint(x: 244, y: 586),
                    CGPoint(x: 116, y: 562),
                    CGPoint(x: 68, y: 598),
                ], radius: 12)
                let rightPod = roundedPoly(mirrorX([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 288, y: 722),
                    CGPoint(x: 244, y: 586),
                    CGPoint(x: 116, y: 562),
                    CGPoint(x: 68, y: 598),
                ]), radius: 12)

                drawArmorPlate(
                    ctx, path: leftPod,
                    colors: [RGB(0xF6D974), RGB(0xC99020), RGB(0x784907)],
                    start: CGPoint(x: 120, y: 716), end: CGPoint(x: 250, y: 566),
                    brushAngle: -14, brushOpacity: 0.08, brushSeed: 7011,
                    edgeHighlight: RGB(0xFFF6C6, alpha: 0.62), edgeShadow: RGB(0x2F1703, alpha: 0.80),
                    bevelWidth: 3.6, shadowBlur: 15, shadowOffsetY: -6
                )
                drawArmorPlate(
                    ctx, path: rightPod,
                    colors: [RGB(0xF0D064), RGB(0xBE841A), RGB(0x6C4006)],
                    start: CGPoint(x: 720, y: 716), end: CGPoint(x: 890, y: 566),
                    brushAngle: 14, brushOpacity: 0.08, brushSeed: 7021,
                    edgeHighlight: RGB(0xFFEEAA, alpha: 0.56), edgeShadow: RGB(0x2F1703, alpha: 0.80),
                    bevelWidth: 3.6, shadowBlur: 15, shadowOffsetY: -6
                )

                // Recessed pod micro-missile bevel notch slits inside shoulder pods
                drawRecessedVent(ctx, rect: CGRect(x: 108, y: 616, width: 98, height: 50), slats: 3, cornerRadius: 6, frameColor: RGB(0xB4801E))
                drawRecessedVent(ctx, rect: CGRect(x: 818, y: 616, width: 98, height: 50), slats: 3, cornerRadius: 6, frameColor: RGB(0xB4801E))

                // Prominent sculpted brushed-silver tactical collarbone plates flanking center
                let leftSilver = roundedPoly([
                    CGPoint(x: 274, y: 722),
                    CGPoint(x: 438, y: 722),
                    CGPoint(x: 386, y: 562),
                    CGPoint(x: 256, y: 598),
                ], radius: 10)
                let rightSilver = roundedPoly(mirrorX([
                    CGPoint(x: 274, y: 722),
                    CGPoint(x: 438, y: 722),
                    CGPoint(x: 386, y: 562),
                    CGPoint(x: 256, y: 598),
                ]), radius: 10)

                drawArmorPlate(
                    ctx, path: leftSilver,
                    colors: [RGB(0xF5F8FC), RGB(0xBCC8D6), RGB(0x6E7B89)],
                    start: CGPoint(x: 320, y: 720), end: CGPoint(x: 380, y: 564),
                    brushAngle: 8, brushOpacity: 0.09, brushSeed: 7031,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.68), edgeShadow: RGB(0x1D2228, alpha: 0.78),
                    bevelWidth: 3.4, shadowBlur: 12, shadowOffsetY: -5
                )
                drawArmorPlate(
                    ctx, path: rightSilver,
                    colors: [RGB(0xEEF3F8), RGB(0xB1BDCB), RGB(0x647180)],
                    start: CGPoint(x: 680, y: 720), end: CGPoint(x: 740, y: 564),
                    brushAngle: -8, brushOpacity: 0.09, brushSeed: 7041,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.62), edgeShadow: RGB(0x1D2228, alpha: 0.78),
                    bevelWidth: 3.4, shadowBlur: 12, shadowOffsetY: -5
                )

                // Heavy crimson mid-chest armor plates with bolted tactical edges
                let leftChest = roundedPoly([
                    CGPoint(x: 78, y: 540),
                    CGPoint(x: 248, y: 564),
                    CGPoint(x: 374, y: 526),
                    CGPoint(x: 342, y: 318),
                    CGPoint(x: 132, y: 292),
                    CGPoint(x: 78, y: 368),
                ], radius: 14)
                let rightChest = roundedPoly(mirrorX([
                    CGPoint(x: 78, y: 540),
                    CGPoint(x: 248, y: 564),
                    CGPoint(x: 374, y: 526),
                    CGPoint(x: 342, y: 318),
                    CGPoint(x: 132, y: 292),
                    CGPoint(x: 78, y: 368),
                ]), radius: 14)

                drawArmorPlate(
                    ctx, path: leftChest,
                    colors: [RGB(0xDA2026), RGB(0x9E0F15), RGB(0x5E060A)],
                    start: CGPoint(x: 160, y: 560), end: CGPoint(x: 320, y: 294),
                    brushAngle: -4, brushOpacity: 0.055, brushSeed: 7051,
                    edgeHighlight: RGB(0xFF9A9C, alpha: 0.36), edgeShadow: RGB(0x280204, alpha: 0.78),
                    bevelWidth: 3.4, shadowBlur: 12, shadowOffsetY: -5
                )
                drawArmorPlate(
                    ctx, path: rightChest,
                    colors: [RGB(0xD01B21), RGB(0x940D13), RGB(0x560509)],
                    start: CGPoint(x: 700, y: 560), end: CGPoint(x: 880, y: 294),
                    brushAngle: 4, brushOpacity: 0.055, brushSeed: 7061,
                    edgeHighlight: RGB(0xFF9094, alpha: 0.32), edgeShadow: RGB(0x280204, alpha: 0.78),
                    bevelWidth: 3.4, shadowBlur: 12, shadowOffsetY: -5
                )

                // Heavy tri-tone lower flank armor (silver + gold tactical plates)
                let leftGoldRib = roundedPoly([
                    CGPoint(x: 92, y: 266),
                    CGPoint(x: 314, y: 292),
                    CGPoint(x: 356, y: 170),
                    CGPoint(x: 136, y: 158),
                ], radius: 10)
                let rightGoldRib = roundedPoly(mirrorX([
                    CGPoint(x: 92, y: 266),
                    CGPoint(x: 314, y: 292),
                    CGPoint(x: 356, y: 170),
                    CGPoint(x: 136, y: 158),
                ]), radius: 10)
                drawArmorPlate(
                    ctx, path: leftGoldRib,
                    colors: [RGB(0xF6D974), RGB(0xCB9020), RGB(0x7A4908)],
                    start: CGPoint(x: 140, y: 288), end: CGPoint(x: 310, y: 160),
                    brushAngle: 10, brushOpacity: 0.075, brushSeed: 7071,
                    edgeHighlight: RGB(0xFFF3BE, alpha: 0.56), edgeShadow: RGB(0x361903, alpha: 0.74),
                    bevelWidth: 3.2, shadowBlur: 10, shadowOffsetY: -4
                )
                drawArmorPlate(
                    ctx, path: rightGoldRib,
                    colors: [RGB(0xF0D064), RGB(0xC08519), RGB(0x6E4006)],
                    start: CGPoint(x: 720, y: 288), end: CGPoint(x: 890, y: 160),
                    brushAngle: -10, brushOpacity: 0.075, brushSeed: 7081,
                    edgeHighlight: RGB(0xFFEBA0, alpha: 0.50), edgeShadow: RGB(0x361903, alpha: 0.74),
                    bevelWidth: 3.2, shadowBlur: 10, shadowOffsetY: -4
                )

                // Raised brushed silver waist armor plate under reactor
                let waistPlate = roundedPoly([
                    CGPoint(x: 376, y: 256),
                    CGPoint(x: 648, y: 256),
                    CGPoint(x: 616, y: 162),
                    CGPoint(x: 408, y: 162),
                ], radius: 12)
                drawArmorPlate(
                    ctx, path: waistPlate,
                    colors: [RGB(0xE8EEF5), RGB(0xA6B2C0), RGB(0x5E6978)],
                    start: CGPoint(x: 512, y: 256), end: CGPoint(x: 512, y: 162),
                    brushAngle: 0, brushOpacity: 0.09, brushSeed: 7091,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.56), edgeShadow: RGB(0x1B2027, alpha: 0.76),
                    bevelWidth: 3.2, shadowBlur: 10, shadowOffsetY: -4
                )

                // Tactical recessed socket bolts
                for pt in [
                    CGPoint(x: 118, y: 504), CGPoint(x: 146, y: 332),
                    CGPoint(x: 906, y: 504), CGPoint(x: 878, y: 332),
                    CGPoint(x: 342, y: 682), CGPoint(x: 682, y: 682),
                    CGPoint(x: 432, y: 206), CGPoint(x: 592, y: 206),
                ] {
                    drawBolt(ctx, center: pt, radius: 7.5, style: .socketHex, color: RGB(0xA8B4C2))
                }

                // Subtle edge battle scuff scratches
                drawScratches(ctx, rect: frontRect, count: 28, opacity: 0.14, color: RGB(0xE4ECF5), seed: 7111)

                // Heavy raised silver circular chest collar around bright cyan reactor!
                drawCircularArcReactor(
                    ctx,
                    center: CGPoint(x: 512, y: 446),
                    outerRadius: 146,
                    palette: ReactorPalette(
                        bezelLight: RGB(0xFAFBFD),
                        bezelMid: RGB(0xBDC9D7),
                        bezelDark: RGB(0x4F5B69),
                        moatColor: RGB(0x0B1520),
                        coreWhite: RGB(0xFFFFFF),
                        plasmaBright: RGB(0x88F6FF),
                        plasmaMid: RGB(0x1EAFF2),
                        plasmaDeep: RGB(0x0B5486),
                        glowOuter: RGB(0x42DEFF),
                        segments: 10,
                        innerDarkRingRatio: 0.42,
                        ringThicknessRatio: 0.27,
                        raisedCollar: true,
                        lockingLugs: false,
                        notchCount: 6,
                        horizontalFlare: true,
                        bronzeWarmth: false
                    )
                )
            }
        )
    }

    // MARK: - 8. Mark XVII Heartbreaker ("im-mark-17")

    private static func renderMark17() -> CGImage {
        drawSuitFolder(
            backColors: [RGB(0x7E1016), RGB(0x4B070B), RGB(0x280305)],
            frontColors: [RGB(0xA4151B), RGB(0x6C0A0F), RGB(0x3B0407)],
            backBrushAngle: 12,
            frontBrushAngle: 0,
            backBrushOpacity: 0.06,
            frontBrushOpacity: 0.065,
            seed: 1717,
            innerStripColors: [RGB(0x1D2127), RGB(0x4A525E), RGB(0x788292), RGB(0x4A525E), RGB(0x1D2127)],
            innerStripHeight: 34,
            innerGlow: RGB(0x7DF4FF),
            frontRimAlpha: 0.36,
            frontBorderAlpha: 0.20,
            drawFrontOverlay: { ctx, _ in
                // Massive broad matte-gunmetal artillery chest plate dominating the center!
                let gunmetalPlate = roundedPoly([
                    CGPoint(x: 118, y: 618),
                    CGPoint(x: 318, y: 678),
                    CGPoint(x: 706, y: 678),
                    CGPoint(x: 906, y: 618),
                    CGPoint(x: 866, y: 298),
                    CGPoint(x: 722, y: 238),
                    CGPoint(x: 302, y: 238),
                    CGPoint(x: 158, y: 298),
                ], radius: 24)
                drawArmorPlate(
                    ctx, path: gunmetalPlate,
                    colors: [RGB(0x555D68), RGB(0x363B43), RGB(0x1E2228), RGB(0x2C3138)],
                    locations: [0.0, 0.38, 0.78, 1.0],
                    start: CGPoint(x: 512, y: 678), end: CGPoint(x: 512, y: 238),
                    brushAngle: -14, brushOpacity: 0.075, brushSeed: 1731,
                    edgeHighlight: RGB(0x9BA6B6, alpha: 0.40),
                    edgeShadow: RGB(0x0B0D10, alpha: 0.88),
                    bevelWidth: 4.2, shadowBlur: 18, shadowOffsetY: -7
                )

                // Deep crimson upper bulkhead cheeks anchoring left/right shoulders
                let leftShoulder = roundedPoly([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 288, y: 722),
                    CGPoint(x: 256, y: 644),
                    CGPoint(x: 112, y: 598),
                    CGPoint(x: 68, y: 620),
                ], radius: 12)
                let rightShoulder = roundedPoly(mirrorX([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 288, y: 722),
                    CGPoint(x: 256, y: 644),
                    CGPoint(x: 112, y: 598),
                    CGPoint(x: 68, y: 620),
                ]), radius: 12)
                drawArmorPlate(
                    ctx, path: leftShoulder,
                    colors: [RGB(0xC21920), RGB(0x820B11), RGB(0x480407)],
                    start: CGPoint(x: 120, y: 720), end: CGPoint(x: 250, y: 600),
                    brushAngle: -8, brushOpacity: 0.05, brushSeed: 1741,
                    edgeHighlight: RGB(0xFF9094, alpha: 0.30), edgeShadow: RGB(0x180203, alpha: 0.84),
                    bevelWidth: 3.2, shadowBlur: 10, shadowOffsetY: -4
                )
                drawArmorPlate(
                    ctx, path: rightShoulder,
                    colors: [RGB(0xBA171D), RGB(0x7A090F), RGB(0x420306)],
                    start: CGPoint(x: 720, y: 720), end: CGPoint(x: 880, y: 600),
                    brushAngle: 8, brushOpacity: 0.05, brushSeed: 1751,
                    edgeHighlight: RGB(0xFF888C, alpha: 0.28), edgeShadow: RGB(0x180203, alpha: 0.84),
                    bevelWidth: 3.2, shadowBlur: 10, shadowOffsetY: -4
                )

                // Small crimson & dark-gold lower stabilizer wedge below artillery plate
                let stabilizer = roundedPoly([
                    CGPoint(x: 344, y: 222),
                    CGPoint(x: 680, y: 222),
                    CGPoint(x: 644, y: 158),
                    CGPoint(x: 380, y: 158),
                ], radius: 10)
                drawArmorPlate(
                    ctx, path: stabilizer,
                    colors: [RGB(0xC4902E), RGB(0x8E5D14), RGB(0x4F2F06)],
                    start: CGPoint(x: 512, y: 222), end: CGPoint(x: 512, y: 158),
                    brushAngle: 0, brushOpacity: 0.07, brushSeed: 1761,
                    edgeHighlight: RGB(0xFFE49A, alpha: 0.44), edgeShadow: RGB(0x1E1002, alpha: 0.82),
                    bevelWidth: 3.0, shadowBlur: 10, shadowOffsetY: -4
                )

                // Side vertical heat-sink artillery cooling louvers inside the matte gunmetal shroud
                drawRecessedVent(ctx, rect: CGRect(x: 178, y: 368, width: 78, height: 164), slats: 4, cornerRadius: 10, frameColor: RGB(0x4A525E), horizontal: false, glow: RGB(0x52DCFF, alpha: 0.35))
                drawRecessedVent(ctx, rect: CGRect(x: 768, y: 368, width: 78, height: 164), slats: 4, cornerRadius: 10, frameColor: RGB(0x4A525E), horizontal: false, glow: RGB(0x52DCFF, alpha: 0.35))

                // Heavy structural corner hex bolts anchoring artillery chest plate
                for pt in [
                    CGPoint(x: 334, y: 644), CGPoint(x: 512, y: 650), CGPoint(x: 690, y: 644),
                    CGPoint(x: 186, y: 586), CGPoint(x: 838, y: 586),
                    CGPoint(x: 318, y: 274), CGPoint(x: 706, y: 274),
                    CGPoint(x: 204, y: 326), CGPoint(x: 820, y: 326),
                ] {
                    drawBolt(ctx, center: pt, radius: 9.0, style: .socketHex, color: RGB(0x6C7684))
                }

                // Oversized broad OVAL/STADIUM glowing cyan-white RT aperture!
                let rtCenter = CGPoint(x: 512, y: 454)
                let outerRect = CGRect(x: rtCenter.x - 216, y: rtCenter.y - 122, width: 432, height: 244)
                let midRect = outerRect.insetBy(dx: 22, dy: 22)
                let glowRect = outerRect.insetBy(dx: 38, dy: 38)

                // Dramatic wide cyan bloom washing over the dark gunmetal bunker plate
                ctx.saveGState()
                ctx.addPath(stadiumPath(rect: outerRect.insetBy(dx: -115, dy: -98)))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xA8F8FF, alpha: 0.56), RGB(0x28C4FA, alpha: 0.24), RGB(0x0E5E98, alpha: 0.0)],
                    center: rtCenter,
                    radius: 310
                )
                ctx.restoreGState()

                // Chunky stepped beveled titanium housing shroud
                let outerStad = stadiumPath(rect: outerRect)
                drawArmorPlate(
                    ctx, path: outerStad,
                    colors: [RGB(0x9BA6B6), RGB(0x525B68), RGB(0x242930)],
                    start: CGPoint(x: rtCenter.x, y: outerRect.maxY), end: CGPoint(x: rtCenter.x, y: outerRect.minY),
                    brushAngle: 0, brushOpacity: 0.09, brushSeed: 1777,
                    edgeHighlight: RGB(0xDCE6F2, alpha: 0.52), edgeShadow: RGB(0x06080A, alpha: 0.90),
                    bevelWidth: 4.0, shadowBlur: 18, shadowOffsetY: -8
                )

                // Recessed inner dark moat
                let midStad = stadiumPath(rect: midRect)
                ctx.saveGState()
                ctx.addPath(midStad)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x165E8A), RGB(0x0B1824), RGB(0x04070B)],
                    center: rtCenter,
                    radius: midRect.width * 0.56
                )
                ctx.restoreGState()

                // Blazing broad cyan-white stadium core
                let glowStad = stadiumPath(rect: glowRect)
                ctx.saveGState()
                ctx.addPath(glowStad)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xEBFEFF), RGB(0x90F4FF), RGB(0x22B4F5), RGB(0x0A5892)],
                    center: CGPoint(x: rtCenter.x, y: rtCenter.y + 4),
                    radius: glowRect.width * 0.56
                )
                ctx.restoreGState()

                // Crisp dark vertical artillery aperture diffuser ribs silhouetted inside lens
                ctx.saveGState()
                ctx.addPath(glowStad)
                ctx.clip()
                for dx in [-108.0, -54.0, 54.0, 108.0] {
                    let ribX = rtCenter.x + CGFloat(dx)
                    ctx.setFillColor(RGB(0x0C3452, alpha: 0.44).cg)
                    ctx.fill(CGRect(x: ribX - 3.5, y: glowRect.minY, width: 7, height: glowRect.height))
                    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.32).cg)
                    ctx.fill(CGRect(x: ribX + 3.5, y: glowRect.minY, width: 1.8, height: glowRect.height))
                }

                // Inner glowing capsule filament ring
                let innerCapsule = stadiumPath(rect: glowRect.insetBy(dx: 48, dy: 42))
                ctx.addPath(innerCapsule)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.85).cg)
                ctx.setLineWidth(5.5)
                ctx.strokePath()

                // Upper broad glass reflection band
                let glintRect = CGRect(x: glowRect.minX + 22, y: rtCenter.y + 12, width: glowRect.width - 44, height: glowRect.height * 0.36)
                ctx.addPath(stadiumPath(rect: glintRect))
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.42), RGB(0xFFFFFF, alpha: 0.0)],
                    start: CGPoint(x: rtCenter.x, y: glintRect.maxY),
                    end: CGPoint(x: rtCenter.x, y: glintRect.minY)
                )
                ctx.restoreGState()

                // Crisp outer aperture glass edge
                ctx.saveGState()
                ctx.addPath(glowStad)
                ctx.setStrokeColor(RGB(0xE8FDFF, alpha: 0.85).cg)
                ctx.setLineWidth(3.0)
                ctx.strokePath()
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 9. Mark XXI Midas ("im-mark-21")

    private static func renderMark21() -> CGImage {
        drawSuitFolder(
            backColors: [RGB(0xC69328), RGB(0x946512), RGB(0x5C3A06)],
            frontColors: [RGB(0xFFF0B4), RGB(0xE4B646), RGB(0xA6721A), RGB(0xD8A736)],
            backBrushAngle: -4,
            frontBrushAngle: 6,
            backBrushOpacity: 0.075,
            frontBrushOpacity: 0.08,
            seed: 2121,
            innerStripColors: [RGB(0x6E4609), RGB(0xDFAD38), RGB(0xFFF7CA), RGB(0xDFAD38), RGB(0x6E4609)],
            innerStripHeight: 30,
            innerGlow: RGB(0xB8F8FF),
            frontRimAlpha: 0.72,
            frontBorderAlpha: 0.24,
            drawFrontOverlay: { ctx, _ in
                // High-altitude champagne mirror sweeps
                drawSpecularSweep(ctx, rect: frontRect, centerX: 344, width: 220, tilt: 165, alpha: 0.26, tint: RGB(0xFFFFEC))
                drawSpecularSweep(ctx, rect: frontRect, centerX: 734, width: 120, tilt: 165, alpha: 0.16, tint: RGB(0xFFF8D6))

                // Deep antique-bronze shoulder trim caps framing the all-gold chassis
                let leftCap = roundedPoly([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 336, y: 722),
                    CGPoint(x: 274, y: 584),
                    CGPoint(x: 112, y: 544),
                    CGPoint(x: 68, y: 576),
                ], radius: 14)
                let rightCap = roundedPoly(mirrorX([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 336, y: 722),
                    CGPoint(x: 274, y: 584),
                    CGPoint(x: 112, y: 544),
                    CGPoint(x: 68, y: 576),
                ]), radius: 14)
                drawArmorPlate(
                    ctx, path: leftCap,
                    colors: [RGB(0xD8A334), RGB(0xA46E18), RGB(0x623C08)],
                    start: CGPoint(x: 120, y: 716), end: CGPoint(x: 280, y: 544),
                    brushAngle: -16, brushOpacity: 0.085, brushSeed: 2131,
                    edgeHighlight: RGB(0xFFF2B8, alpha: 0.62), edgeShadow: RGB(0x3B2103, alpha: 0.72),
                    bevelWidth: 3.4, shadowBlur: 14, shadowOffsetY: -6
                )
                drawArmorPlate(
                    ctx, path: rightCap,
                    colors: [RGB(0xCE992B), RGB(0x986414), RGB(0x583506)],
                    start: CGPoint(x: 720, y: 716), end: CGPoint(x: 890, y: 544),
                    brushAngle: 16, brushOpacity: 0.085, brushSeed: 2141,
                    edgeHighlight: RGB(0xFFEAA4, alpha: 0.56), edgeShadow: RGB(0x3B2103, alpha: 0.72),
                    bevelWidth: 3.4, shadowBlur: 14, shadowOffsetY: -6
                )

                // Gleaming pale champagne-gold upper pectoral armor plates
                let leftChamp = roundedPoly([
                    CGPoint(x: 84, y: 522),
                    CGPoint(x: 286, y: 566),
                    CGPoint(x: 388, y: 518),
                    CGPoint(x: 348, y: 312),
                    CGPoint(x: 138, y: 278),
                    CGPoint(x: 84, y: 356),
                ], radius: 18)
                let rightChamp = roundedPoly(mirrorX([
                    CGPoint(x: 84, y: 522),
                    CGPoint(x: 286, y: 566),
                    CGPoint(x: 388, y: 518),
                    CGPoint(x: 348, y: 312),
                    CGPoint(x: 138, y: 278),
                    CGPoint(x: 84, y: 356),
                ]), radius: 18)
                drawArmorPlate(
                    ctx, path: leftChamp,
                    colors: [RGB(0xFFF6C8), RGB(0xE8BA4C), RGB(0xA6721A)],
                    start: CGPoint(x: 160, y: 560), end: CGPoint(x: 330, y: 280),
                    brushAngle: -6, brushOpacity: 0.07, brushSeed: 2151,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.68), edgeShadow: RGB(0x472804, alpha: 0.68),
                    bevelWidth: 3.2, shadowBlur: 12, shadowOffsetY: -5
                )
                drawArmorPlate(
                    ctx, path: rightChamp,
                    colors: [RGB(0xFFEFB6), RGB(0xDCB040), RGB(0x986614)],
                    start: CGPoint(x: 700, y: 560), end: CGPoint(x: 880, y: 280),
                    brushAngle: 6, brushOpacity: 0.07, brushSeed: 2161,
                    edgeHighlight: RGB(0xFFFCE0, alpha: 0.60), edgeShadow: RGB(0x472804, alpha: 0.68),
                    bevelWidth: 3.2, shadowBlur: 12, shadowOffsetY: -5
                )

                // Rich burnished bronze-gold lower oblique flank ribs
                let leftBronze = roundedPoly([
                    CGPoint(x: 96, y: 256),
                    CGPoint(x: 316, y: 284),
                    CGPoint(x: 358, y: 168),
                    CGPoint(x: 136, y: 156),
                ], radius: 12)
                let rightBronze = roundedPoly(mirrorX([
                    CGPoint(x: 96, y: 256),
                    CGPoint(x: 316, y: 284),
                    CGPoint(x: 358, y: 168),
                    CGPoint(x: 136, y: 156),
                ]), radius: 12)
                drawArmorPlate(
                    ctx, path: leftBronze,
                    colors: [RGB(0xCC962A), RGB(0x966312), RGB(0x5A3606)],
                    start: CGPoint(x: 140, y: 282), end: CGPoint(x: 320, y: 158),
                    brushAngle: 12, brushOpacity: 0.085, brushSeed: 2171,
                    edgeHighlight: RGB(0xFFEA9C, alpha: 0.56), edgeShadow: RGB(0x361C03, alpha: 0.72),
                    bevelWidth: 3.2, shadowBlur: 10, shadowOffsetY: -4
                )
                drawArmorPlate(
                    ctx, path: rightBronze,
                    colors: [RGB(0xC28C22), RGB(0x8A590E), RGB(0x502F05)],
                    start: CGPoint(x: 720, y: 282), end: CGPoint(x: 890, y: 158),
                    brushAngle: -12, brushOpacity: 0.085, brushSeed: 2181,
                    edgeHighlight: RGB(0xFFE088, alpha: 0.50), edgeShadow: RGB(0x361C03, alpha: 0.72),
                    bevelWidth: 3.2, shadowBlur: 10, shadowOffsetY: -4
                )

                // Dark bronze precision panel seam grooves & small recessed fasteners
                drawPanelSeam(ctx, path: poly([CGPoint(x: 374, y: 244), CGPoint(x: 512, y: 204), CGPoint(x: 650, y: 244)], close: false), width: 3.4, grooveAlpha: 0.62, highlightAlpha: 0.45, highlightColor: RGB(0xFFF6C4))
                drawPanelSeam(ctx, path: poly([CGPoint(x: 344, y: 690), CGPoint(x: 512, y: 642), CGPoint(x: 680, y: 690)], close: false), width: 3.2, grooveAlpha: 0.60, highlightAlpha: 0.42, highlightColor: RGB(0xFFF6C4))
                for pt in [
                    CGPoint(x: 128, y: 652), CGPoint(x: 896, y: 652),
                    CGPoint(x: 148, y: 316), CGPoint(x: 876, y: 316),
                ] {
                    drawBolt(ctx, center: pt, radius: 7.5, style: .socketHex, color: RGB(0xC49228))
                }

                // Bright pale frosted-cyan circular reactor framed in satin gold & antique bronze
                drawCircularArcReactor(
                    ctx,
                    center: CGPoint(x: 512, y: 438),
                    outerRadius: 148,
                    palette: ReactorPalette(
                        bezelLight: RGB(0xFFF5C4),
                        bezelMid: RGB(0xD4A130),
                        bezelDark: RGB(0x5E3B08),
                        moatColor: RGB(0x162228),
                        coreWhite: RGB(0xFFFFFF),
                        plasmaBright: RGB(0xCCF9FF),
                        plasmaMid: RGB(0x64D4E8),
                        plasmaDeep: RGB(0x287E96),
                        glowOuter: RGB(0x98F0FF),
                        segments: 10,
                        innerDarkRingRatio: 0.40,
                        ringThicknessRatio: 0.27,
                        raisedCollar: true,
                        lockingLugs: false,
                        notchCount: 8,
                        horizontalFlare: false,
                        bronzeWarmth: true
                    )
                )
            }
        )
    }

    // MARK: - 10. Mark XXXIII Silver Centurion ("im-mark-33")

    private static func renderMark33() -> CGImage {
        drawSuitFolder(
            backColors: [RGB(0x9C1016), RGB(0x66060B), RGB(0x3A0205)],
            frontColors: [RGB(0xCE1820), RGB(0x8E0B12), RGB(0x4E0408)],
            backBrushAngle: -10,
            frontBrushAngle: 0,
            backBrushOpacity: 0.055,
            frontBrushOpacity: 0.055,
            seed: 3333,
            innerStripColors: [RGB(0x707E8E), RGB(0xD8E2EE), RGB(0xFFFFFF), RGB(0xD8E2EE), RGB(0x707E8E)],
            innerStripHeight: 30,
            innerGlow: RGB(0x54ECFF),
            frontRimAlpha: 0.58,
            frontBorderAlpha: 0.22,
            drawFrontOverlay: { ctx, _ in
                drawSpecularSweep(ctx, rect: frontRect, centerX: 304, width: 165, tilt: 185, alpha: 0.16, tint: RGB(0xFFFFFF))

                // Dramatic razor-sharp gleaming SILVER angular V-chevron chest plates!
                let leftChevron = roundedPoly([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 248, y: 722),
                    CGPoint(x: 512, y: 246),
                    CGPoint(x: 512, y: 182),
                    CGPoint(x: 344, y: 312),
                    CGPoint(x: 68, y: 492),
                ], radius: 10)
                let rightChevron = roundedPoly(mirrorX([
                    CGPoint(x: 68, y: 722),
                    CGPoint(x: 248, y: 722),
                    CGPoint(x: 512, y: 246),
                    CGPoint(x: 512, y: 182),
                    CGPoint(x: 344, y: 312),
                    CGPoint(x: 68, y: 492),
                ]), radius: 10)

                drawArmorPlate(
                    ctx, path: leftChevron,
                    colors: [RGB(0xF8FBFF), RGB(0xC9D5E4), RGB(0x7B8A9C), RGB(0xB8C6D6)],
                    locations: [0.0, 0.42, 0.78, 1.0],
                    start: CGPoint(x: 130, y: 716), end: CGPoint(x: 470, y: 210),
                    brushAngle: -38, brushOpacity: 0.085, brushSeed: 3341,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.78), edgeShadow: RGB(0x1C222A, alpha: 0.80),
                    bevelWidth: 3.6, shadowBlur: 16, shadowOffsetY: -6
                )
                drawArmorPlate(
                    ctx, path: rightChevron,
                    colors: [RGB(0xF0F5FB), RGB(0xBFCBDA), RGB(0x6E7D90), RGB(0xAABBCD)],
                    locations: [0.0, 0.42, 0.78, 1.0],
                    start: CGPoint(x: 890, y: 716), end: CGPoint(x: 550, y: 210),
                    brushAngle: 38, brushOpacity: 0.085, brushSeed: 3351,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.72), edgeShadow: RGB(0x1C222A, alpha: 0.80),
                    bevelWidth: 3.6, shadowBlur: 16, shadowOffsetY: -6
                )

                // Razor-crisp metallic bevel specular highlights inside V-chevron wings
                drawPanelSeam(ctx, path: poly([
                    CGPoint(x: 148, y: 696),
                    CGPoint(x: 512, y: 230),
                    CGPoint(x: 876, y: 696),
                ], close: false), width: 3.2, grooveAlpha: 0.48, highlightAlpha: 0.72, highlightColor: RGB(0xFFFFFF))

                // Crimson upper center collar wedge peeking between silver chevron arms
                let collarWedge = roundedPoly([
                    CGPoint(x: 280, y: 722),
                    CGPoint(x: 744, y: 722),
                    CGPoint(x: 692, y: 616),
                    CGPoint(x: 332, y: 616),
                ], radius: 10)
                drawArmorPlate(
                    ctx, path: collarWedge,
                    colors: [RGB(0xE02228), RGB(0x9E0D14), RGB(0x580509)],
                    start: CGPoint(x: 512, y: 722), end: CGPoint(x: 512, y: 616),
                    brushAngle: 0, brushOpacity: 0.055, brushSeed: 3361,
                    edgeHighlight: RGB(0xFF9EA0, alpha: 0.44), edgeShadow: RGB(0x280204, alpha: 0.74),
                    bevelWidth: 3.2, shadowBlur: 12, shadowOffsetY: -5
                )

                // Sharp silver lower side-blade hip fins curving up the bottom corners
                let leftFin = roundedPoly([
                    CGPoint(x: 68, y: 318),
                    CGPoint(x: 186, y: 248),
                    CGPoint(x: 266, y: 142),
                    CGPoint(x: 68, y: 142),
                ], radius: 10)
                let rightFin = roundedPoly(mirrorX([
                    CGPoint(x: 68, y: 318),
                    CGPoint(x: 186, y: 248),
                    CGPoint(x: 266, y: 142),
                    CGPoint(x: 68, y: 142),
                ]), radius: 10)
                drawArmorPlate(
                    ctx, path: leftFin,
                    colors: [RGB(0xEFF4FA), RGB(0xB4C2D2), RGB(0x637182)],
                    start: CGPoint(x: 100, y: 300), end: CGPoint(x: 230, y: 148),
                    brushAngle: -32, brushOpacity: 0.085, brushSeed: 3371,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.65), edgeShadow: RGB(0x1C222A, alpha: 0.76),
                    bevelWidth: 3.2, shadowBlur: 10, shadowOffsetY: -4
                )
                drawArmorPlate(
                    ctx, path: rightFin,
                    colors: [RGB(0xE8EEF5), RGB(0xA9B7C8), RGB(0x5B697A)],
                    start: CGPoint(x: 920, y: 300), end: CGPoint(x: 790, y: 148),
                    brushAngle: 32, brushOpacity: 0.085, brushSeed: 3381,
                    edgeHighlight: RGB(0xFFFFFF, alpha: 0.58), edgeShadow: RGB(0x1C222A, alpha: 0.76),
                    bevelWidth: 3.2, shadowBlur: 10, shadowOffsetY: -4
                )

                // Crisp central crimson spine seam beneath chevron point
                drawPanelSeam(ctx, path: poly([CGPoint(x: 512, y: 182), CGPoint(x: 512, y: 148)], close: false), width: 3.0, grooveAlpha: 0.65, highlightAlpha: 0.35, highlightColor: RGB(0xFFFFFF))
                drawPanelSeam(ctx, path: poly([CGPoint(x: 312, y: 196), CGPoint(x: 512, y: 158), CGPoint(x: 712, y: 196)], close: false), width: 3.0, grooveAlpha: 0.60, highlightAlpha: 0.30, highlightColor: RGB(0xFF9EA0))

                // Sharp angular Silver Centurion triangular bright electric-cyan reactor!
                drawTriangularArcReactor(
                    ctx,
                    center: CGPoint(x: 512, y: 472),
                    topWidth: 282,
                    height: 264,
                    bezelColors: [RGB(0xFFFFFF), RGB(0xC2D0E0), RGB(0x5E6C7C)],
                    accentColor: RGB(0xE6F7FF),
                    plasmaBright: RGB(0x7DF8FF),
                    plasmaMid: RGB(0x0E96EE),
                    plasmaDeep: RGB(0x053C70),
                    sharpCenturion: true
                )
            }
        )
    }
}
