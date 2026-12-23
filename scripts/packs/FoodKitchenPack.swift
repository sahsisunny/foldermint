import AppKit
import CoreGraphics
import Foundation

enum FoodKitchenPack {
    private static let packID = "pack-food-kitchen"
    private static let category = "Food & Kitchen"

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let pack = PackSpec(
            id: packID,
            name: "Food & Kitchen",
            description: "Ten delicious folders for recipes, meal prep, coffee notes, baking, spices, and restaurant guides.",
            coverImagePath: "IconPacks/Covers/food-kitchen-cover.png",
            isPaid: true,
            sortOrder: 26
        )

        let definitions: [(id: String, name: String, render: () -> CGImage)] = [
            ("food-recipes", "Recipes", renderRecipes),
            ("food-coffee", "Coffee", renderCoffee),
            ("food-baking", "Bakery", renderBakery),
            ("food-spices", "Spices", renderSpices),
            ("food-pizza", "Takeout", renderTakeout),
            ("food-sushi", "Sushi", renderSushi),
            ("food-tea", "Chai & Tea", renderTea),
            ("food-salad", "Healthy", renderSalad),
            ("food-dessert", "Desserts", renderDesserts),
            ("food-cocktails", "Drinks", renderCocktails),
        ]

        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var imageByID: [String: CGImage] = [:]

