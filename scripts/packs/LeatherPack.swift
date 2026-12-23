import AppKit
import CoreGraphics
import Foundation

enum LeatherPack {
    private struct Palette {
        let backTop: RGB
        let backBottom: RGB
        let frontTop: RGB
        let frontMid: RGB
        let frontBottom: RGB
        let highlightGlow: RGB
        let burnish: RGB
        let edgeBorder: RGB
        let edgeBorderWidth: CGFloat
        let backRimAlpha: CGFloat
        let frontTopHighlightAlpha: CGFloat
        let frontBorderAlpha: CGFloat
        let pebbleOpacity: CGFloat
        let useSuedeNap: Bool
        let peekTint: RGB?
        let peekBorder: RGB?
    }

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packID = "pack-leather"
        let category = "Leather"
        let coverRel = "IconPacks/Covers/leather-cover.png"

        let pack = PackSpec(
            id: packID,
            name: "Leather",
            description: "Ten tactile full-grain leather folders with saddle stitching, burnished edges, and brass hardware.",
            coverImagePath: coverRel,
            isPaid: true,
            sortOrder: 3
        )

        let definitions: [(id: String, name: String, render: () -> CGImage)] = [
            ("leather-saddle", "Saddle", renderSaddle),
            ("leather-espresso", "Espresso", renderEspresso),
            ("leather-oxblood", "Oxblood", renderOxblood),
            ("leather-cognac", "Cognac", renderCognac),
            ("leather-pebble", "Black Pebble", renderBlackPebble),
            ("leather-olive", "Olive Hide", renderOliveHide),
            ("leather-navy", "Navy Grain", renderNavyGrain),
            ("leather-suede", "Caramel Suede", renderCaramelSuede),
            ("leather-charcoal", "Charcoal Folio", renderCharcoalFolio),
            ("leather-parchment", "Cream Hide", renderCreamHide),
        ]

        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var imageByID: [String: CGImage] = [:]

        for def in definitions {
            let relPath = "IconPacks/Leather/\(def.id).png"
            let spec = IconSpec(
                id: def.id,
                name: def.name,
                category: category,
                packID: packID,
                imagePath: relPath,
                isPaid: true
            )
            let image = def.render()
            let outputURL = resourcesDir.appendingPathComponent(relPath)
            try savePNG(image, to: outputURL)
            specs.append(spec)
            rendered.append((def.id, image))
            imageByID[def.id] = image
        }

        let coverImages = [
            imageByID["leather-oxblood"]!,
            imageByID["leather-navy"]!,
            imageByID["leather-cognac"]!,
        ]
        let cover = renderCover(
            bgTop: 0x3B2116,
            bgBottom: 0x150B07,
            accentGlow: 0xBE7332,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("leather-cover.png"))

        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - 1. Saddle

    private static func renderSaddle() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = Palette(
            backTop: RGB(0x6D3919),
            backBottom: RGB(0x3F1E0A),
            frontTop: RGB(0x985326),
            frontMid: RGB(0x743B16),
            frontBottom: RGB(0x4C240B),
            highlightGlow: RGB(0xE09B5A, alpha: 0.24),
            burnish: RGB(0x1E0A02),
            edgeBorder: RGB(0x2D1305, alpha: 0.52),
            edgeBorderWidth: 2.0,
            backRimAlpha: 0.22,
            frontTopHighlightAlpha: 0.30,
            frontBorderAlpha: 0.14,
            pebbleOpacity: 0.22,
            useSuedeNap: false,
            peekTint: RGB(0xF6ECD9),
            peekBorder: RGB(0xC9B491, alpha: 0.55)
        )

        let front = drawLeatherFolderBase(ctx, palette: palette, seed: 101)
        let creamThread = RGB(0xF2DEC0)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Outer saddle stitch perimeter
        drawStitching(ctx, rect: frontInsetRect(26), cornerRadius: 32, color: creamThread, lineWidth: 4.5, dash: [13, 10])

        // Subtle embossed upper folio fold crease
        drawDebossedCrease(ctx, from: CGPoint(x: folderLeft + 52, y: 632), to: CGPoint(x: folderRight - 52, y: 632))

        // Vertical leather strap wrapping over the top lip down to a rounded tongue tip
        let strapW: CGFloat = 152
        let strapX = 512 - strapW / 2
        let strapTop = folderFrontTop + 20
        let strapBottom: CGFloat = 336
        let strapRect = CGRect(x: strapX, y: strapBottom, width: strapW, height: strapTop - strapBottom)
        let strapPath = roundedTonguePath(rect: strapRect, tipRadius: 56, pointDrop: 18)

        drawLeatherPiece(
            ctx,
            path: strapPath,
            base: RGB(0x88471E),
            dark: RGB(0x4E240B),
            highlight: RGB(0xC98348, alpha: 0.28),
            seed: 109,
            pebbleOpacity: 0.20,
            borderColor: RGB(0x2D1304, alpha: 0.65),
            shadowOffset: CGSize(width: 0, height: -10),
            shadowBlur: 22,
            shadowAlpha: 0.42
        )

        // Cream perimeter stitch along the strap
        let stitchPath = roundedTonguePath(
            rect: strapRect.insetBy(dx: 16, dy: 16),
            tipRadius: 42,
            pointDrop: 14
        )
        drawStitchedPath(ctx, path: stitchPath, color: creamThread, lineWidth: 4.0, dash: [11, 9])

        // Horizontal reinforcement tack bar near top edge of strap
        drawStitchedLine(ctx, from: CGPoint(x: strapX + 28, y: 676), to: CGPoint(x: strapX + strapW - 28, y: 676), color: creamThread, lineWidth: 3.8, dash: [10, 8])

