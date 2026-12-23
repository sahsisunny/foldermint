import AppKit
import CoreGraphics
import Foundation

enum NorseMythPack {
    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packID = "pack-norse-myth"
        let category = "Norse Myth"
        let folderDir = resourcesDir.appendingPathComponent("IconPacks/NorseMyth")

        let specs: [(id: String, name: String, draw: () -> CGImage)] = [
            ("norse-hammer", "Forged Hammer", renderForgedHammer),
            ("norse-tree", "World Tree", renderWorldTree),
            ("norse-runestone", "Runestone", renderRunestone),
            ("norse-shield", "Oak Shield", renderOakShield),
            ("norse-knot", "Valkyrie Knot", renderValkyrieKnot),
            ("norse-raven", "Twin Ravens", renderTwinRavens),
            ("norse-aurora", "Nordic Sky", renderNordicSky),
            ("norse-axe", "Frost Axe", renderFrostAxe),
            ("norse-horn", "Mead Horn", renderMeadHorn),
            ("norse-compass", "Wayfinder", renderWayfinder),
        ]

        var icons: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for item in specs {
            let image = item.draw()
            let fileURL = folderDir.appendingPathComponent("\(item.id).png")
            try savePNG(image, to: fileURL)

            let spec = IconSpec(
                id: item.id,
                name: item.name,
                category: category,
                packID: packID,
                imagePath: "IconPacks/NorseMyth/\(item.id).png",
                isPaid: true
            )
            icons.append(spec)
            rendered.append((item.id, image))
            byID[item.id] = image
        }

        let coverImages = [
            byID["norse-runestone"],
            byID["norse-hammer"],
            byID["norse-tree"],
        ].compactMap { $0 }

        let cover = renderCover(
            bgTop: 0x162430,
            bgBottom: 0x091016,
            accentGlow: 0x45B5A8,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("norse-myth-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: "Norse Myth",
            description: "Ten forged, rune-carved folders inspired by frost iron, oak shields, ravens, runestones, and the World Tree.",
            coverImagePath: "IconPacks/Covers/norse-myth-cover.png",
            isPaid: true,
            sortOrder: 18
        )

        return PackOutput(pack: pack, icons: icons, rendered: rendered)
    }

    // MARK: - Shared Layout & Folder Base

    private static let center = CGPoint(x: 512, y: 432)
    private static let frontRect = CGRect(
        x: folderLeft,
        y: folderBottom,
        width: folderRight - folderLeft,
        height: folderFrontTop - folderBottom
    )

    private static func makeNorseFolder(
        backTop: RGB,
        backBottom: RGB,
        frontTop: RGB,
        frontBottom: RGB,
        insertTop: RGB? = nil,
        insertBottom: RGB? = nil,
        insertBorder: RGB? = nil,
        isLight: Bool = false,
        backRimAlpha: CGFloat = 0.22,
        frontTopHighlightAlpha: CGFloat = 0.34,
        frontBorderAlpha: CGFloat = 0.16,
        noiseOpacity: CGFloat = 0.055,
        noiseSeed: UInt64 = 901,
        decorateBack: ((CGContext, CGPath) -> Void)? = nil,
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
            colors: [backTop, backBottom],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        addSubtleNoise(ctx, rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom), opacity: noiseOpacity * 0.8, seed: noiseSeed)
        decorateBack?(ctx, back)
        ctx.restoreGState()

        if isLight {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        } else {
            drawBackLipRim(ctx, path: back, alpha: backRimAlpha)
        }

