import AppKit
import CoreGraphics
import Foundation

enum NatureSeasonsPack {

    // MARK: - Types

    private struct Variant {
        let id: String
        let name: String
        let backTop: UInt32
        let backBottom: UInt32
        let frontTop: UInt32
        let frontBottom: UInt32
        let isLight: Bool
        let rimTopAlpha: CGFloat
        let seed: UInt64
        let style: Style
    }

    private enum Style {
        case spring
        case summer
        case autumn
        case winter
        case forest
        case desert
        case rainforest
        case arctic
        case canyon
        case meadow
    }

    // MARK: - Entry Point

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packDir = resourcesDir.appendingPathComponent("IconPacks/NatureSeasons")
        try ensureDir(packDir)

        let variants: [Variant] = [
            Variant(
                id: "nature-spring",
                name: "Spring",
                backTop: 0xA8E7FA,
                backBottom: 0x62C99A,
                frontTop: 0xB8F0FA,
                frontBottom: 0x267339,
                isLight: true,
                rimTopAlpha: 0.48,
                seed: 2101,
                style: .spring
            ),
            Variant(
                id: "nature-summer",
                name: "Summer",
                backTop: 0x38BDF8,
                backBottom: 0x0EA5E9,
                frontTop: 0xFDE68A,
                frontBottom: 0x0369A1,
                isLight: true,
                rimTopAlpha: 0.46,
                seed: 2102,
                style: .summer
            ),
            Variant(
                id: "nature-autumn",
                name: "Autumn",
                backTop: 0xB45309,
                backBottom: 0x6E2C0B,
                frontTop: 0xF59E0B,
                frontBottom: 0x4E1B0C,
                isLight: false,
                rimTopAlpha: 0.36,
                seed: 2103,
                style: .autumn
            ),
            Variant(
                id: "nature-winter",
                name: "Winter",
                backTop: 0xE0F2FE,
                backBottom: 0x7DD3FC,
                frontTop: 0xCFE8FE,
                frontBottom: 0x1D4ED8,
                isLight: true,
                rimTopAlpha: 0.52,
                seed: 2104,
                style: .winter
            ),
            Variant(
                id: "nature-forest",
                name: "Pine Forest",
                backTop: 0x264D4A,
                backBottom: 0x0F2624,
                frontTop: 0x8EBAB2,
                frontBottom: 0x0C211E,
                isLight: false,
                rimTopAlpha: 0.32,
                seed: 2105,
                style: .forest
            ),
            Variant(
                id: "nature-desert",
                name: "Sand Dunes",
                backTop: 0xD97745,
                backBottom: 0x8A3B0E,
                frontTop: 0xFDE68A,
                frontBottom: 0x7C2D12,
                isLight: false,
                rimTopAlpha: 0.38,
                seed: 2106,
                style: .desert
            ),
            Variant(
                id: "nature-rainforest",
                name: "Monsoon",
                backTop: 0x0D4233,
                backBottom: 0x052119,
                frontTop: 0x1B6350,
                frontBottom: 0x051E18,
                isLight: false,
                rimTopAlpha: 0.28,
                seed: 2107,
                style: .rainforest
            ),
            Variant(
                id: "nature-arctic",
                name: "Glacier",
                backTop: 0xDDF4FC,
                backBottom: 0x67C8F0,
                frontTop: 0x0C2A4D,
                frontBottom: 0x062338,
                isLight: true,
                rimTopAlpha: 0.42,
                seed: 2108,
                style: .arctic
            ),
            Variant(
                id: "nature-canyon",
                name: "Red Canyon",
                backTop: 0x8C3316,
                backBottom: 0x4A1808,
                frontTop: 0xFDBA74,
                frontBottom: 0x4A160D,
                isLight: false,
                rimTopAlpha: 0.34,
                seed: 2109,
                style: .canyon
            ),
            Variant(
                id: "nature-meadow",
                name: "Meadow",
                backTop: 0xE7F3E2,
                backBottom: 0xB6D4AD,
                frontTop: 0xF4F9EE,
                frontBottom: 0x4B7040,
                isLight: true,
                rimTopAlpha: 0.46,
                seed: 2110,
                style: .meadow
            ),
        ]

        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var imageMap: [String: CGImage] = [:]

        for v in variants {
            let img = renderIcon(v)
            try savePNG(img, to: packDir.appendingPathComponent("\(v.id).png"))
            specs.append(IconSpec(
                id: v.id,
                name: v.name,
                category: "Nature & Seasons",
                packID: "pack-nature-seasons",
                imagePath: "IconPacks/NatureSeasons/\(v.id).png",
                isPaid: true
            ))
            rendered.append((v.id, img))
            imageMap[v.id] = img
        }

        let coverImages = ["nature-autumn", "nature-arctic", "nature-forest"].compactMap { imageMap[$0] }
        let cover = renderCover(bgTop: 0x0F2B24, bgBottom: 0x091A1D, accentGlow: 0x2DD4BF, images: coverImages)
        try savePNG(cover, to: coversDir.appendingPathComponent("nature-seasons-cover.png"))

        let pack = PackSpec(
            id: "pack-nature-seasons",
            name: "Nature & Seasons",
            description: "Ten organic outdoor folders capturing pine forests, autumn leaves, winter frost, oceans, deserts, and meadows.",
            coverImagePath: "IconPacks/Covers/nature-seasons-cover.png",
            isPaid: true,
            sortOrder: 21
        )

        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Core Folder Renderer

    private static func renderIcon(_ v: Variant) -> CGImage {
        let ctx = makeContext(size: Int(S))
        let back = folderBackPath()
        let front = folderFrontPath()
        let backBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom)
        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        drawAmbientFolderShadow(ctx)

