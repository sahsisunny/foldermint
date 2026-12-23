import AppKit
import CoreGraphics
import Foundation

enum WeddingPack {
    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packID = "pack-wedding"
        let category = "Wedding"
        let packDir = resourcesDir.appendingPathComponent("IconPacks/Wedding")
        try ensureDir(packDir)
        try ensureDir(coversDir)

        let specs: [(id: String, name: String, draw: () -> CGImage)] = [
            ("wed-rings", "The Rings", renderRings),
            ("wed-sangeet", "Sangeet", renderSangeet),
            ("wed-mehndi", "Mehndi", renderMehndi),
            ("wed-invites", "Invitations", renderInvites),
            ("wed-photos", "Album", renderPhotos),
            ("wed-vows", "Vows", renderVows),
            ("wed-venue", "Venue", renderVenue),
            ("wed-guests", "Guest List", renderGuests),
            ("wed-bouquet", "Florals", renderBouquet),
            ("wed-honeymoon", "Honeymoon", renderHoneymoon),
        ]

        var icons: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for spec in specs {
            let image = spec.draw()
            let relPath = "IconPacks/Wedding/\(spec.id).png"
            try savePNG(image, to: resourcesDir.appendingPathComponent(relPath))
            icons.append(
                IconSpec(
                    id: spec.id,
                    name: spec.name,
                    category: category,
                    packID: packID,
                    imagePath: relPath,
                    isPaid: true
                )
            )
            rendered.append((spec.id, image))
            byID[spec.id] = image
        }

        let coverImages = [
            byID["wed-invites"]!,
            byID["wed-sangeet"]!,
            byID["wed-rings"]!,
        ]
        let cover = renderCover(
            bgTop: 0x3D1F2B,
            bgBottom: 0x1D0C14,
            accentGlow: 0xE5C178,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("wedding-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: "Wedding",
            description: "Ten timeless keepsake folders for ceremonies, vows, photography, invites, venues, and honeymoons.",
            coverImagePath: "IconPacks/Covers/wedding-cover.png",
            isPaid: true,
            sortOrder: 28
        )
        return PackOutput(pack: pack, icons: icons, rendered: rendered)
    }

    // MARK: - Shared Shell

    private static let frontCenterY: CGFloat = (folderFrontTop + folderBottom) * 0.5 - 6

    private static func drawShell(
        backTop: UInt32,
        backBottom: UInt32,
        frontTop: UInt32,
        frontMid: UInt32? = nil,
        frontBottom: UInt32,
        sheetTint: RGB? = RGB(0xFFFBF3),
        sheetBorder: RGB? = RGB(0xC9A14A, alpha: 0.35),
        isLight: Bool = true,
        noiseOpacity: CGFloat = 0.036,
        noiseSeed: UInt64 = 2801,
        backDetail: ((CGContext) -> Void)? = nil,
        frontArtwork: (CGContext, CGPath, CGRect) -> Void
    ) -> CGImage {
        let ctx = makeContext(size: Int(S))
        let back = folderBackPath()
        let front = folderFrontPath()
        let backBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom)
        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        drawAmbientFolderShadow(ctx)