        // Forged metal / slate / parchment peeking insert
        if let it = insertTop {
            let ib = insertBottom ?? it.blended(with: RGB(0x000000), amount: 0.20)
            let sheetRect = CGRect(x: 118, y: folderFrontTop - 78, width: 788, height: 122)
            let sheetPath = CGPath(roundedRect: sheetRect, cornerWidth: 22, cornerHeight: 22, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 14, color: RGB(0x000000, alpha: 0.22).cg)
            ctx.addPath(sheetPath)
            ctx.setFillColor(it.cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(sheetPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [it, ib],
                start: CGPoint(x: sheetRect.midX, y: sheetRect.maxY),
                end: CGPoint(x: sheetRect.midX, y: sheetRect.minY)
            )
            ctx.restoreGState()

            if let border = insertBorder {
                ctx.saveGState()
                ctx.addPath(sheetPath)
                ctx.setStrokeColor(border.cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        drawFrontDropShadow(ctx, front: front)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [frontTop, frontBottom],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        addSubtleNoise(ctx, rect: frontRect, opacity: noiseOpacity, seed: noiseSeed &+ 41)
        decorateFront(ctx, front)
        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: frontTopHighlightAlpha, borderAlpha: isLight ? 0.0 : frontBorderAlpha)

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

    private static func drawWoodGrain(_ ctx: CGContext, rect: CGRect, seed: UInt64, darkAlpha: CGFloat = 0.20, lightAlpha: CGFloat = 0.07) {
        ctx.saveGState()
        var s = seed &+ 0x9E3779B9
        var x = rect.minX + 10
        while x < rect.maxX {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            let drift = CGFloat((s >> 48) % 14) - 7
            let isLight = ((s >> 40) & 3) == 0
            ctx.move(to: CGPoint(x: x, y: rect.minY))
            ctx.addCurve(
                to: CGPoint(x: x + drift, y: rect.maxY),
                control1: CGPoint(x: x + drift * 1.4, y: rect.minY + rect.height * 0.35),
                control2: CGPoint(x: x - drift * 0.9, y: rect.minY + rect.height * 0.72)
            )
            ctx.setStrokeColor(RGB(isLight ? 0xFFFFFF : 0x000000, alpha: isLight ? lightAlpha : darkAlpha).cg)
            ctx.setLineWidth(isLight ? 1.4 : 2.2)
            ctx.strokePath()
            x += 14 + CGFloat((s >> 52) % 14)
        }
        ctx.restoreGState()
    }

    private static func drawHammeredDimples(_ ctx: CGContext, rect: CGRect, seed: UInt64, opacity: CGFloat = 0.14) {
        ctx.saveGState()
        var s = seed &+ 0xA5A5A5A5
        let step: CGFloat = 46
        var y = rect.minY
        while y < rect.maxY {
            var x = rect.minX
            while x < rect.maxX {
                s = s &* 6364136223846793005 &+ 1442695040888963407
                let ox = CGFloat((s >> 44) % 24) - 12
                let oy = CGFloat((s >> 36) % 24) - 12
                let rw = 22 + CGFloat((s >> 50) % 16)
                let rh = 18 + CGFloat((s >> 54) % 12)
                let bright = ((s >> 32) & 1) == 0
                ctx.addEllipse(in: CGRect(x: x + ox, y: y + oy, width: rw, height: rh))
                ctx.setFillColor(RGB(bright ? 0xFFFFFF : 0x000000, alpha: opacity * (bright ? 0.36 : 0.48)).cg)
                ctx.fillPath()
                x += step
            }
            y += step
        }
        ctx.restoreGState()
    }

    private static func drawCornerRivets(_ ctx: CGContext, inset: CGFloat = 44, radius: CGFloat = 12, color: UInt32 = 0x7A848E) {
        let pts = [
            CGPoint(x: folderLeft + inset, y: folderFrontTop - inset),
            CGPoint(x: folderRight - inset, y: folderFrontTop - inset),
            CGPoint(x: folderLeft + inset, y: folderBottom + inset),
            CGPoint(x: folderRight - inset, y: folderBottom + inset),
        ]
        for pt in pts {
            drawMetallicRivet(ctx, center: pt, radius: radius, baseColor: color)
        }
    }

    // Draws an original symmetric geometric rune inside a box centered at `origin` with height `h`
    private static func drawOriginalRune(_ ctx: CGContext, variant: Int, center: CGPoint, height: CGFloat, color: RGB, lineWidth: CGFloat) {
        let hh = height * 0.5
        let hw = height * 0.28
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(lineWidth)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // Central stave
        ctx.move(to: CGPoint(x: 0, y: -hh))
        ctx.addLine(to: CGPoint(x: 0, y: hh))

        switch variant % 5 {
        case 0:
            // Twin chevron diamond
            ctx.move(to: CGPoint(x: 0, y: hh * 0.85))
            ctx.addLine(to: CGPoint(x: hw, y: hh * 0.20))
            ctx.addLine(to: CGPoint(x: 0, y: -hh * 0.30))
            ctx.addLine(to: CGPoint(x: -hw, y: hh * 0.20))
            ctx.closePath()
        case 1:
            // Stepped peak rune
            ctx.move(to: CGPoint(x: -hw, y: hh * 0.42))
            ctx.addLine(to: CGPoint(x: 0, y: hh * 0.92))
            ctx.addLine(to: CGPoint(x: hw, y: hh * 0.42))
            ctx.move(to: CGPoint(x: -hw * 0.85, y: -hh * 0.15))
            ctx.addLine(to: CGPoint(x: hw * 0.85, y: hh * 0.18))
        case 2:
            // Balanced twin forks
            ctx.move(to: CGPoint(x: 0, y: 0))
            ctx.addLine(to: CGPoint(x: hw, y: hh * 0.65))
            ctx.move(to: CGPoint(x: 0, y: 0))
            ctx.addLine(to: CGPoint(x: -hw, y: hh * 0.65))
            ctx.move(to: CGPoint(x: 0, y: -hh * 0.20))
            ctx.addLine(to: CGPoint(x: hw * 0.82, y: -hh * 0.72))
            ctx.move(to: CGPoint(x: 0, y: -hh * 0.20))
            ctx.addLine(to: CGPoint(x: -hw * 0.82, y: -hh * 0.72))
        case 3:
            // Hourglass forge mark
            ctx.move(to: CGPoint(x: -hw, y: hh * 0.65))
            ctx.addLine(to: CGPoint(x: hw, y: -hh * 0.65))
            ctx.move(to: CGPoint(x: hw, y: hh * 0.65))
            ctx.addLine(to: CGPoint(x: -hw, y: -hh * 0.65))
            ctx.move(to: CGPoint(x: -hw, y: hh * 0.65))
            ctx.addLine(to: CGPoint(x: hw, y: hh * 0.65))
        default:
            // Shielded double bar
            ctx.move(to: CGPoint(x: -hw * 0.9, y: hh * 0.45))
            ctx.addLine(to: CGPoint(x: hw * 0.9, y: hh * 0.15))
            ctx.move(to: CGPoint(x: -hw * 0.9, y: -hh * 0.15))
            ctx.addLine(to: CGPoint(x: hw * 0.9, y: -hh * 0.45))
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 1. Forged Hammer (norse-hammer)

    private static func renderForgedHammer() -> CGImage {
        makeNorseFolder(
            backTop: RGB(0x3B444E),
            backBottom: RGB(0x1E2329),
            frontTop: RGB(0x343C46),
            frontBottom: RGB(0x191E24),
            insertTop: RGB(0x8FA0B0),
            insertBottom: RGB(0x4E5B68),
            insertBorder: RGB(0xB8C7D6, alpha: 0.34),
            frontTopHighlightAlpha: 0.30,
            noiseOpacity: 0.06,
            noiseSeed: 201
        ) { ctx, _ in
            drawHammeredDimples(ctx, rect: frontRect, seed: 301, opacity: 0.14)
            drawCornerRivets(ctx, inset: 46, radius: 11, color: 0x76828E)

            // Cold steel rim halo behind hammer
            drawRadialGradient(
                ctx,
                colors: [RGB(0x88C8E0, alpha: 0.24), RGB(0x466078, alpha: 0.10), RGB(0x191E24, alpha: 0.0)],
                center: CGPoint(x: 512, y: 468),
                radius: 260
            )

            // Robust ash wood handle (positioned below head)
            let handleRect = CGRect(x: 486, y: 222, width: 52, height: 226)
            let handlePath = CGPath(roundedRect: handleRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x000000, alpha: 0.45).cg)
            ctx.addPath(handlePath)
            ctx.setFillColor(RGB(0x5B3D28).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(handlePath)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0x3F2818), RGB(0x785236), RGB(0x4C311E)], start: CGPoint(x: 486, y: 340), end: CGPoint(x: 538, y: 340))
            // Diagonal leather wrap bands
            ctx.setStrokeColor(RGB(0x2B1A10, alpha: 0.72).cg)
            ctx.setLineWidth(10.0)
            for wy in stride(from: CGFloat(262), through: CGFloat(390), by: 28) {
                ctx.move(to: CGPoint(x: 480, y: wy))
                ctx.addLine(to: CGPoint(x: 544, y: wy + 18))
            }
            ctx.strokePath()
            ctx.restoreGState()

            // Forged iron pommel cap & ring at bottom
            let pommel = CGRect(x: 478, y: 204, width: 68, height: 28)
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: pommel, cornerWidth: 8, cornerHeight: 8, transform: nil))
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0x98A8B6), RGB(0x485460)], start: CGPoint(x: 478, y: 218), end: CGPoint(x: 546, y: 218))
            ctx.restoreGState()

            // Iron collar where handle meets hammer head
            let collar = CGRect(x: 476, y: 404, width: 72, height: 26)
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: collar, cornerWidth: 6, cornerHeight: 6, transform: nil))
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xA8B6C4), RGB(0x4D5964)], start: CGPoint(x: 476, y: 417), end: CGPoint(x: 548, y: 417))
            ctx.restoreGState()

            // Heavy chamfered smith/stone hammer head (original symmetric bevel proportions)
            let head = CGMutablePath()
            head.move(to: CGPoint(x: 344, y: 586))
            head.addLine(to: CGPoint(x: 680, y: 586))
            head.addLine(to: CGPoint(x: 716, y: 548))
            head.addLine(to: CGPoint(x: 716, y: 458))
            head.addLine(to: CGPoint(x: 680, y: 422))
            head.addLine(to: CGPoint(x: 344, y: 422))
            head.addLine(to: CGPoint(x: 308, y: 458))
            head.addLine(to: CGPoint(x: 308, y: 548))
            head.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 24, color: RGB(0x000000, alpha: 0.55).cg)
            ctx.addPath(head)
            ctx.setFillColor(RGB(0x6D7B88).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(head)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xBCC9D6), RGB(0x6F7E8D), RGB(0x3D4854)],
                start: CGPoint(x: 340, y: 586),
                end: CGPoint(x: 680, y: 422)
            )
            drawHammeredDimples(ctx, rect: CGRect(x: 308, y: 422, width: 408, height: 164), seed: 444, opacity: 0.16)

            // Diagonal forged steel glint stripe
            let glint = CGMutablePath()
            glint.move(to: CGPoint(x: 416, y: 590))
            glint.addLine(to: CGPoint(x: 486, y: 590))
            glint.addLine(to: CGPoint(x: 396, y: 418))
            glint.addLine(to: CGPoint(x: 334, y: 418))
            glint.closeSubpath()
            ctx.addPath(glint)
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.16).cg)
            ctx.fillPath()

            // Inner beveled stone-steel face rectangle
            let innerFace = CGRect(x: 368, y: 452, width: 288, height: 104)
            let innerPath = CGPath(roundedRect: innerFace, cornerWidth: 10, cornerHeight: 10, transform: nil)
            ctx.addPath(innerPath)
            ctx.setStrokeColor(RGB(0x28323C, alpha: 0.65).cg)
            ctx.setLineWidth(4.0)
            ctx.strokePath()

            // Etched original frost-cyan chevron rune triplet across center
            drawOriginalRune(ctx, variant: 0, center: CGPoint(x: 512, y: 504), height: 68, color: RGB(0xA8E2F4, alpha: 0.90), lineWidth: 5.5)
            drawOriginalRune(ctx, variant: 4, center: CGPoint(x: 422, y: 504), height: 48, color: RGB(0xA8E2F4, alpha: 0.62), lineWidth: 4.0)
            drawOriginalRune(ctx, variant: 4, center: CGPoint(x: 602, y: 504), height: 48, color: RGB(0xA8E2F4, alpha: 0.62), lineWidth: 4.0)
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(head)
            ctx.setStrokeColor(RGB(0xDCE8F4, alpha: 0.55).cg)
            ctx.setLineWidth(2.6)
            ctx.strokePath()
            ctx.restoreGState()

            // Top flat cap stud
            let stud = CGRect(x: 488, y: 586, width: 48, height: 18)
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: stud, cornerWidth: 6, cornerHeight: 6, transform: nil))
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xC8D4E0), RGB(0x525F6C)], start: CGPoint(x: 488, y: 604), end: CGPoint(x: 536, y: 586))
            ctx.restoreGState()
        }
    }

    // MARK: - 2. World Tree (norse-tree)

    private static func renderWorldTree() -> CGImage {
        makeNorseFolder(
            backTop: RGB(0x164442),
            backBottom: RGB(0x092424),
            frontTop: RGB(0x133B3A),
            frontBottom: RGB(0x071C1C),
            insertTop: RGB(0xD8C698),
            insertBottom: RGB(0x8E7D54),
            insertBorder: RGB(0xEDE0BC, alpha: 0.34),
            frontTopHighlightAlpha: 0.28,
            noiseOpacity: 0.044,
            noiseSeed: 202
        ) { ctx, _ in
            // Glowing emerald-gold aura behind tree canopy
            drawRadialGradient(
                ctx,
                colors: [RGB(0x78D8B8, alpha: 0.36), RGB(0xE8C87A, alpha: 0.14), RGB(0x071C1C, alpha: 0.0)],
                center: CGPoint(x: 512, y: 454),
                radius: 268
            )

            // Carved enclosing circular stone-gold ring
            let ringR: CGFloat = 204
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2))
            ctx.setStrokeColor(RGB(0xDFC484, alpha: 0.65).cg)
            ctx.setLineWidth(10.0)
            ctx.strokePath()
            ctx.addEllipse(in: CGRect(x: center.x - (ringR - 14), y: center.y - (ringR - 14), width: (ringR - 14) * 2, height: (ringR - 14) * 2))
            ctx.setStrokeColor(RGB(0x78D8B8, alpha: 0.30).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Intertwined roots spreading gracefully below
            ctx.saveGState()
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            let rootCurves: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (512, 344, 464, 304, 376, 294),
                (512, 344, 560, 304, 648, 294),
                (512, 344, 472, 282, 412, 258),
                (512, 344, 552, 282, 612, 258),
                (512, 336, 496, 278, 468, 240),
                (512, 336, 528, 278, 556, 240),
            ]
            for (sx, sy, cx, cy, ex, ey) in rootCurves {
                ctx.move(to: CGPoint(x: sx, y: sy))
                ctx.addQuadCurve(to: CGPoint(x: ex, y: ey), control: CGPoint(x: cx, y: cy))
            }
            ctx.setStrokeColor(RGB(0xE8CE8E, alpha: 0.88).cg)
            ctx.setLineWidth(9.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Sweeping braided golden trunk & arching boughs
            let branchPairs: [(CGPoint, CGPoint, CGPoint, CGFloat)] = [
                (CGPoint(x: 506, y: 454), CGPoint(x: 416, y: 472), CGPoint(x: 344, y: 458), 9.0),
                (CGPoint(x: 518, y: 454), CGPoint(x: 608, y: 472), CGPoint(x: 680, y: 458), 9.0),
                (CGPoint(x: 508, y: 468), CGPoint(x: 424, y: 526), CGPoint(x: 368, y: 514), 8.0),
                (CGPoint(x: 516, y: 468), CGPoint(x: 600, y: 526), CGPoint(x: 656, y: 514), 8.0),
                (CGPoint(x: 510, y: 486), CGPoint(x: 456, y: 556), CGPoint(x: 422, y: 572), 7.0),
                (CGPoint(x: 514, y: 486), CGPoint(x: 568, y: 556), CGPoint(x: 602, y: 572), 7.0),
                (CGPoint(x: 512, y: 492), CGPoint(x: 512, y: 554), CGPoint(x: 512, y: 598), 7.5),
            ]

            ctx.saveGState()
            ctx.setLineCap(.round)
            for (sPt, cPt, ePt, w) in branchPairs {
                ctx.move(to: sPt)
                ctx.addQuadCurve(to: ePt, control: cPt)
                ctx.setStrokeColor(RGB(0xF0D898).cg)
                ctx.setLineWidth(w)
                ctx.strokePath()
            }
            ctx.restoreGState()

            // Intertwined twisted trunk
            ctx.saveGState()
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 498, y: 336))
            ctx.addCurve(to: CGPoint(x: 512, y: 494), control1: CGPoint(x: 530, y: 386), control2: CGPoint(x: 492, y: 438))
            ctx.setStrokeColor(RGB(0xD8B468).cg)
            ctx.setLineWidth(18.0)
            ctx.strokePath()

            ctx.move(to: CGPoint(x: 526, y: 336))
            ctx.addCurve(to: CGPoint(x: 512, y: 494), control1: CGPoint(x: 494, y: 386), control2: CGPoint(x: 532, y: 438))
            ctx.setStrokeColor(RGB(0xF7E4AC).cg)
            ctx.setLineWidth(12.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Luminous emerald-mint leaf clusters at bough ends
            let leaves: [(CGFloat, CGFloat, CGFloat, RGB)] = [
                (512, 594, 24, RGB(0xA6F2D4)),
                (428, 566, 20, RGB(0x7FE2BC)),
                (596, 566, 20, RGB(0x7FE2BC)),
                (372, 514, 20, RGB(0x64CAA4)),
                (652, 514, 20, RGB(0x64CAA4)),
                (348, 456, 17, RGB(0x7DE2BD)),
                (676, 456, 17, RGB(0x7DE2BD)),
                (466, 526, 18, RGB(0xB8F5DC)),
                (558, 526, 18, RGB(0xB8F5DC)),
                (424, 488, 16, RGB(0x90EAC8)),
                (600, 488, 16, RGB(0x90EAC8)),
                (512, 536, 20, RGB(0xDDFCEB)),
            ]
            for (lx, ly, lr, col) in leaves {
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: 12, color: col.alpha(0.55).cg)
                ctx.addEllipse(in: CGRect(x: lx - lr, y: ly - lr * 0.72, width: lr * 2, height: lr * 1.44))
                ctx.setFillColor(col.alpha(0.88).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }

            // Tiny suspended dew/star sparks
            for (sx, sy, sr) in [(462, 608, 4.5), (562, 608, 4.5), (388, 408, 4), (636, 408, 4), (512, 266, 5)] as [(CGFloat, CGFloat, CGFloat)] {
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2))
                ctx.setFillColor(RGB(0xFFF3C6, alpha: 0.85).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }
        }
    }

    // MARK: - 3. Runestone (norse-runestone)

    private static func renderRunestone() -> CGImage {
        makeNorseFolder(
            backTop: RGB(0x3B454F),
            backBottom: RGB(0x1E252C),
            frontTop: RGB(0x323C46),
            frontBottom: RGB(0x181E24),
            insertTop: RGB(0x7DA8BC),
            insertBottom: RGB(0x3E5A6A),
            insertBorder: RGB(0xA6DCEF, alpha: 0.36),
            frontTopHighlightAlpha: 0.28,
            noiseOpacity: 0.085,
            noiseSeed: 203
        ) { ctx, _ in
            // Cold ice-cyan glow rising from carved runes
            drawRadialGradient(
                ctx,
                colors: [RGB(0x6CE4FA, alpha: 0.34), RGB(0x287898, alpha: 0.14), RGB(0x181E24, alpha: 0.0)],
                center: CGPoint(x: 512, y: 444),
                radius: 265
            )

            // Carved standing granite monolith slab
            let slab = CGMutablePath()
            slab.move(to: CGPoint(x: 356, y: 214))
            slab.addLine(to: CGPoint(x: 342, y: 468))
            slab.addLine(to: CGPoint(x: 382, y: 602))
            slab.addLine(to: CGPoint(x: 512, y: 646))
            slab.addLine(to: CGPoint(x: 642, y: 602))
            slab.addLine(to: CGPoint(x: 682, y: 468))
            slab.addLine(to: CGPoint(x: 668, y: 214))
            slab.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x000000, alpha: 0.55).cg)
            ctx.addPath(slab)
            ctx.setFillColor(RGB(0x46515C).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(slab)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0x5E6B78), RGB(0x3D4852), RGB(0x262D34)],
                start: CGPoint(x: 360, y: 646),
                end: CGPoint(x: 664, y: 214)
            )
            addSubtleNoise(ctx, rect: CGRect(x: 340, y: 214, width: 344, height: 432), opacity: 0.14, seed: 505)

            // Subtle weathered stone fissure lines
            ctx.setStrokeColor(RGB(0x161B20, alpha: 0.55).cg)
            ctx.setLineWidth(2.6)
            ctx.move(to: CGPoint(x: 382, y: 602)); ctx.addLine(to: CGPoint(x: 422, y: 544)); ctx.addLine(to: CGPoint(x: 404, y: 518))
            ctx.move(to: CGPoint(x: 668, y: 318)); ctx.addLine(to: CGPoint(x: 618, y: 342))
            ctx.strokePath()

            // Engraved geometric oval ribbon border inside monolith
            let bandRect = CGRect(x: 392, y: 264, width: 240, height: 326)
            ctx.addPath(CGPath(roundedRect: bandRect, cornerWidth: 120, cornerHeight: 120, transform: nil))
            ctx.setStrokeColor(RGB(0x1E262E, alpha: 0.80).cg)
            ctx.setLineWidth(12.0)
            ctx.strokePath()

            ctx.addPath(CGPath(roundedRect: bandRect, cornerWidth: 120, cornerHeight: 120, transform: nil))
            ctx.setStrokeColor(RGB(0x7DE4FA, alpha: 0.62).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Monolith chiseled bevel rim
            ctx.saveGState()
            ctx.addPath(slab)
            ctx.setStrokeColor(RGB(0x9BAAB8, alpha: 0.36).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Vertical glowing ice-cyan original angular runes
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 16, color: RGB(0x52D8FA, alpha: 0.85).cg)
            drawOriginalRune(ctx, variant: 1, center: CGPoint(x: 512, y: 506), height: 84, color: RGB(0xC2F4FF), lineWidth: 7.0)
            drawOriginalRune(ctx, variant: 0, center: CGPoint(x: 512, y: 402), height: 78, color: RGB(0x98ECFF), lineWidth: 7.0)
            drawOriginalRune(ctx, variant: 2, center: CGPoint(x: 512, y: 312), height: 64, color: RGB(0x7AE4FC), lineWidth: 6.5)
            ctx.restoreGState()
        }
    }

    // MARK: - 4. Oak Shield (norse-shield)

    private static func renderOakShield() -> CGImage {
        makeNorseFolder(
            backTop: RGB(0x5B3C26),
            backBottom: RGB(0x342014),
            frontTop: RGB(0x4E3220),
            frontBottom: RGB(0x28180E),
            insertTop: RGB(0x9CA6B0),
            insertBottom: RGB(0x565F68),
            insertBorder: RGB(0xCCD4DC, alpha: 0.32),
            frontTopHighlightAlpha: 0.28,
            noiseOpacity: 0.055,
            noiseSeed: 204
        ) { ctx, _ in
            // Weathered vertical oak plank seams on folder front
            drawWoodGrain(ctx, rect: frontRect, seed: 604, darkAlpha: 0.24, lightAlpha: 0.06)
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0x160C06, alpha: 0.50).cg)
            ctx.setLineWidth(3.0)
            for px in [238, 375, 512, 649, 786] as [CGFloat] {
                ctx.move(to: CGPoint(x: px, y: folderBottom))
                ctx.addLine(to: CGPoint(x: px, y: folderFrontTop))
            }
            ctx.strokePath()
            ctx.restoreGState()

            let shieldR: CGFloat = 198
            let innerShieldR: CGFloat = 172

            // Outer forged iron rim shadow
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 26, color: RGB(0x000000, alpha: 0.55).cg)
            ctx.addEllipse(in: CGRect(x: center.x - shieldR, y: center.y - shieldR, width: shieldR * 2, height: shieldR * 2))
            ctx.setFillColor(RGB(0x646E78).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Alternating painted oak wedges inside shield
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: center.x - innerShieldR, y: center.y - innerShieldR, width: innerShieldR * 2, height: innerShieldR * 2))
            ctx.clip()

            for i in 0..<8 {
                let startA = CGFloat(i) * (CGFloat.pi / 4)
                let endA = startA + CGFloat.pi / 4
                let wedge = CGMutablePath()
                wedge.move(to: center)
                wedge.addArc(center: center, radius: innerShieldR + 4, startAngle: startA, endAngle: endA, clockwise: false)
                wedge.closeSubpath()
                ctx.addPath(wedge)
                let isDarkRed = (i % 2 == 0)
                ctx.setFillColor(RGB(isDarkRed ? 0x6E2722 : 0x354B4A).cg)
                ctx.fillPath()
            }

            // Vertical oak plank lines across the painted face
            drawWoodGrain(ctx, rect: CGRect(x: center.x - innerShieldR, y: center.y - innerShieldR, width: innerShieldR * 2, height: innerShieldR * 2), seed: 707, darkAlpha: 0.26, lightAlpha: 0.08)
            ctx.setStrokeColor(RGB(0x1C110A, alpha: 0.48).cg)
            ctx.setLineWidth(3.0)
            for dx in [-112, -56, 0, 56, 112] as [CGFloat] {
                ctx.move(to: CGPoint(x: center.x + dx, y: center.y - innerShieldR))
                ctx.addLine(to: CGPoint(x: center.x + dx, y: center.y + innerShieldR))
            }
            ctx.strokePath()

            // Soft vignette shading along shield face
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF, alpha: 0.14), RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.34)],
                center: CGPoint(x: center.x - 42, y: center.y + 46),
                radius: innerShieldR * 1.15
            )
            ctx.restoreGState()

            // Forged iron rim band
            ctx.saveGState()
            let rim = CGMutablePath()
            rim.addEllipse(in: CGRect(x: center.x - shieldR, y: center.y - shieldR, width: shieldR * 2, height: shieldR * 2))
            rim.addEllipse(in: CGRect(x: center.x - innerShieldR, y: center.y - innerShieldR, width: innerShieldR * 2, height: innerShieldR * 2))
            ctx.addPath(rim)
            ctx.clip(using: .evenOdd)
            drawLinearGradient(
                ctx,
                colors: [RGB(0xAAB4BE), RGB(0x525B64), RGB(0x2B3036), RGB(0x7E8994)],
                start: CGPoint(x: center.x - shieldR, y: center.y + shieldR),
                end: CGPoint(x: center.x + shieldR, y: center.y - shieldR)
            )
            ctx.restoreGState()

            // 12 evenly spaced steel rim rivets
            for i in 0..<12 {
                let a = CGFloat(i) * (CGFloat.pi * 2 / 12)
                let rr = (shieldR + innerShieldR) * 0.5
                drawMetallicRivet(ctx, center: CGPoint(x: center.x + cos(a) * rr, y: center.y + sin(a) * rr), radius: 7.5, baseColor: 0x8C96A0)
            }

            // Central domed steel boss & flange
            let flangeR: CGFloat = 68
            let domeR: CGFloat = 48
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: RGB(0x000000, alpha: 0.48).cg)
            ctx.addEllipse(in: CGRect(x: center.x - flangeR, y: center.y - flangeR, width: flangeR * 2, height: flangeR * 2))
            ctx.setFillColor(RGB(0x5A646E).cg)
            ctx.fillPath()
            ctx.restoreGState()

            for i in 0..<6 {
                let a = CGFloat(i) * (CGFloat.pi / 3)
                drawMetallicRivet(ctx, center: CGPoint(x: center.x + cos(a) * 58, y: center.y + sin(a) * 58), radius: 5.5, baseColor: 0x9CA6B0)
            }

            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: center.x - domeR, y: center.y - domeR, width: domeR * 2, height: domeR * 2))
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xEFF4F8), RGB(0x9BA6B2), RGB(0x3D464E), RGB(0x22272C)],
                center: CGPoint(x: center.x - 14, y: center.y + 16),
                radius: domeR * 1.45
            )
            ctx.restoreGState()
        }
    }

    // MARK: - 5. Valkyrie Knot (norse-knot)

    private static func renderValkyrieKnot() -> CGImage {
        makeNorseFolder(
            backTop: RGB(0x473322),
            backBottom: RGB(0x24180F),
            frontTop: RGB(0x3B2A1B),
            frontBottom: RGB(0x1C120B),
            insertTop: RGB(0xD8AA6C),
            insertBottom: RGB(0x886234),
            insertBorder: RGB(0xF0CCA0, alpha: 0.34),
            frontTopHighlightAlpha: 0.28,
            noiseOpacity: 0.055,
            noiseSeed: 205
        ) { ctx, _ in
            drawHammeredDimples(ctx, rect: frontRect, seed: 805, opacity: 0.12)
            drawRadialGradient(
                ctx,
                colors: [RGB(0xDFAA5C, alpha: 0.28), RGB(0x70481E, alpha: 0.10), RGB(0x1C120B, alpha: 0.0)],
                center: center,
                radius: 268
            )

            // Outer carved bronze ring
            let ringR: CGFloat = 196
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2))
            ctx.setStrokeColor(RGB(0xC99652, alpha: 0.42).cg)
            ctx.setLineWidth(5.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Symmetric interlocking braided triangular knotwork (3 equilateral triangles offset evenly)
            func triPoints(cx: CGFloat, cy: CGFloat, r: CGFloat) -> [CGPoint] {
                return [
                    CGPoint(x: cx, y: cy + r),
                    CGPoint(x: cx + r * 0.866, y: cy - r * 0.5),
                    CGPoint(x: cx - r * 0.866, y: cy - r * 0.5),
                ]
            }

            func strokeBraidedSegment(_ a: CGPoint, _ b: CGPoint, width: CGFloat) {
                // Dark recessed under-cut gap using butt caps so triangle corners stay seamless
                let dx = b.x - a.x
                let dy = b.y - a.y
                let len = max(1, sqrt(dx * dx + dy * dy))
                let ux = dx / len
                let uy = dy / len
                let gA = CGPoint(x: a.x + ux * 16, y: a.y + uy * 16)
                let gB = CGPoint(x: b.x - ux * 16, y: b.y - uy * 16)

                ctx.saveGState()
                ctx.move(to: gA)
                ctx.addLine(to: gB)
                ctx.setStrokeColor(RGB(0x1C120B).cg)
                ctx.setLineWidth(width + 12.0)
                ctx.setLineCap(.butt)
                ctx.strokePath()
                ctx.restoreGState()

                // Bronze main ribbon body
                ctx.saveGState()
                ctx.move(to: a)
                ctx.addLine(to: b)
                ctx.setStrokeColor(RGB(0xC9924A).cg)
                ctx.setLineWidth(width)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                // Inner specular highlight groove
                ctx.saveGState()
                ctx.move(to: a)
                ctx.addLine(to: b)
                ctx.setStrokeColor(RGB(0xF8DEAA, alpha: 0.72).cg)
                ctx.setLineWidth(width * 0.28)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()
            }

            let t1 = triPoints(cx: 512, cy: 468, r: 108)
            let t2 = triPoints(cx: 460, cy: 398, r: 108)
            let t3 = triPoints(cx: 564, cy: 398, r: 108)

            let bw: CGFloat = 22.0
            // Draw alternating segments to produce genuine woven over-and-under crossings
            let order: [(CGPoint, CGPoint)] = [
                (t2[1], t2[2]), (t3[2], t3[0]), (t1[0], t1[1]),
                (t2[2], t2[0]), (t3[0], t3[1]), (t1[1], t1[2]),
                (t2[0], t2[1]), (t3[1], t3[2]), (t1[2], t1[0]),
            ]
            for (pA, pB) in order {
                strokeBraidedSegment(pA, pB, width: bw)
            }
        }
    }

    // MARK: - 6. Twin Ravens (norse-raven)

    private static func renderTwinRavens() -> CGImage {
        makeNorseFolder(
            backTop: RGB(0x28324D),
            backBottom: RGB(0x131828),
            frontTop: RGB(0x222B42),
            frontBottom: RGB(0x0F1422),
            insertTop: RGB(0xC2CCDC),
            insertBottom: RGB(0x6E7C94),
            insertBorder: RGB(0xE2EAF5, alpha: 0.30),
            frontTopHighlightAlpha: 0.26,
            noiseOpacity: 0.044,
            noiseSeed: 206
        ) { ctx, _ in
            // Pale misty storm moon disc
            drawRadialGradient(
                ctx,
                colors: [RGB(0xDCE6F5, alpha: 0.38), RGB(0x748CB8, alpha: 0.16), RGB(0x0F1422, alpha: 0.0)],
                center: CGPoint(x: 512, y: 468),
                radius: 260
            )
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: 512 - 144, y: 468 - 144, width: 288, height: 288))
            ctx.setFillColor(RGB(0xC9D5E8, alpha: 0.18).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Crisp silver central dividing stave/spear line
            ctx.saveGState()
            ctx.move(to: CGPoint(x: 512, y: 224))
            ctx.addLine(to: CGPoint(x: 512, y: 632))
            ctx.setStrokeColor(RGB(0xDCE6F4, alpha: 0.50).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Symmetrical dark-obsidian wing & raven silhouettes
            for side in [-1.0, 1.0] as [CGFloat] {
                ctx.saveGState()
                ctx.translateBy(x: 512, y: 422)
                ctx.scaleBy(x: side, y: 1.0)

                // Swept multi-feathered wing rising outward
                let wing = CGMutablePath()
                wing.move(to: CGPoint(x: 28, y: 18))
                wing.addCurve(to: CGPoint(x: 266, y: 174), control1: CGPoint(x: 112, y: 118), control2: CGPoint(x: 196, y: 168))
                // Primary feather tips stepping inward
                wing.addLine(to: CGPoint(x: 238, y: 116))
                wing.addLine(to: CGPoint(x: 282, y: 118))
                wing.addLine(to: CGPoint(x: 224, y: 68))
                wing.addLine(to: CGPoint(x: 256, y: 62))
                wing.addLine(to: CGPoint(x: 196, y: 24))
                wing.addLine(to: CGPoint(x: 218, y: 12))
                wing.addCurve(to: CGPoint(x: 84, y: -62), control1: CGPoint(x: 172, y: -22), control2: CGPoint(x: 128, y: -48))
                // Lower tail fan
                wing.addLine(to: CGPoint(x: 116, y: -146))
                wing.addLine(to: CGPoint(x: 56, y: -120))
                wing.addLine(to: CGPoint(x: 34, y: -56))
                wing.closeSubpath()

                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: RGB(0x000000, alpha: 0.45).cg)
                ctx.addPath(wing)
                ctx.setFillColor(RGB(0x0B0F1A).cg)
                ctx.fillPath()
                ctx.restoreGState()

                // Cool slate-silver upper wing rim highlight
                ctx.saveGState()
                ctx.move(to: CGPoint(x: 32, y: 20))
                ctx.addCurve(to: CGPoint(x: 258, y: 168), control1: CGPoint(x: 112, y: 114), control2: CGPoint(x: 192, y: 162))
                ctx.setStrokeColor(RGB(0x9CB2D6, alpha: 0.60).cg)
                ctx.setLineWidth(3.0)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                // Head & crisp outward-turned beak
                let head = CGMutablePath()
                head.move(to: CGPoint(x: 28, y: 18))
                head.addCurve(to: CGPoint(x: 64, y: 92), control1: CGPoint(x: 24, y: 66), control2: CGPoint(x: 42, y: 96))
                head.addLine(to: CGPoint(x: 102, y: 74))
                head.addLine(to: CGPoint(x: 72, y: 62))
                head.addCurve(to: CGPoint(x: 84, y: -62), control1: CGPoint(x: 76, y: 18), control2: CGPoint(x: 82, y: -22))
                head.closeSubpath()
                ctx.addPath(head)
                ctx.setFillColor(RGB(0x101626).cg)
                ctx.fillPath()

                // Tiny piercing pale amber eye
                ctx.addEllipse(in: CGRect(x: 54, y: 69, width: 6.5, height: 6.5))
                ctx.setFillColor(RGB(0xF5CE74).cg)
                ctx.fillPath()

                ctx.restoreGState()
            }

            // Swirling cool storm mist along lower folder edge
            drawLinearGradient(
                ctx,
                colors: [RGB(0x0F1422, alpha: 0.0), RGB(0x88A0C8, alpha: 0.22)],
                start: CGPoint(x: 512, y: 310),
                end: CGPoint(x: 512, y: folderBottom)
            )
        }
    }

    // MARK: - 7. Nordic Sky (norse-aurora)

    private static func renderNordicSky() -> CGImage {
        makeNorseFolder(
            backTop: RGB(0x102836),
            backBottom: RGB(0x07151E),
            frontTop: RGB(0x0B1E2B),
            frontBottom: RGB(0x050E16),
            insertTop: RGB(0x96E8CF),
            insertBottom: RGB(0x2D7C78),
            insertBorder: RGB(0xC2FAEA, alpha: 0.34),
            frontTopHighlightAlpha: 0.24,
            noiseOpacity: 0.032,
            noiseSeed: 207
        ) { ctx, _ in
            // Crisp starfield specks
            let stars: [(CGFloat, CGFloat, CGFloat)] = [
                (176, 622, 2.5), (254, 566, 2.0), (344, 650, 3.0), (438, 616, 2.0),
                (524, 658, 2.5), (618, 608, 2.2), (712, 646, 3.0), (806, 594, 2.0),
                (852, 648, 2.4), (212, 502, 1.8), (664, 540, 2.0), (776, 514, 1.8),
            ]
            for (sx, sy, sr) in stars {
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2))
                ctx.setFillColor(RGB(0xE8FBF6, alpha: 0.80).cg)
                ctx.fillPath()
                ctx.restoreGState()
            }

            // Shimmering undulating aurora ribbon curtains
            func drawAuroraRibbon(baseY: CGFloat, amp: CGFloat, height: CGFloat, topCol: RGB, midCol: RGB, botCol: RGB) {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: folderLeft, y: baseY))
                p.addCurve(
                    to: CGPoint(x: 512, y: baseY + amp),
                    control1: CGPoint(x: 240, y: baseY + amp * 1.4),
                    control2: CGPoint(x: 380, y: baseY - amp * 1.1)
                )
                p.addCurve(
                    to: CGPoint(x: folderRight, y: baseY + amp * 0.4),
                    control1: CGPoint(x: 650, y: baseY + amp * 2.1),
                    control2: CGPoint(x: 790, y: baseY - amp * 0.6)
                )
                p.addLine(to: CGPoint(x: folderRight, y: baseY + amp * 0.4 + height))
                p.addCurve(
                    to: CGPoint(x: 512, y: baseY + amp + height),
                    control1: CGPoint(x: 790, y: baseY - amp * 0.6 + height),
                    control2: CGPoint(x: 650, y: baseY + amp * 2.1 + height)
                )
                p.addCurve(
                    to: CGPoint(x: folderLeft, y: baseY + height),
                    control1: CGPoint(x: 380, y: baseY - amp * 1.1 + height),
                    control2: CGPoint(x: 240, y: baseY + amp * 1.4 + height)
                )
                p.closeSubpath()

                ctx.saveGState()
                ctx.addPath(p)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [topCol, midCol, botCol],
                    start: CGPoint(x: 512, y: baseY + height + abs(amp) * 2),
                    end: CGPoint(x: 512, y: baseY - abs(amp))
                )
                ctx.restoreGState()
            }

            drawAuroraRibbon(baseY: 444, amp: 52, height: 158, topCol: RGB(0x6C4FD6, alpha: 0.0), midCol: RGB(0x4EE8C2, alpha: 0.46), botCol: RGB(0x1EE898, alpha: 0.0))
            drawAuroraRibbon(baseY: 394, amp: -44, height: 142, topCol: RGB(0x3894E8, alpha: 0.0), midCol: RGB(0x52F5C8, alpha: 0.62), botCol: RGB(0x28D49E, alpha: 0.0))
            drawAuroraRibbon(baseY: 492, amp: 32, height: 112, topCol: RGB(0x8862E8, alpha: 0.0), midCol: RGB(0x82E8D8, alpha: 0.34), botCol: RGB(0x32C8A4, alpha: 0.0))

            // Dark jagged fjord mountain peaks flanking icy water
            let waterY: CGFloat = 296
            let mtn = CGMutablePath()
            mtn.move(to: CGPoint(x: folderLeft, y: waterY))
            mtn.addLine(to: CGPoint(x: 196, y: 408))
            mtn.addLine(to: CGPoint(x: 282, y: 368))
            mtn.addLine(to: CGPoint(x: 364, y: 422))
            mtn.addLine(to: CGPoint(x: 472, y: waterY))
            mtn.addLine(to: CGPoint(x: 562, y: waterY))
            mtn.addLine(to: CGPoint(x: 668, y: 416))
            mtn.addLine(to: CGPoint(x: 742, y: 374))
            mtn.addLine(to: CGPoint(x: 842, y: 432))
            mtn.addLine(to: CGPoint(x: folderRight, y: waterY))
            mtn.closeSubpath()

            ctx.saveGState()
            ctx.addPath(mtn)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0x163846), RGB(0x061018)], start: CGPoint(x: 512, y: 432), end: CGPoint(x: 512, y: waterY))
            ctx.restoreGState()

            // Crisp emerald rim snow-glint along ridge lines
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0x7EF5D4, alpha: 0.48).cg)
            ctx.setLineWidth(2.6)
            ctx.move(to: CGPoint(x: 196, y: 408)); ctx.addLine(to: CGPoint(x: 282, y: 368)); ctx.addLine(to: CGPoint(x: 364, y: 422))
            ctx.move(to: CGPoint(x: 668, y: 416)); ctx.addLine(to: CGPoint(x: 742, y: 374)); ctx.addLine(to: CGPoint(x: 842, y: 432))
            ctx.strokePath()
            ctx.restoreGState()

            // Glassy fjord water reflecting shimmering emerald sky
            let waterRect = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: waterY - folderBottom)
            ctx.saveGState()
            ctx.addRect(waterRect)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0x103C42), RGB(0x040C12)], start: CGPoint(x: 512, y: waterY), end: CGPoint(x: 512, y: folderBottom))
            drawRadialGradient(
                ctx,
                colors: [RGB(0x52F2C6, alpha: 0.36), RGB(0x186E68, alpha: 0.14), RGB(0x040C12, alpha: 0.0)],
                center: CGPoint(x: 512, y: waterY - 22),
                radius: 260
            )
            ctx.setStrokeColor(RGB(0x94FCE0, alpha: 0.30).cg)
            ctx.setLineWidth(2.0)
            for (ry, hw) in [(274, 180), (248, 128), (222, 84), (196, 52)] as [(CGFloat, CGFloat)] {
                ctx.move(to: CGPoint(x: 512 - hw, y: ry))
                ctx.addLine(to: CGPoint(x: 512 + hw, y: ry))
            }
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    // MARK: - 8. Frost Axe (norse-axe)

    private static func renderFrostAxe() -> CGImage {
        makeNorseFolder(
            backTop: RGB(0x2D4054),
            backBottom: RGB(0x141F2C),
            frontTop: RGB(0x26384B),
            frontBottom: RGB(0x111A26),
            insertTop: RGB(0xC2E4F5),
            insertBottom: RGB(0x6E94AC),
            insertBorder: RGB(0xE0F5FF, alpha: 0.40),
            frontTopHighlightAlpha: 0.30,
            noiseOpacity: 0.048,
            noiseSeed: 208
        ) { ctx, _ in
            drawRadialGradient(
                ctx,
                colors: [RGB(0x88DAFA, alpha: 0.28), RGB(0x3B6686, alpha: 0.10), RGB(0x111A26, alpha: 0.0)],
                center: CGPoint(x: 534, y: 468),
                radius: 265
            )
            drawCornerRivets(ctx, inset: 46, radius: 10, color: 0x7E96AA)

            ctx.saveGState()
            ctx.translateBy(x: 512, y: 432)
            ctx.rotate(by: -0.44)

            // Seasoned curved ash shaft
            let shaft = CGMutablePath()
            shaft.move(to: CGPoint(x: -18, y: -206))
            shaft.addCurve(to: CGPoint(x: -22, y: 196), control1: CGPoint(x: -8, y: -40), control2: CGPoint(x: -26, y: 90))
            shaft.addLine(to: CGPoint(x: 18, y: 196))
            shaft.addCurve(to: CGPoint(x: 24, y: -206), control1: CGPoint(x: 14, y: 90), control2: CGPoint(x: 32, y: -40))
            shaft.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x000000, alpha: 0.48).cg)
            ctx.addPath(shaft)
            ctx.setFillColor(RGB(0x5E3E26).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(shaft)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0x3C2516), RGB(0x7C5438), RGB(0x4C321E)], start: CGPoint(x: -24, y: 0), end: CGPoint(x: 24, y: 0))
            // Diagonal leather grip wraps on lower handle
            ctx.setStrokeColor(RGB(0x2B190E, alpha: 0.80).cg)
            ctx.setLineWidth(9.0)
            for gy in stride(from: CGFloat(-182), through: CGFloat(-54), by: 24) {
                ctx.move(to: CGPoint(x: -26, y: gy))
                ctx.addLine(to: CGPoint(x: 28, y: gy + 14))
            }
            ctx.strokePath()
            ctx.restoreGState()

            // Iron end cap
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: CGRect(x: -22, y: -216, width: 48, height: 22), cornerWidth: 6, cornerHeight: 6, transform: nil))
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xA6BCCF), RGB(0x4A5C6D)], start: CGPoint(x: -22, y: -205), end: CGPoint(x: 26, y: -205))
            ctx.restoreGState()

            // Sweeping Nordic bearded frost-steel blade
            let blade = CGMutablePath()
            blade.move(to: CGPoint(x: -24, y: 158))
            blade.addLine(to: CGPoint(x: 22, y: 158))
            blade.addCurve(to: CGPoint(x: 178, y: 196), control1: CGPoint(x: 78, y: 162), control2: CGPoint(x: 132, y: 174))
            blade.addCurve(to: CGPoint(x: 172, y: -38), control1: CGPoint(x: 226, y: 122), control2: CGPoint(x: 218, y: 16))
            blade.addCurve(to: CGPoint(x: 72, y: 62), control1: CGPoint(x: 126, y: -12), control2: CGPoint(x: 102, y: 24))
            blade.addLine(to: CGPoint(x: 22, y: 64))
            blade.addLine(to: CGPoint(x: -24, y: 64))
            blade.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x000000, alpha: 0.50).cg)
            ctx.addPath(blade)
            ctx.setFillColor(RGB(0x52687C).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(blade)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0x3E5266), RGB(0x7896AE), RGB(0xC2E8F8), RGB(0xE8F9FF)],
                locations: [0.0, 0.52, 0.84, 1.0],
                start: CGPoint(x: -24, y: 92),
                end: CGPoint(x: 222, y: 92)
            )
            // Etched angular frost rune mark on blade cheek
            drawOriginalRune(ctx, variant: 3, center: CGPoint(x: 92, y: 112), height: 48, color: RGB(0x1E3042, alpha: 0.65), lineWidth: 4.5)
            ctx.restoreGState()

            // Luminous glacial bevel edge
            ctx.saveGState()
            ctx.move(to: CGPoint(x: 178, y: 196))
            ctx.addCurve(to: CGPoint(x: 172, y: -38), control1: CGPoint(x: 226, y: 122), control2: CGPoint(x: 218, y: 16))
            ctx.setStrokeColor(RGB(0xEFFBFF, alpha: 0.90).cg)
            ctx.setLineWidth(5.5)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()

            // Forged collar band straps
            let collar = CGRect(x: -26, y: 66, width: 52, height: 92)
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: collar, cornerWidth: 6, cornerHeight: 6, transform: nil))
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0x9CB2C4), RGB(0x46586A)], start: CGPoint(x: -26, y: 112), end: CGPoint(x: 26, y: 112))
            ctx.restoreGState()

            ctx.restoreGState()
        }
    }

    // MARK: - 9. Mead Horn (norse-horn)

    private static func renderMeadHorn() -> CGImage {
        makeNorseFolder(
            backTop: RGB(0x4A2E1C),
            backBottom: RGB(0x28160C),
            frontTop: RGB(0x3F2616),
            frontBottom: RGB(0x201109),
            insertTop: RGB(0xE8CF9C),
            insertBottom: RGB(0xA8844A),
            insertBorder: RGB(0xF6E2B6, alpha: 0.36),
            frontTopHighlightAlpha: 0.28,
            noiseOpacity: 0.052,
            noiseSeed: 209
        ) { ctx, _ in
            drawWoodGrain(ctx, rect: frontRect, seed: 909, darkAlpha: 0.16, lightAlpha: 0.05)
            drawRadialGradient(
                ctx,
                colors: [RGB(0xF0C97D, alpha: 0.26), RGB(0x78481A, alpha: 0.10), RGB(0x201109, alpha: 0.0)],
                center: CGPoint(x: 512, y: 422),
                radius: 270
            )

            // Graceful sweeping curved drinking horn body
            let horn = CGMutablePath()
            horn.move(to: CGPoint(x: 344, y: 586))
            horn.addCurve(to: CGPoint(x: 694, y: 298), control1: CGPoint(x: 368, y: 318), control2: CGPoint(x: 582, y: 214))
            horn.addCurve(to: CGPoint(x: 472, y: 572), control1: CGPoint(x: 548, y: 320), control2: CGPoint(x: 484, y: 428))
            horn.closeSubpath()

            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x000000, alpha: 0.50).cg)
            ctx.addPath(horn)
            ctx.setFillColor(RGB(0xE8D6B4).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(horn)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFF6E0), RGB(0xE5CA96), RGB(0xB4864E), RGB(0x6E4822)],
                locations: [0.0, 0.36, 0.72, 1.0],
                start: CGPoint(x: 356, y: 560),
                end: CGPoint(x: 682, y: 292)
            )
            // Soft outer ivory highlight ridge
            ctx.move(to: CGPoint(x: 368, y: 556))
            ctx.addCurve(to: CGPoint(x: 632, y: 312), control1: CGPoint(x: 396, y: 364), control2: CGPoint(x: 536, y: 286))
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.42).cg)
            ctx.setLineWidth(14.0)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()

            // Ornate antique brass mouth collar band
            let rim = CGMutablePath()
            rim.move(to: CGPoint(x: 332, y: 594))
            rim.addLine(to: CGPoint(x: 482, y: 576))
            rim.addLine(to: CGPoint(x: 472, y: 520))
            rim.addLine(to: CGPoint(x: 342, y: 540))
            rim.closeSubpath()

            ctx.saveGState()
            ctx.addPath(rim)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0x784E16), RGB(0xF6D688), RGB(0xC99034), RGB(0x644010)], start: CGPoint(x: 332, y: 560), end: CGPoint(x: 482, y: 550))
            // Geometric zigzag band etched across brass rim
            ctx.setStrokeColor(RGB(0x52340C, alpha: 0.65).cg)
            ctx.setLineWidth(3.2)
            ctx.move(to: CGPoint(x: 342, y: 562))
            ctx.addLine(to: CGPoint(x: 368, y: 542))
            ctx.addLine(to: CGPoint(x: 394, y: 564))
            ctx.addLine(to: CGPoint(x: 420, y: 540))
            ctx.addLine(to: CGPoint(x: 446, y: 560))
            ctx.addLine(to: CGPoint(x: 472, y: 536))
            ctx.strokePath()
            ctx.restoreGState()

            // Mouth dark interior rim ellipse
            ctx.saveGState()
            ctx.translateBy(x: 407, y: 584)
            ctx.rotate(by: -0.12)
            ctx.addEllipse(in: CGRect(x: -74, y: -18, width: 148, height: 36))
            ctx.setFillColor(RGB(0x2B160A).cg)
            ctx.fillPath()
            ctx.addEllipse(in: CGRect(x: -74, y: -18, width: 148, height: 36))
            ctx.setStrokeColor(RGB(0xF6D88C).cg)
            ctx.setLineWidth(4.5)
            ctx.strokePath()
            ctx.restoreGState()

            // Midpoint hammered brass mount strap
            ctx.saveGState()
            ctx.translateBy(x: 509, y: 350)
            ctx.rotate(by: 1.02)
            let midBand = CGRect(x: -56, y: -15, width: 112, height: 30)
            ctx.addPath(CGPath(roundedRect: midBand, cornerWidth: 6, cornerHeight: 6, transform: nil))
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xFCE29C), RGB(0xB87E24), RGB(0x64400E)], start: CGPoint(x: -66, y: 0), end: CGPoint(x: 66, y: 0))
            ctx.restoreGState()

            // Pointed brass finial tip cap
            let tip = CGMutablePath()
            tip.move(to: CGPoint(x: 632, y: 298))
            tip.addLine(to: CGPoint(x: 662, y: 254))
            tip.addLine(to: CGPoint(x: 706, y: 306))
            tip.closeSubpath()
            ctx.saveGState()
            ctx.addPath(tip)
            ctx.clip()
            drawLinearGradient(ctx, colors: [RGB(0xFCE29C), RGB(0x9E691B)], start: CGPoint(x: 632, y: 306), end: CGPoint(x: 706, y: 254))
            ctx.restoreGState()
        }
    }

    // MARK: - 10. Wayfinder (norse-compass)

    private static func renderWayfinder() -> CGImage {
        makeNorseFolder(
            backTop: RGB(0x9C8464),
            backBottom: RGB(0x6E5940),
            frontTop: RGB(0xF1E4CA),
            frontBottom: RGB(0xD8C29B),
            insertTop: RGB(0x525E6B),
            insertBottom: RGB(0x2D353E),
            insertBorder: RGB(0xA8B8C8, alpha: 0.36),
            isLight: true,
            frontTopHighlightAlpha: 0.56,
            noiseOpacity: 0.068,
            noiseSeed: 210
        ) { ctx, _ in
            // Aged cartographic concentric rings & corner marks
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0x5E4A32, alpha: 0.24).cg)
            ctx.setLineWidth(1.8)
            ctx.addEllipse(in: CGRect(x: center.x - 208, y: center.y - 208, width: 416, height: 416))
            ctx.strokePath()
            ctx.addEllipse(in: CGRect(x: center.x - 186, y: center.y - 186, width: 372, height: 372))
            ctx.strokePath()

            // Fine compass degree ticks around outer ring
            for i in 0..<32 {
                let a = CGFloat(i) * (CGFloat.pi * 2 / 32)
                let inner: CGFloat = (i % 4 == 0) ? 176 : 186
                let outer: CGFloat = 208
                ctx.move(to: CGPoint(x: center.x + cos(a) * inner, y: center.y + sin(a) * inner))
                ctx.addLine(to: CGPoint(x: center.x + cos(a) * outer, y: center.y + sin(a) * outer))
            }
            ctx.setStrokeColor(RGB(0x4C3A26, alpha: 0.34).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Corner forged-iron rivets securing parchment
            drawCornerRivets(ctx, inset: 46, radius: 10, color: 0x625648)

            // Crisp original forged-iron 8-point radial wayfinding stave compass
            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x2E2216, alpha: 0.28).cg)
            ctx.setStrokeColor(RGB(0x242A32).cg)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)

            for i in 0..<8 {
                ctx.saveGState()
                ctx.rotate(by: CGFloat(i) * (CGFloat.pi / 4))

                // Main radial stave arm
                let isCardinal = (i % 2 == 0)
                let armLen: CGFloat = isCardinal ? 164 : 148
                ctx.setLineWidth(isCardinal ? 11.0 : 9.0)
                ctx.move(to: CGPoint(x: 0, y: 26))
                ctx.addLine(to: CGPoint(x: 0, y: armLen))
                ctx.strokePath()

                // Distinct geometric original rune-stave tips
                ctx.setLineWidth(isCardinal ? 8.5 : 7.5)
                switch i % 4 {
                case 0:
                    // Twin angular chevron spear tip
                    ctx.move(to: CGPoint(x: -24, y: armLen - 34))
                    ctx.addLine(to: CGPoint(x: 0, y: armLen + 6))
                    ctx.addLine(to: CGPoint(x: 24, y: armLen - 34))
                    ctx.move(to: CGPoint(x: -18, y: armLen - 64))
                    ctx.addLine(to: CGPoint(x: 18, y: armLen - 64))
                case 1:
                    // Triple crossbar waymark
                    ctx.move(to: CGPoint(x: -24, y: armLen - 14))
                    ctx.addLine(to: CGPoint(x: 24, y: armLen - 14))
                    ctx.move(to: CGPoint(x: -18, y: armLen - 38))
                    ctx.addLine(to: CGPoint(x: 18, y: armLen - 38))
                    ctx.move(to: CGPoint(x: -12, y: armLen - 62))
                    ctx.addLine(to: CGPoint(x: 12, y: armLen - 62))
                case 2:
                    // Open diamond beacon tip
                    ctx.move(to: CGPoint(x: 0, y: armLen + 8))
                    ctx.addLine(to: CGPoint(x: 20, y: armLen - 22))
                    ctx.addLine(to: CGPoint(x: 0, y: armLen - 52))
                    ctx.addLine(to: CGPoint(x: -20, y: armLen - 22))
                    ctx.closePath()
                default:
                    // Forked balanced crescent stave
                    ctx.move(to: CGPoint(x: -22, y: armLen + 2))
                    ctx.addQuadCurve(to: CGPoint(x: 22, y: armLen + 2), control: CGPoint(x: 0, y: armLen - 36))
                    ctx.move(to: CGPoint(x: -16, y: armLen - 46))
                    ctx.addLine(to: CGPoint(x: 16, y: armLen - 46))
                }
                ctx.strokePath()
                ctx.restoreGState()
            }

            // Center forged iron ring hub with recessed warm parchment eye
            ctx.addEllipse(in: CGRect(x: -32, y: -32, width: 64, height: 64))
            ctx.setFillColor(RGB(0x242A32).cg)
            ctx.fillPath()

            ctx.addEllipse(in: CGRect(x: -15, y: -15, width: 30, height: 30))
            ctx.setFillColor(RGB(0xE8D5B0).cg)
            ctx.fillPath()

            ctx.addEllipse(in: CGRect(x: -6, y: -6, width: 12, height: 12))
            ctx.setFillColor(RGB(0x242A32).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
    }
}
