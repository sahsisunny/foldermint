import AppKit
import CoreGraphics
import Foundation

enum TravelRidesPack {
    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packID = "pack-travel-rides"
        let category = "Travel & Rides"
        let folderDir = resourcesDir.appendingPathComponent("IconPacks/TravelRides")
        try ensureDir(folderDir)
        try ensureDir(coversDir)

        let specs: [(id: String, name: String, draw: () -> CGImage)] = [
            ("travel-passport", "Passport", renderPassport),
            ("travel-flights", "Flights", renderFlights),
            ("travel-roadtrip", "Road Trip", renderRoadTrip),
            ("travel-moto", "Superbike", renderSuperbike),
            ("travel-camping", "Camping", renderCamping),
            ("travel-beach", "Coastal", renderCoastal),
            ("travel-mountains", "Mountains", renderMountains),
            ("travel-rail", "Rail Pass", renderRailPass),
            ("travel-maps", "Maps", renderMaps),
            ("travel-luggage", "Luggage", renderLuggage),
        ]

        var icons: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for item in specs {
            let image = item.draw()
            try savePNG(image, to: folderDir.appendingPathComponent("\(item.id).png"))
            icons.append(
                IconSpec(
                    id: item.id,
                    name: item.name,
                    category: category,
                    packID: packID,
                    imagePath: "IconPacks/TravelRides/\(item.id).png",
                    isPaid: true
                )
            )
            rendered.append((item.id, image))
            byID[item.id] = image
        }

        let coverImages = [
            byID["travel-flights"],
            byID["travel-roadtrip"],
            byID["travel-passport"],
        ].compactMap { $0 }

        let cover = renderCover(
            bgTop: 0x10243E,
            bgBottom: 0x07111F,
            accentGlow: 0xE6A84C,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("travel-rides-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: "Travel & Rides",
            description: "Ten adventure-ready folders for road trips, flights, passports, motorcycles, trains, and itineraries.",
            coverImagePath: "IconPacks/Covers/travel-rides-cover.png",
            isPaid: true,
            sortOrder: 13
        )

        return PackOutput(pack: pack, icons: icons, rendered: rendered)
    }

    // MARK: - Shared Shell & Helpers

