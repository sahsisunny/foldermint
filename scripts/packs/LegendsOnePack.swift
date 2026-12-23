import AppKit
import CoreGraphics
import Foundation

enum LegendsOnePack {
    private static let packID = "pack-legends-one"
    private static let categoryName = "Marvel Vol. 1"

    private struct IconDef {
        let id: String
        let name: String
        let render: () -> CGImage
    }

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let defs: [IconDef] = [
            IconDef(id: "legend-crimson-armor", name: "Iron Man", render: renderCrimsonArmor),
            IconDef(id: "legend-valor-star", name: "Captain America", render: renderValorStar),
            IconDef(id: "legend-storm-hammer", name: "Thor", render: renderStormHammer),
            IconDef(id: "legend-gamma-smash", name: "Hulk", render: renderGammaTitan),
            IconDef(id: "legend-widow-sting", name: "Black Widow", render: renderShadowSting),
            IconDef(id: "legend-archer-mark", name: "Hawkeye", render: renderPrecisionArrow),
            IconDef(id: "legend-scarlet-web", name: "Spider-Man", render: renderCrimsonWeb),
            IconDef(id: "legend-panther-claws", name: "Black Panther", render: renderObsidianClaw),
            IconDef(id: "legend-arcane-ring", name: "Doctor Strange", render: renderMysticPortal),
            IconDef(id: "legend-cosmic-burst", name: "Captain Marvel", render: renderCosmicStar),
        ]

