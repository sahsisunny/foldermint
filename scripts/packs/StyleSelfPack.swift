import AppKit
import CoreGraphics
import CoreText
import Foundation

enum StyleSelfPack {
    private struct Palette {
        let backTop: RGB
        let backBottom: RGB
        let frontTop: RGB
        let frontMid: RGB
        let frontBottom: RGB
        let sheetTint: RGB
        let sheetTrim: RGB
        let accentGlow: RGB
        let frameColor: RGB
        let isLight: Bool
        let noiseSeed: UInt64
        let silkSheen: Bool

        init(
            backTop: RGB,
            backBottom: RGB,
            frontTop: RGB,
            frontMid: RGB,
            frontBottom: RGB,
            sheetTint: RGB,
            sheetTrim: RGB,
            accentGlow: RGB,
            frameColor: RGB,
            isLight: Bool,
            noiseSeed: UInt64,
            silkSheen: Bool = false
        ) {
            self.backTop = backTop
            self.backBottom = backBottom
            self.frontTop = frontTop
            self.frontMid = frontMid
            self.frontBottom = frontBottom
            self.sheetTint = sheetTint
            self.sheetTrim = sheetTrim
            self.accentGlow = accentGlow
            self.frameColor = frameColor
            self.isLight = isLight
            self.noiseSeed = noiseSeed
            self.silkSheen = silkSheen
        }
    }

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packID = "pack-style-self"
        let category = "Style & Self"
        let coverRel = "IconPacks/Covers/style-self-cover.png"

        let pack = PackSpec(
            id: packID,
            name: "Style & Self",
            description: "Ten refined editorial folders for wardrobe, skincare, journaling, fragrance, lookbooks, and self-care.",
            coverImagePath: coverRel,
            isPaid: true,
            sortOrder: 16
        )

        let definitions: [(id: String, name: String, render: () -> CGImage)] = [
            ("style-wardrobe", "Wardrobe", renderWardrobe),
            ("style-skincare", "Skincare", renderSkincare),
            ("style-perfume", "Fragrance", renderFragrance),
            ("style-lookbook", "Lookbook", renderLookbook),
            ("style-jewelry", "Jewelry", renderJewelry),
            ("style-journal", "Journal", renderJournal),
            ("style-spa", "Self-Care", renderSelfCare),
            ("style-makeup", "Beauty", renderBeauty),
            ("style-eyewear", "Eyewear", renderEyewear),
            ("style-capsule", "Monogram Silk", renderMonogramSilk),
        ]

        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var imageByID: [String: CGImage] = [:]

        for def in definitions {
            let relPath = "IconPacks/StyleSelf/\(def.id).png"
            let spec = IconSpec(
                id: def.id,
                name: def.name,
                category: category,
                packID: packID,
                imagePath: relPath,
                isPaid: true
            )
            let image = def.render()
            try savePNG(image, to: resourcesDir.appendingPathComponent(relPath))
            specs.append(spec)
            rendered.append((def.id, image))
            imageByID[def.id] = image
        }

        let coverImages = [
            imageByID["style-perfume"]!,
            imageByID["style-jewelry"]!,
            imageByID["style-wardrobe"]!,
        ]
        let cover = renderCover(
            bgTop: 0x332822,
            bgBottom: 0x161210,
            accentGlow: 0xDFC18F,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("style-self-cover.png"))

        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Editorial Folder Shell

    private static func drawEditorialShell(_ ctx: CGContext, palette: Palette, drawHairlineFrame: Bool = true) {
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
        addSubtleNoise(
            ctx,
            rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom),
            opacity: palette.isLight ? 0.036 : 0.055,
            seed: palette.noiseSeed
        )
        ctx.restoreGState()

        if palette.isLight {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }
        drawBackLipRim(ctx, path: back, alpha: palette.isLight ? 0.44 : 0.24)

        // Peeking editorial archival card with crisp metallic hairline rule
        let sheetRect = CGRect(x: 124, y: 546, width: 776, height: 214)
        drawPaperSheet(ctx, rect: sheetRect, tint: palette.sheetTint, corner: 20)
        ctx.saveGState()
        let innerTrim = sheetRect.insetBy(dx: 16, dy: 14)
        ctx.addPath(CGPath(roundedRect: innerTrim, cornerWidth: 10, cornerHeight: 10, transform: nil))
        ctx.setStrokeColor(palette.sheetTrim.cg)
        ctx.setLineWidth(1.8)
        ctx.strokePath()
        ctx.restoreGState()