        // Top fold highlight over the wrapped lip
        ctx.saveGState()
        ctx.addPath(strapPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xF5C994, alpha: 0.24), RGB(0xF5C994, alpha: 0.0)],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderFrontTop - 36)
        )
        ctx.restoreGState()

        // Centered antique brass dome snap button
        drawBrassSnap(
            ctx,
            center: CGPoint(x: 512, y: 408),
            radius: 40,
            metalLight: RGB(0xF6DC9E),
            metalMid: RGB(0xC89648),
            metalDark: RGB(0x6C4818)
        )

        // Tiny reinforcing brass corner rivets near top of strap
        drawMetallicRivet(ctx, center: CGPoint(x: strapX - 28, y: 656), radius: 11, baseColor: 0xBA8442)
        drawMetallicRivet(ctx, center: CGPoint(x: strapX + strapW + 28, y: 656), radius: 11, baseColor: 0xBA8442)

        drawFrontInnerBevel(ctx, path: front, topHighlightAlpha: palette.frontTopHighlightAlpha, borderAlpha: palette.frontBorderAlpha)
        ctx.restoreGState()

        drawOuterHairline(ctx, path: front, color: palette.edgeBorder, lineWidth: palette.edgeBorderWidth)
        return ctx.makeImage()!
    }

    // MARK: - 2. Espresso

    private static func renderEspresso() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = Palette(
            backTop: RGB(0x311B13),
            backBottom: RGB(0x180C07),
            frontTop: RGB(0x462A1E),
            frontMid: RGB(0x301B12),
            frontBottom: RGB(0x1C0F0A),
            highlightGlow: RGB(0x9C6B4E, alpha: 0.20),
            burnish: RGB(0x090402),
            edgeBorder: RGB(0x0C0503, alpha: 0.65),
            edgeBorderWidth: 2.0,
            backRimAlpha: 0.16,
            frontTopHighlightAlpha: 0.22,
            frontBorderAlpha: 0.10,
            pebbleOpacity: 0.21,
            useSuedeNap: false,
            peekTint: nil,
            peekBorder: nil
        )

        let front = drawLeatherFolderBase(ctx, palette: palette, seed: 202)
        let bronzeThread = RGB(0xC28E5F)
        let innerBronzeThread = RGB(0x9E6F46, alpha: 0.92)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Lower body perimeter stitching
        drawStitching(ctx, rect: frontInsetRect(26), cornerRadius: 32, color: innerBronzeThread, lineWidth: 3.8, dash: [12, 10])

        // Subtle debossed key emblem centered on lower espresso body
        drawDebossedSymbol(
            ctx,
            name: "key.fill",
            center: CGPoint(x: 512, y: 312),
            size: 138,
            weight: .medium,
            inkColor: RGB(0x120905, alpha: 0.85),
            grooveColor: RGB(0x080301, alpha: 0.90),
            rimLight: RGB(0x8D634A, alpha: 0.24)
        )

        // Deeply sculpted top flap spanning full folder width
        let flapOuter = espressoFlapPath(sideY: 562, centerY: 468, topExtend: 8)
        drawLeatherPiece(
            ctx,
            path: flapOuter,
            base: RGB(0x4E3022),
            dark: RGB(0x28150D),
            highlight: RGB(0xA67452, alpha: 0.22),
            seed: 215,
            pebbleOpacity: 0.22,
            borderColor: RGB(0x120804, alpha: 0.72),
            shadowOffset: CGSize(width: 0, height: -14),
            shadowBlur: 28,
            shadowAlpha: 0.56
        )

        // Double stitching rows tracking the flap edge
        let stitchRow1 = espressoFlapStrokePath(sideY: 582, centerY: 492, insetX: 28)
        let stitchRow2 = espressoFlapStrokePath(sideY: 598, centerY: 510, insetX: 44)
        drawStitchedPath(ctx, path: stitchRow1, color: bronzeThread, lineWidth: 4.0, dash: [12, 9])
        drawStitchedPath(ctx, path: stitchRow2, color: innerBronzeThread, lineWidth: 3.2, dash: [10, 9])

        // Dark aged bronze rivets anchoring flap hinges and bottom gusset corners
        let bronzeColor: UInt32 = 0x7E5739
        drawMetallicRivet(ctx, center: CGPoint(x: folderLeft + 58, y: 636), radius: 17, baseColor: bronzeColor)
        drawMetallicRivet(ctx, center: CGPoint(x: folderRight - 58, y: 636), radius: 17, baseColor: bronzeColor)
        drawMetallicRivet(ctx, center: CGPoint(x: folderLeft + 58, y: 218), radius: 15, baseColor: bronzeColor)
        drawMetallicRivet(ctx, center: CGPoint(x: folderRight - 58, y: 218), radius: 15, baseColor: bronzeColor)

        // Center dark bronze snap stud cleanly framed above the double-stitched flap tip
        drawBrassSnap(
            ctx,
            center: CGPoint(x: 512, y: 552),
            radius: 24,
            metalLight: RGB(0xC2956D),
            metalMid: RGB(0x7B5335),
            metalDark: RGB(0x362012)
        )

        drawFrontInnerBevel(ctx, path: front, topHighlightAlpha: palette.frontTopHighlightAlpha, borderAlpha: palette.frontBorderAlpha)
        ctx.restoreGState()

        drawOuterHairline(ctx, path: front, color: palette.edgeBorder, lineWidth: palette.edgeBorderWidth)
        return ctx.makeImage()!
    }

    // MARK: - 3. Oxblood

    private static func renderOxblood() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = Palette(
            backTop: RGB(0x52141E),
            backBottom: RGB(0x2B080E),
            frontTop: RGB(0x781E2C),
            frontMid: RGB(0x57121D),
            frontBottom: RGB(0x330810),
            highlightGlow: RGB(0xC65465, alpha: 0.24),
            burnish: RGB(0x160306),
            edgeBorder: RGB(0x240509, alpha: 0.62),
            edgeBorderWidth: 2.0,
            backRimAlpha: 0.22,
            frontTopHighlightAlpha: 0.28,
            frontBorderAlpha: 0.14,
            pebbleOpacity: 0.17,
            useSuedeNap: false,
            peekTint: RGB(0xF6EDE0),
            peekBorder: RGB(0xC9A461, alpha: 0.60)
        )

        let front = drawLeatherFolderBase(ctx, palette: palette, seed: 303)
        let goldThread = RGB(0xE0B86B)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Rich gold perimeter saddle stitch
        drawStitching(ctx, rect: frontInsetRect(26), cornerRadius: 32, color: goldThread, lineWidth: 4.2, dash: [12, 9])

        // Subtle embossed blind-frame border inset inside stitching
        let framePath = CGPath(roundedRect: frontInsetRect(48), cornerWidth: 24, cornerHeight: 24, transform: nil)
        ctx.saveGState()
        ctx.addPath(framePath)
        ctx.setStrokeColor(RGB(0x1D0307, alpha: 0.42).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Embossed cream stitched heirloom label patch
        let patchRect = CGRect(x: 282, y: 292, width: 460, height: 278)
        let patchPath = CGPath(roundedRect: patchRect, cornerWidth: 28, cornerHeight: 28, transform: nil)

        drawLeatherPiece(
            ctx,
            path: patchPath,
            base: RGB(0xF6EAD6),
            dark: RGB(0xDFCAA9),
            highlight: RGB(0xFFFFFF, alpha: 0.35),
            seed: 311,
            pebbleOpacity: 0.08,
            borderColor: RGB(0x3B0E15, alpha: 0.45),
            shadowOffset: CGSize(width: 0, height: -8),
            shadowBlur: 20,
            shadowAlpha: 0.42
        )

        // Gold border stitching inside the cream patch
        drawStitching(
            ctx,
            rect: patchRect.insetBy(dx: 16, dy: 16),
            cornerRadius: 18,
            color: goldThread,
            lineWidth: 3.8,
            dash: [10, 8]
        )

        // Thin hot-stamped inner rule border
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: patchRect.insetBy(dx: 30, dy: 30), cornerWidth: 11, cornerHeight: 11, transform: nil))
        ctx.setStrokeColor(RGB(0x6E1B27, alpha: 0.34).cg)
        ctx.setLineWidth(1.6)
        ctx.strokePath()
        ctx.restoreGState()

        // Hot-stamped burgundy book emblem + minimalist ledger rule lines
        drawDebossedSymbol(
            ctx,
            name: "book.closed.fill",
            center: CGPoint(x: 512, y: 454),
            size: 118,
            weight: .medium,
            inkColor: RGB(0x6A1B27, alpha: 0.90),
            grooveColor: RGB(0x3E0B12, alpha: 0.42),
            rimLight: RGB(0xFFFDF8, alpha: 0.65)
        )

        drawHorizontalRule(ctx, y: 368, xStart: 368, xEnd: 656, color: RGB(0x742430, alpha: 0.42), width: 2.2)
        drawHorizontalRule(ctx, y: 348, xStart: 422, xEnd: 602, color: RGB(0xC69A4C, alpha: 0.62), width: 1.8)

        drawFrontInnerBevel(ctx, path: front, topHighlightAlpha: palette.frontTopHighlightAlpha, borderAlpha: palette.frontBorderAlpha)
        ctx.restoreGState()

        drawOuterHairline(ctx, path: front, color: palette.edgeBorder, lineWidth: palette.edgeBorderWidth)
        return ctx.makeImage()!
    }

    // MARK: - 4. Cognac

    private static func renderCognac() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = Palette(
            backTop: RGB(0x9C5520),
            backBottom: RGB(0x5E2C0B),
            frontTop: RGB(0xD27D34),
            frontMid: RGB(0xAA591E),
            frontBottom: RGB(0x72340C),
            highlightGlow: RGB(0xFFCD88, alpha: 0.30),
            burnish: RGB(0x301203),
            edgeBorder: RGB(0x421C06, alpha: 0.50),
            edgeBorderWidth: 2.0,
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.36,
            frontBorderAlpha: 0.16,
            pebbleOpacity: 0.19,
            useSuedeNap: false,
            peekTint: RGB(0xFBF1DF),
            peekBorder: RGB(0xD4AE7A, alpha: 0.55)
        )

        let front = drawLeatherFolderBase(ctx, palette: palette, seed: 404)
        let creamThread = RGB(0xF7DCAE)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Outer amber-cream perimeter stitching
        drawStitching(ctx, rect: frontInsetRect(26), cornerRadius: 32, color: creamThread, lineWidth: 4.2, dash: [13, 10])

        // Full-width base horizontal stitched folio belt wrapping edge-to-edge
        let beltBottom: CGFloat = 380
        let beltTop: CGFloat = 486
        let beltRect = CGRect(x: folderLeft - 8, y: beltBottom, width: (folderRight - folderLeft) + 16, height: beltTop - beltBottom)
        let beltPath = CGPath(rect: beltRect, transform: nil)

        drawLeatherPiece(
            ctx,
            path: beltPath,
            base: RGB(0x9E4D19),
            dark: RGB(0x632A09),
            highlight: RGB(0xF2AE63, alpha: 0.26),
            seed: 417,
            pebbleOpacity: 0.18,
            borderColor: RGB(0x3D1805, alpha: 0.62),
            shadowOffset: CGSize(width: 0, height: -9),
            shadowBlur: 20,
            shadowAlpha: 0.42
        )

        // Wrap-around darkening at far left and right edges of belt
        ctx.saveGState()
        ctx.addPath(beltPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x2E1103, alpha: 0.46), RGB(0x2E1103, alpha: 0.0)],
            start: CGPoint(x: folderLeft, y: 433),
            end: CGPoint(x: folderLeft + 58, y: 433)
        )
        drawLinearGradient(
            ctx,
            colors: [RGB(0x2E1103, alpha: 0.0), RGB(0x2E1103, alpha: 0.46)],
            start: CGPoint(x: folderRight - 58, y: 433),
            end: CGPoint(x: folderRight, y: 433)
        )
        ctx.restoreGState()

        // Cream stitches along top & bottom edges of the horizontal belt
        drawStitchedLine(ctx, from: CGPoint(x: folderLeft + 14, y: beltTop - 14), to: CGPoint(x: folderRight - 14, y: beltTop - 14), color: creamThread, lineWidth: 3.6, dash: [11, 8])
        drawStitchedLine(ctx, from: CGPoint(x: folderLeft + 14, y: beltBottom + 14), to: CGPoint(x: folderRight - 14, y: beltBottom + 14), color: creamThread, lineWidth: 3.6, dash: [11, 8])

        // Tapered tongue overlapping across center toward right
        let tonguePath = horizontalTonguePath(startX: folderLeft - 8, endX: 760, bottomY: beltBottom + 3, topY: beltTop - 3, tipRadius: 42)
        drawLeatherPiece(
            ctx,
            path: tonguePath,
            base: RGB(0xB86224),
            dark: RGB(0x78380E),
            highlight: RGB(0xFFCB84, alpha: 0.25),
            seed: 421,
            pebbleOpacity: 0.16,
            borderColor: RGB(0x411A05, alpha: 0.65),
            shadowOffset: CGSize(width: 4, height: -5),
            shadowBlur: 12,
            shadowAlpha: 0.36
        )

        // Stitch along tongue tip
        let tongueStitch = horizontalTonguePath(startX: folderLeft + 12, endX: 744, bottomY: beltBottom + 16, topY: beltTop - 16, tipRadius: 31)
        drawStitchedPath(ctx, path: tongueStitch, color: creamThread, lineWidth: 3.4, dash: [10, 8])

        // Punched belt holes on the tongue
        for hx in [602, 650, 698] as [CGFloat] {
            drawBeltHole(ctx, center: CGPoint(x: hx, y: 433), radius: 8.5)
        }

        // Stitched leather keeper loop holding the belt tip
        let keeperRect = CGRect(x: 526, y: beltBottom - 9, width: 40, height: (beltTop - beltBottom) + 18)
        let keeperPath = CGPath(roundedRect: keeperRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
        drawLeatherPiece(
            ctx,
            path: keeperPath,
            base: RGB(0x984A17),
            dark: RGB(0x5B2508),
            highlight: RGB(0xEDA85D, alpha: 0.24),
            seed: 430,
            pebbleOpacity: 0.16,
            borderColor: RGB(0x361404, alpha: 0.68),
            shadowOffset: CGSize(width: 3, height: -6),
            shadowBlur: 12,
            shadowAlpha: 0.42
        )
        drawStitchedLine(ctx, from: CGPoint(x: 546, y: beltBottom + 6), to: CGPoint(x: 546, y: beltTop - 6), color: creamThread, lineWidth: 2.8, dash: [8, 7])

        // Prominent antique brass folio buckle
        drawBuckle(ctx, center: CGPoint(x: 422, y: 433), width: 102, height: 138, metalBase: 0xCF9E4C)

        drawFrontInnerBevel(ctx, path: front, topHighlightAlpha: palette.frontTopHighlightAlpha, borderAlpha: palette.frontBorderAlpha)
        ctx.restoreGState()

        drawOuterHairline(ctx, path: front, color: palette.edgeBorder, lineWidth: palette.edgeBorderWidth)
        return ctx.makeImage()!
    }

    // MARK: - 5. Black Pebble

    private static func renderBlackPebble() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = Palette(
            backTop: RGB(0x272A30),
            backBottom: RGB(0x111216),
            frontTop: RGB(0x31343B),
            frontMid: RGB(0x202227),
            frontBottom: RGB(0x131418),
            highlightGlow: RGB(0x8E97A6, alpha: 0.14),
            burnish: RGB(0x060608),
            edgeBorder: RGB(0x464B55, alpha: 0.36),
            edgeBorderWidth: 1.8,
            backRimAlpha: 0.20,
            frontTopHighlightAlpha: 0.18,
            frontBorderAlpha: 0.12,
            pebbleOpacity: 0.36,
            useSuedeNap: false,
            peekTint: nil,
            peekBorder: nil
        )

        let front = drawLeatherFolderBase(ctx, palette: palette, seed: 505)
        let graphiteThread = RGB(0x636973)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Heavy extra pebbled grain layer for unmistakable obsidian texture
        drawPebbleLeatherTexture(ctx, rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom), opacity: 0.24, seed: 557)

        // Muted graphite perimeter saddle stitch
        drawStitching(ctx, rect: frontInsetRect(28), cornerRadius: 30, color: graphiteThread, lineWidth: 3.8, dash: [12, 10])

        // Architectural debossed crease line near upper front lip
        drawDebossedCrease(ctx, from: CGPoint(x: folderLeft + 56, y: 636), to: CGPoint(x: folderRight - 56, y: 636))

        // Crisp blind-debossed lock emblem centered on matte black grain
        drawDebossedSymbol(
            ctx,
            name: "lock.fill",
            center: CGPoint(x: 512, y: 422),
            size: 168,
            weight: .semibold,
            inkColor: RGB(0x0C0D10, alpha: 0.88),
            grooveColor: RGB(0x040406, alpha: 0.92),
            rimLight: RGB(0x88909E, alpha: 0.26)
        )

        // Silver gunmetal corner protector brackets (bottom left & bottom right)
        drawGunmetalCornerBracket(ctx, isLeft: true)
        drawGunmetalCornerBracket(ctx, isLeft: false)

        // Subtle matching upper edge gunmetal bar tabs
        drawGunmetalSidePlate(ctx, center: CGPoint(x: folderLeft + 26, y: 620))
        drawGunmetalSidePlate(ctx, center: CGPoint(x: folderRight - 26, y: 620))

        drawFrontInnerBevel(ctx, path: front, topHighlightAlpha: palette.frontTopHighlightAlpha, borderAlpha: palette.frontBorderAlpha)
        ctx.restoreGState()

        drawOuterHairline(ctx, path: front, color: palette.edgeBorder, lineWidth: palette.edgeBorderWidth)
        return ctx.makeImage()!
    }

    // MARK: - 6. Olive Hide

    private static func renderOliveHide() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = Palette(
            backTop: RGB(0x4E5332),
            backBottom: RGB(0x2B2F1A),
            frontTop: RGB(0x696F44),
            frontMid: RGB(0x4D5231),
            frontBottom: RGB(0x31351D),
            highlightGlow: RGB(0xC2C88C, alpha: 0.20),
            burnish: RGB(0x16190B),
            edgeBorder: RGB(0x222512, alpha: 0.56),
            edgeBorderWidth: 2.0,
            backRimAlpha: 0.20,
            frontTopHighlightAlpha: 0.26,
            frontBorderAlpha: 0.14,
            pebbleOpacity: 0.21,
            useSuedeNap: false,
            peekTint: RGB(0xF0E6CF),
            peekBorder: RGB(0xBCA982, alpha: 0.55)
        )

        let front = drawLeatherFolderBase(ctx, palette: palette, seed: 606)
        let ochreThread = RGB(0xD2BC8D)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Outer waxed olive saddle stitch
        drawStitching(ctx, rect: frontInsetRect(26), cornerRadius: 32, color: ochreThread, lineWidth: 4.2, dash: [12, 9])

        // Field-bag lower gusset horizontal stitch line
        drawStitchedLine(ctx, from: CGPoint(x: folderLeft + 38, y: 274), to: CGPoint(x: folderRight - 38, y: 274), color: ochreThread.alpha(0.85), lineWidth: 3.6, dash: [12, 9])

        // Blind-debossed vintage camera emblem balanced on the left side
        drawDebossedSymbol(
            ctx,
            name: "camera.fill",
            center: CGPoint(x: 344, y: 432),
            size: 162,
            weight: .medium,
            inkColor: RGB(0x252815, alpha: 0.86),
            grooveColor: RGB(0x121409, alpha: 0.88),
            rimLight: RGB(0xC3CA92, alpha: 0.28)
        )

        // Warm tan leather side-wrap tab strap coming in from the right edge
        let tabPath = rightSideTabPath(tipX: 572, endX: folderRight + 10, bottomY: 380, topY: 486, tipRadius: 50)
        drawLeatherPiece(
            ctx,
            path: tabPath,
            base: RGB(0xB47741),
            dark: RGB(0x74431D),
            highlight: RGB(0xF2BD82, alpha: 0.28),
            seed: 618,
            pebbleOpacity: 0.18,
            borderColor: RGB(0x3B1F0A, alpha: 0.65),
            shadowOffset: CGSize(width: -4, height: -9),
            shadowBlur: 20,
            shadowAlpha: 0.44
        )

        // Wrap shadow right at the folder right edge
        ctx.saveGState()
        ctx.addPath(tabPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x2C1606, alpha: 0.0), RGB(0x2C1606, alpha: 0.42)],
            start: CGPoint(x: folderRight - 52, y: 433),
            end: CGPoint(x: folderRight, y: 433)
        )
        ctx.restoreGState()

        // Tan strap perimeter stitch
        let tabStitch = rightSideTabPath(tipX: 588, endX: folderRight - 14, bottomY: 396, topY: 470, tipRadius: 36)
        drawStitchedPath(ctx, path: tabStitch, color: RGB(0xF2DEC0), lineWidth: 3.6, dash: [10, 8])

        // Antique brass snap button anchoring the tan strap tip
        drawBrassSnap(
            ctx,
            center: CGPoint(x: 646, y: 433),
            radius: 30,
            metalLight: RGB(0xE8CF90),
            metalMid: RGB(0xA9863E),
            metalDark: RGB(0x523C14)
        )

        drawFrontInnerBevel(ctx, path: front, topHighlightAlpha: palette.frontTopHighlightAlpha, borderAlpha: palette.frontBorderAlpha)
        ctx.restoreGState()

        drawOuterHairline(ctx, path: front, color: palette.edgeBorder, lineWidth: palette.edgeBorderWidth)
        return ctx.makeImage()!
    }

    // MARK: - 7. Navy Grain

    private static func renderNavyGrain() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = Palette(
            backTop: RGB(0x1C2E4B),
            backBottom: RGB(0x0D1626),
            frontTop: RGB(0x284066),
            frontMid: RGB(0x1A2C49),
            frontBottom: RGB(0x0E182A),
            highlightGlow: RGB(0x7DA2D4, alpha: 0.22),
            burnish: RGB(0x050A14),
            edgeBorder: RGB(0x09111F, alpha: 0.62),
            edgeBorderWidth: 2.0,
            backRimAlpha: 0.24,
            frontTopHighlightAlpha: 0.28,
            frontBorderAlpha: 0.16,
            pebbleOpacity: 0.25,
            useSuedeNap: false,
            peekTint: RGB(0xEEF2F7),
            peekBorder: RGB(0xB4C0D0, alpha: 0.55)
        )

        let front = drawLeatherFolderBase(ctx, palette: palette, seed: 707)
        let silverThread = RGB(0xC2CDDC)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Crisp silver saddle stitching framing the navy folio
        drawStitching(ctx, rect: frontInsetRect(26), cornerRadius: 32, color: silverThread, lineWidth: 4.2, dash: [13, 9])

        // Secondary delicate inner stitched border accents (executive top/bottom creases)
        drawDebossedCrease(ctx, from: CGPoint(x: folderLeft + 56, y: 630), to: CGPoint(x: folderRight - 56, y: 630), lightColor: RGB(0x9BB8E0, alpha: 0.20))
        drawDebossedCrease(ctx, from: CGPoint(x: folderLeft + 56, y: 214), to: CGPoint(x: folderRight - 56, y: 214), lightColor: RGB(0x9BB8E0, alpha: 0.18))

        // Subtle recessed emblem frame around the briefcase mark
        let plaqueRect = CGRect(x: 344, y: 280, width: 336, height: 284)
        let plaquePath = CGPath(roundedRect: plaqueRect, cornerWidth: 44, cornerHeight: 44, transform: nil)
        ctx.saveGState()
        ctx.addPath(plaquePath)
        ctx.setFillColor(RGB(0x0F1A2D, alpha: 0.26).cg)
        ctx.fillPath()
        ctx.addPath(plaquePath)
        ctx.setStrokeColor(RGB(0x060C17, alpha: 0.52).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: plaqueRect.offsetBy(dx: 0, dy: -2.0), cornerWidth: 44, cornerHeight: 44, transform: nil))
        ctx.setStrokeColor(RGB(0xA6BDD9, alpha: 0.18).cg)
        ctx.setLineWidth(1.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Bold crisp debossed briefcase symbol with delicate silver bottom catchlight
        drawDebossedSymbol(
            ctx,
            name: "briefcase.fill",
            center: CGPoint(x: 512, y: 422),
            size: 196,
            weight: .medium,
            inkColor: RGB(0x0C1524, alpha: 0.88),
            grooveColor: RGB(0x040810, alpha: 0.90),
            rimLight: RGB(0xB9C9DE, alpha: 0.34)
        )

        // Subtle brushed silver corner rivets near upper crease
        drawMetallicRivet(ctx, center: CGPoint(x: folderLeft + 62, y: 656), radius: 12, baseColor: 0xB4BFCE)
        drawMetallicRivet(ctx, center: CGPoint(x: folderRight - 62, y: 656), radius: 12, baseColor: 0xB4BFCE)

        drawFrontInnerBevel(ctx, path: front, topHighlightAlpha: palette.frontTopHighlightAlpha, borderAlpha: palette.frontBorderAlpha)
        ctx.restoreGState()

        drawOuterHairline(ctx, path: front, color: palette.edgeBorder, lineWidth: palette.edgeBorderWidth)
        return ctx.makeImage()!
    }

    // MARK: - 8. Caramel Suede

    private static func renderCaramelSuede() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = Palette(
            backTop: RGB(0x9A6636),
            backBottom: RGB(0x6D421E),
            frontTop: RGB(0xC28952),
            frontMid: RGB(0xA36C3B),
            frontBottom: RGB(0x7C4D24),
            highlightGlow: RGB(0xF0CA9E, alpha: 0.18),
            burnish: RGB(0x47270D),
            edgeBorder: RGB(0x522F11, alpha: 0.44),
            edgeBorderWidth: 1.8,
            backRimAlpha: 0.18,
            frontTopHighlightAlpha: 0.18,
            frontBorderAlpha: 0.10,
            pebbleOpacity: 0.0,
            useSuedeNap: true,
            peekTint: RGB(0xF8F1E4),
            peekBorder: RGB(0xC9B190, alpha: 0.50)
        )

        let front = drawLeatherFolderBase(ctx, palette: palette, seed: 808)
        let creamThread = RGB(0xF0D4AA)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Soft perimeter suede stitch
        drawStitching(ctx, rect: frontInsetRect(26), cornerRadius: 32, color: creamThread.alpha(0.88), lineWidth: 4.0, dash: [11, 9])

        // Cream stationery card nestled cleanly inside the scooped slip pocket
        let cardRect = CGRect(x: 332, y: 318, width: 360, height: 220)
        drawPaperSheet(ctx, rect: cardRect, tint: RGB(0xF8EFE0), corner: 20)
        drawHorizontalRule(ctx, y: 500, xStart: 382, xEnd: 642, color: RGB(0xC9AE8A, alpha: 0.50), width: 2.4)
        drawHorizontalRule(ctx, y: 472, xStart: 382, xEnd: 576, color: RGB(0xC9AE8A, alpha: 0.34), width: 2.0)

        // Gently scooped stitched suede front slip pocket
        let pocketPath = scoopedPocketPath(sideY: 500, dipY: 422, bottomY: folderBottom - 10)
        drawSuedePocket(ctx, path: pocketPath, seed: 829)

        // Curved recessed lip highlight + warm cream stitch tracing the pocket dip
        let pocketLipLine = scoopedPocketLipPath(sideY: 500, dipY: 422, insetX: 0)
        ctx.saveGState()
        ctx.addPath(pocketLipLine)
        ctx.setStrokeColor(RGB(0xF7DFBC, alpha: 0.28).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()

        let pocketStitch = scoopedPocketLipPath(sideY: 476, dipY: 398, insetX: 28)
        drawStitchedPath(ctx, path: pocketStitch, color: creamThread, lineWidth: 4.2, dash: [12, 9])

        // Small double bar-tack stitches reinforcing each upper corner of the pocket
        drawStitchedLine(ctx, from: CGPoint(x: folderLeft + 32, y: 492), to: CGPoint(x: folderLeft + 74, y: 492), color: RGB(0xF4DDB8), lineWidth: 5.0, dash: [14, 0])
        drawStitchedLine(ctx, from: CGPoint(x: folderRight - 74, y: 492), to: CGPoint(x: folderRight - 32, y: 492), color: RGB(0xF4DDB8), lineWidth: 5.0, dash: [14, 0])

        drawFrontInnerBevel(ctx, path: front, topHighlightAlpha: palette.frontTopHighlightAlpha, borderAlpha: palette.frontBorderAlpha)
        ctx.restoreGState()

        drawOuterHairline(ctx, path: front, color: palette.edgeBorder, lineWidth: palette.edgeBorderWidth)
        return ctx.makeImage()!
    }

    // MARK: - 9. Charcoal Folio

    private static func renderCharcoalFolio() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = Palette(
            backTop: RGB(0x363A41),
            backBottom: RGB(0x1C1F24),
            frontTop: RGB(0x494F57),
            frontMid: RGB(0x32363D),
            frontBottom: RGB(0x1F2227),
            highlightGlow: RGB(0xA4AEBC, alpha: 0.16),
            burnish: RGB(0x0D0F12),
            edgeBorder: RGB(0x13151A, alpha: 0.58),
            edgeBorderWidth: 2.0,
            backRimAlpha: 0.22,
            frontTopHighlightAlpha: 0.24,
            frontBorderAlpha: 0.14,
            pebbleOpacity: 0.21,
            useSuedeNap: false,
            peekTint: nil,
            peekBorder: nil
        )

        let front = drawLeatherFolderBase(ctx, palette: palette, seed: 909)
        let redThread = RGB(0xD4443E)
        let slateThread = RGB(0x6D7480)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Muted slate outer perimeter stitch
        drawStitching(ctx, rect: frontInsetRect(26), cornerRadius: 32, color: slateThread, lineWidth: 3.8, dash: [12, 10])

        // Two subtle folio cards tucked at matching diagonal slope inside the pocket
        let diagStart = CGPoint(x: 248, y: folderBottom)
        let diagEnd = CGPoint(x: folderRight + 10, y: 584)
        let slopeAngle = atan2(diagEnd.y - diagStart.y, diagEnd.x - diagStart.x)

        ctx.saveGState()
        ctx.translateBy(x: 618, y: 416)
        ctx.rotate(by: slopeAngle)
        drawPaperSheet(ctx, rect: CGRect(x: -162, y: -64, width: 324, height: 184), tint: RGB(0xECE6DA), corner: 16)
        drawHorizontalRule(ctx, y: 84, xStart: -124, xEnd: -28, color: RGB(0xC93E38, alpha: 0.85), width: 7.0)
        drawHorizontalRule(ctx, y: 52, xStart: -124, xEnd: 88, color: RGB(0x888E99, alpha: 0.36), width: 3.0)
        ctx.restoreGState()

        ctx.saveGState()
        ctx.translateBy(x: 520, y: 344)
        ctx.rotate(by: slopeAngle)
        drawPaperSheet(ctx, rect: CGRect(x: -140, y: -56, width: 280, height: 160), tint: RGB(0x262930), corner: 15)
        drawHorizontalRule(ctx, y: 66, xStart: -102, xEnd: -20, color: RGB(0xD4443E, alpha: 0.90), width: 5.5)
        ctx.restoreGState()

        // Diagonal slate charcoal stitched card pocket sweeping across lower-right
        let pocketPath = CGMutablePath()
        pocketPath.move(to: CGPoint(x: 248, y: folderBottom - 8))
        pocketPath.addLine(to: CGPoint(x: folderRight + 10, y: 584))
        pocketPath.addLine(to: CGPoint(x: folderRight + 10, y: folderBottom - 8))
        pocketPath.closeSubpath()

        drawLeatherPiece(
            ctx,
            path: pocketPath,
            base: RGB(0x3D4148),
            dark: RGB(0x1C1F24),
            highlight: RGB(0x9FA8B6, alpha: 0.18),
            seed: 924,
            pebbleOpacity: 0.22,
            borderColor: RGB(0x111317, alpha: 0.72),
            shadowOffset: CGSize(width: -6, height: 6),
            shadowBlur: 22,
            shadowAlpha: 0.48
        )

        // Crisp dark burnished edge bevel along diagonal pocket lip
        ctx.saveGState()
        ctx.move(to: CGPoint(x: 248, y: folderBottom - 8))
        ctx.addLine(to: CGPoint(x: folderRight + 10, y: 584))
        ctx.setStrokeColor(RGB(0x88909E, alpha: 0.22).cg)
        ctx.setLineWidth(2.6)
        ctx.strokePath()
        ctx.restoreGState()

        // Signature artisanal crimson-red thread stitch hugging the diagonal lip
        let dx = -sin(slopeAngle)
        let dy = cos(slopeAngle)
        let insetDist: CGFloat = -22
        let redStart = CGPoint(x: 328 + dx * insetDist, y: 197 + dy * insetDist)
        let redEnd = CGPoint(x: 910 + dx * insetDist, y: 553 + dy * insetDist)
        drawStitchedLine(ctx, from: redStart, to: redEnd, color: redThread, lineWidth: 4.4, dash: [13, 9])

        // Matching subtle red accent bar tack at upper-left corner of perimeter stitch
        drawStitchedLine(ctx, from: CGPoint(x: folderLeft + 54, y: folderFrontTop - 26), to: CGPoint(x: folderLeft + 114, y: folderFrontTop - 26), color: redThread, lineWidth: 4.6, dash: [14, 0])

        drawFrontInnerBevel(ctx, path: front, topHighlightAlpha: palette.frontTopHighlightAlpha, borderAlpha: palette.frontBorderAlpha)
        ctx.restoreGState()

        drawOuterHairline(ctx, path: front, color: palette.edgeBorder, lineWidth: palette.edgeBorderWidth)
        return ctx.makeImage()!
    }

    // MARK: - 10. Cream Hide

    private static func renderCreamHide() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let palette = Palette(
            backTop: RGB(0xE2D3BA),
            backBottom: RGB(0xC2AA85),
            frontTop: RGB(0xF3E8D5),
            frontMid: RGB(0xE4D4B7),
            frontBottom: RGB(0xCBB48E),
            highlightGlow: RGB(0xFFFFFF, alpha: 0.36),
            burnish: RGB(0x764D26),
            edgeBorder: RGB(0x6C4826, alpha: 0.62),
            edgeBorderWidth: 2.6,
            backRimAlpha: 0.38,
            frontTopHighlightAlpha: 0.45,
            frontBorderAlpha: 0.24,
            pebbleOpacity: 0.14,
            useSuedeNap: false,
            peekTint: nil,
            peekBorder: nil
        )

        let front = drawLeatherFolderBase(ctx, palette: palette, seed: 1010)
        let brownThread = RGB(0x9C6B3C)
        let creamThread = RGB(0xF8ECDA)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Warm tan vegetable-tanned edge burnish halo hugging inside the front lip
        drawBurnishedVignette(ctx, color: RGB(0x6F451E), maxAlpha: 0.28, startFraction: 0.64)

        // Saddle-brown perimeter stitch on the cream body
        drawStitching(ctx, rect: frontInsetRect(26), cornerRadius: 32, color: brownThread, lineWidth: 4.0, dash: [12, 9])

        // Natural saddle-tan leather trim strip across top front lip
        let trimRect = CGRect(x: folderLeft - 6, y: folderFrontTop - 74, width: (folderRight - folderLeft) + 12, height: 82)
        let trimPath = CGPath(rect: trimRect, transform: nil)
        drawLeatherPiece(
            ctx,
            path: trimPath,
            base: RGB(0xC28A52),
            dark: RGB(0x936031),
            highlight: RGB(0xF4CFA0, alpha: 0.26),
            seed: 1024,
            pebbleOpacity: 0.16,
            borderColor: RGB(0x633E1B, alpha: 0.68),
            shadowOffset: CGSize(width: 0, height: -8),
            shadowBlur: 18,
            shadowAlpha: 0.34
        )
        drawStitchedLine(ctx, from: CGPoint(x: folderLeft + 26, y: folderFrontTop - 44), to: CGPoint(x: folderRight - 26, y: folderFrontTop - 44), color: creamThread, lineWidth: 3.8, dash: [12, 9])

        // Centered natural tan pull-tab descending cleanly below the top trim
        let tabRect = CGRect(x: 472, y: 556, width: 80, height: 96)
        let tabPath = roundedTonguePath(rect: tabRect, tipRadius: 34, pointDrop: 6)
        drawLeatherPiece(
            ctx,
            path: tabPath,
            base: RGB(0xBD834B),
            dark: RGB(0x885629),
            highlight: RGB(0xF5D2A3, alpha: 0.28),
            seed: 1031,
            pebbleOpacity: 0.15,
            borderColor: RGB(0x5E3A18, alpha: 0.66),
            shadowOffset: CGSize(width: 0, height: -7),
            shadowBlur: 15,
            shadowAlpha: 0.34
        )
        drawBrassSnap(
            ctx,
            center: CGPoint(x: 512, y: 600),
            radius: 23,
            metalLight: RGB(0xF3D89A),
            metalMid: RGB(0xBF8F44),
            metalDark: RGB(0x6A481A)
        )

        // Delicate botanical hot-stamped emblem on ivory hide
        drawDebossedSymbol(
            ctx,
            name: "leaf.fill",
            center: CGPoint(x: 512, y: 378),
            size: 162,
            weight: .medium,
            inkColor: RGB(0x9C6B3B, alpha: 0.72),
            grooveColor: RGB(0x5B3817, alpha: 0.44),
            rimLight: RGB(0xFFFFFF, alpha: 0.72)
        )

        drawFrontInnerBevel(ctx, path: front, topHighlightAlpha: palette.frontTopHighlightAlpha, borderAlpha: palette.frontBorderAlpha)
        ctx.restoreGState()

        // Prominent crisp burnished hairline outline so Cream Hide pops clearly on light backgrounds
        drawOuterHairline(ctx, path: front, color: palette.edgeBorder, lineWidth: palette.edgeBorderWidth)
        return ctx.makeImage()!
    }

    // MARK: - Shared Leather Folder Base

    private static func drawLeatherFolderBase(_ ctx: CGContext, palette: Palette, seed: UInt64) -> CGPath {
        drawAmbientFolderShadow(ctx)

        let back = folderBackPath()
        let backRect = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom)

        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [palette.backTop, palette.backBottom],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        if palette.useSuedeNap {
            drawSuedeNapTexture(ctx, rect: backRect, seed: seed &+ 3)
        } else {
            drawPebbleLeatherTexture(ctx, rect: backRect, opacity: palette.pebbleOpacity * 0.85, seed: seed &+ 3)
        }
        drawBurnishedVignette(ctx, color: palette.burnish, maxAlpha: 0.30, startFraction: 0.58)
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: palette.backRimAlpha)
        drawOuterHairline(ctx, path: back, color: palette.edgeBorder.alpha(palette.edgeBorder.a * 0.82), lineWidth: palette.edgeBorderWidth * 0.85)

        // Optional peeking parchment stationery tucked inside folder pocket
        if let tint = palette.peekTint {
            let sheetRect = CGRect(x: 146, y: 650, width: 732, height: 108)
            drawPaperSheet(ctx, rect: sheetRect, tint: tint, corner: 22)
            if let border = palette.peekBorder {
                ctx.saveGState()
                ctx.addPath(CGPath(roundedRect: sheetRect, cornerWidth: 22, cornerHeight: 22, transform: nil))
                ctx.setStrokeColor(border.cg)
                ctx.setLineWidth(1.8)
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        let front = folderFrontPath()
        let frontRect = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)
        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [palette.frontTop, palette.frontMid, palette.frontBottom],
            locations: [0.0, 0.52, 1.0],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )

        // Soft upper-left studio light falloff across the hide
        drawRadialGradient(
            ctx,
            colors: [palette.highlightGlow, palette.highlightGlow.alpha(0)],
            center: CGPoint(x: 340, y: 626),
            radius: 560
        )

        if palette.useSuedeNap {
            drawSuedeNapTexture(ctx, rect: frontRect, seed: seed &+ 19)
        } else {
            drawPebbleLeatherTexture(ctx, rect: frontRect, opacity: palette.pebbleOpacity, seed: seed &+ 19)
        }

        // Hand-burnished radial inner vignette around perimeter
        drawBurnishedVignette(ctx, color: palette.burnish, maxAlpha: 0.42, startFraction: 0.52)
        ctx.restoreGState()

        return front
    }

    // MARK: - Leather Surface & Stitch Primitives

    private static func drawBurnishedVignette(_ ctx: CGContext, color: RGB, maxAlpha: CGFloat, startFraction: CGFloat) {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let colors: [CGColor] = [
            color.alpha(0).cg,
            color.alpha(maxAlpha * 0.14).cg,
            color.alpha(maxAlpha * 0.62).cg,
            color.alpha(maxAlpha).cg,
        ]
        let locs: [CGFloat] = [0.0, startFraction, min(0.92, startFraction + 0.28), 1.0]
        guard let grad = CGGradient(colorsSpace: cs, colors: colors as CFArray, locations: locs) else { return }
        ctx.saveGState()
        ctx.drawRadialGradient(
            grad,
            startCenter: CGPoint(x: 512, y: 452),
            startRadius: 0,
            endCenter: CGPoint(x: 512, y: 432),
            endRadius: 560,
            options: [.drawsAfterEndLocation]
        )
        ctx.restoreGState()
    }

    private static func drawSuedeNapTexture(_ ctx: CGContext, rect: CGRect, seed: UInt64) {
        // Soft mottled velvet shading clouds
        ctx.saveGState()
        var s = seed &+ 0x51A7F3C912B5
        for _ in 0..<24 {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let cx = rect.minX + CGFloat((s >> 32) % UInt64(max(1, Int(rect.width))))
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let cy = rect.minY + CGFloat((s >> 32) % UInt64(max(1, Int(rect.height))))
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let rad = 110 + CGFloat((s >> 40) % 140)
            let bright = ((s >> 36) & 1) == 0
            drawRadialGradient(
                ctx,
                colors: [RGB(bright ? 0xFFF3DC : 0x2B1605, alpha: bright ? 0.08 : 0.11), RGB(bright ? 0xFFF3DC : 0x2B1605, alpha: 0)],
                center: CGPoint(x: cx, y: cy),
                radius: rad
            )
        }

        // Fine directional velvet nap micro-fibers
        ctx.setLineWidth(1.4)
        for _ in 0..<900 {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let x = rect.minX + CGFloat((s >> 34) % UInt64(max(1, Int(rect.width))))
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let y = rect.minY + CGFloat((s >> 34) % UInt64(max(1, Int(rect.height))))
            let len = 8 + CGFloat((s >> 50) % 12)
            let dy = CGFloat(Int((s >> 44) % 5) - 2) * 0.9
            let bright = ((s >> 42) & 1) == 0
            ctx.setStrokeColor(RGB(bright ? 0xFFF0D4 : 0x3A1E08, alpha: bright ? 0.075 : 0.09).cg)
            ctx.move(to: CGPoint(x: x, y: y))
            ctx.addLine(to: CGPoint(x: x + len, y: y + dy))
            ctx.strokePath()
        }
        ctx.restoreGState()

        addSubtleNoise(ctx, rect: rect, opacity: 0.16, seed: seed &+ 71, blend: .softLight)
        addSubtleNoise(ctx, rect: rect, opacity: 0.06, seed: seed &+ 137, blend: .overlay)
    }

    private static func drawLeatherPiece(
        _ ctx: CGContext,
        path: CGPath,
        base: RGB,
        dark: RGB,
        highlight: RGB,
        seed: UInt64,
        pebbleOpacity: CGFloat,
        borderColor: RGB,
        shadowOffset: CGSize,
        shadowBlur: CGFloat,
        shadowAlpha: CGFloat
    ) {
        let bounds = path.boundingBoxOfPath
        ctx.saveGState()
        ctx.setShadow(offset: shadowOffset, blur: shadowBlur, color: RGB(0x000000, alpha: shadowAlpha).cg)
        ctx.addPath(path)
        ctx.setFillColor(base.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [base, dark],
            start: CGPoint(x: bounds.midX, y: bounds.maxY),
            end: CGPoint(x: bounds.midX, y: bounds.minY)
        )
        drawRadialGradient(
            ctx,
            colors: [highlight, highlight.alpha(0)],
            center: CGPoint(x: bounds.minX + bounds.width * 0.35, y: bounds.maxY - bounds.height * 0.25),
            radius: max(bounds.width, bounds.height) * 0.78
        )
        if pebbleOpacity > 0 {
            drawPebbleLeatherTexture(ctx, rect: bounds, opacity: pebbleOpacity, seed: seed)
        }
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(borderColor.cg)
        ctx.setLineWidth(2.2)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawSuedePocket(_ ctx: CGContext, path: CGPath, seed: UInt64) {
        let bounds = path.boundingBoxOfPath
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 6), blur: 18, color: RGB(0x3D1F07, alpha: 0.34).cg)
        ctx.addPath(path)
        ctx.setFillColor(RGB(0xAE7643).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xBA824D), RGB(0x9A6334), RGB(0x744720)],
            locations: [0.0, 0.56, 1.0],
            start: CGPoint(x: 512, y: bounds.maxY),
            end: CGPoint(x: 512, y: bounds.minY)
        )
        drawSuedeNapTexture(ctx, rect: bounds, seed: seed)
        drawBurnishedVignette(ctx, color: RGB(0x47260B), maxAlpha: 0.30, startFraction: 0.58)
        ctx.restoreGState()
    }

    private static func drawStitchedPath(_ ctx: CGContext, path: CGPath, color: RGB, lineWidth: CGFloat = 4.0, dash: [CGFloat] = [12, 9]) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.34).cg)
        ctx.setLineWidth(lineWidth + 2.0)
        ctx.setLineCap(.round)
        ctx.setLineDash(phase: 0, lengths: dash)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(lineWidth)
        ctx.setLineCap(.round)
        ctx.setLineDash(phase: 0, lengths: dash)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawStitchedLine(_ ctx: CGContext, from: CGPoint, to: CGPoint, color: RGB, lineWidth: CGFloat = 4.0, dash: [CGFloat] = [12, 9]) {
        let p = CGMutablePath()
        p.move(to: from)
        p.addLine(to: to)
        drawStitchedPath(ctx, path: p, color: color, lineWidth: lineWidth, dash: dash)
    }

    private static func drawDebossedCrease(_ ctx: CGContext, from: CGPoint, to: CGPoint, lightColor: RGB = RGB(0xFFFFFF, alpha: 0.14)) {
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.move(to: from)
        ctx.addLine(to: to)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.36).cg)
        ctx.setLineWidth(2.6)
        ctx.strokePath()

        ctx.move(to: CGPoint(x: from.x, y: from.y - 2.6))
        ctx.addLine(to: CGPoint(x: to.x, y: to.y - 2.6))
        ctx.setStrokeColor(lightColor.cg)
        ctx.setLineWidth(1.5)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawHorizontalRule(_ ctx: CGContext, y: CGFloat, xStart: CGFloat, xEnd: CGFloat, color: RGB, width: CGFloat) {
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(width)
        ctx.move(to: CGPoint(x: xStart, y: y))
        ctx.addLine(to: CGPoint(x: xEnd, y: y))
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawFrontInnerBevel(_ ctx: CGContext, path: CGPath, topHighlightAlpha: CGFloat, borderAlpha: CGFloat) {
        drawFrontLipHighlights(ctx, path: path, topHighlightAlpha: topHighlightAlpha, borderAlpha: borderAlpha)
    }

    private static func drawOuterHairline(_ ctx: CGContext, path: CGPath, color: RGB, lineWidth: CGFloat) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(lineWidth)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - Hardware & Debossed Symbol Primitives

    private static func drawBrassSnap(_ ctx: CGContext, center: CGPoint, radius: CGFloat, metalLight: RGB, metalMid: RGB, metalDark: RGB) {
        let outerR = radius * 1.18
        let outerRect = CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)
        let domeRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)

        // Cast shadow onto leather strap
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 11, color: RGB(0x000000, alpha: 0.52).cg)
        ctx.addEllipse(in: outerRect)
        ctx.setFillColor(metalDark.cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Stamped outer collar ring
        ctx.saveGState()
        ctx.addEllipse(in: outerRect)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [metalLight, metalMid, metalDark],
            start: CGPoint(x: center.x - outerR, y: center.y + outerR),
            end: CGPoint(x: center.x + outerR, y: center.y - outerR)
        )
        ctx.restoreGState()

        // Dark recessed moat between collar and dome
        ctx.saveGState()
        ctx.addEllipse(in: domeRect.insetBy(dx: -2, dy: -2))
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.45).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Domed center cap
        ctx.saveGState()
        ctx.addEllipse(in: domeRect)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [metalLight.blended(with: RGB(0xFFFFFF), amount: 0.42), metalLight, metalMid, metalDark],
            center: CGPoint(x: center.x - radius * 0.28, y: center.y + radius * 0.34),
            radius: radius * 1.48
        )
        ctx.restoreGState()

        // Subtle engraved inner ring
        let ringR = radius * 0.62
        let ringRect = CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2)
        ctx.saveGState()
        ctx.addEllipse(in: ringRect)
        ctx.setStrokeColor(metalDark.alpha(0.42).cg)
        ctx.setLineWidth(1.6)
        ctx.strokePath()
        ctx.addEllipse(in: ringRect.offsetBy(dx: 0, dy: -1.2))
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.26).cg)
        ctx.setLineWidth(1.1)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawBeltHole(_ ctx: CGContext, center: CGPoint, radius: CGFloat) {
        let holeRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        ctx.saveGState()
        ctx.addEllipse(in: holeRect)
        ctx.setFillColor(RGB(0x280E03, alpha: 0.90).cg)
        ctx.fillPath()
        ctx.addEllipse(in: holeRect)
        ctx.setStrokeColor(RGB(0xF6C994, alpha: 0.30).cg)
        ctx.setLineWidth(1.6)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawBuckle(_ ctx: CGContext, center: CGPoint, width: CGFloat, height: CGFloat, metalBase: UInt32) {
        let base = RGB(metalBase)
        let light = base.blended(with: RGB(0xFFF6D9), amount: 0.56)
        let dark = base.blended(with: RGB(0x2D1B06), amount: 0.62)

        let outerRect = CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height)
        let innerRect = outerRect.insetBy(dx: 17, dy: 17)

        let framePath = CGMutablePath()
        framePath.addRoundedRect(in: outerRect, cornerWidth: 22, cornerHeight: 22)
        framePath.addRoundedRect(in: innerRect, cornerWidth: 10, cornerHeight: 10)

        // Frame drop shadow
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 2, height: -9), blur: 18, color: RGB(0x000000, alpha: 0.50).cg)
        ctx.addPath(framePath)
        ctx.setFillColor(base.cg)
        ctx.fillPath(using: .evenOdd)
        ctx.restoreGState()

        // Metallic brushed gradient across frame
        ctx.saveGState()
        ctx.addPath(framePath)
        ctx.clip(using: .evenOdd)
        drawLinearGradient(
            ctx,
            colors: [light, base, dark, base.blended(with: light, amount: 0.28)],
            locations: [0.0, 0.38, 0.72, 1.0],
            start: CGPoint(x: outerRect.minX, y: outerRect.maxY),
            end: CGPoint(x: outerRect.maxX, y: outerRect.minY)
        )
        ctx.restoreGState()

        // Specular bevel strokes
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: outerRect.insetBy(dx: 2, dy: 2), cornerWidth: 20, cornerHeight: 20, transform: nil))
        ctx.setStrokeColor(RGB(0xFFF5D4, alpha: 0.48).cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Prong pin anchored from center-left across inner opening
        let prongRect = CGRect(x: center.x - width * 0.14, y: center.y - 7.5, width: width * 0.68, height: 15)
        let prongPath = CGPath(roundedRect: prongRect, cornerWidth: 7.5, cornerHeight: 7.5, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 5, color: RGB(0x000000, alpha: 0.44).cg)
        ctx.addPath(prongPath)
        ctx.setFillColor(base.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(prongPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [light, base, dark],
            start: CGPoint(x: prongRect.midX, y: prongRect.maxY),
            end: CGPoint(x: prongRect.midX, y: prongRect.minY)
        )
        ctx.restoreGState()
    }

    private static func drawGunmetalCornerBracket(_ ctx: CGContext, isLeft: Bool) {
        let arm: CGFloat = 156
        let band: CGFloat = 46
        let xEdge = isLeft ? folderLeft : folderRight
        let dir: CGFloat = isLeft ? 1 : -1

        let bracket = CGMutablePath()
        bracket.move(to: CGPoint(x: xEdge, y: folderBottom + arm))
        bracket.addLine(to: CGPoint(x: xEdge + dir * band, y: folderBottom + arm))
        bracket.addLine(to: CGPoint(x: xEdge + dir * band, y: folderBottom + band + 22))
        bracket.addQuadCurve(
            to: CGPoint(x: xEdge + dir * (band + 22), y: folderBottom + band),
            control: CGPoint(x: xEdge + dir * band, y: folderBottom + band)
        )
        bracket.addLine(to: CGPoint(x: xEdge + dir * arm, y: folderBottom + band))
        bracket.addLine(to: CGPoint(x: xEdge + dir * arm, y: folderBottom))
        bracket.addLine(to: CGPoint(x: xEdge, y: folderBottom))
        bracket.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: dir * 2, height: 3), blur: 10, color: RGB(0x000000, alpha: 0.62).cg)
        ctx.addPath(bracket)
        ctx.setFillColor(RGB(0x6D737C).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bracket)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xC2C8D1), RGB(0x707680), RGB(0x3D4249), RGB(0x8D949E)],
            locations: [0.0, 0.34, 0.72, 1.0],
            start: CGPoint(x: xEdge, y: folderBottom + arm),
            end: CGPoint(x: xEdge + dir * arm, y: folderBottom)
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bracket)
        ctx.setStrokeColor(RGB(0xE0E5EC, alpha: 0.36).cg)
        ctx.setLineWidth(1.6)
        ctx.strokePath()
        ctx.restoreGState()

        // Countersunk machined silver-gunmetal rivets on each arm
        drawMetallicRivet(ctx, center: CGPoint(x: xEdge + dir * 24, y: folderBottom + arm - 28), radius: 9.0, baseColor: 0xB8C0CA)
        drawMetallicRivet(ctx, center: CGPoint(x: xEdge + dir * (arm - 28), y: folderBottom + 24), radius: 9.0, baseColor: 0xB8C0CA)
    }

    private static func drawGunmetalSidePlate(_ ctx: CGContext, center: CGPoint) {
        let rect = CGRect(x: center.x - 12, y: center.y - 34, width: 24, height: 68)
        let path = CGPath(roundedRect: rect, cornerWidth: 10, cornerHeight: 10, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: RGB(0x000000, alpha: 0.56).cg)
        ctx.addPath(path)
        ctx.setFillColor(RGB(0x7A808A).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xCFD5DE), RGB(0x6D737C), RGB(0x3A3F47)],
            start: CGPoint(x: rect.minX, y: rect.maxY),
            end: CGPoint(x: rect.maxX, y: rect.minY)
        )
        ctx.restoreGState()

        drawMetallicRivet(ctx, center: CGPoint(x: center.x, y: center.y + 16), radius: 5.5, baseColor: 0xBCC4CE)
        drawMetallicRivet(ctx, center: CGPoint(x: center.x, y: center.y - 16), radius: 5.5, baseColor: 0xBCC4CE)
    }

    private static func drawDebossedSymbol(
        _ ctx: CGContext,
        name: String,
        center: CGPoint,
        size: CGFloat,
        weight: NSFont.Weight,
        inkColor: RGB,
        grooveColor: RGB,
        rimLight: RGB
    ) {
        // Upper sunken inner shadow
        drawSFSymbol(
            ctx,
            name: name,
            center: CGPoint(x: center.x, y: center.y + 2.8),
            size: size,
            weight: weight,
            color: grooveColor
        )
        // Main debossed fill + faint bottom catchlight rim
        drawSFSymbol(
            ctx,
            name: name,
            center: center,
            size: size,
            weight: weight,
            color: inkColor,
            highlightColor: rimLight
        )
    }

    // MARK: - Custom Geometry Paths

    private static func frontInsetRect(_ inset: CGFloat) -> CGRect {
        CGRect(
            x: folderLeft + inset,
            y: folderBottom + inset,
            width: (folderRight - folderLeft) - inset * 2,
            height: (folderFrontTop - folderBottom) - inset * 2
        )
    }

    private static func roundedTonguePath(rect: CGRect, tipRadius: CGFloat, pointDrop: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let midX = rect.midX
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + tipRadius))
        p.addQuadCurve(
            to: CGPoint(x: midX, y: rect.minY - pointDrop),
            control: CGPoint(x: rect.maxX, y: rect.minY + tipRadius * 0.12)
        )
        p.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.minY + tipRadius),
            control: CGPoint(x: rect.minX, y: rect.minY + tipRadius * 0.12)
        )
        p.closeSubpath()
        return p
    }

    private static func horizontalTonguePath(startX: CGFloat, endX: CGFloat, bottomY: CGFloat, topY: CGFloat, tipRadius: CGFloat) -> CGPath {
        let midY = (bottomY + topY) / 2
        let p = CGMutablePath()
        p.move(to: CGPoint(x: startX, y: topY))
        p.addLine(to: CGPoint(x: endX - tipRadius, y: topY))
        p.addQuadCurve(to: CGPoint(x: endX, y: midY), control: CGPoint(x: endX - tipRadius * 0.15, y: topY))
        p.addQuadCurve(to: CGPoint(x: endX - tipRadius, y: bottomY), control: CGPoint(x: endX - tipRadius * 0.15, y: bottomY))
        p.addLine(to: CGPoint(x: startX, y: bottomY))
        p.closeSubpath()
        return p
    }

    private static func rightSideTabPath(tipX: CGFloat, endX: CGFloat, bottomY: CGFloat, topY: CGFloat, tipRadius: CGFloat) -> CGPath {
        let midY = (bottomY + topY) / 2
        let p = CGMutablePath()
        p.move(to: CGPoint(x: endX, y: topY))
        p.addLine(to: CGPoint(x: tipX + tipRadius, y: topY))
        p.addQuadCurve(to: CGPoint(x: tipX, y: midY), control: CGPoint(x: tipX, y: topY))
        p.addQuadCurve(to: CGPoint(x: tipX + tipRadius, y: bottomY), control: CGPoint(x: tipX, y: bottomY))
        p.addLine(to: CGPoint(x: endX, y: bottomY))
        p.closeSubpath()
        return p
    }

    private static func espressoFlapPath(sideY: CGFloat, centerY: CGFloat, topExtend: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: folderLeft - 8, y: folderFrontTop + topExtend))
        p.addLine(to: CGPoint(x: folderRight + 8, y: folderFrontTop + topExtend))
        p.addLine(to: CGPoint(x: folderRight + 8, y: sideY))
        p.addCurve(
            to: CGPoint(x: 512, y: centerY),
            control1: CGPoint(x: 782, y: sideY),
            control2: CGPoint(x: 616, y: centerY)
        )
        p.addCurve(
            to: CGPoint(x: folderLeft - 8, y: sideY),
            control1: CGPoint(x: 408, y: centerY),
            control2: CGPoint(x: 242, y: sideY)
        )
        p.closeSubpath()
        return p
    }

    private static func espressoFlapStrokePath(sideY: CGFloat, centerY: CGFloat, insetX: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let leftX = folderLeft + insetX
        let rightX = folderRight - insetX
        p.move(to: CGPoint(x: leftX, y: folderFrontTop - 22))
        p.addLine(to: CGPoint(x: leftX, y: sideY))
        p.addCurve(
            to: CGPoint(x: 512, y: centerY),
            control1: CGPoint(x: 248, y: sideY),
            control2: CGPoint(x: 412, y: centerY)
        )
        p.addCurve(
            to: CGPoint(x: rightX, y: sideY),
            control1: CGPoint(x: 612, y: centerY),
            control2: CGPoint(x: 776, y: sideY)
        )
        p.addLine(to: CGPoint(x: rightX, y: folderFrontTop - 22))
        return p
    }

    private static func scoopedPocketPath(sideY: CGFloat, dipY: CGFloat, bottomY: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: folderLeft - 6, y: sideY))
        p.addLine(to: CGPoint(x: 256, y: sideY))
        p.addCurve(
            to: CGPoint(x: 512, y: dipY),
            control1: CGPoint(x: 348, y: sideY),
            control2: CGPoint(x: 410, y: dipY)
        )
        p.addCurve(
            to: CGPoint(x: 768, y: sideY),
            control1: CGPoint(x: 614, y: dipY),
            control2: CGPoint(x: 676, y: sideY)
        )
        p.addLine(to: CGPoint(x: folderRight + 6, y: sideY))
        p.addLine(to: CGPoint(x: folderRight + 6, y: bottomY))
        p.addLine(to: CGPoint(x: folderLeft - 6, y: bottomY))
        p.closeSubpath()
        return p
    }

    private static func scoopedPocketLipPath(sideY: CGFloat, dipY: CGFloat, insetX: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: folderLeft + insetX, y: sideY))
        p.addLine(to: CGPoint(x: 256, y: sideY))
        p.addCurve(
            to: CGPoint(x: 512, y: dipY),
            control1: CGPoint(x: 348, y: sideY),
            control2: CGPoint(x: 410, y: dipY)
        )
        p.addCurve(
            to: CGPoint(x: 768, y: sideY),
            control1: CGPoint(x: 614, y: dipY),
            control2: CGPoint(x: 676, y: sideY)
        )
        p.addLine(to: CGPoint(x: folderRight - insetX, y: sideY))
        return p
    }
}