    private static let frontRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: folderFrontTop - folderBottom
    )
    private static let backRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: tabTopY - folderBottom
    )

    private static func makeTravelFolder(
        backColors: [RGB],
        frontColors: [RGB],
        sheetTint: RGB? = RGB(0xFAF7F0),
        sheetCorner: CGFloat = 24,
        sheetHeight: CGFloat = 112,
        isLight: Bool = false,
        backRimAlpha: CGFloat = 0.28,
        frontHighlightAlpha: CGFloat = 0.42,
        frontBorderAlpha: CGFloat = 0.14,
        noiseOpacity: CGFloat = 0.04,
        noiseSeed: UInt64 = 1301,
        decorateBack: ((CGContext, CGPath) -> Void)? = nil,
        decorateSheet: ((CGContext, CGRect) -> Void)? = nil,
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
            colors: backColors,
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        decorateBack?(ctx, back)
        if noiseOpacity > 0 {
            addSubtleNoise(ctx, rect: backRect, opacity: noiseOpacity, seed: noiseSeed)
        }
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: backRimAlpha)
        if isLight {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Peeking travel document / insert sheet
        if let tint = sheetTint {
            let sheetRect = CGRect(
                x: 120,
                y: folderFrontTop - (sheetHeight - 36),
                width: 784,
                height: sheetHeight
            )
            drawPaperSheet(ctx, rect: sheetRect, tint: tint, corner: sheetCorner)
            if let decorateSheet {
                let sheetPath = CGPath(roundedRect: sheetRect, cornerWidth: sheetCorner, cornerHeight: sheetCorner, transform: nil)
                ctx.saveGState()
                ctx.addPath(sheetPath)
                ctx.clip()
                decorateSheet(ctx, sheetRect)
                ctx.restoreGState()
            }
            if isLight {
                ctx.saveGState()
                let sheetPath = CGPath(roundedRect: sheetRect, cornerWidth: sheetCorner, cornerHeight: sheetCorner, transform: nil)
                ctx.addPath(sheetPath)
                ctx.setStrokeColor(RGB(0x000000, alpha: 0.06).cg)
                ctx.setLineWidth(1.5)
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        // Front plate shadow
        drawFrontDropShadow(ctx, front: front)

        // Front plate artwork
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: frontColors,
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        decorateFront(ctx, front)
        if noiseOpacity > 0 {
            addSubtleNoise(ctx, rect: frontRect, opacity: noiseOpacity, seed: noiseSeed &+ 77)
        }
        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: frontHighlightAlpha, borderAlpha: frontBorderAlpha)
        if isLight {
            ctx.saveGState()
            ctx.addPath(front)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        return ctx.makeImage()!
    }

    private static func strokeGoldFoil(
        _ ctx: CGContext,
        path: CGPath,
        lineWidth: CGFloat,
        bounds: CGRect
    ) {
        ctx.saveGState()
        ctx.setLineWidth(lineWidth)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.addPath(path)
        ctx.replacePathWithStrokedPath()
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFF3C4), RGB(0xE0B14A), RGB(0xA4741D), RGB(0xF5D276)],
            locations: [0.0, 0.35, 0.72, 1.0],
            start: CGPoint(x: bounds.minX, y: bounds.maxY),
            end: CGPoint(x: bounds.maxX, y: bounds.minY)
        )
        ctx.restoreGState()
    }

    private static func fillGoldFoil(_ ctx: CGContext, path: CGPath, bounds: CGRect) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFF4C8), RGB(0xE3B44E), RGB(0xB37E20), RGB(0xF1C96A)],
            locations: [0.0, 0.36, 0.72, 1.0],
            start: CGPoint(x: bounds.minX, y: bounds.maxY),
            end: CGPoint(x: bounds.maxX, y: bounds.minY)
        )
        ctx.restoreGState()
    }

    private static func drawCloudPuff(_ ctx: CGContext, center: CGPoint, scale: CGFloat, tint: RGB) {
        let circles: [(CGFloat, CGFloat, CGFloat)] = [
            (-54, -8, 34),
            (-22, 14, 42),
            (18, 18, 46),
            (58, -4, 34),
            (0, -14, 40),
        ]
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.scaleBy(x: scale, y: scale)
        ctx.setFillColor(tint.cg)
        for c in circles {
            ctx.addEllipse(in: CGRect(x: c.0 - c.2, y: c.1 - c.2, width: c.2 * 2, height: c.2 * 2))
        }
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawPineTree(_ ctx: CGContext, baseX: CGFloat, baseY: CGFloat, height: CGFloat, width: CGFloat, color: RGB) {
        let p = CGMutablePath()
        // Trunk
        let tw = width * 0.14
        p.addRect(CGRect(x: baseX - tw / 2, y: baseY - height * 0.04, width: tw, height: height * 0.16))
        // Three layered conifer tiers
        let tiers: [(bottom: CGFloat, top: CGFloat, halfW: CGFloat)] = [
            (0.10, 0.50, 0.52),
            (0.32, 0.74, 0.42),
            (0.56, 1.00, 0.30),
        ]
        for t in tiers {
            p.move(to: CGPoint(x: baseX, y: baseY + height * t.top))
            p.addLine(to: CGPoint(x: baseX - width * t.halfW, y: baseY + height * t.bottom))
            p.addLine(to: CGPoint(x: baseX + width * t.halfW, y: baseY + height * t.bottom))
            p.closeSubpath()
        }
        ctx.saveGState()
        ctx.addPath(p)
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawSevenSegmentDigit(_ ctx: CGContext, digit: Int, origin: CGPoint, width: CGFloat, height: CGFloat, thickness: CGFloat, color: RGB) {
        let segments: [Int: [Int]] = [
            0: [0, 1, 2, 3, 4, 5],
            1: [1, 2],
            2: [0, 1, 6, 4, 3],
            3: [0, 1, 6, 2, 3],
            4: [5, 6, 1, 2],
            5: [0, 5, 6, 2, 3],
            6: [0, 5, 4, 3, 2, 6],
            7: [0, 1, 2],
            8: [0, 1, 2, 3, 4, 5, 6],
            9: [0, 1, 2, 3, 5, 6],
        ]
        let active = Set(segments[digit] ?? [])
        let gap = thickness * 0.35
        let halfH = height / 2
        let rects: [CGRect] = [
            CGRect(x: origin.x + gap, y: origin.y + height - thickness, width: width - gap * 2, height: thickness), // 0 top
            CGRect(x: origin.x + width - thickness, y: origin.y + halfH + gap * 0.4, width: thickness, height: halfH - thickness * 0.7), // 1 top-right
            CGRect(x: origin.x + width - thickness, y: origin.y + thickness * 0.5, width: thickness, height: halfH - thickness * 0.7), // 2 bottom-right
            CGRect(x: origin.x + gap, y: origin.y, width: width - gap * 2, height: thickness), // 3 bottom
            CGRect(x: origin.x, y: origin.y + thickness * 0.5, width: thickness, height: halfH - thickness * 0.7), // 4 bottom-left
            CGRect(x: origin.x, y: origin.y + halfH + gap * 0.4, width: thickness, height: halfH - thickness * 0.7), // 5 top-left
            CGRect(x: origin.x + gap, y: origin.y + halfH - thickness / 2, width: width - gap * 2, height: thickness), // 6 middle
        ]
        ctx.saveGState()
        for idx in 0..<rects.count {
            let r = rects[idx]
            let path = CGPath(roundedRect: r, cornerWidth: thickness / 2, cornerHeight: thickness / 2, transform: nil)
            ctx.addPath(path)
            ctx.setFillColor(active.contains(idx) ? color.cg : color.alpha(0.08).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()
    }

    // MARK: - 1. Passport (Deep Navy Leather + Gold Globe Crest)

    private static func renderPassport() -> CGImage {
        makeTravelFolder(
            backColors: [RGB(0x162749), RGB(0x0D1932)],
            frontColors: [RGB(0x1E3560), RGB(0x122243), RGB(0x0B152B)],
            sheetTint: RGB(0xF8F1E1),
            backRimAlpha: 0.22,
            frontHighlightAlpha: 0.28,
            frontBorderAlpha: 0.14,
            noiseOpacity: 0.04,
            noiseSeed: 1311,
            decorateBack: { ctx, _ in
                drawPebbleLeatherTexture(ctx, rect: backRect, opacity: 0.20, seed: 1312)
            },
            decorateSheet: { ctx, r in
                // Faint red & blue visa stamp rings peeking on passport page
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xB9424B, alpha: 0.36).cg)
                ctx.setLineWidth(2.4)
                ctx.addEllipse(in: CGRect(x: r.minX + 74, y: r.maxY - 62, width: 66, height: 42))
                ctx.strokePath()
                ctx.setStrokeColor(RGB(0x2F5E9C, alpha: 0.30).cg)
                ctx.addRect(CGRect(x: r.maxX - 180, y: r.maxY - 46, width: 92, height: 34))
                ctx.strokePath()
                ctx.restoreGState()
            },
            decorateFront: { ctx, _ in
                // Diagonal leather light sheen
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x3D62A3, alpha: 0.34), RGB(0x1E3560, alpha: 0.0)],
                    center: CGPoint(x: 340, y: 610),
                    radius: 520
                )
                drawPebbleLeatherTexture(ctx, rect: frontRect, opacity: 0.24, seed: 1313)

                // Recessed antique gold perimeter stitching
                drawStitching(
                    ctx,
                    rect: frontRect.insetBy(dx: 28, dy: 28),
                    cornerRadius: 38,
                    color: RGB(0xD4AF5A, alpha: 0.62),
                    lineWidth: 3.5,
                    dash: [12, 9]
                )

                // Subtle embossed vertical spine crease near left edge
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x000000, alpha: 0.22), RGB(0xFFFFFF, alpha: 0.06), RGB(0x000000, alpha: 0.0)],
                    start: CGPoint(x: folderLeft + 56, y: 432),
                    end: CGPoint(x: folderLeft + 104, y: 432)
                )

                // Gold foil hero crest centered slightly high to balance biometric mark below
                let globeCenter = CGPoint(x: 512, y: 468)
                let globeR: CGFloat = 122
                let foilBounds = CGRect(x: globeCenter.x - 165, y: 248, width: 330, height: 365)

                // Embossed shadow beneath gold foil
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: RGB(0x000000, alpha: 0.55).cg)
                ctx.setStrokeColor(RGB(0xD4A23D).cg)
                ctx.addEllipse(in: CGRect(x: globeCenter.x - globeR, y: globeCenter.y - globeR, width: globeR * 2, height: globeR * 2))
                ctx.setLineWidth(7.5)
                ctx.strokePath()
                ctx.restoreGState()

                // Outer delicate beaded crest ring
                let outerRing = CGPath(ellipseIn: CGRect(x: globeCenter.x - (globeR + 24), y: globeCenter.y - (globeR + 24), width: (globeR + 24) * 2, height: (globeR + 24) * 2), transform: nil)
                strokeGoldFoil(ctx, path: outerRing, lineWidth: 2.2, bounds: foilBounds)

                // Subtle gold corner ticks around crest
                let dotPath = CGMutablePath()
                for i in 0..<24 {
                    let a = CGFloat(i) * (.pi * 2 / 24)
                    let px = globeCenter.x + cos(a) * (globeR + 24)
                    let py = globeCenter.y + sin(a) * (globeR + 24)
                    if i % 2 == 0 {
                        dotPath.addEllipse(in: CGRect(x: px - 3.2, y: py - 3.2, width: 6.4, height: 6.4))
                    }
                }
                fillGoldFoil(ctx, path: dotPath, bounds: foilBounds)

                // Globe outline + meridians + parallels
                let globeLines = CGMutablePath()
                globeLines.addEllipse(in: CGRect(x: globeCenter.x - globeR, y: globeCenter.y - globeR, width: globeR * 2, height: globeR * 2))
                // Vertical central meridian
                globeLines.move(to: CGPoint(x: globeCenter.x, y: globeCenter.y - globeR))
                globeLines.addLine(to: CGPoint(x: globeCenter.x, y: globeCenter.y + globeR))
                // Inner longitude ellipses
                for rx: CGFloat in [46, 88] {
                    globeLines.addEllipse(in: CGRect(x: globeCenter.x - rx, y: globeCenter.y - globeR, width: rx * 2, height: globeR * 2))
                }
                // Equator & latitude arcs
                globeLines.move(to: CGPoint(x: globeCenter.x - globeR, y: globeCenter.y))
                globeLines.addLine(to: CGPoint(x: globeCenter.x + globeR, y: globeCenter.y))
                for latY: CGFloat in [-56, 56] {
                    let halfW = sqrt(max(0, globeR * globeR - latY * latY))
                    globeLines.move(to: CGPoint(x: globeCenter.x - halfW, y: globeCenter.y + latY))
                    globeLines.addQuadCurve(
                        to: CGPoint(x: globeCenter.x + halfW, y: globeCenter.y + latY),
                        control: CGPoint(x: globeCenter.x, y: globeCenter.y + latY + (latY > 0 ? -18 : 18))
                    )
                }
                strokeGoldFoil(ctx, path: globeLines, lineWidth: 5.5, bounds: foilBounds)

                // Subtle solid inner gold sheen inside globe
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: globeCenter.x - globeR + 4, y: globeCenter.y - globeR + 4, width: (globeR - 4) * 2, height: (globeR - 4) * 2))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xF5D276, alpha: 0.14), RGB(0xE0B14A, alpha: 0.0)],
                    center: CGPoint(x: globeCenter.x - 28, y: globeCenter.y + 38),
                    radius: globeR * 1.15
                )
                ctx.restoreGState()

                // Sleek header rule bars above globe (representing "PASSPORT" band cleanly without font issues)
                let topBars = CGMutablePath()
                topBars.addRoundedRect(in: CGRect(x: 378, y: 618, width: 268, height: 10), cornerWidth: 5, cornerHeight: 5)
                fillGoldFoil(ctx, path: topBars, bounds: foilBounds)

                // E-Passport biometric chip emblem below globe
                let chipRect = CGRect(x: 454, y: 256, width: 116, height: 56)
                let chipPath = CGMutablePath()
                chipPath.addRect(chipRect)
                chipPath.move(to: CGPoint(x: chipRect.minX, y: chipRect.midY))
                chipPath.addLine(to: CGPoint(x: chipRect.midX - 18, y: chipRect.midY))
                chipPath.move(to: CGPoint(x: chipRect.midX + 18, y: chipRect.midY))
                chipPath.addLine(to: CGPoint(x: chipRect.maxX, y: chipRect.midY))
                chipPath.addEllipse(in: CGRect(x: chipRect.midX - 18, y: chipRect.midY - 18, width: 36, height: 36))
                strokeGoldFoil(ctx, path: chipPath, lineWidth: 6.0, bounds: foilBounds)

                // Decorative bottom flanking bars
                let bottomBars = CGMutablePath()
                bottomBars.addRoundedRect(in: CGRect(x: 372, y: 279, width: 58, height: 9), cornerWidth: 4.5, cornerHeight: 4.5)
                bottomBars.addRoundedRect(in: CGRect(x: 594, y: 279, width: 58, height: 9), cornerWidth: 4.5, cornerHeight: 4.5)
                fillGoldFoil(ctx, path: bottomBars, bounds: foilBounds)
            }
        )
    }

    // MARK: - 2. Flights (Sky Gradient + Crisp Plane & Route Arc)

    private static func renderFlights() -> CGImage {
        makeTravelFolder(
            backColors: [RGB(0x2878C9), RGB(0x1B5EA3)],
            frontColors: [RGB(0x2F93EC), RGB(0x76C4F8), RGB(0xD8F1FF)],
            sheetTint: RGB(0xFDFDFE),
            isLight: true,
            backRimAlpha: 0.34,
            frontHighlightAlpha: 0.56,
            frontBorderAlpha: 0.24,
            noiseOpacity: 0.025,
            noiseSeed: 1321,
            decorateSheet: { ctx, r in
                // Crisp boarding pass stub barcode + tear line
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x2563A8, alpha: 0.28).cg)
                ctx.setLineWidth(2.0)
                ctx.setLineDash(phase: 0, lengths: [6, 6])
                ctx.move(to: CGPoint(x: r.maxX - 196, y: r.minY + 12))
                ctx.addLine(to: CGPoint(x: r.maxX - 196, y: r.maxY - 12))
                ctx.strokePath()
                ctx.setLineDash(phase: 0, lengths: [])
                ctx.setFillColor(RGB(0x1C3B66, alpha: 0.22).cg)
                var bx = r.maxX - 168
                let widths: [CGFloat] = [4, 2, 6, 2, 3, 5, 2, 4, 2, 7, 3, 2, 5, 3, 4]
                for w in widths {
                    ctx.fill(CGRect(x: bx, y: r.maxY - 40, width: w, height: 24))
                    bx += w + 4
                }
                ctx.restoreGState()
            },
            decorateFront: { ctx, _ in
                // Soft sun glow high left
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.42), RGB(0xFFFFFF, alpha: 0.0)],
                    center: CGPoint(x: 240, y: 615),
                    radius: 340
                )

                // Layered airy cloud banks along the bottom horizon
                drawCloudPuff(ctx, center: CGPoint(x: 210, y: 230), scale: 1.55, tint: RGB(0xFFFFFF, alpha: 0.56))
                drawCloudPuff(ctx, center: CGPoint(x: 785, y: 265), scale: 1.40, tint: RGB(0xFFFFFF, alpha: 0.50))
                drawCloudPuff(ctx, center: CGPoint(x: 520, y: 185), scale: 1.85, tint: RGB(0xFFFFFF, alpha: 0.72))
                drawCloudPuff(ctx, center: CGPoint(x: 165, y: 175), scale: 1.35, tint: RGB(0xFFFFFF, alpha: 0.85))
                drawCloudPuff(ctx, center: CGPoint(x: 840, y: 182), scale: 1.50, tint: RGB(0xFFFFFF, alpha: 0.82))

                // Soft horizon cloud floor
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.0), RGB(0xFFFFFF, alpha: 0.88)],
                    start: CGPoint(x: 512, y: 248),
                    end: CGPoint(x: 512, y: 148)
                )

                // Great-circle dashed route arc
                let p0 = CGPoint(x: 214, y: 294)
                let ctrl = CGPoint(x: 468, y: 584)
                let p1 = CGPoint(x: 808, y: 512)

                let arc = CGMutablePath()
                arc.move(to: p0)
                arc.addQuadCurve(to: p1, control: ctrl)

                ctx.saveGState()
                ctx.addPath(arc)
                ctx.setStrokeColor(RGB(0x0D4275, alpha: 0.16).cg)
                ctx.setLineWidth(14)
                ctx.setLineCap(.round)
                ctx.setLineDash(phase: 0, lengths: [16, 18])
                ctx.strokePath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(arc)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.96).cg)
                ctx.setLineWidth(7.5)
                ctx.setLineCap(.round)
                ctx.setLineDash(phase: 0, lengths: [16, 18])
                ctx.strokePath()
                ctx.restoreGState()

                // Origin node (bottom left)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 8, color: RGB(0x0D4275, alpha: 0.25).cg)
                ctx.addEllipse(in: CGRect(x: p0.x - 18, y: p0.y - 18, width: 36, height: 36))
                ctx.setFillColor(RGB(0xFFFFFF).cg)
                ctx.fillPath()
                ctx.restoreGState()
                ctx.addEllipse(in: CGRect(x: p0.x - 10, y: p0.y - 10, width: 20, height: 20))
                ctx.setFillColor(RGB(0x1E74C9).cg)
                ctx.fillPath()

                // Destination beacon ring (upper right)
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: p1.x - 32, y: p1.y - 32, width: 64, height: 64))
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.26).cg)
                ctx.fillPath()
                ctx.addEllipse(in: CGRect(x: p1.x - 19, y: p1.y - 19, width: 38, height: 38))
                ctx.setFillColor(RGB(0xFFFFFF).cg)
                ctx.fillPath()
                ctx.addEllipse(in: CGRect(x: p1.x - 11, y: p1.y - 11, width: 22, height: 22))
                ctx.setFillColor(RGB(0xFF6B4A).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Point on quadratic curve at t = 0.54 for sleek airplane
                let t: CGFloat = 0.54
                let mt = 1 - t
                let px = mt * mt * p0.x + 2 * mt * t * ctrl.x + t * t * p1.x
                let py = mt * mt * p0.y + 2 * mt * t * ctrl.y + t * t * p1.y
                let tx = 2 * mt * (ctrl.x - p0.x) + 2 * t * (p1.x - ctrl.x)
                let ty = 2 * mt * (ctrl.y - p0.y) + 2 * t * (p1.y - ctrl.y)
                let angle = atan2(ty, tx)

                // Contrail fading behind jet
                ctx.saveGState()
                ctx.translateBy(x: px, y: py)
                ctx.rotate(by: angle)
                let contrailRect = CGRect(x: -245, y: -6, width: 170, height: 12)
                ctx.saveGState()
                ctx.addPath(CGPath(roundedRect: contrailRect, cornerWidth: 6, cornerHeight: 6, transform: nil))
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.0), RGB(0xFFFFFF, alpha: 0.80)],
                    start: CGPoint(x: -245, y: 0),
                    end: CGPoint(x: -75, y: 0)
                )
                ctx.restoreGState()

                // Crisp sculpted commercial jet silhouette pointing along +X
                let jet = CGMutablePath()
                // Nose to upper wing
                jet.move(to: CGPoint(x: 112, y: 0))
                jet.addCurve(to: CGPoint(x: 56, y: 17), control1: CGPoint(x: 108, y: 12), control2: CGPoint(x: 84, y: 17))
                jet.addLine(to: CGPoint(x: 24, y: 18))
                // Upper swept wing
                jet.addLine(to: CGPoint(x: -44, y: 108))
                jet.addQuadCurve(to: CGPoint(x: -66, y: 106), control: CGPoint(x: -58, y: 112))
                jet.addLine(to: CGPoint(x: -24, y: 16))
                // Upper tail & stabilizer
                jet.addLine(to: CGPoint(x: -78, y: 13))
                jet.addLine(to: CGPoint(x: -108, y: 46))
                jet.addLine(to: CGPoint(x: -124, y: 44))
                jet.addLine(to: CGPoint(x: -104, y: 6))
                jet.addLine(to: CGPoint(x: -112, y: 0))
                // Lower stabilizer & tail
                jet.addLine(to: CGPoint(x: -104, y: -6))
                jet.addLine(to: CGPoint(x: -124, y: -44))
                jet.addLine(to: CGPoint(x: -108, y: -46))
                jet.addLine(to: CGPoint(x: -78, y: -13))
                // Lower swept wing
                jet.addLine(to: CGPoint(x: -24, y: -16))
                jet.addLine(to: CGPoint(x: -66, y: -106))
                jet.addQuadCurve(to: CGPoint(x: -44, y: -108), control: CGPoint(x: -58, y: -112))
                jet.addLine(to: CGPoint(x: 24, y: -18))
                jet.addLine(to: CGPoint(x: 56, y: -17))
                jet.addCurve(to: CGPoint(x: 112, y: 0), control1: CGPoint(x: 84, y: -17), control2: CGPoint(x: 108, y: -12))
                jet.closeSubpath()

                // Airplane drop shadow
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: -6, height: -18), blur: 18, color: RGB(0x0D4275, alpha: 0.30).cg)
                ctx.addPath(jet)
                ctx.setFillColor(RGB(0xFFFFFF).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Two-tone sculpted fuselage shading
                ctx.saveGState()
                ctx.addPath(jet)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xEEF5FC), RGB(0xC6D8EC)],
                    locations: [0.0, 0.55, 1.0],
                    start: CGPoint(x: 0, y: 90),
                    end: CGPoint(x: 0, y: -90)
                )
                // Subtle cockpit windscreen visor
                ctx.addArc(center: CGPoint(x: 78, y: 0), radius: 13, startAngle: -0.9, endAngle: 0.9, clockwise: false)
                ctx.setStrokeColor(RGB(0x1E4B7A, alpha: 0.72).cg)
                ctx.setLineWidth(5.5)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                ctx.restoreGState()
            }
        )
    }

    // MARK: - 3. Road Trip (Desert Highway + Sunset)

    private static func renderRoadTrip() -> CGImage {
        makeTravelFolder(
            backColors: [RGB(0x3B234A), RGB(0x6D3252)],
            frontColors: [RGB(0x311B48), RGB(0xAE4158), RGB(0xF58A44), RGB(0xFFD075)],
            sheetTint: RGB(0xF9ECD6),
            backRimAlpha: 0.28,
            frontHighlightAlpha: 0.36,
            frontBorderAlpha: 0.14,
            noiseOpacity: 0.035,
            noiseSeed: 1331,
            decorateSheet: { ctx, r in
                // Warm road-map highway curve peeking out
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xCC6B34, alpha: 0.35).cg)
                ctx.setLineWidth(4.5)
                ctx.move(to: CGPoint(x: r.minX + 120, y: r.minY))
                ctx.addCurve(to: CGPoint(x: r.minX + 340, y: r.maxY), control1: CGPoint(x: r.minX + 180, y: r.midY), control2: CGPoint(x: r.minX + 240, y: r.maxY - 22))
                ctx.strokePath()
                ctx.restoreGState()
            },
            decorateFront: { ctx, _ in
                // Rich twilight-to-amber sky gradient (override default 4-stop locations)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x2B1942), RGB(0x9E3958), RGB(0xEE7842), RGB(0xFFD47A)],
                    locations: [0.0, 0.34, 0.62, 0.78],
                    start: CGPoint(x: 512, y: folderFrontTop),
                    end: CGPoint(x: 512, y: 260)
                )

                // Scattered dusk stars in upper purple sky
                let stars: [(CGFloat, CGFloat, CGFloat)] = [
                    (200, 650, 3.0), (295, 672, 2.2), (680, 660, 2.8),
                    (785, 635, 3.4), (840, 674, 2.0), (415, 682, 2.0), (595, 628, 2.2),
                ]
                ctx.setFillColor(RGB(0xFFF6D6, alpha: 0.80).cg)
                for s in stars {
                    ctx.addEllipse(in: CGRect(x: s.0 - s.2, y: s.1 - s.2, width: s.2 * 2, height: s.2 * 2))
                }
                ctx.fillPath()

                // Atmospheric sun halo
                let sunCenter = CGPoint(x: 512, y: 392)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFE29A, alpha: 0.56), RGB(0xF57C3A, alpha: 0.16), RGB(0xF57C3A, alpha: 0.0)],
                    center: sunCenter,
                    radius: 265
                )

                // Banded retro-warm desert sun disc
                let sunR: CGFloat = 112
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: sunCenter.x - sunR, y: sunCenter.y - sunR, width: sunR * 2, height: sunR * 2))
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFF2B2), RGB(0xFFB347), RGB(0xF25F38)],
                    start: CGPoint(x: 512, y: sunCenter.y + sunR),
                    end: CGPoint(x: 512, y: sunCenter.y - sunR)
                )
                // Clean sunset heat haze slice lines near bottom of disc
                let slices: [(CGFloat, CGFloat)] = [(360, 5), (344, 7), (326, 10)]
                for (yy, h) in slices {
                    ctx.setFillColor(RGB(0xC95248, alpha: 0.35).cg)
                    ctx.fill(CGRect(x: sunCenter.x - sunR, y: yy, width: sunR * 2, height: h))
                }
                ctx.restoreGState()

                // Distant mauve ridge
                let farMesa = CGMutablePath()
                farMesa.move(to: CGPoint(x: folderLeft, y: 310))
                farMesa.addLine(to: CGPoint(x: 160, y: 395))
                farMesa.addLine(to: CGPoint(x: 268, y: 395))
                farMesa.addLine(to: CGPoint(x: 326, y: 344))
                farMesa.addLine(to: CGPoint(x: 416, y: 342))
                farMesa.addLine(to: CGPoint(x: 482, y: 332))
                farMesa.addLine(to: CGPoint(x: 610, y: 336))
                farMesa.addLine(to: CGPoint(x: 690, y: 355))
                farMesa.addLine(to: CGPoint(x: 750, y: 404))
                farMesa.addLine(to: CGPoint(x: 842, y: 404))
                farMesa.addLine(to: CGPoint(x: folderRight, y: 348))
                farMesa.addLine(to: CGPoint(x: folderRight, y: folderBottom))
                farMesa.addLine(to: CGPoint(x: folderLeft, y: folderBottom))
                farMesa.closeSubpath()
                ctx.saveGState()
                ctx.addPath(farMesa)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x7B2F4A), RGB(0x471B36)],
                    start: CGPoint(x: 512, y: 404),
                    end: CGPoint(x: 512, y: 280)
                )
                ctx.restoreGState()

                // Foreground warm terracotta desert floor
                let desertFloor = CGMutablePath()
                desertFloor.move(to: CGPoint(x: folderLeft, y: 330))
                desertFloor.addQuadCurve(to: CGPoint(x: 512, y: 336), control: CGPoint(x: 290, y: 354))
                desertFloor.addQuadCurve(to: CGPoint(x: folderRight, y: 332), control: CGPoint(x: 730, y: 352))
                desertFloor.addLine(to: CGPoint(x: folderRight, y: folderBottom))
                desertFloor.addLine(to: CGPoint(x: folderLeft, y: folderBottom))
                desertFloor.closeSubpath()
                ctx.saveGState()
                ctx.addPath(desertFloor)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xB84A30), RGB(0x6D2520), RGB(0x361217)],
                    start: CGPoint(x: 512, y: 350),
                    end: CGPoint(x: 512, y: folderBottom)
                )
                ctx.restoreGState()

                // Perspective asphalt desert highway
                let vp = CGPoint(x: 512, y: 336)
                let road = CGMutablePath()
                road.move(to: CGPoint(x: vp.x - 10, y: vp.y))
                road.addLine(to: CGPoint(x: vp.x + 10, y: vp.y))
                road.addLine(to: CGPoint(x: 728, y: folderBottom))
                road.addLine(to: CGPoint(x: 296, y: folderBottom))
                road.closeSubpath()
                ctx.saveGState()
                ctx.addPath(road)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x3A2538), RGB(0x201926), RGB(0x131018)],
                    start: CGPoint(x: 512, y: vp.y),
                    end: CGPoint(x: 512, y: folderBottom)
                )
                // Warm golden sun reflection grazing horizon asphalt
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFB357, alpha: 0.34), RGB(0xFFB357, alpha: 0.0)],
                    center: CGPoint(x: 512, y: vp.y - 8),
                    radius: 130
                )
                ctx.restoreGState()

                // Highway outer shoulder lines
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xF6D8A4, alpha: 0.56).cg)
                ctx.setLineWidth(4.5)
                ctx.move(to: CGPoint(x: vp.x - 9, y: vp.y))
                ctx.addLine(to: CGPoint(x: 316, y: folderBottom))
                ctx.move(to: CGPoint(x: vp.x + 9, y: vp.y))
                ctx.addLine(to: CGPoint(x: 708, y: folderBottom))
                ctx.strokePath()
                ctx.restoreGState()

                // Perspective dashed amber center divider stripes
                let dashes: [(yTop: CGFloat, yBot: CGFloat, halfTop: CGFloat, halfBot: CGFloat)] = [
                    (324, 314, 1.5, 2.0),
                    (300, 282, 2.4, 3.3),
                    (260, 232, 4.0, 5.4),
                    (204, 160, 6.2, 8.2),
                ]
                ctx.saveGState()
                ctx.setFillColor(RGB(0xFFD266).cg)
                for d in dashes {
                    let sPath = CGMutablePath()
                    sPath.move(to: CGPoint(x: 512 - d.halfTop, y: d.yTop))
                    sPath.addLine(to: CGPoint(x: 512 + d.halfTop, y: d.yTop))
                    sPath.addLine(to: CGPoint(x: 512 + d.halfBot, y: d.yBot))
                    sPath.addLine(to: CGPoint(x: 512 - d.halfBot, y: d.yBot))
                    sPath.closeSubpath()
                    ctx.addPath(sPath)
                    ctx.fillPath()
                }
                ctx.restoreGState()

                // Foreground saguaro cactus silhouettes for unmistakable road-trip vibe
                func drawSaguaro(x: CGFloat, baseY: CGFloat, scale: CGFloat) {
                    ctx.saveGState()
                    ctx.translateBy(x: x, y: baseY)
                    ctx.scaleBy(x: scale, y: scale)
                    ctx.setStrokeColor(RGB(0x240C14).cg)
                    ctx.setLineCap(.round)
                    ctx.setLineJoin(.round)
                    // Main trunk
                    ctx.setLineWidth(18)
                    ctx.move(to: CGPoint(x: 0, y: 0))
                    ctx.addLine(to: CGPoint(x: 0, y: 120))
                    ctx.strokePath()
                    // Left arm
                    ctx.setLineWidth(13)
                    ctx.move(to: CGPoint(x: -2, y: 50))
                    ctx.addQuadCurve(to: CGPoint(x: -32, y: 62), control: CGPoint(x: -32, y: 50))
                    ctx.addLine(to: CGPoint(x: -32, y: 92))
                    // Right arm
                    ctx.move(to: CGPoint(x: 2, y: 66))
                    ctx.addQuadCurve(to: CGPoint(x: 30, y: 78), control: CGPoint(x: 30, y: 66))
                    ctx.addLine(to: CGPoint(x: 30, y: 108))
                    ctx.strokePath()
                    ctx.restoreGState()
                }
                drawSaguaro(x: 192, baseY: 224, scale: 1.0)
                drawSaguaro(x: 826, baseY: 244, scale: 0.78)
            }
        )
    }

    // MARK: - 4. Superbike (Carbon / Crimson Speedometer Arc)

    private static func renderSuperbike() -> CGImage {
        makeTravelFolder(
            backColors: [RGB(0x22252D), RGB(0x111318)],
            frontColors: [RGB(0x232731), RGB(0x14171E), RGB(0x0B0C10)],
            sheetTint: RGB(0xD8DCE2),
            backRimAlpha: 0.24,
            frontHighlightAlpha: 0.30,
            frontBorderAlpha: 0.16,
            noiseOpacity: 0.03,
            noiseSeed: 1341,
            decorateBack: { ctx, _ in
                drawCarbonWeave(ctx, rect: backRect, cellSize: 16, opacity: 0.20)
            },
            decorateSheet: { ctx, r in
                // Brushed anodized aluminum crimson racing strip peeking from inside
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xE83044), RGB(0xB3192B)],
                    start: CGPoint(x: r.minX + 60, y: r.maxY),
                    end: CGPoint(x: r.minX + 220, y: r.minY)
                )
                ctx.setFillColor(RGB(0xD8DCE2).cg)
                ctx.fill(CGRect(x: r.minX + 250, y: r.minY, width: r.width, height: r.height))
                ctx.setFillColor(RGB(0x1C1F26, alpha: 0.18).cg)
                ctx.fill(CGRect(x: r.minX + 226, y: r.minY, width: 12, height: r.height))
            },
            decorateFront: { ctx, _ in
                drawCarbonWeave(ctx, rect: frontRect, cellSize: 16, opacity: 0.28)

                // Diagonal racing crimson stripe cutting lower-right corner
                ctx.saveGState()
                let stripe = CGMutablePath()
                stripe.move(to: CGPoint(x: 690, y: folderBottom))
                stripe.addLine(to: CGPoint(x: 742, y: folderBottom))
                stripe.addLine(to: CGPoint(x: folderRight, y: 360))
                stripe.addLine(to: CGPoint(x: folderRight, y: 306))
                stripe.closeSubpath()
                ctx.addPath(stripe)
                ctx.setFillColor(RGB(0xE0283A, alpha: 0.85).cg)
                ctx.fillPath()
                let thinStripe = CGMutablePath()
                thinStripe.move(to: CGPoint(x: 656, y: folderBottom))
                thinStripe.addLine(to: CGPoint(x: 672, y: folderBottom))
                thinStripe.addLine(to: CGPoint(x: folderRight, y: 286))
                thinStripe.addLine(to: CGPoint(x: folderRight, y: 270))
                thinStripe.closeSubpath()
                ctx.addPath(thinStripe)
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.28).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Ambient crimson backlight halo behind tachometer
                let dialCenter = CGPoint(x: 512, y: 416)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF2E43, alpha: 0.28), RGB(0xFF2E43, alpha: 0.0)],
                    center: CGPoint(x: 575, y: 465),
                    radius: 280
                )

                // Machined gunmetal outer bezel ring
                let bezelR: CGFloat = 216
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x000000, alpha: 0.65).cg)
                ctx.addEllipse(in: CGRect(x: dialCenter.x - bezelR, y: dialCenter.y - bezelR, width: bezelR * 2, height: bezelR * 2))
                ctx.setFillColor(RGB(0x161920).cg)
                ctx.fillPath()
                ctx.restoreGState()

                let bezelRing = CGMutablePath()
                bezelRing.addEllipse(in: CGRect(x: dialCenter.x - bezelR, y: dialCenter.y - bezelR, width: bezelR * 2, height: bezelR * 2))
                ctx.saveGState()
                ctx.addPath(bezelRing)
                ctx.setLineWidth(12)
                ctx.replacePathWithStrokedPath()
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x6C7484), RGB(0x282C36), RGB(0x4E5563), RGB(0x171A21)],
                    start: CGPoint(x: dialCenter.x - bezelR, y: dialCenter.y + bezelR),
                    end: CGPoint(x: dialCenter.x + bezelR, y: dialCenter.y - bezelR)
                )
                ctx.restoreGState()

                // Recessed matte gauge face
                let faceR: CGFloat = 198
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: dialCenter.x - faceR, y: dialCenter.y - faceR, width: faceR * 2, height: faceR * 2))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x232732), RGB(0x101218), RGB(0x08090C)],
                    center: CGPoint(x: dialCenter.x, y: dialCenter.y + 42),
                    radius: faceR * 1.1
                )
                ctx.restoreGState()

                // Sweeping tach track: 215 deg (bottom-left) clockwise to -35 deg (bottom-right)
                let startDeg: CGFloat = 215
                let endDeg: CGFloat = -35
                let trackR: CGFloat = 166
                func pt(deg: CGFloat, r: CGFloat) -> CGPoint {
                    let rad = deg * .pi / 180
                    return CGPoint(x: dialCenter.x + cos(rad) * r, y: dialCenter.y + sin(rad) * r)
                }

                // Base inactive groove arc
                ctx.saveGState()
                ctx.addArc(center: dialCenter, radius: trackR, startAngle: startDeg * .pi / 180, endAngle: endDeg * .pi / 180, clockwise: true)
                ctx.setStrokeColor(RGB(0x2C3240).cg)
                ctx.setLineWidth(18)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                // Active RPM sweep: cool white-silver arc (215 -> 72)
                ctx.saveGState()
                ctx.addArc(center: dialCenter, radius: trackR, startAngle: 215 * .pi / 180, endAngle: 72 * .pi / 180, clockwise: true)
                ctx.setStrokeColor(RGB(0xEDF1F7).cg)
                ctx.setLineWidth(14)
                ctx.setLineCap(.butt)
                ctx.strokePath()
                ctx.restoreGState()

                // Amber transition arc (72 -> 30)
                ctx.saveGState()
                ctx.addArc(center: dialCenter, radius: trackR, startAngle: 72 * .pi / 180, endAngle: 30 * .pi / 180, clockwise: true)
                ctx.setStrokeColor(RGB(0xFF9F1C).cg)
                ctx.setLineWidth(14)
                ctx.setLineCap(.butt)
                ctx.strokePath()
                ctx.restoreGState()

                // Glowing crimson redline zone (30 -> -35)
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 16, color: RGB(0xFF283D, alpha: 0.78).cg)
                ctx.addArc(center: dialCenter, radius: trackR, startAngle: 30 * .pi / 180, endAngle: -35 * .pi / 180, clockwise: true)
                ctx.setStrokeColor(RGB(0xFF2940).cg)
                ctx.setLineWidth(16)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                // Radial calibration ticks
                let totalTicks = 24
                for i in 0...totalTicks {
                    let frac = CGFloat(i) / CGFloat(totalTicks)
                    let deg = startDeg + (endDeg - startDeg) * frac
                    let isMajor = i % 4 == 0
                    let inner = isMajor ? trackR - 30 : trackR - 22
                    let outer = trackR - 12
                    ctx.saveGState()
                    ctx.move(to: pt(deg: deg, r: inner))
                    ctx.addLine(to: pt(deg: deg, r: outer))
                    let inRedline = deg <= 30
                    ctx.setStrokeColor(inRedline ? RGB(0xFF3E52).cg : RGB(0xFFFFFF, alpha: isMajor ? 0.92 : 0.45).cg)
                    ctx.setLineWidth(isMajor ? 5.0 : 2.5)
                    ctx.setLineCap(.round)
                    ctx.strokePath()
                    ctx.restoreGState()
                }

                // Shift light indicator LED pips above center
                let ledColors: [RGB] = [RGB(0x30D158), RGB(0x30D158), RGB(0xFFD60A), RGB(0xFF9F0A), RGB(0xFF2940), RGB(0xFF2940)]
                for (i, c) in ledColors.enumerated() {
                    let lx = dialCenter.x - 50 + CGFloat(i) * 20
                    let ly = dialCenter.y + 84
                    ctx.saveGState()
                    ctx.setShadow(offset: .zero, blur: 6, color: c.alpha(0.75).cg)
                    ctx.addEllipse(in: CGRect(x: lx - 5.5, y: ly - 5.5, width: 11, height: 11))
                    ctx.setFillColor(c.cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Digital 7-segment speed readout "299" recessed near bottom of gauge
                let digits = [2, 9, 9]
                let digitW: CGFloat = 34
                let digitH: CGFloat = 56
                let spacing: CGFloat = 44
                let startX = dialCenter.x - (spacing * 2 + digitW) / 2
                for (idx, d) in digits.enumerated() {
                    drawSevenSegmentDigit(
                        ctx,
                        digit: d,
                        origin: CGPoint(x: startX + CGFloat(idx) * spacing, y: dialCenter.y - 122),
                        width: digitW,
                        height: digitH,
                        thickness: 6.5,
                        color: RGB(0xFFFFFF, alpha: 0.96)
                    )
                }

                // Sleek glowing crimson racing needle pointing near redline (~12 deg)
                let needleDeg: CGFloat = 14
                ctx.saveGState()
                ctx.translateBy(x: dialCenter.x, y: dialCenter.y)
                ctx.rotate(by: needleDeg * .pi / 180)
                ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x000000, alpha: 0.7).cg)
                let needle = CGMutablePath()
                needle.move(to: CGPoint(x: -36, y: -6))
                needle.addLine(to: CGPoint(x: 158, y: -2.2))
                needle.addLine(to: CGPoint(x: 158, y: 2.2))
                needle.addLine(to: CGPoint(x: -36, y: 6))
                needle.closeSubpath()
                ctx.addPath(needle)
                ctx.setFillColor(RGB(0xFF2B42).cg)
                ctx.fillPath()
                // Specular spine along needle
                ctx.move(to: CGPoint(x: -10, y: 0.5))
                ctx.addLine(to: CGPoint(x: 146, y: 0.5))
                ctx.setStrokeColor(RGB(0xFFD5DA, alpha: 0.7).cg)
                ctx.setLineWidth(1.5)
                ctx.strokePath()
                ctx.restoreGState()

                // Machined brushed aluminum center needle cap
                let capR: CGFloat = 28
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x000000, alpha: 0.65).cg)
                ctx.addEllipse(in: CGRect(x: dialCenter.x - capR, y: dialCenter.y - capR, width: capR * 2, height: capR * 2))
                ctx.setFillColor(RGB(0x454C59).cg)
                ctx.fillPath()
                ctx.restoreGState()
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: dialCenter.x - capR, y: dialCenter.y - capR, width: capR * 2, height: capR * 2))
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xA6B0C2), RGB(0x464C59), RGB(0x181B22)],
                    center: CGPoint(x: dialCenter.x - 8, y: dialCenter.y + 10),
                    radius: capR * 1.6
                )
                ctx.restoreGState()
                ctx.addEllipse(in: CGRect(x: dialCenter.x - 10, y: dialCenter.y - 10, width: 20, height: 20))
                ctx.setFillColor(RGB(0xFF2B42).cg)
                ctx.fillPath()
            }
        )
    }

    // MARK: - 5. Camping (Pine Dusk + Glowing Tent Triangle)

    private static func renderCamping() -> CGImage {
        makeTravelFolder(
            backColors: [RGB(0x132E3C), RGB(0x0B1E28)],
            frontColors: [RGB(0x0D2131), RGB(0x1F495B), RGB(0x326570)],
            sheetTint: RGB(0xF0E4CE),
            backRimAlpha: 0.24,
            frontHighlightAlpha: 0.30,
            frontBorderAlpha: 0.14,
            noiseOpacity: 0.04,
            noiseSeed: 1351,
            decorateSheet: { ctx, r in
                // Kraft journal faint horizontal lines
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x7B6448, alpha: 0.22).cg)
                ctx.setLineWidth(1.5)
                ctx.move(to: CGPoint(x: r.minX + 60, y: r.maxY - 26))
                ctx.addLine(to: CGPoint(x: r.maxX - 60, y: r.maxY - 26))
                ctx.strokePath()
                ctx.restoreGState()
            },
            decorateFront: { ctx, _ in
                // Stars across twilight pine sky
                let stars: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                    (178, 636, 3.2, 0.90), (264, 594, 2.2, 0.72), (344, 662, 2.8, 0.85),
                    (468, 630, 2.0, 0.65), (566, 658, 3.0, 0.86), (654, 588, 2.2, 0.68),
                    (828, 560, 2.5, 0.74), (218, 520, 1.8, 0.52), (420, 566, 2.0, 0.55),
                ]
                for s in stars {
                    ctx.setFillColor(RGB(0xFFF8E0, alpha: s.3).cg)
                    ctx.addEllipse(in: CGRect(x: s.0 - s.2, y: s.1 - s.2, width: s.2 * 2, height: s.2 * 2))
                    ctx.fillPath()
                }

                // Glowing thin crescent moon (upper right)
                let moonCenter = CGPoint(x: 758, y: 618)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFF3C8, alpha: 0.28), RGB(0xFFF3C8, alpha: 0.0)],
                    center: moonCenter,
                    radius: 95
                )
                ctx.saveGState()
                ctx.beginTransparencyLayer(auxiliaryInfo: nil)
                ctx.addEllipse(in: CGRect(x: moonCenter.x - 42, y: moonCenter.y - 42, width: 84, height: 84))
                ctx.setFillColor(RGB(0xFFF2C6).cg)
                ctx.fillPath()
                ctx.setBlendMode(.clear)
                ctx.addEllipse(in: CGRect(x: moonCenter.x - 24, y: moonCenter.y - 30, width: 76, height: 76))
                ctx.fillPath()
                ctx.endTransparencyLayer()
                ctx.restoreGState()

                // Distant moonlit mountain silhouettes
                let mtn = CGMutablePath()
                mtn.move(to: CGPoint(x: folderLeft, y: 315))
                mtn.addLine(to: CGPoint(x: 224, y: 458))
                mtn.addLine(to: CGPoint(x: 348, y: 382))
                mtn.addLine(to: CGPoint(x: 504, y: 486))
                mtn.addLine(to: CGPoint(x: 682, y: 374))
                mtn.addLine(to: CGPoint(x: 822, y: 448))
                mtn.addLine(to: CGPoint(x: folderRight, y: 360))
                mtn.addLine(to: CGPoint(x: folderRight, y: folderBottom))
                mtn.addLine(to: CGPoint(x: folderLeft, y: folderBottom))
                mtn.closeSubpath()
                ctx.saveGState()
                ctx.addPath(mtn)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x285566), RGB(0x163442)],
                    start: CGPoint(x: 512, y: 486),
                    end: CGPoint(x: 512, y: 240)
                )
                ctx.restoreGState()

                // Forest floor mound
                let ground = CGMutablePath()
                ground.move(to: CGPoint(x: folderLeft, y: 278))
                ground.addQuadCurve(to: CGPoint(x: folderRight, y: 278), control: CGPoint(x: 512, y: 318))
                ground.addLine(to: CGPoint(x: folderRight, y: folderBottom))
                ground.addLine(to: CGPoint(x: folderLeft, y: folderBottom))
                ground.closeSubpath()
                ctx.saveGState()
                ctx.addPath(ground)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x152F33), RGB(0x0B1B1F)],
                    start: CGPoint(x: 512, y: 312),
                    end: CGPoint(x: 512, y: folderBottom)
                )
                // Warm tent lantern spill on ground
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFA93A, alpha: 0.48), RGB(0xFF7B1F, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 262),
                    radius: 260
                )
                ctx.restoreGState()

                // Pine silhouettes framing both sides
                drawPineTree(ctx, baseX: 162, baseY: 262, height: 220, width: 108, color: RGB(0x0C2229))
                drawPineTree(ctx, baseX: 256, baseY: 268, height: 168, width: 84, color: RGB(0x112E36))
                drawPineTree(ctx, baseX: 778, baseY: 268, height: 186, width: 92, color: RGB(0x102B33))
                drawPineTree(ctx, baseX: 866, baseY: 258, height: 244, width: 118, color: RGB(0x0B1E25))

                // Soft lantern atmospheric halo behind tent
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFD26E, alpha: 0.34), RGB(0xFF9124, alpha: 0.0)],
                    center: CGPoint(x: 512, y: 332),
                    radius: 230
                )

                // Hero glowing A-frame expedition tent
                let apex = CGPoint(x: 512, y: 500)
                let tentBL = CGPoint(x: 342, y: 262)
                let tentBR = CGPoint(x: 682, y: 262)

                // Left & right taut guy-lines
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xA6C4C9, alpha: 0.50).cg)
                ctx.setLineWidth(2.6)
                ctx.move(to: CGPoint(x: apex.x - 10, y: apex.y - 12))
                ctx.addLine(to: CGPoint(x: 288, y: 258))
                ctx.move(to: CGPoint(x: apex.x + 10, y: apex.y - 12))
                ctx.addLine(to: CGPoint(x: 736, y: 258))
                ctx.strokePath()
                ctx.restoreGState()

                // Main tent triangle body
                let tent = CGMutablePath()
                tent.move(to: apex)
                tent.addLine(to: tentBR)
                tent.addQuadCurve(to: tentBL, control: CGPoint(x: 512, y: 254))
                tent.closeSubpath()

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: RGB(0x000000, alpha: 0.45).cg)
                ctx.addPath(tent)
                ctx.setFillColor(RGB(0xF59E2B).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(tent)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFF3B0), RGB(0xFFB338), RGB(0xC95918)],
                    center: CGPoint(x: 512, y: 318),
                    radius: 225
                )
                // Shaded side facet panel for 3D tent depth
                let shadePanel = CGMutablePath()
                shadePanel.move(to: apex)
                shadePanel.addLine(to: tentBR)
                shadePanel.addLine(to: CGPoint(x: 572, y: 256))
                shadePanel.closeSubpath()
                ctx.addPath(shadePanel)
                ctx.setFillColor(RGB(0x8C320E, alpha: 0.34).cg)
                ctx.fillPath()
                // Subtle left edge highlight facet
                let lightEdge = CGMutablePath()
                lightEdge.move(to: apex)
                lightEdge.addLine(to: tentBL)
                lightEdge.addLine(to: CGPoint(x: 428, y: 256))
                lightEdge.closeSubpath()
                ctx.addPath(lightEdge)
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.14).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Open zippered door flap glowing warmly
                let door = CGMutablePath()
                door.move(to: CGPoint(x: 512, y: 422))
                door.addLine(to: CGPoint(x: 560, y: 260))
                door.addLine(to: CGPoint(x: 464, y: 260))
                door.closeSubpath()
                ctx.saveGState()
                ctx.addPath(door)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF), RGB(0xFFE07D), RGB(0xF59020)],
                    center: CGPoint(x: 512, y: 316),
                    radius: 112
                )
                ctx.restoreGState()

                // Crisp dark zipper seam + tent stakes
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x5E2009, alpha: 0.65).cg)
                ctx.setLineWidth(4.0)
                ctx.setLineCap(.round)
                ctx.move(to: apex)
                ctx.addLine(to: CGPoint(x: 512, y: 422))
                ctx.move(to: CGPoint(x: 512, y: 422))
                ctx.addLine(to: CGPoint(x: 464, y: 260))
                ctx.move(to: CGPoint(x: 512, y: 422))
                ctx.addLine(to: CGPoint(x: 560, y: 260))
                ctx.strokePath()
                ctx.restoreGState()

                // Glowing ember sparks drifting into the dusk sky
                let embers: [(CGFloat, CGFloat, CGFloat)] = [
                    (592, 466, 3.5), (618, 514, 2.5), (438, 524, 2.4), (546, 550, 2.0),
                ]
                for e in embers {
                    ctx.setFillColor(RGB(0xFFD56E, alpha: 0.85).cg)
                    ctx.addEllipse(in: CGRect(x: e.0 - e.2, y: e.1 - e.2, width: e.2 * 2, height: e.2 * 2))
                    ctx.fillPath()
                }
            }
        )
    }

    // MARK: - 6. Coastal (Turquoise Wave Strata)

    private static func renderCoastal() -> CGImage {
        makeTravelFolder(
            backColors: [RGB(0x5BBAC9), RGB(0x288DA3)],
            frontColors: [RGB(0xDFF6F8), RGB(0xC2EEF2), RGB(0x0B566E)],
            sheetTint: RGB(0xF6F2E9),
            isLight: true,
            backRimAlpha: 0.36,
            frontHighlightAlpha: 0.54,
            frontBorderAlpha: 0.22,
            noiseOpacity: 0.025,
            noiseSeed: 1361,
            decorateSheet: { ctx, r in
                // Minimalist coastal sand postcard stripe
                ctx.setFillColor(RGB(0x2CA3B4, alpha: 0.22).cg)
                ctx.fill(CGRect(x: r.minX + 64, y: r.maxY - 28, width: 220, height: 10))
            },
            decorateFront: { ctx, _ in
                // Airy sunlit coastal sky
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xC5EFF5), RGB(0xEFFBFC)],
                    start: CGPoint(x: 512, y: folderFrontTop),
                    end: CGPoint(x: 512, y: 500)
                )

                // Warm sun orb hovering over horizon
                let sunCenter = CGPoint(x: 688, y: 604)
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFE9A8, alpha: 0.65), RGB(0xFFE9A8, alpha: 0.0)],
                    center: sunCenter,
                    radius: 170
                )
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: sunCenter.x - 52, y: sunCenter.y - 52, width: 104, height: 104))
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFF6C8), RGB(0xFFC96B)],
                    start: CGPoint(x: sunCenter.x, y: sunCenter.y + 52),
                    end: CGPoint(x: sunCenter.x, y: sunCenter.y - 52)
                )
                ctx.restoreGState()

                // Two delicate minimalist seabird silhouettes
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x1C6E82, alpha: 0.62).cg)
                ctx.setLineWidth(4.0)
                ctx.setLineCap(.round)
                let birds: [(CGFloat, CGFloat, CGFloat)] = [(274, 616, 1.0), (334, 646, 0.72)]
                for (bx, by, bs) in birds {
                    ctx.move(to: CGPoint(x: bx - 22 * bs, y: by - 4 * bs))
                    ctx.addQuadCurve(to: CGPoint(x: bx, y: by + 6 * bs), control: CGPoint(x: bx - 10 * bs, y: by + 12 * bs))
                    ctx.addQuadCurve(to: CGPoint(x: bx + 22 * bs, y: by - 4 * bs), control: CGPoint(x: bx + 10 * bs, y: by + 12 * bs))
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Layered sweeping turquoise wave strata
                let waves: [(baseY: CGFloat, amp: CGFloat, freq: CGFloat, phase: CGFloat, topCol: RGB, botCol: RGB, foamAlpha: CGFloat)] = [
                    (520, 22, 1.15, 0.2, RGB(0x88E1E4), RGB(0x49C4CE), 0.78),
                    (436, 30, 1.25, 1.4, RGB(0x43C6CE), RGB(0x1EA2B8), 0.88),
                    (352, 34, 1.15, 2.7, RGB(0x1C9EB4), RGB(0x107693), 0.90),
                    (268, 28, 1.35, 0.6, RGB(0x0E6F8C), RGB(0x094C66), 0.62),
                    (198, 20, 1.25, 2.0, RGB(0x084861), RGB(0x052F42), 0.36),
                ]
                for w in waves {
                    let wp = CGMutablePath()
                    let crest = CGMutablePath()
                    let steps = 48
                    for i in 0...steps {
                        let frac = CGFloat(i) / CGFloat(steps)
                        let x = folderLeft + (folderRight - folderLeft) * frac
                        let y = w.baseY + sin(frac * .pi * 2 * w.freq + w.phase) * w.amp
                        if i == 0 {
                            wp.move(to: CGPoint(x: x, y: y))
                            crest.move(to: CGPoint(x: x, y: y))
                        } else {
                            wp.addLine(to: CGPoint(x: x, y: y))
                            crest.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                    wp.addLine(to: CGPoint(x: folderRight, y: folderBottom))
                    wp.addLine(to: CGPoint(x: folderLeft, y: folderBottom))
                    wp.closeSubpath()

                    // Soft wave crest shadow separating strata
                    ctx.saveGState()
                    ctx.addPath(crest)
                    ctx.setStrokeColor(RGB(0x043040, alpha: 0.14).cg)
                    ctx.setLineWidth(14)
                    ctx.strokePath()
                    ctx.restoreGState()

                    ctx.saveGState()
                    ctx.addPath(wp)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [w.topCol, w.botCol],
                        start: CGPoint(x: 512, y: w.baseY + w.amp),
                        end: CGPoint(x: 512, y: w.baseY - 120)
                    )
                    ctx.restoreGState()

                    // Translucent seafoam ribbon along each crest
                    ctx.saveGState()
                    ctx.addPath(crest)
                    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: w.foamAlpha).cg)
                    ctx.setLineWidth(8.5)
                    ctx.setLineCap(.round)
                    ctx.strokePath()
                    ctx.restoreGState()
                }
            }
        )
    }

    // MARK: - 7. Mountains (Layered Alpine Peaks)

    private static func renderMountains() -> CGImage {
        makeTravelFolder(
            backColors: [RGB(0x7DA3C6), RGB(0x4F78A0)],
            frontColors: [RGB(0xB8D6EE), RGB(0xEAF4FC), RGB(0x1D3B46)],
            sheetTint: RGB(0xF6F9FC),
            isLight: true,
            backRimAlpha: 0.36,
            frontHighlightAlpha: 0.56,
            frontBorderAlpha: 0.22,
            noiseOpacity: 0.025,
            noiseSeed: 1371,
            decorateSheet: { ctx, r in
                // Crisp subtle glacier elevation tick line on peeking sheet
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x527DA3, alpha: 0.26).cg)
                ctx.setLineWidth(2.0)
                ctx.move(to: CGPoint(x: r.minX + 68, y: r.maxY - 28))
                ctx.addCurve(to: CGPoint(x: r.minX + 260, y: r.maxY - 22), control1: CGPoint(x: r.minX + 124, y: r.maxY - 40), control2: CGPoint(x: r.minX + 200, y: r.maxY - 10))
                ctx.strokePath()
                ctx.restoreGState()
            },
            decorateFront: { ctx, _ in
                // Crisp morning alpine sky
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x9DC4E6), RGB(0xDDEEF9), RGB(0xF6FAFE)],
                    start: CGPoint(x: 512, y: folderFrontTop),
                    end: CGPoint(x: 512, y: 340)
                )

                // Faint crisp morning sun glow
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.72), RGB(0xFFFFFF, alpha: 0.0)],
                    center: CGPoint(x: 270, y: 616),
                    radius: 230
                )

                // Distant pale alpine range
                let farRange = CGMutablePath()
                farRange.move(to: CGPoint(x: folderLeft, y: 310))
                farRange.addLine(to: CGPoint(x: 210, y: 470))
                farRange.addLine(to: CGPoint(x: 346, y: 400))
                farRange.addLine(to: CGPoint(x: 540, y: 514))
                farRange.addLine(to: CGPoint(x: 720, y: 422))
                farRange.addLine(to: CGPoint(x: 848, y: 492))
                farRange.addLine(to: CGPoint(x: folderRight, y: 416))
                farRange.addLine(to: CGPoint(x: folderRight, y: folderBottom))
                farRange.addLine(to: CGPoint(x: folderLeft, y: folderBottom))
                farRange.closeSubpath()
                ctx.saveGState()
                ctx.addPath(farRange)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x94B4D3), RGB(0xC6DCEF)],
                    start: CGPoint(x: 512, y: 514),
                    end: CGPoint(x: 512, y: 280)
                )
                ctx.restoreGState()

                // Helper to render crisp faceted sunlit/shadowed granite peak with snow cap
                func drawPeak(peak: CGPoint, leftBase: CGFloat, rightBase: CGFloat, baseY: CGFloat, ridgeOffsetX: CGFloat, snowDrop: CGFloat, rockLight: RGB, rockDark: RGB) {
                    // Left sunlit face
                    let leftFace = CGMutablePath()
                    leftFace.move(to: peak)
                    leftFace.addLine(to: CGPoint(x: leftBase, y: baseY))
                    leftFace.addLine(to: CGPoint(x: peak.x + ridgeOffsetX, y: baseY))
                    leftFace.closeSubpath()
                    ctx.saveGState()
                    ctx.addPath(leftFace)
                    ctx.clip()
                    drawLinearGradient(ctx, colors: [rockLight, rockLight.blended(with: RGB(0xDCEAF6), amount: 0.25)], start: peak, end: CGPoint(x: leftBase, y: baseY))
                    ctx.restoreGState()

                    // Right shadowed face
                    let rightFace = CGMutablePath()
                    rightFace.move(to: peak)
                    rightFace.addLine(to: CGPoint(x: peak.x + ridgeOffsetX, y: baseY))
                    rightFace.addLine(to: CGPoint(x: rightBase, y: baseY))
                    rightFace.closeSubpath()
                    ctx.saveGState()
                    ctx.addPath(rightFace)
                    ctx.clip()
                    drawLinearGradient(ctx, colors: [rockDark, rockDark.blended(with: RGB(0x132638), amount: 0.30)], start: peak, end: CGPoint(x: rightBase, y: baseY))
                    ctx.restoreGState()

                    // Crisp geometric snow cap split along the ridge
                    let lFrac = snowDrop / max(1, peak.y - baseY)
                    let leftSnowX = peak.x + (leftBase - peak.x) * lFrac
                    let midSnowX = peak.x + ridgeOffsetX * lFrac
                    let rightSnowX = peak.x + (rightBase - peak.x) * lFrac
                    let snowY = peak.y - snowDrop

                    let snowLeft = CGMutablePath()
                    snowLeft.move(to: peak)
                    snowLeft.addLine(to: CGPoint(x: leftSnowX, y: snowY - 12))
                    snowLeft.addLine(to: CGPoint(x: (leftSnowX + midSnowX) / 2, y: snowY + 18))
                    snowLeft.addLine(to: CGPoint(x: midSnowX, y: snowY - 18))
                    snowLeft.closeSubpath()
                    ctx.addPath(snowLeft)
                    ctx.setFillColor(RGB(0xFFFFFF).cg)
                    ctx.fillPath()

                    let snowRight = CGMutablePath()
                    snowRight.move(to: peak)
                    snowRight.addLine(to: CGPoint(x: midSnowX, y: snowY - 18))
                    snowRight.addLine(to: CGPoint(x: (midSnowX + rightSnowX) / 2, y: snowY + 14))
                    snowRight.addLine(to: CGPoint(x: rightSnowX, y: snowY - 8))
                    snowRight.closeSubpath()
                    ctx.addPath(snowRight)
                    ctx.setFillColor(RGB(0xB8D4EC).cg)
                    ctx.fillPath()
                }

                // Mid-right glacier massif
                drawPeak(
                    peak: CGPoint(x: 682, y: 556),
                    leftBase: 416,
                    rightBase: 970,
                    baseY: 224,
                    ridgeOffsetX: -24,
                    snowDrop: 122,
                    rockLight: RGB(0x6D8DAA),
                    rockDark: RGB(0x3B5672)
                )

                // Hero dominant left-center alpine peak
                drawPeak(
                    peak: CGPoint(x: 418, y: 604),
                    leftBase: 62,
                    rightBase: 760,
                    baseY: 204,
                    ridgeOffsetX: 34,
                    snowDrop: 148,
                    rockLight: RGB(0x527391),
                    rockDark: RGB(0x284057)
                )

                // Foreground dark alpine valley ridge
                let mistBand = CGRect(x: folderLeft, y: 206, width: folderRight - folderLeft, height: 112)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xE8F3FC, alpha: 0.0), RGB(0xE8F3FC, alpha: 0.62), RGB(0xE8F3FC, alpha: 0.0)],
                    start: CGPoint(x: 512, y: mistBand.maxY),
                    end: CGPoint(x: 512, y: mistBand.minY)
                )

                let baseHill = CGMutablePath()
                baseHill.move(to: CGPoint(x: folderLeft, y: 244))
                baseHill.addQuadCurve(to: CGPoint(x: 520, y: 212), control: CGPoint(x: 280, y: 268))
                baseHill.addQuadCurve(to: CGPoint(x: folderRight, y: 256), control: CGPoint(x: 760, y: 192))
                baseHill.addLine(to: CGPoint(x: folderRight, y: folderBottom))
                baseHill.addLine(to: CGPoint(x: folderLeft, y: folderBottom))
                baseHill.closeSubpath()
                ctx.saveGState()
                ctx.addPath(baseHill)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x244B4E), RGB(0x132B30)],
                    start: CGPoint(x: 512, y: 256),
                    end: CGPoint(x: 512, y: folderBottom)
                )
                ctx.restoreGState()

                // Tiny crisp alpine pine accents along the left & right banks
                drawPineTree(ctx, baseX: 162, baseY: 228, height: 78, width: 38, color: RGB(0x163237))
                drawPineTree(ctx, baseX: 204, baseY: 226, height: 60, width: 30, color: RGB(0x1D4046))
                drawPineTree(ctx, baseX: 834, baseY: 228, height: 84, width: 42, color: RGB(0x142E33))
            }
        )
    }

    // MARK: - 8. Rail Pass (Vintage Ticket Notch + Tram)

    private static func renderRailPass() -> CGImage {
        makeTravelFolder(
            backColors: [RGB(0x235B4F), RGB(0x12362F)],
            frontColors: [RGB(0x1F564A), RGB(0x12362E), RGB(0x0A201B)],
            sheetTint: RGB(0xF6EDE0),
            backRimAlpha: 0.28,
            frontHighlightAlpha: 0.36,
            frontBorderAlpha: 0.16,
            noiseOpacity: 0.04,
            noiseSeed: 1381,
            decorateSheet: { ctx, r in
                // Crimson validation stripe across peeking vintage rail stub
                ctx.setFillColor(RGB(0xB83B32, alpha: 0.65).cg)
                ctx.fill(CGRect(x: r.minX + 46, y: r.maxY - 26, width: r.width - 92, height: 8))
            },
            decorateFront: { ctx, _ in
                // Subtle diagonal heritage rail lines behind ticket
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xD8B464, alpha: 0.09).cg)
                ctx.setLineWidth(3.0)
                var x = folderLeft - 120
                while x < folderRight + 120 {
                    ctx.move(to: CGPoint(x: x, y: folderBottom))
                    ctx.addLine(to: CGPoint(x: x + 220, y: folderFrontTop))
                    x += 44
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Vintage notched rail ticket card
                let tr = CGRect(x: 196, y: 266, width: 632, height: 334)
                let notchR: CGFloat = 34
                let cornerR: CGFloat = 22
                let ticket = CGMutablePath()
                // Start top-left after corner
                ticket.move(to: CGPoint(x: tr.minX + cornerR, y: tr.maxY))
                ticket.addLine(to: CGPoint(x: tr.maxX - cornerR, y: tr.maxY))
                ticket.addArc(tangent1End: CGPoint(x: tr.maxX, y: tr.maxY), tangent2End: CGPoint(x: tr.maxX, y: tr.maxY - cornerR), radius: cornerR)
                // Right semicircular punch notch (sweeps inward)
                ticket.addLine(to: CGPoint(x: tr.maxX, y: tr.midY + notchR))
                ticket.addArc(center: CGPoint(x: tr.maxX, y: tr.midY), radius: notchR, startAngle: .pi / 2, endAngle: -.pi / 2, clockwise: false)
                ticket.addLine(to: CGPoint(x: tr.maxX, y: tr.minY + cornerR))
                ticket.addArc(tangent1End: CGPoint(x: tr.maxX, y: tr.minY), tangent2End: CGPoint(x: tr.maxX - cornerR, y: tr.minY), radius: cornerR)
                ticket.addLine(to: CGPoint(x: tr.minX + cornerR, y: tr.minY))
                ticket.addArc(tangent1End: CGPoint(x: tr.minX, y: tr.minY), tangent2End: CGPoint(x: tr.minX, y: tr.minY + cornerR), radius: cornerR)
                // Left semicircular punch notch (sweeps inward)
                ticket.addLine(to: CGPoint(x: tr.minX, y: tr.midY - notchR))
                ticket.addArc(center: CGPoint(x: tr.minX, y: tr.midY), radius: notchR, startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: false)
                ticket.addLine(to: CGPoint(x: tr.minX, y: tr.maxY - cornerR))
                ticket.addArc(tangent1End: CGPoint(x: tr.minX, y: tr.maxY), tangent2End: CGPoint(x: tr.minX + cornerR, y: tr.maxY), radius: cornerR)
                ticket.closeSubpath()

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: RGB(0x000000, alpha: 0.42).cg)
                ctx.addPath(ticket)
                ctx.setFillColor(RGB(0xF7EFE0).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(ticket)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFCF6EB), RGB(0xEEDFC6)],
                    start: CGPoint(x: tr.midX, y: tr.maxY),
                    end: CGPoint(x: tr.midX, y: tr.minY)
                )
                // Subtle vintage paper grain
                addSubtleNoise(ctx, rect: tr, opacity: 0.045, seed: 1382)

                // Top & bottom crimson heritage ticket trim bands
                ctx.setFillColor(RGB(0xB83B32).cg)
                ctx.fill(CGRect(x: tr.minX, y: tr.maxY - 22, width: tr.width, height: 22))
                ctx.fill(CGRect(x: tr.minX, y: tr.minY, width: tr.width, height: 22))

                // Double fine brass inner frame line
                let innerBorder = CGPath(roundedRect: tr.insetBy(dx: 22, dy: 38), cornerWidth: 12, cornerHeight: 12, transform: nil)
                ctx.addPath(innerBorder)
                ctx.setStrokeColor(RGB(0xB89143, alpha: 0.65).cg)
                ctx.setLineWidth(3.0)
                ctx.strokePath()

                // Right stub vertical perforation line
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x7C6A52, alpha: 0.45).cg)
                ctx.setLineWidth(3.0)
                ctx.setLineDash(phase: 0, lengths: [9, 8])
                ctx.move(to: CGPoint(x: tr.maxX - 148, y: tr.minY + 34))
                ctx.addLine(to: CGPoint(x: tr.maxX - 148, y: tr.maxY - 34))
                ctx.strokePath()
                ctx.restoreGState()

                // Right ticket stub graphic barcode & circular stamp
                ctx.setFillColor(RGB(0x1F4A40, alpha: 0.78).cg)
                var by = tr.minY + 74
                let barHeights: [CGFloat] = [5, 3, 7, 3, 4, 8, 3, 5, 3, 6, 4, 3, 7, 4]
                for bh in barHeights {
                    ctx.fill(CGRect(x: tr.maxX - 118, y: by, width: 64, height: bh))
                    by += bh + 5
                }
                ctx.addEllipse(in: CGRect(x: tr.maxX - 116, y: tr.maxY - 122, width: 60, height: 60))
                ctx.setStrokeColor(RGB(0xB83B32, alpha: 0.72).cg)
                ctx.setLineWidth(3.0)
                ctx.strokePath()
                ctx.addEllipse(in: CGRect(x: tr.maxX - 106, y: tr.maxY - 112, width: 40, height: 40))
                ctx.setLineWidth(1.6)
                ctx.strokePath()

                // Hero vintage front-view tram centered inside left main zone
                let tramCX = tr.minX + (tr.width - 148) / 2
                let tramCY = tr.midY - 8

                // Overhead pantograph diamond
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x2E3836).cg)
                ctx.setLineWidth(4.5)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                ctx.move(to: CGPoint(x: tramCX - 28, y: tramCY + 72))
                ctx.addLine(to: CGPoint(x: tramCX, y: tramCY + 106))
                ctx.addLine(to: CGPoint(x: tramCX + 28, y: tramCY + 72))
                ctx.move(to: CGPoint(x: tramCX - 36, y: tramCY + 108))
                ctx.addLine(to: CGPoint(x: tramCX + 36, y: tramCY + 108))
                ctx.strokePath()
                ctx.restoreGState()

                // Converging steel rail tracks under tram
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x525B58, alpha: 0.78).cg)
                ctx.setLineWidth(6.0)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: tramCX - 46, y: tramCY - 70))
                ctx.addLine(to: CGPoint(x: tramCX - 76, y: tramCY - 114))
                ctx.move(to: CGPoint(x: tramCX + 46, y: tramCY - 70))
                ctx.addLine(to: CGPoint(x: tramCX + 76, y: tramCY - 114))
                ctx.setLineWidth(4.0)
                ctx.move(to: CGPoint(x: tramCX - 66, y: tramCY - 86))
                ctx.addLine(to: CGPoint(x: tramCX + 66, y: tramCY - 86))
                ctx.move(to: CGPoint(x: tramCX - 80, y: tramCY - 104))
                ctx.addLine(to: CGPoint(x: tramCX + 80, y: tramCY - 104))
                ctx.strokePath()
                ctx.restoreGState()

                // Tram body shell
                let bodyRect = CGRect(x: tramCX - 64, y: tramCY - 72, width: 128, height: 146)
                let bodyPath = CGPath(roundedRect: bodyRect, cornerWidth: 26, cornerHeight: 26, transform: nil)
                ctx.saveGState()
                ctx.addPath(bodyPath)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x235B4E), RGB(0x163D34)],
                    start: CGPoint(x: tramCX, y: bodyRect.maxY),
                    end: CGPoint(x: tramCX, y: bodyRect.minY)
                )
                // Warm crimson lower tram band
                ctx.setFillColor(RGB(0xB83B32).cg)
                ctx.fill(CGRect(x: bodyRect.minX, y: bodyRect.minY, width: bodyRect.width, height: 52))
                // Fine gold belt trim
                ctx.setFillColor(RGB(0xE8BE5E).cg)
                ctx.fill(CGRect(x: bodyRect.minX, y: bodyRect.minY + 50, width: bodyRect.width, height: 5))
                ctx.restoreGState()

                // Split vintage windshields with crisp reflection slash
                for wx in [tramCX - 46, tramCX + 6] {
                    let wr = CGRect(x: wx, y: tramCY + 2, width: 40, height: 48)
                    let wp = CGPath(roundedRect: wr, cornerWidth: 9, cornerHeight: 9, transform: nil)
                    ctx.saveGState()
                    ctx.addPath(wp)
                    ctx.clip()
                    drawLinearGradient(ctx, colors: [RGB(0xDCEFF2), RGB(0x7FA8B0)], start: CGPoint(x: wr.minX, y: wr.maxY), end: CGPoint(x: wr.maxX, y: wr.minY))
                    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.45).cg)
                    ctx.move(to: CGPoint(x: wr.minX + 4, y: wr.minY))
                    ctx.addLine(to: CGPoint(x: wr.minX + 18, y: wr.maxY))
                    ctx.addLine(to: CGPoint(x: wr.minX + 28, y: wr.maxY))
                    ctx.addLine(to: CGPoint(x: wr.minX + 14, y: wr.minY))
                    ctx.closePath()
                    ctx.fillPath()
                    ctx.restoreGState()
                }

                // Glowing brass center headlamp
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 10, color: RGB(0xFFE07A, alpha: 0.85).cg)
                ctx.addEllipse(in: CGRect(x: tramCX - 14, y: tramCY - 52, width: 28, height: 28))
                ctx.setFillColor(RGB(0xFFF3B8).cg)
                ctx.fillPath()
                ctx.restoreGState()
                ctx.addEllipse(in: CGRect(x: tramCX - 14, y: tramCY - 52, width: 28, height: 28))
                ctx.setStrokeColor(RGB(0xE8BE5E).cg)
                ctx.setLineWidth(3.0)
                ctx.strokePath()

                // Flank side marker lights
                for mx in [tramCX - 44, tramCX + 44] {
                    ctx.addEllipse(in: CGRect(x: mx - 6, y: tramCY - 46, width: 12, height: 12))
                    ctx.setFillColor(RGB(0xFFE38E).cg)
                    ctx.fillPath()
                }

                // Minimalist ticket horizontal caption lines flanking lower tram
                ctx.setFillColor(RGB(0x1F4A40, alpha: 0.25).cg)
                ctx.fill(CGRect(x: tr.minX + 44, y: tr.maxY - 82, width: 100, height: 7))
                ctx.fill(CGRect(x: tr.minX + 44, y: tr.maxY - 98, width: 68, height: 5))
                ctx.fill(CGRect(x: tr.maxX - 282, y: tr.maxY - 82, width: 96, height: 7))
                ctx.fill(CGRect(x: tr.maxX - 250, y: tr.maxY - 98, width: 64, height: 5))

                ctx.restoreGState()
            }
        )
    }

    // MARK: - 9. Maps (Crisp Folded Topo Lines + Red Pin)

    private static func renderMaps() -> CGImage {
        makeTravelFolder(
            backColors: [RGB(0xCFC7B4), RGB(0xB4AB96)],
            frontColors: [RGB(0xF6F2E9), RGB(0xE5DEC9)],
            sheetTint: RGB(0xFFFDF8),
            isLight: true,
            backRimAlpha: 0.45,
            frontHighlightAlpha: 0.56,
            frontBorderAlpha: 0.22,
            noiseOpacity: 0.03,
            noiseSeed: 1391,
            decorateSheet: { ctx, r in
                // Delicate river curve peeking off top of folded map
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x7AB4D9, alpha: 0.42).cg)
                ctx.setLineWidth(10)
                ctx.move(to: CGPoint(x: r.minX + 180, y: r.minY))
                ctx.addQuadCurve(to: CGPoint(x: r.minX + 360, y: r.maxY), control: CGPoint(x: r.minX + 240, y: r.midY + 24))
                ctx.strokePath()
                ctx.restoreGState()
            },
            decorateFront: { ctx, _ in
                // Three vertical accordion fold panels with directional lighting
                let panelW = (folderRight - folderLeft) / 3.0
                for i in 0..<3 {
                    let px = folderLeft + CGFloat(i) * panelW
                    let pRect = CGRect(x: px, y: folderBottom, width: panelW + 1, height: folderFrontTop - folderBottom)
                    let cols: [RGB] = i == 1
                        ? [RGB(0xEAE4D3), RGB(0xDBD3BE)]
                        : [RGB(0xF9F6EE), RGB(0xEDE6D6)]
                    drawLinearGradient(
                        ctx,
                        colors: cols,
                        start: CGPoint(x: pRect.minX, y: pRect.maxY),
                        end: CGPoint(x: pRect.maxX, y: pRect.minY)
                    )
                }

                // Soft tinted woodland green topographic patches
                ctx.saveGState()
                ctx.setFillColor(RGB(0xB8D4B0, alpha: 0.42).cg)
                ctx.addEllipse(in: CGRect(x: 112, y: 240, width: 290, height: 270))
                ctx.addEllipse(in: CGRect(x: 618, y: 420, width: 290, height: 240))
                ctx.fillPath()
                ctx.restoreGState()

                // Delicate organic topographic contour rings
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0x7B947C, alpha: 0.36).cg)
                ctx.setLineWidth(2.6)
                for scale in [0.45, 0.72, 1.0, 1.32] {
                    ctx.saveGState()
                    ctx.translateBy(x: 248, y: 378)
                    ctx.rotate(by: -0.22)
                    ctx.scaleBy(x: CGFloat(scale), y: CGFloat(scale) * 0.82)
                    ctx.addEllipse(in: CGRect(x: -110, y: -95, width: 220, height: 190))
                    ctx.restoreGState()
                    ctx.strokePath()
                }
                for scale in [0.48, 0.78, 1.08] {
                    ctx.saveGState()
                    ctx.translateBy(x: 758, y: 536)
                    ctx.rotate(by: 0.30)
                    ctx.scaleBy(x: CGFloat(scale), y: CGFloat(scale) * 0.76)
                    ctx.addEllipse(in: CGRect(x: -98, y: -82, width: 196, height: 164))
                    ctx.restoreGState()
                    ctx.strokePath()
                }
                ctx.restoreGState()

                // Winding cerulean river cutting across map folds
                let river = CGMutablePath()
                river.move(to: CGPoint(x: 138, y: folderFrontTop))
                river.addCurve(to: CGPoint(x: 548, y: 426), control1: CGPoint(x: 244, y: 530), control2: CGPoint(x: 410, y: 572))
                river.addCurve(to: CGPoint(x: 842, y: folderBottom), control1: CGPoint(x: 688, y: 280), control2: CGPoint(x: 790, y: 266))
                ctx.saveGState()
                ctx.addPath(river)
                ctx.setStrokeColor(RGB(0x6AB4D8, alpha: 0.78).cg)
                ctx.setLineWidth(30)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.addPath(river)
                ctx.setStrokeColor(RGB(0xA6D9EE, alpha: 0.65).cg)
                ctx.setLineWidth(10)
                ctx.strokePath()
                ctx.restoreGState()

                // Crisp amber scenic road cutting diagonally beneath pin
                let road = CGMutablePath()
                road.move(to: CGPoint(x: folderLeft, y: 266))
                road.addCurve(to: CGPoint(x: 536, y: 376), control1: CGPoint(x: 274, y: 242), control2: CGPoint(x: 392, y: 372))
                road.addCurve(to: CGPoint(x: folderRight, y: 602), control1: CGPoint(x: 702, y: 380), control2: CGPoint(x: 778, y: 562))
                ctx.saveGState()
                ctx.addPath(road)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.90).cg)
                ctx.setLineWidth(15)
                ctx.strokePath()
                ctx.addPath(road)
                ctx.setStrokeColor(RGB(0xE8A846, alpha: 0.85).cg)
                ctx.setLineWidth(9)
                ctx.strokePath()
                ctx.restoreGState()

                // Dashed hiking trail ending at the red pin
                let pinTip = CGPoint(x: 536, y: 318)
                let trail = CGMutablePath()
                trail.move(to: CGPoint(x: 248, y: 378))
                trail.addQuadCurve(to: pinTip, control: CGPoint(x: 392, y: 312))
                ctx.saveGState()
                ctx.addPath(trail)
                ctx.setStrokeColor(RGB(0xC94038, alpha: 0.68).cg)
                ctx.setLineWidth(5.5)
                ctx.setLineCap(.round)
                ctx.setLineDash(phase: 0, lengths: [10, 10])
                ctx.strokePath()
                ctx.restoreGState()

                // Crisp vertical crease highlight/shadow seams over map artwork
                for i in 1...2 {
                    let fx = folderLeft + CGFloat(i) * panelW
                    ctx.saveGState()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.12), RGB(0xFFFFFF, alpha: 0.36), RGB(0xFFFFFF, alpha: 0.0)],
                        locations: [0.0, 0.49, 0.51, 1.0],
                        start: CGPoint(x: fx - 14, y: 432),
                        end: CGPoint(x: fx + 14, y: 432)
                    )
                    ctx.restoreGState()
                }

                // Minimalist compass rose ring in lower-left corner
                let cc = CGPoint(x: 204, y: 248)
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: cc.x - 36, y: cc.y - 36, width: 72, height: 72))
                ctx.setStrokeColor(RGB(0x526157, alpha: 0.42).cg)
                ctx.setLineWidth(2.4)
                ctx.strokePath()
                let needleN = CGMutablePath()
                needleN.move(to: CGPoint(x: cc.x, y: cc.y + 28))
                needleN.addLine(to: CGPoint(x: cc.x - 8, y: cc.y))
                needleN.addLine(to: CGPoint(x: cc.x + 8, y: cc.y))
                needleN.closeSubpath()
                ctx.addPath(needleN)
                ctx.setFillColor(RGB(0xD43F3B, alpha: 0.78).cg)
                ctx.fillPath()
                let needleS = CGMutablePath()
                needleS.move(to: CGPoint(x: cc.x, y: cc.y - 28))
                needleS.addLine(to: CGPoint(x: cc.x - 8, y: cc.y))
                needleS.addLine(to: CGPoint(x: cc.x + 8, y: cc.y))
                needleS.closeSubpath()
                ctx.addPath(needleS)
                ctx.setFillColor(RGB(0x526157, alpha: 0.55).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Cast soft ground shadow directly beneath hero crimson map pin
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0x3A2E24, alpha: 0.36), RGB(0x3A2E24, alpha: 0.0)],
                    center: CGPoint(x: pinTip.x + 6, y: pinTip.y - 6),
                    radius: 42
                )

                // Hero sculptural red location pin
                let pinHead = CGPoint(x: pinTip.x, y: pinTip.y + 184)
                let pinR: CGFloat = 94
                let pin = CGMutablePath()
                pin.move(to: pinTip)
                pin.addCurve(
                    to: CGPoint(x: pinHead.x - pinR, y: pinHead.y),
                    control1: CGPoint(x: pinTip.x - 16, y: pinTip.y + 52),
                    control2: CGPoint(x: pinHead.x - pinR, y: pinHead.y - 54)
                )
                pin.addArc(center: pinHead, radius: pinR, startAngle: .pi, endAngle: 0, clockwise: true)
                pin.addCurve(
                    to: pinTip,
                    control1: CGPoint(x: pinHead.x + pinR, y: pinHead.y - 54),
                    control2: CGPoint(x: pinTip.x + 16, y: pinTip.y + 52)
                )
                pin.closeSubpath()

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 4, height: -14), blur: 22, color: RGB(0x5E1319, alpha: 0.36).cg)
                ctx.addPath(pin)
                ctx.setFillColor(RGB(0xE63946).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(pin)
                ctx.clip()
                drawRadialGradient(
                    ctx,
                    colors: [RGB(0xFF6B74), RGB(0xE03140), RGB(0x9E1927)],
                    center: CGPoint(x: pinHead.x - 28, y: pinHead.y + 38),
                    radius: 210
                )
                ctx.restoreGState()

                // Inner crisp white hole disc with gentle recessed ring
                let holeR: CGFloat = 38
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 6, color: RGB(0x5E1319, alpha: 0.35).cg)
                ctx.addEllipse(in: CGRect(x: pinHead.x - holeR, y: pinHead.y - holeR, width: holeR * 2, height: holeR * 2))
                ctx.setFillColor(RGB(0xFFFDF8).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }
        )
    }

    // MARK: - 10. Luggage (Ribbed Aluminum Rim + Leather Tag)

    private static func renderLuggage() -> CGImage {
        makeTravelFolder(
            backColors: [RGB(0xB9C3D0), RGB(0x8893A4)],
            frontColors: [RGB(0xE2E7EE), RGB(0xC2CBD6), RGB(0x9EA9B8)],
            sheetTint: RGB(0x9A5F34),
            isLight: true,
            backRimAlpha: 0.50,
            frontHighlightAlpha: 0.62,
            frontBorderAlpha: 0.28,
            noiseOpacity: 0.025,
            noiseSeed: 1401,
            decorateSheet: { ctx, r in
                // Peeking saddle-brown leather carry strap / handle accent
                drawPebbleLeatherTexture(ctx, rect: r, opacity: 0.22, seed: 1402)
                drawStitching(
                    ctx,
                    rect: r.insetBy(dx: 24, dy: 14),
                    cornerRadius: 16,
                    color: RGB(0xEED5AE, alpha: 0.65),
                    lineWidth: 2.5,
                    dash: [10, 8]
                )
            },
            decorateFront: { ctx, _ in
                // Brushed aluminum horizontal micro-sheen
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xFFFFFF, alpha: 0.28), RGB(0x000000, alpha: 0.0), RGB(0xFFFFFF, alpha: 0.20), RGB(0x000000, alpha: 0.08)],
                    locations: [0.0, 0.32, 0.64, 1.0],
                    start: CGPoint(x: folderLeft, y: folderFrontTop),
                    end: CGPoint(x: folderRight, y: folderBottom)
                )

                // Iconic vertical ribbed Rimowa-style aluminum flutes
                let grooveSpacing: CGFloat = 58
                var gx = folderLeft + 44
                while gx < folderRight - 36 {
                    let gr = CGRect(x: gx, y: folderBottom + 24, width: 28, height: (folderFrontTop - folderBottom) - 48)
                    drawLinearGradient(
                        ctx,
                        colors: [
                            RGB(0x000000, alpha: 0.16),
                            RGB(0x000000, alpha: 0.04),
                            RGB(0xFFFFFF, alpha: 0.56),
                            RGB(0xFFFFFF, alpha: 0.08),
                        ],
                        locations: [0.0, 0.35, 0.62, 1.0],
                        start: CGPoint(x: gr.minX, y: gr.midY),
                        end: CGPoint(x: gr.maxX, y: gr.midY)
                    )
                    gx += grooveSpacing
                }

                // Brushed metallic outer corner bumper guards with rivets
                func drawCornerGuard(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, rivetPt: CGPoint) {
                    let cp = CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: 26, cornerHeight: 26, transform: nil)
                    ctx.saveGState()
                    ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x1E2630, alpha: 0.28).cg)
                    ctx.addPath(cp)
                    ctx.setFillColor(RGB(0xC9D1DC).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                    ctx.saveGState()
                    ctx.addPath(cp)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(0xF5F8FC), RGB(0xBAC3D0), RGB(0x7E8999)],
                        start: CGPoint(x: x, y: y + h),
                        end: CGPoint(x: x + w, y: y)
                    )
                    ctx.restoreGState()
                    ctx.saveGState()
                    ctx.addPath(cp)
                    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.55).cg)
                    ctx.setLineWidth(2.0)
                    ctx.strokePath()
                    ctx.restoreGState()
                    drawMetallicRivet(ctx, center: rivetPt, radius: 10, baseColor: 0x99A4B2)
                }
                drawCornerGuard(x: folderLeft - 18, y: folderFrontTop - 78, w: 120, h: 100, rivetPt: CGPoint(x: folderLeft + 56, y: folderFrontTop - 42))
                drawCornerGuard(x: folderRight - 102, y: folderFrontTop - 78, w: 120, h: 100, rivetPt: CGPoint(x: folderRight - 56, y: folderFrontTop - 42))
                drawCornerGuard(x: folderLeft - 18, y: folderBottom - 22, w: 120, h: 100, rivetPt: CGPoint(x: folderLeft + 56, y: folderBottom + 42))
                drawCornerGuard(x: folderRight - 102, y: folderBottom - 22, w: 120, h: 100, rivetPt: CGPoint(x: folderRight - 56, y: folderBottom + 42))

                // Centered horizontal dark-cognac leather cinch belt & brass buckle
                let beltRect = CGRect(x: folderLeft, y: 404, width: folderRight - folderLeft, height: 64)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 12, color: RGB(0x1E2630, alpha: 0.34).cg)
                ctx.setFillColor(RGB(0x8C4E27).cg)
                ctx.fill(beltRect)
                ctx.restoreGState()

                ctx.saveGState()
                ctx.clip(to: beltRect)
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xA65F31), RGB(0x7C431E), RGB(0x5B2E12)],
                    start: CGPoint(x: 512, y: beltRect.maxY),
                    end: CGPoint(x: 512, y: beltRect.minY)
                )
                drawPebbleLeatherTexture(ctx, rect: beltRect, opacity: 0.24, seed: 1403)
                ctx.restoreGState()

                // Belt edge stitching
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xF0D2A2, alpha: 0.62).cg)
                ctx.setLineWidth(2.6)
                ctx.setLineDash(phase: 0, lengths: [10, 8])
                ctx.move(to: CGPoint(x: folderLeft + 10, y: beltRect.maxY - 9))
                ctx.addLine(to: CGPoint(x: folderRight - 10, y: beltRect.maxY - 9))
                ctx.move(to: CGPoint(x: folderLeft + 10, y: beltRect.minY + 9))
                ctx.addLine(to: CGPoint(x: folderRight - 10, y: beltRect.minY + 9))
                ctx.strokePath()
                ctx.restoreGState()

                // Brushed antique brass buckle frame centered on belt
                let buckleRect = CGRect(x: 454, y: 390, width: 116, height: 92)
                let bucklePath = CGPath(roundedRect: buckleRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 12, color: RGB(0x000000, alpha: 0.42).cg)
                ctx.addPath(bucklePath)
                ctx.setLineWidth(14)
                ctx.setStrokeColor(RGB(0xD4A84B).cg)
                ctx.strokePath()
                ctx.restoreGState()
                strokeGoldFoil(ctx, path: bucklePath, lineWidth: 14, bounds: buckleRect)
                // Brass tongue prong
                let prong = CGMutablePath()
                prong.move(to: CGPoint(x: buckleRect.midX - 38, y: buckleRect.midY))
                prong.addLine(to: CGPoint(x: buckleRect.midX + 18, y: buckleRect.midY))
                strokeGoldFoil(ctx, path: prong, lineWidth: 9, bounds: buckleRect)

                // Hanging pebbled leather luggage tag suspended slightly tilted from belt
                ctx.saveGState()
                ctx.translateBy(x: 682, y: 404)
                ctx.rotate(by: -0.09)

                // Short strap loop attaching tag to belt
                let loopPath = CGPath(roundedRect: CGRect(x: -10, y: -34, width: 20, height: 68), cornerWidth: 8, cornerHeight: 8, transform: nil)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 8, color: RGB(0x000000, alpha: 0.25).cg)
                ctx.addPath(loopPath)
                ctx.setFillColor(RGB(0x6D3918).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Pointed classic luggage tag silhouette
                let tag = CGMutablePath()
                tag.move(to: CGPoint(x: -56, y: -22))
                tag.addLine(to: CGPoint(x: -26, y: -6))
                tag.addLine(to: CGPoint(x: 26, y: -6))
                tag.addLine(to: CGPoint(x: 56, y: -22))
                tag.addLine(to: CGPoint(x: 56, y: -176))
                tag.addArc(tangent1End: CGPoint(x: 56, y: -194), tangent2End: CGPoint(x: 38, y: -194), radius: 18)
                tag.addLine(to: CGPoint(x: -38, y: -194))
                tag.addArc(tangent1End: CGPoint(x: -56, y: -194), tangent2End: CGPoint(x: -56, y: -176), radius: 18)
                tag.closeSubpath()

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 4, height: -10), blur: 18, color: RGB(0x1E2630, alpha: 0.34).cg)
                ctx.addPath(tag)
                ctx.setFillColor(RGB(0x8C4E27).cg)
                ctx.fillPath()
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(tag)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xB36836), RGB(0x7E441E)],
                    start: CGPoint(x: -56, y: -6),
                    end: CGPoint(x: 56, y: -194)
                )
                drawPebbleLeatherTexture(ctx, rect: CGRect(x: -60, y: -200, width: 120, height: 200), opacity: 0.25, seed: 1404)
                ctx.restoreGState()

                // Recessed cream stitching inside tag
                ctx.saveGState()
                ctx.addPath(tag)
                ctx.setStrokeColor(RGB(0xF0D2A2, alpha: 0.56).cg)
                ctx.setLineWidth(2.4)
                ctx.setLineDash(phase: 0, lengths: [7, 6])
                ctx.strokePath()
                ctx.restoreGState()

                // Brass eyelet grommet + ivory name card window
                drawMetallicRivet(ctx, center: CGPoint(x: 0, y: -32), radius: 13, baseColor: 0xD4A84B)
                let windowRect = CGRect(x: -38, y: -158, width: 76, height: 92)
                let wp = CGPath(roundedRect: windowRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
                ctx.addPath(wp)
                ctx.setFillColor(RGB(0xF8F2E6).cg)
                ctx.fillPath()
                ctx.setFillColor(RGB(0x6C5A46, alpha: 0.35).cg)
                ctx.fill(CGRect(x: -24, y: -96, width: 48, height: 5))
                ctx.fill(CGRect(x: -24, y: -116, width: 40, height: 5))
                ctx.fill(CGRect(x: -24, y: -136, width: 46, height: 5))
                ctx.restoreGState()
            }
        )
    }
}