        // Front panel
        let front = folderFrontPath(topY: folderFrontTop, insetX: 0, insetBottom: 0, cornerRadius: 58)
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [palette.frontTop, palette.frontMid, palette.frontBottom],
            locations: [0.0, 0.50, 1.0],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )

        if palette.silkSheen {
            // Diagonal champagne silk sheen band
            drawLinearGradient(
                ctx,
                colors: [
                    RGB(0xFFFFFF, alpha: 0.0),
                    RGB(0xFFFFFF, alpha: 0.24),
                    RGB(0xFFFFFF, alpha: 0.0),
                ],
                locations: [0.0, 0.5, 1.0],
                start: CGPoint(x: 140, y: 690),
                end: CGPoint(x: 840, y: 180)
            )
            drawTwillPattern(
                ctx,
                rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom),
                lineColor: RGB(0xFFFFFF, alpha: 0.09),
                spacing: 11,
                lineWidth: 1.3,
                seed: palette.noiseSeed &+ 41
            )
        }

        drawRadialGradient(
            ctx,
            colors: [palette.accentGlow, palette.accentGlow.alpha(0.0)],
            center: CGPoint(x: 512, y: 444),
            radius: 360
        )

        // Subtle tactile cotton-linen grain
        addSubtleNoise(
            ctx,
            rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom),
            opacity: palette.isLight ? 0.042 : 0.058,
            seed: palette.noiseSeed &+ 19
        )
        ctx.restoreGState()

        if drawHairlineFrame {
            let outerFrame = CGRect(
                x: folderLeft + 34,
                y: folderBottom + 34,
                width: (folderRight - folderLeft) - 68,
                height: (folderFrontTop - folderBottom) - 68
            )
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: outerFrame, cornerWidth: 34, cornerHeight: 34, transform: nil))
            ctx.setStrokeColor(palette.frameColor.cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        drawFrontLipHighlights(
            ctx,
            path: front,
            topHighlightAlpha: palette.isLight ? 0.58 : 0.28,
            borderAlpha: palette.isLight ? 0.42 : 0.22
        )

        // Subtle 2px dark border on light editorial folders for sharp separation on light Finder backgrounds.
        if palette.isLight {
            ctx.saveGState()
            ctx.addPath(front)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    private static func drawEditorialSparkle(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: RGB) {
        let p = CGMutablePath()
        let inner = radius * 0.16
        p.move(to: CGPoint(x: center.x, y: center.y + radius))
        p.addQuadCurve(to: CGPoint(x: center.x + radius, y: center.y), control: CGPoint(x: center.x + inner, y: center.y + inner))
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - radius), control: CGPoint(x: center.x + inner, y: center.y - inner))
        p.addQuadCurve(to: CGPoint(x: center.x - radius, y: center.y), control: CGPoint(x: center.x - inner, y: center.y - inner))
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + radius), control: CGPoint(x: center.x - inner, y: center.y + inner))
        p.closeSubpath()
        ctx.saveGState()
        ctx.addPath(p)
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawSerifCentered(_ ctx: CGContext, text: String, center: CGPoint, size: CGFloat, color: RGB, italic: Bool = false) {
        let baseFont = NSFont(name: italic ? "Georgia-Italic" : "Georgia", size: size)
            ?? NSFont.systemFont(ofSize: size, weight: .light)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: baseFont,
            .foregroundColor: color.ns,
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attrs))
        let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.textPosition = CGPoint(x: center.x - bounds.midX, y: center.y - bounds.midY)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    private static func drawBotanicalSprig(_ ctx: CGContext, origin: CGPoint, height: CGFloat, angle: CGFloat, stemColor: RGB, leafColor: RGB) {
        ctx.saveGState()
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.rotate(by: angle)

        let stem = CGMutablePath()
        stem.move(to: .zero)
        stem.addCurve(
            to: CGPoint(x: 6, y: height),
            control1: CGPoint(x: -18, y: height * 0.35),
            control2: CGPoint(x: 24, y: height * 0.72)
        )
        ctx.addPath(stem)
        ctx.setStrokeColor(stemColor.cg)
        ctx.setLineWidth(4.5)
        ctx.setLineCap(.round)
        ctx.strokePath()

        let pairs: [(CGFloat, CGFloat, CGFloat)] = [
            (0.28, -1, 0.85),
            (0.48, 1, 0.92),
            (0.68, -1, 0.78),
            (0.84, 1, 0.64),
        ]
        for (t, sign, sc) in pairs {
            let py = height * t
            let px: CGFloat = t < 0.5 ? -4 : 6
            ctx.saveGState()
            ctx.translateBy(x: px, y: py)
            ctx.rotate(by: sign * 0.72)
            ctx.scaleBy(x: sc, y: sc)
            let leaf = CGMutablePath()
            leaf.move(to: .zero)
            leaf.addCurve(to: CGPoint(x: sign * 58, y: 26), control1: CGPoint(x: sign * 12, y: 24), control2: CGPoint(x: sign * 42, y: 30))
            leaf.addCurve(to: .zero, control1: CGPoint(x: sign * 44, y: -2), control2: CGPoint(x: sign * 16, y: -6))
            leaf.closeSubpath()
            ctx.addPath(leaf)
            ctx.setFillColor(leafColor.cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        // Top bud leaf
        ctx.saveGState()
        ctx.translateBy(x: 6, y: height)
        let tip = CGMutablePath()
        tip.move(to: .zero)
        tip.addCurve(to: CGPoint(x: 4, y: 40), control1: CGPoint(x: -16, y: 12), control2: CGPoint(x: -10, y: 32))
        tip.addCurve(to: .zero, control1: CGPoint(x: 18, y: 30), control2: CGPoint(x: 18, y: 10))
        tip.closeSubpath()
        ctx.addPath(tip)
        ctx.setFillColor(leafColor.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.restoreGState()
    }

    // MARK: - 1. Wardrobe (style-wardrobe)

    private static func renderWardrobe() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawEditorialShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xDFD2BE),
                backBottom: RGB(0xC9B8A0),
                frontTop: RGB(0xF3EBDE),
                frontMid: RGB(0xE6DAC7),
                frontBottom: RGB(0xD4C4AC),
                sheetTint: RGB(0xFFFDF8),
                sheetTrim: RGB(0xB8986A, alpha: 0.48),
                accentGlow: RGB(0xFFFFFF, alpha: 0.42),
                frameColor: RGB(0x9C7E54, alpha: 0.32),
                isLight: true,
                noiseSeed: 9201,
                silkSheen: true
            )
        )

        // Brass hook
        let hook = CGMutablePath()
        hook.move(to: CGPoint(x: 512, y: 500))
        hook.addLine(to: CGPoint(x: 512, y: 528))
        hook.addArc(center: CGPoint(x: 512, y: 562), radius: 34, startAngle: -.pi * 0.42, endAngle: .pi * 0.92, clockwise: false)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 12, color: RGB(0x3B2B1B, alpha: 0.22).cg)
        ctx.addPath(hook)
        ctx.setStrokeColor(RGB(0xB8935A).cg)
        ctx.setLineWidth(14)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.addPath(hook)
        ctx.setStrokeColor(RGB(0xF0DBA8, alpha: 0.72).cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Sculpted boutique wooden/espresso hanger shoulders + bar
        let hanger = CGMutablePath()
        hanger.move(to: CGPoint(x: 332, y: 342))
        hanger.addLine(to: CGPoint(x: 692, y: 342))
        hanger.addCurve(to: CGPoint(x: 716, y: 368), control1: CGPoint(x: 716, y: 342), control2: CGPoint(x: 726, y: 356))
        hanger.addCurve(to: CGPoint(x: 512, y: 500), control1: CGPoint(x: 660, y: 424), control2: CGPoint(x: 568, y: 478))
        hanger.addCurve(to: CGPoint(x: 308, y: 368), control1: CGPoint(x: 456, y: 478), control2: CGPoint(x: 364, y: 424))
        hanger.addCurve(to: CGPoint(x: 332, y: 342), control1: CGPoint(x: 298, y: 356), control2: CGPoint(x: 308, y: 342))
        hanger.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 24, color: RGB(0x463220, alpha: 0.24).cg)
        ctx.addPath(hanger)
        ctx.setStrokeColor(RGB(0x4E3828).cg)
        ctx.setLineWidth(20)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Inner champagne highlight bevel on top shoulders
        let shoulderGlow = CGMutablePath()
        shoulderGlow.move(to: CGPoint(x: 318, y: 374))
        shoulderGlow.addCurve(to: CGPoint(x: 512, y: 498), control1: CGPoint(x: 370, y: 428), control2: CGPoint(x: 456, y: 476))
        shoulderGlow.addCurve(to: CGPoint(x: 706, y: 374), control1: CGPoint(x: 568, y: 476), control2: CGPoint(x: 654, y: 428))
        ctx.saveGState()
        ctx.addPath(shoulderGlow)
        ctx.setStrokeColor(RGB(0xC9A778, alpha: 0.48).cg)
        ctx.setLineWidth(4.5)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Graceful draped silk ribbon / scarf looping cleanly over the trouser bar
        let scarfBack = CGMutablePath()
        scarfBack.move(to: CGPoint(x: 448, y: 342))
        scarfBack.addLine(to: CGPoint(x: 500, y: 342))
        scarfBack.addLine(to: CGPoint(x: 476, y: 248))
        scarfBack.addLine(to: CGPoint(x: 432, y: 264))
        scarfBack.closeSubpath()
        ctx.saveGState()
        ctx.addPath(scarfBack)
        ctx.setFillColor(RGB(0xC99F8C).cg)
        ctx.fillPath()
        ctx.restoreGState()

        let scarfFront = CGMutablePath()
        scarfFront.move(to: CGPoint(x: 454, y: 356))
        scarfFront.addLine(to: CGPoint(x: 516, y: 356))
        scarfFront.addCurve(to: CGPoint(x: 540, y: 240), control1: CGPoint(x: 522, y: 312), control2: CGPoint(x: 534, y: 274))
        scarfFront.addLine(to: CGPoint(x: 492, y: 258))
        scarfFront.addCurve(to: CGPoint(x: 454, y: 356), control1: CGPoint(x: 472, y: 292), control2: CGPoint(x: 458, y: 326))
        scarfFront.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: RGB(0x463220, alpha: 0.22).cg)
        ctx.addPath(scarfFront)
        ctx.setFillColor(RGB(0xE0BBAE).cg)
        ctx.fillPath()
        ctx.addPath(scarfFront)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xF3D7CD), RGB(0xD8AEA0), RGB(0xBC8C7C)],
            start: CGPoint(x: 454, y: 356),
            end: CGPoint(x: 538, y: 244)
        )
        ctx.restoreGState()

        // Delicate collar notch accents
        ctx.saveGState()
        ctx.setFillColor(RGB(0xB8935A).cg)
        ctx.addEllipse(in: CGRect(x: 500, y: 490, width: 24, height: 24))
        ctx.fillPath()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 2. Skincare (style-skincare)

    private static func renderSkincare() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawEditorialShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xE9E3D8),
                backBottom: RGB(0xD5CCC0),
                frontTop: RGB(0xFAF7F2),
                frontMid: RGB(0xF0EBE2),
                frontBottom: RGB(0xE2DAD0),
                sheetTint: RGB(0xE8EDE4),
                sheetTrim: RGB(0x8E9E84, alpha: 0.45),
                accentGlow: RGB(0xFFFFFF, alpha: 0.56),
                frameColor: RGB(0x8F9987, alpha: 0.30),
                isLight: true,
                noiseSeed: 9202
            )
        )

        // Botanical sage sprig peeking behind the frosted serum bottle
        drawBotanicalSprig(
            ctx,
            origin: CGPoint(x: 556, y: 256),
            height: 280,
            angle: -0.26,
            stemColor: RGB(0x7C9178),
            leafColor: RGB(0xA6B89E, alpha: 0.90)
        )

        // Frosted dropper serum bottle
        let bottleRect = CGRect(x: 406, y: 236, width: 170, height: 246)
        let bottlePath = CGPath(roundedRect: bottleRect, cornerWidth: 38, cornerHeight: 38, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: RGB(0x4D463A, alpha: 0.22).cg)
        ctx.addPath(bottlePath)
        ctx.setFillColor(RGB(0xF4EFE6).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bottlePath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xEDE4D5), RGB(0xFFFFFF), RGB(0xDDD3C3)],
            locations: [0.0, 0.32, 1.0],
            start: CGPoint(x: bottleRect.minX, y: 360),
            end: CGPoint(x: bottleRect.maxX, y: 360)
        )
        // Warm golden botanical oil level
        ctx.setFillColor(RGB(0xE6CE9E, alpha: 0.56).cg)
        ctx.fill(CGRect(x: bottleRect.minX, y: bottleRect.minY, width: bottleRect.width, height: 158))
        // Vertical glass edge highlight
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.58).cg)
        ctx.fill(CGRect(x: bottleRect.minX + 18, y: bottleRect.minY + 18, width: 18, height: 204))
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bottlePath)
        ctx.setStrokeColor(RGB(0xA69882, alpha: 0.38).cg)
        ctx.setLineWidth(2.4)
        ctx.strokePath()
        ctx.restoreGState()

        // Minimalist cream apothecary label
        let labelRect = CGRect(x: 422, y: 292, width: 138, height: 130)
        let labelPath = CGPath(roundedRect: labelRect, cornerWidth: 8, cornerHeight: 8, transform: nil)
        ctx.saveGState()
        ctx.addPath(labelPath)
        ctx.setFillColor(RGB(0xFCF9F4).cg)
        ctx.fillPath()
        ctx.setStrokeColor(RGB(0xC9B99F, alpha: 0.65).cg)
        ctx.setLineWidth(1.5)
        ctx.strokePath()
        // Tiny editorial typography lines
        ctx.setFillColor(RGB(0x52483D).cg)
        ctx.fill(CGRect(x: 454, y: 382, width: 74, height: 5))
        ctx.setFillColor(RGB(0x9C8F7C).cg)
        ctx.fill(CGRect(x: 444, y: 362, width: 94, height: 3))
        ctx.fill(CGRect(x: 462, y: 348, width: 58, height: 3))
        drawEditorialSparkle(ctx, center: CGPoint(x: 491, y: 320), radius: 11, color: RGB(0xB89B6E))
        ctx.restoreGState()

        // Champagne collar + dropper bulb
        let neckRect = CGRect(x: 454, y: 482, width: 74, height: 36)
        let collarRect = CGRect(x: 442, y: 510, width: 98, height: 28)
        let bulbRect = CGRect(x: 464, y: 526, width: 54, height: 68)

        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: neckRect, cornerWidth: 10, cornerHeight: 10, transform: nil))
        ctx.setFillColor(RGB(0xE8E1D6).cg)
        ctx.fillPath()

        let collarPath = CGPath(roundedRect: collarRect, cornerWidth: 8, cornerHeight: 8, transform: nil)
        ctx.addPath(collarPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xBFA270), RGB(0xEFE0BE), RGB(0xA68652)],
            start: CGPoint(x: collarRect.minX, y: 524),
            end: CGPoint(x: collarRect.maxX, y: 524)
        )
        ctx.restoreGState()

        ctx.saveGState()
        let bulbPath = CGPath(roundedRect: bulbRect, cornerWidth: 26, cornerHeight: 26, transform: nil)
        ctx.addPath(bulbPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFAF8F4), RGB(0xE3DDD2), RGB(0xC9C0B3)],
            start: CGPoint(x: bulbRect.minX, y: 560),
            end: CGPoint(x: bulbRect.maxX, y: 560)
        )
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 3. Fragrance (style-perfume)

    private static func renderFragrance() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawEditorialShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xE8C8C2),
                backBottom: RGB(0xD5AFA8),
                frontTop: RGB(0xF8E6E3),
                frontMid: RGB(0xEDD2CD),
                frontBottom: RGB(0xDFBBB4),
                sheetTint: RGB(0xFFFBF8),
                sheetTrim: RGB(0xC49C76, alpha: 0.50),
                accentGlow: RGB(0xFFF5F2, alpha: 0.58),
                frameColor: RGB(0xA67F6E, alpha: 0.30),
                isLight: true,
                noiseSeed: 9203,
                silkSheen: true
            )
        )

        // Sculpted crystal flacon glass body
        let glassRect = CGRect(x: 382, y: 238, width: 260, height: 262)
        let glassPath = CGPath(roundedRect: glassRect, cornerWidth: 32, cornerHeight: 32, transform: nil)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: RGB(0x6E423E, alpha: 0.24).cg)
        ctx.addPath(glassPath)
        ctx.setFillColor(RGB(0xFFF8F5).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(glassPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFDFB), RGB(0xF7E8E1), RGB(0xE8CEC6)],
            start: CGPoint(x: glassRect.minX, y: 380),
            end: CGPoint(x: glassRect.maxX, y: 380)
        )

        // Rose-champagne perfume liquid fill
        let liquidRect = CGRect(x: 400, y: 262, width: 224, height: 204)
        let liquidPath = CGPath(roundedRect: liquidRect, cornerWidth: 20, cornerHeight: 20, transform: nil)
        ctx.saveGState()
        ctx.addPath(liquidPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xF7DFC3, alpha: 0.85), RGB(0xEAB9A5, alpha: 0.88), RGB(0xD39684, alpha: 0.90)],
            start: CGPoint(x: 512, y: liquidRect.maxY),
            end: CGPoint(x: 512, y: liquidRect.minY)
        )
        // Subtle vertical facet reflections
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.30).cg)
        ctx.fill(CGRect(x: 416, y: 262, width: 24, height: 204))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.16).cg)
        ctx.fill(CGRect(x: 586, y: 262, width: 16, height: 204))
        ctx.restoreGState()

        // Thick crystal glass base bevel
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.42).cg)
        ctx.fill(CGRect(x: 382, y: 238, width: 260, height: 24))
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(glassPath)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.72).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Minimal embossed square cream label
        let label = CGRect(x: 438, y: 318, width: 148, height: 112)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: label, cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.setFillColor(RGB(0xFCF8F3).cg)
        ctx.fillPath()
        ctx.setStrokeColor(RGB(0xC9A87E, alpha: 0.72).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        drawSerifCentered(ctx, text: "N° 08", center: CGPoint(x: 512, y: 384), size: 28, color: RGB(0x47342E))
        ctx.setFillColor(RGB(0xB89368).cg)
        ctx.fill(CGRect(x: 472, y: 356, width: 80, height: 2))
        ctx.fill(CGRect(x: 484, y: 342, width: 56, height: 2))
        ctx.restoreGState()

        // Brushed gold collar + sculpted architectural cap
        let collar = CGRect(x: 472, y: 500, width: 80, height: 32)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: collar, cornerWidth: 4, cornerHeight: 4, transform: nil))
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xB38E55), RGB(0xF2DFB4), RGB(0x9C7843)],
            start: CGPoint(x: collar.minX, y: 516),
            end: CGPoint(x: collar.maxX, y: 516)
        )
        ctx.restoreGState()

        let cap = CGRect(x: 452, y: 530, width: 120, height: 68)
        let capPath = CGPath(roundedRect: cap, cornerWidth: 14, cornerHeight: 14, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x5E3835, alpha: 0.22).cg)
        ctx.addPath(capPath)
        ctx.setFillColor(RGB(0x2D2322).cg)
        ctx.fillPath()
        ctx.addPath(capPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x4F403D), RGB(0x2D2322), RGB(0x1C1514)],
            start: CGPoint(x: cap.minX, y: cap.maxY),
            end: CGPoint(x: cap.maxX, y: cap.minY)
        )
        ctx.restoreGState()

        // Fine sparkling mist dots
        drawEditorialSparkle(ctx, center: CGPoint(x: 334, y: 514), radius: 18, color: RGB(0xFFFFFF, alpha: 0.90))
        drawEditorialSparkle(ctx, center: CGPoint(x: 696, y: 492), radius: 14, color: RGB(0xF2D49B, alpha: 0.90))

        return ctx.makeImage()!
    }

    // MARK: - 4. Lookbook (style-lookbook)

    private static func renderLookbook() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawEditorialShell(
            ctx,
            palette: Palette(
                backTop: RGB(0x4D392E),
                backBottom: RGB(0x2E2119),
                frontTop: RGB(0x46342A),
                frontMid: RGB(0x32241D),
                frontBottom: RGB(0x211712),
                sheetTint: RGB(0xF6EFE3),
                sheetTrim: RGB(0xC9A874, alpha: 0.55),
                accentGlow: RGB(0xD9B580, alpha: 0.16),
                frameColor: RGB(0xDFC18A, alpha: 0.36),
                isLight: false,
                noiseSeed: 9204
            )
        )

        // Stacked back editorial print card
        ctx.saveGState()
        ctx.translateBy(x: 454, y: 432)
        ctx.rotate(by: 0.12)
        let backCard = CGRect(x: -116, y: -148, width: 232, height: 296)
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x000000, alpha: 0.36).cg)
        ctx.addPath(CGPath(roundedRect: backCard, cornerWidth: 10, cornerHeight: 10, transform: nil))
        ctx.setFillColor(RGB(0xE8DCCB).cg)
        ctx.fillPath()
        // Swatch inside back card
        ctx.setFillColor(RGB(0xB8987A).cg)
        ctx.fill(CGRect(x: -92, y: -74, width: 184, height: 196))
        ctx.restoreGState()

        // Foreground luxury magazine polaroid plate
        ctx.saveGState()
        ctx.translateBy(x: 544, y: 422)
        ctx.rotate(by: -0.05)
        let frontCard = CGRect(x: -126, y: -158, width: 252, height: 316)
        ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 32, color: RGB(0x000000, alpha: 0.44).cg)
        ctx.addPath(CGPath(roundedRect: frontCard, cornerWidth: 10, cornerHeight: 10, transform: nil))
        ctx.setFillColor(RGB(0xFAF4EA).cg)
        ctx.fillPath()

        // Arch photo window with sunset champagne-espresso fashion gradient
        let window = CGMutablePath()
        window.move(to: CGPoint(x: -98, y: -72))
        window.addLine(to: CGPoint(x: 98, y: -72))
        window.addLine(to: CGPoint(x: 98, y: 38))
        window.addArc(center: CGPoint(x: 0, y: 38), radius: 98, startAngle: 0, endAngle: .pi, clockwise: false)
        window.closeSubpath()

        ctx.saveGState()
        ctx.addPath(window)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xEAD5BC), RGB(0xCEAA8A), RGB(0x9E7559)],
            start: CGPoint(x: 0, y: 136),
            end: CGPoint(x: 0, y: -72)
        )
        // Minimal editorial geometric sun & draped horizon curve
        ctx.addEllipse(in: CGRect(x: 12, y: 26, width: 52, height: 52))
        ctx.setFillColor(RGB(0xFFF6E8, alpha: 0.72).cg)
        ctx.fillPath()

        let silhouette = CGMutablePath()
        silhouette.move(to: CGPoint(x: -102, y: -74))
        silhouette.addCurve(to: CGPoint(x: 102, y: -32), control1: CGPoint(x: -24, y: -2), control2: CGPoint(x: 42, y: -42))
        silhouette.addLine(to: CGPoint(x: 102, y: -74))
        silhouette.closeSubpath()
        ctx.addPath(silhouette)
        ctx.setFillColor(RGB(0x4A3327).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Polaroid masthead caption
        drawSerifCentered(ctx, text: "AUTUMN", center: CGPoint(x: 0, y: -106), size: 22, color: RGB(0x3E2B22))
        ctx.setFillColor(RGB(0xB8986E).cg)
        ctx.fill(CGRect(x: -44, y: -130, width: 88, height: 2))
        ctx.restoreGState()

        drawEditorialSparkle(ctx, center: CGPoint(x: 314, y: 552), radius: 20, color: RGB(0xE8CCA0))
        drawEditorialSparkle(ctx, center: CGPoint(x: 726, y: 294), radius: 14, color: RGB(0xDFC18A, alpha: 0.85))

        return ctx.makeImage()!
    }

    // MARK: - 5. Jewelry (style-jewelry)

    private static func renderJewelry() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawEditorialShell(
            ctx,
            palette: Palette(
                backTop: RGB(0x2B282E),
                backBottom: RGB(0x161418),
                frontTop: RGB(0x29262B),
                frontMid: RGB(0x19171B),
                frontBottom: RGB(0x0E0D10),
                sheetTint: RGB(0xF5EFE3),
                sheetTrim: RGB(0xC9A86A, alpha: 0.65),
                accentGlow: RGB(0xE5C685, alpha: 0.20),
                frameColor: RGB(0xDFBE7E, alpha: 0.44),
                isLight: false,
                noiseSeed: 9205
            )
        )

        // Concentric delicate champagne sunburst hairline rings
        for r: CGFloat in [164, 212] {
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: 512 - r, y: 424 - r, width: r * 2, height: r * 2))
            ctx.setStrokeColor(RGB(0xDFBE7E, alpha: r == 164 ? 0.26 : 0.14).cg)
            ctx.setLineWidth(1.6)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Sculpted 18k champagne-gold solitaire ring band
        let bandCenter = CGPoint(x: 512, y: 366)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 24, color: RGB(0x000000, alpha: 0.55).cg)
        ctx.addEllipse(in: CGRect(x: bandCenter.x - 104, y: bandCenter.y - 104, width: 208, height: 208))
        ctx.setStrokeColor(RGB(0xD8B46E).cg)
        ctx.setLineWidth(20)
        ctx.strokePath()
        // Specular inner gold highlight
        ctx.addEllipse(in: CGRect(x: bandCenter.x - 104, y: bandCenter.y - 104, width: 208, height: 208))
        ctx.setStrokeColor(RGB(0xFFF0C7, alpha: 0.72).cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Fine gold prongs cradling diamond
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xE8CA8C).cg)
        ctx.setLineWidth(7.0)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 472, y: 458))
        ctx.addLine(to: CGPoint(x: 452, y: 516))
        ctx.move(to: CGPoint(x: 552, y: 458))
        ctx.addLine(to: CGPoint(x: 572, y: 516))
        ctx.strokePath()
        ctx.restoreGState()

        // Faceted architectural diamond crown
        let gem = CGMutablePath()
        gem.move(to: CGPoint(x: 512, y: 452))
        gem.addLine(to: CGPoint(x: 432, y: 528))
        gem.addLine(to: CGPoint(x: 468, y: 576))
        gem.addLine(to: CGPoint(x: 556, y: 576))
        gem.addLine(to: CGPoint(x: 592, y: 528))
        gem.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 0), blur: 24, color: RGB(0xFFF4D4, alpha: 0.45).cg)
        ctx.addPath(gem)
        ctx.setFillColor(RGB(0xFAF8F3).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(gem)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF), RGB(0xE5ECF5), RGB(0xF5E7CE)],
            start: CGPoint(x: 444, y: 576),
            end: CGPoint(x: 580, y: 452)
        )
        // Internal facet geometry
        ctx.setStrokeColor(RGB(0xC9B99B, alpha: 0.52).cg)
        ctx.setLineWidth(2.0)
        ctx.move(to: CGPoint(x: 432, y: 528)); ctx.addLine(to: CGPoint(x: 592, y: 528))
        ctx.move(to: CGPoint(x: 468, y: 576)); ctx.addLine(to: CGPoint(x: 484, y: 528)); ctx.addLine(to: CGPoint(x: 512, y: 452))
        ctx.move(to: CGPoint(x: 556, y: 576)); ctx.addLine(to: CGPoint(x: 540, y: 528)); ctx.addLine(to: CGPoint(x: 512, y: 452))
        ctx.strokePath()
        ctx.restoreGState()

        // Diamond sparkle glints
        drawEditorialSparkle(ctx, center: CGPoint(x: 438, y: 578), radius: 28, color: RGB(0xFFF6DB))
        drawEditorialSparkle(ctx, center: CGPoint(x: 616, y: 512), radius: 18, color: RGB(0xE8CA8C))
        drawEditorialSparkle(ctx, center: CGPoint(x: 344, y: 416), radius: 14, color: RGB(0xE8CA8C, alpha: 0.80))

        return ctx.makeImage()!
    }

    // MARK: - 6. Journal (style-journal)

    private static func renderJournal() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawEditorialShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xCBBBAE),
                backBottom: RGB(0xB4A292),
                frontTop: RGB(0xDCD0C4),
                frontMid: RGB(0xCBBBA9),
                frontBottom: RGB(0xB5A391),
                sheetTint: RGB(0xFCF8F0),
                sheetTrim: RGB(0x9A8470, alpha: 0.45),
                accentGlow: RGB(0xFFFFFF, alpha: 0.34),
                frameColor: RGB(0x6D5B4B, alpha: 0.28),
                isLight: true,
                noiseSeed: 9206
            )
        )

        // Cream clothbound notebook plate
        let book = CGRect(x: 368, y: 248, width: 256, height: 326)
        let bookPath = CGPath(roundedRect: book, cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x463628, alpha: 0.24).cg)
        ctx.addPath(bookPath)
        ctx.setFillColor(RGB(0xF8F3EA).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Vertical linen spine groove
        ctx.saveGState()
        ctx.addPath(bookPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xE5DAC9), RGB(0xFAF6EE), RGB(0xEFE7DA)],
            locations: [0.0, 0.16, 1.0],
            start: CGPoint(x: book.minX, y: 412),
            end: CGPoint(x: book.maxX, y: 412)
        )
        ctx.move(to: CGPoint(x: book.minX + 34, y: book.minY))
        ctx.addLine(to: CGPoint(x: book.minX + 34, y: book.maxY))
        ctx.setStrokeColor(RGB(0xA6917C, alpha: 0.40).cg)
        ctx.setLineWidth(2.4)
        ctx.strokePath()
        ctx.restoreGState()

        // Swallowtail satin espresso bookmark ribbon
        let ribbon = CGMutablePath()
        ribbon.move(to: CGPoint(x: 492, y: 574))
        ribbon.addLine(to: CGPoint(x: 528, y: 574))
        ribbon.addLine(to: CGPoint(x: 528, y: 312))
        ribbon.addLine(to: CGPoint(x: 510, y: 332))
        ribbon.addLine(to: CGPoint(x: 492, y: 312))
        ribbon.closeSubpath()
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x463628, alpha: 0.22).cg)
        ctx.addPath(ribbon)
        ctx.setFillColor(RGB(0x8C5E53).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Embossed journal title rules + tiny gold star
        ctx.saveGState()
        ctx.setFillColor(RGB(0x9C8977).cg)
        ctx.fill(CGRect(x: 448, y: 486, width: 128, height: 3))
        ctx.fill(CGRect(x: 468, y: 468, width: 88, height: 2.5))
        drawEditorialSparkle(ctx, center: CGPoint(x: 510, y: 422), radius: 16, color: RGB(0xC9A86A))
        ctx.restoreGState()

        // Sleek brass fountain pen resting diagonally to the right
        ctx.saveGState()
        ctx.translateBy(x: 656, y: 392)
        ctx.rotate(by: -0.22)
        let penBody = CGRect(x: -14, y: -116, width: 28, height: 214)
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: RGB(0x3F2F21, alpha: 0.28).cg)
        ctx.addPath(CGPath(roundedRect: penBody, cornerWidth: 10, cornerHeight: 10, transform: nil))
        ctx.setFillColor(RGB(0x3F2F27).cg)
        ctx.fillPath()

        // Gold collar band + pocket clip
        ctx.setFillColor(RGB(0xD6B476).cg)
        ctx.fill(CGRect(x: -14, y: 18, width: 28, height: 14))
        ctx.addPath(CGPath(roundedRect: CGRect(x: -4, y: 18, width: 8, height: 68), cornerWidth: 4, cornerHeight: 4, transform: nil))
        ctx.fillPath()

        // Tapered gold fountain nib
        let nib = CGMutablePath()
        nib.move(to: CGPoint(x: -12, y: -116))
        nib.addLine(to: CGPoint(x: 12, y: -116))
        nib.addLine(to: CGPoint(x: 0, y: -162))
        nib.closeSubpath()
        ctx.addPath(nib)
        ctx.setFillColor(RGB(0xE0C184).cg)
        ctx.fillPath()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 7. Self-Care (style-spa)

    private static func renderSelfCare() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawEditorialShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xCCD5C6),
                backBottom: RGB(0xB4C0AC),
                frontTop: RGB(0xE3EADE),
                frontMid: RGB(0xCED8C7),
                frontBottom: RGB(0xB8C5AF),
                sheetTint: RGB(0xFAF8F3),
                sheetTrim: RGB(0x8E9E84, alpha: 0.45),
                accentGlow: RGB(0xFFFDF8, alpha: 0.48),
                frameColor: RGB(0x6E7E66, alpha: 0.28),
                isLight: true,
                noiseSeed: 9207
            )
        )

        // Serene delicate lotus halo behind balanced stones
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: 344, y: 268, width: 336, height: 336))
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.48).cg)
        ctx.setLineWidth(2.4)
        ctx.strokePath()
        ctx.restoreGState()

        // Delicate botanical eucalyptus arches flanking the stones
        drawBotanicalSprig(
            ctx,
            origin: CGPoint(x: 392, y: 264),
            height: 220,
            angle: 0.34,
            stemColor: RGB(0x708568),
            leafColor: RGB(0x8EA385, alpha: 0.78)
        )
        drawBotanicalSprig(
            ctx,
            origin: CGPoint(x: 632, y: 264),
            height: 220,
            angle: -0.34,
            stemColor: RGB(0x708568),
            leafColor: RGB(0x8EA385, alpha: 0.78)
        )

        // Three balanced spa river stones
        let stones: [(rect: CGRect, light: RGB, mid: RGB, dark: RGB)] = [
            (CGRect(x: 374, y: 256, width: 276, height: 102), RGB(0xF6F1E9), RGB(0xD8CFC2), RGB(0xA69C8E)),
            (CGRect(x: 416, y: 344, width: 192, height: 84), RGB(0xFAF7F2), RGB(0xE2DAD0), RGB(0xB5ACA0)),
            (CGRect(x: 454, y: 418, width: 116, height: 68), RGB(0xFFFDFB), RGB(0xEDE6DC), RGB(0xC2B9AD)),
        ]
        for s in stones {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 20, color: RGB(0x465441, alpha: 0.22).cg)
            ctx.addEllipse(in: s.rect)
            ctx.setFillColor(s.mid.cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addEllipse(in: s.rect)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [s.light, s.mid, s.dark],
                center: CGPoint(x: s.rect.midX - s.rect.width * 0.16, y: s.rect.maxY - s.rect.height * 0.22),
                radius: s.rect.width * 0.72
            )
            ctx.restoreGState()
        }

        // Tiny gold star resting above the stone cairn
        drawEditorialSparkle(ctx, center: CGPoint(x: 512, y: 536), radius: 22, color: RGB(0xFFFFFF, alpha: 0.94))
        drawEditorialSparkle(ctx, center: CGPoint(x: 562, y: 514), radius: 11, color: RGB(0xE2C792))

        return ctx.makeImage()!
    }

    // MARK: - 8. Beauty (style-makeup)

    private static func renderBeauty() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawEditorialShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xD8B0AC),
                backBottom: RGB(0xC29490),
                frontTop: RGB(0xECD0CC),
                frontMid: RGB(0xDCB2AC),
                frontBottom: RGB(0xC89690),
                sheetTint: RGB(0xFFFBF8),
                sheetTrim: RGB(0xC49C72, alpha: 0.50),
                accentGlow: RGB(0xFFF0EC, alpha: 0.45),
                frameColor: RGB(0x8C5E5A, alpha: 0.30),
                isLight: true,
                noiseSeed: 9208,
                silkSheen: true
            )
        )

        // Sleek rose-gold compact mirror behind right side
        let mirrorCenter = CGPoint(x: 568, y: 382)
        let mirrorR: CGFloat = 124
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x5B2E2E, alpha: 0.24).cg)
        ctx.addEllipse(in: CGRect(x: mirrorCenter.x - mirrorR, y: mirrorCenter.y - mirrorR, width: mirrorR * 2, height: mirrorR * 2))
        ctx.setFillColor(RGB(0xE6C698).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: mirrorCenter.x - mirrorR, y: mirrorCenter.y - mirrorR, width: mirrorR * 2, height: mirrorR * 2))
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xF5E0BA), RGB(0xC9A06A), RGB(0xEBD0A4)],
            start: CGPoint(x: mirrorCenter.x - mirrorR, y: mirrorCenter.y + mirrorR),
            end: CGPoint(x: mirrorCenter.x + mirrorR, y: mirrorCenter.y - mirrorR)
        )
        ctx.restoreGState()

        // Tinted blush-glass mirror interior
        let innerR: CGFloat = 104
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: mirrorCenter.x - innerR, y: mirrorCenter.y - innerR, width: innerR * 2, height: innerR * 2))
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFAF4F0), RGB(0xEEDAD6), RGB(0xDEC2BD)],
            start: CGPoint(x: mirrorCenter.x - innerR, y: mirrorCenter.y + innerR),
            end: CGPoint(x: mirrorCenter.x + innerR, y: mirrorCenter.y - innerR)
        )
        // Diagonal reflection slash
        let slash = CGMutablePath()
        slash.move(to: CGPoint(x: mirrorCenter.x - 108, y: mirrorCenter.y - 36))
        slash.addLine(to: CGPoint(x: mirrorCenter.x + 28, y: mirrorCenter.y + 112))
        slash.addLine(to: CGPoint(x: mirrorCenter.x + 68, y: mirrorCenter.y + 112))
        slash.addLine(to: CGPoint(x: mirrorCenter.x - 68, y: mirrorCenter.y - 36))
        slash.closeSubpath()
        ctx.addPath(slash)
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.42).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Couture lipstick silhouette on left foreground
        ctx.saveGState()
        ctx.translateBy(x: 416, y: 244)

        // Angled rose-velvet bullet
        let bullet = CGMutablePath()
        bullet.move(to: CGPoint(x: -36, y: 170))
        bullet.addLine(to: CGPoint(x: 36, y: 170))
        bullet.addLine(to: CGPoint(x: 36, y: 266))
        bullet.addCurve(to: CGPoint(x: -36, y: 314), control1: CGPoint(x: 20, y: 300), control2: CGPoint(x: -16, y: 332))
        bullet.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: RGB(0x521E24, alpha: 0.28).cg)
        ctx.addPath(bullet)
        ctx.setFillColor(RGB(0xA8424D).cg)
        ctx.fillPath()
        ctx.addPath(bullet)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xD46974), RGB(0xA63E4A), RGB(0x782630)],
            start: CGPoint(x: -36, y: 240),
            end: CGPoint(x: 36, y: 240)
        )
        ctx.restoreGState()

        // Brushed gold collar
        let collar = CGRect(x: -46, y: 112, width: 92, height: 64)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: collar, cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xB89158), RGB(0xF5E3BC), RGB(0xA27B44)],
            start: CGPoint(x: collar.minX, y: 144),
            end: CGPoint(x: collar.maxX, y: 144)
        )
        ctx.restoreGState()

        // Deep espresso lacquer case
        let baseCase = CGRect(x: -50, y: 0, width: 100, height: 118)
        let basePath = CGPath(roundedRect: baseCase, cornerWidth: 12, cornerHeight: 12, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 20, color: RGB(0x3D1E1E, alpha: 0.30).cg)
        ctx.addPath(basePath)
        ctx.setFillColor(RGB(0x362222).cg)
        ctx.fillPath()
        ctx.addPath(basePath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x523535), RGB(0x321F1F), RGB(0x211313)],
            start: CGPoint(x: baseCase.minX, y: 60),
            end: CGPoint(x: baseCase.maxX, y: 60)
        )
        ctx.restoreGState()

        ctx.restoreGState()

        drawEditorialSparkle(ctx, center: CGPoint(x: 680, y: 504), radius: 22, color: RGB(0xFFF6E0))
        drawEditorialSparkle(ctx, center: CGPoint(x: 320, y: 492), radius: 14, color: RGB(0xFFFFFF, alpha: 0.90))

        return ctx.makeImage()!
    }

    // MARK: - 9. Eyewear (style-eyewear)

    private static func renderEyewear() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawEditorialShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xDBD6CE),
                backBottom: RGB(0xC6C0B6),
                frontTop: RGB(0xEFECE7),
                frontMid: RGB(0xDFDCD4),
                frontBottom: RGB(0xCEC9BF),
                sheetTint: RGB(0xFFFDF8),
                sheetTrim: RGB(0xA69170, alpha: 0.45),
                accentGlow: RGB(0xFFFFFF, alpha: 0.50),
                frameColor: RGB(0x6C645A, alpha: 0.26),
                isLight: true,
                noiseSeed: 9209
            )
        )

        // Sculpted tortoiseshell-espresso sunglasses frames
        let leftLens = CGPath(roundedRect: CGRect(x: 274, y: 342, width: 196, height: 150), cornerWidth: 56, cornerHeight: 56, transform: nil)
        let rightLens = CGPath(roundedRect: CGRect(x: 554, y: 342, width: 196, height: 150), cornerWidth: 56, cornerHeight: 56, transform: nil)

        // Gold bridge arch
        let bridge = CGMutablePath()
        bridge.move(to: CGPoint(x: 462, y: 432))
        bridge.addQuadCurve(to: CGPoint(x: 562, y: 432), control: CGPoint(x: 512, y: 466))
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: RGB(0x2F261E, alpha: 0.22).cg)
        ctx.addPath(bridge)
        ctx.setStrokeColor(RGB(0xC9A66C).cg)
        ctx.setLineWidth(14)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Left & right thick acetate rims + smoked tinted glass
        for (idx, lensPath) in [leftLens, rightLens].enumerated() {
            let rx: CGFloat = idx == 0 ? 372 : 652
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 28, color: RGB(0x2E241C, alpha: 0.26).cg)
            ctx.addPath(lensPath)
            ctx.setFillColor(RGB(0x3D2A20).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(lensPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0x523E34), RGB(0x2B211C), RGB(0x1E1815)],
                start: CGPoint(x: rx - 80, y: 492),
                end: CGPoint(x: rx + 80, y: 342)
            )
            // Subtle sky-pearl diagonal reflection
            let streak = CGMutablePath()
            streak.move(to: CGPoint(x: rx - 74, y: 332))
            streak.addLine(to: CGPoint(x: rx + 6, y: 500))
            streak.addLine(to: CGPoint(x: rx + 36, y: 500))
            streak.addLine(to: CGPoint(x: rx - 44, y: 332))
            streak.closeSubpath()
            ctx.addPath(streak)
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.22).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Tortoise espresso outer rim stroke
            ctx.saveGState()
            ctx.addPath(lensPath)
            ctx.setStrokeColor(RGB(0x4E3323).cg)
            ctx.setLineWidth(18)
            ctx.strokePath()
            ctx.addPath(lensPath)
            ctx.setStrokeColor(RGB(0xA6754A, alpha: 0.42).cg)
            ctx.setLineWidth(3.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Temple rivet gold pins
        ctx.saveGState()
        ctx.setFillColor(RGB(0xE2C488).cg)
        ctx.addEllipse(in: CGRect(x: 280, y: 452, width: 14, height: 14))
        ctx.addEllipse(in: CGRect(x: 730, y: 452, width: 14, height: 14))
        ctx.fillPath()
        ctx.restoreGState()

        // Delicate editorial subtitle below eyewear
        drawSerifCentered(ctx, text: "ATELIER", center: CGPoint(x: 512, y: 268), size: 22, color: RGB(0x6E6358))

        return ctx.makeImage()!
    }

    // MARK: - 10. Monogram Silk (style-capsule)

    private static func renderMonogramSilk() -> CGImage {
        let ctx = makeContext(size: Int(S))
        drawEditorialShell(
            ctx,
            palette: Palette(
                backTop: RGB(0xECE3D5),
                backBottom: RGB(0xD8CCBA),
                frontTop: RGB(0xFAF5EE),
                frontMid: RGB(0xEFE7DA),
                frontBottom: RGB(0xE0D4C2),
                sheetTint: RGB(0xFFFDFB),
                sheetTrim: RGB(0xC29F68, alpha: 0.52),
                accentGlow: RGB(0xFFFFFF, alpha: 0.55),
                frameColor: RGB(0xB8945D, alpha: 0.36),
                isLight: true,
                noiseSeed: 9210,
                silkSheen: true
            )
        )

        // Draped diagonal satin silk foulard ribbon crossing behind medallion
        let front = folderFrontPath(topY: folderFrontTop, insetX: 0, insetBottom: 0, cornerRadius: 58)
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        let sash = CGMutablePath()
        sash.move(to: CGPoint(x: 68, y: 244))
        sash.addLine(to: CGPoint(x: 232, y: 148))
        sash.addLine(to: CGPoint(x: 956, y: 604))
        sash.addLine(to: CGPoint(x: 786, y: 716))
        sash.closeSubpath()
        ctx.addPath(sash)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xE2CCB4, alpha: 0.56), RGB(0xF7EDE2, alpha: 0.72), RGB(0xD3B89A, alpha: 0.52)],
            start: CGPoint(x: 160, y: 220),
            end: CGPoint(x: 860, y: 640)
        )
        ctx.restoreGState()

        // Oval champagne-gold atelier cartouche medallion
        let outerOval = CGRect(x: 382, y: 274, width: 260, height: 304)
        let innerOval = outerOval.insetBy(dx: 16, dy: 16)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: RGB(0x6E563B, alpha: 0.20).cg)
        ctx.addEllipse(in: outerOval)
        ctx.setFillColor(RGB(0xFCF8F1).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: outerOval)
        ctx.setStrokeColor(RGB(0xC9A568).cg)
        ctx.setLineWidth(5.5)
        ctx.strokePath()
        ctx.addEllipse(in: innerOval)
        ctx.setStrokeColor(RGB(0xC9A568, alpha: 0.52).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Subtle diamond-knot crests top & bottom
        drawEditorialSparkle(ctx, center: CGPoint(x: 512, y: 540), radius: 14, color: RGB(0xC9A568))
        drawEditorialSparkle(ctx, center: CGPoint(x: 512, y: 312), radius: 14, color: RGB(0xC9A568))

        // Refined serif monogram S
        drawSerifCentered(ctx, text: "S", center: CGPoint(x: 512, y: 428), size: 158, color: RGB(0x4A3828), italic: true)

        return ctx.makeImage()!
    }
}