        for def in definitions {
            let relPath = "IconPacks/FoodKitchen/\(def.id).png"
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

        let cover = renderCover(
            bgTop: 0x542A18,
            bgBottom: 0x1E0E07,
            accentGlow: 0xF59E0B,
            images: [
                imageByID["food-pizza"]!,
                imageByID["food-salad"]!,
                imageByID["food-coffee"]!,
            ]
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("food-kitchen-cover.png"))

        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Private Shared Helpers

    private static func drawBaseFolder(
        _ ctx: CGContext,
        backTop: RGB,
        backBottom: RGB,
        frontTop: RGB,
        frontMid: RGB,
        frontBottom: RGB,
        isLight: Bool = false,
        backRimAlpha: CGFloat = 0.24,
        frontTopHighlightAlpha: CGFloat = 0.34,
        frontBorderAlpha: CGFloat = 0.14,
        peekContent: ((CGContext) -> Void)? = nil
    ) -> (back: CGPath, front: CGPath) {
        let back = folderBackPath()
        let front = folderFrontPath()

        drawAmbientFolderShadow(ctx)

        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [backTop, backBottom],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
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

        if let peekContent {
            ctx.saveGState()
            peekContent(ctx)
            ctx.restoreGState()
        }

        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [frontTop, frontMid, frontBottom],
            locations: [0.0, 0.52, 1.0],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        ctx.restoreGState()

        drawFrontLipHighlights(
            ctx,
            path: front,
            topHighlightAlpha: frontTopHighlightAlpha,
            borderAlpha: frontBorderAlpha
        )

        if isLight {
            ctx.saveGState()
            ctx.addPath(front)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        return (back, front)
    }

    private static func drawPolygonPath(_ points: [CGPoint]) -> CGPath {
        let p = CGMutablePath()
        for (i, pt) in points.enumerated() {
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    private static func drawSteamRibbons(_ ctx: CGContext, origin: CGPoint, count: Int = 3, color: RGB = RGB(0xFFFDF9, alpha: 0.72), height: CGFloat = 92) {
        let spacing: CGFloat = 46
        let startX = origin.x - CGFloat(count - 1) * spacing * 0.5
        for i in 0..<count {
            let x = startX + CGFloat(i) * spacing
            let h = i == 1 ? height * 1.15 : height * 0.90
            let p = CGMutablePath()
            p.move(to: CGPoint(x: x, y: origin.y))
            p.addCurve(
                to: CGPoint(x: x, y: origin.y + h),
                control1: CGPoint(x: x - 26, y: origin.y + h * 0.32),
                control2: CGPoint(x: x + 26, y: origin.y + h * 0.68)
            )
            ctx.saveGState()
            ctx.addPath(p)
            ctx.setStrokeColor(color.cg)
            ctx.setLineWidth(11)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    // MARK: - 1. Recipes

    private static func renderRecipes() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0xE6D3B3),
            backBottom: RGB(0xCFB690),
            frontTop: RGB(0xFCF6EB),
            frontMid: RGB(0xF4E8D4),
            frontBottom: RGB(0xE6D4B8),
            isLight: true,
            backRimAlpha: 0.38,
            frontTopHighlightAlpha: 0.55,
            frontBorderAlpha: 0.08,
            peekContent: { c in
                drawPaperSheet(c, rect: CGRect(x: 152, y: 618, width: 720, height: 140), tint: RGB(0xFFFDFA), corner: 20)
                c.saveGState()
                c.setStrokeColor(RGB(0xD64545, alpha: 0.55).cg)
                c.setLineWidth(3.0)
                c.move(to: CGPoint(x: 186, y: 734))
                c.addLine(to: CGPoint(x: 838, y: 734))
                c.strokePath()
                c.restoreGState()
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Fine linen weave
        ctx.setStrokeColor(RGB(0x8C6B43, alpha: 0.055).cg)
        ctx.setLineWidth(1.5)
        var lx = frontBounds.minX
        while lx < frontBounds.maxX {
            ctx.move(to: CGPoint(x: lx, y: frontBounds.minY))
            ctx.addLine(to: CGPoint(x: lx, y: frontBounds.maxY))
            lx += 14
        }
        var ly = frontBounds.minY
        while ly < frontBounds.maxY {
            ctx.move(to: CGPoint(x: frontBounds.minX, y: ly))
            ctx.addLine(to: CGPoint(x: frontBounds.maxX, y: ly))
            ly += 14
        }
        ctx.strokePath()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.04, seed: 2601)

        // Classic red & cream gingham check top edge
        let bandBottom = folderFrontTop - 118
        let bandRect = CGRect(x: folderLeft, y: bandBottom, width: folderRight - folderLeft, height: 118)
        ctx.saveGState()
        ctx.clip(to: bandRect)
        ctx.setFillColor(RGB(0xFAF2E4).cg)
        ctx.fill(bandRect)
        let stripe: CGFloat = 30
        var gx = bandRect.minX
        var col = 0
        while gx < bandRect.maxX {
            if col % 2 == 0 {
                ctx.setFillColor(RGB(0xD64545, alpha: 0.44).cg)
                ctx.fill(CGRect(x: gx, y: bandRect.minY, width: stripe, height: bandRect.height))
            }
            gx += stripe
            col += 1
        }
        var gy = bandRect.minY
        var row = 0
        while gy < bandRect.maxY {
            if row % 2 == 0 {
                ctx.setFillColor(RGB(0xC93434, alpha: 0.44).cg)
                ctx.fill(CGRect(x: bandRect.minX, y: gy, width: bandRect.width, height: stripe))
            }
            gy += stripe
            row += 1
        }
        ctx.restoreGState()

        // Crisp stitched hem separator
        ctx.setStrokeColor(RGB(0x9E2B2B, alpha: 0.65).cg)
        ctx.setLineWidth(3.5)
        ctx.move(to: CGPoint(x: folderLeft, y: bandBottom))
        ctx.addLine(to: CGPoint(x: folderRight, y: bandBottom))
        ctx.strokePath()
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.85).cg)
        ctx.setLineWidth(3.0)
        ctx.setLineDash(phase: 0, lengths: [12, 10])
        ctx.move(to: CGPoint(x: folderLeft + 24, y: bandBottom - 16))
        ctx.addLine(to: CGPoint(x: folderRight - 24, y: bandBottom - 16))
        ctx.strokePath()
        ctx.restoreGState()

        // Subtle dark border after gingham clip overlay so edge stays clean
        ctx.saveGState()
        ctx.addPath(front)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Warm terracotta medallion badge + crossed spoon & fork
        let c = CGPoint(x: 512, y: 386)
        let r: CGFloat = 152
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x6E3B25, alpha: 0.28).cg)
        ctx.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
        ctx.setFillColor(RGB(0xC94B38).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xE0624C), RGB(0xB83C2B)],
            start: CGPoint(x: c.x, y: c.y + r),
            end: CGPoint(x: c.x, y: c.y - r)
        )
        ctx.restoreGState()

        // Inner cream dashed ring
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: c.x - r + 16, y: c.y - r + 16, width: (r - 16) * 2, height: (r - 16) * 2))
        ctx.setStrokeColor(RGB(0xFFF6E8, alpha: 0.52).cg)
        ctx.setLineWidth(3.0)
        ctx.setLineDash(phase: 0, lengths: [10, 8])
        ctx.strokePath()
        ctx.restoreGState()

        // Fork (tilted left) & Spoon (tilted right)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: RGB(0x521B11, alpha: 0.35).cg)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)

        // Fork
        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.rotate(by: 0.62)
        ctx.setFillColor(RGB(0xFFF8EC).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: -9, y: -96, width: 18, height: 118), cornerWidth: 9, cornerHeight: 9, transform: nil))
        ctx.addPath(CGPath(roundedRect: CGRect(x: -24, y: 12, width: 48, height: 34), cornerWidth: 14, cornerHeight: 14, transform: nil))
        for tx: CGFloat in [-20, -6.5, 6.5, 20] {
            ctx.addPath(CGPath(roundedRect: CGRect(x: tx - 4, y: 30, width: 8, height: 64), cornerWidth: 4, cornerHeight: 4, transform: nil))
        }
        ctx.fillPath()
        ctx.restoreGState()

        // Spoon
        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.rotate(by: -0.62)
        ctx.setFillColor(RGB(0xFFF8EC).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: -9, y: -96, width: 18, height: 126), cornerWidth: 9, cornerHeight: 9, transform: nil))
        ctx.addEllipse(in: CGRect(x: -27, y: 20, width: 54, height: 74))
        ctx.fillPath()
        ctx.setFillColor(RGB(0xE8D2B5, alpha: 0.55).cg)
        ctx.addEllipse(in: CGRect(x: -17, y: 34, width: 34, height: 48))
        ctx.fillPath()
        ctx.restoreGState()

        ctx.endTransparencyLayer()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 2. Coffee

    private static func renderCoffee() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x5C3825),
            backBottom: RGB(0x2F1A10),
            frontTop: RGB(0x523120),
            frontMid: RGB(0x382014),
            frontBottom: RGB(0x20110A),
            backRimAlpha: 0.22,
            frontTopHighlightAlpha: 0.28,
            frontBorderAlpha: 0.14,
            peekContent: { c in
                drawPaperSheet(c, rect: CGRect(x: 152, y: 618, width: 720, height: 140), tint: RGB(0xE6D3B8), corner: 22)
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.055, seed: 2602)
        drawRadialGradient(
            ctx,
            colors: [RGB(0xA4693E, alpha: 0.34), RGB(0x382014, alpha: 0.0)],
            center: CGPoint(x: 512, y: 428),
            radius: 360
        )
        ctx.restoreGState()

        // Ceramic Latte Cup (overhead view with subtle 3/4 rim thickness)
        let c = CGPoint(x: 512, y: 424)

        // Saucer shadow + plate
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 34, color: RGB(0x000000, alpha: 0.52).cg)
        ctx.addEllipse(in: CGRect(x: c.x - 196, y: c.y - 196, width: 392, height: 392))
        ctx.setFillColor(RGB(0xF5ECDE).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: c.x - 196, y: c.y - 196, width: 392, height: 392))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xDECDB4), RGB(0xFBF5EC), RGB(0xE6D5BE)],
            center: CGPoint(x: c.x - 24, y: c.y + 34),
            radius: 260
        )
        ctx.restoreGState()

        // Saucer recessed well
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: c.x - 148, y: c.y - 148, width: 296, height: 296))
        ctx.setStrokeColor(RGB(0xC9B294, alpha: 0.65).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Cup handle extending right
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 10, color: RGB(0x2E1A0F, alpha: 0.25).cg)
        let handle = CGPath(roundedRect: CGRect(x: c.x + 118, y: c.y - 26, width: 64, height: 52), cornerWidth: 24, cornerHeight: 24, transform: nil)
        ctx.addPath(handle)
        ctx.setFillColor(RGB(0xF9F2E8).cg)
        ctx.fillPath()
        ctx.setFillColor(RGB(0xE6D6BF).cg)
        ctx.addEllipse(in: CGRect(x: c.x + 132, y: c.y - 12, width: 28, height: 24))
        ctx.fillPath()
        ctx.restoreGState()

        // Cup porcelain rim
        let cupR: CGFloat = 138
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x2A160B, alpha: 0.34).cg)
        ctx.addEllipse(in: CGRect(x: c.x - cupR, y: c.y - cupR, width: cupR * 2, height: cupR * 2))
        ctx.setFillColor(RGB(0xFFFBF5).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Rich espresso surface
        let brewR: CGFloat = 114
        let brewRect = CGRect(x: c.x - brewR, y: c.y - brewR, width: brewR * 2, height: brewR * 2)
        ctx.saveGState()
        ctx.addEllipse(in: brewRect)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0x8E5630), RGB(0x5E3219), RGB(0x3B1D0D)],
            center: CGPoint(x: c.x - 16, y: c.y + 18),
            radius: brewR * 1.15
        )
        // Crema ring highlight
        ctx.addEllipse(in: brewRect.insetBy(dx: 5, dy: 5))
        ctx.setStrokeColor(RGB(0xC88A55, alpha: 0.52).cg)
        ctx.setLineWidth(8)
        ctx.strokePath()

        // Sculpted Cream Latte-Art Tulip / Heart Swirl
        let foam = RGB(0xFAF0E1)
        // Top heart lobe
        let heart = CGMutablePath()
        heart.move(to: CGPoint(x: c.x, y: c.y - 24))
        heart.addCurve(
            to: CGPoint(x: c.x - 58, y: c.y + 38),
            control1: CGPoint(x: c.x - 52, y: c.y - 12),
            control2: CGPoint(x: c.x - 74, y: c.y + 14)
        )
        heart.addCurve(
            to: CGPoint(x: c.x, y: c.y + 42),
            control1: CGPoint(x: c.x - 42, y: c.y + 68),
            control2: CGPoint(x: c.x - 8, y: c.y + 62)
        )
        heart.addCurve(
            to: CGPoint(x: c.x + 58, y: c.y + 38),
            control1: CGPoint(x: c.x + 8, y: c.y + 62),
            control2: CGPoint(x: c.x + 42, y: c.y + 68)
        )
        heart.addCurve(
            to: CGPoint(x: c.x, y: c.y - 24),
            control1: CGPoint(x: c.x + 74, y: c.y + 14),
            control2: CGPoint(x: c.x + 52, y: c.y - 12)
        )
        heart.closeSubpath()
        ctx.addPath(heart)
        ctx.setFillColor(foam.cg)
        ctx.fillPath()

        // Rosetta swirl bands below heart
        let swirls: [(oy: CGFloat, w: CGFloat, h: CGFloat)] = [(-18.0, 128.0, 54.0), (-50.0, 88.0, 38.0)]
        for (oy, w, h) in swirls {
            let swirl = CGMutablePath()
            swirl.move(to: CGPoint(x: c.x, y: c.y + oy - h * 0.6))
            swirl.addCurve(
                to: CGPoint(x: c.x - w * 0.5, y: c.y + oy + h * 0.35),
                control1: CGPoint(x: c.x - w * 0.42, y: c.y + oy - h * 0.4),
                control2: CGPoint(x: c.x - w * 0.62, y: c.y + oy + h * 0.1)
            )
            swirl.addQuadCurve(
                to: CGPoint(x: c.x, y: c.y + oy - h * 0.08),
                control: CGPoint(x: c.x - w * 0.25, y: c.y + oy + h * 0.45)
            )
            swirl.addQuadCurve(
                to: CGPoint(x: c.x + w * 0.5, y: c.y + oy + h * 0.35),
                control: CGPoint(x: c.x + w * 0.25, y: c.y + oy + h * 0.45)
            )
            swirl.addCurve(
                to: CGPoint(x: c.x, y: c.y + oy - h * 0.6),
                control1: CGPoint(x: c.x + w * 0.62, y: c.y + oy + h * 0.1),
                control2: CGPoint(x: c.x + w * 0.42, y: c.y + oy - h * 0.4)
            )
            swirl.closeSubpath()
            ctx.addPath(swirl)
            ctx.setFillColor(foam.alpha(0.92).cg)
            ctx.fillPath()
        }

        // Espresso stem drag line through the tulip
        ctx.setStrokeColor(RGB(0x6E3B1D, alpha: 0.72).cg)
        ctx.setLineWidth(5.5)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: c.x, y: c.y + 52))
        ctx.addLine(to: CGPoint(x: c.x, y: c.y - 68))
        ctx.strokePath()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 3. Bakery

    private static func renderBakery() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0xE8C17C),
            backBottom: RGB(0xD2A159),
            frontTop: RGB(0xFFF6DF),
            frontMid: RGB(0xFBE7BE),
            frontBottom: RGB(0xF0CE91),
            isLight: true,
            backRimAlpha: 0.38,
            frontTopHighlightAlpha: 0.58,
            frontBorderAlpha: 0.08,
            peekContent: { c in
                drawPaperSheet(c, rect: CGRect(x: 152, y: 618, width: 720, height: 140), tint: RGB(0xFFFDF8), corner: 20)
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.045, seed: 2603)
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.42), RGB(0xF5D28A, alpha: 0.0)],
            center: CGPoint(x: 512, y: 452),
            radius: 360
        )
        ctx.restoreGState()

        // Delicate bakery twine dashed frame
        drawStitching(
            ctx,
            rect: frontBounds.insetBy(dx: 28, dy: 28),
            cornerRadius: 38,
            color: RGB(0xC08540, alpha: 0.42),
            lineWidth: 3.5,
            dash: [12, 10]
        )

        // Subtle crossed whisk behind croissant
        ctx.saveGState()
        ctx.translateBy(x: 512, y: 408)
        ctx.rotate(by: -0.48)
        ctx.setFillColor(RGB(0xB78652).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: -11, y: -214, width: 22, height: 112), cornerWidth: 11, cornerHeight: 11, transform: nil))
        ctx.fillPath()
        ctx.setStrokeColor(RGB(0xC49563, alpha: 0.72).cg)
        ctx.setLineWidth(5.5)
        for rx: CGFloat in [22, 42, 60] {
            ctx.addEllipse(in: CGRect(x: -rx, y: -118, width: rx * 2, height: 268))
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Golden flaky croissant centerpiece
        drawCroissant(ctx, center: CGPoint(x: 512, y: 446))

        return ctx.makeImage()!
    }

    private static func drawCroissant(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x8C5114, alpha: 0.34).cg)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)

        // 5 overlapping curved pastry segments (outer horns first, plump center last)
        let segments: [(dx: CGFloat, dy: CGFloat, w: CGFloat, h: CGFloat, rot: CGFloat, top: RGB, bot: RGB)] = [
            (-168, -56, 78, 92, 0.78, RGB(0xD98B2B), RGB(0x8E4A0E)),
            (168, -56, 78, 92, -0.78, RGB(0xD98B2B), RGB(0x8E4A0E)),
            (-104, -14, 114, 132, 0.42, RGB(0xEEAB42), RGB(0xAA6016)),
            (104, -14, 114, 132, -0.42, RGB(0xEEAB42), RGB(0xAA6016)),
            (0, 12, 152, 168, 0.0, RGB(0xFCC863), RGB(0xBF6E1B)),
        ]

        for seg in segments {
            ctx.saveGState()
            ctx.translateBy(x: center.x + seg.dx, y: center.y + seg.dy)
            ctx.rotate(by: seg.rot)
            let p = CGPath(ellipseIn: CGRect(x: -seg.w * 0.5, y: -seg.h * 0.5, width: seg.w, height: seg.h), transform: nil)
            ctx.addPath(p)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [seg.top, seg.bot],
                start: CGPoint(x: 0, y: seg.h * 0.5),
                end: CGPoint(x: 0, y: -seg.h * 0.5)
            )
            // Egg-wash specular sheen
            ctx.addEllipse(in: CGRect(x: -seg.w * 0.30, y: seg.h * 0.08, width: seg.w * 0.52, height: seg.h * 0.28))
            ctx.setFillColor(RGB(0xFFF3CE, alpha: 0.45).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.translateBy(x: center.x + seg.dx, y: center.y + seg.dy)
            ctx.rotate(by: seg.rot)
            ctx.addEllipse(in: CGRect(x: -seg.w * 0.5, y: -seg.h * 0.5, width: seg.w, height: seg.h))
            ctx.setStrokeColor(RGB(0x8C4A10, alpha: 0.42).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }

    // MARK: - 4. Spices

    private static func renderSpices() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x8A3E20),
            backBottom: RGB(0x4F200F),
            frontTop: RGB(0xF5B014),
            frontMid: RGB(0xC83A22),
            frontBottom: RGB(0x526E40),
            backRimAlpha: 0.24,
            frontTopHighlightAlpha: 0.32,
            frontBorderAlpha: 0.14,
            peekContent: { c in
                drawPaperSheet(c, rect: CGRect(x: 152, y: 618, width: 720, height: 140), tint: RGB(0xF8ECDA), corner: 22)
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        // Vibrant saffron / paprika / cinnamon / cardamom strata bands
        let bands: [(baseY: CGFloat, wave: CGFloat, top: RGB, bot: RGB)] = [
            (716, 0, RGB(0xFBC02D), RGB(0xE0920A)),     // Saffron
            (586, 22, RGB(0xE67E22), RGB(0xC95614)),    // Turmeric
            (464, -20, RGB(0xD84326), RGB(0xA62614)),   // Paprika
            (352, 24, RGB(0x8D3B20), RGB(0x632412)),    // Cinnamon
            (256, -18, RGB(0x6F8F54), RGB(0x496336)),   // Cardamom
        ]

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        for band in bands {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: folderLeft, y: band.baseY))
            p.addCurve(
                to: CGPoint(x: folderRight, y: band.baseY - band.wave * 0.4),
                control1: CGPoint(x: folderLeft + 290, y: band.baseY + band.wave * 2.2),
                control2: CGPoint(x: folderRight - 290, y: band.baseY - band.wave * 2.2)
            )
            p.addLine(to: CGPoint(x: folderRight, y: folderBottom))
            p.addLine(to: CGPoint(x: folderLeft, y: folderBottom))
            p.closeSubpath()

            ctx.saveGState()
            ctx.addPath(p)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [band.top, band.bot],
                start: CGPoint(x: 512, y: band.baseY + 20),
                end: CGPoint(x: 512, y: max(folderBottom, band.baseY - 160))
            )
            ctx.restoreGState()

            // Crisp cream ridge highlight along wave crest
            if band.baseY < folderFrontTop {
                let crest = CGMutablePath()
                crest.move(to: CGPoint(x: folderLeft, y: band.baseY))
                crest.addCurve(
                    to: CGPoint(x: folderRight, y: band.baseY - band.wave * 0.4),
                    control1: CGPoint(x: folderLeft + 290, y: band.baseY + band.wave * 2.2),
                    control2: CGPoint(x: folderRight - 290, y: band.baseY - band.wave * 2.2)
                )
                ctx.saveGState()
                ctx.addPath(crest)
                ctx.setStrokeColor(RGB(0xFFF3D4, alpha: 0.42).cg)
                ctx.setLineWidth(5.5)
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        // Tactile spice-powder grain texture
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.12, seed: 2604, blend: .softLight)
        ctx.restoreGState()

        // Centered cream embossed Star Anise seal
        let c = CGPoint(x: 512, y: 428)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x2E1106, alpha: 0.42).cg)
        ctx.addEllipse(in: CGRect(x: c.x - 134, y: c.y - 134, width: 268, height: 268))
        ctx.setFillColor(RGB(0xFFF6E6).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: c.x - 118, y: c.y - 118, width: 236, height: 236))
        ctx.setStrokeColor(RGB(0xB85D2A, alpha: 0.36).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()

        // 8-point sculpted star anise pods
        for i in 0..<8 {
            let a = CGFloat(i) * (.pi / 4.0)
            ctx.saveGState()
            ctx.translateBy(x: c.x, y: c.y)
            ctx.rotate(by: a)
            let pod = CGMutablePath()
            pod.move(to: CGPoint(x: 0, y: 8))
            pod.addCurve(to: CGPoint(x: 0, y: 92), control1: CGPoint(x: -22, y: 34), control2: CGPoint(x: -16, y: 78))
            pod.addCurve(to: CGPoint(x: 0, y: 8), control1: CGPoint(x: 16, y: 78), control2: CGPoint(x: 22, y: 34))
            pod.closeSubpath()
            ctx.addPath(pod)
            ctx.setFillColor(i % 2 == 0 ? RGB(0x9C3D18).cg : RGB(0xBA5220).cg)
            ctx.fillPath()

            // Inner seed oval
            ctx.addEllipse(in: CGRect(x: -6, y: 32, width: 12, height: 32))
            ctx.setFillColor(RGB(0xF6C36B).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: c.x - 16, y: c.y - 16, width: 32, height: 32))
        ctx.setFillColor(RGB(0x7A2B0E).cg)
        ctx.fillPath()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 5. Takeout (Pizza)

    private static func renderTakeout() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0xB5281C),
            backBottom: RGB(0x7A170E),
            frontTop: RGB(0xE84B3A),
            frontMid: RGB(0xCE3224),
            frontBottom: RGB(0x9E2016),
            backRimAlpha: 0.24,
            frontTopHighlightAlpha: 0.34,
            frontBorderAlpha: 0.14,
            peekContent: { c in
                drawPaperSheet(c, rect: CGRect(x: 150, y: 618, width: 724, height: 140), tint: RGB(0xFFF8E8), corner: 20)
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.045, seed: 2605)
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFF8364, alpha: 0.32), RGB(0xCE3224, alpha: 0.0)],
            center: CGPoint(x: 512, y: 448),
            radius: 350
        )
        ctx.restoreGState()

        // Clean geometric cheesy pizza slice angled heroically
        ctx.saveGState()
        ctx.translateBy(x: 512, y: 422)
        ctx.rotate(by: -0.22)
        ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 28, color: RGB(0x4A0B06, alpha: 0.44).cg)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)

        // Golden crust arc at top
        let crust = CGMutablePath()
        crust.move(to: CGPoint(x: -166, y: 120))
        crust.addQuadCurve(to: CGPoint(x: 166, y: 120), control: CGPoint(x: 0, y: 214))
        crust.addLine(to: CGPoint(x: 148, y: 74))
        crust.addQuadCurve(to: CGPoint(x: -148, y: 74), control: CGPoint(x: 0, y: 156))
        crust.closeSubpath()

        ctx.saveGState()
        ctx.addPath(crust)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xF6B756), RGB(0xD88326), RGB(0xA45710)],
            start: CGPoint(x: 0, y: 190),
            end: CGPoint(x: 0, y: 74)
        )
        // Toasted crust blisters
        ctx.setFillColor(RGB(0x8C420A, alpha: 0.38).cg)
        ctx.addEllipse(in: CGRect(x: -94, y: 122, width: 34, height: 18))
        ctx.addEllipse(in: CGRect(x: 42, y: 128, width: 28, height: 16))
        ctx.fillPath()
        ctx.restoreGState()

        // Melted cheese triangle wedge
        let wedge = CGMutablePath()
        wedge.move(to: CGPoint(x: -148, y: 80))
        wedge.addQuadCurve(to: CGPoint(x: 148, y: 80), control: CGPoint(x: 0, y: 156))
        wedge.addLine(to: CGPoint(x: 10, y: -176))
        wedge.addQuadCurve(to: CGPoint(x: -10, y: -176), control: CGPoint(x: 0, y: -194))
        wedge.closeSubpath()

        // Subtle tomato sauce peek border under crust
        ctx.saveGState()
        ctx.addPath(wedge)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFE07D), RGB(0xFBBF24), RGB(0xE89B12)],
            start: CGPoint(x: 0, y: 132),
            end: CGPoint(x: 0, y: -186)
        )
        ctx.setStrokeColor(RGB(0xC92A1E, alpha: 0.85).cg)
        ctx.setLineWidth(14)
        ctx.move(to: CGPoint(x: -148, y: 84))
        ctx.addQuadCurve(to: CGPoint(x: 148, y: 84), control: CGPoint(x: 0, y: 160))
        ctx.strokePath()
        ctx.restoreGState()

        // Glossy pepperoni slices
        let pepps: [(CGFloat, CGFloat, CGFloat)] = [
            (-58, 36, 36),
            (58, 28, 34),
            (-12, -52, 34),
            (24, -112, 22),
        ]
        for (px, py, pr) in pepps {
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2))
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xE04432), RGB(0xA61E14)],
                center: CGPoint(x: px - pr * 0.25, y: py + pr * 0.25),
                radius: pr * 1.4
            )
            // Tiny fat flecks
            ctx.setFillColor(RGB(0xFDE2D2, alpha: 0.42).cg)
            ctx.addEllipse(in: CGRect(x: px - pr * 0.35, y: py + pr * 0.12, width: pr * 0.24, height: pr * 0.20))
            ctx.addEllipse(in: CGRect(x: px + pr * 0.16, y: py - pr * 0.26, width: pr * 0.22, height: pr * 0.18))
            ctx.fillPath()
            ctx.restoreGState()
        }

        // Fresh emerald basil leaves
        let basilLeaves: [(CGFloat, CGFloat, CGFloat)] = [(6.0, 68.0, 0.4), (-64.0, -34.0, -0.55)]
        for (bx, by, rot) in basilLeaves {
            ctx.saveGState()
            ctx.translateBy(x: bx, y: by)
            ctx.rotate(by: rot)
            ctx.addEllipse(in: CGRect(x: -14, y: -24, width: 28, height: 48))
            ctx.setFillColor(RGB(0x3F9142).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        ctx.endTransparencyLayer()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 6. Sushi

    private static func renderSushi() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x414B52),
            backBottom: RGB(0x23292E),
            frontTop: RGB(0x384147),
            frontMid: RGB(0x262D32),
            frontBottom: RGB(0x161B1F),
            backRimAlpha: 0.22,
            frontTopHighlightAlpha: 0.28,
            frontBorderAlpha: 0.14,
            peekContent: { c in
                // Warm hinoki wooden sushi-board peek sheet
                drawPaperSheet(c, rect: CGRect(x: 152, y: 618, width: 720, height: 140), tint: RGB(0xE8CCA2), corner: 20)
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Horizontal slate-wood grain lines
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.032).cg)
        ctx.setLineWidth(3.0)
        var wy = frontBounds.minY + 18
        var seed = 0
        while wy < frontBounds.maxY {
            let amp = CGFloat((seed % 3) - 1) * 8
            ctx.move(to: CGPoint(x: frontBounds.minX, y: wy))
            ctx.addQuadCurve(to: CGPoint(x: frontBounds.maxX, y: wy + amp), control: CGPoint(x: 512, y: wy - amp))
            wy += 26
            seed += 1
        }
        ctx.strokePath()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.055, seed: 2606)
        ctx.restoreGState()

        // Minimalist Maki Roll + Bamboo Chopsticks
        let c = CGPoint(x: 492, y: 432)

        // Subtle bamboo chopsticks resting diagonally behind bottom-right
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x000000, alpha: 0.42).cg)
        let chopsticks: [(CGFloat, CGFloat)] = [(-144.0, 0.14), (-170.0, 0.06)]
        for (dy, rot) in chopsticks {
            ctx.saveGState()
            ctx.translateBy(x: 512, y: 432 + dy)
            ctx.rotate(by: rot)
            let stick = drawPolygonPath([
                CGPoint(x: -230, y: -5),
                CGPoint(x: 240, y: -9),
                CGPoint(x: 240, y: 9),
                CGPoint(x: -230, y: 5),
            ])
            ctx.addPath(stick)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xE8C491), RGB(0xC9985A)],
                start: CGPoint(x: 0, y: 9),
                end: CGPoint(x: 0, y: -9)
            )
            ctx.restoreGState()
        }
        ctx.restoreGState()

        // Maki cylinder shadow & nori seaweed wrap body
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 32, color: RGB(0x000000, alpha: 0.56).cg)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)

        // Nori side wall (gives crisp 3/4 depth)
        let wallRect = CGRect(x: c.x - 148, y: c.y - 138, width: 324, height: 266)
        let wall = CGPath(roundedRect: wallRect, cornerWidth: 128, cornerHeight: 128, transform: nil)
        ctx.saveGState()
        ctx.addPath(wall)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x2F3B2E), RGB(0x181F18), RGB(0x0D110D)],
            start: CGPoint(x: c.x, y: wallRect.maxY),
            end: CGPoint(x: c.x, y: wallRect.minY)
        )
        ctx.restoreGState()

        // Front cross-section face
        let faceR: CGFloat = 136
        let faceRect = CGRect(x: c.x - faceR, y: c.y - faceR + 6, width: faceR * 2, height: faceR * 2)
        ctx.addEllipse(in: faceRect)
        ctx.setFillColor(RGB(0x1E261E).cg)
        ctx.fillPath()

        // Pearlescent sushi rice ring
        let riceRect = faceRect.insetBy(dx: 22, dy: 22)
        ctx.saveGState()
        ctx.addEllipse(in: riceRect)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF), RGB(0xF3F0E6), RGB(0xDDD8CA)],
            center: CGPoint(x: riceRect.midX - 20, y: riceRect.midY + 24),
            radius: 130
        )
        // Subtle rice grain texture
        ctx.setFillColor(RGB(0xD4CEC0, alpha: 0.45).cg)
        for i in 0..<18 {
            let a = CGFloat(i) * (2.0 * .pi / 18.0)
            let gx = riceRect.midX + cos(a) * 86
            let gy = riceRect.midY + sin(a) * 86
            ctx.saveGState()
            ctx.translateBy(x: gx, y: gy)
            ctx.rotate(by: a + 0.5)
            ctx.addEllipse(in: CGRect(x: -10, y: -5, width: 20, height: 10))
            ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.restoreGState()

        // Jewel-toned fillings: salmon, avocado, cucumber, tamago
        let fc = CGPoint(x: riceRect.midX, y: riceRect.midY)
        // Salmon coral wedge
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: CGRect(x: fc.x - 58, y: fc.y - 12, width: 64, height: 64), cornerWidth: 20, cornerHeight: 20, transform: nil))
        ctx.setFillColor(RGB(0xFA7952).cg)
        ctx.fillPath()
        ctx.setStrokeColor(RGB(0xFFD2C4, alpha: 0.72).cg)
        ctx.setLineWidth(4.5)
        ctx.move(to: CGPoint(x: fc.x - 46, y: fc.y + 8))
        ctx.addLine(to: CGPoint(x: fc.x - 6, y: fc.y + 42))
        ctx.strokePath()
        ctx.restoreGState()

        // Avocado green
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: CGRect(x: fc.x + 2, y: fc.y - 2, width: 52, height: 52), cornerWidth: 16, cornerHeight: 16, transform: nil))
        ctx.setFillColor(RGB(0x88C44F).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Golden tamago
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: CGRect(x: fc.x - 42, y: fc.y - 54, width: 46, height: 42), cornerWidth: 12, cornerHeight: 12, transform: nil))
        ctx.setFillColor(RGB(0xF8C944).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Crisp cucumber mint
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: CGRect(x: fc.x + 4, y: fc.y - 50, width: 46, height: 46), cornerWidth: 14, cornerHeight: 14, transform: nil))
        ctx.setFillColor(RGB(0xB8E6A4).cg)
        ctx.fillPath()
        ctx.setStrokeColor(RGB(0x4E8C44).cg)
        ctx.setLineWidth(4.0)
        ctx.addPath(CGPath(roundedRect: CGRect(x: fc.x + 4, y: fc.y - 50, width: 46, height: 46), cornerWidth: 14, cornerHeight: 14, transform: nil))
        ctx.strokePath()
        ctx.restoreGState()

        ctx.endTransparencyLayer()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 7. Chai & Tea

    private static func renderTea() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0xA65232),
            backBottom: RGB(0x6E301B),
            frontTop: RGB(0xD4764B),
            frontMid: RGB(0xBA5E38),
            frontBottom: RGB(0x8D3E20),
            backRimAlpha: 0.24,
            frontTopHighlightAlpha: 0.34,
            frontBorderAlpha: 0.14,
            peekContent: { c in
                drawPaperSheet(c, rect: CGRect(x: 152, y: 618, width: 720, height: 140), tint: RGB(0xF7EFE2), corner: 22)
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.06, seed: 2607)
        drawRadialGradient(
            ctx,
            colors: [RGB(0xF2A06E, alpha: 0.34), RGB(0xBA5E38, alpha: 0.0)],
            center: CGPoint(x: 512, y: 452),
            radius: 360
        )
        ctx.restoreGState()

        // Rising silky steam ribbons
        drawSteamRibbons(ctx, origin: CGPoint(x: 492, y: 512), count: 3, color: RGB(0xFFF6EB, alpha: 0.78), height: 92)

        // Steaming ceramic chai cup on walnut coaster
        let c = CGPoint(x: 492, y: 392)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x451B0B, alpha: 0.42).cg)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)

        // Walnut saucer / coaster
        let saucer = CGPath(roundedRect: CGRect(x: c.x - 166, y: c.y - 126, width: 332, height: 34), cornerWidth: 17, cornerHeight: 17, transform: nil)
        ctx.saveGState()
        ctx.addPath(saucer)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x6E3D22), RGB(0x3D1F10)],
            start: CGPoint(x: c.x, y: c.y - 92),
            end: CGPoint(x: c.x, y: c.y - 126)
        )
        ctx.restoreGState()

        // Cup handle on right
        let handle = CGMutablePath()
        handle.addArc(center: CGPoint(x: c.x + 126, y: c.y + 10), radius: 52, startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: false)
        ctx.saveGState()
        ctx.addPath(handle)
        ctx.setStrokeColor(RGB(0xFAF0E2).cg)
        ctx.setLineWidth(26)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Rounded clay-glazed cup body
        let body = CGMutablePath()
        body.move(to: CGPoint(x: c.x - 134, y: c.y + 84))
        body.addLine(to: CGPoint(x: c.x + 134, y: c.y + 84))
        body.addCurve(
            to: CGPoint(x: c.x + 68, y: c.y - 96),
            control1: CGPoint(x: c.x + 134, y: c.y - 18),
            control2: CGPoint(x: c.x + 104, y: c.y - 80)
        )
        body.addLine(to: CGPoint(x: c.x - 68, y: c.y - 96))
        body.addCurve(
            to: CGPoint(x: c.x - 134, y: c.y + 84),
            control1: CGPoint(x: c.x - 104, y: c.y - 80),
            control2: CGPoint(x: c.x - 134, y: c.y - 18)
        )
        body.closeSubpath()

        ctx.saveGState()
        ctx.addPath(body)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFF9F0), RGB(0xF0DFC6), RGB(0xD8BD99)],
            start: CGPoint(x: c.x - 134, y: c.y + 40),
            end: CGPoint(x: c.x + 134, y: c.y - 40)
        )
        // Subtle glazed stripe band
        ctx.setFillColor(RGB(0xC96C42, alpha: 0.25).cg)
        ctx.fill(CGRect(x: c.x - 140, y: c.y - 34, width: 280, height: 18))
        ctx.restoreGState()

        // Tea tag string draped over left rim
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xE8D8C3).cg)
        ctx.setLineWidth(4.0)
        ctx.move(to: CGPoint(x: c.x - 56, y: c.y + 84))
        ctx.addLine(to: CGPoint(x: c.x - 56, y: c.y + 18))
        ctx.strokePath()
        let tag = CGPath(roundedRect: CGRect(x: c.x - 74, y: c.y - 26, width: 36, height: 46), cornerWidth: 6, cornerHeight: 6, transform: nil)
        ctx.addPath(tag)
        ctx.setFillColor(RGB(0x6D8C54).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Warm amber masala chai liquid rim ellipse
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: c.x - 134, y: c.y + 62, width: 268, height: 44))
        ctx.setFillColor(RGB(0xFFFDF8).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: c.x - 118, y: c.y + 68, width: 236, height: 32))
        ctx.setFillColor(RGB(0xD47A2A).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.endTransparencyLayer()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 8. Healthy (Salad)

    private static func renderSalad() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x6C936B),
            backBottom: RGB(0x426142),
            frontTop: RGB(0x88B387),
            frontMid: RGB(0x6D996C),
            frontBottom: RGB(0x4B704A),
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.36,
            frontBorderAlpha: 0.14,
            peekContent: { c in
                drawPaperSheet(c, rect: CGRect(x: 152, y: 618, width: 720, height: 140), tint: RGB(0xF6FBF2), corner: 22)
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.045, seed: 2608)
        drawRadialGradient(
            ctx,
            colors: [RGB(0xC2E4B5, alpha: 0.34), RGB(0x6D996C, alpha: 0.0)],
            center: CGPoint(x: 512, y: 452),
            radius: 360
        )
        ctx.restoreGState()

        // Avocado + Herb Leaf vector mark
        let c = CGPoint(x: 512, y: 432)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x1E361E, alpha: 0.34).cg)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)

        // Fresh herb leaf tucked behind right
        ctx.saveGState()
        ctx.translateBy(x: c.x + 110, y: c.y + 42)
        ctx.rotate(by: -0.52)
        let leaf = CGMutablePath()
        leaf.move(to: CGPoint(x: 0, y: -96))
        leaf.addCurve(to: CGPoint(x: 0, y: 124), control1: CGPoint(x: -74, y: -22), control2: CGPoint(x: -64, y: 78))
        leaf.addCurve(to: CGPoint(x: 0, y: -96), control1: CGPoint(x: 64, y: 78), control2: CGPoint(x: 74, y: -22))
        leaf.closeSubpath()
        ctx.addPath(leaf)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xA3D977), RGB(0x3F7A38)],
            start: CGPoint(x: -30, y: 110),
            end: CGPoint(x: 30, y: -90)
        )
        ctx.setStrokeColor(RGB(0xE8F7D6, alpha: 0.65).cg)
        ctx.setLineWidth(5.5)
        ctx.move(to: CGPoint(x: 0, y: -88))
        ctx.addLine(to: CGPoint(x: 0, y: 100))
        ctx.strokePath()
        ctx.restoreGState()

        // Avocado outer rind silhouette (pear-shaped)
        ctx.saveGState()
        ctx.translateBy(x: c.x - 16, y: c.y)
        ctx.rotate(by: 0.24)

        func pearPath(scale: CGFloat) -> CGPath {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 0, y: 168 * scale))
            p.addCurve(
                to: CGPoint(x: 124 * scale, y: -42 * scale),
                control1: CGPoint(x: 62 * scale, y: 168 * scale),
                control2: CGPoint(x: 126 * scale, y: 62 * scale)
            )
            p.addCurve(
                to: CGPoint(x: 0, y: -168 * scale),
                control1: CGPoint(x: 124 * scale, y: -120 * scale),
                control2: CGPoint(x: 70 * scale, y: -168 * scale)
            )
            p.addCurve(
                to: CGPoint(x: -124 * scale, y: -42 * scale),
                control1: CGPoint(x: -70 * scale, y: -168 * scale),
                control2: CGPoint(x: -124 * scale, y: -120 * scale)
            )
            p.addCurve(
                to: CGPoint(x: 0, y: 168 * scale),
                control1: CGPoint(x: -126 * scale, y: 62 * scale),
                control2: CGPoint(x: -62 * scale, y: 168 * scale)
            )
            p.closeSubpath()
            return p
        }

        // Deep forest rind
        let rind = pearPath(scale: 1.0)
        ctx.addPath(rind)
        ctx.setFillColor(RGB(0x2D5328).cg)
        ctx.fillPath()

        // Creamy chartreuse-yellow flesh
        let flesh = pearPath(scale: 0.86)
        ctx.saveGState()
        ctx.addPath(flesh)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFBF29C), RGB(0xD8E87E), RGB(0x8EBC4C)],
            center: CGPoint(x: 0, y: -38),
            radius: 170
        )
        ctx.restoreGState()

        // Glossy round seed pit
        let pitRect = CGRect(x: -54, y: -102, width: 108, height: 112)
        ctx.saveGState()
        ctx.addEllipse(in: pitRect)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xA66236), RGB(0x6E3818), RGB(0x3F1C0A)],
            center: CGPoint(x: -18, y: -26),
            radius: 82
        )
        // Specular highlight dot
        ctx.addEllipse(in: CGRect(x: -28, y: -28, width: 22, height: 16))
        ctx.setFillColor(RGB(0xFFE3C8, alpha: 0.55).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.restoreGState()
        ctx.endTransparencyLayer()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 9. Desserts

    private static func renderDesserts() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0xE89FB0),
            backBottom: RGB(0xCE788D),
            frontTop: RGB(0xFFF0F3),
            frontMid: RGB(0xFAD5DE),
            frontBottom: RGB(0xF2B1C1),
            isLight: true,
            backRimAlpha: 0.40,
            frontTopHighlightAlpha: 0.60,
            frontBorderAlpha: 0.08,
            peekContent: { c in
                drawPaperSheet(c, rect: CGRect(x: 152, y: 618, width: 720, height: 140), tint: RGB(0xFFFDFB), corner: 22)
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.035, seed: 2609)

        // Subtle pastel sprinkle confetti near outer margins
        let sprinkles: [(CGFloat, CGFloat, CGFloat, RGB)] = [
            (182, 594, 0.5, RGB(0xF472B6, alpha: 0.55)),
            (228, 308, -0.4, RGB(0xFBBF24, alpha: 0.55)),
            (814, 578, -0.6, RGB(0x60A5FA, alpha: 0.45)),
            (786, 338, 0.45, RGB(0x34D399, alpha: 0.45)),
            (154, 464, 0.85, RGB(0xFB7185, alpha: 0.50)),
            (858, 444, -0.25, RGB(0xF59E0B, alpha: 0.45)),
        ]
        for (sx, sy, rot, col) in sprinkles {
            ctx.saveGState()
            ctx.translateBy(x: sx, y: sy)
            ctx.rotate(by: rot)
            ctx.addPath(CGPath(roundedRect: CGRect(x: -14, y: -5.5, width: 28, height: 11), cornerWidth: 5.5, cornerHeight: 5.5, transform: nil))
            ctx.setFillColor(col.cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.restoreGState()

        // Layered cake wedge with frosting drip & glossy cherry
        let c = CGPoint(x: 512, y: 400)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 24, color: RGB(0x8C3A4E, alpha: 0.28).cg)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)

        // Cake slice side body
        let sliceRect = CGRect(x: c.x - 160, y: c.y - 134, width: 320, height: 196)
        let slicePath = CGPath(roundedRect: sliceRect, cornerWidth: 22, cornerHeight: 22, transform: nil)
        ctx.saveGState()
        ctx.addPath(slicePath)
        ctx.clip()

        // Base golden vanilla sponge
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFDE6A8), RGB(0xF2CA74)],
            start: CGPoint(x: c.x, y: sliceRect.maxY),
            end: CGPoint(x: c.x, y: sliceRect.minY)
        )
        // Whipped cream middle layer
        ctx.setFillColor(RGB(0xFFFDFB).cg)
        ctx.fill(CGRect(x: sliceRect.minX, y: sliceRect.midY - 8, width: sliceRect.width, height: 34))
        // Strawberry jam ribbon
        ctx.setFillColor(RGB(0xE11D48).cg)
        ctx.fill(CGRect(x: sliceRect.minX, y: sliceRect.midY - 30, width: sliceRect.width, height: 22))
        // Lower sponge shade
        ctx.setFillColor(RGB(0x000000, alpha: 0.06).cg)
        ctx.fill(CGRect(x: sliceRect.minX, y: sliceRect.minY, width: sliceRect.width, height: 18))
        ctx.restoreGState()

        // Top sloped frosting crown with drips
        let icing = CGMutablePath()
        icing.move(to: CGPoint(x: c.x - 166, y: c.y + 62))
        icing.addLine(to: CGPoint(x: c.x + 150, y: c.y + 112))
        icing.addQuadCurve(to: CGPoint(x: c.x + 170, y: c.y + 62), control: CGPoint(x: c.x + 176, y: c.y + 88))
        // Scalloped drip edge
        icing.addQuadCurve(to: CGPoint(x: c.x + 106, y: c.y + 42), control: CGPoint(x: c.x + 138, y: c.y - 2))
        icing.addQuadCurve(to: CGPoint(x: c.x + 36, y: c.y + 46), control: CGPoint(x: c.x + 74, y: c.y + 72))
        icing.addQuadCurve(to: CGPoint(x: c.x - 36, y: c.y + 38), control: CGPoint(x: c.x - 2, y: c.y - 6))
        icing.addQuadCurve(to: CGPoint(x: c.x - 110, y: c.y + 44), control: CGPoint(x: c.x - 74, y: c.y + 72))
        icing.addQuadCurve(to: CGPoint(x: c.x - 166, y: c.y + 62), control: CGPoint(x: c.x - 144, y: c.y + 12))
        icing.closeSubpath()

        ctx.saveGState()
        ctx.addPath(icing)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF), RGB(0xFFE4EC)],
            start: CGPoint(x: c.x, y: c.y + 118),
            end: CGPoint(x: c.x, y: c.y + 10)
        )
        ctx.restoreGState()

        // Cherry stem
        let stem = CGMutablePath()
        stem.move(to: CGPoint(x: c.x + 8, y: c.y + 150))
        stem.addCurve(
            to: CGPoint(x: c.x + 54, y: c.y + 224),
            control1: CGPoint(x: c.x + 10, y: c.y + 190),
            control2: CGPoint(x: c.x + 30, y: c.y + 218)
        )
        ctx.saveGState()
        ctx.addPath(stem)
        ctx.setStrokeColor(RGB(0x6E3B25).cg)
        ctx.setLineWidth(8.5)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Plump glossy crimson cherry
        let chRect = CGRect(x: c.x - 36, y: c.y + 84, width: 88, height: 84)
        ctx.saveGState()
        ctx.addEllipse(in: chRect)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFF4D6D), RGB(0xE11D48), RGB(0x881337)],
            center: CGPoint(x: chRect.midX - 18, y: chRect.midY + 20),
            radius: 62
        )
        ctx.addEllipse(in: CGRect(x: chRect.midX - 24, y: chRect.midY + 12, width: 20, height: 14))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.72).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.endTransparencyLayer()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 10. Drinks (Cocktails)

    private static func renderCocktails() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x165F6A),
            backBottom: RGB(0x0B333A),
            frontTop: RGB(0x13535D),
            frontMid: RGB(0x0C3A42),
            frontBottom: RGB(0x062026),
            backRimAlpha: 0.24,
            frontTopHighlightAlpha: 0.30,
            frontBorderAlpha: 0.14,
            peekContent: { c in
                drawPaperSheet(c, rect: CGRect(x: 152, y: 618, width: 720, height: 140), tint: RGB(0xF6EAD3), corner: 22)
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.045, seed: 2610)
        drawRadialGradient(
            ctx,
            colors: [RGB(0xF59E0B, alpha: 0.28), RGB(0x0C3A42, alpha: 0.0)],
            center: CGPoint(x: 512, y: 468),
            radius: 320
        )
        ctx.restoreGState()

        // Hairline antique brass frame
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: frontBounds.insetBy(dx: 28, dy: 28), cornerWidth: 38, cornerHeight: 38, transform: nil))
        ctx.setStrokeColor(RGB(0xE8C26E, alpha: 0.38).cg)
        ctx.setLineWidth(2.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Crisp Amber Coupe Glass & Citrus Garnish
        let c = CGPoint(x: 512, y: 420)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: RGB(0x000000, alpha: 0.50).cg)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)

        // Citrus wheel garnish perched on right rim
        let gCenter = CGPoint(x: c.x + 114, y: c.y + 118)
        let gR: CGFloat = 52
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: gCenter.x - gR, y: gCenter.y - gR, width: gR * 2, height: gR * 2))
        ctx.setFillColor(RGB(0xF97316).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: gCenter.x - gR + 8, y: gCenter.y - gR + 8, width: (gR - 8) * 2, height: (gR - 8) * 2))
        ctx.setFillColor(RGB(0xFFF3D4).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: gCenter.x - gR + 13, y: gCenter.y - gR + 13, width: (gR - 13) * 2, height: (gR - 13) * 2))
        ctx.setFillColor(RGB(0xFB923C).cg)
        ctx.fillPath()
        // Citrus segment spokes
        ctx.setStrokeColor(RGB(0xFFF3D4, alpha: 0.85).cg)
        ctx.setLineWidth(3.5)
        for i in 0..<8 {
            let a = CGFloat(i) * (.pi / 4.0)
            ctx.move(to: gCenter)
            ctx.addLine(to: CGPoint(x: gCenter.x + cos(a) * (gR - 12), y: gCenter.y + sin(a) * (gR - 12)))
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Stem & foot
        ctx.saveGState()
        ctx.setFillColor(RGB(0xE2F1F3, alpha: 0.72).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: c.x - 10, y: c.y - 144, width: 20, height: 146), cornerWidth: 8, cornerHeight: 8, transform: nil))
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: c.x - 86, y: c.y - 158, width: 172, height: 28))
        ctx.setFillColor(RGB(0xD8EBEE, alpha: 0.76).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Coupe bowl silhouette
        let bowl = CGMutablePath()
        bowl.move(to: CGPoint(x: c.x - 152, y: c.y + 114))
        bowl.addLine(to: CGPoint(x: c.x + 152, y: c.y + 114))
        bowl.addCurve(
            to: CGPoint(x: c.x, y: c.y - 10),
            control1: CGPoint(x: c.x + 152, y: c.y + 26),
            control2: CGPoint(x: c.x + 92, y: c.y - 10)
        )
        bowl.addCurve(
            to: CGPoint(x: c.x - 152, y: c.y + 114),
            control1: CGPoint(x: c.x - 92, y: c.y - 10),
            control2: CGPoint(x: c.x - 152, y: c.y + 26)
        )
        bowl.closeSubpath()

        // Glowing amber liquid inside coupe bowl
        ctx.saveGState()
        ctx.addPath(bowl)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFDE68A), RGB(0xF59E0B), RGB(0xD97706)],
            start: CGPoint(x: c.x, y: c.y + 92),
            end: CGPoint(x: c.x, y: c.y - 10)
        )
        // Clear glass air space above meniscus
        ctx.setFillColor(RGB(0xE0F2F1, alpha: 0.36).cg)
        ctx.fill(CGRect(x: c.x - 160, y: c.y + 84, width: 320, height: 34))
        // Liquid meniscus highlight
        ctx.setFillColor(RGB(0xFEF3C7, alpha: 0.78).cg)
        ctx.addEllipse(in: CGRect(x: c.x - 144, y: c.y + 74, width: 288, height: 18))
        ctx.fillPath()
        // Curved glass reflection
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.38).cg)
        ctx.addEllipse(in: CGRect(x: c.x - 116, y: c.y + 20, width: 34, height: 64))
        ctx.fillPath()
        ctx.restoreGState()

        // Crisp translucent glass rim
        ctx.saveGState()
        ctx.addPath(bowl)
        ctx.setStrokeColor(RGB(0xE6F7F8, alpha: 0.85).cg)
        ctx.setLineWidth(5.5)
        ctx.strokePath()
        ctx.addEllipse(in: CGRect(x: c.x - 152, y: c.y + 104, width: 304, height: 22))
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.72).cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Effervescent bubbles
        let bubbles: [(CGFloat, CGFloat, CGFloat)] = [
            (c.x - 24, c.y + 42, 6.0),
            (c.x + 32, c.y + 24, 5.0),
            (c.x - 6, c.y + 126, 7.0),
            (c.x + 28, c.y + 152, 5.0),
        ]
        for (bx, by, br) in bubbles {
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2))
            ctx.setFillColor(RGB(0xFFFBEB, alpha: 0.72).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        ctx.endTransparencyLayer()
        ctx.restoreGState()

        return ctx.makeImage()!
    }
}