        // Back shell
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(v.backTop), RGB(v.backBottom)],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderFrontTop - 70)
        )
        drawBackTabDetail(ctx, style: v.style)
        addSubtleNoise(ctx, rect: backBounds, opacity: 0.035, seed: v.seed &+ 7)
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: v.isLight ? 0.42 : 0.24)
        if v.isLight {
            drawSubtleDarkBorder(ctx, path: back)
        }

        // Subtle tucked liner sheet peeking between tab and front lip
        drawTuckedHorizonSheet(ctx, style: v.style)

        // Front panel shadow
        drawFrontDropShadow(ctx, front: front)

        // Front panel base + landscape art
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        drawLinearGradient(
            ctx,
            colors: [RGB(v.frontTop), RGB(v.frontBottom)],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )

        switch v.style {
        case .spring: drawSpringScene(ctx, bounds: frontBounds, seed: v.seed)
        case .summer: drawSummerScene(ctx, bounds: frontBounds, seed: v.seed)
        case .autumn: drawAutumnScene(ctx, bounds: frontBounds, seed: v.seed)
        case .winter: drawWinterScene(ctx, bounds: frontBounds, seed: v.seed)
        case .forest: drawForestScene(ctx, bounds: frontBounds, seed: v.seed)
        case .desert: drawDesertScene(ctx, bounds: frontBounds, seed: v.seed)
        case .rainforest: drawRainforestScene(ctx, bounds: frontBounds, seed: v.seed)
        case .arctic: drawArcticScene(ctx, bounds: frontBounds, seed: v.seed)
        case .canyon: drawCanyonScene(ctx, bounds: frontBounds, seed: v.seed)
        case .meadow: drawMeadowScene(ctx, bounds: frontBounds, seed: v.seed)
        }

        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.04, seed: v.seed &+ 19)
        ctx.restoreGState()

        // Front lip highlight + subtle edge definition
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: v.rimTopAlpha, borderAlpha: v.isLight ? 0.22 : 0.16)
        if v.isLight {
            drawSubtleDarkBorder(ctx, path: front)
        }

        return ctx.makeImage()!
    }

    private static func drawSubtleDarkBorder(_ ctx: CGContext, path: CGPath) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawBackTabDetail(_ ctx: CGContext, style: Style) {
        switch style {
        case .spring, .meadow:
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFBEB, alpha: 0.55), RGB(0xFFFFFF, alpha: 0.0)],
                center: CGPoint(x: 780, y: 760),
                radius: 260
            )
        case .summer:
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFEF08A, alpha: 0.65), RGB(0x38BDF8, alpha: 0.0)],
                center: CGPoint(x: 690, y: 735),
                radius: 280
            )
        case .arctic:
            // Delicate polar aurora shimmer inside upper back tab
            drawRadialGradient(
                ctx,
                colors: [RGB(0x34D399, alpha: 0.32), RGB(0x22D3EE, alpha: 0.0)],
                center: CGPoint(x: 680, y: 760),
                radius: 240
            )
        case .autumn, .desert, .canyon:
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFDE68A, alpha: 0.26), RGB(0xF59E0B, alpha: 0.0)],
                center: CGPoint(x: 560, y: 725),
                radius: 290
            )
        case .winter:
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF, alpha: 0.62), RGB(0xFFFFFF, alpha: 0.0)],
                center: CGPoint(x: 260, y: 810),
                radius: 240
            )
        case .forest, .rainforest:
            drawRadialGradient(
                ctx,
                colors: [RGB(0xA7F3D0, alpha: 0.16), RGB(0x10B981, alpha: 0.0)],
                center: CGPoint(x: 260, y: 820),
                radius: 260
            )
        }
    }

    private static func drawTuckedHorizonSheet(_ ctx: CGContext, style: Style) {
        let tint: RGB
        switch style {
        case .spring: tint = RGB(0xF6FCEF)
        case .summer: tint = RGB(0xFFF9E6)
        case .autumn: tint = RGB(0xFEF0D7)
        case .winter: tint = RGB(0xF2F9FF)
        case .forest: tint = RGB(0xDCEBE6)
        case .desert: tint = RGB(0xFCECD7)
        case .rainforest: tint = RGB(0xD5EEE5)
        case .arctic: tint = RGB(0xE8F7FD)
        case .canyon: tint = RGB(0xF9E3D2)
        case .meadow: tint = RGB(0xF6FAF0)
        }
        drawPaperSheet(ctx, rect: CGRect(x: 118, y: 632, width: 788, height: 116), tint: tint, corner: 26)
    }

    // MARK: - 1. Spring (Fresh Green Hills + Budding Sprout)

    private static func drawSpringScene(_ ctx: CGContext, bounds: CGRect, seed: UInt64) {
        // Fresh morning sky
        drawLinearGradient(
            ctx,
            colors: [RGB(0x93E5FA), RGB(0xDCFCE7), RGB(0xFEF9C3)],
            locations: [0.0, 0.65, 1.0],
            start: CGPoint(x: 512, y: bounds.maxY),
            end: CGPoint(x: 512, y: 390)
        )

        // Warm morning sun glow upper-right
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFBEB, alpha: 0.92), RGB(0xFEF08A, alpha: 0.42), RGB(0xFEF08A, alpha: 0.0)],
            center: CGPoint(x: 754, y: 606),
            radius: 170
        )

        // Soft drifting clouds
        drawSoftCloud(ctx, center: CGPoint(x: 248, y: 616), scale: 1.05, alpha: 0.72)
        drawSoftCloud(ctx, center: CGPoint(x: 610, y: 646), scale: 0.72, alpha: 0.56)

        // Layered fresh green hills
        let farHill = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(74, 420), (310, 505), (560, 445), (790, 518), (960, 468)]
        )
        fillPathGradient(ctx, path: farHill, top: 0xB7E879, bottom: 0x74C655, topY: 525, bottomY: 320)

        let midHill = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 442), (240, 468), (470, 382), (735, 456), (960, 404)]
        )
        fillPathGradient(ctx, path: midHill, top: 0x7FD657, bottom: 0x419C41, topY: 475, bottomY: 220)
        strokeHillRim(ctx, path: midHill, color: RGB(0xD9F99D, alpha: 0.52), width: 4)

        let foreHill = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 304), (310, 370), (512, 344), (748, 302), (960, 358)]
        )
        fillPathGradient(ctx, path: foreHill, top: 0x56B947, bottom: 0x1F6B36, topY: 380, bottomY: 148)
        strokeHillRim(ctx, path: foreHill, color: RGB(0xBEF264, alpha: 0.45), width: 3.5)

        // Subtle mound shadow beneath sprout base
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: 454, y: 326, width: 116, height: 28))
        ctx.setFillColor(RGB(0x0E3D1C, alpha: 0.34).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Budding hero sprout
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x0A3318, alpha: 0.28).cg)

        // Stem
        let stem = CGMutablePath()
        stem.move(to: CGPoint(x: 500, y: 334))
        stem.addQuadCurve(to: CGPoint(x: 506, y: 500), control: CGPoint(x: 492, y: 422))
        stem.addQuadCurve(to: CGPoint(x: 518, y: 500), control: CGPoint(x: 512, y: 507))
        stem.addQuadCurve(to: CGPoint(x: 524, y: 334), control: CGPoint(x: 516, y: 422))
        stem.closeSubpath()
        fillPathGradient(ctx, path: stem, top: 0xA3E635, bottom: 0x15803D, topY: 510, bottomY: 334)

        // Left leaf
        let leftLeaf = CGMutablePath()
        leftLeaf.move(to: CGPoint(x: 508, y: 462))
        leftLeaf.addCurve(to: CGPoint(x: 342, y: 544), control1: CGPoint(x: 444, y: 560), control2: CGPoint(x: 374, y: 576))
        leftLeaf.addCurve(to: CGPoint(x: 508, y: 462), control1: CGPoint(x: 368, y: 448), control2: CGPoint(x: 448, y: 432))
        leftLeaf.closeSubpath()
        fillPathGradient(ctx, path: leftLeaf, top: 0xD9F99D, bottom: 0x22C55E, topY: 570, bottomY: 430)

        // Right leaf (slightly higher and larger for organic balance)
        let rightLeaf = CGMutablePath()
        rightLeaf.move(to: CGPoint(x: 516, y: 486))
        rightLeaf.addCurve(to: CGPoint(x: 696, y: 590), control1: CGPoint(x: 580, y: 596), control2: CGPoint(x: 662, y: 616))
        rightLeaf.addCurve(to: CGPoint(x: 516, y: 486), control1: CGPoint(x: 664, y: 482), control2: CGPoint(x: 582, y: 454))
        rightLeaf.closeSubpath()
        fillPathGradient(ctx, path: rightLeaf, top: 0xECFCCB, bottom: 0x16A34A, topY: 610, bottomY: 455)

        // Central sprout bud tip
        let bud = CGMutablePath()
        bud.move(to: CGPoint(x: 512, y: 492))
        bud.addCurve(to: CGPoint(x: 512, y: 590), control1: CGPoint(x: 472, y: 526), control2: CGPoint(x: 486, y: 568))
        bud.addCurve(to: CGPoint(x: 512, y: 492), control1: CGPoint(x: 538, y: 568), control2: CGPoint(x: 552, y: 526))
        bud.closeSubpath()
        fillPathGradient(ctx, path: bud, top: 0xFEF08A, bottom: 0x65A30D, topY: 592, bottomY: 490)
        ctx.restoreGState()

        // Leaf center veins + sunlit rim strokes
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xF7FEE7, alpha: 0.72).cg)
        ctx.setLineWidth(4.0)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 500, y: 468))
        ctx.addQuadCurve(to: CGPoint(x: 374, y: 532), control: CGPoint(x: 432, y: 514))
        ctx.move(to: CGPoint(x: 522, y: 492))
        ctx.addQuadCurve(to: CGPoint(x: 664, y: 572), control: CGPoint(x: 598, y: 544))
        ctx.strokePath()
        ctx.restoreGState()

        // Drifting pink spring petals
        let petals: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (256, 488, 12, 0.45), (308, 594, 9, -0.35), (748, 498, 11, 0.62), (792, 422, 8.5, -0.4),
        ]
        for p in petals {
            ctx.saveGState()
            ctx.translateBy(x: p.0, y: p.1)
            ctx.rotate(by: p.3)
            ctx.addEllipse(in: CGRect(x: -p.2, y: -p.2 * 0.58, width: p.2 * 2, height: p.2 * 1.16))
            ctx.setFillColor(RGB(0xFCE7F3, alpha: 0.92).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        // Tiny foreground grass blades & dew shimmer
        drawGrassTufts(ctx, yBase: 260, count: 14, color: RGB(0xBEF264, alpha: 0.28), seed: seed)
    }

    // MARK: - 2. Summer (Golden Sun + Turquoise Sea Wave)

    private static func drawSummerScene(_ ctx: CGContext, bounds: CGRect, seed: UInt64) {
        // Warm golden horizon sky
        drawLinearGradient(
            ctx,
            colors: [RGB(0x0EA5E9), RGB(0x7DD3FC), RGB(0xFEF08A), RGB(0xFDE68A)],
            locations: [0.0, 0.50, 0.85, 1.0],
            start: CGPoint(x: 512, y: bounds.maxY),
            end: CGPoint(x: 512, y: 390)
        )

        let sunCenter = CGPoint(x: 512, y: 500)
        // Concentric warm sun halos
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFBEB, alpha: 0.95), RGB(0xFDE047, alpha: 0.55), RGB(0xFB923C, alpha: 0.0)],
            center: sunCenter,
            radius: 260
        )

        // Subtle crisp sunburst wedges
        ctx.saveGState()
        ctx.translateBy(x: sunCenter.x, y: sunCenter.y)
        for i in 0..<12 {
            let a = CGFloat(i) * (.pi * 2 / 12)
            ctx.saveGState()
            ctx.rotate(by: a)
            let ray = CGMutablePath()
            ray.move(to: CGPoint(x: 0, y: 0))
            ray.addLine(to: CGPoint(x: -18, y: 290))
            ray.addLine(to: CGPoint(x: 18, y: 290))
            ray.closeSubpath()
            ctx.addPath(ray)
            ctx.setFillColor(RGB(0xFEF9C3, alpha: 0.14).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.restoreGState()

        // Crisp golden sun disc
        let sunR: CGFloat = 108
        let sunRect = CGRect(x: sunCenter.x - sunR, y: sunCenter.y - sunR, width: sunR * 2, height: sunR * 2)
        ctx.saveGState()
        ctx.addEllipse(in: sunRect)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF), RGB(0xFDE047), RGB(0xF59E0B)],
            start: CGPoint(x: sunCenter.x, y: sunRect.maxY),
            end: CGPoint(x: sunCenter.x, y: sunRect.minY)
        )
        ctx.restoreGState()

        // Distant calm horizon sea band
        let seaTop: CGFloat = 450
        let seaRect = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: seaTop - folderBottom)
        ctx.saveGState()
        ctx.addRect(seaRect)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x22D3EE), RGB(0x06B6D4), RGB(0x0284C7)],
            start: CGPoint(x: 512, y: seaTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        ctx.restoreGState()

        // Shimmering sun reflection bars across horizon sea
        ctx.saveGState()
        let shimmerWidths: [(CGFloat, CGFloat, CGFloat)] = [
            (430, 178, 7), (410, 146, 8), (390, 198, 9), (366, 130, 10), (344, 166, 10),
        ]
        for row in shimmerWidths {
            let r = CGRect(x: 512 - row.1 / 2, y: row.0, width: row.1, height: row.2)
            ctx.addPath(CGPath(roundedRect: r, cornerWidth: row.2 / 2, cornerHeight: row.2 / 2, transform: nil))
            ctx.setFillColor(RGB(0xFEF9C3, alpha: 0.45).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()

        // Back turquoise rolling wave
        let waveBack = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 376), (255, 424), (490, 356), (728, 412), (960, 352)]
        )
        fillPathGradient(ctx, path: waveBack, top: 0x67E8F9, bottom: 0x0891B2, topY: 430, bottomY: 220)
        strokeHillRim(ctx, path: waveBack, color: RGB(0xECFEFF, alpha: 0.72), width: 7)

        // Hero curling summer wave sweeping across front
        let waveHero = CGMutablePath()
        waveHero.move(to: CGPoint(x: folderLeft - 10, y: folderBottom - 10))
        waveHero.addLine(to: CGPoint(x: folderLeft - 10, y: 288))
        waveHero.addCurve(to: CGPoint(x: 420, y: 368), control1: CGPoint(x: 190, y: 266), control2: CGPoint(x: 312, y: 382))
        waveHero.addCurve(to: CGPoint(x: 616, y: 298), control1: CGPoint(x: 500, y: 356), control2: CGPoint(x: 550, y: 274))
        waveHero.addCurve(to: CGPoint(x: folderRight + 10, y: 352), control1: CGPoint(x: 720, y: 332), control2: CGPoint(x: 840, y: 392))
        waveHero.addLine(to: CGPoint(x: folderRight + 10, y: folderBottom - 10))
        waveHero.closeSubpath()
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 6), blur: 18, color: RGB(0x0369A1, alpha: 0.28).cg)
        fillPathGradient(ctx, path: waveHero, top: 0x22D3EE, bottom: 0x0369A1, topY: 380, bottomY: 148)
        ctx.restoreGState()

        // Foam curl ribbon on hero wave
        let foam = CGMutablePath()
        foam.move(to: CGPoint(x: folderLeft - 6, y: 288))
        foam.addCurve(to: CGPoint(x: 420, y: 368), control1: CGPoint(x: 190, y: 266), control2: CGPoint(x: 312, y: 382))
        foam.addCurve(to: CGPoint(x: 616, y: 298), control1: CGPoint(x: 500, y: 356), control2: CGPoint(x: 550, y: 274))
        foam.addCurve(to: CGPoint(x: folderRight + 6, y: 352), control1: CGPoint(x: 720, y: 332), control2: CGPoint(x: 840, y: 392))
        ctx.saveGState()
        ctx.addPath(foam)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.90).cg)
        ctx.setLineWidth(14)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Foreground deep ocean swell
        let waveLow = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 214), (300, 266), (560, 198), (792, 250), (960, 206)]
        )
        fillPathGradient(ctx, path: waveLow, top: 0x0284C7, bottom: 0x074A7A, topY: 270, bottomY: 148)
        strokeHillRim(ctx, path: waveLow, color: RGB(0xE0F2FE, alpha: 0.56), width: 6)

        // Sparkling sea spray dots
        var s = seed &+ 53
        ctx.saveGState()
        for _ in 0..<18 {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let x = 150 + CGFloat((s >> 40) % 720)
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let y = 310 + CGFloat((s >> 40) % 100)
            let r = 2.5 + CGFloat((s >> 52) % 4)
            ctx.addEllipse(in: CGRect(x: x, y: y, width: r * 2, height: r * 2))
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.65).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()
    }

    // MARK: - 3. Autumn (Warm Amber Woods + Falling Maple Leaves)

    private static func drawAutumnScene(_ ctx: CGContext, bounds: CGRect, seed: UInt64) {
        // Golden amber autumn dusk sky
        drawLinearGradient(
            ctx,
            colors: [RGB(0xB45309), RGB(0xF59E0B), RGB(0xFDE68A)],
            locations: [0.0, 0.56, 1.0],
            start: CGPoint(x: 512, y: bounds.maxY),
            end: CGPoint(x: 512, y: 310)
        )

        // Warm glowing woodland clearing sun
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFBEB, alpha: 0.85), RGB(0xFBBF24, alpha: 0.36), RGB(0xD97706, alpha: 0.0)],
            center: CGPoint(x: 512, y: 540),
            radius: 290
        )

        // Distant layered golden-sienna woodland ridges
        let ridge1 = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 462), (240, 520), (490, 444), (750, 512), (960, 452)]
        )
        fillPathGradient(ctx, path: ridge1, top: 0xD97706, bottom: 0x9A3412, topY: 530, bottomY: 280)

        let ridge2 = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 344), (310, 412), (550, 326), (788, 392), (960, 332)]
        )
        fillPathGradient(ctx, path: ridge2, top: 0xB45309, bottom: 0x6A250C, topY: 420, bottomY: 160)

        // Framing vertical woodland tree trunks (left & right edges)
        let trunks: [(CGFloat, CGFloat, CGFloat, UInt32)] = [
            (118, 36, 720, 0x451A03),
            (184, 22, 620, 0x5C2408),
            (842, 24, 650, 0x5C2408),
            (902, 38, 720, 0x3F1804),
        ]
        for t in trunks {
            let rect = CGRect(x: t.0 - t.1 / 2, y: folderBottom - 10, width: t.1, height: t.2)
            ctx.saveGState()
            ctx.addRect(rect)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(t.3).blended(with: RGB(0xF59E0B), amount: 0.22), RGB(t.3)],
                start: CGPoint(x: t.0 < 512 ? rect.maxX : rect.minX, y: rect.midY),
                end: CGPoint(x: t.0 < 512 ? rect.minX : rect.maxX, y: rect.midY)
            )
            ctx.restoreGState()
        }

        // Foreground earthy woodland floor
        let ground = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 250), (340, 294), (660, 246), (960, 276)]
        )
        fillPathGradient(ctx, path: ground, top: 0x7C2D12, bottom: 0x3F1507, topY: 300, bottomY: 148)

        // Falling hero maple leaves
        drawMapleLeaf(ctx, center: CGPoint(x: 492, y: 468), size: 126, angle: -0.26, topHex: 0xFBBF24, bottomHex: 0xDC2626)
        drawMapleLeaf(ctx, center: CGPoint(x: 694, y: 544), size: 78, angle: 0.42, topHex: 0xFDE047, bottomHex: 0xEA580C)
        drawMapleLeaf(ctx, center: CGPoint(x: 312, y: 510), size: 68, angle: 0.58, topHex: 0xFB923C, bottomHex: 0xB91C1C)
        drawMapleLeaf(ctx, center: CGPoint(x: 656, y: 318), size: 58, angle: -0.52, topHex: 0xF59E0B, bottomHex: 0x991B1B)
        drawMapleLeaf(ctx, center: CGPoint(x: 334, y: 274), size: 50, angle: 0.24, topHex: 0xFBBF24, bottomHex: 0xC2410C)

        // Subtle warm floating amber motes
        var s = seed &+ 31
        ctx.saveGState()
        for _ in 0..<14 {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let x = 160 + CGFloat((s >> 40) % 700)
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let y = 240 + CGFloat((s >> 40) % 380)
            let r = 2.0 + CGFloat((s >> 52) % 4)
            ctx.addEllipse(in: CGRect(x: x, y: y, width: r * 2, height: r * 2))
            ctx.setFillColor(RGB(0xFEF3C7, alpha: 0.42).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()
    }

    // MARK: - 4. Winter (Glacier Blue + Crisp Crystalline Snowflake)

    private static func drawWinterScene(_ ctx: CGContext, bounds: CGRect, seed: UInt64) {
        // Luminous glacier blue sky gradient
        drawLinearGradient(
            ctx,
            colors: [RGB(0xDCEFFE), RGB(0x7DD3FC), RGB(0x2563EB), RGB(0x1E3A8A)],
            locations: [0.0, 0.36, 0.78, 1.0],
            start: CGPoint(x: 512, y: bounds.maxY),
            end: CGPoint(x: 512, y: bounds.minY)
        )

        // Crisp radial frost backlight behind snowflake
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.52), RGB(0xBAE6FD, alpha: 0.20), RGB(0x38BDF8, alpha: 0.0)],
            center: CGPoint(x: 512, y: 458),
            radius: 290
        )

        // Diagonal icy glass sheen across upper left
        ctx.saveGState()
        let sheen = CGMutablePath()
        sheen.move(to: CGPoint(x: folderLeft, y: folderFrontTop))
        sheen.addLine(to: CGPoint(x: 490, y: folderFrontTop))
        sheen.addLine(to: CGPoint(x: 210, y: folderBottom))
        sheen.addLine(to: CGPoint(x: folderLeft, y: folderBottom))
        sheen.closeSubpath()
        ctx.addPath(sheen)
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.09).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Rolling snowbanks at bottom
        let driftBack = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 248), (275, 294), (540, 232), (795, 286), (960, 242)]
        )
        fillPathGradient(ctx, path: driftBack, top: 0xE0F2FE, bottom: 0x93C5FD, topY: 298, bottomY: 148)

        let driftFore = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 206), (340, 248), (660, 194), (960, 224)]
        )
        fillPathGradient(ctx, path: driftFore, top: 0xFFFFFF, bottom: 0xCBE5FC, topY: 252, bottomY: 148)

        // Hero crystalline 6-fold snowflake
        drawSnowflake(ctx, center: CGPoint(x: 512, y: 468), radius: 162, lineWidth: 18, color: 0xFFFFFF, shadowAlpha: 0.28)
        drawSnowflake(ctx, center: CGPoint(x: 240, y: 548), radius: 42, lineWidth: 5.5, color: 0xF0F9FF, shadowAlpha: 0.14)
        drawSnowflake(ctx, center: CGPoint(x: 786, y: 510), radius: 52, lineWidth: 6.5, color: 0xF0F9FF, shadowAlpha: 0.16)

        // Gentle falling snow dots
        var s = seed &+ 83
        ctx.saveGState()
        for _ in 0..<28 {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let x = 104 + CGFloat((s >> 40) % 816)
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let y = 220 + CGFloat((s >> 40) % 470)
            let r = 2.5 + CGFloat((s >> 52) % 6)
            let a = 0.35 + CGFloat((s >> 48) % 50) / 100.0
            ctx.addEllipse(in: CGRect(x: x, y: y, width: r * 2, height: r * 2))
            ctx.setFillColor(RGB(0xFFFFFF, alpha: a).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()
    }

    // MARK: - 5. Pine Forest (Misty Layered Evergreen Ridges)

    private static func drawForestScene(_ ctx: CGContext, bounds: CGRect, seed: UInt64) {
        // Misty alpine dawn sky
        drawLinearGradient(
            ctx,
            colors: [RGB(0x3D6E6B), RGB(0x88B8AE), RGB(0xDCEBE4)],
            locations: [0.0, 0.54, 1.0],
            start: CGPoint(x: 512, y: bounds.maxY),
            end: CGPoint(x: 512, y: 390)
        )

        // Soft diffused pale sun through morning fog
        drawRadialGradient(
            ctx,
            colors: [RGB(0xF0FDF4, alpha: 0.78), RGB(0xCCFBF1, alpha: 0.25), RGB(0xCCFBF1, alpha: 0.0)],
            center: CGPoint(x: 686, y: 602),
            radius: 170
        )

        // 4 misty layered mountain & evergreen ridge bands
        let layers: [(baseY: CGFloat, peakAmp: CGFloat, topHex: UInt32, bottomHex: UInt32, treeCount: Int, treeH: CGFloat, mistAlpha: CGFloat, seedOff: UInt64)] = [
            (498, 62, 0x52827A, 0x355D58, 13, 54, 0.36, 11),
            (412, 46, 0x356159, 0x21443E, 14, 70, 0.28, 29),
            (322, 34, 0x204740, 0x112C28, 12, 86, 0.20, 47),
            (226, 24, 0x112E29, 0x071715, 9, 102, 0.0, 71),
        ]

        for layer in layers {
            // Mountain ridge base
            let pts: [(CGFloat, CGFloat)] = [
                (64, layer.baseY + (layer.seedOff % 2 == 0 ? 18 : -8)),
                (275, layer.baseY + layer.peakAmp),
                (520, layer.baseY - layer.peakAmp * 0.45),
                (765, layer.baseY + layer.peakAmp * 0.72),
                (960, layer.baseY + 6),
            ]
            let ridge = makeWavePath(left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10, points: pts)
            fillPathGradient(ctx, path: ridge, top: layer.topHex, bottom: layer.bottomHex, topY: layer.baseY + layer.peakAmp + 20, bottomY: folderBottom)

            // Crisp layered evergreen trees marching across ridge crest
            var s = seed &+ layer.seedOff &* 131
            let span = (folderRight - folderLeft) + 40
            for i in 0..<layer.treeCount {
                s = s &* 6364136223846793005 &+ 1442695040888963407
                let frac = (CGFloat(i) + 0.35 + CGFloat((s >> 44) % 30) / 100.0) / CGFloat(layer.treeCount)
                let x = (folderLeft - 20) + frac * span
                let y = ridgeApproxY(x: x, pts: pts) - 6
                let h = layer.treeH * (0.76 + CGFloat((s >> 50) % 44) / 100.0)
                let w = h * 0.48
                drawPineTree(ctx, base: CGPoint(x: x, y: y), height: h, width: w, color: layer.topHex)
            }

            // Translucent mist band over lower ridge edge
            if layer.mistAlpha > 0 {
                ctx.saveGState()
                let mistRect = CGRect(x: folderLeft, y: layer.baseY - 120, width: folderRight - folderLeft, height: 140)
                ctx.addRect(mistRect)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xE6F4EF, alpha: 0.0), RGB(0xE6F4EF, alpha: layer.mistAlpha), RGB(0xE6F4EF, alpha: 0.0)],
                    locations: [0.0, 0.55, 1.0],
                    start: CGPoint(x: 512, y: mistRect.maxY),
                    end: CGPoint(x: 512, y: mistRect.minY)
                )
                ctx.restoreGState()
            }
        }
    }

    // MARK: - 6. Sand Dunes (Warm Sculpted Ochre Dunes)

    private static func drawDesertScene(_ ctx: CGContext, bounds: CGRect, seed: UInt64) {
        // Warm golden desert sky
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFB923C), RGB(0xFDBA74), RGB(0xFEF08A)],
            locations: [0.0, 0.55, 1.0],
            start: CGPoint(x: 512, y: bounds.maxY),
            end: CGPoint(x: 512, y: 400)
        )

        // Low desert sun
        let sunCenter = CGPoint(x: 696, y: 584)
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFBEB, alpha: 0.96), RGB(0xFDE047, alpha: 0.46), RGB(0xFB923C, alpha: 0.0)],
            center: sunCenter,
            radius: 170
        )
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: sunCenter.x - 64, y: sunCenter.y - 64, width: 128, height: 128))
        ctx.setFillColor(RGB(0xFEF9C3, alpha: 0.96).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // 4 sculpted sunlit/shadowed sand dunes with razor-sharp S-curve ridges
        drawSculptedDune(
            ctx,
            crestPoints: [(64, 496), (296, 536), (528, 468), (776, 512), (960, 466)],
            splitX: 300,
            litTop: 0xFCD34D, litBottom: 0xEA8A2B,
            shadeTop: 0xD97728, shadeBottom: 0x9C3D12
        )
        drawSculptedDune(
            ctx,
            crestPoints: [(64, 404), (254, 462), (484, 422), (710, 474), (960, 396)],
            splitX: 706,
            litTop: 0xFDE047, litBottom: 0xD97706,
            shadeTop: 0xC25216, shadeBottom: 0x7C2D12
        )
        drawSculptedDune(
            ctx,
            crestPoints: [(64, 344), (318, 412), (566, 304), (812, 348), (960, 294)],
            splitX: 320,
            litTop: 0xF59E0B, litBottom: 0xC25216,
            shadeTop: 0x9A3412, shadeBottom: 0x5E1F09
        )
        drawSculptedDune(
            ctx,
            crestPoints: [(64, 212), (344, 270), (632, 314), (836, 250), (960, 224)],
            splitX: 628,
            litTop: 0xFBBF24, litBottom: 0xB45309,
            shadeTop: 0x8A2F0F, shadeBottom: 0x4A1806
        )

        // Subtle curved wind-ripple lines in foreground ochre
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xFDE68A, alpha: 0.16).cg)
        ctx.setLineWidth(2.0)
        for i in 0..<5 {
            let yOff = CGFloat(i) * 18
            ctx.move(to: CGPoint(x: 90, y: 185 + yOff * 0.6))
            ctx.addQuadCurve(to: CGPoint(x: 560, y: 205 + yOff), control: CGPoint(x: 320, y: 230 + yOff * 0.8))
        }
        ctx.strokePath()
        ctx.restoreGState()
        _ = seed
    }

    // MARK: - 7. Monsoon (Deep Jade Canopy + Soft Rain Lines)

    private static func drawRainforestScene(_ ctx: CGContext, bounds: CGRect, seed: UInt64) {
        // Humid misty emerald-jade atmosphere
        drawLinearGradient(
            ctx,
            colors: [RGB(0x134E41), RGB(0x0E3D33), RGB(0x05201A)],
            start: CGPoint(x: 512, y: bounds.maxY),
            end: CGPoint(x: 512, y: bounds.minY)
        )

        // Soft diffused canopy light shafts slanting from upper-left
        ctx.saveGState()
        for idx in 0..<3 {
            let startX: CGFloat = 170 + CGFloat(idx) * 180
            let beam = CGMutablePath()
            beam.move(to: CGPoint(x: startX, y: bounds.maxY + 10))
            beam.addLine(to: CGPoint(x: startX + 115, y: bounds.maxY + 10))
            beam.addLine(to: CGPoint(x: startX + 260, y: bounds.minY - 10))
            beam.addLine(to: CGPoint(x: startX + 110, y: bounds.minY - 10))
            beam.closeSubpath()
            ctx.addPath(beam)
            ctx.setFillColor(RGB(0xA7F3D0, alpha: idx == 1 ? 0.09 : 0.055).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()

        // Background jade canopy hills
        let backCanopy = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 520), (290, 588), (540, 492), (780, 566), (960, 502)]
        )
        fillPathGradient(ctx, path: backCanopy, top: 0x0E5A47, bottom: 0x052920, topY: 595, bottomY: 200)

        // Framing oversized tropical leaves (left & right clusters)
        drawTropicalLeaf(ctx, origin: CGPoint(x: 92, y: 196), angle: 0.56, length: 370, width: 148, topHex: 0x10B981, bottomHex: 0x065F46)
        drawTropicalLeaf(ctx, origin: CGPoint(x: 938, y: 204), angle: -0.62, length: 390, width: 156, topHex: 0x059669, bottomHex: 0x064E3B)
        drawTropicalLeaf(ctx, origin: CGPoint(x: 150, y: 690), angle: 2.38, length: 300, width: 120, topHex: 0x34D399, bottomHex: 0x047857)
        drawTropicalLeaf(ctx, origin: CGPoint(x: 874, y: 700), angle: -2.42, length: 290, width: 118, topHex: 0x10B981, bottomHex: 0x064E3B)
        drawTropicalLeaf(ctx, origin: CGPoint(x: 340, y: 148), angle: 0.20, length: 280, width: 112, topHex: 0x047857, bottomHex: 0x032B21)
        drawTropicalLeaf(ctx, origin: CGPoint(x: 690, y: 148), angle: -0.22, length: 290, width: 118, topHex: 0x059669, bottomHex: 0x042F24)

        // Soft monsoon diagonal rain streaks
        var s = seed &+ 197
        ctx.saveGState()
        ctx.setLineCap(.round)
        for _ in 0..<42 {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let x = 90 + CGFloat((s >> 40) % 860)
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let y = 160 + CGFloat((s >> 40) % 540)
            let len = 46 + CGFloat((s >> 48) % 96)
            let alpha = 0.14 + CGFloat((s >> 52) % 34) / 100.0
            let w: CGFloat = 1.6 + CGFloat((s >> 56) % 2) * 0.9
            ctx.setStrokeColor(RGB(0xD1FAE5, alpha: alpha).cg)
            ctx.setLineWidth(w)
            ctx.move(to: CGPoint(x: x, y: y))
            ctx.addLine(to: CGPoint(x: x - len * 0.28, y: y - len))
            ctx.strokePath()
        }
        ctx.restoreGState()

        // Three crisp glossy hanging raindrops for focal polish
        drawRaindrop(ctx, tip: CGPoint(x: 422, y: 516), size: 32)
        drawRaindrop(ctx, tip: CGPoint(x: 590, y: 428), size: 40)
        drawRaindrop(ctx, tip: CGPoint(x: 492, y: 316), size: 26)
    }

    // MARK: - 8. Glacier (Crisp Icy Strata + Polar Light)

    private static func drawArcticScene(_ ctx: CGContext, bounds: CGRect, seed: UInt64) {
        // Polar twilight sky
        drawLinearGradient(
            ctx,
            colors: [RGB(0x0B2545), RGB(0x134E6F), RGB(0x38BDF8), RGB(0xBAE6FD)],
            locations: [0.0, 0.42, 0.78, 1.0],
            start: CGPoint(x: 512, y: bounds.maxY),
            end: CGPoint(x: 512, y: 310)
        )

        // Glowing polar aurora borealis ribbons
        drawAuroraRibbon(ctx, yBase: 540, amp: 52, height: 150, colorA: 0x34D399, colorB: 0x22D3EE, alpha: 0.56)
        drawAuroraRibbon(ctx, yBase: 590, amp: -38, height: 120, colorA: 0x67E8F9, colorB: 0x818CF8, alpha: 0.42)

        // Tiny crisp polar stars above aurora
        var s = seed &+ 313
        ctx.saveGState()
        for _ in 0..<22 {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let x = 110 + CGFloat((s >> 40) % 800)
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let y = 510 + CGFloat((s >> 40) % 190)
            let r = 1.6 + CGFloat((s >> 52) % 3)
            ctx.addEllipse(in: CGRect(x: x, y: y, width: r * 2, height: r * 2))
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.72).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()

        // Far angular glacier peaks (lit left / cool aqua right)
        drawFacet(ctx, pts: [(64, 300), (272, 466), (344, 300)], topHex: 0xF0F9FF, bottomHex: 0xBAE6FD)
        drawFacet(ctx, pts: [(272, 466), (446, 300), (344, 300)], topHex: 0x7DD3FC, bottomHex: 0x0284C7)

        drawFacet(ctx, pts: [(378, 300), (586, 514), (620, 300)], topHex: 0xFFFFFF, bottomHex: 0xBAE6FD)
        drawFacet(ctx, pts: [(586, 514), (796, 300), (620, 300)], topHex: 0x38BDF8, bottomHex: 0x0369A1)

        drawFacet(ctx, pts: [(668, 300), (838, 434), (866, 300)], topHex: 0xE0F2FE, bottomHex: 0x7DD3FC)
        drawFacet(ctx, pts: [(838, 434), (960, 300), (866, 300)], topHex: 0x0EA5E9, bottomHex: 0x0C4A6E)

        // Foreground icy polar water basin
        let waterRect = CGRect(x: folderLeft - 4, y: folderBottom - 4, width: folderRight - folderLeft + 8, height: 162)
        ctx.saveGState()
        ctx.addRect(waterRect)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x0284C7), RGB(0x0C4A6E), RGB(0x062338)],
            start: CGPoint(x: 512, y: waterRect.maxY),
            end: CGPoint(x: 512, y: waterRect.minY)
        )
        // Soft mirrored aurora shimmer in water
        drawLinearGradient(
            ctx,
            colors: [RGB(0x67E8F9, alpha: 0.28), RGB(0x34D399, alpha: 0.14), RGB(0x062338, alpha: 0.0)],
            start: CGPoint(x: 512, y: waterRect.maxY),
            end: CGPoint(x: 512, y: waterRect.minY)
        )
        ctx.restoreGState()

        // Crisp angular glacial ice strata slab across bottom-left & bottom-right
        drawFacet(ctx, pts: [(64, 210), (242, 290), (410, 232), (350, 148), (64, 148)], topHex: 0xFFFFFF, bottomHex: 0xBAE6FD)
        drawFacet(ctx, pts: [(242, 290), (410, 232), (484, 148), (350, 148)], topHex: 0x38BDF8, bottomHex: 0x0369A1)

        drawFacet(ctx, pts: [(588, 148), (748, 258), (960, 230), (960, 148)], topHex: 0xE0F2FE, bottomHex: 0x38BDF8)
        drawFacet(ctx, pts: [(748, 258), (856, 210), (776, 148), (588, 148)], topHex: 0x0EA5E9, bottomHex: 0x0C4A6E)

        // Crisp thin white waterline highlights
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xE0F2FE, alpha: 0.52).cg)
        ctx.setLineWidth(3.0)
        ctx.move(to: CGPoint(x: 74, y: 304))
        ctx.addLine(to: CGPoint(x: 950, y: 304))
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 9. Red Canyon (Layered Terracotta Mesa Strata)

    private static func drawCanyonScene(_ ctx: CGContext, bounds: CGRect, seed: UInt64) {
        // Warm terracotta sunset sky
        drawLinearGradient(
            ctx,
            colors: [RGB(0xDC4C3E), RGB(0xF97316), RGB(0xFDE0B6)],
            locations: [0.0, 0.56, 1.0],
            start: CGPoint(x: 512, y: bounds.maxY),
            end: CGPoint(x: 512, y: 400)
        )

        // Pale desert sun low above mesa gap
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFBEB, alpha: 0.9), RGB(0xFDBA74, alpha: 0.35), RGB(0xF97316, alpha: 0.0)],
            center: CGPoint(x: 512, y: 518),
            radius: 170
        )
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: 454, y: 460, width: 116, height: 116))
        ctx.setFillColor(RGB(0xFEF3C7, alpha: 0.92).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Far flat-topped mesa butte silhouette
        let farMesa = makePolygonPath([
            (64, 148), (64, 412), (218, 412), (254, 488), (398, 488), (434, 412),
            (612, 412), (646, 514), (776, 514), (824, 424), (960, 424), (960, 148),
        ])
        fillMesaWithStrata(ctx, path: farMesa, baseTop: 0xE07A4F, baseBottom: 0xA63F24, bandHex: 0xF59E70, bandAlpha: 0.24, bandStep: 28, topY: 520, bottomY: 340)

        // Mid-distance canyon terrace walls
        let midMesa = makePolygonPath([
            (64, 148), (64, 486), (176, 486), (228, 378), (382, 344), (506, 314),
            (618, 360), (754, 382), (836, 468), (960, 468), (960, 148),
        ])
        fillMesaWithStrata(ctx, path: midMesa, baseTop: 0xC85A32, baseBottom: 0x7F2B1A, bandHex: 0xEB9466, bandAlpha: 0.20, bandStep: 24, topY: 490, bottomY: 220)

        // Winding turquoise canyon river glint along canyon floor
        let river = CGMutablePath()
        river.move(to: CGPoint(x: 492, y: 320))
        river.addCurve(to: CGPoint(x: 452, y: 148), control1: CGPoint(x: 548, y: 266), control2: CGPoint(x: 422, y: 214))
        river.addLine(to: CGPoint(x: 572, y: 148))
        river.addCurve(to: CGPoint(x: 520, y: 320), control1: CGPoint(x: 516, y: 210), control2: CGPoint(x: 562, y: 274))
        river.closeSubpath()
        fillPathGradient(ctx, path: river, top: 0x67E8F9, bottom: 0x0E7490, topY: 320, bottomY: 148)

        // Foreground left & right steep terracotta cliffs framing the river
        let leftCliff = makePolygonPath([
            (64, 148), (64, 434), (168, 408), (274, 326), (344, 294), (424, 148),
        ])
        fillMesaWithStrata(ctx, path: leftCliff, baseTop: 0xA63F24, baseBottom: 0x4E190F, bandHex: 0xE07A4F, bandAlpha: 0.22, bandStep: 22, topY: 438, bottomY: 148)

        let rightCliff = makePolygonPath([
            (960, 148), (960, 412), (836, 390), (722, 314), (636, 286), (590, 148),
        ])
        fillMesaWithStrata(ctx, path: rightCliff, baseTop: 0x99351E, baseBottom: 0x45160D, bandHex: 0xD96B42, bandAlpha: 0.20, bandStep: 22, topY: 416, bottomY: 148)
        _ = seed
    }

    // MARK: - 10. Meadow (Calm Sage Grass + Wildflowers)

    private static func drawMeadowScene(_ ctx: CGContext, bounds: CGRect, seed: UInt64) {
        // Serene pale morning meadow sky
        drawLinearGradient(
            ctx,
            colors: [RGB(0xD8EAD2), RGB(0xEFF6E9), RGB(0xFAFBEF)],
            locations: [0.0, 0.58, 1.0],
            start: CGPoint(x: 512, y: bounds.maxY),
            end: CGPoint(x: 512, y: 400)
        )

        // Gentle sunlit haze upper left
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFBEB, alpha: 0.72), RGB(0xFFFFFF, alpha: 0.0)],
            center: CGPoint(x: 248, y: 610),
            radius: 260
        )
        drawSoftCloud(ctx, center: CGPoint(x: 706, y: 618), scale: 0.86, alpha: 0.58)

        // 3 calm rounded sage hills
        let hill1 = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 468), (288, 520), (548, 458), (796, 514), (960, 462)]
        )
        fillPathGradient(ctx, path: hill1, top: 0xC6DDA8, bottom: 0x9BBF86, topY: 525, bottomY: 320)

        let hill2 = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 408), (274, 434), (542, 368), (790, 428), (960, 384)]
        )
        fillPathGradient(ctx, path: hill2, top: 0x96BB7C, bottom: 0x679056, topY: 440, bottomY: 220)
        strokeHillRim(ctx, path: hill2, color: RGB(0xE4F2D0, alpha: 0.44), width: 3.0)

        let hill3 = makeWavePath(
            left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10,
            points: [(64, 304), (324, 356), (620, 294), (960, 336)]
        )
        fillPathGradient(ctx, path: hill3, top: 0x739C5D, bottom: 0x45693B, topY: 360, bottomY: 148)
        strokeHillRim(ctx, path: hill3, color: RGB(0xD3E8BE, alpha: 0.36), width: 3.0)

        // Delicate foreground grass blades
        drawGrassTufts(ctx, yBase: 190, count: 24, color: RGB(0xDCEEC8, alpha: 0.30), seed: seed)

        // Balanced wildflower cluster (daisies, lavender, buttercups, coral poppies)
        let flowers: [(x: CGFloat, y: CGFloat, stemH: CGFloat, radius: CGFloat, petalHex: UInt32, centerHex: UInt32, petals: Int)] = [
            (224, 334, 88, 22, 0xFFFFFF, 0xFBBF24, 8),
            (318, 396, 118, 26, 0xC4B5FD, 0xFEF08A, 7),
            (410, 316, 76, 19, 0xFEF08A, 0xEA580C, 6),
            (516, 404, 132, 30, 0xFFFFFF, 0xF59E0B, 9),
            (624, 344, 92, 23, 0xFCA5A5, 0xFEF08A, 6),
            (712, 394, 112, 24, 0xDDD6FE, 0xFBBF24, 7),
            (802, 318, 82, 20, 0xFFFFFF, 0xFBBF24, 8),
            (462, 250, 62, 16, 0xFDE047, 0xD97706, 6),
            (660, 248, 58, 15, 0xFFFFFF, 0xF59E0B, 8),
        ]

        // Draw stems first
        ctx.saveGState()
        ctx.setLineCap(.round)
        for (idx, f) in flowers.enumerated() {
            let curveDir: CGFloat = idx % 2 == 0 ? -14 : 14
            ctx.setStrokeColor(RGB(0x2F5228, alpha: 0.85).cg)
            ctx.setLineWidth(5.5)
            ctx.move(to: CGPoint(x: f.x + curveDir * 0.4, y: f.y - f.stemH))
            ctx.addQuadCurve(to: CGPoint(x: f.x, y: f.y), control: CGPoint(x: f.x + curveDir, y: f.y - f.stemH * 0.5))
            ctx.strokePath()
        }
        ctx.restoreGState()

        // Draw crisp blossom heads
        for f in flowers {
            drawWildflower(ctx, center: CGPoint(x: f.x, y: f.y), radius: f.radius, petalHex: f.petalHex, centerHex: f.centerHex, petals: f.petals)
        }
    }

    // MARK: - Geometric Landscape Helpers

    private static func makeWavePath(left: CGFloat, right: CGFloat, bottom: CGFloat, points: [(CGFloat, CGFloat)]) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: left, y: bottom))
        guard let first = points.first else {
            p.closeSubpath()
            return p
        }
        p.addLine(to: CGPoint(x: first.0, y: first.1))
        for i in 1..<points.count {
            let prev = points[i - 1]
            let curr = points[i]
            let midX = (prev.0 + curr.0) / 2
            p.addCurve(to: CGPoint(x: curr.0, y: curr.1), control1: CGPoint(x: midX, y: prev.1), control2: CGPoint(x: midX, y: curr.1))
        }
        p.addLine(to: CGPoint(x: right, y: bottom))
        p.closeSubpath()
        return p
    }

    private static func ridgeApproxY(x: CGFloat, pts: [(CGFloat, CGFloat)]) -> CGFloat {
        for i in 1..<pts.count {
            let a = pts[i - 1]
            let b = pts[i]
            if x >= a.0 && x <= b.0 {
                let t = (x - a.0) / max(1, b.0 - a.0)
                let s = t * t * (3 - 2 * t)
                return a.1 + (b.1 - a.1) * s
            }
        }
        return pts.last?.1 ?? 300
    }

    private static func fillPathGradient(_ ctx: CGContext, path: CGPath, top: UInt32, bottom: UInt32, topY: CGFloat, bottomY: CGFloat) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(top), RGB(bottom)],
            start: CGPoint(x: 512, y: topY),
            end: CGPoint(x: 512, y: bottomY)
        )
        ctx.restoreGState()
    }

    private static func strokeHillRim(_ ctx: CGContext, path: CGPath, color: RGB, width: CGFloat) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        ctx.addPath(path)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(width * 2)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawSoftCloud(_ ctx: CGContext, center: CGPoint, scale: CGFloat, alpha: CGFloat) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.scaleBy(x: scale, y: scale)
        ctx.setFillColor(RGB(0xFFFFFF, alpha: alpha).cg)
        ctx.addEllipse(in: CGRect(x: -72, y: -18, width: 144, height: 40))
        ctx.addEllipse(in: CGRect(x: -44, y: -4, width: 66, height: 52))
        ctx.addEllipse(in: CGRect(x: 2, y: -6, width: 58, height: 44))
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawGrassTufts(_ ctx: CGContext, yBase: CGFloat, count: Int, color: RGB, seed: UInt64) {
        var s = seed &+ 521
        ctx.saveGState()
        ctx.setStrokeColor(color.cg)
        ctx.setLineCap(.round)
        ctx.setLineWidth(4.0)
        for _ in 0..<count {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let x = 110 + CGFloat((s >> 40) % 800)
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let y = yBase + CGFloat((s >> 40) % 100)
            let h = 24 + CGFloat((s >> 52) % 30)
            let lean = CGFloat(Int((s >> 44) % 21) - 10)
            ctx.move(to: CGPoint(x: x, y: y))
            ctx.addQuadCurve(to: CGPoint(x: x + lean, y: y + h), control: CGPoint(x: x, y: y + h * 0.55))
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawMapleLeaf(
        _ ctx: CGContext,
        center: CGPoint,
        size: CGFloat,
        angle: CGFloat,
        topHex: UInt32,
        bottomHex: UInt32
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: angle)
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x2E0D02, alpha: 0.34).cg)

        let p = CGMutablePath()
        let s = size
        p.move(to: CGPoint(x: 0, y: -s * 0.56))
        p.addLine(to: CGPoint(x: -s * 0.06, y: -s * 0.28))
        p.addLine(to: CGPoint(x: -s * 0.52, y: -s * 0.34))
        p.addLine(to: CGPoint(x: -s * 0.42, y: -s * 0.14))
        p.addLine(to: CGPoint(x: -s * 0.80, y: s * 0.06))
        p.addLine(to: CGPoint(x: -s * 0.62, y: s * 0.16))
        p.addLine(to: CGPoint(x: -s * 0.68, y: s * 0.32))
        p.addLine(to: CGPoint(x: -s * 0.34, y: s * 0.28))
        p.addLine(to: CGPoint(x: -s * 0.26, y: s * 0.58))
        p.addLine(to: CGPoint(x: -s * 0.14, y: s * 0.52))
        p.addLine(to: CGPoint(x: 0, y: s * 0.86))
        p.addLine(to: CGPoint(x: s * 0.14, y: s * 0.52))
        p.addLine(to: CGPoint(x: s * 0.26, y: s * 0.58))
        p.addLine(to: CGPoint(x: s * 0.34, y: s * 0.28))
        p.addLine(to: CGPoint(x: s * 0.68, y: s * 0.32))
        p.addLine(to: CGPoint(x: s * 0.62, y: s * 0.16))
        p.addLine(to: CGPoint(x: s * 0.80, y: s * 0.06))
        p.addLine(to: CGPoint(x: s * 0.42, y: -s * 0.14))
        p.addLine(to: CGPoint(x: s * 0.52, y: -s * 0.34))
        p.addLine(to: CGPoint(x: s * 0.06, y: -s * 0.28))
        p.closeSubpath()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.setFillColor(RGB(topHex).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(topHex), RGB(bottomHex)],
            start: CGPoint(x: 0, y: s * 0.86),
            end: CGPoint(x: 0, y: -s * 0.56)
        )
        ctx.restoreGState()

        // Delicate golden midrib veins
        ctx.setStrokeColor(RGB(0xFEF3C7, alpha: 0.48).cg)
        ctx.setLineWidth(max(2.0, s * 0.032))
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 0, y: -s * 0.64))
        ctx.addLine(to: CGPoint(x: 0, y: s * 0.66))
        ctx.move(to: CGPoint(x: 0, y: -s * 0.12))
        ctx.addLine(to: CGPoint(x: -s * 0.48, y: s * 0.18))
        ctx.move(to: CGPoint(x: 0, y: -s * 0.12))
        ctx.addLine(to: CGPoint(x: s * 0.48, y: s * 0.18))
        ctx.strokePath()

        ctx.restoreGState()
    }

    private static func drawSnowflake(
        _ ctx: CGContext,
        center: CGPoint,
        radius: CGFloat,
        lineWidth: CGFloat,
        color: UInt32,
        shadowAlpha: CGFloat
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 18, color: RGB(0x0C4A6E, alpha: shadowAlpha).cg)
        ctx.setStrokeColor(RGB(color, alpha: 0.96).cg)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        for i in 0..<6 {
            ctx.saveGState()
            ctx.rotate(by: CGFloat(i) * (.pi / 3))

            // Primary crystalline arm
            ctx.setLineWidth(lineWidth)
            ctx.move(to: CGPoint(x: 0, y: 0))
            ctx.addLine(to: CGPoint(x: 0, y: radius))
            ctx.strokePath()

            // Outer chevron branches
            let b1Y = radius * 0.68
            let b1L = radius * 0.28
            ctx.setLineWidth(lineWidth * 0.72)
            ctx.move(to: CGPoint(x: -b1L * 0.78, y: b1Y + b1L * 0.65))
            ctx.addLine(to: CGPoint(x: 0, y: b1Y))
            ctx.addLine(to: CGPoint(x: b1L * 0.78, y: b1Y + b1L * 0.65))
            ctx.strokePath()

            // Inner wider chevron branches
            let b2Y = radius * 0.40
            let b2L = radius * 0.34
            ctx.setLineWidth(lineWidth * 0.66)
            ctx.move(to: CGPoint(x: -b2L * 0.80, y: b2Y + b2L * 0.62))
            ctx.addLine(to: CGPoint(x: 0, y: b2Y))
            ctx.addLine(to: CGPoint(x: b2L * 0.80, y: b2Y + b2L * 0.62))
            ctx.strokePath()

            ctx.restoreGState()
        }

        // Crisp inner hexagonal ring
        let hex = CGMutablePath()
        let hr = radius * 0.23
        for i in 0..<6 {
            let a = CGFloat(i) * (.pi / 3) + (.pi / 6)
            let pt = CGPoint(x: cos(a) * hr, y: sin(a) * hr)
            if i == 0 { hex.move(to: pt) } else { hex.addLine(to: pt) }
        }
        hex.closeSubpath()
        ctx.addPath(hex)
        ctx.setLineWidth(lineWidth * 0.56)
        ctx.strokePath()

        ctx.addEllipse(in: CGRect(x: -lineWidth * 0.65, y: -lineWidth * 0.65, width: lineWidth * 1.3, height: lineWidth * 1.3))
        ctx.setFillColor(RGB(color).cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawPineTree(_ ctx: CGContext, base: CGPoint, height: CGFloat, width: CGFloat, color: UInt32) {
        ctx.saveGState()
        ctx.setFillColor(RGB(color).cg)
        for tier in 0..<3 {
            let t = CGFloat(tier)
            let yBot = base.y + height * (0.04 + t * 0.26)
            let yTop = base.y + height * (0.50 + t * 0.25)
            let halfW = width * (0.52 - t * 0.13)
            let tri = CGMutablePath()
            tri.move(to: CGPoint(x: base.x, y: yTop))
            tri.addLine(to: CGPoint(x: base.x - halfW, y: yBot))
            tri.addLine(to: CGPoint(x: base.x + halfW, y: yBot))
            tri.closeSubpath()
            ctx.addPath(tri)
        }
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawSculptedDune(
        _ ctx: CGContext,
        crestPoints: [(CGFloat, CGFloat)],
        splitX: CGFloat,
        litTop: UInt32,
        litBottom: UInt32,
        shadeTop: UInt32,
        shadeBottom: UInt32
    ) {
        let dunePath = makeWavePath(left: folderLeft - 10, right: folderRight + 10, bottom: folderBottom - 10, points: crestPoints)
        ctx.saveGState()
        ctx.addPath(dunePath)
        ctx.clip()

        // Sunlit left face
        drawLinearGradient(
            ctx,
            colors: [RGB(litTop), RGB(litBottom)],
            start: CGPoint(x: splitX - 180, y: 540),
            end: CGPoint(x: splitX, y: 180)
        )

        // Sharp curved shadow face sweeping from ridge split down-right
        let shade = CGMutablePath()
        let splitY = ridgeApproxY(x: splitX, pts: crestPoints)
        shade.move(to: CGPoint(x: splitX, y: splitY + 4))
        shade.addCurve(
            to: CGPoint(x: folderRight + 20, y: folderBottom - 10),
            control1: CGPoint(x: splitX + 120, y: splitY - 90),
            control2: CGPoint(x: splitX + 180, y: folderBottom + 40)
        )
        shade.addLine(to: CGPoint(x: folderRight + 20, y: 600))
        shade.addLine(to: CGPoint(x: splitX, y: 600))
        shade.closeSubpath()
        ctx.saveGState()
        ctx.addPath(shade)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(shadeTop), RGB(shadeBottom)],
            start: CGPoint(x: splitX + 30, y: splitY),
            end: CGPoint(x: folderRight, y: folderBottom)
        )
        ctx.restoreGState()

        ctx.restoreGState()

        // Subtle sunlit crest highlight line
        strokeHillRim(ctx, path: dunePath, color: RGB(0xFEF3C7, alpha: 0.42), width: 2.5)
    }

    private static func drawTropicalLeaf(
        _ ctx: CGContext,
        origin: CGPoint,
        angle: CGFloat,
        length: CGFloat,
        width: CGFloat,
        topHex: UInt32,
        bottomHex: UInt32
    ) {
        ctx.saveGState()
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.rotate(by: angle)
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x021A14, alpha: 0.42).cg)

        let p = CGMutablePath()
        p.move(to: .zero)
        p.addCurve(
            to: CGPoint(x: 0, y: length),
            control1: CGPoint(x: -width * 0.85, y: length * 0.30),
            control2: CGPoint(x: -width * 0.56, y: length * 0.78)
        )
        p.addCurve(
            to: .zero,
            control1: CGPoint(x: width * 0.56, y: length * 0.78),
            control2: CGPoint(x: width * 0.85, y: length * 0.30)
        )
        p.closeSubpath()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(topHex), RGB(bottomHex)],
            start: CGPoint(x: 0, y: length),
            end: CGPoint(x: 0, y: 0)
        )

        // Central spine and diagonal frond veins
        ctx.setStrokeColor(RGB(0xA7F3D0, alpha: 0.38).cg)
        ctx.setLineWidth(4.5)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 0, y: 12))
        ctx.addLine(to: CGPoint(x: 0, y: length * 0.90))
        ctx.setLineWidth(2.6)
        for i in 1..<6 {
            let vy = length * CGFloat(i) * 0.14
            let vw = width * (0.48 - CGFloat(abs(i - 3)) * 0.08)
            ctx.move(to: CGPoint(x: 0, y: vy))
            ctx.addLine(to: CGPoint(x: -vw, y: vy + length * 0.09))
            ctx.move(to: CGPoint(x: 0, y: vy))
            ctx.addLine(to: CGPoint(x: vw, y: vy + length * 0.09))
        }
        ctx.strokePath()
        ctx.restoreGState()

        ctx.restoreGState()
    }

    private static func drawRaindrop(_ ctx: CGContext, tip: CGPoint, size: CGFloat) {
        let p = CGMutablePath()
        p.move(to: tip)
        p.addCurve(
            to: CGPoint(x: tip.x, y: tip.y - size * 1.45),
            control1: CGPoint(x: tip.x - size * 0.08, y: tip.y - size * 0.42),
            control2: CGPoint(x: tip.x - size * 0.72, y: tip.y - size * 1.42)
        )
        p.addCurve(
            to: tip,
            control1: CGPoint(x: tip.x + size * 0.72, y: tip.y - size * 1.42),
            control2: CGPoint(x: tip.x + size * 0.08, y: tip.y - size * 0.42)
        )
        p.closeSubpath()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xECFDF5, alpha: 0.90), RGB(0x34D399, alpha: 0.55), RGB(0x065F46, alpha: 0.65)],
            start: CGPoint(x: tip.x - size * 0.3, y: tip.y),
            end: CGPoint(x: tip.x + size * 0.3, y: tip.y - size * 1.45)
        )
        ctx.restoreGState()

        // Specular crescent glint
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: tip.x - size * 0.24, y: tip.y - size * 1.16, width: size * 0.16, height: size * 0.30))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.78).cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawAuroraRibbon(
        _ ctx: CGContext,
        yBase: CGFloat,
        amp: CGFloat,
        height: CGFloat,
        colorA: UInt32,
        colorB: UInt32,
        alpha: CGFloat
    ) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: folderLeft - 20, y: yBase))
        p.addCurve(
            to: CGPoint(x: 520, y: yBase + amp),
            control1: CGPoint(x: 220, y: yBase + amp * 1.25),
            control2: CGPoint(x: 380, y: yBase - amp * 0.4)
        )
        p.addCurve(
            to: CGPoint(x: folderRight + 20, y: yBase - amp * 0.25),
            control1: CGPoint(x: 680, y: yBase + amp * 1.6),
            control2: CGPoint(x: 820, y: yBase - amp * 0.8)
        )
        p.addLine(to: CGPoint(x: folderRight + 20, y: yBase + height))
        p.addLine(to: CGPoint(x: folderLeft - 20, y: yBase + height))
        p.closeSubpath()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(colorA, alpha: alpha), RGB(colorB, alpha: alpha * 0.45), RGB(colorB, alpha: 0.0)],
            locations: [0.0, 0.45, 1.0],
            start: CGPoint(x: 512, y: yBase - abs(amp) * 0.3),
            end: CGPoint(x: 512, y: yBase + height)
        )
        ctx.restoreGState()
    }

    private static func makePolygonPath(_ pts: [(CGFloat, CGFloat)]) -> CGPath {
        let p = CGMutablePath()
        guard let first = pts.first else { return p }
        p.move(to: CGPoint(x: first.0, y: first.1))
        for i in 1..<pts.count {
            p.addLine(to: CGPoint(x: pts[i].0, y: pts[i].1))
        }
        p.closeSubpath()
        return p
    }

    private static func drawFacet(_ ctx: CGContext, pts: [(CGFloat, CGFloat)], topHex: UInt32, bottomHex: UInt32) {
        let p = makePolygonPath(pts)
        let ys = pts.map(\.1)
        let maxY = ys.max() ?? 500
        let minY = ys.min() ?? 148
        fillPathGradient(ctx, path: p, top: topHex, bottom: bottomHex, topY: maxY, bottomY: minY)
    }

    private static func fillMesaWithStrata(
        _ ctx: CGContext,
        path: CGPath,
        baseTop: UInt32,
        baseBottom: UInt32,
        bandHex: UInt32,
        bandAlpha: CGFloat,
        bandStep: CGFloat,
        topY: CGFloat,
        bottomY: CGFloat
    ) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(baseTop), RGB(baseBottom)],
            start: CGPoint(x: 512, y: topY),
            end: CGPoint(x: 512, y: bottomY)
        )
        var y = bottomY
        var toggle = false
        while y < topY {
            if toggle {
                ctx.setFillColor(RGB(bandHex, alpha: bandAlpha).cg)
                ctx.fill(CGRect(x: folderLeft, y: y, width: folderRight - folderLeft, height: bandStep * 0.42))
            }
            toggle.toggle()
            y += bandStep
        }
        ctx.restoreGState()
    }

    private static func drawWildflower(
        _ ctx: CGContext,
        center: CGPoint,
        radius: CGFloat,
        petalHex: UInt32,
        centerHex: UInt32,
        petals: Int
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 6, color: RGB(0x1E3A19, alpha: 0.24).cg)

        for i in 0..<petals {
            ctx.saveGState()
            ctx.rotate(by: CGFloat(i) * (.pi * 2 / CGFloat(petals)))
            ctx.addEllipse(in: CGRect(x: -radius * 0.36, y: radius * 0.14, width: radius * 0.72, height: radius * 0.96))
            ctx.setFillColor(RGB(petalHex).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        let cr = radius * 0.42
        ctx.addEllipse(in: CGRect(x: -cr, y: -cr, width: cr * 2, height: cr * 2))
        ctx.setFillColor(RGB(centerHex).cg)
        ctx.fillPath()
        ctx.restoreGState()
    }
}
