import AppKit
import CoreGraphics
import Foundation

enum DenimPack {

    // MARK: - Spec & Palette

    private struct Variant {
        let id: String
        let name: String
        let backTop: UInt32
        let backBottom: UInt32
        let frontTop: UInt32
        let frontBottom: UInt32
        let fadeColor: UInt32
        let fadeAlpha: CGFloat
        let twillColor: UInt32
        let twillAlpha: CGFloat
        let twillSpacing: CGFloat
        let twillWidth: CGFloat
        let stitchOuter: UInt32
        let stitchInner: UInt32
        let rivetHex: UInt32
        let borderHex: UInt32?
        let borderAlpha: CGFloat
        let liningHex: UInt32?
        let seed: UInt64
        let style: Style
    }

    private enum Style {
        case rawIndigo
        case vintageWash
        case blackSelvedge
        case acidSky
        case chambray
        case midnightRinse
        case forestTwill
        case sandCanvas
        case roseWash
        case heritagePatch
    }

    // MARK: - Public Entry Point

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packDir = resourcesDir.appendingPathComponent("IconPacks/Denim")
        try ensureDir(packDir)

        let variants: [Variant] = [
            Variant(
                id: "denim-raw",
                name: "Raw Indigo",
                backTop: 0x11203D,
                backBottom: 0x0A1426,
                frontTop: 0x1D355E,
                frontBottom: 0x0F1E3A,
                fadeColor: 0x3D629C,
                fadeAlpha: 0.24,
                twillColor: 0x9CB7E6,
                twillAlpha: 0.11,
                twillSpacing: 7.0,
                twillWidth: 2.0,
                stitchOuter: 0xE8AE42,
                stitchInner: 0xC48126,
                rivetHex: 0xC87D4B,
                borderHex: 0x0B1528,
                borderAlpha: 0.36,
                liningHex: 0xEDE5D2,
                seed: 401,
                style: .rawIndigo
            ),
            Variant(
                id: "denim-vintage",
                name: "Vintage Wash",
                backTop: 0x2C517A,
                backBottom: 0x203C5C,
                frontTop: 0x4E7FB3,
                frontBottom: 0x2F5682,
                fadeColor: 0xB2D1F0,
                fadeAlpha: 0.38,
                twillColor: 0xEAF3FF,
                twillAlpha: 0.13,
                twillSpacing: 7.5,
                twillWidth: 2.1,
                stitchOuter: 0xECC478,
                stitchInner: 0xC89848,
                rivetHex: 0xCF915B,
                borderHex: 0x213E5E,
                borderAlpha: 0.24,
                liningHex: 0xEEE8D8,
                seed: 402,
                style: .vintageWash
            ),
            Variant(
                id: "denim-black",
                name: "Black Selvedge",
                backTop: 0x191B20,
                backBottom: 0x0E0F12,
                frontTop: 0x2C3037,
                frontBottom: 0x17191E,
                fadeColor: 0x5D636F,
                fadeAlpha: 0.24,
                twillColor: 0xD2D8E2,
                twillAlpha: 0.085,
                twillSpacing: 7.2,
                twillWidth: 2.0,
                stitchOuter: 0x6F7682,
                stitchInner: 0x505660,
                rivetHex: 0x4A4F57,
                borderHex: 0x6B7280,
                borderAlpha: 0.20,
                liningHex: 0x353942,
                seed: 403,
                style: .blackSelvedge
            ),
            Variant(
                id: "denim-sky",
                name: "Acid Sky",
                backTop: 0x7BAFD6,
                backBottom: 0x5F95C2,
                frontTop: 0xA8D0EE,
                frontBottom: 0x78AFDC,
                fadeColor: 0xE6F4FF,
                fadeAlpha: 0.44,
                twillColor: 0xFFFFFF,
                twillAlpha: 0.16,
                twillSpacing: 7.5,
                twillWidth: 1.9,
                stitchOuter: 0xFFFFFF,
                stitchInner: 0xE4F1FC,
                rivetHex: 0xD2DAE3,
                borderHex: 0x436E96,
                borderAlpha: 0.48,
                liningHex: 0xF5F8FB,
                seed: 404,
                style: .acidSky
            ),
            Variant(
                id: "denim-chambray",
                name: "Chambray",
                backTop: 0x54738C,
                backBottom: 0x415D73,
                frontTop: 0x7898B2,
                frontBottom: 0x577892,
                fadeColor: 0xBDD3E6,
                fadeAlpha: 0.28,
                twillColor: 0xEDF4FA,
                twillAlpha: 0.07,
                twillSpacing: 6.5,
                twillWidth: 1.2,
                stitchOuter: 0xEEF3F7,
                stitchInner: 0xD5E1EC,
                rivetHex: 0xD7DDE3,
                borderHex: 0x3A5368,
                borderAlpha: 0.34,
                liningHex: 0xDCE5ED,
                seed: 405,
                style: .chambray
            ),
            Variant(
                id: "denim-midnight",
                name: "Midnight Rinse",
                backTop: 0x0C1426,
                backBottom: 0x070C18,
                frontTop: 0x172340,
                frontBottom: 0x0B1326,
                fadeColor: 0x2F4678,
                fadeAlpha: 0.30,
                twillColor: 0x8BA6DB,
                twillAlpha: 0.095,
                twillSpacing: 7.0,
                twillWidth: 2.0,
                stitchOuter: 0xDF6F32,
                stitchInner: 0xB44E1B,
                rivetHex: 0xC66332,
                borderHex: 0x243459,
                borderAlpha: 0.30,
                liningHex: 0xE6DAC3,
                seed: 406,
                style: .midnightRinse
            ),
            Variant(
                id: "denim-forest",
                name: "Forest Twill",
                backTop: 0x1A2E24,
                backBottom: 0x101E17,
                frontTop: 0x2C4A3B,
                frontBottom: 0x1A2F24,
                fadeColor: 0x527861,
                fadeAlpha: 0.26,
                twillColor: 0xD2E2D4,
                twillAlpha: 0.095,
                twillSpacing: 8.2,
                twillWidth: 2.3,
                stitchOuter: 0xCCB582,
                stitchInner: 0xA38C5C,
                rivetHex: 0xC49F4A,
                borderHex: 0x14241C,
                borderAlpha: 0.34,
                liningHex: 0xDDD4BE,
                seed: 407,
                style: .forestTwill
            ),
            Variant(
                id: "denim-sand",
                name: "Sand Canvas",
                backTop: 0xBBA786,
                backBottom: 0xA18D6B,
                frontTop: 0xDDD0B6,
                frontBottom: 0xC1AE8E,
                fadeColor: 0xF7EFE0,
                fadeAlpha: 0.38,
                twillColor: 0x7A6242,
                twillAlpha: 0.085,
                twillSpacing: 7.8,
                twillWidth: 1.5,
                stitchOuter: 0x5C3D28,
                stitchInner: 0x7A5339,
                rivetHex: 0x8F623A,
                borderHex: 0x7B6547,
                borderAlpha: 0.44,
                liningHex: 0xF3ECE0,
                seed: 408,
                style: .sandCanvas
            ),
            Variant(
                id: "denim-rose",
                name: "Rose Wash",
                backTop: 0x945A64,
                backBottom: 0x78444E,
                frontTop: 0xC2848E,
                frontBottom: 0x985E67,
                fadeColor: 0xECC4CA,
                fadeAlpha: 0.34,
                twillColor: 0xFFF2F4,
                twillAlpha: 0.115,
                twillSpacing: 7.4,
                twillWidth: 2.0,
                stitchOuter: 0xF8DEE2,
                stitchInner: 0xE5B6BE,
                rivetHex: 0xD89E8E,
                borderHex: 0x6F3E46,
                borderAlpha: 0.36,
                liningHex: 0xF4E8E6,
                seed: 409,
                style: .roseWash
            ),
            Variant(
                id: "denim-patch",
                name: "Heritage Patch",
                backTop: 0x1B3357,
                backBottom: 0x12223C,
                frontTop: 0x2E5487,
                frontBottom: 0x1C355A,
                fadeColor: 0x6792C9,
                fadeAlpha: 0.30,
                twillColor: 0xCFE0F7,
                twillAlpha: 0.115,
                twillSpacing: 7.4,
                twillWidth: 2.1,
                stitchOuter: 0xE8AF46,
                stitchInner: 0xC4862C,
                rivetHex: 0xC87D4B,
                borderHex: 0x142642,
                borderAlpha: 0.32,
                liningHex: 0xEFE7D4,
                seed: 410,
                style: .heritagePatch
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
                category: "Denim",
                packID: "pack-denim",
                imagePath: "IconPacks/Denim/\(v.id).png",
                isPaid: true
            ))
            rendered.append((v.id, img))
            imageMap[v.id] = img
        }

        let coverImages = ["denim-vintage", "denim-sand", "denim-raw"].compactMap { imageMap[$0] }
        let cover = renderCover(bgTop: 0x162646, bgBottom: 0x0A1224, accentGlow: 0x3D6BA8, images: coverImages)
        try savePNG(cover, to: coversDir.appendingPathComponent("denim-cover.png"))

        let pack = PackSpec(
            id: "pack-denim",
            name: "Denim",
            description: "Ten selvedge and washed denim folders crafted with twill weave, copper rivets, and contrast topstitching.",
            coverImagePath: "IconPacks/Covers/denim-cover.png",
            isPaid: true,
            sortOrder: 4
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

        // 1. Ambient grounded shadow
        drawAmbientFolderShadow(ctx)

        // 2. Back flap & tab fabric
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(v.backTop), RGB(v.backBottom)],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        drawFabricBase(ctx, rect: backBounds, variant: v, isBack: true)
        drawRopedEdgeWear(ctx, path: back, lineWidth: 16, color: RGB(0xFFFFFF, alpha: 0.08))
        drawBackTabHemStitch(ctx, color: RGB(v.stitchOuter, alpha: 0.85))
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: 0.24)
        if let borderHex = v.borderHex {
            drawOuterBorder(ctx, path: back, color: RGB(borderHex, alpha: v.borderAlpha), lineWidth: v.style == .acidSky || v.style == .sandCanvas ? 2.6 : 1.8)
        }

        // 3. Optional cotton pocket bag / selvedge interior lip peek
        if let liningHex = v.liningHex {
            let showSelvedgeStripe = (v.style == .rawIndigo || v.style == .blackSelvedge || v.style == .midnightRinse || v.style == .sandCanvas)
            drawInnerLiningPeek(
                ctx,
                colorHex: liningHex,
                redLine: showSelvedgeStripe,
                seed: v.seed &+ 19
            )
        }

        // 4. Front drop shadow cast onto back flap
        drawFrontDropShadow(ctx, front: front)

        // 5. Front denim pocket panel
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Base wash gradient
        drawLinearGradient(
            ctx,
            colors: [
                RGB(v.frontTop),
                RGB(v.frontTop).blended(with: RGB(v.frontBottom), amount: 0.45),
                RGB(v.frontBottom)
            ],
            locations: [0.0, 0.56, 1.0],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )

        // Center worn fade highlight
        drawRadialGradient(
            ctx,
            colors: [RGB(v.fadeColor, alpha: v.fadeAlpha), RGB(v.fadeColor, alpha: 0.0)],
            center: CGPoint(x: 512, y: 458),
            radius: 470
        )

        // Style-specific washes underneath weave texture
        if v.style == .acidSky {
            drawAcidWashMottling(ctx, rect: frontBounds, seed: v.seed)
        }

        // Weave texture
        drawFabricBase(ctx, rect: frontBounds, variant: v, isBack: false)

        // Vertical edge shading for tactile cushion depth
        drawLinearGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.16), RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.18)],
            locations: [0.0, 0.09, 0.91, 1.0],
            start: CGPoint(x: folderLeft, y: 432),
            end: CGPoint(x: folderRight, y: 432)
        )

        // Subtle roped fading along folded seams
        drawRopedEdgeWear(ctx, path: front, lineWidth: 20, color: RGB(0xFFFFFF, alpha: v.style == .blackSelvedge ? 0.07 : 0.13))

        // Style-specific front craftsmanship
        drawStyleDetails(ctx, frontBounds: frontBounds, variant: v)

        ctx.restoreGState()

        // 6. Top lip sheen + edge border
        let hiAlpha: CGFloat = (v.style == .blackSelvedge || v.style == .midnightRinse) ? 0.22 : 0.36
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: hiAlpha, borderAlpha: 0.16)
        if let borderHex = v.borderHex {
            let bw: CGFloat = (v.style == .acidSky || v.style == .sandCanvas) ? 3.0 : (v.style == .chambray || v.style == .roseWash ? 2.4 : 1.9)
            drawOuterBorder(ctx, path: front, color: RGB(borderHex, alpha: v.borderAlpha), lineWidth: bw)
        }

        // 7. Seam-edge protruding elements
        if v.style == .rawIndigo {
            drawSelvedgeTab(
                ctx,
                edgeX: folderRight,
                yCenter: 492,
                width: 48,
                height: 108,
                baseHex: 0xC82528,
                stitchHex: 0xF5EDE0
            )
        }

        return ctx.makeImage()!
    }

    // MARK: - Style Details Dispatch

    private static func drawStyleDetails(_ ctx: CGContext, frontBounds: CGRect, variant v: Variant) {
        let outerStitch = RGB(v.stitchOuter)
        let innerStitch = RGB(v.stitchInner)

        switch v.style {
        case .rawIndigo:
            drawSubtleWhiskers(ctx, rect: frontBounds, lightHex: 0x5C84BF, darkHex: 0x091326, alpha: 0.16)
            drawDoubleStitchBorder(ctx, outer: outerStitch, inner: innerStitch, lineWidth: 4.4, dash: [14, 9])
            drawCurvedScoopPockets(ctx, outer: outerStitch, inner: innerStitch, rivetHex: v.rivetHex, includeRightBarTack: true)
            drawJeansArcuate(ctx, yBase: 382, dip: 70, spanX: 300, outer: outerStitch, inner: innerStitch)
            drawCornerRivets(ctx, radius: 15, hex: v.rivetHex)

        case .vintageWash:
            drawSubtleWhiskers(ctx, rect: frontBounds, lightHex: 0xDDEEFF, darkHex: 0x1E3D62, alpha: 0.34)
            drawFoldCreaseFade(ctx, y: 230, height: 14, color: RGB(0xE8F3FF, alpha: 0.16))
            drawDoubleStitchBorder(ctx, outer: outerStitch, inner: innerStitch, lineWidth: 4.4, dash: [13, 9])
            drawCurvedScoopPockets(ctx, outer: outerStitch, inner: innerStitch, rivetHex: v.rivetHex)
            drawJeansArcuate(ctx, yBase: 404, dip: 84, spanX: 330, outer: outerStitch, inner: innerStitch, lineWidth: 4.6)
            drawCornerRivets(ctx, radius: 15, hex: v.rivetHex)

        case .blackSelvedge:
            drawSubtleWhiskers(ctx, rect: frontBounds, lightHex: 0x8F96A3, darkHex: 0x0A0B0E, alpha: 0.15)
            drawHorizontalYokeSeam(ctx, y: 582, outer: outerStitch, inner: innerStitch, lineWidth: 4.0)
            drawDoubleStitchBorder(ctx, outer: outerStitch, inner: innerStitch, lineWidth: 4.2, dash: [13, 9])
            drawJeansArcuate(ctx, yBase: 368, dip: 62, spanX: 288, outer: outerStitch, inner: innerStitch, lineWidth: 4.0)
            drawBarTack(ctx, center: CGPoint(x: 158, y: 582), length: 24, horizontal: false, color: outerStitch.blended(with: RGB(0xFFFFFF), amount: 0.12))
            drawBarTack(ctx, center: CGPoint(x: 866, y: 582), length: 24, horizontal: false, color: outerStitch.blended(with: RGB(0xFFFFFF), amount: 0.12))
            drawCornerRivets(ctx, radius: 15, hex: v.rivetHex)

        case .acidSky:
            drawSubtleWhiskers(ctx, rect: frontBounds, lightHex: 0xFFFFFF, darkHex: 0x4E85B3, alpha: 0.24)
            drawDoubleStitchBorder(ctx, outer: outerStitch, inner: innerStitch, lineWidth: 4.3, dash: [13, 9])
            drawCurvedScoopPockets(ctx, outer: outerStitch, inner: innerStitch, rivetHex: v.rivetHex)
            drawJeansArcuate(ctx, yBase: 388, dip: 72, spanX: 304, outer: outerStitch, inner: innerStitch, lineWidth: 4.2)
            drawCornerRivets(ctx, radius: 15, hex: v.rivetHex)

        case .chambray:
            // Light single-row tailored shirt hem stitching
            drawStitching(
                ctx,
                rect: insetFrontRect(22),
                cornerRadius: 36,
                color: outerStitch.alpha(0.92),
                lineWidth: 3.3,
                dash: [10, 8]
            )
            // Classic mitered left shirt chest pocket
            drawChambrayChestPocket(
                ctx,
                rect: CGRect(x: 146, y: 396, width: 236, height: 192),
                fabricTop: v.frontTop,
                fabricBottom: v.frontBottom,
                stitch: outerStitch
            )
            // Center vertical button placket with pearlescent 4-hole buttons
            drawChambrayPlacket(
                ctx,
                fabricTop: v.frontTop,
                fabricBottom: v.frontBottom,
                stitch: outerStitch,
                threadColor: RGB(0x526E85)
            )
            // Subtle right-side horizontal decorative top hem band matching pocket top
            let rightAccent = CGMutablePath()
            rightAccent.move(to: CGPoint(x: 632, y: 588))
            rightAccent.addLine(to: CGPoint(x: 866, y: 588))
            drawPathStitching(ctx, path: rightAccent, color: outerStitch.alpha(0.45), lineWidth: 2.8, dash: [9, 8])

        case .midnightRinse:
            drawDoubleStitchBorder(ctx, outer: outerStitch, inner: innerStitch, lineWidth: 4.3, dash: [14, 9])
            drawCurvedScoopPockets(ctx, outer: outerStitch, inner: innerStitch, rivetHex: v.rivetHex, includeRightScoop: false)
            drawJeansArcuate(ctx, yBase: 356, dip: 66, spanX: 300, outer: outerStitch, inner: innerStitch, lineWidth: 4.2)
            drawLeatherPatch(
                ctx,
                rect: CGRect(x: 626, y: 518, width: 212, height: 108),
                cornerRadius: 16,
                baseHex: 0x6A3A1E,
                stitchHex: 0xE67E42,
                title: "NO. 06",
                subtitle: "SELVEDGE",
                compact: true,
                seed: 606
            )
            drawCornerRivets(ctx, radius: 15, hex: v.rivetHex)

        case .forestTwill:
            drawHorizontalYokeSeam(ctx, y: 576, outer: outerStitch, inner: innerStitch, lineWidth: 4.2)
            drawDoubleStitchBorder(ctx, outer: outerStitch, inner: innerStitch, lineWidth: 4.4, dash: [13, 9])
            // Lower-right rugged utility tool pocket
            drawUtilityPocket(
                ctx,
                rect: CGRect(x: 626, y: 224, width: 228, height: 242),
                fabricTop: v.frontTop,
                fabricBottom: v.frontBottom,
                outer: outerStitch,
                inner: innerStitch,
                rivetHex: v.rivetHex,
                isCanvas: false,
                seed: 707
            )
            // Left pocket angled bar-tack accent
            drawBarTack(ctx, center: CGPoint(x: 166, y: 576), length: 28, horizontal: false, color: outerStitch)
            drawBarTack(ctx, center: CGPoint(x: 858, y: 576), length: 28, horizontal: false, color: outerStitch)
            // Left gentle utility stitch arc
            let leftArc = CGMutablePath()
            leftArc.move(to: CGPoint(x: 146, y: 392))
            leftArc.addQuadCurve(to: CGPoint(x: 422, y: 320), control: CGPoint(x: 240, y: 320))
            drawPathStitching(ctx, path: leftArc, color: innerStitch, lineWidth: 4.0, dash: [12, 9])
            drawCornerRivets(ctx, radius: 15, hex: v.rivetHex)

        case .sandCanvas:
            drawHorizontalYokeSeam(ctx, y: 584, outer: outerStitch, inner: innerStitch, lineWidth: 4.0)
            drawDoubleStitchBorder(ctx, outer: outerStitch, inner: innerStitch, lineWidth: 4.2, dash: [13, 9])
            drawCurvedScoopPockets(ctx, outer: outerStitch, inner: innerStitch, rivetHex: v.rivetHex)
            drawUtilityPocket(
                ctx,
                rect: CGRect(x: 622, y: 230, width: 214, height: 204),
                fabricTop: v.frontTop,
                fabricBottom: v.frontBottom,
                outer: outerStitch,
                inner: innerStitch,
                rivetHex: v.rivetHex,
                isCanvas: true,
                seed: 808
            )
            drawCornerRivets(ctx, radius: 15, hex: v.rivetHex)

        case .roseWash:
            drawSubtleWhiskers(ctx, rect: frontBounds, lightHex: 0xF7D5DA, darkHex: 0x6F3A44, alpha: 0.24)
            drawDoubleStitchBorder(ctx, outer: outerStitch, inner: innerStitch, lineWidth: 4.2, dash: [13, 9])
            drawCurvedScoopPockets(ctx, outer: outerStitch, inner: innerStitch, rivetHex: v.rivetHex)
            drawJeansArcuate(ctx, yBase: 386, dip: 70, spanX: 300, outer: outerStitch, inner: innerStitch, lineWidth: 4.2)
            drawCornerRivets(ctx, radius: 15, hex: v.rivetHex)

        case .heritagePatch:
            drawSubtleWhiskers(ctx, rect: frontBounds, lightHex: 0x99BCE8, darkHex: 0x10213A, alpha: 0.22)
            drawHorizontalYokeSeam(ctx, y: 604, outer: outerStitch, inner: innerStitch, lineWidth: 4.0)
            drawDoubleStitchBorder(ctx, outer: outerStitch, inner: innerStitch, lineWidth: 4.4, dash: [14, 9])
            let badgeRect = CGRect(x: 280, y: 274, width: 464, height: 272)
            drawLeatherPatch(
                ctx,
                rect: badgeRect,
                cornerRadius: 28,
                baseHex: 0x8F4E24,
                stitchHex: 0xF1C574,
                title: "HERITAGE",
                subtitle: "NO. 10 • SELVEDGE",
                compact: false,
                seed: 1010
            )
            // Twin double rivets flanking the saddle-leather crest badge
            let rivetOffsetsY: [CGFloat] = [badgeRect.midY + 62, badgeRect.midY - 62]
            for ry in rivetOffsetsY {
                drawPunchedRivet(ctx, center: CGPoint(x: badgeRect.minX + 40, y: ry), radius: 11.5, hex: v.rivetHex)
                drawPunchedRivet(ctx, center: CGPoint(x: badgeRect.maxX - 40, y: ry), radius: 11.5, hex: v.rivetHex)
            }
            drawCornerRivets(ctx, radius: 15, hex: v.rivetHex)
        }
    }

    // MARK: - Fabric Textures & Washes

    private static func drawFabricBase(_ ctx: CGContext, rect: CGRect, variant v: Variant, isBack: Bool) {
        let alphaScale: CGFloat = isBack ? 0.72 : 1.0
        switch v.style {
        case .chambray:
            drawChambrayWeave(ctx, rect: rect, warpHex: 0x3D5970, weftHex: 0xFFFFFF, opacity: 0.14 * alphaScale, seed: v.seed)
            drawTwillPattern(
                ctx,
                rect: rect,
                lineColor: RGB(v.twillColor, alpha: v.twillAlpha * alphaScale),
                spacing: v.twillSpacing,
                lineWidth: v.twillWidth,
                seed: v.seed &+ (isBack ? 1 : 2)
            )
        case .sandCanvas:
            drawCanvasBasketWeave(ctx, rect: rect, spacing: 7.0, opacity: 0.13 * alphaScale, seed: v.seed)
            drawTwillPattern(
                ctx,
                rect: rect,
                lineColor: RGB(v.twillColor, alpha: v.twillAlpha * 0.55 * alphaScale),
                spacing: v.twillSpacing,
                lineWidth: v.twillWidth,
                seed: v.seed &+ (isBack ? 3 : 4)
            )
        default:
            drawTwillPattern(
                ctx,
                rect: rect,
                lineColor: RGB(v.twillColor, alpha: v.twillAlpha * alphaScale),
                spacing: v.twillSpacing,
                lineWidth: v.twillWidth,
                seed: v.seed &+ (isBack ? 5 : 6)
            )
            // Subtle counter-ridge shadow for tactile diagonal denim tooth
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0x000000, alpha: (isBack ? 0.05 : 0.085)).cg)
            ctx.setLineWidth(v.twillWidth * 0.75)
            let span = rect.height + rect.width
            var d: CGFloat = -rect.height + v.twillSpacing * 0.48
            while d < span {
                ctx.move(to: CGPoint(x: rect.minX + d, y: rect.minY))
                ctx.addLine(to: CGPoint(x: rect.minX + d - rect.height, y: rect.maxY))
                d += v.twillSpacing
            }
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    private static func drawChambrayWeave(_ ctx: CGContext, rect: CGRect, warpHex: UInt32, weftHex: UInt32, opacity: CGFloat, seed: UInt64) {
        ctx.saveGState()
        let step: CGFloat = 5.5
        var s = seed &+ 0x517CC1B727220A95

        // Vertical indigo-slate warp yarns
        ctx.setLineWidth(1.3)
        var x = rect.minX
        while x <= rect.maxX {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let jitter = CGFloat((s >> 58) & 7) / 14.0
            ctx.setStrokeColor(RGB(warpHex, alpha: opacity * (0.55 + jitter)).cg)
            ctx.move(to: CGPoint(x: x, y: rect.minY))
            ctx.addLine(to: CGPoint(x: x, y: rect.maxY))
            ctx.strokePath()
            x += step
        }

        // Crisp white horizontal weft yarns
        ctx.setLineWidth(1.0)
        var y = rect.minY
        while y <= rect.maxY {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let bright = ((s >> 56) % 4) == 0 ? 1.25 : 0.72
            ctx.setStrokeColor(RGB(weftHex, alpha: opacity * bright * 0.78).cg)
            ctx.move(to: CGPoint(x: rect.minX, y: y))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
            ctx.strokePath()
            y += step
        }
        ctx.restoreGState()
        addSubtleNoise(ctx, rect: rect, opacity: 0.06, seed: seed &+ 47, blend: .softLight)
    }

    private static func drawCanvasBasketWeave(_ ctx: CGContext, rect: CGRect, spacing: CGFloat, opacity: CGFloat, seed: UInt64) {
        ctx.saveGState()
        ctx.setLineWidth(1.8)
        var row = 0
        var y = rect.minY
        while y <= rect.maxY {
            ctx.setStrokeColor(RGB(row % 2 == 0 ? 0xFFFFFF : 0x5E482E, alpha: opacity * (row % 2 == 0 ? 0.65 : 0.50)).cg)
            ctx.move(to: CGPoint(x: rect.minX, y: y))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
            ctx.strokePath()
            y += spacing
            row += 1
        }
        var col = 0
        var x = rect.minX
        while x <= rect.maxX {
            ctx.setStrokeColor(RGB(col % 2 == 0 ? 0xFFFFFF : 0x5E482E, alpha: opacity * (col % 2 == 0 ? 0.50 : 0.45)).cg)
            ctx.move(to: CGPoint(x: x, y: rect.minY))
            ctx.addLine(to: CGPoint(x: x, y: rect.maxY))
            ctx.strokePath()
            x += spacing
            col += 1
        }
        ctx.restoreGState()
        addSubtleNoise(ctx, rect: rect, opacity: 0.075, seed: seed &+ 83, blend: .softLight)
    }

    private static func drawAcidWashMottling(_ ctx: CGContext, rect: CGRect, seed: UInt64) {
        ctx.saveGState()
        var s = seed &+ 0xF00DCAFEBABE
        for i in 0..<28 {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let cx = rect.minX + CGFloat((s >> 40) % 1000) / 1000.0 * rect.width
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let cy = rect.minY + CGFloat((s >> 40) % 1000) / 1000.0 * rect.height
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let r = 80 + CGFloat((s >> 44) % 140)
            let bright = (i % 3 != 0)
            drawRadialGradient(
                ctx,
                colors: [RGB(bright ? 0xECF6FF : 0x4F83B0, alpha: bright ? 0.14 : 0.09), RGB(bright ? 0xECF6FF : 0x4F83B0, alpha: 0.0)],
                center: CGPoint(x: cx, y: cy),
                radius: r
            )
        }
        ctx.restoreGState()
    }

    private static func drawSubtleWhiskers(_ ctx: CGContext, rect: CGRect, lightHex: UInt32, darkHex: UInt32, alpha: CGFloat) {
        ctx.saveGState()
        let lines: [(y: CGFloat, arch: CGFloat, length: CGFloat, width: CGFloat)] = [
            (548, 26, 260, 14),
            (494, 18, 290, 18),
            (436, 4, 240, 15),
            (378, -12, 210, 12),
        ]
        for l in lines {
            for isLeft in [true, false] {
                let startX = isLeft ? rect.minX - 10 : rect.maxX + 10
                let endX = isLeft ? rect.minX + l.length : rect.maxX - l.length
                let ctrlX = (startX + endX) * 0.5
                let p = CGMutablePath()
                p.move(to: CGPoint(x: startX, y: l.y))
                p.addQuadCurve(to: CGPoint(x: endX, y: l.y - l.arch), control: CGPoint(x: ctrlX, y: l.y + l.arch * 0.45))

                // Soft dark crease valley
                ctx.saveGState()
                ctx.translateBy(x: 0, y: -6)
                ctx.addPath(p)
                ctx.setStrokeColor(RGB(darkHex, alpha: alpha * 0.36).cg)
                ctx.setLineWidth(l.width * 1.15)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                // Faded ridge highlight
                ctx.addPath(p)
                ctx.setStrokeColor(RGB(lightHex, alpha: alpha * 0.65).cg)
                ctx.setLineWidth(l.width)
                ctx.setLineCap(.round)
                ctx.strokePath()
            }
        }
        ctx.restoreGState()
    }

    private static func drawFoldCreaseFade(_ ctx: CGContext, y: CGFloat, height: CGFloat, color: RGB) {
        ctx.saveGState()
        drawLinearGradient(
            ctx,
            colors: [color.alpha(0.0), color, color.alpha(0.0)],
            locations: [0.0, 0.5, 1.0],
            start: CGPoint(x: 512, y: y + height),
            end: CGPoint(x: 512, y: y - height)
        )
        ctx.restoreGState()
    }

    private static func drawRopedEdgeWear(_ ctx: CGContext, path: CGPath, lineWidth: CGFloat, color: RGB) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(lineWidth)
        ctx.setLineJoin(.round)
        ctx.setLineDash(phase: 7, lengths: [38, 16, 22, 12])
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawOuterBorder(_ ctx: CGContext, path: CGPath, color: RGB, lineWidth: CGFloat) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(lineWidth)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - Interior Lining & Selvedge Strip

    private static func drawInnerLiningPeek(_ ctx: CGContext, colorHex: UInt32, redLine: Bool, seed: UInt64) {
        let stripRect = CGRect(x: folderLeft + 46, y: folderFrontTop - 20, width: (folderRight - folderLeft) - 92, height: 42)
        let stripPath = CGPath(roundedRect: stripRect, cornerWidth: 12, cornerHeight: 12, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 6, color: RGB(0x000000, alpha: 0.25).cg)
        ctx.addPath(stripPath)
        ctx.setFillColor(RGB(colorHex).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(stripPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(colorHex).blended(with: RGB(0xFFFFFF), amount: 0.25), RGB(colorHex).blended(with: RGB(0x000000), amount: 0.14)],
            start: CGPoint(x: 512, y: stripRect.maxY),
            end: CGPoint(x: 512, y: stripRect.minY)
        )
        drawTwillPattern(
            ctx,
            rect: stripRect,
            lineColor: RGB(0x000000, alpha: 0.06),
            spacing: 6.5,
            lineWidth: 1.2,
            seed: seed
        )
        if redLine {
            // Iconic woven red selvedge ID line running cleanly along the ecru cotton edge
            let lineY = stripRect.maxY - 9.5
            ctx.setStrokeColor(RGB(0xC62828, alpha: 0.90).cg)
            ctx.setLineWidth(3.2)
            ctx.setLineDash(phase: 0, lengths: [10, 4])
            ctx.move(to: CGPoint(x: stripRect.minX + 6, y: lineY))
            ctx.addLine(to: CGPoint(x: stripRect.maxX - 6, y: lineY))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    // MARK: - Stitching Helpers

    private static func insetFrontRect(_ inset: CGFloat) -> CGRect {
        CGRect(
            x: folderLeft + inset,
            y: folderBottom + inset,
            width: (folderRight - folderLeft) - inset * 2,
            height: (folderFrontTop - folderBottom) - inset * 2
        )
    }

    private static func drawDoubleStitchBorder(_ ctx: CGContext, outer: RGB, inner: RGB, lineWidth: CGFloat = 4.4, dash: [CGFloat] = [14, 9]) {
        drawStitching(ctx, rect: insetFrontRect(22), cornerRadius: 36, color: outer, lineWidth: lineWidth, dash: dash)
        drawStitching(ctx, rect: insetFrontRect(35), cornerRadius: 25, color: inner, lineWidth: lineWidth * 0.92, dash: dash)
    }

    private static func drawBackTabHemStitch(_ ctx: CGContext, color: RGB) {
        let p = CGMutablePath()
        let xStart = folderLeft + 26
        let yTop = tabTopY - 22
        p.move(to: CGPoint(x: xStart, y: folderFrontTop + 10))
        p.addLine(to: CGPoint(x: xStart, y: yTop - 22))
        p.addArc(tangent1End: CGPoint(x: xStart, y: yTop), tangent2End: CGPoint(x: xStart + 22, y: yTop), radius: 22)
        p.addLine(to: CGPoint(x: tabEndTopX - 24, y: yTop))
        p.addCurve(
            to: CGPoint(x: tabCurveEndX + 18, y: folderBackTop - 22),
            control1: CGPoint(x: tabEndTopX + 20, y: yTop),
            control2: CGPoint(x: tabCurveEndX - 18, y: folderBackTop - 22)
        )
        p.addLine(to: CGPoint(x: folderRight - 52, y: folderBackTop - 22))
        p.addArc(tangent1End: CGPoint(x: folderRight - 24, y: folderBackTop - 22), tangent2End: CGPoint(x: folderRight - 24, y: folderBackTop - 52), radius: 28)
        p.addLine(to: CGPoint(x: folderRight - 24, y: folderFrontTop + 10))
        drawPathStitching(ctx, path: p, color: color, lineWidth: 3.6, dash: [11, 8], grooveAlpha: 0.28)
    }

    private static func drawPathStitching(
        _ ctx: CGContext,
        path: CGPath,
        color: RGB,
        lineWidth: CGFloat = 4.2,
        dash: [CGFloat] = [13, 9],
        phase: CGFloat = 0,
        grooveAlpha: CGFloat = 0.34
    ) {
        // Recessed thread groove shadow
        ctx.saveGState()
        ctx.translateBy(x: 0, y: -1.4)
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0x000000, alpha: grooveAlpha).cg)
        ctx.setLineWidth(lineWidth + 2.2)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setLineDash(phase: phase, lengths: dash)
        ctx.strokePath()
        ctx.restoreGState()

        // Main twisted core-spun cotton stitch
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(lineWidth)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setLineDash(phase: phase, lengths: dash)
        ctx.strokePath()
        ctx.restoreGState()

        // Fine specular ridge on top edge of thread
        ctx.saveGState()
        ctx.translateBy(x: 0, y: 0.7)
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.16).cg)
        ctx.setLineWidth(max(1.0, lineWidth * 0.38))
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setLineDash(phase: phase, lengths: dash)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawBarTack(_ ctx: CGContext, center: CGPoint, length: CGFloat = 26, horizontal: Bool = true, color: RGB) {
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.35).cg)
        ctx.setLineWidth(9.0)
        ctx.setLineCap(.round)
        let dx = horizontal ? length * 0.5 : 0
        let dy = horizontal ? 0 : length * 0.5
        ctx.move(to: CGPoint(x: center.x - dx, y: center.y - dy - 1.2))
        ctx.addLine(to: CGPoint(x: center.x + dx, y: center.y + dy - 1.2))
        ctx.strokePath()

        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(6.5)
        ctx.move(to: CGPoint(x: center.x - dx, y: center.y - dy))
        ctx.addLine(to: CGPoint(x: center.x + dx, y: center.y + dy))
        ctx.strokePath()

        // Dense thread ribs
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.22).cg)
        ctx.setLineWidth(1.4)
        let steps = 5
        for i in 1..<steps {
            let t = CGFloat(i) / CGFloat(steps) - 0.5
            let px = center.x + (horizontal ? t * length : 0)
            let py = center.y + (horizontal ? 0 : t * length)
            let nx: CGFloat = horizontal ? 0 : 3.2
            let ny: CGFloat = horizontal ? 3.2 : 0
            ctx.move(to: CGPoint(x: px - nx, y: py - ny))
            ctx.addLine(to: CGPoint(x: px + nx, y: py + ny))
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - Jeans Pockets, Arcuates, Seams & Rivets

    private static func drawHorizontalYokeSeam(_ ctx: CGContext, y: CGFloat, outer: RGB, inner: RGB, lineWidth: CGFloat = 4.0) {
        // Subtle fabric lap drop shadow under top yoke fold
        ctx.saveGState()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.20), RGB(0x000000, alpha: 0.0)],
            start: CGPoint(x: 512, y: y),
            end: CGPoint(x: 512, y: y - 16)
        )
        ctx.restoreGState()

        let top = CGMutablePath()
        top.move(to: CGPoint(x: folderLeft + 36, y: y + 6))
        top.addLine(to: CGPoint(x: folderRight - 36, y: y + 6))
        let bot = CGMutablePath()
        bot.move(to: CGPoint(x: folderLeft + 36, y: y - 5))
        bot.addLine(to: CGPoint(x: folderRight - 36, y: y - 5))
        drawPathStitching(ctx, path: top, color: outer, lineWidth: lineWidth, dash: [13, 9])
        drawPathStitching(ctx, path: bot, color: inner, lineWidth: lineWidth * 0.90, dash: [13, 9], phase: 4)
    }

    private static func drawCurvedScoopPockets(
        _ ctx: CGContext,
        outer: RGB,
        inner: RGB,
        rivetHex: UInt32,
        includeRightScoop: Bool = true,
        includeRightBarTack: Bool = false
    ) {
        // Upper-left jeans hip scoop arc
        let leftOuter = CGMutablePath()
        leftOuter.move(to: CGPoint(x: folderLeft + 38, y: 500))
        leftOuter.addQuadCurve(to: CGPoint(x: 294, y: folderFrontTop - 36), control: CGPoint(x: 224, y: 514))
        let leftInner = CGMutablePath()
        leftInner.move(to: CGPoint(x: folderLeft + 38, y: 486))
        leftInner.addQuadCurve(to: CGPoint(x: 310, y: folderFrontTop - 36), control: CGPoint(x: 232, y: 500))

        drawPathStitching(ctx, path: leftOuter, color: outer, lineWidth: 4.0, dash: [12, 8])
        drawPathStitching(ctx, path: leftInner, color: inner, lineWidth: 3.7, dash: [12, 8])
        drawPunchedRivet(ctx, center: CGPoint(x: 282, y: folderFrontTop - 62), radius: 11.5, hex: rivetHex)

        if includeRightScoop {
            let rightOuter = CGMutablePath()
            rightOuter.move(to: CGPoint(x: folderRight - 38, y: 500))
            rightOuter.addQuadCurve(to: CGPoint(x: 730, y: folderFrontTop - 36), control: CGPoint(x: 800, y: 514))
            let rightInner = CGMutablePath()
            rightInner.move(to: CGPoint(x: folderRight - 38, y: 486))
            rightInner.addQuadCurve(to: CGPoint(x: 714, y: folderFrontTop - 36), control: CGPoint(x: 792, y: 500))

            drawPathStitching(ctx, path: rightOuter, color: outer, lineWidth: 4.0, dash: [12, 8])
            drawPathStitching(ctx, path: rightInner, color: inner, lineWidth: 3.7, dash: [12, 8])
            drawPunchedRivet(ctx, center: CGPoint(x: 742, y: folderFrontTop - 62), radius: 11.5, hex: rivetHex)
        }
        if includeRightBarTack {
            drawBarTack(ctx, center: CGPoint(x: folderRight - 44, y: 540), length: 24, horizontal: true, color: outer)
            drawBarTack(ctx, center: CGPoint(x: folderRight - 44, y: 444), length: 24, horizontal: true, color: outer)
        }
    }

    private static func drawJeansArcuate(
        _ ctx: CGContext,
        yBase: CGFloat,
        dip: CGFloat,
        spanX: CGFloat,
        outer: RGB,
        inner: RGB,
        lineWidth: CGFloat = 4.5
    ) {
        let midX: CGFloat = 512
        let gapY: CGFloat = 13

        func makeArc(offsetY: CGFloat) -> CGPath {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: midX - spanX, y: yBase + offsetY))
            p.addQuadCurve(
                to: CGPoint(x: midX, y: yBase - dip + offsetY),
                control: CGPoint(x: midX - spanX * 0.45, y: yBase + dip * 0.16 + offsetY)
            )
            p.addQuadCurve(
                to: CGPoint(x: midX + spanX, y: yBase + offsetY),
                control: CGPoint(x: midX + spanX * 0.45, y: yBase + dip * 0.16 + offsetY)
            )
            return p
        }

        // Subtle shadow ridge under the stitched arcuate
        ctx.saveGState()
        ctx.addPath(makeArc(offsetY: -5))
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.12).cg)
        ctx.setLineWidth(14)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        drawPathStitching(ctx, path: makeArc(offsetY: gapY * 0.5), color: outer, lineWidth: lineWidth, dash: [13, 9])
        drawPathStitching(ctx, path: makeArc(offsetY: -gapY * 0.5), color: inner, lineWidth: lineWidth * 0.90, dash: [13, 9], phase: 3)
    }

    private static func drawCornerRivets(_ ctx: CGContext, radius: CGFloat = 15, hex: UInt32) {
        let insetX: CGFloat = 58
        let insetY: CGFloat = 58
        let pts = [
            CGPoint(x: folderLeft + insetX, y: folderFrontTop - insetY),
            CGPoint(x: folderRight - insetX, y: folderFrontTop - insetY),
            CGPoint(x: folderLeft + insetX, y: folderBottom + insetY),
            CGPoint(x: folderRight - insetX, y: folderBottom + insetY),
        ]
        for pt in pts {
            drawPunchedRivet(ctx, center: pt, radius: radius, hex: hex)
        }
    }

    private static func drawPunchedRivet(_ ctx: CGContext, center: CGPoint, radius: CGFloat, hex: UInt32) {
        // Subtle fabric dimple punched around hammered rivet base
        ctx.saveGState()
        drawRadialGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.36), RGB(0x000000, alpha: 0.0)],
            center: CGPoint(x: center.x, y: center.y - 2.0),
            radius: radius * 1.48
        )
        ctx.restoreGState()
        drawMetallicRivet(ctx, center: center, radius: radius, baseColor: hex)
    }

    // MARK: - Red Selvedge Woven Tab

    private static func drawSelvedgeTab(
        _ ctx: CGContext,
        edgeX: CGFloat,
        yCenter: CGFloat,
        width: CGFloat,
        height: CGFloat,
        baseHex: UInt32,
        stitchHex: UInt32
    ) {
        let rect = CGRect(x: edgeX - width * 0.44, y: yCenter - height * 0.5, width: width, height: height)
        let path = CGPath(roundedRect: rect, cornerWidth: 10, cornerHeight: 10, transform: nil)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: -4, height: -5), blur: 10, color: RGB(0x000000, alpha: 0.42).cg)
        ctx.addPath(path)
        ctx.setFillColor(RGB(baseHex).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(baseHex).blended(with: RGB(0xFF8A80), amount: 0.24), RGB(baseHex), RGB(baseHex).blended(with: RGB(0x000000), amount: 0.30)],
            start: CGPoint(x: rect.maxX, y: rect.midY),
            end: CGPoint(x: rect.minX, y: rect.midY)
        )
        // Fine horizontal woven ribbon ribs
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.14).cg)
        ctx.setLineWidth(1.5)
        var y = rect.minY + 4
        while y < rect.maxY {
            ctx.move(to: CGPoint(x: rect.minX, y: y))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
            y += 4.5
        }
        ctx.strokePath()

        // Crisp woven selvedge tick mark along tab center
        let markX = rect.midX + 3
        ctx.setStrokeColor(RGB(stitchHex, alpha: 0.90).cg)
        ctx.setLineWidth(3.0)
        ctx.setLineCap(.round)
        ctx.setLineDash(phase: 0, lengths: [9, 6])
        ctx.move(to: CGPoint(x: markX, y: rect.minY + 18))
        ctx.addLine(to: CGPoint(x: markX, y: rect.maxY - 18))
        ctx.strokePath()
        ctx.restoreGState()

        // Subtle tab border rim
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0x5B0E10, alpha: 0.55).cg)
        ctx.setLineWidth(1.8)
        ctx.strokePath()
        ctx.restoreGState()

        // White vertical bar-tack sewing tab into the folder seam
        drawBarTack(ctx, center: CGPoint(x: edgeX - 18, y: yCenter), length: 30, horizontal: false, color: RGB(stitchHex, alpha: 0.95))
    }

    // MARK: - Leather Waist Patch / Crest Badge

    private static func drawLeatherPatch(
        _ ctx: CGContext,
        rect: CGRect,
        cornerRadius: CGFloat,
        baseHex: UInt32,
        stitchHex: UInt32,
        title: String,
        subtitle: String,
        compact: Bool,
        seed: UInt64
    ) {
        let patchPath = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

        // Realistic cast shadow onto denim
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -9), blur: 20, color: RGB(0x000000, alpha: 0.44).cg)
        ctx.addPath(patchPath)
        ctx.setFillColor(RGB(baseHex).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Saddle leather body & pebble grain
        ctx.saveGState()
        ctx.addPath(patchPath)
        ctx.clip()

        let base = RGB(baseHex)
        drawLinearGradient(
            ctx,
            colors: [base.blended(with: RGB(0xE8A96B), amount: 0.24), base, base.blended(with: RGB(0x2B1408), amount: 0.34)],
            start: CGPoint(x: rect.midX, y: rect.maxY),
            end: CGPoint(x: rect.midX, y: rect.minY)
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.0), RGB(0x261106, alpha: 0.38)],
            center: CGPoint(x: rect.midX, y: rect.midY),
            radius: max(rect.width, rect.height) * 0.68
        )
        drawPebbleLeatherTexture(ctx, rect: rect, opacity: 0.24, seed: seed)

        // Burnished darkened perimeter inside the leather
        ctx.addPath(patchPath)
        ctx.setStrokeColor(RGB(0x2C1507, alpha: 0.48).cg)
        ctx.setLineWidth(12)
        ctx.strokePath()
        ctx.restoreGState()

        // Crisp bevel outer highlight
        ctx.saveGState()
        ctx.addPath(patchPath)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.16).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Perimeter contrast saddle stitching
        let stitchInset: CGFloat = compact ? 11 : 16
        drawStitching(
            ctx,
            rect: rect.insetBy(dx: stitchInset, dy: stitchInset),
            cornerRadius: max(6, cornerRadius - stitchInset),
            color: RGB(stitchHex),
            lineWidth: compact ? 2.8 : 3.8,
            dash: compact ? [9, 7] : [12, 8]
        )

        // Embossed inner crest frame & typography
        let ink = RGB(0x2D1609, alpha: 0.88)
        let bevel = RGB(0xF5C287, alpha: 0.28)
        if compact {
            let innerBox = rect.insetBy(dx: 24, dy: 24)
            let boxPath = CGPath(roundedRect: innerBox, cornerWidth: 8, cornerHeight: 8, transform: nil)
            ctx.saveGState()
            ctx.addPath(boxPath)
            ctx.setStrokeColor(ink.alpha(0.55).cg)
            ctx.setLineWidth(2.2)
            ctx.strokePath()
            ctx.restoreGState()

            drawEmbossedText(ctx, text: title, center: CGPoint(x: rect.midX, y: rect.midY + 11), fontSize: 28, weight: .bold, kern: 3.5, ink: ink, bevel: bevel)
            drawEmbossedText(ctx, text: subtitle, center: CGPoint(x: rect.midX, y: rect.midY - 19), fontSize: 12.5, weight: .semibold, kern: 2.2, ink: ink.alpha(0.80), bevel: bevel)
        } else {
            // Heritage emblem shield frame + star crest
            let frameRect = rect.insetBy(dx: 74, dy: 38)
            let framePath = CGPath(roundedRect: frameRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
            ctx.saveGState()
            ctx.translateBy(x: 0, y: -1.5)
            ctx.addPath(framePath)
            ctx.setStrokeColor(bevel.cg)
            ctx.setLineWidth(3.2)
            ctx.strokePath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(framePath)
            ctx.setStrokeColor(ink.alpha(0.68).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Engraved top star flanked by rule lines
            let starY = rect.maxY - 82
            let star = drawStarPath(center: CGPoint(x: rect.midX, y: starY), outerRadius: 18, innerRadius: 8, points: 5)
            ctx.saveGState()
            ctx.translateBy(x: 0, y: -1.5)
            ctx.addPath(star)
            ctx.setFillColor(bevel.cg)
            ctx.fillPath()
            ctx.restoreGState()
            ctx.saveGState()
            ctx.addPath(star)
            ctx.setFillColor(ink.alpha(0.82).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.setStrokeColor(ink.alpha(0.65).cg)
            ctx.setLineWidth(2.4)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: frameRect.minX + 36, y: starY))
            ctx.addLine(to: CGPoint(x: rect.midX - 34, y: starY))
            ctx.move(to: CGPoint(x: rect.midX + 34, y: starY))
            ctx.addLine(to: CGPoint(x: frameRect.maxX - 36, y: starY))
            ctx.strokePath()
            ctx.restoreGState()

            drawEmbossedText(ctx, text: title, center: CGPoint(x: rect.midX, y: rect.midY - 6), fontSize: 44, weight: .heavy, kern: 5.5, ink: ink, bevel: bevel)

            // Bottom subtle divider rule + subtitle
            let ruleY = rect.minY + 90
            ctx.saveGState()
            ctx.setStrokeColor(ink.alpha(0.45).cg)
            ctx.setLineWidth(1.8)
            ctx.move(to: CGPoint(x: frameRect.minX + 54, y: ruleY))
            ctx.addLine(to: CGPoint(x: frameRect.maxX - 54, y: ruleY))
            ctx.strokePath()
            ctx.restoreGState()

            drawEmbossedText(ctx, text: subtitle, center: CGPoint(x: rect.midX, y: rect.minY + 66), fontSize: 17, weight: .semibold, kern: 3.4, ink: ink.alpha(0.82), bevel: bevel)
        }
    }

    private static func drawEmbossedText(
        _ ctx: CGContext,
        text: String,
        center: CGPoint,
        fontSize: CGFloat,
        weight: NSFont.Weight,
        kern: CGFloat,
        ink: RGB,
        bevel: RGB
    ) {
        let font = NSFont.systemFont(ofSize: fontSize, weight: weight)
        let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx

        let bevelAttrs: [NSAttributedString.Key: Any] = [.font: font, .kern: kern, .foregroundColor: bevel.ns]
        let inkAttrs: [NSAttributedString.Key: Any] = [.font: font, .kern: kern, .foregroundColor: ink.ns]
        let bevelStr = NSAttributedString(string: text, attributes: bevelAttrs)
        let inkStr = NSAttributedString(string: text, attributes: inkAttrs)
        let sz = inkStr.size()
        let origin = CGPoint(x: center.x - sz.width * 0.5, y: center.y - sz.height * 0.5)

        bevelStr.draw(at: CGPoint(x: origin.x, y: origin.y - 1.5))
        inkStr.draw(at: origin)
        NSGraphicsContext.restoreGraphicsState()
    }

    // MARK: - Chambray Placket, Buttons & Shirt Pocket

    private static func drawChambrayPlacket(_ ctx: CGContext, fabricTop: UInt32, fabricBottom: UInt32, stitch: RGB, threadColor: RGB) {
        let placketW: CGFloat = 86
        let placketRect = CGRect(x: 512 - placketW * 0.5, y: folderBottom, width: placketW, height: folderFrontTop - folderBottom)

        // Subtle shadow flanking folded placket fabric
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 3, height: 0), blur: 10, color: RGB(0x000000, alpha: 0.24).cg)
        ctx.fill(placketRect)
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addRect(placketRect)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [
                RGB(fabricTop).blended(with: RGB(0xFFFFFF), amount: 0.10),
                RGB(fabricBottom).blended(with: RGB(0xFFFFFF), amount: 0.08)
            ],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        drawChambrayWeave(ctx, rect: placketRect, warpHex: 0x3D5970, weftHex: 0xFFFFFF, opacity: 0.14, seed: 4059)
        // Left & right crisp vertical fold highlight/shadow
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.18), RGB(0xFFFFFF, alpha: 0.0), RGB(0x000000, alpha: 0.12)],
            locations: [0.0, 0.22, 1.0],
            start: CGPoint(x: placketRect.minX, y: 432),
            end: CGPoint(x: placketRect.maxX, y: 432)
        )
        ctx.restoreGState()

        // Vertical single-row shirt stitching down both sides of placket
        let leftLine = CGMutablePath()
        leftLine.move(to: CGPoint(x: placketRect.minX + 10, y: folderBottom + 24))
        leftLine.addLine(to: CGPoint(x: placketRect.minX + 10, y: folderFrontTop - 24))
        let rightLine = CGMutablePath()
        rightLine.move(to: CGPoint(x: placketRect.maxX - 10, y: folderBottom + 24))
        rightLine.addLine(to: CGPoint(x: placketRect.maxX - 10, y: folderFrontTop - 24))
        drawPathStitching(ctx, path: leftLine, color: stitch, lineWidth: 3.1, dash: [9, 7], grooveAlpha: 0.24)
        drawPathStitching(ctx, path: rightLine, color: stitch, lineWidth: 3.1, dash: [9, 7], grooveAlpha: 0.24)

        // Four pearlescent mother-of-pearl buttons
        let buttonYs: [CGFloat] = [612, 490, 368, 246]
        for by in buttonYs {
            drawMotherOfPearlButton(ctx, center: CGPoint(x: 512, y: by), radius: 20, threadColor: threadColor)
        }
    }

    private static func drawMotherOfPearlButton(_ ctx: CGContext, center: CGPoint, radius: CGFloat, threadColor: RGB) {
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)

        // Soft cast shadow onto placket
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: RGB(0x000000, alpha: 0.34).cg)
        ctx.addEllipse(in: rect)
        ctx.setFillColor(RGB(0xF1ECE3).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Pearlescent bevel body
        ctx.saveGState()
        ctx.addEllipse(in: rect)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF), RGB(0xECE6DA), RGB(0xCFC7B8)],
            center: CGPoint(x: center.x - radius * 0.25, y: center.y + radius * 0.28),
            radius: radius * 1.45
        )
        ctx.restoreGState()

        // Concave inner well
        let wellR = radius * 0.70
        let wellRect = CGRect(x: center.x - wellR, y: center.y - wellR, width: wellR * 2, height: wellR * 2)
        ctx.saveGState()
        ctx.addEllipse(in: wellRect)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xB8B0A2, alpha: 0.42), RGB(0xFFFFFF, alpha: 0.45)],
            start: CGPoint(x: center.x, y: wellRect.maxY),
            end: CGPoint(x: center.x, y: wellRect.minY)
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: rect)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.60).cg)
        ctx.setLineWidth(1.5)
        ctx.strokePath()

        // 4 buttonholes + crisp X thread stitch
        let hOff: CGFloat = radius * 0.28
        let holes = [
            CGPoint(x: center.x - hOff, y: center.y + hOff),
            CGPoint(x: center.x + hOff, y: center.y + hOff),
            CGPoint(x: center.x - hOff, y: center.y - hOff),
            CGPoint(x: center.x + hOff, y: center.y - hOff),
        ]
        for h in holes {
            ctx.addEllipse(in: CGRect(x: h.x - 2.3, y: h.y - 2.3, width: 4.6, height: 4.6))
            ctx.setFillColor(RGB(0x47423B, alpha: 0.85).cg)
            ctx.fillPath()
        }
        ctx.setStrokeColor(threadColor.cg)
        ctx.setLineWidth(2.4)
        ctx.setLineCap(.round)
        ctx.move(to: holes[0]); ctx.addLine(to: holes[3])
        ctx.move(to: holes[1]); ctx.addLine(to: holes[2])
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawChambrayChestPocket(_ ctx: CGContext, rect: CGRect, fabricTop: UInt32, fabricBottom: UInt32, stitch: RGB) {
        let chamfer: CGFloat = 28
        let p = CGMutablePath()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + chamfer))
        p.addLine(to: CGPoint(x: rect.maxX - chamfer, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX + chamfer, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + chamfer))
        p.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x000000, alpha: 0.22).cg)
        ctx.addPath(p)
        ctx.setFillColor(RGB(fabricTop).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(fabricTop).blended(with: RGB(0xFFFFFF), amount: 0.08), RGB(fabricBottom).blended(with: RGB(0xFFFFFF), amount: 0.04)],
            start: CGPoint(x: rect.midX, y: rect.maxY),
            end: CGPoint(x: rect.midX, y: rect.minY)
        )
        drawChambrayWeave(ctx, rect: rect, warpHex: 0x3D5970, weftHex: 0xFFFFFF, opacity: 0.13, seed: 4051)
        // Top hem fold highlight
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.18), RGB(0x000000, alpha: 0.12)],
            start: CGPoint(x: rect.midX, y: rect.maxY),
            end: CGPoint(x: rect.midX, y: rect.maxY - 34)
        )
        ctx.restoreGState()

        // Pocket outer stitch seam (inset)
        let sp = CGMutablePath()
        let ins: CGFloat = 10
        sp.move(to: CGPoint(x: rect.minX + ins, y: rect.maxY - 4))
        sp.addLine(to: CGPoint(x: rect.minX + ins, y: rect.minY + chamfer + 4))
        sp.addLine(to: CGPoint(x: rect.minX + chamfer + 4, y: rect.minY + ins))
        sp.addLine(to: CGPoint(x: rect.maxX - chamfer - 4, y: rect.minY + ins))
        sp.addLine(to: CGPoint(x: rect.maxX - ins, y: rect.minY + chamfer + 4))
        sp.addLine(to: CGPoint(x: rect.maxX - ins, y: rect.maxY - 4))
        drawPathStitching(ctx, path: sp, color: stitch, lineWidth: 2.9, dash: [9, 7], grooveAlpha: 0.24)

        // Top hem band stitch
        let hem = CGMutablePath()
        hem.move(to: CGPoint(x: rect.minX + 6, y: rect.maxY - 32))
        hem.addLine(to: CGPoint(x: rect.maxX - 6, y: rect.maxY - 32))
        drawPathStitching(ctx, path: hem, color: stitch, lineWidth: 2.9, dash: [9, 7], grooveAlpha: 0.24)

        drawBarTack(ctx, center: CGPoint(x: rect.minX + 12, y: rect.maxY - 14), length: 18, horizontal: true, color: stitch)
        drawBarTack(ctx, center: CGPoint(x: rect.maxX - 12, y: rect.maxY - 14), length: 18, horizontal: true, color: stitch)
    }

    // MARK: - Utility Patch Pocket (Forest Twill & Sand Canvas)

    private static func drawUtilityPocket(
        _ ctx: CGContext,
        rect: CGRect,
        fabricTop: UInt32,
        fabricBottom: UInt32,
        outer: RGB,
        inner: RGB,
        rivetHex: UInt32,
        isCanvas: Bool,
        seed: UInt64
    ) {
        let chamfer: CGFloat = 34
        let p = CGMutablePath()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + chamfer))
        p.addLine(to: CGPoint(x: rect.maxX - chamfer, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX + chamfer, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + chamfer))
        p.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 14, color: RGB(0x000000, alpha: 0.28).cg)
        ctx.addPath(p)
        ctx.setFillColor(RGB(fabricTop).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(fabricTop).blended(with: RGB(0xFFFFFF), amount: 0.08), RGB(fabricBottom)],
            start: CGPoint(x: rect.midX, y: rect.maxY),
            end: CGPoint(x: rect.midX, y: rect.minY)
        )
        if isCanvas {
            drawCanvasBasketWeave(ctx, rect: rect, spacing: 7.0, opacity: 0.12, seed: seed)
        } else {
            drawTwillPattern(ctx, rect: rect, lineColor: RGB(0xFFFFFF, alpha: 0.085), spacing: 7.8, lineWidth: 1.9, seed: seed)
        }
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.14), RGB(0x000000, alpha: 0.16)],
            start: CGPoint(x: rect.midX, y: rect.maxY),
            end: CGPoint(x: rect.midX, y: rect.maxY - 36)
        )
        ctx.restoreGState()

        // Double-row outer perimeter seam
        func makeInset(_ ins: CGFloat) -> CGPath {
            let sp = CGMutablePath()
            sp.move(to: CGPoint(x: rect.minX + ins, y: rect.maxY - 6))
            sp.addLine(to: CGPoint(x: rect.minX + ins, y: rect.minY + chamfer + ins * 0.4))
            sp.addLine(to: CGPoint(x: rect.minX + chamfer + ins * 0.4, y: rect.minY + ins))
            sp.addLine(to: CGPoint(x: rect.maxX - chamfer - ins * 0.4, y: rect.minY + ins))
            sp.addLine(to: CGPoint(x: rect.maxX - ins, y: rect.minY + chamfer + ins * 0.4))
            sp.addLine(to: CGPoint(x: rect.maxX - ins, y: rect.maxY - 6))
            return sp
        }
        drawPathStitching(ctx, path: makeInset(10), color: outer, lineWidth: 3.4, dash: [11, 8])
        drawPathStitching(ctx, path: makeInset(20), color: inner, lineWidth: 3.1, dash: [11, 8])

        // Top hem double stitch + brushed rivets at upper corners
        let h1 = CGMutablePath()
        h1.move(to: CGPoint(x: rect.minX + 6, y: rect.maxY - 28))
        h1.addLine(to: CGPoint(x: rect.maxX - 6, y: rect.maxY - 28))
        let h2 = CGMutablePath()
        h2.move(to: CGPoint(x: rect.minX + 6, y: rect.maxY - 38))
        h2.addLine(to: CGPoint(x: rect.maxX - 6, y: rect.maxY - 38))
        drawPathStitching(ctx, path: h1, color: outer, lineWidth: 3.2, dash: [11, 8])
        drawPathStitching(ctx, path: h2, color: inner, lineWidth: 3.0, dash: [11, 8])

        drawPunchedRivet(ctx, center: CGPoint(x: rect.minX + 24, y: rect.maxY - 19), radius: 10.5, hex: rivetHex)
        drawPunchedRivet(ctx, center: CGPoint(x: rect.maxX - 24, y: rect.maxY - 19), radius: 10.5, hex: rivetHex)
    }
}