        let iconDir = resourcesDir.appendingPathComponent("IconPacks/LegendsOne")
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
                imagePath: "IconPacks/LegendsOne/\(def.id).png",
                isPaid: true
            ))
            rendered.append((def.id, image))
            byID[def.id] = image
        }

        let coverImages = [
            byID["legend-valor-star"],
            byID["legend-arcane-ring"],
            byID["legend-crimson-armor"],
        ].compactMap { $0 }

        let cover = renderLegendsCover(images: coverImages)
        try savePNG(cover, to: coversDir.appendingPathComponent("legends-one-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: categoryName,
            description: "Ten iconic hero folders including Iron Man, Captain America, Thor, Hulk, Spider-Man, Black Panther, and more.",
            coverImagePath: "IconPacks/Covers/legends-one-cover.png",
            isPaid: true,
            sortOrder: 29
        )

        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Shared Geometry & Utility Helpers

    private static let center = CGPoint(x: 512, y: 432)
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

    private static func nextRandom(_ state: inout UInt64) -> CGFloat {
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

    private static func regularPolygonPath(center: CGPoint, radius: CGFloat, sides: Int, rotation: CGFloat = 0) -> CGPath {
        var pts: [CGPoint] = []
        for i in 0..<sides {
            let a = rotation + (CGFloat(i) / CGFloat(sides)) * (.pi * 2)
            pts.append(CGPoint(x: center.x + cos(a) * radius, y: center.y + sin(a) * radius))
        }
        return polygonPath(pts)
    }

    private static func drawBrushedMetal(
        _ ctx: CGContext,
        rect: CGRect,
        opacity: CGFloat = 0.08,
        seed: UInt64 = 17,
        horizontal: Bool = true,
        streaks: Int = 220
    ) {
        ctx.saveGState()
        var s = seed &+ 0xA5A5A5A55A5A5A5A
        for _ in 0..<streaks {
            let bright = nextRandom(&s) > 0.48
            let alpha = opacity * (0.25 + nextRandom(&s) * 0.9)
            let w = 0.6 + nextRandom(&s) * 1.8
            ctx.setStrokeColor(RGB(bright ? 0xFFFFFF : 0x000000, alpha: alpha).cg)
            ctx.setLineWidth(w)
            if horizontal {
                let y = rect.minY + nextRandom(&s) * rect.height
                let len = rect.width * (0.28 + nextRandom(&s) * 0.85)
                let x0 = rect.minX - len * 0.15 + nextRandom(&s) * rect.width * 0.65
                ctx.move(to: CGPoint(x: x0, y: y))
                ctx.addLine(to: CGPoint(x: x0 + len, y: y))
            } else {
                let x = rect.minX + nextRandom(&s) * rect.width
                let len = rect.height * (0.28 + nextRandom(&s) * 0.85)
                let y0 = rect.minY - len * 0.15 + nextRandom(&s) * rect.height * 0.65
                ctx.move(to: CGPoint(x: x, y: y0))
                ctx.addLine(to: CGPoint(x: x, y: y0 + len))
            }
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawRadialLatheBrushing(
        _ ctx: CGContext,
        center: CGPoint,
        innerRadius: CGFloat,
        outerRadius: CGFloat,
        opacity: CGFloat = 0.11,
        rings: Int = 46,
        seed: UInt64 = 91
    ) {
        ctx.saveGState()
        var s = seed &+ 0x517CC1B727220A95
        let step = (outerRadius - innerRadius) / CGFloat(max(1, rings))
        for i in 0..<rings {
            let r = innerRadius + (CGFloat(i) + 0.5) * step
            let bright = nextRandom(&s) > 0.45
            let alpha = opacity * (0.22 + nextRandom(&s) * 0.78)
            ctx.setStrokeColor(RGB(bright ? 0xFFFFFF : 0x000000, alpha: alpha).cg)
            ctx.setLineWidth(0.7 + nextRandom(&s) * 1.4)
            ctx.addPath(circlePath(center: center, radius: r))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawHexRivet(_ ctx: CGContext, center: CGPoint, radius: CGFloat, tint: RGB = RGB(0x8894A6)) {
        let well = circlePath(center: center, radius: radius * 1.24)
        ctx.saveGState()
        ctx.addPath(well)
        ctx.setFillColor(RGB(0x000000, alpha: 0.46).cg)
        ctx.fillPath()
        ctx.restoreGState()

        let head = regularPolygonPath(center: center, radius: radius, sides: 6, rotation: .pi / 6)
        ctx.saveGState()
        ctx.addPath(head)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [
                tint.blended(with: RGB(0xFFFFFF), amount: 0.42),
                tint,
                tint.blended(with: RGB(0x000000), amount: 0.55),
            ],
            start: CGPoint(x: center.x - radius, y: center.y + radius),
            end: CGPoint(x: center.x + radius, y: center.y - radius)
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(head)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.28).cg)
        ctx.setLineWidth(1.2)
        ctx.strokePath()
        ctx.addPath(regularPolygonPath(center: center, radius: radius * 0.46, sides: 6, rotation: .pi / 6))
        ctx.setFillColor(RGB(0x000000, alpha: 0.42).cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawKineticWeave(_ ctx: CGContext, rect: CGRect, spacing: CGFloat = 22, opacity: CGFloat = 0.22) {
        ctx.saveGState()
        let half = spacing * 0.5
        var row = 0
        var y = rect.minY - spacing
        while y < rect.maxY + spacing {
            let offsetX: CGFloat = row % 2 == 0 ? 0 : half
            var x = rect.minX - spacing + offsetX
            while x < rect.maxX + spacing {
                let d = polygonPath([
                    CGPoint(x: x, y: y + half * 0.85),
                    CGPoint(x: x + half * 0.82, y: y),
                    CGPoint(x: x, y: y - half * 0.85),
                    CGPoint(x: x - half * 0.82, y: y),
                ])
                ctx.addPath(d)
                ctx.setFillColor(RGB(row % 3 == 0 ? 0x3D3752 : 0x05040A, alpha: opacity * (row % 3 == 0 ? 0.34 : 0.42)).cg)
                ctx.fillPath()

                ctx.addPath(d)
                ctx.setStrokeColor(RGB(0xB8A6E8, alpha: opacity * 0.16).cg)
                ctx.setLineWidth(0.9)
                ctx.strokePath()
                x += spacing
            }
            y += spacing * 0.78
            row += 1
        }
        ctx.restoreGState()
    }

    private static func drawCornerBracket(
        _ ctx: CGContext,
        corner: CGPoint,
        dirX: CGFloat,
        dirY: CGFloat,
        length: CGFloat = 34,
        color: RGB,
        lineWidth: CGFloat = 3.0
    ) {
        ctx.saveGState()
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(lineWidth)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.move(to: CGPoint(x: corner.x, y: corner.y + dirY * length))
        ctx.addLine(to: corner)
        ctx.addLine(to: CGPoint(x: corner.x + dirX * length, y: corner.y))
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawSparkle(
        _ ctx: CGContext,
        center: CGPoint,
        radius: CGFloat,
        color: RGB,
        rotation: CGFloat = 0
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: rotation)
        let inner = radius * 0.22
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 0, y: radius))
        p.addQuadCurve(to: CGPoint(x: radius, y: 0), control: CGPoint(x: inner, y: inner))
        p.addQuadCurve(to: CGPoint(x: 0, y: -radius), control: CGPoint(x: inner, y: -inner))
        p.addQuadCurve(to: CGPoint(x: -radius, y: 0), control: CGPoint(x: -inner, y: -inner))
        p.addQuadCurve(to: CGPoint(x: 0, y: radius), control: CGPoint(x: -inner, y: inner))
        p.closeSubpath()
        ctx.addPath(p)
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func makeLegendFolder(
        backTop: RGB,
        backBottom: RGB,
        frontTop: RGB,
        frontBottom: RGB,
        frontStart: CGPoint = CGPoint(x: 240, y: folderFrontTop),
        frontEnd: CGPoint = CGPoint(x: 780, y: folderBottom),
        insertTop: RGB? = nil,
        insertBottom: RGB? = nil,
        insertGlow: RGB? = nil,
        backRimAlpha: CGFloat = 0.26,
        frontTopHighlightAlpha: CGFloat = 0.42,
        frontBorderAlpha: CGFloat = 0.16,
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
        drawBackLipRim(ctx, path: back, alpha: backRimAlpha)

        // Optional peeking inner metallic/energy plate
        if let iTop = insertTop, let iBottom = insertBottom {
            let sheetRect = CGRect(x: 120, y: folderFrontTop - 78, width: 784, height: 120)
            let sheetPath = CGPath(roundedRect: sheetRect, cornerWidth: 26, cornerHeight: 26, transform: nil)

            ctx.saveGState()
            if let glow = insertGlow {
                ctx.setShadow(offset: CGSize(width: 0, height: 8), blur: 24, color: glow.alpha(0.62).cg)
            } else {
                ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 10, color: RGB(0x000000, alpha: 0.36).cg)
            }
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
                start: CGPoint(x: sheetRect.midX, y: sheetRect.maxY),
                end: CGPoint(x: sheetRect.midX, y: sheetRect.minY)
            )
            decorateInsert?(ctx, sheetRect)
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(sheetPath)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.25).cg)
            ctx.setLineWidth(1.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Front drop shadow & base plate
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(ctx, colors: [frontTop, frontBottom], start: frontStart, end: frontEnd)
        decorateFront(ctx)
        ctx.restoreGState()

        drawFrontLipHighlights(
            ctx,
            path: front,
            topHighlightAlpha: frontTopHighlightAlpha,
            borderAlpha: frontBorderAlpha
        )
        return ctx.makeImage()!
    }

    // MARK: - 1. Crimson Armor

    private static func renderCrimsonArmor() -> CGImage {
        makeLegendFolder(
            backTop: RGB(0x6D121D),
            backBottom: RGB(0x2A060B),
            frontTop: RGB(0xC2202E),
            frontBottom: RGB(0x630912),
            insertTop: RGB(0xF5D073),
            insertBottom: RGB(0x9C6815),
            insertGlow: RGB(0x38E5FF),
            backRimAlpha: 0.30,
            frontTopHighlightAlpha: 0.44,
            frontBorderAlpha: 0.22,
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullFolderRect, opacity: 0.08, seed: 101, horizontal: true, streaks: 240)
                addSubtleNoise(ctx, rect: fullFolderRect, opacity: 0.04, seed: 102)
            },
            decorateInsert: { ctx, sheetRect in
                drawBrushedMetal(ctx, rect: sheetRect, opacity: 0.12, seed: 103, horizontal: true, streaks: 90)
                ctx.saveGState()
                ctx.addRect(CGRect(x: sheetRect.minX + 180, y: sheetRect.maxY - 6, width: sheetRect.width - 360, height: 6))
                ctx.setFillColor(RGB(0x7BF6FF, alpha: 0.85).cg)
                ctx.fillPath()
                ctx.restoreGState()
            },
            decorateFront: { ctx in
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.09, seed: 104, horizontal: true, streaks: 320)

                // Soft ice-cyan ambient bounce blooming from center core onto crimson plate
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x26E7FF, alpha: 0.34), RGB(0x0088C8, alpha: 0.12), RGB(0x0088C8, alpha: 0.0)],
                    center: center,
                    radius: 360
                )
                ctx.restoreGState()

                // Upper armor sheen sweep
                ctx.saveGState()
                ctx.addPath(polygonPath([
                    CGPoint(x: folderLeft, y: folderFrontTop),
                    CGPoint(x: folderRight, y: folderFrontTop),
                    CGPoint(x: folderRight, y: 584),
                    CGPoint(x: folderLeft, y: 520),
                ]))
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.16), RGB(0xFFFFFF, alpha: 0.0)],
                    start: CGPoint(x: 340, y: folderFrontTop),
                    end: CGPoint(x: 560, y: 520)
                )
                ctx.restoreGState()

                // Center machined panel seam arcs & horizontal rib grooves
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x2A0307, alpha: 0.58).cg)
                ctx.setLineWidth(4.0)
                ctx.move(to: CGPoint(x: folderLeft + 24, y: 432))
                ctx.addLine(to: CGPoint(x: center.x - 190, y: 432))
                ctx.move(to: CGPoint(x: center.x + 190, y: 432))
                ctx.addLine(to: CGPoint(x: folderRight - 24, y: 432))
                ctx.strokePath()
                ctx.setStrokeColor(RGB(0xFF9EA6, alpha: 0.22).cg)
                ctx.setLineWidth(1.5)
                ctx.move(to: CGPoint(x: folderLeft + 24, y: 435))
                ctx.addLine(to: CGPoint(x: center.x - 190, y: 435))
                ctx.move(to: CGPoint(x: center.x + 190, y: 435))
                ctx.addLine(to: CGPoint(x: folderRight - 24, y: 435))
                ctx.strokePath()
                ctx.restoreGState()

                // Symmetric gold angled cheek armor plates
                let leftCheekPoints: [CGPoint] = [
                    CGPoint(x: folderLeft - 8, y: 660),
                    CGPoint(x: 254, y: 604),
                    CGPoint(x: 312, y: 454),
                    CGPoint(x: 270, y: 266),
                    CGPoint(x: 162, y: 196),
                    CGPoint(x: folderLeft - 8, y: 224),
                ]
                let rightCheekPoints: [CGPoint] = leftCheekPoints.map { CGPoint(x: 1024 - $0.x, y: $0.y) }

                for (idx, pts) in [leftCheekPoints, rightCheekPoints].enumerated() {
                    let plate = roundedPolygonPath(pts, radius: 14)

                    // Recessed panel drop shadow
                    ctx.saveGState()
                    ctx.setShadow(
                        offset: CGSize(width: idx == 0 ? 10 : -10, height: -8),
                        blur: 18,
                        color: RGB(0x160205, alpha: 0.62).cg
                    )
                    ctx.addPath(plate)
                    ctx.setFillColor(RGB(0xC99228).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    // Brushed gold gradient
                    ctx.saveGState()
                    ctx.addPath(plate)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0xFAE08D), RGB(0xD89B2D), RGB(0x8E5E0E), RGB(0xB87E1C)],
                        locations: [0.0, 0.36, 0.78, 1.0],
                        start: CGPoint(x: idx == 0 ? folderLeft : folderRight, y: 650),
                        end: CGPoint(x: idx == 0 ? 310 : 714, y: 210)
                    )
                    drawBrushedMetal(ctx, rect: frontRect, opacity: 0.11, seed: UInt64(110 + idx), horizontal: false, streaks: 90)
                    // Cyan edge reflection facing the energy core
                    drawRadialGradient(
                        ctx,
                        colors: [RGB(0x52F0FF, alpha: 0.28), RGB(0x52F0FF, alpha: 0.0)],
                        center: center,
                        radius: 265
                    )
                    ctx.restoreGState()

                    // Beveled metallic gold border
                    ctx.saveGState()
                    ctx.addPath(plate)
                    ctx.setStrokeColor(RGB(0xFFF0B8, alpha: 0.52).cg)
                    ctx.setLineWidth(3.0)
                    ctx.strokePath()
                    ctx.restoreGState()

                    // Carved angled accent stripe inside cheek plate
                    let insetPts: [CGPoint] = idx == 0 ? [
                        CGPoint(x: 132, y: 586),
                        CGPoint(x: 222, y: 552),
                        CGPoint(x: 268, y: 452),
                        CGPoint(x: 232, y: 312),
                    ] : [
                        CGPoint(x: 1024 - 132, y: 586),
                        CGPoint(x: 1024 - 222, y: 552),
                        CGPoint(x: 1024 - 268, y: 452),
                        CGPoint(x: 1024 - 232, y: 312),
                    ]
                    ctx.saveGState()
                    ctx.addPath(polygonPath(insetPts, close: false))
                    ctx.setStrokeColor(RGB(0x5C3A06, alpha: 0.55).cg)
                    ctx.setLineWidth(5.0)
                    ctx.setLineJoin(.round)
                    ctx.setLineCap(.round)
                    ctx.strokePath()
                    ctx.restoreGState()

                    drawHexRivet(
                        ctx,
                        center: CGPoint(x: idx == 0 ? 154 : 1024 - 154, y: 616),
                        radius: 10,
                        tint: RGB(0xE8BA54)
                    )
                    drawHexRivet(
                        ctx,
                        center: CGPoint(x: idx == 0 ? 154 : 1024 - 154, y: 262),
                        radius: 10,
                        tint: RGB(0xE8BA54)
                    )
                }

                // Gold top brow bar & bottom chin bar
                let brow = roundedPolygonPath([
                    CGPoint(x: 344, y: folderFrontTop - 22),
                    CGPoint(x: 680, y: folderFrontTop - 22),
                    CGPoint(x: 644, y: folderFrontTop - 52),
                    CGPoint(x: 380, y: folderFrontTop - 52),
                ], radius: 8)
                ctx.saveGState()
                ctx.addPath(brow)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFE799), RGB(0xBA7E1A)],
                    start: CGPoint(x: 512, y: folderFrontTop - 22),
                    end: CGPoint(x: 512, y: folderFrontTop - 52)
                )
                ctx.restoreGState()

                let chin = roundedPolygonPath([
                    CGPoint(x: 394, y: folderBottom + 50),
                    CGPoint(x: 630, y: folderBottom + 50),
                    CGPoint(x: 662, y: folderBottom + 20),
                    CGPoint(x: 362, y: folderBottom + 20),
                ], radius: 8)
                ctx.saveGState()
                ctx.addPath(chin)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xD1972C), RGB(0x7D4F0A)],
                    start: CGPoint(x: 512, y: folderBottom + 50),
                    end: CGPoint(x: 512, y: folderBottom + 20)
                )
                ctx.restoreGState()

                // Recessed circular energy core housing
                let outerHousingR: CGFloat = 178
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 20, color: RGB(0x000000, alpha: 0.65).cg)
                ctx.addPath(circlePath(center: center, radius: outerHousingR))
                ctx.setFillColor(RGB(0x2B3038).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Machined gunmetal outer bezel
                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: outerHousingR))
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x788496), RGB(0x2E343E), RGB(0x161A20), RGB(0x525D6D)],
                    locations: [0.0, 0.35, 0.72, 1.0],
                    start: CGPoint(x: center.x - outerHousingR, y: center.y + outerHousingR),
                    end: CGPoint(x: center.x + outerHousingR, y: center.y - outerHousingR)
                )
                drawRadialLatheBrushing(ctx, center: center, innerRadius: 146, outerRadius: outerHousingR, opacity: 0.14, rings: 18, seed: 121)
                ctx.restoreGState()

                // Gold precision trim ring inside bezel
                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: 158))
                ctx.setStrokeColor(RGB(0xE8B952, alpha: 0.85).cg)
                ctx.setLineWidth(5.5)
                ctx.strokePath()
                ctx.restoreGState()

                // Deep recessed reactor well
                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: 150))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x0A3548), RGB(0x061A24), RGB(0x030B10)],
                    center: center,
                    radius: 154
                )
                ctx.restoreGState()

                // Volumetric ice-cyan reactor glow
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [
                        RGB(0xFFFFFF, alpha: 0.96),
                        RGB(0x88F8FF, alpha: 0.88),
                        RGB(0x00C6F0, alpha: 0.50),
                        RGB(0x0072B8, alpha: 0.0),
                    ],
                    center: center,
                    radius: 168
                )
                ctx.restoreGState()

                // 10 segmented luminous ice-cyan energy arcs
                let segCount = 10
                let step = (CGFloat.pi * 2) / CGFloat(segCount)
                let gap: CGFloat = 0.085
                for i in 0..<segCount {
                    let a0 = CGFloat(i) * step + gap
                    let a1 = CGFloat(i + 1) * step - gap
                    let seg = sectorArcPath(center: center, outerRadius: 138, innerRadius: 94, startAngle: a0, endAngle: a1)
                    ctx.saveGState()
                    ctx.setShadow(offset: .zero, blur: 16, color: RGB(0x36EEFF, alpha: 0.92).cg)
                    ctx.addPath(seg)
                    ctx.setFillColor(RGB(0x9DF7FF).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(seg)
                    ctx.clip()
                    drawRadialGradient(
                        ctx,
                        colors: [RGB(0xFFFFFF), RGB(0x74F2FF), RGB(0x00B4E6)],
                        center: center,
                        radius: 140
                    )
                    ctx.restoreGState()

                    // Dark machined metallic strut divider highlight
                    let strutA = CGFloat(i) * step
                    ctx.saveGState()
                    ctx.move(to: CGPoint(x: center.x + cos(strutA) * 90, y: center.y + sin(strutA) * 90))
                    ctx.addLine(to: CGPoint(x: center.x + cos(strutA) * 144, y: center.y + sin(strutA) * 144))
                    ctx.setStrokeColor(RGB(0x16242E, alpha: 0.92).cg)
                    ctx.setLineWidth(7.5)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Inner dark machined separator ring
                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: 84))
                ctx.setStrokeColor(RGB(0x14222B).cg)
                ctx.setLineWidth(11.0)
                ctx.strokePath()
                ctx.addPath(circlePath(center: center, radius: 84))
                ctx.setStrokeColor(RGB(0x9DF8FF, alpha: 0.55).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()

                // Bright blazing core aperture
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 24, color: RGB(0x70F8FF, alpha: 0.95).cg)
                ctx.addPath(circlePath(center: center, radius: 66))
                ctx.setFillColor(RGB(0xE8FFFF).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: 66))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xCEFEFF), RGB(0x4EE8FF), RGB(0x00A6DC)],
                    center: center,
                    radius: 68
                )
                ctx.restoreGState()

                // Inner hexagonal containment wireframe inside glowing core
                ctx.saveGState()
                ctx.addPath(regularPolygonPath(center: center, radius: 44, sides: 6, rotation: .pi / 6))
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.72).cg)
                ctx.setLineWidth(2.2)
                ctx.strokePath()
                ctx.addPath(circlePath(center: center, radius: 22))
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.85).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()

                // Subtle specular glass glint across upper-left of core
                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: 146))
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.30), RGB(0xFFFFFF, alpha: 0.0)],
                    start: CGPoint(x: center.x - 105, y: center.y + 130),
                    end: CGPoint(x: center.x + 15, y: center.y - 10)
                )
                ctx.restoreGState()

                addSubtleNoise(ctx, rect: frontRect, opacity: 0.035, seed: 129)
            }
        )
    }

    // MARK: - 2. Valor Star

    private static func renderValorStar() -> CGImage {
        makeLegendFolder(
            backTop: RGB(0x1C396B),
            backBottom: RGB(0x0B1732),
            frontTop: RGB(0x214582),
            frontBottom: RGB(0x0C1E42),
            insertTop: RGB(0xE8EEF6),
            insertBottom: RGB(0x94A4BA),
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.48,
            frontBorderAlpha: 0.20,
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullFolderRect, opacity: 0.09, seed: 201, horizontal: true, streaks: 220)
            },
            decorateInsert: { ctx, sheetRect in
                drawBrushedMetal(ctx, rect: sheetRect, opacity: 0.12, seed: 202, horizontal: false, streaks: 120)
                ctx.saveGState()
                ctx.addRect(CGRect(x: sheetRect.minX, y: sheetRect.maxY - 12, width: sheetRect.width, height: 12))
                ctx.setFillColor(RGB(0xCC1B2B, alpha: 0.88).cg)
                ctx.fillPath()
                ctx.restoreGState()
            },
            decorateFront: { ctx in
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.09, seed: 203, horizontal: true, streaks: 320)

                // Soft navy studio light blooming behind shield
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x4E82D6, alpha: 0.36), RGB(0x1B3E78, alpha: 0.0)],
                    center: CGPoint(x: center.x - 40, y: center.y + 70),
                    radius: 420
                )
                ctx.restoreGState()

                // Recessed corner bolts
                let boltOffsets: [CGPoint] = [
                    CGPoint(x: folderLeft + 46, y: folderFrontTop - 46),
                    CGPoint(x: folderRight - 46, y: folderFrontTop - 46),
                    CGPoint(x: folderLeft + 46, y: folderBottom + 46),
                    CGPoint(x: folderRight - 46, y: folderBottom + 46),
                ]
                for pt in boltOffsets {
                    drawHexRivet(ctx, center: pt, radius: 11, tint: RGB(0xBCC9DC))
                }

                // Concentric metallic shield dome
                let outerR: CGFloat = 226

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 34, color: RGB(0x020612, alpha: 0.65).cg)
                ctx.addPath(circlePath(center: center, radius: outerR))
                ctx.setFillColor(RGB(0x8D111E).cg)
                ctx.fillPath()
                ctx.restoreGState()

                let rings: [(outer: CGFloat, inner: CGFloat, c1: RGB, c2: RGB, c3: RGB)] = [
                    (226, 178, RGB(0xEB2D3A), RGB(0xA61322), RGB(0x5B0711)),
                    (178, 132, RGB(0xF8FBFF), RGB(0xBFCAD8), RGB(0x6D798C)),
                    (132, 86, RGB(0xE82836), RGB(0x9E101F), RGB(0x58060F)),
                ]

                for (idx, ring) in rings.enumerated() {
                    let rp = ringPath(center: center, outerRadius: ring.outer, innerRadius: ring.inner)
                    ctx.saveGState()
                    ctx.addPath(rp)
                    ctx.clip(using: .evenOdd)
                    drawLinearGradient(
                        ctx,
                        colors: [ring.c1, ring.c2, ring.c3, ring.c2.blended(with: ring.c1, amount: 0.35)],
                        locations: [0.0, 0.38, 0.78, 1.0],
                        start: CGPoint(x: center.x - ring.outer, y: center.y + ring.outer),
                        end: CGPoint(x: center.x + ring.outer, y: center.y - ring.outer)
                    )
                    drawRadialLatheBrushing(
                        ctx,
                        center: center,
                        innerRadius: ring.inner,
                        outerRadius: ring.outer,
                        opacity: 0.13,
                        rings: 22,
                        seed: UInt64(220 + idx * 11)
                    )
                    ctx.restoreGState()

                    // Crisp dark machined seam groove
                    ctx.saveGState()
                    ctx.addPath(circlePath(center: center, radius: ring.outer))
                    ctx.setStrokeColor(RGB(0x000000, alpha: idx == 0 ? 0.45 : 0.38).cg)
                    ctx.setLineWidth(idx == 0 ? 3.5 : 2.5)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Inner royal cobalt disc
                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: 86))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x2D5DB8), RGB(0x163270), RGB(0x0B1940)],
                    center: CGPoint(x: center.x - 18, y: center.y + 22),
                    radius: 108
                )
                drawRadialLatheBrushing(ctx, center: center, innerRadius: 12, outerRadius: 84, opacity: 0.10, rings: 18, seed: 251)
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: 86))
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.34).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()

                // Faceted 3D silver center star (built on drawStarPath)
                let starOuter: CGFloat = 78
                let starInner: CGFloat = 31
                let starPath = drawStarPath(center: center, outerRadius: starOuter, innerRadius: starInner, points: 5)

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x02081B, alpha: 0.65).cg)
                ctx.addPath(starPath)
                ctx.setFillColor(RGB(0xDCE4F0).cg)
                ctx.fillPath()
                ctx.restoreGState()

                let facetColors: [RGB] = [
                    RGB(0xFFFFFF), RGB(0xC2CDD9),
                    RGB(0xF0F5FC), RGB(0x8895A8),
                    RGB(0xBCC8D6), RGB(0x667387),
                    RGB(0xE8EEF6), RGB(0x788598),
                    RGB(0xFFFFFF), RGB(0x9BA8BC),
                ]
                let step = CGFloat.pi / 5.0
                let startAngle = CGFloat.pi / 2.0
                for i in 0..<10 {
                    let a0 = startAngle + CGFloat(i) * step
                    let a1 = startAngle + CGFloat(i + 1) * step
                    let r0 = i % 2 == 0 ? starOuter : starInner
                    let r1 = (i + 1) % 2 == 0 ? starOuter : starInner
                    let p0 = CGPoint(x: center.x + cos(a0) * r0, y: center.y + sin(a0) * r0)
                    let p1 = CGPoint(x: center.x + cos(a1) * r1, y: center.y + sin(a1) * r1)
                    let facet = polygonPath([center, p0, p1])

                    ctx.saveGState()
                    ctx.addPath(facet)
                    ctx.setFillColor(facetColors[i].cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Crisp ridge edges radiating from star apex
                ctx.saveGState()
                ctx.addPath(starPath)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.55).cg)
                ctx.setLineWidth(1.2)
                ctx.strokePath()
                ctx.restoreGState()

                // Curved dome specular gloss sweep across shield upper-left
                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: outerR - 2))
                ctx.clip()
                let gloss = polygonPath([
                    CGPoint(x: center.x - 240, y: center.y + 40),
                    CGPoint(x: center.x - 40, y: center.y + 240),
                    CGPoint(x: center.x + 120, y: center.y + 240),
                    CGPoint(x: center.x - 240, y: center.y - 120),
                ])
                ctx.addPath(gloss)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.28), RGB(0xFFFFFF, alpha: 0.04), RGB(0xFFFFFF, alpha: 0.0)],
                    start: CGPoint(x: center.x - 160, y: center.y + 180),
                    end: CGPoint(x: center.x + 40, y: center.y - 20)
                )
                ctx.restoreGState()

                addSubtleNoise(ctx, rect: frontRect, opacity: 0.032, seed: 263)
            }
        )
    }

    // MARK: - 3. Storm Hammer

    private static func drawLightningBolt(
        _ ctx: CGContext,
        points: [CGPoint],
        coreWidth: CGFloat,
        glowColor: RGB = RGB(0x00A6FF),
        coreColor: RGB = RGB(0xECFDFF)
    ) {
        let p = polygonPath(points, close: false)

        // Wide blue halo
        ctx.saveGState()
        ctx.addPath(p)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setStrokeColor(glowColor.alpha(0.32).cg)
        ctx.setLineWidth(coreWidth * 5.2)
        ctx.strokePath()
        ctx.restoreGState()

        // Electric cyan glow
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 18, color: RGB(0x2BE4FF, alpha: 0.90).cg)
        ctx.addPath(p)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setStrokeColor(RGB(0x4EEAFF, alpha: 0.88).cg)
        ctx.setLineWidth(coreWidth * 2.1)
        ctx.strokePath()
        ctx.restoreGState()

        // Hot white-cyan core
        ctx.saveGState()
        ctx.addPath(p)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setStrokeColor(coreColor.cg)
        ctx.setLineWidth(coreWidth)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func renderStormHammer() -> CGImage {
        makeLegendFolder(
            backTop: RGB(0x2C3C52),
            backBottom: RGB(0x131A24),
            frontTop: RGB(0x364860),
            frontBottom: RGB(0x141C28),
            insertTop: RGB(0x7E96B0),
            insertBottom: RGB(0x36465A),
            insertGlow: RGB(0x3CE0FF),
            backRimAlpha: 0.30,
            frontTopHighlightAlpha: 0.44,
            frontBorderAlpha: 0.22,
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullFolderRect, opacity: 0.07, seed: 301, horizontal: false, streaks: 200)
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x48D8FF, alpha: 0.28), RGB(0x16385C, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 740),
                    radius: 360
                )
                ctx.restoreGState()
            },
            decorateInsert: { ctx, sheetRect in
                drawBrushedMetal(ctx, rect: sheetRect, opacity: 0.10, seed: 302, horizontal: true, streaks: 80)
                ctx.saveGState()
                ctx.addRect(CGRect(x: sheetRect.minX + 120, y: sheetRect.maxY - 5, width: sheetRect.width - 240, height: 5))
                ctx.setFillColor(RGB(0x7AEFFF, alpha: 0.80).cg)
                ctx.fillPath()
                ctx.restoreGState()
            },
            decorateFront: { ctx in
                // Layered storm cloud atmosphere
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x4FE6FF, alpha: 0.34), RGB(0x1A4B78, alpha: 0.14), RGB(0x0B111A, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 472),
                    radius: 360
                )
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x090D14, alpha: 0.42), RGB(0x090D14, alpha: 0.0)],
                    center: CGPoint(x: 200, y: 240),
                    radius: 340
                )
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x090D14, alpha: 0.42), RGB(0x090D14, alpha: 0.0)],
                    center: CGPoint(x: 840, y: 260),
                    radius: 340
                )
                ctx.restoreGState()

                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.06, seed: 303, horizontal: true, streaks: 200)

                // Etched tactical corner brackets
                drawCornerBracket(ctx, corner: CGPoint(x: folderLeft + 34, y: folderFrontTop - 34), dirX: 1, dirY: -1, length: 30, color: RGB(0x88DAFF, alpha: 0.28), lineWidth: 2.5)
                drawCornerBracket(ctx, corner: CGPoint(x: folderRight - 34, y: folderFrontTop - 34), dirX: -1, dirY: -1, length: 30, color: RGB(0x88DAFF, alpha: 0.28), lineWidth: 2.5)
                drawCornerBracket(ctx, corner: CGPoint(x: folderLeft + 34, y: folderBottom + 34), dirX: 1, dirY: 1, length: 30, color: RGB(0x88DAFF, alpha: 0.28), lineWidth: 2.5)
                drawCornerBracket(ctx, corner: CGPoint(x: folderRight - 34, y: folderBottom + 34), dirX: -1, dirY: 1, length: 30, color: RGB(0x88DAFF, alpha: 0.28), lineWidth: 2.5)

                // Background branching cyan electric lightning arcs
                drawLightningBolt(ctx, points: [
                    CGPoint(x: 150, y: 660),
                    CGPoint(x: 226, y: 598),
                    CGPoint(x: 202, y: 556),
                    CGPoint(x: 298, y: 510),
                    CGPoint(x: 342, y: 534),
                    CGPoint(x: 410, y: 500),
                ], coreWidth: 4.0)
                drawLightningBolt(ctx, points: [
                    CGPoint(x: 226, y: 598),
                    CGPoint(x: 296, y: 604),
                    CGPoint(x: 334, y: 648),
                ], coreWidth: 2.0)

                drawLightningBolt(ctx, points: [
                    CGPoint(x: 874, y: 644),
                    CGPoint(x: 786, y: 586),
                    CGPoint(x: 806, y: 540),
                    CGPoint(x: 718, y: 492),
                    CGPoint(x: 682, y: 518),
                    CGPoint(x: 618, y: 486),
                ], coreWidth: 4.2)
                drawLightningBolt(ctx, points: [
                    CGPoint(x: 786, y: 586),
                    CGPoint(x: 722, y: 608),
                    CGPoint(x: 690, y: 662),
                ], coreWidth: 2.2)

                drawLightningBolt(ctx, points: [
                    CGPoint(x: 184, y: 318),
                    CGPoint(x: 268, y: 356),
                    CGPoint(x: 256, y: 392),
                    CGPoint(x: 358, y: 422),
                    CGPoint(x: 418, y: 400),
                ], coreWidth: 3.0)
                drawLightningBolt(ctx, points: [
                    CGPoint(x: 842, y: 292),
                    CGPoint(x: 748, y: 340),
                    CGPoint(x: 734, y: 376),
                    CGPoint(x: 626, y: 414),
                ], coreWidth: 3.2)

                // Carved beveled steel hammer tilted slightly for heroic weight
                ctx.saveGState()
                ctx.translateBy(x: 512, y: 446)
                ctx.rotate(by: -0.22)

                // Leather-wrapped grip shadow & cylinder
                let gripRect = CGRect(x: -23, y: -214, width: 46, height: 196)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 6, height: -12), blur: 18, color: RGB(0x040810, alpha: 0.68).cg)
                ctx.addPath(CGPath(roundedRect: gripRect, cornerWidth: 10, cornerHeight: 10, transform: nil))
                ctx.setFillColor(RGB(0x523120).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(CGPath(roundedRect: gripRect, cornerWidth: 10, cornerHeight: 10, transform: nil))
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x8A5638), RGB(0x563220), RGB(0x28150C), RGB(0x472818)],
                    locations: [0.0, 0.32, 0.78, 1.0],
                    start: CGPoint(x: gripRect.minX, y: gripRect.midY),
                    end: CGPoint(x: gripRect.maxX, y: gripRect.midY)
                )

                // Diagonal leather wrap bands
                for i in 0..<7 {
                    let yBase = gripRect.minY + 12 + CGFloat(i) * 26
                    ctx.move(to: CGPoint(x: gripRect.minX - 6, y: yBase - 6))
                    ctx.addLine(to: CGPoint(x: gripRect.maxX + 6, y: yBase + 14))
                    ctx.setStrokeColor(RGB(0x180B06, alpha: 0.72).cg)
                    ctx.setLineWidth(5.0)
                    ctx.strokePath()

                    ctx.move(to: CGPoint(x: gripRect.minX - 6, y: yBase - 2))
                    ctx.addLine(to: CGPoint(x: gripRect.maxX + 6, y: yBase + 18))
                    ctx.setStrokeColor(RGB(0xBA825B, alpha: 0.38).cg)
                    ctx.setLineWidth(1.5)
                    ctx.strokePath()
                }
                ctx.restoreGState()

                // Steel bottom pommel cap & neck collar
                let pommel = CGPath(roundedRect: CGRect(x: -31, y: -232, width: 62, height: 24), cornerWidth: 8, cornerHeight: 8, transform: nil)
                ctx.saveGState()
                ctx.addPath(pommel)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xDCE6F2), RGB(0x7B8B9E), RGB(0x36414F)],
                    start: CGPoint(x: -31, y: -210),
                    end: CGPoint(x: 31, y: -230)
                )
                ctx.restoreGState()

                let collar = CGPath(roundedRect: CGRect(x: -34, y: -32, width: 68, height: 28), cornerWidth: 6, cornerHeight: 6, transform: nil)
                ctx.saveGState()
                ctx.addPath(collar)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xE8F1FA), RGB(0x8294A8), RGB(0x364252)],
                    start: CGPoint(x: -34, y: -4),
                    end: CGPoint(x: 34, y: -32)
                )
                ctx.restoreGState()

                // Top knob above hammer head
                let topCap = polygonPath([
                    CGPoint(x: -32, y: 152),
                    CGPoint(x: 32, y: 152),
                    CGPoint(x: 20, y: 170),
                    CGPoint(x: -20, y: 170),
                ])
                ctx.saveGState()
                ctx.addPath(topCap)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xEFF5FC), RGB(0x8B9CAE), RGB(0x414E5F)],
                    start: CGPoint(x: -28, y: 170),
                    end: CGPoint(x: 28, y: 152)
                )
                ctx.restoreGState()

                // Heavy chamfered steel hammer head
                let hw: CGFloat = 136
                let hh: CGFloat = 82
                let ch: CGFloat = 26
                let headCenterY: CGFloat = 72
                let outerHead = polygonPath([
                    CGPoint(x: -hw + ch, y: headCenterY + hh),
                    CGPoint(x: hw - ch, y: headCenterY + hh),
                    CGPoint(x: hw, y: headCenterY + hh - ch),
                    CGPoint(x: hw, y: headCenterY - hh + ch),
                    CGPoint(x: hw - ch, y: headCenterY - hh),
                    CGPoint(x: -hw + ch, y: headCenterY - hh),
                    CGPoint(x: -hw, y: headCenterY - hh + ch),
                    CGPoint(x: -hw, y: headCenterY + hh - ch),
                ])

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 8, height: -18), blur: 28, color: RGB(0x03070F, alpha: 0.72).cg)
                ctx.addPath(outerHead)
                ctx.setFillColor(RGB(0x8B9CAE).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(outerHead)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xEFF5FC), RGB(0x9BAAB9), RGB(0x526173), RGB(0x2D3847)],
                    locations: [0.0, 0.35, 0.72, 1.0],
                    start: CGPoint(x: -hw, y: headCenterY + hh),
                    end: CGPoint(x: hw, y: headCenterY - hh)
                )
                drawBrushedMetal(ctx, rect: CGRect(x: -hw, y: headCenterY - hh, width: hw * 2, height: hh * 2), opacity: 0.14, seed: 311, horizontal: true, streaks: 120)
                ctx.restoreGState()

                // Distinct beveled side faces for realistic 3D machining
                let innerW = hw - 26
                let innerH = hh - 24
                let innerHead = polygonPath([
                    CGPoint(x: -innerW + 14, y: headCenterY + innerH),
                    CGPoint(x: innerW - 14, y: headCenterY + innerH),
                    CGPoint(x: innerW, y: headCenterY + innerH - 14),
                    CGPoint(x: innerW, y: headCenterY - innerH + 14),
                    CGPoint(x: innerW - 14, y: headCenterY - innerH),
                    CGPoint(x: -innerW + 14, y: headCenterY - innerH),
                    CGPoint(x: -innerW, y: headCenterY - innerH + 14),
                    CGPoint(x: -innerW, y: headCenterY + innerH - 14),
                ])

                // Top bevel facet
                ctx.saveGState()
                ctx.addPath(polygonPath([
                    CGPoint(x: -hw + ch, y: headCenterY + hh),
                    CGPoint(x: hw - ch, y: headCenterY + hh),
                    CGPoint(x: innerW - 14, y: headCenterY + innerH),
                    CGPoint(x: -innerW + 14, y: headCenterY + innerH),
                ]))
                ctx.setFillColor(RGB(0xF5FAFF, alpha: 0.36).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Bottom bevel facet
                ctx.saveGState()
                ctx.addPath(polygonPath([
                    CGPoint(x: -innerW + 14, y: headCenterY - innerH),
                    CGPoint(x: innerW - 14, y: headCenterY - innerH),
                    CGPoint(x: hw - ch, y: headCenterY - hh),
                    CGPoint(x: -hw + ch, y: headCenterY - hh),
                ]))
                ctx.setFillColor(RGB(0x0E1520, alpha: 0.44).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Carved recessed main hammer face
                ctx.saveGState()
                ctx.addPath(innerHead)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xC2D0DE), RGB(0x768698), RGB(0x475566)],
                    start: CGPoint(x: -innerW, y: headCenterY + innerH),
                    end: CGPoint(x: innerW, y: headCenterY - innerH)
                )
                drawBrushedMetal(ctx, rect: CGRect(x: -innerW, y: headCenterY - innerH, width: innerW * 2, height: innerH * 2), opacity: 0.12, seed: 315, horizontal: true, streaks: 90)
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(innerHead)
                ctx.setStrokeColor(RGB(0x1C2532, alpha: 0.72).cg)
                ctx.setLineWidth(3.0)
                ctx.strokePath()
                ctx.restoreGState()

                // Geometric carved diamond/chevron crest engraved onto hammer face
                let engravedPts: [CGPoint] = [
                    CGPoint(x: 0, y: headCenterY + 34),
                    CGPoint(x: 56, y: headCenterY),
                    CGPoint(x: 0, y: headCenterY - 34),
                    CGPoint(x: -56, y: headCenterY),
                ]
                ctx.saveGState()
                ctx.addPath(polygonPath(engravedPts))
                ctx.setStrokeColor(RGB(0x212E3E, alpha: 0.72).cg)
                ctx.setLineWidth(3.5)
                ctx.strokePath()
                ctx.addPath(polygonPath([
                    CGPoint(x: -88, y: headCenterY + 14),
                    CGPoint(x: -66, y: headCenterY),
                    CGPoint(x: -88, y: headCenterY - 14),
                ], close: false))
                ctx.addPath(polygonPath([
                    CGPoint(x: 88, y: headCenterY + 14),
                    CGPoint(x: 66, y: headCenterY),
                    CGPoint(x: 88, y: headCenterY - 14),
                ], close: false))
                ctx.strokePath()

                // Subtle cyan energy glow lining the engraved diamond
                ctx.setShadow(offset: .zero, blur: 8, color: RGB(0x4EEAFF, alpha: 0.90).cg)
                ctx.addPath(polygonPath([
                    CGPoint(x: 0, y: headCenterY + 20),
                    CGPoint(x: 34, y: headCenterY),
                    CGPoint(x: 0, y: headCenterY - 20),
                    CGPoint(x: -34, y: headCenterY),
                ]))
                ctx.setStrokeColor(RGB(0x96F7FF, alpha: 0.85).cg)
                ctx.setLineWidth(2.6)
                ctx.strokePath()
                ctx.restoreGState()

                // Electric cyan rim bounce on hammer outer contour
                ctx.saveGState()
                ctx.addPath(outerHead)
                ctx.setStrokeColor(RGB(0xA6F7FF, alpha: 0.56).cg)
                ctx.setLineWidth(2.4)
                ctx.strokePath()
                ctx.restoreGState()

                // Foreground electric arc snapping across top corner of hammer head
                drawLightningBolt(ctx, points: [
                    CGPoint(x: -116, y: headCenterY + 86),
                    CGPoint(x: -74, y: headCenterY + 52),
                    CGPoint(x: -44, y: headCenterY + 72),
                    CGPoint(x: -12, y: headCenterY + 26),
                ], coreWidth: 2.2)

                drawLightningBolt(ctx, points: [
                    CGPoint(x: 128, y: headCenterY - 60),
                    CGPoint(x: 92, y: headCenterY - 30),
                    CGPoint(x: 108, y: headCenterY + 8),
                    CGPoint(x: 72, y: headCenterY + 42),
                ], coreWidth: 2.0)

                ctx.restoreGState()

                // Scattered tiny electric spark flecks
                var s: UInt64 = 381
                ctx.saveGState()
                for _ in 0..<24 {
                    let ang = nextRandom(&s) * .pi * 2
                    let dist = 120 + nextRandom(&s) * 240
                    let px = center.x + cos(ang) * dist
                    let py = center.y + 20 + sin(ang) * dist * 0.72
                    let rad = 1.6 + nextRandom(&s) * 3.0
                    ctx.addPath(circlePath(center: CGPoint(x: px, y: py), radius: rad))
                    ctx.setFillColor(RGB(nextRandom(&s) > 0.4 ? 0xCCF9FF : 0x45DEFF, alpha: 0.65 + nextRandom(&s) * 0.35).cg)
                    ctx.fillPath()
                }
                ctx.restoreGState()

                addSubtleNoise(ctx, rect: frontRect, opacity: 0.04, seed: 399)
            }
        )
    }

    // MARK: - 4. Gamma Titan

    private static func drawConcretePores(_ ctx: CGContext, rect: CGRect, seed: UInt64) {
        ctx.saveGState()
        var s = seed
        for _ in 0..<240 {
            let px = rect.minX + nextRandom(&s) * rect.width
            let py = rect.minY + nextRandom(&s) * rect.height
            let r = 1.5 + nextRandom(&s) * 6.5
            let dark = nextRandom(&s) > 0.36
            ctx.addPath(CGPath(ellipseIn: CGRect(x: px, y: py, width: r * 1.35, height: r), transform: nil))
            ctx.setFillColor(RGB(dark ? 0x0A0D0B : 0x8A948A, alpha: dark ? 0.28 : 0.14).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()
        addSubtleNoise(ctx, rect: rect, opacity: 0.12, seed: seed &+ 55, blend: .softLight)
    }

    private static func renderGammaTitan() -> CGImage {
        makeLegendFolder(
            backTop: RGB(0x2F3530),
            backBottom: RGB(0x161A17),
            frontTop: RGB(0x3B423D),
            frontBottom: RGB(0x1A1E1B),
            insertTop: RGB(0x4BFF62),
            insertBottom: RGB(0x0E5C1B),
            insertGlow: RGB(0x2DF246),
            backRimAlpha: 0.22,
            frontTopHighlightAlpha: 0.32,
            frontBorderAlpha: 0.14,
            decorateBack: { ctx in
                drawConcretePores(ctx, rect: fullFolderRect, seed: 401)
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x38FF52, alpha: 0.30), RGB(0x0D6E1C, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 740),
                    radius: 340
                )
                ctx.restoreGState()
            },
            decorateInsert: { ctx, sheetRect in
                addSubtleNoise(ctx, rect: sheetRect, opacity: 0.08, seed: 402)
            },
            decorateFront: { ctx in
                drawConcretePores(ctx, rect: frontRect, seed: 403)

                // Dark heavy concrete edge vignette
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x000000, alpha: 0.0), RGB(0x060A07, alpha: 0.56)],
                    center: center,
                    radius: 490
                )
                ctx.restoreGState()

                // Broad radioactive emerald atmospheric glow
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [
                        RGB(0x9DFF8A, alpha: 0.62),
                        RGB(0x1FE842, alpha: 0.36),
                        RGB(0x09731D, alpha: 0.10),
                        RGB(0x09731D, alpha: 0.0),
                    ],
                    center: center,
                    radius: 360
                )
                ctx.restoreGState()

                // Major radiating jagged fracture crack polylines
                let cracks: [([CGPoint], CGFloat)] = [
                    ([CGPoint(x: 512, y: 432), CGPoint(x: 472, y: 514), CGPoint(x: 492, y: 572), CGPoint(x: 438, y: 650), CGPoint(x: 416, y: 716)], 18),
                    ([CGPoint(x: 512, y: 432), CGPoint(x: 586, y: 496), CGPoint(x: 632, y: 556), CGPoint(x: 722, y: 616), CGPoint(x: 824, y: 688)], 20),
                    ([CGPoint(x: 512, y: 432), CGPoint(x: 612, y: 446), CGPoint(x: 688, y: 416), CGPoint(x: 786, y: 442), CGPoint(x: 916, y: 412)], 16),
                    ([CGPoint(x: 512, y: 432), CGPoint(x: 604, y: 362), CGPoint(x: 662, y: 314), CGPoint(x: 758, y: 244), CGPoint(x: 856, y: 174)], 18),
                    ([CGPoint(x: 512, y: 432), CGPoint(x: 536, y: 334), CGPoint(x: 504, y: 274), CGPoint(x: 544, y: 204), CGPoint(x: 526, y: 148)], 17),
                    ([CGPoint(x: 512, y: 432), CGPoint(x: 422, y: 364), CGPoint(x: 374, y: 308), CGPoint(x: 278, y: 248), CGPoint(x: 172, y: 186)], 19),
                    ([CGPoint(x: 512, y: 432), CGPoint(x: 406, y: 438), CGPoint(x: 334, y: 468), CGPoint(x: 224, y: 452), CGPoint(x: 108, y: 486)], 15),
                    ([CGPoint(x: 512, y: 432), CGPoint(x: 416, y: 508), CGPoint(x: 344, y: 560), CGPoint(x: 256, y: 614), CGPoint(x: 186, y: 686)], 17),
                ]

                let secondaryCracks: [[CGPoint]] = [
                    [CGPoint(x: 492, y: 572), CGPoint(x: 542, y: 626), CGPoint(x: 584, y: 684)],
                    [CGPoint(x: 632, y: 556), CGPoint(x: 668, y: 638), CGPoint(x: 656, y: 700)],
                    [CGPoint(x: 688, y: 416), CGPoint(x: 734, y: 356), CGPoint(x: 816, y: 326)],
                    [CGPoint(x: 662, y: 314), CGPoint(x: 604, y: 254), CGPoint(x: 644, y: 196)],
                    [CGPoint(x: 374, y: 308), CGPoint(x: 408, y: 222), CGPoint(x: 378, y: 162)],
                    [CGPoint(x: 334, y: 468), CGPoint(x: 294, y: 386), CGPoint(x: 222, y: 354)],
                    [CGPoint(x: 344, y: 560), CGPoint(x: 316, y: 642), CGPoint(x: 282, y: 696)],
                    [CGPoint(x: 422, y: 364), CGPoint(x: 356, y: 352), CGPoint(x: 274, y: 308)],
                ]

                // Raised concrete bevel highlights beside fractures
                for (pts, w) in cracks {
                    let p = polygonPath(pts, close: false)
                    ctx.saveGState()
                    ctx.translateBy(x: 0, y: 4)
                    ctx.addPath(p)
                    ctx.setStrokeColor(RGB(0x7C8A7C, alpha: 0.48).cg)
                    ctx.setLineWidth(w + 14)
                    ctx.setLineJoin(.miter)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Deep dark concrete fissure trench
                for (pts, w) in cracks {
                    let p = polygonPath(pts, close: false)
                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.setStrokeColor(RGB(0x050A06, alpha: 0.96).cg)
                    ctx.setLineWidth(w + 9)
                    ctx.setLineCap(.round)
                    ctx.setLineJoin(.miter)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                for pts in secondaryCracks {
                    let p = polygonPath(pts, close: false)
                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.setStrokeColor(RGB(0x050A06, alpha: 0.92).cg)
                    ctx.setLineWidth(9)
                    ctx.setLineCap(.round)
                    ctx.setLineJoin(.miter)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Central jagged shattered crater cavern
                let crater = polygonPath([
                    CGPoint(x: 512, y: 528),
                    CGPoint(x: 562, y: 500),
                    CGPoint(x: 604, y: 472),
                    CGPoint(x: 598, y: 416),
                    CGPoint(x: 576, y: 368),
                    CGPoint(x: 520, y: 334),
                    CGPoint(x: 454, y: 362),
                    CGPoint(x: 418, y: 412),
                    CGPoint(x: 424, y: 468),
                    CGPoint(x: 462, y: 506),
                ])

                ctx.saveGState()
                ctx.addPath(crater)
                ctx.setFillColor(RGB(0x050B06).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Luminous emerald energy layers inside cracks & crater
                for (pts, w) in cracks {
                    let p = polygonPath(pts, close: false)
                    ctx.saveGState()
                    ctx.setShadow(offset: .zero, blur: 18, color: RGB(0x28FF4A, alpha: 0.95).cg)
                    ctx.addPath(p)
                    ctx.setStrokeColor(RGB(0x2EEB48).cg)
                    ctx.setLineWidth(w * 0.72)
                    ctx.setLineCap(.round)
                    ctx.setLineJoin(.miter)
                    ctx.strokePath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.setStrokeColor(RGB(0xD8FFBA).cg)
                    ctx.setLineWidth(w * 0.28)
                    ctx.setLineCap(.round)
                    ctx.setLineJoin(.miter)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                for pts in secondaryCracks {
                    let p = polygonPath(pts, close: false)
                    ctx.saveGState()
                    ctx.setShadow(offset: .zero, blur: 10, color: RGB(0x28FF4A, alpha: 0.9).cg)
                    ctx.addPath(p)
                    ctx.setStrokeColor(RGB(0x52FF61).cg)
                    ctx.setLineWidth(4.5)
                    ctx.setLineCap(.round)
                    ctx.setLineJoin(.miter)
                    ctx.strokePath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.setStrokeColor(RGB(0xEEFFE0).cg)
                    ctx.setLineWidth(1.8)
                    ctx.setLineCap(.round)
                    ctx.setLineJoin(.miter)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Blazing radioactive emerald crater fill
                let innerCrater = polygonPath([
                    CGPoint(x: 512, y: 512),
                    CGPoint(x: 554, y: 488),
                    CGPoint(x: 588, y: 462),
                    CGPoint(x: 582, y: 416),
                    CGPoint(x: 562, y: 378),
                    CGPoint(x: 518, y: 350),
                    CGPoint(x: 464, y: 372),
                    CGPoint(x: 432, y: 416),
                    CGPoint(x: 438, y: 460),
                    CGPoint(x: 468, y: 492),
                ])

                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 32, color: RGB(0x36FF4D, alpha: 0.95).cg)
                ctx.addPath(innerCrater)
                ctx.setFillColor(RGB(0x55FF63).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(innerCrater)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xE8FFD4), RGB(0x4CFF58), RGB(0x0FA825)],
                    center: center,
                    radius: 96
                )
                ctx.restoreGState()

                // Shattered dark concrete rubble chunks resting near crater
                let shards: [[CGPoint]] = [
                    [CGPoint(x: 470, y: 540), CGPoint(x: 500, y: 554), CGPoint(x: 492, y: 524)],
                    [CGPoint(x: 598, y: 496), CGPoint(x: 626, y: 492), CGPoint(x: 614, y: 468)],
                    [CGPoint(x: 564, y: 342), CGPoint(x: 596, y: 330), CGPoint(x: 576, y: 312)],
                    [CGPoint(x: 396, y: 388), CGPoint(x: 418, y: 406), CGPoint(x: 412, y: 372)],
                ]
                for pts in shards {
                    let sp = polygonPath(pts)
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 2, height: -4), blur: 6, color: RGB(0x000000, alpha: 0.72).cg)
                    ctx.addPath(sp)
                    ctx.setFillColor(RGB(0x2F3630).cg)
                    ctx.fillPath()
                    ctx.addPath(sp)
                    ctx.setStrokeColor(RGB(0x9DFF8E, alpha: 0.65).cg)
                    ctx.setLineWidth(1.5)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Glowing emerald airborne dust specks
                var s: UInt64 = 461
                ctx.saveGState()
                for _ in 0..<28 {
                    let ang = nextRandom(&s) * .pi * 2
                    let dist = 90 + nextRandom(&s) * 230
                    let px = center.x + cos(ang) * dist
                    let py = center.y + sin(ang) * dist * 0.78
                    let r = 1.8 + nextRandom(&s) * 3.8
                    ctx.addPath(circlePath(center: CGPoint(x: px, y: py), radius: r))
                    ctx.setFillColor(RGB(nextRandom(&s) > 0.45 ? 0xD2FFB8 : 0x2EFF4B, alpha: 0.72).cg)
                    ctx.fillPath()
                }
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 5. Shadow Sting

    private static func renderShadowSting() -> CGImage {
        makeLegendFolder(
            backTop: RGB(0x1B1C22),
            backBottom: RGB(0x09090D),
            frontTop: RGB(0x23242C),
            frontBottom: RGB(0x0B0B10),
            insertTop: RGB(0x2E303A),
            insertBottom: RGB(0x14151A),
            insertGlow: RGB(0xFF1F38),
            backRimAlpha: 0.24,
            frontTopHighlightAlpha: 0.34,
            frontBorderAlpha: 0.16,
            decorateBack: { ctx in
                drawCarbonWeave(ctx, rect: fullFolderRect, cellSize: 16, opacity: 0.24)
            },
            decorateInsert: { ctx, sheetRect in
                drawCarbonWeave(ctx, rect: sheetRect, cellSize: 14, opacity: 0.18)
                ctx.saveGState()
                ctx.addRect(CGRect(x: sheetRect.minX, y: sheetRect.maxY - 6, width: sheetRect.width, height: 6))
                ctx.setFillColor(RGB(0xF01C32, alpha: 0.90).cg)
                ctx.fillPath()
                ctx.restoreGState()
            },
            decorateFront: { ctx in
                drawCarbonWeave(ctx, rect: frontRect, cellSize: 16, opacity: 0.28)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.04, seed: 501)

                // Subtle crimson rim glow leaking behind emblem
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF1834, alpha: 0.36), RGB(0x9E0018, alpha: 0.12), RGB(0x000000, alpha: 0.0)],
                    center: center,
                    radius: 300
                )
                ctx.restoreGState()

                // Sleek diagonal tactical armor seams
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x000000, alpha: 0.62).cg)
                ctx.setLineWidth(3.5)
                ctx.move(to: CGPoint(x: folderLeft + 24, y: 636))
                ctx.addLine(to: CGPoint(x: 316, y: 492))
                ctx.move(to: CGPoint(x: folderRight - 24, y: 636))
                ctx.addLine(to: CGPoint(x: 708, y: 492))
                ctx.move(to: CGPoint(x: folderLeft + 24, y: 228))
                ctx.addLine(to: CGPoint(x: 316, y: 372))
                ctx.move(to: CGPoint(x: folderRight - 24, y: 228))
                ctx.addLine(to: CGPoint(x: 708, y: 372))
                ctx.strokePath()
                ctx.restoreGState()

                // Corner stealth bolts
                let bolts: [CGPoint] = [
                    CGPoint(x: folderLeft + 46, y: folderFrontTop - 46),
                    CGPoint(x: folderRight - 46, y: folderFrontTop - 46),
                    CGPoint(x: folderLeft + 46, y: folderBottom + 46),
                    CGPoint(x: folderRight - 46, y: folderBottom + 46),
                ]
                for pt in bolts {
                    drawHexRivet(ctx, center: pt, radius: 10, tint: RGB(0x525866))
                }

                // Double machined circular bezel
                let outerR: CGFloat = 198
                let midR: CGFloat = 176
                let innerR: CGFloat = 158

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x000000, alpha: 0.72).cg)
                ctx.addPath(circlePath(center: center, radius: outerR))
                ctx.setFillColor(RGB(0x282A33).cg)
                ctx.fillPath()
                ctx.restoreGState()

                let outerRing = ringPath(center: center, outerRadius: outerR, innerRadius: midR)
                ctx.saveGState()
                ctx.addPath(outerRing)
                ctx.clip(using: .evenOdd)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x8C92A3), RGB(0x363945), RGB(0x16171E), RGB(0x5C6070)],
                    start: CGPoint(x: center.x - outerR, y: center.y + outerR),
                    end: CGPoint(x: center.x + outerR, y: center.y - outerR)
                )
                ctx.restoreGState()

                // Deep crimson groove between bezels
                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: midR - 2))
                ctx.setStrokeColor(RGB(0x080406).cg)
                ctx.setLineWidth(6.0)
                ctx.strokePath()
                ctx.setShadow(offset: .zero, blur: 8, color: RGB(0xFF1F38, alpha: 0.90).cg)
                ctx.addPath(circlePath(center: center, radius: midR - 2))
                ctx.setStrokeColor(RGB(0xFF2842, alpha: 0.85).cg)
                ctx.setLineWidth(2.4)
                ctx.strokePath()
                ctx.restoreGState()

                let innerRing = ringPath(center: center, outerRadius: midR - 5, innerRadius: innerR)
                ctx.saveGState()
                ctx.addPath(innerRing)
                ctx.clip(using: .evenOdd)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x5A5F70), RGB(0x23252E), RGB(0x464B58)],
                    start: CGPoint(x: center.x + innerR, y: center.y + innerR),
                    end: CGPoint(x: center.x - innerR, y: center.y - innerR)
                )
                ctx.restoreGState()

                // Recessed obsidian matte well
                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: innerR))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x2C080F), RGB(0x0D0A0E), RGB(0x050508)],
                    center: center,
                    radius: innerR
                )
                ctx.restoreGState()

                // Cardinal machined ticks on outer bezel
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x0D0E12, alpha: 0.85).cg)
                ctx.setLineWidth(4.0)
                for i in 0..<4 {
                    let a = CGFloat(i) * (.pi / 2)
                    ctx.move(to: CGPoint(x: center.x + cos(a) * (midR + 2), y: center.y + sin(a) * (midR + 2)))
                    ctx.addLine(to: CGPoint(x: center.x + cos(a) * (outerR - 2), y: center.y + sin(a) * (outerR - 2)))
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Glowing crimson geometric prism hourglass
                let topLeft = CGPoint(x: center.x - 86, y: center.y + 114)
                let topRight = CGPoint(x: center.x + 86, y: center.y + 114)
                let waistLeft = CGPoint(x: center.x - 20, y: center.y + 2)
                let waistRight = CGPoint(x: center.x + 20, y: center.y + 2)
                let botRight = CGPoint(x: center.x + 92, y: center.y - 114)
                let botLeft = CGPoint(x: center.x - 92, y: center.y - 114)
                let topMid = CGPoint(x: center.x, y: center.y + 102)
                let botMid = CGPoint(x: center.x, y: center.y - 102)

                let hourglass = polygonPath([topLeft, topRight, waistRight, botRight, botLeft, waistLeft])

                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 30, color: RGB(0xFF1A36, alpha: 0.96).cg)
                ctx.addPath(hourglass)
                ctx.setFillColor(RGB(0xF51A33).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Individual 3D ruby prism facets
                let prismFacets: [([CGPoint], RGB)] = [
                    ([topLeft, topMid, center, waistLeft], RGB(0xFF4D62)),
                    ([topMid, topRight, waistRight, center], RGB(0xD61229)),
                    ([waistLeft, center, botMid, botLeft], RGB(0xB80A20)),
                    ([center, waistRight, botRight, botMid], RGB(0x780412)),
                    ([topLeft, topRight, topMid], RGB(0xFF7B89)),
                    ([botLeft, botMid, botRight], RGB(0x9E081A)),
                ]
                for (pts, col) in prismFacets {
                    ctx.saveGState()
                    ctx.addPath(polygonPath(pts))
                    ctx.setFillColor(col.cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Hot inner glowing hourglass core
                let coreHourglass = polygonPath([
                    CGPoint(x: center.x - 50, y: center.y + 84),
                    CGPoint(x: center.x + 50, y: center.y + 84),
                    CGPoint(x: center.x + 8, y: center.y + 2),
                    CGPoint(x: center.x + 54, y: center.y - 84),
                    CGPoint(x: center.x - 54, y: center.y - 84),
                    CGPoint(x: center.x - 8, y: center.y + 2),
                ])
                ctx.saveGState()
                ctx.addPath(coreHourglass)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFB3BC, alpha: 0.85), RGB(0xFF1F38, alpha: 0.45), RGB(0xFF8C9A, alpha: 0.72)],
                    start: CGPoint(x: center.x, y: center.y + 84),
                    end: CGPoint(x: center.x, y: center.y - 84)
                )
                ctx.restoreGState()

                // Crisp rim specular border
                ctx.saveGState()
                ctx.addPath(hourglass)
                ctx.setStrokeColor(RGB(0xFFC2C9, alpha: 0.78).cg)
                ctx.setLineWidth(2.6)
                ctx.setLineJoin(.miter)
                ctx.strokePath()
                ctx.restoreGState()

                // Specular diagonal lens sheen
                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: innerR))
                ctx.clip()
                ctx.addPath(polygonPath([
                    CGPoint(x: center.x - 160, y: center.y + 160),
                    CGPoint(x: center.x + 10, y: center.y + 160),
                    CGPoint(x: center.x - 160, y: center.y - 10),
                ]))
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.16), RGB(0xFFFFFF, alpha: 0.0)],
                    start: CGPoint(x: center.x - 130, y: center.y + 130),
                    end: CGPoint(x: center.x - 30, y: center.y + 30)
                )
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 6. Precision Arrow

    private static func renderPrecisionArrow() -> CGImage {
        makeLegendFolder(
            backTop: RGB(0x431E54),
            backBottom: RGB(0x1C0C24),
            frontTop: RGB(0x4B215C),
            frontBottom: RGB(0x18151F),
            frontStart: CGPoint(x: folderLeft, y: folderFrontTop),
            frontEnd: CGPoint(x: folderRight, y: folderBottom),
            insertTop: RGB(0x2D2A38),
            insertBottom: RGB(0x18161F),
            insertGlow: RGB(0xA855F7),
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.40,
            frontBorderAlpha: 0.18,
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullFolderRect, opacity: 0.07, seed: 601, horizontal: true, streaks: 180)
            },
            decorateInsert: { ctx, sheetRect in
                ctx.saveGState()
                ctx.addRect(CGRect(x: sheetRect.minX, y: sheetRect.maxY - 8, width: sheetRect.width, height: 8))
                ctx.setFillColor(RGB(0xA855F7, alpha: 0.85).cg)
                ctx.fillPath()
                ctx.restoreGState()
            },
            decorateFront: { ctx in
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.06, seed: 602, horizontal: true, streaks: 200)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.04, seed: 603)

                // Soft violet spotlight behind target center
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xA855F7, alpha: 0.28), RGB(0x5B21B6, alpha: 0.0)],
                    center: center,
                    radius: 320
                )
                ctx.restoreGState()

                // Fine tactical crosshair grid
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xE9D5FF, alpha: 0.10).cg)
                ctx.setLineWidth(1.5)
                ctx.move(to: CGPoint(x: folderLeft + 44, y: center.y))
                ctx.addLine(to: CGPoint(x: folderRight - 44, y: center.y))
                ctx.move(to: CGPoint(x: center.x, y: folderBottom + 36))
                ctx.addLine(to: CGPoint(x: center.x, y: folderFrontTop - 36))
                ctx.strokePath()
                ctx.restoreGState()

                // Corner tactical brackets
                drawCornerBracket(ctx, corner: CGPoint(x: folderLeft + 36, y: folderFrontTop - 36), dirX: 1, dirY: -1, length: 34, color: RGB(0xC084FC, alpha: 0.36), lineWidth: 2.5)
                drawCornerBracket(ctx, corner: CGPoint(x: folderRight - 36, y: folderFrontTop - 36), dirX: -1, dirY: -1, length: 34, color: RGB(0xC084FC, alpha: 0.36), lineWidth: 2.5)
                drawCornerBracket(ctx, corner: CGPoint(x: folderLeft + 36, y: folderBottom + 36), dirX: 1, dirY: 1, length: 34, color: RGB(0xC084FC, alpha: 0.36), lineWidth: 2.5)
                drawCornerBracket(ctx, corner: CGPoint(x: folderRight - 36, y: folderBottom + 36), dirX: -1, dirY: 1, length: 34, color: RGB(0xC084FC, alpha: 0.36), lineWidth: 2.5)

                // Concentric tactical target rings
                let targetOuter: CGFloat = 214
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x0B0612, alpha: 0.65).cg)
                ctx.addPath(circlePath(center: center, radius: targetOuter))
                ctx.setFillColor(RGB(0x1C1826).cg)
                ctx.fillPath()
                ctx.restoreGState()

                let targetRings: [(r: CGFloat, c1: RGB, c2: RGB)] = [
                    (214, RGB(0x332D42), RGB(0x181520)),
                    (172, RGB(0x6E2A8E), RGB(0x39134D)),
                    (130, RGB(0x2A2438), RGB(0x13101B)),
                    (88, RGB(0xA855F7), RGB(0x61209E)),
                    (46, RGB(0xF3E8FF), RGB(0xA855F7)),
                ]
                for (idx, tr) in targetRings.enumerated() {
                    ctx.saveGState()
                    ctx.addPath(circlePath(center: center, radius: tr.r))
                    ctx.clip()
                    drawRadialGradient(
                        ctx,
                        colors: [tr.c1, tr.c2],
                        center: CGPoint(x: center.x - tr.r * 0.22, y: center.y + tr.r * 0.24),
                        radius: tr.r * 1.25
                    )
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(circlePath(center: center, radius: tr.r))
                    ctx.setStrokeColor(RGB(idx == 4 ? 0xFFFFFF : 0x09070D, alpha: idx == 4 ? 0.65 : 0.48).cg)
                    ctx.setLineWidth(idx == 4 ? 2.0 : 2.5)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Target degree tick marks around outer ring
                ctx.saveGState()
                for i in 0..<24 {
                    let a = CGFloat(i) * (.pi * 2 / 24)
                    let isMajor = i % 6 == 0
                    let r0: CGFloat = isMajor ? 182 : 196
                    let r1: CGFloat = isMajor ? 222 : 210
                    ctx.move(to: CGPoint(x: center.x + cos(a) * r0, y: center.y + sin(a) * r0))
                    ctx.addLine(to: CGPoint(x: center.x + cos(a) * r1, y: center.y + sin(a) * r1))
                    ctx.setStrokeColor(RGB(isMajor ? 0xF0ABFC : 0xC084FC, alpha: isMajor ? 0.78 : 0.40).cg)
                    ctx.setLineWidth(isMajor ? 4.0 : 1.8)
                    ctx.strokePath()
                }
                ctx.restoreGState()

                // Bullseye crisp center dot
                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: 15))
                ctx.setFillColor(RGB(0xFFFFFF).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Crisp diagonal feathered arrow slicing straight through center
                ctx.saveGState()
                ctx.translateBy(x: center.x, y: center.y)
                ctx.rotate(by: 0.72) // ~41° bottom-left to top-right

                // Drop shadow under full arrow
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 8, height: -18), blur: 18, color: RGB(0x05030A, alpha: 0.72).cg)

                // Arrow shaft
                let shaftRect = CGRect(x: -292, y: -10, width: 520, height: 20)
                ctx.addPath(CGPath(roundedRect: shaftRect, cornerWidth: 6, cornerHeight: 6, transform: nil))
                ctx.setFillColor(RGB(0x2D2F3B).cg)
                ctx.fillPath()

                // Broadhead arrowhead silhouette
                let head = polygonPath([
                    CGPoint(x: 316, y: 0),
                    CGPoint(x: 196, y: 46),
                    CGPoint(x: 224, y: 0),
                    CGPoint(x: 196, y: -46),
                ])
                ctx.addPath(head)
                ctx.setFillColor(RGB(0xDCE4F2).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Metallic brushed shaft shading
                ctx.saveGState()
                ctx.addPath(CGPath(roundedRect: shaftRect, cornerWidth: 6, cornerHeight: 6, transform: nil))
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x98A2B8), RGB(0x3B3E4E), RGB(0x181921), RGB(0x52576A)],
                    start: CGPoint(x: 0, y: 10),
                    end: CGPoint(x: 0, y: -10)
                )
                ctx.restoreGState()

                // Anodized violet precision collar bands on shaft
                for bx in [-120, -96, 152, 174] as [CGFloat] {
                    ctx.saveGState()
                    ctx.addRect(CGRect(x: bx, y: -10.5, width: 10, height: 21))
                    ctx.setFillColor(RGB(0xC084FC).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Swept metallic fletching feathers at tail (top & bottom vanes)
                let topVane = polygonPath([
                    CGPoint(x: -292, y: 10),
                    CGPoint(x: -252, y: 58),
                    CGPoint(x: -146, y: 50),
                    CGPoint(x: -178, y: 10),
                ])
                let botVane = polygonPath([
                    CGPoint(x: -292, y: -10),
                    CGPoint(x: -252, y: -58),
                    CGPoint(x: -146, y: -50),
                    CGPoint(x: -178, y: -10),
                ])

                for (idx, vp) in [topVane, botVane].enumerated() {
                    ctx.saveGState()
                    ctx.addPath(vp)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: idx == 0
                            ? [RGB(0xF3E8FF), RGB(0xA855F7), RGB(0x6B21A8)]
                            : [RGB(0xC084FC), RGB(0x7E22CE), RGB(0x4A1078)],
                        start: CGPoint(x: -220, y: idx == 0 ? 58 : -10),
                        end: CGPoint(x: -220, y: idx == 0 ? 10 : -58)
                    )
                    // Fine feather barb notch lines
                    ctx.setStrokeColor(RGB(0x2E0A4F, alpha: 0.48).cg)
                    ctx.setLineWidth(1.6)
                    for k in 0..<7 {
                        let kx = -270 + CGFloat(k) * 16
                        ctx.move(to: CGPoint(x: kx, y: idx == 0 ? 12 : -12))
                        ctx.addLine(to: CGPoint(x: kx - 14, y: idx == 0 ? 56 : -56))
                    }
                    ctx.strokePath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(vp)
                    ctx.setStrokeColor(RGB(0xF3E8FF, alpha: 0.48).cg)
                    ctx.setLineWidth(1.5)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Metallic nock cap
                ctx.saveGState()
                ctx.addPath(polygonPath([
                    CGPoint(x: -308, y: 12),
                    CGPoint(x: -288, y: 10),
                    CGPoint(x: -288, y: -10),
                    CGPoint(x: -308, y: -12),
                    CGPoint(x: -298, y: 0),
                ]))
                ctx.setFillColor(RGB(0xE2E8F0).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Faceted titanium broadhead tip
                let headTop = polygonPath([
                    CGPoint(x: 316, y: 0),
                    CGPoint(x: 196, y: 46),
                    CGPoint(x: 224, y: 0),
                ])
                let headBot = polygonPath([
                    CGPoint(x: 316, y: 0),
                    CGPoint(x: 224, y: 0),
                    CGPoint(x: 196, y: -46),
                ])
                ctx.saveGState()
                ctx.addPath(headTop)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xCBD5E1)],
                    start: CGPoint(x: 316, y: 46),
                    end: CGPoint(x: 196, y: 0)
                )
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(headBot)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x8B9BB0), RGB(0x3D495B)],
                    start: CGPoint(x: 316, y: 0),
                    end: CGPoint(x: 196, y: -46)
                )
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(head)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.58).cg)
                ctx.setLineWidth(1.6)
                ctx.strokePath()
                ctx.restoreGState()

                // Subtle impact glint right where arrow crosses bullseye
                drawSparkle(ctx, center: .zero, radius: 22, color: RGB(0xFFFFFF, alpha: 0.92), rotation: 0)

                ctx.restoreGState()
            }
        )
    }

    // MARK: - 7. Crimson Web

    private static func buildWebPaths(center: CGPoint) -> (spokes: CGPath, rings: CGPath) {
        let spokes = CGMutablePath()
        let rings = CGMutablePath()
        let spokeCount = 12
        let baseAngle: CGFloat = .pi / 12.0
        let outerReach: CGFloat = 560

        for i in 0..<spokeCount {
            let a = baseAngle + CGFloat(i) * (.pi * 2 / CGFloat(spokeCount))
            spokes.move(to: center)
            spokes.addLine(to: CGPoint(x: center.x + cos(a) * outerReach, y: center.y + sin(a) * outerReach))
        }

        let radii: [CGFloat] = [78, 140, 210, 288, 376, 474]
        for r in radii {
            let controlR = r * 0.855
            for i in 0..<spokeCount {
                let a0 = baseAngle + CGFloat(i) * (.pi * 2 / CGFloat(spokeCount))
                let a1 = baseAngle + CGFloat(i + 1) * (.pi * 2 / CGFloat(spokeCount))
                let midA = (a0 + a1) * 0.5
                let p0 = CGPoint(x: center.x + cos(a0) * r, y: center.y + sin(a0) * r)
                let p1 = CGPoint(x: center.x + cos(a1) * r, y: center.y + sin(a1) * r)
                let ctrl = CGPoint(x: center.x + cos(midA) * controlR, y: center.y + sin(midA) * controlR)
                rings.move(to: p0)
                rings.addQuadCurve(to: p1, control: ctrl)
            }
        }

        return (spokes, rings)
    }

    private static func renderCrimsonWeb() -> CGImage {
        makeLegendFolder(
            backTop: RGB(0xBA1425),
            backBottom: RGB(0x0D286B),
            frontTop: RGB(0xE01F2E),
            frontBottom: RGB(0x0F3388),
            frontStart: CGPoint(x: folderLeft + 30, y: folderFrontTop),
            frontEnd: CGPoint(x: folderRight - 30, y: folderBottom),
            insertTop: RGB(0x16244A),
            insertBottom: RGB(0x09112A),
            insertGlow: RGB(0xEF233C),
            backRimAlpha: 0.30,
            frontTopHighlightAlpha: 0.44,
            frontBorderAlpha: 0.22,
            decorateBack: { ctx in
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xC9182B), RGB(0x731849), RGB(0x0C2B7A)],
                    start: CGPoint(x: folderLeft, y: tabTopY),
                    end: CGPoint(x: folderRight, y: folderBottom)
                )
                addSubtleNoise(ctx, rect: fullFolderRect, opacity: 0.04, seed: 701)
            },
            decorateInsert: { ctx, sheetRect in
                ctx.saveGState()
                ctx.addRect(CGRect(x: sheetRect.minX, y: sheetRect.maxY - 7, width: sheetRect.width, height: 7))
                ctx.setFillColor(RGB(0xFF3347, alpha: 0.90).cg)
                ctx.fillPath()
                ctx.restoreGState()
            },
            decorateFront: { ctx in
                // Vibrant diagonal scarlet-to-deep-cobalt gradient with smooth plum midtone
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xEB2230), RGB(0xC4162C), RGB(0x6D1B54), RGB(0x113690), RGB(0x0A215E)],
                    locations: [0.0, 0.28, 0.52, 0.78, 1.0],
                    start: CGPoint(x: folderLeft, y: folderFrontTop),
                    end: CGPoint(x: folderRight, y: folderBottom)
                )

                // Fine micro-weave athletic fabric grain
                drawTwillPattern(ctx, rect: frontRect, lineColor: RGB(0xFFFFFF, alpha: 0.06), spacing: 10, lineWidth: 1.0, seed: 702)

                // Soft central highlight sheen
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.20), RGB(0xFFFFFF, alpha: 0.0)],
                    center: CGPoint(x: center.x - 100, y: center.y + 110),
                    radius: 360
                )
                ctx.restoreGState()

                // Embossed mathematical 12-spoke scalloped web lattice
                let web = buildWebPaths(center: center)

                // Pass 1: Recessed drop shadow
                ctx.saveGState()
                ctx.translateBy(x: 0, y: -4.0)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                ctx.setStrokeColor(RGB(0x080414, alpha: 0.48).cg)
                ctx.addPath(web.spokes)
                ctx.setLineWidth(11.0)
                ctx.strokePath()
                ctx.addPath(web.rings)
                ctx.setLineWidth(8.5)
                ctx.strokePath()
                ctx.restoreGState()

                // Pass 2: Dark raised metallic-obsidian web strands
                ctx.saveGState()
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                ctx.setStrokeColor(RGB(0x121524, alpha: 0.94).cg)
                ctx.addPath(web.spokes)
                ctx.setLineWidth(7.5)
                ctx.strokePath()
                ctx.addPath(web.rings)
                ctx.setLineWidth(5.8)
                ctx.strokePath()
                ctx.restoreGState()

                // Pass 3: Razor specular bevel highlight along upper edge
                ctx.saveGState()
                ctx.translateBy(x: 0, y: 1.8)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                ctx.setStrokeColor(RGB(0xE8EEFF, alpha: 0.44).cg)
                ctx.addPath(web.spokes)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.addPath(web.rings)
                ctx.setLineWidth(1.6)
                ctx.strokePath()
                ctx.restoreGState()

                // Crisp central hexagonal medallion node
                let outerHex = regularPolygonPath(center: center, radius: 58, sides: 6, rotation: .pi / 6)
                let midHex = regularPolygonPath(center: center, radius: 42, sides: 6, rotation: .pi / 6)
                let innerHex = regularPolygonPath(center: center, radius: 22, sides: 6, rotation: .pi / 6)

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: RGB(0x05020F, alpha: 0.72).cg)
                ctx.addPath(outerHex)
                ctx.setFillColor(RGB(0x141826).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(outerHex)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x464F6B), RGB(0x181C2B), RGB(0x090C14)],
                    start: CGPoint(x: center.x - 45, y: center.y + 52),
                    end: CGPoint(x: center.x + 45, y: center.y - 52)
                )
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(outerHex)
                ctx.setStrokeColor(RGB(0xE8EEFF, alpha: 0.62).cg)
                ctx.setLineWidth(2.8)
                ctx.strokePath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(midHex)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFF3347), RGB(0x9E0B20), RGB(0x143D99)],
                    start: CGPoint(x: center.x - 36, y: center.y + 36),
                    end: CGPoint(x: center.x + 36, y: center.y - 36)
                )
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(midHex)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.42).cg)
                ctx.setLineWidth(1.8)
                ctx.strokePath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(innerHex)
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.90).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 8. Obsidian Claw

    private static func renderObsidianClaw() -> CGImage {
        makeLegendFolder(
            backTop: RGB(0x181422),
            backBottom: RGB(0x07060A),
            frontTop: RGB(0x211B2E),
            frontBottom: RGB(0x08070D),
            insertTop: RGB(0x7C3AED),
            insertBottom: RGB(0x2E1065),
            insertGlow: RGB(0xA855F7),
            backRimAlpha: 0.24,
            frontTopHighlightAlpha: 0.36,
            frontBorderAlpha: 0.16,
            decorateBack: { ctx in
                drawKineticWeave(ctx, rect: fullFolderRect, spacing: 24, opacity: 0.18)
            },
            decorateInsert: { ctx, sheetRect in
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xC084FC), RGB(0x6D28D9), RGB(0x2E1065)],
                    start: CGPoint(x: sheetRect.midX, y: sheetRect.maxY),
                    end: CGPoint(x: sheetRect.midX, y: sheetRect.minY)
                )
            },
            decorateFront: { ctx in
                drawKineticWeave(ctx, rect: frontRect, spacing: 24, opacity: 0.28)
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.04, seed: 801)

                // Ambient royal-violet kinetic aura from collar and slashes
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x9333EA, alpha: 0.36), RGB(0x4C1D95, alpha: 0.12), RGB(0x000000, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 632),
                    radius: 300
                )
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x8B5CF6, alpha: 0.34), RGB(0x4C1D95, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 376),
                    radius: 280
                )
                ctx.restoreGState()

                // Glowing royal-violet triangle collar bead arc at top
                let collarWire = CGMutablePath()
                collarWire.move(to: CGPoint(x: 206, y: 706))
                collarWire.addQuadCurve(to: CGPoint(x: 818, y: 706), control: CGPoint(x: 512, y: 586))

                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 14, color: RGB(0xA855F7, alpha: 0.78).cg)
                ctx.addPath(collarWire)
                ctx.setStrokeColor(RGB(0x9F7AEA, alpha: 0.85).cg)
                ctx.setLineWidth(4.5)
                ctx.strokePath()
                ctx.restoreGState()

                let toothCount = 11
                for i in 0..<toothCount {
                    let t = CGFloat(i) / CGFloat(toothCount - 1) // 0...1
                    let u = 0.06 + t * 0.88
                    // Quadratic bezier evaluation
                    let p0 = CGPoint(x: 206, y: 706)
                    let p1 = CGPoint(x: 512, y: 586)
                    let p2 = CGPoint(x: 818, y: 706)
                    let inv = 1 - u
                    let anchor = CGPoint(
                        x: inv * inv * p0.x + 2 * inv * u * p1.x + u * u * p2.x,
                        y: inv * inv * p0.y + 2 * inv * u * p1.y + u * u * p2.y
                    )
                    // Tangent vector for perpendicular downward tooth direction
                    let dx = 2 * inv * (p1.x - p0.x) + 2 * u * (p2.x - p1.x)
                    let dy = 2 * inv * (p1.y - p0.y) + 2 * u * (p2.y - p1.y)
                    let len = hypot(dx, dy)
                    let tx = dx / len
                    let ty = dy / len
                    // Normal pointing downward-outward
                    let nx = ty
                    let ny = -tx

                    let distFromMid = abs(t - 0.5) * 2.0
                    let toothLen: CGFloat = 68 - distFromMid * 34
                    let toothHalfW: CGFloat = 19 - distFromMid * 6.5

                    let baseL = CGPoint(x: anchor.x - tx * toothHalfW, y: anchor.y - ty * toothHalfW)
                    let baseR = CGPoint(x: anchor.x + tx * toothHalfW, y: anchor.y + ty * toothHalfW)
                    let tip = CGPoint(x: anchor.x + nx * toothLen, y: anchor.y + ny * toothLen)
                    let baseMid = CGPoint(x: anchor.x, y: anchor.y)

                    // Left facet (bright silver-violet) & right facet (shaded graphite-violet)
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 10, color: RGB(0x000000, alpha: 0.72).cg)
                    ctx.addPath(polygonPath([baseL, baseR, tip]))
                    ctx.setFillColor(RGB(0xB8B0D8).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(polygonPath([baseL, baseMid, tip]))
                    ctx.setFillColor(RGB(0xEAE4FF).cg)
                    ctx.fillPath()
                    ctx.addPath(polygonPath([baseMid, baseR, tip]))
                    ctx.setFillColor(RGB(0x6D6391).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    // Glowing royal-violet core triangle vein
                    let innerTip = CGPoint(x: anchor.x + nx * (toothLen * 0.68), y: anchor.y + ny * (toothLen * 0.68))
                    let innerL = CGPoint(x: anchor.x - tx * (toothHalfW * 0.42) + nx * 6, y: anchor.y - ty * (toothHalfW * 0.42) + ny * 6)
                    let innerR = CGPoint(x: anchor.x + tx * (toothHalfW * 0.42) + nx * 6, y: anchor.y + ty * (toothHalfW * 0.42) + ny * 6)
                    ctx.saveGState()
                    ctx.setShadow(offset: .zero, blur: 12, color: RGB(0xC084FC, alpha: 0.95).cg)
                    ctx.addPath(polygonPath([innerL, innerR, innerTip]))
                    ctx.setFillColor(RGB(0xB46BFF).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Three gleaming silver-violet diagonal claw slash marks
                let slashes: [(dx: CGFloat, dy: CGFloat, length: CGFloat, width: CGFloat, curve: CGFloat)] = [
                    (-90, -24, 386, 26, 22),
                    (0, 6, 448, 32, 26),
                    (90, -14, 396, 26, 20),
                ]

                for sl in slashes {
                    ctx.saveGState()
                    ctx.translateBy(x: 512 + sl.dx, y: 374 + sl.dy)
                    ctx.rotate(by: -0.64) // sleek upper-left to lower-right claw swipe

                    let halfL = sl.length * 0.5
                    let w = sl.width
                    let c = sl.curve

                    let slashPath = CGMutablePath()
                    slashPath.move(to: CGPoint(x: -halfL, y: 0))
                    slashPath.addQuadCurve(to: CGPoint(x: halfL, y: 0), control: CGPoint(x: 0, y: w + c))
                    slashPath.addQuadCurve(to: CGPoint(x: -halfL, y: 0), control: CGPoint(x: 0, y: -w + c))
                    slashPath.closeSubpath()

                    // Deep torn armor shadow groove
                    ctx.saveGState()
                    ctx.translateBy(x: 0, y: -5)
                    ctx.addPath(slashPath)
                    ctx.setFillColor(RGB(0x030206, alpha: 0.95).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    // Luminous royal-violet kinetic halo
                    ctx.saveGState()
                    ctx.setShadow(offset: .zero, blur: 24, color: RGB(0xA855F7, alpha: 0.95).cg)
                    ctx.addPath(slashPath)
                    ctx.setFillColor(RGB(0xA855F7).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    // Metallic silver-violet razor core gradient
                    ctx.saveGState()
                    ctx.addPath(slashPath)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0xFFFFFF), RGB(0xEAE2FF), RGB(0xA855F7), RGB(0x5B21B6)],
                        locations: [0.0, 0.34, 0.72, 1.0],
                        start: CGPoint(x: -halfL * 0.1, y: w + c),
                        end: CGPoint(x: halfL * 0.1, y: -w + c)
                    )
                    ctx.restoreGState()

                    // Sharp inner gleaming white specular ribbon
                    let innerSlash = CGMutablePath()
                    innerSlash.move(to: CGPoint(x: -halfL * 0.88, y: 0))
                    innerSlash.addQuadCurve(to: CGPoint(x: halfL * 0.88, y: 0), control: CGPoint(x: 0, y: w * 0.55 + c))
                    innerSlash.addQuadCurve(to: CGPoint(x: -halfL * 0.88, y: 0), control: CGPoint(x: 0, y: -w * 0.15 + c))
                    innerSlash.closeSubpath()
                    ctx.saveGState()
                    ctx.addPath(innerSlash)
                    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.92).cg)
                    ctx.fillPath()
                    ctx.restoreGState()

                    ctx.restoreGState()
                }

                // Kinetic violet spark flecks trailing off the claws
                var s: UInt64 = 842
                ctx.saveGState()
                for _ in 0..<24 {
                    let px = 300 + nextRandom(&s) * 424
                    let py = 180 + nextRandom(&s) * 340
                    let r = 1.6 + nextRandom(&s) * 3.2
                    ctx.addPath(circlePath(center: CGPoint(x: px, y: py), radius: r))
                    ctx.setFillColor(RGB(nextRandom(&s) > 0.45 ? 0xF3E8FF : 0xA855F7, alpha: 0.72).cg)
                    ctx.fillPath()
                }
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 9. Mystic Portal

    private static func renderMysticPortal() -> CGImage {
        makeLegendFolder(
            backTop: RGB(0x521220),
            backBottom: RGB(0x22050C),
            frontTop: RGB(0x691627),
            frontBottom: RGB(0x28060E),
            insertTop: RGB(0xFFAE33),
            insertBottom: RGB(0x8C3D06),
            insertGlow: RGB(0xFF9E1F),
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.40,
            frontBorderAlpha: 0.20,
            decorateBack: { ctx in
                addSubtleNoise(ctx, rect: fullFolderRect, opacity: 0.06, seed: 901)
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFB336, alpha: 0.26), RGB(0x6B1222, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 740),
                    radius: 320
                )
                ctx.restoreGState()
            },
            decorateInsert: { ctx, sheetRect in
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFE17A), RGB(0xFF941A), RGB(0x7A2D05)],
                    start: CGPoint(x: sheetRect.midX, y: sheetRect.maxY),
                    end: CGPoint(x: sheetRect.midX, y: sheetRect.minY)
                )
            },
            decorateFront: { ctx in
                addSubtleNoise(ctx, rect: frontRect, opacity: 0.065, seed: 902, blend: .softLight)

                // Subtle antique-gold inset filigree border frame
                let innerFrame = CGPath(
                    roundedRect: frontRect.insetBy(dx: 28, dy: 28),
                    cornerWidth: 38,
                    cornerHeight: 38,
                    transform: nil
                )
                ctx.saveGState()
                ctx.addPath(innerFrame)
                ctx.setStrokeColor(RGB(0xF5B952, alpha: 0.24).cg)
                ctx.setLineWidth(2.4)
                ctx.strokePath()
                ctx.restoreGState()

                // Warm amber-gold volumetric glow behind portal
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [
                        RGB(0xFFB83D, alpha: 0.50),
                        RGB(0xE86A0C, alpha: 0.22),
                        RGB(0x2B070E, alpha: 0.0),
                    ],
                    center: center,
                    radius: 350
                )
                ctx.restoreGState()

                // Dark swirling cosmic portal interior disc
                ctx.saveGState()
                ctx.addPath(circlePath(center: center, radius: 170))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x36142B), RGB(0x160916), RGB(0x0B040A)],
                    center: center,
                    radius: 174
                )
                // Soft inner swirling golden mist arcs
                for i in 0..<5 {
                    let a0 = CGFloat(i) * (.pi * 2 / 5) + 0.3
                    let arc = CGMutablePath()
                    arc.addArc(center: center, radius: 66 + CGFloat(i) * 18, startAngle: a0, endAngle: a0 + 1.5, clockwise: false)
                    ctx.addPath(arc)
                    ctx.setStrokeColor(RGB(0xFFB84D, alpha: 0.16).cg)
                    ctx.setLineWidth(14 - CGFloat(i) * 1.8)
                    ctx.setLineCap(.round)
                    ctx.strokePath()
                }
                ctx.restoreGState()

                // Outer flaring fiery spark ring arcs
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 28, color: RGB(0xFF7B00, alpha: 0.96).cg)
                for i in 0..<18 {
                    let a0 = CGFloat(i) * (.pi * 2 / 18)
                    let sweep: CGFloat = 0.22 + CGFloat((i * 7) % 5) * 0.025
                    let rad: CGFloat = 200 + CGFloat((i * 11) % 7) * 3.5
                    let arc = CGMutablePath()
                    arc.addArc(center: center, radius: rad, startAngle: a0, endAngle: a0 + sweep, clockwise: false)
                    ctx.addPath(arc)
                    ctx.setStrokeColor(RGB(i % 2 == 0 ? 0xFFA726 : 0xFF6F00, alpha: 0.85).cg)
                    ctx.setLineWidth(i % 3 == 0 ? 9.0 : 5.5)
                    ctx.setLineCap(.round)
                    ctx.strokePath()
                }
                ctx.restoreGState()

                // Primary golden-amber mandala concentric rings
                let ringSpecs: [(r: CGFloat, w: CGFloat, col: RGB)] = [
                    (190, 9.5, RGB(0xFFC13D)),
                    (168, 4.5, RGB(0xFF9F1C)),
                    (118, 4.2, RGB(0xFFD166)),
                ]
                for rs in ringSpecs {
                    ctx.saveGState()
                    ctx.setShadow(offset: .zero, blur: 18, color: RGB(0xFF8C00, alpha: 0.94).cg)
                    ctx.addPath(circlePath(center: center, radius: rs.r))
                    ctx.setStrokeColor(rs.col.cg)
                    ctx.setLineWidth(rs.w)
                    ctx.strokePath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(circlePath(center: center, radius: rs.r))
                    ctx.setStrokeColor(RGB(0xFFF6CF, alpha: 0.90).cg)
                    ctx.setLineWidth(rs.w * 0.34)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Abstract original geometric glyph marks around the mandala ring band
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 10, color: RGB(0xFF9D1A, alpha: 0.90).cg)
                ctx.setStrokeColor(RGB(0xFFE9A8).cg)
                ctx.setLineWidth(2.6)
                ctx.setLineCap(.round)
                for i in 0..<24 {
                    let a = CGFloat(i) * (.pi * 2 / 24)
                    ctx.saveGState()
                    ctx.translateBy(x: center.x + cos(a) * 179, y: center.y + sin(a) * 179)
                    ctx.rotate(by: a - .pi / 2)
                    if i % 3 == 0 {
                        ctx.addPath(polygonPath([CGPoint(x: 0, y: 6), CGPoint(x: 5, y: 0), CGPoint(x: 0, y: -6), CGPoint(x: -5, y: 0)]))
                    } else if i % 3 == 1 {
                        ctx.move(to: CGPoint(x: -5, y: 0))
                        ctx.addLine(to: CGPoint(x: 5, y: 0))
                        ctx.move(to: CGPoint(x: 0, y: -6))
                        ctx.addLine(to: CGPoint(x: 0, y: 6))
                    } else {
                        ctx.move(to: CGPoint(x: -4, y: -5))
                        ctx.addLine(to: CGPoint(x: 0, y: 5))
                        ctx.addLine(to: CGPoint(x: 4, y: -5))
                    }
                    ctx.strokePath()
                    ctx.restoreGState()
                }
                ctx.restoreGState()

                // Inscribed rotated dual squares (8-point geometric mandala)
                for rot in [CGFloat(0), CGFloat.pi / 4.0] {
                    let sq = regularPolygonPath(center: center, radius: 164, sides: 4, rotation: rot)
                    ctx.saveGState()
                    ctx.setShadow(offset: .zero, blur: 14, color: RGB(0xFF9400, alpha: 0.90).cg)
                    ctx.addPath(sq)
                    ctx.setStrokeColor(RGB(0xFFCE54).cg)
                    ctx.setLineWidth(4.5)
                    ctx.strokePath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(sq)
                    ctx.setStrokeColor(RGB(0xFFF9DC).cg)
                    ctx.setLineWidth(1.6)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Glowing vertex nodes around the mandala octagon
                for i in 0..<8 {
                    let a = CGFloat(i) * (.pi / 4)
                    let pt = CGPoint(x: center.x + cos(a) * 164, y: center.y + sin(a) * 164)
                    ctx.saveGState()
                    ctx.setShadow(offset: .zero, blur: 12, color: RGB(0xFFB326, alpha: 0.95).cg)
                    ctx.addPath(circlePath(center: pt, radius: 6.5))
                    ctx.setFillColor(RGB(0xFFF6CC).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Inner subtle glowing mystic diamond focal eye
                let innerDiamond = polygonPath([
                    CGPoint(x: center.x, y: center.y + 44),
                    CGPoint(x: center.x + 28, y: center.y),
                    CGPoint(x: center.x, y: center.y - 44),
                    CGPoint(x: center.x - 28, y: center.y),
                ])
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 18, color: RGB(0xFF9E1F, alpha: 0.95).cg)
                ctx.addPath(innerDiamond)
                ctx.setStrokeColor(RGB(0xFFD978).cg)
                ctx.setLineWidth(3.5)
                ctx.strokePath()
                ctx.addPath(circlePath(center: center, radius: 10))
                ctx.setFillColor(RGB(0xFFF8DE).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Swirling tangential flying ember spark streaks
                var s: UInt64 = 937
                ctx.saveGState()
                ctx.setLineCap(.round)
                for _ in 0..<48 {
                    let a = nextRandom(&s) * .pi * 2
                    let r = 186 + nextRandom(&s) * 104
                    let px = center.x + cos(a) * r
                    let py = center.y + sin(a) * r
                    let tx = -sin(a)
                    let ty = cos(a)
                    let streakLen = 8 + nextRandom(&s) * 28
                    let bright = nextRandom(&s) > 0.45

                    ctx.move(to: CGPoint(x: px, y: py))
                    ctx.addLine(to: CGPoint(x: px + tx * streakLen, y: py + ty * streakLen))
                    ctx.setStrokeColor(RGB(bright ? 0xFFF4BF : 0xFF9B1C, alpha: 0.55 + nextRandom(&s) * 0.42).cg)
                    ctx.setLineWidth(bright ? 2.2 : 3.2)
                    ctx.strokePath()
                }
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 10. Cosmic Star

    private static func alternatingEightPointStar(
        center: CGPoint,
        majorRadius: CGFloat,
        minorRadius: CGFloat,
        innerRadius: CGFloat
    ) -> [CGPoint] {
        var pts: [CGPoint] = []
        let count = 16
        let step = (CGFloat.pi * 2) / CGFloat(count)
        let startAngle = CGFloat.pi / 2.0
        for i in 0..<count {
            let r: CGFloat
            if i % 2 == 1 {
                r = innerRadius
            } else {
                r = (i / 2) % 2 == 0 ? majorRadius : minorRadius
            }
            let a = startAngle + CGFloat(i) * step
            pts.append(CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r))
        }
        return pts
    }

    private static func renderCosmicStar() -> CGImage {
        makeLegendFolder(
            backTop: RGB(0x0F2666),
            backBottom: RGB(0x061134),
            frontTop: RGB(0x112B75),
            frontBottom: RGB(0x07143A),
            insertTop: RGB(0xF5CE6B),
            insertBottom: RGB(0x9E6B12),
            insertGlow: RGB(0xFFCB47),
            backRimAlpha: 0.30,
            frontTopHighlightAlpha: 0.48,
            frontBorderAlpha: 0.22,
            decorateBack: { ctx in
                drawBrushedMetal(ctx, rect: fullFolderRect, opacity: 0.08, seed: 1001, horizontal: true, streaks: 180)
                // Crisp distant stars on deep navy back tab
                var s: UInt64 = 1002
                ctx.saveGState()
                for _ in 0..<28 {
                    let px = folderLeft + nextRandom(&s) * (folderRight - folderLeft)
                    let py = folderFrontTop + nextRandom(&s) * (tabTopY - folderFrontTop)
                    let r = 1.0 + nextRandom(&s) * 2.2
                    ctx.addPath(circlePath(center: CGPoint(x: px, y: py), radius: r))
                    ctx.setFillColor(RGB(0xFFF6DC, alpha: 0.32 + nextRandom(&s) * 0.48).cg)
                    ctx.fillPath()
                }
                ctx.restoreGState()
            },
            decorateInsert: { ctx, sheetRect in
                drawBrushedMetal(ctx, rect: sheetRect, opacity: 0.12, seed: 1003, horizontal: true, streaks: 90)
                ctx.saveGState()
                ctx.addRect(CGRect(x: sheetRect.minX, y: sheetRect.maxY - 10, width: sheetRect.width, height: 10))
                ctx.setFillColor(RGB(0xD61F33, alpha: 0.90).cg)
                ctx.fillPath()
                ctx.restoreGState()
            },
            decorateFront: { ctx in
                // Royal deep navy upper-left base
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x16398F), RGB(0x0B1E54), RGB(0x061233)],
                    start: CGPoint(x: folderLeft, y: folderFrontTop),
                    end: CGPoint(x: folderRight, y: folderBottom)
                )

                // Crimson lower-right diagonal split shell aligned exactly along 0.56 rad sash centerline
                let crimsonHalf = polygonPath([
                    CGPoint(x: folderLeft, y: 157),
                    CGPoint(x: folderLeft, y: folderBottom),
                    CGPoint(x: folderRight, y: folderBottom),
                    CGPoint(x: folderRight, y: 707),
                ])
                ctx.saveGState()
                ctx.addPath(crimsonHalf)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xE02438), RGB(0xAD1426), RGB(0x630815)],
                    start: CGPoint(x: 512, y: 560),
                    end: CGPoint(x: folderRight, y: folderBottom)
                )
                drawBrushedMetal(ctx, rect: frontRect, opacity: 0.08, seed: 1004, horizontal: true, streaks: 180)
                ctx.restoreGState()

                // Subtle brushed metal & micro-stars in navy half
                var s: UInt64 = 1009
                ctx.saveGState()
                for _ in 0..<24 {
                    let px = folderLeft + 40 + nextRandom(&s) * 440
                    let py = 320 + nextRandom(&s) * 360
                    let r = 1.0 + nextRandom(&s) * 2.4
                    ctx.addPath(circlePath(center: CGPoint(x: px, y: py), radius: r))
                    ctx.setFillColor(RGB(0xE8F1FF, alpha: 0.25 + nextRandom(&s) * 0.45).cg)
                    ctx.fillPath()
                }
                ctx.restoreGState()

                // Bold diagonal brushed gold armor sash
                ctx.saveGState()
                ctx.translateBy(x: center.x, y: center.y)
                ctx.rotate(by: 0.56) // bottom-left soaring to top-right

                let sashRect = CGRect(x: -600, y: -64, width: 1200, height: 128)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: RGB(0x050814, alpha: 0.68).cg)
                ctx.addRect(sashRect)
                ctx.setFillColor(RGB(0xD89B2B).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addRect(sashRect)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFF3B8), RGB(0xE8B43C), RGB(0xA87014), RGB(0xE8BA4A), RGB(0x7D4E08)],
                    locations: [0.0, 0.24, 0.58, 0.84, 1.0],
                    start: CGPoint(x: 0, y: 64),
                    end: CGPoint(x: 0, y: -64)
                )
                drawBrushedMetal(ctx, rect: sashRect, opacity: 0.14, seed: 1012, horizontal: true, streaks: 150)
                ctx.restoreGState()

                // Raised crisp edge bevel trim bars along sash
                ctx.saveGState()
                ctx.setFillColor(RGB(0xFFF8D6, alpha: 0.85).cg)
                ctx.fill(CGRect(x: -600, y: 54, width: 1200, height: 7))
                ctx.setFillColor(RGB(0x4D2F04, alpha: 0.72).cg)
                ctx.fill(CGRect(x: -600, y: -64, width: 1200, height: 9))
                ctx.restoreGState()

                ctx.restoreGState()

                // Cosmic golden-white atmospheric starburst glow
                ctx.saveGState()
                drawRadialGradient(
                    ctx,
                    colors: [
                        RGB(0xFFFFFF, alpha: 0.78),
                        RGB(0xFFD85E, alpha: 0.42),
                        RGB(0xFF9E1F, alpha: 0.12),
                        RGB(0xFF9E1F, alpha: 0.0),
                    ],
                    center: center,
                    radius: 290
                )
                ctx.restoreGState()

                // Blazing golden-white 8-point faceted starburst emblem
                let starPts = alternatingEightPointStar(center: center, majorRadius: 212, minorRadius: 154, innerRadius: 56)
                let starPath = polygonPath(starPts)

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x0B0516, alpha: 0.65).cg)
                ctx.addPath(starPath)
                ctx.setFillColor(RGB(0xF5BE3A).cg)
                ctx.fillPath()
                ctx.restoreGState()

                let count = starPts.count
                for i in 0..<count {
                    let p0 = starPts[i]
                    let p1 = starPts[(i + 1) % count]
                    let isLightFacet = i % 2 == 0
                    let facetColor: RGB
                    if isLightFacet {
                        facetColor = (i / 2) % 2 == 0 ? RGB(0xFFFFFF) : RGB(0xFFF0B5)
                    } else {
                        facetColor = (i / 2) % 2 == 0 ? RGB(0xE8AE2C) : RGB(0xB87510)
                    }
                    ctx.saveGState()
                    ctx.addPath(polygonPath([center, p0, p1]))
                    ctx.setFillColor(facetColor.cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Crisp rim specular border
                ctx.saveGState()
                ctx.addPath(starPath)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.72).cg)
                ctx.setLineWidth(1.8)
                ctx.strokePath()
                ctx.restoreGState()

                // Bright blazing inner starlight core
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 22, color: RGB(0xFFF2B2, alpha: 0.96).cg)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xFFF6CC, alpha: 0.85), RGB(0xFFD24D, alpha: 0.0)],
                    center: center,
                    radius: 86
                )
                ctx.restoreGState()

                // Accent drifting 4-point diamond star glints
                drawSparkle(ctx, center: CGPoint(x: 248, y: 598), radius: 22, color: RGB(0xFFF6D6, alpha: 0.92), rotation: 0)
                drawSparkle(ctx, center: CGPoint(x: 786, y: 560), radius: 16, color: RGB(0xFFFFFF, alpha: 0.84), rotation: 0.2)
                drawSparkle(ctx, center: CGPoint(x: 742, y: 266), radius: 20, color: RGB(0xFFE799, alpha: 0.88), rotation: 0)
                drawSparkle(ctx, center: CGPoint(x: 288, y: 286), radius: 14, color: RGB(0xFFF4C2, alpha: 0.78), rotation: 0.3)
            }
        )
    }

    // MARK: - Pack Cover (1200x720)

    private static func renderLegendsCover(images: [CGImage]) -> CGImage {
        let w = 1200
        let h = 720
        let ctx = makeRectContext(width: w, height: h)

        // Sleek deep charcoal-indigo backdrop
        drawLinearGradient(
            ctx,
            colors: [RGB(0x181B2C), RGB(0x0D0F1B), RGB(0x070810)],
            start: CGPoint(x: 0, y: CGFloat(h)),
            end: CGPoint(x: CGFloat(w), y: 0)
        )

        // Dual subtle atmospheric aura pools matching hero icons
        ctx.saveGState()
        drawRadialGradient(
            ctx,
            colors: [RGB(0x3B6EE8, alpha: 0.32), RGB(0x3B6EE8, alpha: 0.0)],
            center: CGPoint(x: 310, y: 390),
            radius: 420
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFF9F1C, alpha: 0.28), RGB(0xFF9F1C, alpha: 0.0)],
            center: CGPoint(x: 900, y: 380),
            radius: 400
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0x28E0FF, alpha: 0.28), RGB(0xE02438, alpha: 0.14), RGB(0x000000, alpha: 0.0)],
            center: CGPoint(x: 600, y: 395),
            radius: 360
        )
        ctx.restoreGState()

        // Delicate concentric background halo rings
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.055).cg)
        ctx.setLineWidth(1.5)
        for rad in [240, 360, 480] as [CGFloat] {
            ctx.addPath(circlePath(center: CGPoint(x: CGFloat(w) * 0.5, y: CGFloat(h) * 0.5), radius: rad))
        }
        ctx.strokePath()
        ctx.restoreGState()

        let placements: [(x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
            (318, 326, 396, 0.15),
            (882, 326, 396, -0.15),
            (600, 358, 464, 0.0),
        ]
        for (idx, p) in placements.enumerated() where idx < images.count {
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: p.y)
            ctx.rotate(by: p.angle)
            ctx.setShadow(offset: CGSize(width: 0, height: -24), blur: 40, color: RGB(0x000000, alpha: 0.45).cg)
            ctx.draw(images[idx], in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
            ctx.restoreGState()
        }

        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h)), opacity: 0.032, seed: 1099)
        return ctx.makeImage()!
    }
}