        // Back flap
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(backTop), RGB(backBottom)],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        if let backDetail {
            backDetail(ctx)
        }
        addSubtleNoise(ctx, rect: backBounds, opacity: noiseOpacity * 0.9, seed: noiseSeed)
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: isLight ? 0.45 : 0.25)
        if isLight {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Peeking keepsake card
        if let sheetTint {
            let sheetRect = CGRect(x: folderLeft + 46, y: folderFrontTop - 68, width: (folderRight - folderLeft) - 92, height: 118)
            drawPaperSheet(ctx, rect: sheetRect, tint: sheetTint, corner: 26)
            if let sheetBorder {
                let insetPath = CGPath(roundedRect: sheetRect.insetBy(dx: 10, dy: 10), cornerWidth: 18, cornerHeight: 18, transform: nil)
                ctx.saveGState()
                ctx.addPath(insetPath)
                ctx.setStrokeColor(sheetBorder.cg)
                ctx.setLineWidth(1.8)
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        drawFrontDropShadow(ctx, front: front)

        // Front panel
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        let colors: [RGB] = frontMid.map { [RGB(frontTop), RGB($0), RGB(frontBottom)] } ?? [RGB(frontTop), RGB(frontBottom)]
        drawLinearGradient(
            ctx,
            colors: colors,
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )

        frontArtwork(ctx, front, frontBounds)

        addSubtleNoise(ctx, rect: frontBounds, opacity: noiseOpacity, seed: noiseSeed &+ 53)
        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: isLight ? 0.56 : 0.34, borderAlpha: isLight ? 0.22 : 0.14)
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

    // MARK: - Geometric & Ornamental Helpers

    private static func fillCircle(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: RGB) {
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func makeSparkle(center: CGPoint, outerR: CGFloat, innerR: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let pts = [
            CGPoint(x: center.x, y: center.y + outerR),
            CGPoint(x: center.x + innerR, y: center.y + innerR),
            CGPoint(x: center.x + outerR, y: center.y),
            CGPoint(x: center.x + innerR, y: center.y - innerR),
            CGPoint(x: center.x, y: center.y - outerR),
            CGPoint(x: center.x - innerR, y: center.y - innerR),
            CGPoint(x: center.x - outerR, y: center.y),
            CGPoint(x: center.x - innerR, y: center.y + innerR),
        ]
        p.move(to: pts[0])
        for i in 0..<4 {
            p.addQuadCurve(to: pts[(i * 2 + 2) % 8], control: pts[i * 2 + 1])
        }
        p.closeSubpath()
        return p
    }

    private static func makeHeartPath(center: CGPoint, size: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let w = size
        let h = size * 0.92
        p.move(to: CGPoint(x: center.x, y: center.y - h * 0.48))
        p.addCurve(
            to: CGPoint(x: center.x - w * 0.52, y: center.y + h * 0.14),
            control1: CGPoint(x: center.x - w * 0.30, y: center.y - h * 0.24),
            control2: CGPoint(x: center.x - w * 0.54, y: center.y - h * 0.04)
        )
        p.addCurve(
            to: CGPoint(x: center.x, y: center.y + h * 0.26),
            control1: CGPoint(x: center.x - w * 0.50, y: center.y + h * 0.48),
            control2: CGPoint(x: center.x - w * 0.12, y: center.y + h * 0.48)
        )
        p.addCurve(
            to: CGPoint(x: center.x + w * 0.52, y: center.y + h * 0.14),
            control1: CGPoint(x: center.x + w * 0.12, y: center.y + h * 0.48),
            control2: CGPoint(x: center.x + w * 0.50, y: center.y + h * 0.48)
        )
        p.addCurve(
            to: CGPoint(x: center.x, y: center.y - h * 0.48),
            control1: CGPoint(x: center.x + w * 0.54, y: center.y - h * 0.04),
            control2: CGPoint(x: center.x + w * 0.30, y: center.y - h * 0.24)
        )
        p.closeSubpath()
        return p
    }

    private static func drawGoldDoubleBorder(_ ctx: CGContext, rect: CGRect, corner: CGFloat = 34, color: RGB = RGB(0xC8A14B, alpha: 0.65)) {
        ctx.saveGState()
        let outer = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)
        let inner = CGPath(roundedRect: rect.insetBy(dx: 10, dy: 10), cornerWidth: max(8, corner - 6), cornerHeight: max(8, corner - 6), transform: nil)
        ctx.addPath(outer)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(2.6)
        ctx.strokePath()
        ctx.addPath(inner)
        ctx.setStrokeColor(color.alpha(color.a * 0.65).cg)
        ctx.setLineWidth(1.4)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawLinenWeave(_ ctx: CGContext, rect: CGRect, opacity: CGFloat = 0.07) {
        ctx.saveGState()
        var y = rect.minY
        ctx.setStrokeColor(RGB(0x5E4B38, alpha: opacity).cg)
        ctx.setLineWidth(1.2)
        while y < rect.maxY {
            ctx.move(to: CGPoint(x: rect.minX, y: y))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
            y += 7
        }
        ctx.strokePath()

        var x = rect.minX
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: opacity * 0.85).cg)
        while x < rect.maxX {
            ctx.move(to: CGPoint(x: x, y: rect.minY))
            ctx.addLine(to: CGPoint(x: x, y: rect.maxY))
            x += 7
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawGoldRingArc(
        _ ctx: CGContext,
        center: CGPoint,
        radius: CGFloat,
        startAngle: CGFloat,
        endAngle: CGFloat,
        thickness: CGFloat,
        lineCap: CGLineCap = .round
    ) {
        let p = CGMutablePath()
        p.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: false)

        // Recessed shadow outline for 3D cylindrical volume
        ctx.saveGState()
        ctx.addPath(p)
        ctx.setStrokeColor(RGB(0x6E4D12, alpha: 0.45).cg)
        ctx.setLineWidth(thickness + 5)
        ctx.setLineCap(lineCap)
        ctx.strokePath()
        ctx.restoreGState()

        // Main warm antique gold band
        ctx.saveGState()
        ctx.addPath(p)
        ctx.setStrokeColor(RGB(0xD4AC46).cg)
        ctx.setLineWidth(thickness)
        ctx.setLineCap(lineCap)
        ctx.strokePath()
        ctx.restoreGState()

        // Specular gold core band
        ctx.saveGState()
        ctx.addPath(p)
        ctx.setStrokeColor(RGB(0xFBE59B, alpha: 0.90).cg)
        ctx.setLineWidth(thickness * 0.42)
        ctx.setLineCap(lineCap)
        ctx.strokePath()
        ctx.restoreGState()

        // Crisp white-gold gleam highlight edge
        ctx.saveGState()
        ctx.addPath(p)
        ctx.setStrokeColor(RGB(0xFFFDF0, alpha: 0.72).cg)
        ctx.setLineWidth(thickness * 0.14)
        ctx.setLineCap(lineCap)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 1. The Rings (Champagne Ivory + Intertwined Gold Bands & Diamond Glint)

    private static func renderRings() -> CGImage {
        drawShell(
            backTop: 0xDFCFAF,
            backBottom: 0xC6B08C,
            frontTop: 0xFCF7EC,
            frontMid: 0xF3E6CE,
            frontBottom: 0xE3CFAF,
            sheetTint: RGB(0xFFFDF8),
            sheetBorder: RGB(0xC9A14A, alpha: 0.42),
            isLight: true,
            noiseOpacity: 0.032,
            noiseSeed: 2811
        ) { ctx, _, bounds in
            // Silk sheen radial aura
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF, alpha: 0.76), RGB(0xFBEFD4, alpha: 0.18), RGB(0xFBEFD4, alpha: 0.0)],
                center: CGPoint(x: 512, y: frontCenterY + 26),
                radius: 300
            )

            drawGoldDoubleBorder(ctx, rect: bounds.insetBy(dx: 36, dy: 36), corner: 34, color: RGB(0xB88C34, alpha: 0.56))

            // Interlocked twin wedding bands (true over/under weaving)
            let leftC = CGPoint(x: 448, y: frontCenterY - 8)
            let rightC = CGPoint(x: 576, y: frontCenterY - 8)
            let r: CGFloat = 104
            let thick: CGFloat = 26

            // Soft ground contact shadow beneath rings
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: 340, y: frontCenterY - 140, width: 344, height: 38))
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0x785A28, alpha: 0.24), RGB(0x785A28, alpha: 0.0)],
                center: CGPoint(x: 512, y: frontCenterY - 121),
                radius: 170
            )
            ctx.restoreGState()

            // Pass 1: full left band & back half of right band
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 20, color: RGB(0x6E4D12, alpha: 0.25).cg)
            drawGoldRingArc(ctx, center: leftC, radius: r, startAngle: 0, endAngle: .pi * 2, thickness: thick)
            drawGoldRingArc(ctx, center: rightC, radius: r, startAngle: 0, endAngle: .pi * 2, thickness: thick)
            ctx.restoreGState()

            // Pass 2: upper crossing segment — left ring over right ring
            drawGoldRingArc(ctx, center: leftC, radius: r, startAngle: 0.38, endAngle: 1.42, thickness: thick, lineCap: .butt)

            // Pass 3: lower crossing segment — right ring over left ring
            drawGoldRingArc(ctx, center: rightC, radius: r, startAngle: .pi + 0.38, endAngle: .pi + 1.42, thickness: thick, lineCap: .butt)

            // Small solitaire diamond mount crowning left band
            let crown = CGPoint(x: leftC.x, y: leftC.y + r + 14)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x6E4D12, alpha: 0.28).cg)
            // Gold prongs cradle
            ctx.setFillColor(RGB(0xC89E3A).cg)
            ctx.fill(CGRect(x: crown.x - 16, y: crown.y - 20, width: 32, height: 14))

            // Faceted diamond kite/crown polygon
            let gem = CGMutablePath()
            gem.move(to: CGPoint(x: crown.x - 24, y: crown.y + 6))
            gem.addLine(to: CGPoint(x: crown.x - 14, y: crown.y + 22))
            gem.addLine(to: CGPoint(x: crown.x + 14, y: crown.y + 22))
            gem.addLine(to: CGPoint(x: crown.x + 24, y: crown.y + 6))
            gem.addLine(to: CGPoint(x: crown.x, y: crown.y - 16))
            gem.closeSubpath()

            ctx.saveGState()
            ctx.addPath(gem)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFFFFF), RGB(0xE0F2FE), RGB(0xBAE6FD), RGB(0xFFFFFF)],
                start: CGPoint(x: crown.x - 20, y: crown.y + 22),
                end: CGPoint(x: crown.x + 20, y: crown.y - 16)
            )
            ctx.restoreGState()

            ctx.addPath(gem)
            ctx.setStrokeColor(RGB(0x94A3B8, alpha: 0.65).cg)
            ctx.setLineWidth(1.8)
            ctx.strokePath()

            // Crisp facet lines
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.90).cg)
            ctx.setLineWidth(1.4)
            ctx.move(to: CGPoint(x: crown.x - 24, y: crown.y + 6))
            ctx.addLine(to: CGPoint(x: crown.x + 24, y: crown.y + 6))
            ctx.move(to: CGPoint(x: crown.x - 10, y: crown.y + 6))
            ctx.addLine(to: CGPoint(x: crown.x, y: crown.y - 16))
            ctx.addLine(to: CGPoint(x: crown.x + 10, y: crown.y + 6))
            ctx.strokePath()
            ctx.restoreGState()

            // Tiny diamond sparkle glints
            ctx.saveGState()
            ctx.addPath(makeSparkle(center: CGPoint(x: crown.x - 28, y: crown.y + 26), outerR: 26, innerR: 4.5))
            ctx.setFillColor(RGB(0xFFFDF6).cg)
            ctx.fillPath()
            ctx.addPath(makeSparkle(center: CGPoint(x: rightC.x + 92, y: rightC.y + 68), outerR: 16, innerR: 3.0))
            ctx.setFillColor(RGB(0xFBE59B, alpha: 0.95).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
    }

    // MARK: - 2. Sangeet (Deep Royal Indigo + Shimmering Gold Marigold Strings)

    private static func renderSangeet() -> CGImage {
        drawShell(
            backTop: 0x261B59,
            backBottom: 0x110C30,
            frontTop: 0x351F6B,
            frontMid: 0x20154E,
            frontBottom: 0x120B30,
            sheetTint: RGB(0xFBE39B),
            sheetBorder: RGB(0xB45309, alpha: 0.35),
            isLight: false,
            noiseOpacity: 0.04,
            noiseSeed: 2822
        ) { ctx, _, bounds in
            // Warm festive golden lantern glow radiating from center
            drawRadialGradient(
                ctx,
                colors: [RGB(0xF59E0B, alpha: 0.32), RGB(0xB45309, alpha: 0.12), RGB(0x000000, alpha: 0.0)],
                center: CGPoint(x: 512, y: frontCenterY + 75),
                radius: 360
            )

            // Fine antique-gold upper hairline frame
            drawGoldDoubleBorder(ctx, rect: bounds.insetBy(dx: 34, dy: 34), corner: 34, color: RGB(0xF5C85B, alpha: 0.38))

            // Draw marigold blossom helper
            func drawMarigold(center: CGPoint, radius: CGFloat, outerHex: UInt32, innerHex: UInt32) {
                ctx.saveGState()
                ctx.translateBy(x: center.x, y: center.y)
                let petals = 10
                for i in 0..<petals {
                    let a = CGFloat(i) * (2 * .pi / CGFloat(petals))
                    let px = cos(a) * radius * 0.56
                    let py = sin(a) * radius * 0.56
                    fillCircle(ctx, center: CGPoint(x: px, y: py), radius: radius * 0.44, color: RGB(outerHex))
                }
                for i in 0..<7 {
                    let a = CGFloat(i) * (2 * .pi / 7) + 0.3
                    let px = cos(a) * radius * 0.30
                    let py = sin(a) * radius * 0.30
                    fillCircle(ctx, center: CGPoint(x: px, y: py), radius: radius * 0.30, color: RGB(innerHex))
                }
                fillCircle(ctx, center: .zero, radius: radius * 0.22, color: RGB(0xFEF08A))
                ctx.restoreGState()
            }

            // Twin cascading festoon marigold garlands across upper arch
            let drapes: [(startX: CGFloat, endX: CGFloat, yTop: CGFloat, sag: CGFloat, count: Int)] = [
                (folderLeft + 24, 512, folderFrontTop - 22, 165, 9),
                (512, folderRight - 24, folderFrontTop - 22, 165, 9),
                (folderLeft + 80, folderRight - 80, folderFrontTop - 40, 260, 15),
            ]

            for drape in drapes {
                let p0 = CGPoint(x: drape.startX, y: drape.yTop)
                let p2 = CGPoint(x: drape.endX, y: drape.yTop)
                let p1 = CGPoint(x: (drape.startX + drape.endX) * 0.5, y: drape.yTop - drape.sag)

                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xF5C85B, alpha: 0.72).cg)
                ctx.setLineWidth(3.0)
                ctx.move(to: p0)
                ctx.addQuadCurve(to: p2, control: p1)
                ctx.strokePath()
                ctx.restoreGState()

                for i in 0..<drape.count {
                    let t = CGFloat(i) / CGFloat(max(1, drape.count - 1))
                    let x = (1 - t) * (1 - t) * p0.x + 2 * (1 - t) * t * p1.x + t * t * p2.x
                    let y = (1 - t) * (1 - t) * p0.y + 2 * (1 - t) * t * p1.y + t * t * p2.y
                    let isGold = i % 2 == 0
                    drawMarigold(
                        center: CGPoint(x: x, y: y),
                        radius: isGold ? 21 : 18,
                        outerHex: isGold ? 0xF59E0B : 0xEA580C,
                        innerHex: isGold ? 0xFDE047 : 0xFB923C
                    )
                }
            }

            // Three vertical hanging marigold & gold-bell tassels
            let hangingX: [(x: CGFloat, dropY: CGFloat)] = [
                (292, 344),
                (512, 268),
                (732, 344),
            ]
            for h in hangingX {
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xFDE047, alpha: 0.78).cg)
                ctx.setLineWidth(2.6)
                ctx.move(to: CGPoint(x: h.x, y: 580))
                ctx.addLine(to: CGPoint(x: h.x, y: h.dropY))
                ctx.strokePath()
                ctx.restoreGState()

                var my: CGFloat = 532
                var step = 0
                while my > h.dropY + 26 {
                    drawMarigold(
                        center: CGPoint(x: h.x, y: my),
                        radius: 15,
                        outerHex: step % 2 == 0 ? 0xF59E0B : 0xEA580C,
                        innerHex: step % 2 == 0 ? 0xFDE047 : 0xFDBA74
                    )
                    my -= 36
                    step += 1
                }
                // Little shimmering gold bell charm at bottom tip
                let bell = CGMutablePath()
                bell.move(to: CGPoint(x: h.x - 16, y: h.dropY - 6))
                bell.addCurve(
                    to: CGPoint(x: h.x + 16, y: h.dropY - 6),
                    control1: CGPoint(x: h.x - 12, y: h.dropY + 24),
                    control2: CGPoint(x: h.x + 12, y: h.dropY + 24)
                )
                bell.closeSubpath()
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 12, color: RGB(0xFBBF24, alpha: 0.65).cg)
                ctx.addPath(bell)
                ctx.setFillColor(RGB(0xFCD34D).cg)
                ctx.fillPath()
                fillCircle(ctx, center: CGPoint(x: h.x, y: h.dropY - 10), radius: 5.5, color: RGB(0xFFFBEB))
                ctx.restoreGState()
            }

            // Twinkling gold starlight bokeh sparkles
            let sparkles: [(CGPoint, CGFloat)] = [
                (CGPoint(x: 196, y: 262), 18),
                (CGPoint(x: 828, y: 256), 20),
                (CGPoint(x: 388, y: 236), 13),
                (CGPoint(x: 638, y: 224), 14),
                (CGPoint(x: 186, y: 406), 12),
                (CGPoint(x: 836, y: 418), 13),
            ]
            for (pt, r) in sparkles {
                ctx.saveGState()
                ctx.addPath(makeSparkle(center: pt, outerR: r, innerR: r * 0.22))
                ctx.setFillColor(RGB(0xFEF3C7, alpha: 0.90).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }
        }
    }

    // MARK: - 3. Mehndi (Rich Olive-Emerald + Ornate Golden Henna Paisley Arc)

    private static func renderMehndi() -> CGImage {
        drawShell(
            backTop: 0x244230,
            backBottom: 0x102218,
            frontTop: 0x335C41,
            frontMid: 0x21422E,
            frontBottom: 0x142A1D,
            sheetTint: RGB(0xEAD196),
            sheetBorder: RGB(0x78551E, alpha: 0.32),
            isLight: false,
            noiseOpacity: 0.04,
            noiseSeed: 2833
        ) { ctx, _, bounds in
            // Warm antique-gold center halo
            drawRadialGradient(
                ctx,
                colors: [RGB(0xD4AF37, alpha: 0.24), RGB(0xD4AF37, alpha: 0.0)],
                center: CGPoint(x: 512, y: frontCenterY),
                radius: 290
            )

            drawGoldDoubleBorder(ctx, rect: bounds.insetBy(dx: 36, dy: 36), corner: 34, color: RGB(0xDFBD69, alpha: 0.56))

            let gold = RGB(0xE8C773)
            let brightGold = RGB(0xFBE49E)

            // Ornate sweeping paisley (boteh) centered nicely
            ctx.saveGState()
            ctx.translateBy(x: 512, y: frontCenterY - 8)
            ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 16, color: RGB(0x0A160E, alpha: 0.45).cg)

            // Outer graceful paisley silhouette
            let paisley = CGMutablePath()
            paisley.move(to: CGPoint(x: 0, y: -158))
            paisley.addCurve(
                to: CGPoint(x: -116, y: -22),
                control1: CGPoint(x: -82, y: -152),
                control2: CGPoint(x: -128, y: -96)
            )
            paisley.addCurve(
                to: CGPoint(x: 54, y: 158),
                control1: CGPoint(x: -102, y: 92),
                control2: CGPoint(x: 42, y: 98)
            )
            paisley.addCurve(
                to: CGPoint(x: 112, y: -24),
                control1: CGPoint(x: 86, y: 92),
                control2: CGPoint(x: 128, y: 54)
            )
            paisley.addCurve(
                to: CGPoint(x: 0, y: -158),
                control1: CGPoint(x: 98, y: -108),
                control2: CGPoint(x: 68, y: -152)
            )
            paisley.closeSubpath()

            // Soft tinted inner fill
            ctx.addPath(paisley)
            ctx.setFillColor(RGB(0xD4AF37, alpha: 0.14).cg)
            ctx.fillPath()

            // Primary ornate paisley outline
            ctx.addPath(paisley)
            ctx.setStrokeColor(gold.cg)
            ctx.setLineWidth(10)
            ctx.setLineJoin(.round)
            ctx.strokePath()

            // Inner parallel paisley filigree
            ctx.saveGState()
            ctx.scaleBy(x: 0.72, y: 0.72)
            ctx.translateBy(x: 0, y: -12)
            ctx.addPath(paisley)
            ctx.setStrokeColor(brightGold.alpha(0.88).cg)
            ctx.setLineWidth(6.5)
            ctx.strokePath()
            ctx.restoreGState()

            // Central lotus teardrop medallion inside paisley
            let coreCenter = CGPoint(x: -4, y: -44)
            fillCircle(ctx, center: coreCenter, radius: 34, color: RGB(0xE8C773, alpha: 0.25))
            ctx.addEllipse(in: CGRect(x: coreCenter.x - 34, y: coreCenter.y - 34, width: 68, height: 68))
            ctx.setStrokeColor(brightGold.cg)
            ctx.setLineWidth(5.5)
            ctx.strokePath()

            // Scalloped dots hugging central circle
            for i in 0..<10 {
                let a = CGFloat(i) * (2 * .pi / 10)
                fillCircle(
                    ctx,
                    center: CGPoint(x: coreCenter.x + cos(a) * 48, y: coreCenter.y + sin(a) * 48),
                    radius: 5.5,
                    color: brightGold
                )
            }
            fillCircle(ctx, center: coreCenter, radius: 13, color: brightGold)

            // Beaded henna dot arc curving around outer right edge
            for i in 0..<9 {
                let t = CGFloat(i) / 8.0
                let a = -1.2 + t * 2.5
                let rx = cos(a) * 146
                let ry = sin(a) * 158 - 8
                fillCircle(ctx, center: CGPoint(x: rx, y: ry), radius: 5.8, color: gold)
            }

            // Symmetrical henna fern curls flanking base
            for side in [-1.0, 1.0] as [CGFloat] {
                ctx.setStrokeColor(gold.alpha(0.85).cg)
                ctx.setLineWidth(5.0)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: side * 82, y: -136))
                ctx.addCurve(
                    to: CGPoint(x: side * 206, y: -62),
                    control1: CGPoint(x: side * 140, y: -158),
                    control2: CGPoint(x: side * 188, y: -120)
                )
                ctx.strokePath()

                fillCircle(ctx, center: CGPoint(x: side * 214, y: -54), radius: 7.5, color: brightGold)
                fillCircle(ctx, center: CGPoint(x: side * 168, y: -136), radius: 5.0, color: gold)
                fillCircle(ctx, center: CGPoint(x: side * 194, y: -108), radius: 4.5, color: gold)
            }

            // Upper crown swirl tip dot
            fillCircle(ctx, center: CGPoint(x: 54, y: 184), radius: 9.0, color: brightGold)
            fillCircle(ctx, center: CGPoint(x: 24, y: 178), radius: 5.0, color: gold)

            ctx.restoreGState()
        }
    }

    // MARK: - 4. Invitations (Textured Pearl Envelope Flap + Embossed Gold Wax Seal)

    private static func renderInvites() -> CGImage {
        drawShell(
            backTop: 0xDFD6C7,
            backBottom: 0xC4B8A5,
            frontTop: 0xFCF9F4,
            frontMid: 0xF1EBE0,
            frontBottom: 0xE2D8C8,
            sheetTint: RGB(0xFFFFFF),
            sheetBorder: RGB(0xC9A14A, alpha: 0.45),
            isLight: true,
            noiseOpacity: 0.042,
            noiseSeed: 2844
        ) { ctx, _, bounds in
            // Subtle cotton rag fiber texture
            drawLinenWeave(ctx, rect: bounds, opacity: 0.032)

            let flapApex = CGPoint(x: 512, y: 422)

            // Side diagonal envelope pocket folds
            let bottomFold = CGMutablePath()
            bottomFold.move(to: CGPoint(x: folderLeft, y: folderBottom))
            bottomFold.addLine(to: flapApex)
            bottomFold.addLine(to: CGPoint(x: folderRight, y: folderBottom))
            bottomFold.closeSubpath()

            ctx.saveGState()
            ctx.addPath(bottomFold)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xEDE6DA), RGB(0xE2D8C8)],
                start: CGPoint(x: 512, y: flapApex.y),
                end: CGPoint(x: 512, y: folderBottom)
            )
            ctx.restoreGState()

            ctx.saveGState()
            ctx.move(to: CGPoint(x: folderLeft, y: folderBottom + 6))
            ctx.addLine(to: flapApex)
            ctx.addLine(to: CGPoint(x: folderRight, y: folderBottom + 6))
            ctx.setStrokeColor(RGB(0x8D7B64, alpha: 0.24).cg)
            ctx.setLineWidth(2.6)
            ctx.strokePath()
            ctx.restoreGState()

            // Triangular envelope top flap casting soft shadow
            let flap = CGMutablePath()
            flap.move(to: CGPoint(x: folderLeft, y: folderFrontTop))
            flap.addLine(to: CGPoint(x: folderRight, y: folderFrontTop))
            flap.addLine(to: CGPoint(x: 512, y: flapApex.y - 4))
            flap.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x6E5D48, alpha: 0.24).cg)
            ctx.addPath(flap)
            ctx.setFillColor(RGB(0xFAF6EF).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(flap)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFFFFF), RGB(0xF5EFE6), RGB(0xEAE1D2)],
                start: CGPoint(x: 512, y: folderFrontTop),
                end: CGPoint(x: 512, y: flapApex.y)
            )
            drawLinenWeave(ctx, rect: bounds, opacity: 0.03)
            ctx.restoreGState()

            // Delicate gold edge trim along flap V-border
            ctx.saveGState()
            ctx.move(to: CGPoint(x: folderLeft + 24, y: folderFrontTop - 16))
            ctx.addLine(to: CGPoint(x: 512, y: flapApex.y + 18))
            ctx.addLine(to: CGPoint(x: folderRight - 24, y: folderFrontTop - 16))
            ctx.setStrokeColor(RGB(0xC9A14A, alpha: 0.42).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Organic embossed antique-gold wax seal at flap apex
            let sealC = CGPoint(x: 512, y: flapApex.y - 4)
            let waxPath = CGMutablePath()
            let lobes = 16
            for i in 0..<(lobes * 2) {
                let a = CGFloat(i) * (.pi / CGFloat(lobes))
                let wobble: CGFloat = (i % 2 == 0) ? 74 : (i % 4 == 1 ? 66 : 69)
                let pt = CGPoint(x: sealC.x + cos(a) * wobble, y: sealC.y + sin(a) * wobble)
                if i == 0 { waxPath.move(to: pt) } else { waxPath.addLine(to: pt) }
            }
            waxPath.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x523C14, alpha: 0.36).cg)
            ctx.addPath(waxPath)
            ctx.setFillColor(RGB(0xC99E3D).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(waxPath)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFBE7A3), RGB(0xD4AF49), RGB(0x9E7522), RGB(0x745314)],
                center: CGPoint(x: sealC.x - 18, y: sealC.y + 20),
                radius: 88
            )
            ctx.restoreGState()

            // Recessed inner ring stamp
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: sealC.x - 48, y: sealC.y - 48, width: 96, height: 96))
            ctx.setStrokeColor(RGB(0x6E4D12, alpha: 0.55).cg)
            ctx.setLineWidth(4.5)
            ctx.strokePath()
            ctx.addEllipse(in: CGRect(x: sealC.x - 45, y: sealC.y - 45, width: 90, height: 90))
            ctx.setStrokeColor(RGB(0xFFF3C4, alpha: 0.65).cg)
            ctx.setLineWidth(1.8)
            ctx.strokePath()

            // Embossed heart motif inside seal
            let heart = makeHeartPath(center: CGPoint(x: sealC.x, y: sealC.y + 2), size: 48)
            ctx.addPath(heart)
            ctx.setFillColor(RGB(0x7C5916, alpha: 0.48).cg)
            ctx.fillPath()
            ctx.saveGState()
            ctx.translateBy(x: 0, y: 2)
            ctx.addPath(heart)
            ctx.setStrokeColor(RGB(0xFFF3C4, alpha: 0.72).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
            ctx.restoreGState()
        }
    }

    // MARK: - 5. Album (Warm Linen Bookcloth + Fine Gold Double Border & Camera/Heart)

    private static func renderPhotos() -> CGImage {
        drawShell(
            backTop: 0xBCA991,
            backBottom: 0x99856C,
            frontTop: 0xDBD0BF,
            frontMid: 0xC8B69D,
            frontBottom: 0xB09C82,
            sheetTint: RGB(0xFCF8F0),
            sheetBorder: RGB(0xC9A14A, alpha: 0.36),
            isLight: true,
            noiseOpacity: 0.04,
            noiseSeed: 2855
        ) { ctx, _, bounds in
            // Tactile woven bookcloth linen crosshatch
            drawLinenWeave(ctx, rect: bounds, opacity: 0.095)

            // Raised hardcover spine groove along left edge
            ctx.saveGState()
            ctx.setFillColor(RGB(0x6E5B45, alpha: 0.14).cg)
            ctx.fill(CGRect(x: folderLeft, y: bounds.minY, width: 58, height: bounds.height))
            ctx.setFillColor(RGB(0x4E3E2E, alpha: 0.20).cg)
            ctx.fill(CGRect(x: folderLeft + 58, y: bounds.minY, width: 5, height: bounds.height))
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.24).cg)
            ctx.fill(CGRect(x: folderLeft + 63, y: bounds.minY, width: 3, height: bounds.height))
            ctx.restoreGState()

            // Fine gold-foil double border frame centered on cover area (right of spine)
            let frameRect = CGRect(x: folderLeft + 100, y: folderBottom + 46, width: (folderRight - folderLeft) - 146, height: (folderFrontTop - folderBottom) - 92)
            drawGoldDoubleBorder(ctx, rect: frameRect, corner: 20, color: RGB(0xA47B2B, alpha: 0.72))

            // Tiny corner diamond ornaments
            for corner in [
                CGPoint(x: frameRect.minX + 20, y: frameRect.maxY - 20),
                CGPoint(x: frameRect.maxX - 20, y: frameRect.maxY - 20),
                CGPoint(x: frameRect.minX + 20, y: frameRect.minY + 20),
                CGPoint(x: frameRect.maxX - 20, y: frameRect.minY + 20),
            ] {
                let d = CGMutablePath()
                d.move(to: CGPoint(x: corner.x, y: corner.y + 6))
                d.addLine(to: CGPoint(x: corner.x + 6, y: corner.y))
                d.addLine(to: CGPoint(x: corner.x, y: corner.y - 6))
                d.addLine(to: CGPoint(x: corner.x - 6, y: corner.y))
                d.closeSubpath()
                ctx.addPath(d)
                ctx.setFillColor(RGB(0xDFBD69, alpha: 0.85).cg)
                ctx.fillPath()
            }

            // Gold-foil minimalist camera with heart lens
            let c = CGPoint(x: frameRect.midX, y: frameRect.midY + 6)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 6, color: RGB(0x523E20, alpha: 0.22).cg)

            let camBody = CGPath(roundedRect: CGRect(x: c.x - 106, y: c.y - 72, width: 212, height: 136), cornerWidth: 22, cornerHeight: 22, transform: nil)
            let bump = CGMutablePath()
            bump.move(to: CGPoint(x: c.x - 46, y: c.y + 64))
            bump.addLine(to: CGPoint(x: c.x - 32, y: c.y + 88))
            bump.addLine(to: CGPoint(x: c.x + 32, y: c.y + 88))
            bump.addLine(to: CGPoint(x: c.x + 46, y: c.y + 64))
            bump.closeSubpath()

            ctx.addPath(bump)
            ctx.setStrokeColor(RGB(0x9E7522).cg)
            ctx.setLineWidth(7.5)
            ctx.setLineJoin(.round)
            ctx.strokePath()

            ctx.addPath(camBody)
            ctx.setFillColor(RGB(0xFCF8F0, alpha: 0.30).cg)
            ctx.fillPath()
            ctx.addPath(camBody)
            ctx.setStrokeColor(RGB(0x9E7522).cg)
            ctx.setLineWidth(8.0)
            ctx.strokePath()

            // Outer lens ring
            ctx.addEllipse(in: CGRect(x: c.x - 46, y: c.y - 50, width: 92, height: 92))
            ctx.setStrokeColor(RGB(0x9E7522).cg)
            ctx.setLineWidth(7.0)
            ctx.strokePath()

            // Viewfinder flash dot
            fillCircle(ctx, center: CGPoint(x: c.x + 74, y: c.y + 38), radius: 8, color: RGB(0xB88B2E))

            // Delicate heart inside camera lens
            ctx.addPath(makeHeartPath(center: CGPoint(x: c.x, y: c.y - 4), size: 42))
            ctx.setFillColor(RGB(0xB88B2E).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
    }

    // MARK: - 6. Vows (Soft Blush Rose + Delicate Gold Ribbon & Calligraphy Nib/Heart)

    private static func renderVows() -> CGImage {
        drawShell(
            backTop: 0xD49EA5,
            backBottom: 0xB87E86,
            frontTop: 0xF9DDE1,
            frontMid: 0xF0C7CD,
            frontBottom: 0xE2AFB7,
            sheetTint: RGB(0xFFFBF7),
            sheetBorder: RGB(0xC9A14A, alpha: 0.36),
            isLight: true,
            noiseOpacity: 0.032,
            noiseSeed: 2866
        ) { ctx, _, bounds in
            // Romantic blush silk luminance
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFF7F8, alpha: 0.72), RGB(0xF9DDE1, alpha: 0.0)],
                center: CGPoint(x: 512, y: frontCenterY + 24),
                radius: 310
            )

            // Delicate vertical satin gold ribbon offset slightly left
            let ribX: CGFloat = 204
            let ribRect = CGRect(x: ribX, y: bounds.minY, width: 22, height: bounds.height)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 2, height: 0), blur: 10, color: RGB(0x8E5660, alpha: 0.22).cg)
            ctx.setFillColor(RGB(0xC9A043).cg)
            ctx.fill(ribRect)
            ctx.restoreGState()

            ctx.saveGState()
            ctx.clip(to: ribRect)
            drawLinearGradient(
                ctx,
                colors: [RGB(0xF5DD97), RGB(0xC9A043), RGB(0xE8C873), RGB(0xB28629)],
                start: CGPoint(x: ribX, y: 512),
                end: CGPoint(x: ribX + 22, y: 512)
            )
            ctx.restoreGState()

            drawGoldDoubleBorder(ctx, rect: bounds.insetBy(dx: 38, dy: 38), corner: 34, color: RGB(0xB88B34, alpha: 0.48))

            // Hero minimalist gold calligraphy nib pointing delicately downward
            let cx: CGFloat = 532
            let cy: CGFloat = frontCenterY + 12

            ctx.saveGState()
            ctx.translateBy(x: cx, y: cy)
            ctx.rotate(by: -0.22) // subtle graceful writing tilt
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x8E5660, alpha: 0.28).cg)

            // Nib collar base at top
            let collar = CGPath(roundedRect: CGRect(x: -54, y: 82, width: 108, height: 34), cornerWidth: 10, cornerHeight: 10, transform: nil)
            ctx.saveGState()
            ctx.addPath(collar)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFF3C4), RGB(0xC99E3D), RGB(0x8E681E)],
                start: CGPoint(x: -54, y: 99),
                end: CGPoint(x: 54, y: 99)
            )
            ctx.restoreGState()

            // Fountain-pen nib body pointing down to (0, -148)
            let nib = CGMutablePath()
            nib.move(to: CGPoint(x: 0, y: -148))
            nib.addCurve(
                to: CGPoint(x: -74, y: -6),
                control1: CGPoint(x: -22, y: -92),
                control2: CGPoint(x: -56, y: -48)
            )
            nib.addCurve(
                to: CGPoint(x: -44, y: 82),
                control1: CGPoint(x: -78, y: 24),
                control2: CGPoint(x: -58, y: 58)
            )
            nib.addLine(to: CGPoint(x: 44, y: 82))
            nib.addCurve(
                to: CGPoint(x: 74, y: -6),
                control1: CGPoint(x: 58, y: 58),
                control2: CGPoint(x: 78, y: 24)
            )
            nib.addCurve(
                to: CGPoint(x: 0, y: -148),
                control1: CGPoint(x: 56, y: -48),
                control2: CGPoint(x: 22, y: -92)
            )
            nib.closeSubpath()

            ctx.saveGState()
            ctx.addPath(nib)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFF6D2), RGB(0xDFBC62), RGB(0xB88A2E), RGB(0xDFBC62)],
                locations: [0.0, 0.35, 0.65, 1.0],
                start: CGPoint(x: -74, y: 40),
                end: CGPoint(x: 74, y: -40)
            )
            ctx.restoreGState()

            ctx.addPath(nib)
            ctx.setStrokeColor(RGB(0x8C661A, alpha: 0.72).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()

            // Ink slit down to point
            ctx.setStrokeColor(RGB(0x7C5318, alpha: 0.80).cg)
            ctx.setLineWidth(4.5)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 0, y: -142))
            ctx.addLine(to: CGPoint(x: 0, y: -16))
            ctx.strokePath()

            // Heart-shaped breather hole!
            ctx.addPath(makeHeartPath(center: CGPoint(x: 0, y: -8), size: 36))
            ctx.setFillColor(RGB(0xE8B4BC).cg)
            ctx.fillPath()
            ctx.addPath(makeHeartPath(center: CGPoint(x: 0, y: -8), size: 36))
            ctx.setStrokeColor(RGB(0x8C661A, alpha: 0.72).cg)
            ctx.setLineWidth(2.4)
            ctx.strokePath()

            ctx.restoreGState()

            // Graceful golden calligraphy ink flourish trailing from nib tip
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xB88B34, alpha: 0.72).cg)
            ctx.setLineWidth(4.5)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 498, y: frontCenterY - 134))
            ctx.addCurve(
                to: CGPoint(x: 746, y: frontCenterY - 122),
                control1: CGPoint(x: 560, y: frontCenterY - 168),
                control2: CGPoint(x: 682, y: frontCenterY - 82)
            )
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    // MARK: - 7. Venue (Eucalyptus Sage + Elegant Minimal Floral Arch)

    private static func renderVenue() -> CGImage {
        drawShell(
            backTop: 0x6C8875,
            backBottom: 0x4F6958,
            frontTop: 0xA8BFA9,
            frontMid: 0x87A28D,
            frontBottom: 0x67836D,
            sheetTint: RGB(0xFAF7F0),
            sheetBorder: RGB(0x67836D, alpha: 0.28),
            isLight: true,
            noiseOpacity: 0.036,
            noiseSeed: 2877
        ) { ctx, _, bounds in
            // Sunlit garden glow radiating through the archway opening
            drawRadialGradient(
                ctx,
                colors: [RGB(0xF8FBF5, alpha: 0.62), RGB(0xDCEADF, alpha: 0.16), RGB(0xDCEADF, alpha: 0.0)],
                center: CGPoint(x: 512, y: frontCenterY + 12),
                radius: 260
            )

            // Elegant slender double champagne-gold arch
            let archW: CGFloat = 292
            let archR = archW * 0.5
            let baseY: CGFloat = folderBottom + 64
            let springY: CGFloat = 456

            let outerArch = CGMutablePath()
            outerArch.move(to: CGPoint(x: 512 - archR, y: baseY))
            outerArch.addLine(to: CGPoint(x: 512 - archR, y: springY))
            outerArch.addArc(center: CGPoint(x: 512, y: springY), radius: archR, startAngle: .pi, endAngle: 0, clockwise: true)
            outerArch.addLine(to: CGPoint(x: 512 + archR, y: baseY))

            let innerArch = CGMutablePath()
            let inR = archR - 18
            innerArch.move(to: CGPoint(x: 512 - inR, y: baseY))
            innerArch.addLine(to: CGPoint(x: 512 - inR, y: springY))
            innerArch.addArc(center: CGPoint(x: 512, y: springY), radius: inR, startAngle: .pi, endAngle: 0, clockwise: true)
            innerArch.addLine(to: CGPoint(x: 512 + inR, y: baseY))

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x364A3B, alpha: 0.25).cg)
            ctx.addPath(outerArch)
            ctx.setStrokeColor(RGB(0xE8D19A).cg)
            ctx.setLineWidth(7.5)
            ctx.setLineCap(.round)
            ctx.strokePath()

            ctx.addPath(innerArch)
            ctx.setStrokeColor(RGB(0xF6E8C4, alpha: 0.85).cg)
            ctx.setLineWidth(3.5)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()

            // Delicate ground line
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xF6E8C4, alpha: 0.65).cg)
            ctx.setLineWidth(3.5)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 266, y: baseY))
            ctx.addLine(to: CGPoint(x: 758, y: baseY))
            ctx.strokePath()
            ctx.restoreGState()

            // Tiny suspended sparkle charm hanging from crown of arch
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xF6E8C4, alpha: 0.85).cg)
            ctx.setLineWidth(2.0)
            ctx.move(to: CGPoint(x: 512, y: springY + inR))
            ctx.addLine(to: CGPoint(x: 512, y: springY + inR - 58))
            ctx.strokePath()
            ctx.addPath(makeSparkle(center: CGPoint(x: 512, y: springY + inR - 64), outerR: 19, innerR: 4.0))
            ctx.setFillColor(RGB(0xFFFDF2).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Helper leaf sprig
            func drawLeaf(at pt: CGPoint, angle: CGFloat, len: CGFloat, wid: CGFloat, color: RGB) {
                ctx.saveGState()
                ctx.translateBy(x: pt.x, y: pt.y)
                ctx.rotate(by: angle)
                ctx.addEllipse(in: CGRect(x: 0, y: -wid * 0.5, width: len, height: wid))
                ctx.setFillColor(color.cg)
                ctx.fillPath()
                ctx.restoreGState()
            }

            // Lush asymmetric floral garland cluster at upper-left arch curve
            let leftCluster = CGPoint(x: 512 - archR * 0.72, y: springY + archR * 0.72)
            for (dx, dy, ang) in [(-46, 8, 2.7), (-28, 34, 2.1), (-58, -18, 3.2), (16, 46, 1.3), (-4, -30, -2.5), (36, 26, 0.7)] as [(CGFloat, CGFloat, CGFloat)] {
                drawLeaf(at: CGPoint(x: leftCluster.x + dx, y: leftCluster.y + dy), angle: ang, len: 42, wid: 19, color: RGB(0x47644E))
            }
            for (dx, dy, r, hex) in [
                (-12, 8, 24, 0xFFFDF8),
                (18, 22, 19, 0xF3CDD3),
                (-34, -8, 17, 0xEAB7C0),
                (6, -12, 15, 0xFAF3E7),
            ] as [(CGFloat, CGFloat, CGFloat, UInt32)] {
                fillCircle(ctx, center: CGPoint(x: leftCluster.x + dx, y: leftCluster.y + dy), radius: r, color: RGB(hex))
                fillCircle(ctx, center: CGPoint(x: leftCluster.x + dx, y: leftCluster.y + dy), radius: r * 0.42, color: RGB(hex).blended(with: RGB(0xC99E3D), amount: 0.25))
            }

            // Matching delicate smaller sprig on lower-right arch shoulder
            let rightCluster = CGPoint(x: 512 + archR * 0.98, y: springY - 22)
            for (dx, dy, ang) in [(6, 28, 1.1), (12, -26, -0.9), (-16, 18, 2.2), (18, 0, 0.2)] as [(CGFloat, CGFloat, CGFloat)] {
                drawLeaf(at: CGPoint(x: rightCluster.x + dx, y: rightCluster.y + dy), angle: ang, len: 36, wid: 16, color: RGB(0x47644E))
            }
            fillCircle(ctx, center: rightCluster, radius: 19, color: RGB(0xFFFDF8))
            fillCircle(ctx, center: CGPoint(x: rightCluster.x + 8, y: rightCluster.y + 18), radius: 13, color: RGB(0xF3CDD3))
            fillCircle(ctx, center: CGPoint(x: rightCluster.x - 6, y: rightCluster.y - 16), radius: 12, color: RGB(0xFAF3E7))

            // Inset faint hairline
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: bounds.insetBy(dx: 36, dy: 36), cornerWidth: 34, cornerHeight: 34, transform: nil))
            ctx.setStrokeColor(RGB(0xF6E8C4, alpha: 0.28).cg)
            ctx.setLineWidth(1.8)
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    // MARK: - 8. Guest List (Warm Taupe/Gold + Crisp Minimalist Table Frame)

    private static func renderGuests() -> CGImage {
        drawShell(
            backTop: 0x908070,
            backBottom: 0x6F6052,
            frontTop: 0xBCAC9B,
            frontMid: 0xA2907E,
            frontBottom: 0x867463,
            sheetTint: RGB(0xFCF8F1),
            sheetBorder: RGB(0xB88C34, alpha: 0.34),
            isLight: true,
            noiseOpacity: 0.038,
            noiseSeed: 2888
        ) { ctx, _, bounds in
            drawLinenWeave(ctx, rect: bounds, opacity: 0.055)
            drawGoldDoubleBorder(ctx, rect: bounds.insetBy(dx: 36, dy: 36), corner: 34, color: RGB(0xF0D594, alpha: 0.58))

            // Minimalist cream & gold seating ledger / table card
            let cardRect = CGRect(x: 274, y: 262, width: 476, height: 324)
            let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 20, cornerHeight: 20, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x43372C, alpha: 0.26).cg)
            ctx.addPath(cardPath)
            ctx.setFillColor(RGB(0xFFFDF8).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(cardPath)
            ctx.setStrokeColor(RGB(0xC9A14A, alpha: 0.72).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()

            let innerCard = CGPath(roundedRect: cardRect.insetBy(dx: 12, dy: 12), cornerWidth: 12, cornerHeight: 12, transform: nil)
            ctx.addPath(innerCard)
            ctx.setStrokeColor(RGB(0xC9A14A, alpha: 0.42).cg)
            ctx.setLineWidth(1.6)
            ctx.strokePath()
            ctx.restoreGState()

            // Minimalist header divider with tiny gold diamond
            ctx.saveGState()
            let hy = cardRect.maxY - 66
            ctx.setStrokeColor(RGB(0xC9A14A, alpha: 0.65).cg)
            ctx.setLineWidth(2.4)
            ctx.move(to: CGPoint(x: cardRect.minX + 54, y: hy))
            ctx.addLine(to: CGPoint(x: cardRect.midX - 18, y: hy))
            ctx.move(to: CGPoint(x: cardRect.midX + 18, y: hy))
            ctx.addLine(to: CGPoint(x: cardRect.maxX - 54, y: hy))
            ctx.strokePath()

            // Header bar placeholder
            ctx.addPath(CGPath(roundedRect: CGRect(x: cardRect.midX - 76, y: hy + 18, width: 152, height: 12), cornerWidth: 6, cornerHeight: 6, transform: nil))
            ctx.setFillColor(RGB(0x9A846F, alpha: 0.65).cg)
            ctx.fillPath()

            let diamond = CGMutablePath()
            diamond.move(to: CGPoint(x: cardRect.midX, y: hy + 8))
            diamond.addLine(to: CGPoint(x: cardRect.midX + 8, y: hy))
            diamond.addLine(to: CGPoint(x: cardRect.midX, y: hy - 8))
            diamond.addLine(to: CGPoint(x: cardRect.midX - 8, y: hy))
            diamond.closeSubpath()
            ctx.addPath(diamond)
            ctx.setFillColor(RGB(0xC9A14A).cg)
            ctx.fillPath()

            // Crisp symmetrical table seating list rows (check dots + golden lines)
            for row in 0..<4 {
                let ry = hy - 54 - CGFloat(row) * 44
                fillCircle(ctx, center: CGPoint(x: cardRect.minX + 68, y: ry), radius: 7.5, color: RGB(row < 2 ? 0xC9A14A : 0xD8CBB8))
                let barW: CGFloat = row % 2 == 0 ? 196 : 168
                ctx.addPath(CGPath(roundedRect: CGRect(x: cardRect.minX + 94, y: ry - 5, width: barW, height: 10), cornerWidth: 5, cornerHeight: 5, transform: nil))
                ctx.setFillColor(RGB(0x8C7B6B, alpha: 0.50).cg)
                ctx.fillPath()

                // Right seat tag pill
                ctx.addPath(CGPath(roundedRect: CGRect(x: cardRect.maxX - 96, y: ry - 5, width: 42, height: 10), cornerWidth: 5, cornerHeight: 5, transform: nil))
                ctx.setFillColor(RGB(0xC9A14A, alpha: 0.55).cg)
                ctx.fillPath()
            }
            ctx.restoreGState()
        }
    }

    // MARK: - 9. Florals (Muted Cream + Soft Illustrated White & Blush Rose Cluster)

    private static func renderBouquet() -> CGImage {
        drawShell(
            backTop: 0xDFD6C5,
            backBottom: 0xC4B7A2,
            frontTop: 0xFAF6EE,
            frontMid: 0xF2EADC,
            frontBottom: 0xE5D9C7,
            sheetTint: RGB(0xEEF3EB),
            sheetBorder: RGB(0x88A086, alpha: 0.28),
            isLight: true,
            noiseOpacity: 0.036,
            noiseSeed: 2899
        ) { ctx, _, bounds in
            // Gentle soft paper vignette glow
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF, alpha: 0.70), RGB(0xF2EADC, alpha: 0.0)],
                center: CGPoint(x: 512, y: frontCenterY + 26),
                radius: 300
            )
            drawGoldDoubleBorder(ctx, rect: bounds.insetBy(dx: 36, dy: 36), corner: 34, color: RGB(0xC8B088, alpha: 0.42))

            let cx: CGFloat = 512
            let cy: CGFloat = frontCenterY + 20

            // Eucalyptus stems & leaves fanning gracefully downward and outward
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0x768D74, alpha: 0.72).cg)
            ctx.setLineWidth(5.0)
            ctx.setLineCap(.round)
            for endX in [456, 492, 512, 534, 568] as [CGFloat] {
                ctx.move(to: CGPoint(x: endX, y: cy - 30))
                ctx.addQuadCurve(to: CGPoint(x: cx + (cx - endX) * 0.35, y: cy - 178), control: CGPoint(x: cx, y: cy - 102))
            }
            ctx.strokePath()
            ctx.restoreGState()

            func drawLeaf(at pt: CGPoint, angle: CGFloat, len: CGFloat, wid: CGFloat, hex: UInt32) {
                ctx.saveGState()
                ctx.translateBy(x: pt.x, y: pt.y)
                ctx.rotate(by: angle)
                let p = CGMutablePath()
                p.move(to: .zero)
                p.addQuadCurve(to: CGPoint(x: len, y: 0), control: CGPoint(x: len * 0.5, y: wid))
                p.addQuadCurve(to: .zero, control: CGPoint(x: len * 0.5, y: -wid))
                p.closeSubpath()
                ctx.addPath(p)
                ctx.setFillColor(RGB(hex).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }

            // Layered sage foliage backdrop
            let leafSpecs: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, UInt32)] = [
                (-60, 28, 2.5, 96, 44, 0x8BA387),
                (-74, -22, 3.0, 92, 42, 0x769072),
                (56, 30, 0.55, 98, 44, 0x8BA387),
                (70, -16, 0.1, 90, 40, 0x769072),
                (-16, 62, 1.85, 86, 38, 0x9CB298),
                (22, 58, 1.15, 86, 38, 0x9CB298),
                (-38, -62, -2.3, 82, 36, 0x8BA387),
                (40, -64, -0.8, 82, 36, 0x8BA387),
            ]
            for (dx, dy, ang, len, wid, hex) in leafSpecs {
                drawLeaf(at: CGPoint(x: cx + dx, y: cy + dy), angle: ang, len: len, wid: wid, hex: hex)
            }

            // Layered illustrated rose helper
            func drawRose(center: CGPoint, radius: CGFloat, outer: UInt32, mid: UInt32, inner: UInt32, core: UInt32) {
                ctx.saveGState()
                ctx.translateBy(x: center.x, y: center.y)
                ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 12, color: RGB(0x6D564C, alpha: 0.16).cg)
                for i in 0..<5 {
                    let a = CGFloat(i) * (2 * .pi / 5) + 0.2
                    fillCircle(ctx, center: CGPoint(x: cos(a) * radius * 0.44, y: sin(a) * radius * 0.44), radius: radius * 0.56, color: RGB(outer))
                }
                ctx.setShadow(offset: .zero, blur: 0, color: nil)
                for i in 0..<5 {
                    let a = CGFloat(i) * (2 * .pi / 5) + 0.82
                    fillCircle(ctx, center: CGPoint(x: cos(a) * radius * 0.28, y: sin(a) * radius * 0.28), radius: radius * 0.42, color: RGB(mid))
                }
                for i in 0..<4 {
                    let a = CGFloat(i) * (2 * .pi / 4)
                    fillCircle(ctx, center: CGPoint(x: cos(a) * radius * 0.16, y: sin(a) * radius * 0.16), radius: radius * 0.28, color: RGB(inner))
                }
                fillCircle(ctx, center: .zero, radius: radius * 0.20, color: RGB(core))
                // Delicate swirl petal highlight line
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.55).cg)
                ctx.setLineWidth(2.4)
                ctx.addArc(center: .zero, radius: radius * 0.24, startAngle: 0.4, endAngle: 2.8, clockwise: false)
                ctx.strokePath()
                ctx.restoreGState()
            }

            // Bouquet of three romantic roses
            drawRose(center: CGPoint(x: cx - 58, y: cy + 2), radius: 52, outer: 0xF7D9DE, mid: 0xEEBBC4, inner: 0xDF9BA8, core: 0xCB7E8C)
            drawRose(center: CGPoint(x: cx + 56, y: cy - 6), radius: 50, outer: 0xFFFDF8, mid: 0xF6EFE3, inner: 0xEADEC9, core: 0xD9C6A5)
            drawRose(center: CGPoint(x: cx + 2, y: cy + 52), radius: 58, outer: 0xFBE4E7, mid: 0xF2C6CD, inner: 0xE29FA9, core: 0xCC7B89)

            // Scattered baby's breath ivory pearl buds
            for (dx, dy) in [(-104, 62), (-96, 80), (96, 56), (112, 34), (-64, -76), (78, -68), (-16, 128), (34, 118)] as [(CGFloat, CGFloat)] {
                fillCircle(ctx, center: CGPoint(x: cx + dx, y: cy + dy), radius: 7.5, color: RGB(0xFFFFFF))
            }

            // Delicate champagne-gold satin ribbon knot tying stems
            let tieY = cy - 118
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xC9A14A).cg)
            ctx.setLineWidth(9.0)
            ctx.setLineCap(.round)
            // Left loop
            ctx.addEllipse(in: CGRect(x: cx - 58, y: tieY - 10, width: 52, height: 30))
            ctx.strokePath()
            // Right loop
            ctx.addEllipse(in: CGRect(x: cx + 6, y: tieY - 10, width: 52, height: 30))
            ctx.strokePath()
            // Ribbon tails
            ctx.move(to: CGPoint(x: cx - 6, y: tieY - 4))
            ctx.addQuadCurve(to: CGPoint(x: cx - 44, y: tieY - 58), control: CGPoint(x: cx - 18, y: tieY - 36))
            ctx.move(to: CGPoint(x: cx + 6, y: tieY - 4))
            ctx.addQuadCurve(to: CGPoint(x: cx + 44, y: tieY - 58), control: CGPoint(x: cx + 18, y: tieY - 36))
            ctx.strokePath()
            fillCircle(ctx, center: CGPoint(x: cx, y: tieY + 2), radius: 11, color: RGB(0xDFBC69))
            ctx.restoreGState()
        }
    }

    // MARK: - 10. Honeymoon (Golden Sunset Blush + Delicate Boarding/Heart Crest)

    private static func renderHoneymoon() -> CGImage {
        drawShell(
            backTop: 0xBC7069,
            backBottom: 0x8F4948,
            frontTop: 0xFEE5C9,
            frontMid: 0xF7B8A7,
            frontBottom: 0xDC848E,
            sheetTint: RGB(0xFFFBF5),
            sheetBorder: RGB(0xC9A14A, alpha: 0.35),
            isLight: true,
            noiseOpacity: 0.032,
            noiseSeed: 2910
        ) { ctx, _, bounds in
            // Glowing golden horizon sunset orb
            let sunCenter = CGPoint(x: 512, y: 408)
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFBEB, alpha: 0.90), RGB(0xFDE68A, alpha: 0.45), RGB(0xFBBF24, alpha: 0.0)],
                center: sunCenter,
                radius: 230
            )
            fillCircle(ctx, center: sunCenter, radius: 92, color: RGB(0xFFF6D6, alpha: 0.72))

            // Delicate horizontal sunset ocean haze bands
            ctx.saveGState()
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.28).cg)
            ctx.addPath(CGPath(roundedRect: CGRect(x: 150, y: 318, width: 220, height: 18), cornerWidth: 9, cornerHeight: 9, transform: nil))
            ctx.addPath(CGPath(roundedRect: CGRect(x: 660, y: 344, width: 204, height: 16), cornerWidth: 8, cornerHeight: 8, transform: nil))
            ctx.addPath(CGPath(roundedRect: CGRect(x: 230, y: 584, width: 170, height: 14), cornerWidth: 7, cornerHeight: 7, transform: nil))
            ctx.fillPath()
            ctx.restoreGState()

            drawGoldDoubleBorder(ctx, rect: bounds.insetBy(dx: 36, dy: 36), corner: 34, color: RGB(0xB88542, alpha: 0.48))

            // Romantic vintage oval boarding / passport crest
            let crest = CGRect(x: 344, y: 266, width: 336, height: 320)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: RGB(0x8C434B, alpha: 0.22).cg)
            ctx.addEllipse(in: crest)
            ctx.setFillColor(RGB(0xFFFDF8, alpha: 0.86).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addEllipse(in: crest)
            ctx.setStrokeColor(RGB(0xC99E49).cg)
            ctx.setLineWidth(4.5)
            ctx.strokePath()

            ctx.addEllipse(in: crest.insetBy(dx: 14, dy: 14))
            ctx.setStrokeColor(RGB(0xC99E49, alpha: 0.65).cg)
            ctx.setLineWidth(2.0)
            ctx.setLineDash(phase: 0, lengths: [8, 7])
            ctx.strokePath()
            ctx.setLineDash(phase: 0, lengths: [])
            ctx.restoreGState()

            // Inside crest: curved dashed contrail path ending in tiny plane silhouette & heart
            ctx.saveGState()
            let trail = CGMutablePath()
            trail.move(to: CGPoint(x: 416, y: 362))
            trail.addCurve(
                to: CGPoint(x: 562, y: 472),
                control1: CGPoint(x: 476, y: 334),
                control2: CGPoint(x: 520, y: 416)
            )
            ctx.addPath(trail)
            ctx.setStrokeColor(RGB(0xC99E49, alpha: 0.82).cg)
            ctx.setLineWidth(3.5)
            ctx.setLineDash(phase: 0, lengths: [9, 8])
            ctx.strokePath()
            ctx.setLineDash(phase: 0, lengths: [])

            // Tiny minimalist heart nestled inside the lower loop of crest
            ctx.addPath(makeHeartPath(center: CGPoint(x: 512, y: 396), size: 70))
            ctx.setFillColor(RGB(0xDF7A87).cg)
            ctx.fillPath()

            // Delicate rotated airplane icon flying along upper-right tangent
            ctx.saveGState()
            ctx.translateBy(x: 586, y: 486)
            ctx.rotate(by: 0.62)
            let plane = CGMutablePath()
            plane.move(to: CGPoint(x: 28, y: 0))
            plane.addLine(to: CGPoint(x: -14, y: 6))
            plane.addLine(to: CGPoint(x: -22, y: 20))
            plane.addLine(to: CGPoint(x: -28, y: 20))
            plane.addLine(to: CGPoint(x: -20, y: 4))
            plane.addLine(to: CGPoint(x: -34, y: 3))
            plane.addLine(to: CGPoint(x: -38, y: 10))
            plane.addLine(to: CGPoint(x: -42, y: 10))
            plane.addLine(to: CGPoint(x: -40, y: 0))
            plane.addLine(to: CGPoint(x: -42, y: -10))
            plane.addLine(to: CGPoint(x: -38, y: -10))
            plane.addLine(to: CGPoint(x: -34, y: -3))
            plane.addLine(to: CGPoint(x: -20, y: -4))
            plane.addLine(to: CGPoint(x: -28, y: -20))
            plane.addLine(to: CGPoint(x: -22, y: -20))
            plane.addLine(to: CGPoint(x: -14, y: -6))
            plane.closeSubpath()
            ctx.addPath(plane)
            ctx.setFillColor(RGB(0xB88533).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Tiny boarding-pass notches flanking bottom horizon
            ctx.setStrokeColor(RGB(0xC99E49, alpha: 0.72).cg)
            ctx.setLineWidth(2.6)
            ctx.move(to: CGPoint(x: 422, y: 328))
            ctx.addLine(to: CGPoint(x: 602, y: 328))
            ctx.strokePath()
            ctx.restoreGState()

            // Twinkling twilight sparkles
            ctx.saveGState()
            for (pt, r) in [
                (CGPoint(x: 224, y: 560), 17.0),
                (CGPoint(x: 794, y: 544), 19.0),
                (CGPoint(x: 742, y: 618), 11.0),
                (CGPoint(x: 288, y: 626), 12.0),
            ] as [(CGPoint, CGFloat)] {
                ctx.addPath(makeSparkle(center: pt, outerR: r, innerR: r * 0.22))
                ctx.setFillColor(RGB(0xFFFDF2, alpha: 0.90).cg)
                ctx.fillPath()
            }
            ctx.restoreGState()
        }
    }
}
