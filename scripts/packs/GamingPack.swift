import AppKit
import CoreGraphics
import CoreText
import Foundation

enum GamingPack {
    private static let packID = "pack-gaming"
    private static let category = "Gaming"

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let pack = PackSpec(
            id: packID,
            name: "Gaming",
            description: "Ten high-energy folders for PC rigs, controllers, RPGs, esports, pixel worlds, and game libraries.",
            coverImagePath: "IconPacks/Covers/gaming-cover.png",
            isPaid: true,
            sortOrder: 25
        )

        let definitions: [(id: String, name: String, render: () -> CGImage)] = [
            ("game-rgb", "RGB Rig", renderRGBRig),
            ("game-rpg", "Quest RPG", renderQuestRPG),
            ("game-fps", "Tactical", renderTactical),
            ("game-racing", "Racing", renderRacing),
            ("game-dice", "Tabletop", renderTabletop),
            ("game-arcade", "High Score", renderHighScore),
            ("game-headset", "Voice & Team", renderHeadset),
            ("game-trophy", "Achievements", renderTrophy),
            ("game-save", "Save Files", renderSaveFiles),
            ("game-stream", "Streaming", renderStreaming),
        ]

        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var imageByID: [String: CGImage] = [:]

        for def in definitions {
            let relPath = "IconPacks/Gaming/\(def.id).png"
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
            bgTop: 0x1A1136,
            bgBottom: 0x070812,
            accentGlow: 0x00E5FF,
            images: [
                imageByID["game-rpg"]!,
                imageByID["game-arcade"]!,
                imageByID["game-rgb"]!,
            ]
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("gaming-cover.png"))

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
        backRimAlpha: CGFloat = 0.18,
        frontTopHighlightAlpha: CGFloat = 0.28,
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

        return (back, front)
    }

    private static func drawCenteredText(
        _ ctx: CGContext,
        text: String,
        center: CGPoint,
        size: CGFloat,
        weight: NSFont.Weight,
        color: RGB,
        kern: CGFloat = 0,
        serif: Bool = false
    ) {
        var font = NSFont.systemFont(ofSize: size, weight: weight)
        if serif, let desc = font.fontDescriptor.withDesign(.serif),
           let serifFont = NSFont(descriptor: desc, size: size) {
            font = serifFont
        }
        let attrs: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(rawValue: kCTFontAttributeName as String): font as CTFont,
            NSAttributedString.Key(rawValue: kCTForegroundColorAttributeName as String): color.cg,
            NSAttributedString.Key(rawValue: kCTKernAttributeName as String): kern,
        ]
        let attrStr = NSAttributedString(string: text, attributes: attrs)
        let line = CTLineCreateWithAttributedString(attrStr)
        let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.textPosition = CGPoint(x: center.x - bounds.midX, y: center.y - bounds.midY)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    private static func drawDiamond(_ ctx: CGContext, center: CGPoint, rx: CGFloat, ry: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: center.x, y: center.y + ry))
        p.addLine(to: CGPoint(x: center.x + rx, y: center.y))
        p.addLine(to: CGPoint(x: center.x, y: center.y - ry))
        p.addLine(to: CGPoint(x: center.x - rx, y: center.y))
        p.closeSubpath()
        return p
    }

    private static func drawHexBolt(_ ctx: CGContext, center: CGPoint, radius: CGFloat, base: RGB) {
        let outer = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 4, color: RGB(0x000000, alpha: 0.55).cg)
        ctx.addEllipse(in: outer)
        ctx.setFillColor(base.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: outer)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [base.blended(with: RGB(0xFFFFFF), amount: 0.42), base, base.blended(with: RGB(0x000000), amount: 0.45)],
            center: CGPoint(x: center.x - radius * 0.25, y: center.y + radius * 0.25),
            radius: radius * 1.4
        )
        ctx.restoreGState()

        let hex = CGMutablePath()
        let hr = radius * 0.52
        for i in 0..<6 {
            let a = CGFloat(i) * (.pi / 3.0) + (.pi / 6.0)
            let pt = CGPoint(x: center.x + cos(a) * hr, y: center.y + sin(a) * hr)
            if i == 0 { hex.move(to: pt) } else { hex.addLine(to: pt) }
        }
        hex.closeSubpath()
        ctx.saveGState()
        ctx.addPath(hex)
        ctx.setFillColor(RGB(0x000000, alpha: 0.52).cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func strokeNeonPath(
        _ ctx: CGContext,
        path: CGPath,
        colors: [RGB],
        start: CGPoint,
        end: CGPoint,
        coreWidth: CGFloat,
        glowWidth: CGFloat,
        glowBlur: CGFloat,
        glowColor: RGB
    ) {
        // Outer glow stroke
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: glowBlur, color: glowColor.cg)
        ctx.addPath(path)
        ctx.setLineWidth(glowWidth)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.replacePathWithStrokedPath()
        ctx.clip()
        drawLinearGradient(ctx, colors: colors, start: start, end: end)
        ctx.restoreGState()

        // Crisp neon core
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setLineWidth(coreWidth)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.replacePathWithStrokedPath()
        ctx.clip()
        drawLinearGradient(ctx, colors: colors, start: start, end: end)
        ctx.restoreGState()
    }

    private static func drawSparkle(_ ctx: CGContext, center: CGPoint, size: CGFloat, color: RGB) {
        let p = CGMutablePath()
        let inner = size * 0.22
        p.move(to: CGPoint(x: center.x, y: center.y + size))
        p.addQuadCurve(to: CGPoint(x: center.x + size, y: center.y), control: CGPoint(x: center.x + inner, y: center.y + inner))
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - size), control: CGPoint(x: center.x + inner, y: center.y - inner))
        p.addQuadCurve(to: CGPoint(x: center.x - size, y: center.y), control: CGPoint(x: center.x - inner, y: center.y - inner))
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + size), control: CGPoint(x: center.x - inner, y: center.y + inner))
        p.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: size * 0.45, color: color.alpha(0.75).cg)
        ctx.addPath(p)
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawPolygonPath(_ points: [CGPoint]) -> CGPath {
        let p = CGMutablePath()
        for (i, pt) in points.enumerated() {
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    // MARK: - 1. RGB Rig

    private static func renderRGBRig() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x212433),
            backBottom: RGB(0x10121A),
            frontTop: RGB(0x1F2330),
            frontMid: RGB(0x131620),
            frontBottom: RGB(0x0B0D13),
            backRimAlpha: 0.16,
            frontTopHighlightAlpha: 0.22,
            frontBorderAlpha: 0.08,
            peekContent: { c in
                let sheetRect = CGRect(x: 138, y: 616, width: 748, height: 144)
                let sheetPath = CGPath(roundedRect: sheetRect, cornerWidth: 26, cornerHeight: 26, transform: nil)
                c.saveGState()
                c.setShadow(offset: CGSize(width: 0, height: -4), blur: 14, color: RGB(0x000000, alpha: 0.4).cg)
                c.addPath(sheetPath)
                c.setFillColor(RGB(0x1A1E2B).cg)
                c.fillPath()
                c.restoreGState()

                c.saveGState()
                c.addPath(sheetPath)
                c.clip()
                drawLinearGradient(
                    c,
                    colors: [RGB(0x00F5FF), RGB(0x7C3AED), RGB(0xFF2E93), RGB(0x39FF14)],
                    start: CGPoint(x: sheetRect.minX, y: sheetRect.maxY),
                    end: CGPoint(x: sheetRect.maxX, y: sheetRect.maxY)
                )
                c.setFillColor(RGB(0x151822).cg)
                c.fill(CGRect(x: sheetRect.minX, y: sheetRect.minY, width: sheetRect.width, height: sheetRect.height - 14))
                c.restoreGState()
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        // Carbon weave & diagonal iridescent sheen inside front face
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        drawCarbonWeave(ctx, rect: frontBounds, cellSize: 16, opacity: 0.24)
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.04, seed: 2501)

        // Subtle diagonal RGB ambient pools
        drawRadialGradient(
            ctx,
            colors: [RGB(0x00F5FF, alpha: 0.24), RGB(0x00F5FF, alpha: 0.0)],
            center: CGPoint(x: folderLeft + 80, y: folderFrontTop - 40),
            radius: 360
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFF2E93, alpha: 0.22), RGB(0xFF2E93, alpha: 0.0)],
            center: CGPoint(x: folderRight - 80, y: folderBottom + 60),
            radius: 360
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0x7C3AED, alpha: 0.16), RGB(0x7C3AED, alpha: 0.0)],
            center: CGPoint(x: 512, y: 432),
            radius: 260
        )

        // Angled gaming chassis accent lines
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.06).cg)
        ctx.setLineWidth(3)
        ctx.move(to: CGPoint(x: folderLeft + 40, y: folderFrontTop - 160))
        ctx.addLine(to: CGPoint(x: folderLeft + 180, y: folderFrontTop - 20))
        ctx.move(to: CGPoint(x: folderRight - 180, y: folderBottom + 20))
        ctx.addLine(to: CGPoint(x: folderRight - 40, y: folderBottom + 160))
        ctx.strokePath()
        ctx.restoreGState()

        // Iridescent neon diagonal edge glow along the front folder rim
        let rimRect = frontBounds.insetBy(dx: 10, dy: 10)
        let rimPath = CGPath(roundedRect: rimRect, cornerWidth: 50, cornerHeight: 50, transform: nil)
        strokeNeonPath(
            ctx,
            path: rimPath,
            colors: [RGB(0x00F5FF), RGB(0x3B82F6), RGB(0xA855F7), RGB(0xFF2E93)],
            start: CGPoint(x: rimRect.minX, y: rimRect.maxY),
            end: CGPoint(x: rimRect.maxX, y: rimRect.minY),
            coreWidth: 6.5,
            glowWidth: 11.0,
            glowBlur: 18,
            glowColor: RGB(0x8B5CF6, alpha: 0.55)
        )

        // Modern Game Controller Emblem
        drawControllerEmblem(ctx, center: CGPoint(x: 512, y: 428))

        return ctx.makeImage()!
    }

    private static func drawControllerEmblem(_ ctx: CGContext, center: CGPoint) {
        let shell = CGMutablePath()
        shell.move(to: CGPoint(x: center.x - 110, y: center.y + 92))
        shell.addCurve(
            to: CGPoint(x: center.x + 110, y: center.y + 92),
            control1: CGPoint(x: center.x - 45, y: center.y + 104),
            control2: CGPoint(x: center.x + 45, y: center.y + 104)
        )
        shell.addCurve(
            to: CGPoint(x: center.x + 214, y: center.y - 76),
            control1: CGPoint(x: center.x + 188, y: center.y + 82),
            control2: CGPoint(x: center.x + 236, y: center.y + 8)
        )
        shell.addCurve(
            to: CGPoint(x: center.x + 122, y: center.y - 102),
            control1: CGPoint(x: center.x + 196, y: center.y - 134),
            control2: CGPoint(x: center.x + 148, y: center.y - 132)
        )
        shell.addCurve(
            to: CGPoint(x: center.x + 76, y: center.y - 42),
            control1: CGPoint(x: center.x + 104, y: center.y - 80),
            control2: CGPoint(x: center.x + 96, y: center.y - 42)
        )
        shell.addLine(to: CGPoint(x: center.x - 76, y: center.y - 42))
        shell.addCurve(
            to: CGPoint(x: center.x - 122, y: center.y - 102),
            control1: CGPoint(x: center.x - 96, y: center.y - 42),
            control2: CGPoint(x: center.x - 104, y: center.y - 80)
        )
        shell.addCurve(
            to: CGPoint(x: center.x - 214, y: center.y - 76),
            control1: CGPoint(x: center.x - 148, y: center.y - 132),
            control2: CGPoint(x: center.x - 196, y: center.y - 134)
        )
        shell.addCurve(
            to: CGPoint(x: center.x - 110, y: center.y + 92),
            control1: CGPoint(x: center.x - 236, y: center.y + 8),
            control2: CGPoint(x: center.x - 188, y: center.y + 82)
        )
        shell.closeSubpath()

        // Shoulder trigger bumpers behind body
        ctx.saveGState()
        ctx.setFillColor(RGB(0x2D3347).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: center.x - 160, y: center.y + 78, width: 88, height: 34), cornerWidth: 14, cornerHeight: 14, transform: nil))
        ctx.addPath(CGPath(roundedRect: CGRect(x: center.x + 72, y: center.y + 78, width: 88, height: 34), cornerWidth: 14, cornerHeight: 14, transform: nil))
        ctx.fillPath()
        ctx.restoreGState()

        // Outer neon drop shadow
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 32, color: RGB(0x000000, alpha: 0.72).cg)
        ctx.addPath(shell)
        ctx.setFillColor(RGB(0x2A3042).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Shell body fill
        ctx.saveGState()
        ctx.addPath(shell)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x41485F), RGB(0x262B3A), RGB(0x161923)],
            locations: [0.0, 0.55, 1.0],
            start: CGPoint(x: center.x, y: center.y + 110),
            end: CGPoint(x: center.x, y: center.y - 120)
        )
        // Glossy top lip highlight
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.16), RGB(0xFFFFFF, alpha: 0.0)],
            center: CGPoint(x: center.x, y: center.y + 84),
            radius: 170
        )
        ctx.restoreGState()

        // Shell RGB chamfer rim
        ctx.saveGState()
        ctx.addPath(shell)
        ctx.setLineWidth(4.5)
        ctx.replacePathWithStrokedPath()
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x00F5FF, alpha: 0.85), RGB(0x8B5CF6, alpha: 0.55), RGB(0xFF2E93, alpha: 0.85)],
            start: CGPoint(x: center.x - 210, y: center.y + 90),
            end: CGPoint(x: center.x + 210, y: center.y - 90)
        )
        ctx.restoreGState()

        // Center light bar
        let barRect = CGRect(x: center.x - 42, y: center.y + 52, width: 84, height: 10)
        let barPath = CGPath(roundedRect: barRect, cornerWidth: 5, cornerHeight: 5, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 14, color: RGB(0x00F5FF, alpha: 0.9).cg)
        ctx.addPath(barPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x00F5FF), RGB(0xA855F7), RGB(0xFF2E93)],
            start: CGPoint(x: barRect.minX, y: barRect.midY),
            end: CGPoint(x: barRect.maxX, y: barRect.midY)
        )
        ctx.restoreGState()

        // Center touchpad outline
        let padRect = CGRect(x: center.x - 56, y: center.y + 6, width: 112, height: 34)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: padRect, cornerWidth: 10, cornerHeight: 10, transform: nil))
        ctx.setFillColor(RGB(0x141720).cg)
        ctx.fillPath()
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.14).cg)
        ctx.setLineWidth(2)
        ctx.addPath(CGPath(roundedRect: padRect, cornerWidth: 10, cornerHeight: 10, transform: nil))
        ctx.strokePath()
        ctx.restoreGState()

        // D-pad (left)
        let dCenter = CGPoint(x: center.x - 116, y: center.y + 20)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 6, color: RGB(0x00F5FF, alpha: 0.45).cg)
        let dH = CGPath(roundedRect: CGRect(x: dCenter.x - 36, y: dCenter.y - 12, width: 72, height: 24), cornerWidth: 7, cornerHeight: 7, transform: nil)
        let dV = CGPath(roundedRect: CGRect(x: dCenter.x - 12, y: dCenter.y - 36, width: 24, height: 72), cornerWidth: 7, cornerHeight: 7, transform: nil)
        ctx.addPath(dH)
        ctx.addPath(dV)
        ctx.setFillColor(RGB(0x0E1017).cg)
        ctx.fillPath()
        ctx.setStrokeColor(RGB(0x00F5FF, alpha: 0.72).cg)
        ctx.setLineWidth(2.2)
        ctx.addPath(dH)
        ctx.addPath(dV)
        ctx.strokePath()
        ctx.restoreGState()

        // Twin glowing analog sticks
        let sticks = [
            (pt: CGPoint(x: center.x - 56, y: center.y - 26), glow: RGB(0x00F5FF)),
            (pt: CGPoint(x: center.x + 56, y: center.y - 26), glow: RGB(0xFF2E93)),
        ]
        for s in sticks {
            let ringRect = CGRect(x: s.pt.x - 26, y: s.pt.y - 26, width: 52, height: 52)
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 10, color: s.glow.alpha(0.75).cg)
            ctx.addEllipse(in: ringRect)
            ctx.setStrokeColor(s.glow.cg)
            ctx.setLineWidth(4.5)
            ctx.strokePath()
            ctx.restoreGState()

            let capRect = CGRect(x: s.pt.x - 20, y: s.pt.y - 20, width: 40, height: 40)
            ctx.saveGState()
            ctx.addEllipse(in: capRect)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0x3A4154), RGB(0x161922)],
                center: CGPoint(x: s.pt.x - 6, y: s.pt.y + 6),
                radius: 28
            )
            ctx.restoreGState()
        }

        // ABXY Face buttons (right)
        let bCenter = CGPoint(x: center.x + 116, y: center.y + 20)
        let buttons: [(dx: CGFloat, dy: CGFloat, color: RGB)] = [
            (0, 26, RGB(0x39FF14)),   // Top - Green
            (26, 0, RGB(0xFF2E93)),   // Right - Magenta
            (0, -26, RGB(0x00F5FF)),  // Bottom - Cyan
            (-26, 0, RGB(0xC084FC)),  // Left - Violet
        ]
        for b in buttons {
            let bc = CGPoint(x: bCenter.x + b.dx, y: bCenter.y + b.dy)
            let br = CGRect(x: bc.x - 11.5, y: bc.y - 11.5, width: 23, height: 23)
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 10, color: b.color.alpha(0.85).cg)
            ctx.addEllipse(in: br)
            ctx.setFillColor(b.color.cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: bc.x - 6.5, y: bc.y - 4.5, width: 9, height: 6))
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.65).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
    }

    // MARK: - 2. Quest RPG

    private static func renderQuestRPG() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x3B2A7E),
            backBottom: RGB(0x1D1345),
            frontTop: RGB(0x352572),
            frontMid: RGB(0x231750),
            frontBottom: RGB(0x140C30),
            backRimAlpha: 0.25,
            frontTopHighlightAlpha: 0.34,
            frontBorderAlpha: 0.16,
            peekContent: { c in
                drawPaperSheet(c, rect: CGRect(x: 152, y: 620, width: 720, height: 138), tint: RGB(0xF6EAD2), corner: 22)
                c.saveGState()
                c.setStrokeColor(RGB(0xC89B3C, alpha: 0.55).cg)
                c.setLineWidth(3)
                c.move(to: CGPoint(x: 184, y: 734))
                c.addLine(to: CGPoint(x: 840, y: 734))
                c.strokePath()
                c.restoreGState()
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.045, seed: 2502)

        // Royal spotlight
        drawRadialGradient(
            ctx,
            colors: [RGB(0x6D4AFF, alpha: 0.34), RGB(0x6D4AFF, alpha: 0.0)],
            center: CGPoint(x: 512, y: 446),
            radius: 360
        )

        // Arcane diamond lattice filigree (subtle)
        ctx.setStrokeColor(RGB(0xE8C76A, alpha: 0.07).cg)
        ctx.setLineWidth(2.0)
        for row in 0..<5 {
            for col in 0..<7 {
                let cx = folderLeft + 60 + CGFloat(col) * 126 + (row % 2 == 0 ? 0 : 63)
                let cy = folderBottom + 60 + CGFloat(row) * 116
                ctx.addPath(drawDiamond(ctx, center: CGPoint(x: cx, y: cy), rx: 46, ry: 46))
            }
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Ornate antique gold inner frame
        let frameRect = frontBounds.insetBy(dx: 28, dy: 28)
        let framePath = CGPath(roundedRect: frameRect, cornerWidth: 38, cornerHeight: 38, transform: nil)
        ctx.saveGState()
        ctx.addPath(framePath)
        ctx.setLineWidth(3.5)
        ctx.replacePathWithStrokedPath()
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFCE28B), RGB(0xC99738), RGB(0x8C621B), RGB(0xF5D276)],
            start: CGPoint(x: frameRect.minX, y: frameRect.maxY),
            end: CGPoint(x: frameRect.maxX, y: frameRect.minY)
        )
        ctx.restoreGState()

        // Corner diamond studs
        let studs = [
            CGPoint(x: frameRect.minX + 26, y: frameRect.maxY - 26),
            CGPoint(x: frameRect.maxX - 26, y: frameRect.maxY - 26),
            CGPoint(x: frameRect.minX + 26, y: frameRect.minY + 26),
            CGPoint(x: frameRect.maxX - 26, y: frameRect.minY + 26),
        ]
        for pt in studs {
            let d = drawDiamond(ctx, center: pt, rx: 10, ry: 10)
            ctx.saveGState()
            ctx.addPath(d)
            ctx.setFillColor(RGB(0xF6D479, alpha: 0.72).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        // Crossed swords + beveled heater shield crest
        let crestCenter = CGPoint(x: 512, y: 428)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: RGB(0x000000, alpha: 0.56).cg)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        drawSword(ctx, center: crestCenter, angle: -.pi / 4)
        drawSword(ctx, center: crestCenter, angle: .pi / 4)
        drawHeaterShield(ctx, center: crestCenter)
        ctx.endTransparencyLayer()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    private static func drawSword(_ ctx: CGContext, center: CGPoint, angle: CGFloat) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: angle)

        // Blade left (bright) and right (cool steel) bevels
        let leftBlade = drawPolygonPath([
            CGPoint(x: 0, y: 205),
            CGPoint(x: -18, y: 162),
            CGPoint(x: -18, y: -96),
            CGPoint(x: 0, y: -96),
        ])
        let rightBlade = drawPolygonPath([
            CGPoint(x: 0, y: 205),
            CGPoint(x: 18, y: 162),
            CGPoint(x: 18, y: -96),
            CGPoint(x: 0, y: -96),
        ])
        ctx.addPath(leftBlade)
        ctx.setFillColor(RGB(0xF1F5F9).cg)
        ctx.fillPath()
        ctx.addPath(rightBlade)
        ctx.setFillColor(RGB(0x94A3B8).cg)
        ctx.fillPath()

        // Crossguard
        let guardPath = CGPath(roundedRect: CGRect(x: -56, y: -112, width: 112, height: 22), cornerWidth: 8, cornerHeight: 8, transform: nil)
        ctx.saveGState()
        ctx.addPath(guardPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFF0A6), RGB(0xD49B35), RGB(0x8D5E16)],
            start: CGPoint(x: 0, y: -90),
            end: CGPoint(x: 0, y: -112)
        )
        ctx.restoreGState()

        // Grip
        let grip = CGPath(roundedRect: CGRect(x: -12, y: -172, width: 24, height: 62), cornerWidth: 6, cornerHeight: 6, transform: nil)
        ctx.addPath(grip)
        ctx.setFillColor(RGB(0x4C2A1A).cg)
        ctx.fillPath()

        // Pommel
        let pommel = CGRect(x: -19, y: -198, width: 38, height: 34)
        ctx.saveGState()
        ctx.addEllipse(in: pommel)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFF0A6), RGB(0xC9912E), RGB(0x73490E)],
            center: CGPoint(x: -5, y: -174),
            radius: 28
        )
        ctx.restoreGState()

        ctx.restoreGState()
    }

    private static func drawHeaterShield(_ ctx: CGContext, center: CGPoint) {
        func shieldPath(scale: CGFloat) -> CGPath {
            let w: CGFloat = 124 * scale
            let top: CGFloat = 124 * scale
            let mid: CGFloat = -12 * scale
            let bot: CGFloat = -148 * scale
            let p = CGMutablePath()
            p.move(to: CGPoint(x: center.x, y: center.y + top + 10 * scale))
            p.addQuadCurve(to: CGPoint(x: center.x + w, y: center.y + top - 14 * scale), control: CGPoint(x: center.x + w * 0.56, y: center.y + top + 6 * scale))
            p.addLine(to: CGPoint(x: center.x + w, y: center.y + mid))
            p.addCurve(
                to: CGPoint(x: center.x, y: center.y + bot),
                control1: CGPoint(x: center.x + w, y: center.y - 78 * scale),
                control2: CGPoint(x: center.x + w * 0.42, y: center.y - 122 * scale)
            )
            p.addCurve(
                to: CGPoint(x: center.x - w, y: center.y + mid),
                control1: CGPoint(x: center.x - w * 0.42, y: center.y - 122 * scale),
                control2: CGPoint(x: center.x - w, y: center.y - 78 * scale)
            )
            p.addLine(to: CGPoint(x: center.x - w, y: center.y + top - 14 * scale))
            p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + top + 10 * scale), control: CGPoint(x: center.x - w * 0.56, y: center.y + top + 6 * scale))
            p.closeSubpath()
            return p
        }

        let outer = shieldPath(scale: 1.0)
        ctx.saveGState()
        ctx.addPath(outer)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFF3B8), RGB(0xD8A23C), RGB(0x8E5D15), RGB(0xE8BA55)],
            locations: [0.0, 0.42, 0.85, 1.0],
            start: CGPoint(x: center.x - 120, y: center.y + 130),
            end: CGPoint(x: center.x + 120, y: center.y - 145)
        )
        ctx.restoreGState()

        let inner = shieldPath(scale: 0.83)
        ctx.saveGState()
        ctx.addPath(inner)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x4F46E5), RGB(0x2E1A6B), RGB(0x160E3C)],
            start: CGPoint(x: center.x, y: center.y + 115),
            end: CGPoint(x: center.x, y: center.y - 125)
        )
        // Left/right bevel split
        let leftHalf = CGRect(x: center.x - 120, y: center.y - 150, width: 120, height: 300)
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.09).cg)
        ctx.fill(leftHalf)
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(inner)
        ctx.setStrokeColor(RGB(0x6E4810, alpha: 0.7).cg)
        ctx.setLineWidth(3)
        ctx.strokePath()
        ctx.restoreGState()

        // Glowing central arcane gem
        let gem = drawDiamond(ctx, center: CGPoint(x: center.x, y: center.y + 2), rx: 42, ry: 58)
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 18, color: RGB(0x38BDF8, alpha: 0.85).cg)
        ctx.addPath(gem)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xE0F2FE), RGB(0x38BDF8), RGB(0x0284C7)],
            start: CGPoint(x: center.x - 24, y: center.y + 58),
            end: CGPoint(x: center.x + 28, y: center.y - 54)
        )
        ctx.restoreGState()

        // Gem facet highlights
        let topFacet = drawPolygonPath([
            CGPoint(x: center.x, y: center.y + 60),
            CGPoint(x: center.x - 42, y: center.y + 2),
            CGPoint(x: center.x, y: center.y + 2),
        ])
        ctx.saveGState()
        ctx.addPath(topFacet)
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.55).cg)
        ctx.fillPath()
        ctx.addPath(gem)
        ctx.setStrokeColor(RGB(0xFCE28B).cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 3. Tactical

    private static func renderTactical() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x2F352B),
            backBottom: RGB(0x1B1F18),
            frontTop: RGB(0x394233),
            frontMid: RGB(0x232820),
            frontBottom: RGB(0x141712),
            backRimAlpha: 0.16,
            frontTopHighlightAlpha: 0.20,
            frontBorderAlpha: 0.10,
            peekContent: { c in
                let r = CGRect(x: 150, y: 616, width: 724, height: 142)
                let p = CGPath(roundedRect: r, cornerWidth: 18, cornerHeight: 18, transform: nil)
                c.saveGState()
                c.setShadow(offset: CGSize(width: 0, height: -4), blur: 12, color: RGB(0x000000, alpha: 0.35).cg)
                c.addPath(p)
                c.setFillColor(RGB(0x4A5240).cg)
                c.fillPath()
                c.restoreGState()
                c.saveGState()
                c.addPath(p)
                c.clip()
                c.setFillColor(RGB(0xA3E635, alpha: 0.85).cg)
                c.fill(CGRect(x: r.minX + 34, y: r.maxY - 22, width: 150, height: 10))
                c.restoreGState()
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Diagonal matte tactical striping
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.032).cg)
        ctx.setLineWidth(14)
        var x = frontBounds.minX - 400
        while x < frontBounds.maxX + 400 {
            ctx.move(to: CGPoint(x: x, y: frontBounds.minY))
            ctx.addLine(to: CGPoint(x: x + 360, y: frontBounds.maxY))
            x += 56
        }
        ctx.strokePath()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.07, seed: 2503)

        // Glowing olive/lime radar aura
        drawRadialGradient(
            ctx,
            colors: [RGB(0xA3E635, alpha: 0.22), RGB(0xA3E635, alpha: 0.0)],
            center: CGPoint(x: 512, y: 432),
            radius: 260
        )

        // Subtle recessed armored side rails
        ctx.setFillColor(RGB(0x000000, alpha: 0.22).cg)
        ctx.fill(CGRect(x: frontBounds.minX + 38, y: frontBounds.minY + 110, width: 10, height: 348))
        ctx.fill(CGRect(x: frontBounds.maxX - 48, y: frontBounds.minY + 110, width: 10, height: 348))
        ctx.restoreGState()

        // Corner hex bolts
        let boltColor = RGB(0x525B4A)
        drawHexBolt(ctx, center: CGPoint(x: folderLeft + 52, y: folderFrontTop - 52), radius: 14, base: boltColor)
        drawHexBolt(ctx, center: CGPoint(x: folderRight - 52, y: folderFrontTop - 52), radius: 14, base: boltColor)
        drawHexBolt(ctx, center: CGPoint(x: folderLeft + 52, y: folderBottom + 52), radius: 14, base: boltColor)
        drawHexBolt(ctx, center: CGPoint(x: folderRight - 52, y: folderBottom + 52), radius: 14, base: boltColor)

        // HUD Corner framing brackets
        let c = CGPoint(x: 512, y: 432)
        let bx: CGFloat = 212
        let by: CGFloat = 176
        let arm: CGFloat = 44
        let brackets = CGMutablePath()
        // Top-left
        brackets.move(to: CGPoint(x: c.x - bx, y: c.y + by - arm))
        brackets.addLine(to: CGPoint(x: c.x - bx, y: c.y + by))
        brackets.addLine(to: CGPoint(x: c.x - bx + arm, y: c.y + by))
        // Top-right
        brackets.move(to: CGPoint(x: c.x + bx - arm, y: c.y + by))
        brackets.addLine(to: CGPoint(x: c.x + bx, y: c.y + by))
        brackets.addLine(to: CGPoint(x: c.x + bx, y: c.y + by - arm))
        // Bottom-left
        brackets.move(to: CGPoint(x: c.x - bx, y: c.y - by + arm))
        brackets.addLine(to: CGPoint(x: c.x - bx, y: c.y - by))
        brackets.addLine(to: CGPoint(x: c.x - bx + arm, y: c.y - by))
        // Bottom-right
        brackets.move(to: CGPoint(x: c.x + bx - arm, y: c.y - by))
        brackets.addLine(to: CGPoint(x: c.x + bx, y: c.y - by))
        brackets.addLine(to: CGPoint(x: c.x + bx, y: c.y - by + arm))

        ctx.saveGState()
        ctx.addPath(brackets)
        ctx.setStrokeColor(RGB(0xA3E635, alpha: 0.42).cg)
        ctx.setLineWidth(4.5)
        ctx.setLineCap(.square)
        ctx.strokePath()
        ctx.restoreGState()

        // Crisp glowing crosshair reticle
        let reticle = CGMutablePath()
        // Outer segmented circle arcs
        let segR: CGFloat = 128
        for i in 0..<4 {
            let start = CGFloat(i) * (.pi / 2.0) + 0.24
            let end = CGFloat(i + 1) * (.pi / 2.0) - 0.24
            reticle.move(to: CGPoint(x: c.x + cos(start) * segR, y: c.y + sin(start) * segR))
            reticle.addArc(center: c, radius: segR, startAngle: start, endAngle: end, clockwise: false)
        }
        // Inner ring
        reticle.addEllipse(in: CGRect(x: c.x - 62, y: c.y - 62, width: 124, height: 124))
        // Cardinal main ticks
        reticle.move(to: CGPoint(x: c.x, y: c.y + 178))
        reticle.addLine(to: CGPoint(x: c.x, y: c.y + 38))
        reticle.move(to: CGPoint(x: c.x, y: c.y - 178))
        reticle.addLine(to: CGPoint(x: c.x, y: c.y - 38))
        reticle.move(to: CGPoint(x: c.x - 178, y: c.y))
        reticle.addLine(to: CGPoint(x: c.x - 38, y: c.y))
        reticle.move(to: CGPoint(x: c.x + 178, y: c.y))
        reticle.addLine(to: CGPoint(x: c.x + 38, y: c.y))
        // Milliradian sub-ticks
        for offset: CGFloat in [78, 102, 152] {
            reticle.move(to: CGPoint(x: c.x + offset, y: c.y - 10))
            reticle.addLine(to: CGPoint(x: c.x + offset, y: c.y + 10))
            reticle.move(to: CGPoint(x: c.x - offset, y: c.y - 10))
            reticle.addLine(to: CGPoint(x: c.x - offset, y: c.y + 10))
            reticle.move(to: CGPoint(x: c.x - 10, y: c.y + offset))
            reticle.addLine(to: CGPoint(x: c.x + 10, y: c.y + offset))
            reticle.move(to: CGPoint(x: c.x - 10, y: c.y - offset))
            reticle.addLine(to: CGPoint(x: c.x + 10, y: c.y - offset))
        }

        strokeNeonPath(
            ctx,
            path: reticle,
            colors: [RGB(0xECFCCB), RGB(0xA3E635), RGB(0x65A30D)],
            start: CGPoint(x: c.x - 160, y: c.y + 160),
            end: CGPoint(x: c.x + 160, y: c.y - 160),
            coreWidth: 7.5,
            glowWidth: 11.0,
            glowBlur: 18,
            glowColor: RGB(0xA3E635, alpha: 0.78)
        )

        // Glowing center target dot
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 18, color: RGB(0xFF4D4D, alpha: 0.9).cg)
        ctx.addEllipse(in: CGRect(x: c.x - 13, y: c.y - 13, width: 26, height: 26))
        ctx.setFillColor(RGB(0xFF3B30).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: c.x - 5.5, y: c.y - 5.5, width: 11, height: 11))
        ctx.setFillColor(RGB(0xFFE4E6).cg)
        ctx.fillPath()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 4. Racing

    private static func renderRacing() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0xC91C32),
            backBottom: RGB(0x7A0E1E),
            frontTop: RGB(0x272A32),
            frontMid: RGB(0x191C22),
            frontBottom: RGB(0x0E1014),
            backRimAlpha: 0.25,
            frontTopHighlightAlpha: 0.24,
            frontBorderAlpha: 0.14,
            peekContent: { c in
                let r = CGRect(x: 152, y: 618, width: 720, height: 138)
                let p = CGPath(roundedRect: r, cornerWidth: 22, cornerHeight: 22, transform: nil)
                c.saveGState()
                c.setShadow(offset: CGSize(width: 0, height: -4), blur: 12, color: RGB(0x000000, alpha: 0.36).cg)
                c.addPath(p)
                c.setFillColor(RGB(0xF3F4F6).cg)
                c.fillPath()
                c.restoreGState()
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        drawCarbonWeave(ctx, rect: frontBounds, cellSize: 18, opacity: 0.16)
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.04, seed: 2504)

        // Checkered flag strip across upper band
        let stripTop: CGFloat = folderFrontTop
        let stripBottom: CGFloat = folderFrontTop - 104
        ctx.saveGState()
        ctx.beginPath()
        ctx.move(to: CGPoint(x: folderLeft, y: stripTop))
        ctx.addLine(to: CGPoint(x: folderRight, y: stripTop))
        ctx.addLine(to: CGPoint(x: folderRight, y: stripBottom))
        ctx.addLine(to: CGPoint(x: folderLeft, y: stripBottom))
        ctx.closePath()
        ctx.clip()

        let cellW: CGFloat = 34
        let cellH: CGFloat = 35
        var row = 0
        var y = stripBottom
        while y < stripTop {
            var col = 0
            var x = folderLeft - 48
            while x < folderRight + 12 {
                let shear = (y - stripBottom) * 0.28
                let quad = drawPolygonPath([
                    CGPoint(x: x + shear, y: y),
                    CGPoint(x: x + cellW + shear, y: y),
                    CGPoint(x: x + cellW + shear + cellH * 0.28, y: y + cellH),
                    CGPoint(x: x + shear + cellH * 0.28, y: y + cellH),
                ])
                let isWhite = (row + col) % 2 == 0
                ctx.addPath(quad)
                ctx.setFillColor(isWhite ? RGB(0xF8FAFC).cg : RGB(0x111318).cg)
                ctx.fillPath()
                x += cellW
                col += 1
            }
            y += cellH
            row += 1
        }
        // Subtle glossy fold gradient across checkered strip
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.16), RGB(0x000000, alpha: 0.18)],
            start: CGPoint(x: folderLeft, y: stripTop),
            end: CGPoint(x: folderRight, y: stripBottom)
        )
        ctx.restoreGState()

        // Crisp racing red separator pinstripe
        ctx.setFillColor(RGB(0xEF233C).cg)
        ctx.fill(CGRect(x: folderLeft, y: stripBottom - 10, width: folderRight - folderLeft, height: 10))
        ctx.setFillColor(RGB(0xF8FAFC, alpha: 0.72).cg)
        ctx.fill(CGRect(x: folderLeft, y: stripBottom - 14, width: folderRight - folderLeft, height: 4))

        // Speed lines on lower canvas
        ctx.setStrokeColor(RGB(0xEF233C, alpha: 0.18).cg)
        ctx.setLineWidth(4)
        for i in 0..<4 {
            let ly = folderBottom + 60 + CGFloat(i) * 32
            ctx.move(to: CGPoint(x: folderLeft + 44 + CGFloat(i * 18), y: ly))
            ctx.addLine(to: CGPoint(x: folderLeft + 210 + CGFloat(i * 22), y: ly))
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Double beveled racing red chevrons pointing right
        func chevronPath(originX: CGFloat, centerY: CGFloat, width: CGFloat, halfH: CGFloat, slant: CGFloat) -> CGPath {
            drawPolygonPath([
                CGPoint(x: originX, y: centerY + halfH),
                CGPoint(x: originX + width, y: centerY + halfH),
                CGPoint(x: originX + width + slant, y: centerY),
                CGPoint(x: originX + width, y: centerY - halfH),
                CGPoint(x: originX, y: centerY - halfH),
                CGPoint(x: originX + slant, y: centerY),
            ])
        }

        let chevY: CGFloat = 382
        let rearChev = chevronPath(originX: 280, centerY: chevY, width: 140, halfH: 132, slant: 112)
        let frontChev = chevronPath(originX: 468, centerY: chevY, width: 162, halfH: 132, slant: 112)
        let accentChev = chevronPath(originX: 434, centerY: chevY, width: 22, halfH: 132, slant: 112)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 26, color: RGB(0xEF233C, alpha: 0.42).cg)
        ctx.addPath(rearChev)
        ctx.setFillColor(RGB(0xDC2626).cg)
        ctx.fillPath()
        ctx.addPath(frontChev)
        ctx.setFillColor(RGB(0xEF233C).cg)
        ctx.fillPath()
        ctx.restoreGState()

        for (p, bright) in [(rearChev, false), (frontChev, true)] {
            ctx.saveGState()
            ctx.addPath(p)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: bright ? [RGB(0xFF4D61), RGB(0xE11D38), RGB(0x990F22)] : [RGB(0xE11D38), RGB(0xB91C2E), RGB(0x7A0E1B)],
                start: CGPoint(x: 512, y: chevY + 134),
                end: CGPoint(x: 512, y: chevY - 134)
            )
            // Upper sheen band
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.14).cg)
            ctx.fill(CGRect(x: 240, y: chevY + 18, width: 560, height: 120))
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(p)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.25).cg)
            ctx.setLineWidth(2.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Crisp silver divider chevron stripe
        ctx.saveGState()
        ctx.addPath(accentChev)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF), RGB(0xCBD5E1), RGB(0x64748B)],
            start: CGPoint(x: 512, y: chevY + 132),
            end: CGPoint(x: 512, y: chevY - 132)
        )
        ctx.restoreGState()

        // Three glowing start-grid lights near bottom-right
        for i in 0..<3 {
            let lx = folderRight - 142 + CGFloat(i) * 34
            let ly = folderBottom + 56
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 10, color: RGB(0xEF233C, alpha: 0.85).cg)
            ctx.addEllipse(in: CGRect(x: lx - 9, y: ly - 9, width: 18, height: 18))
            ctx.setFillColor(i == 2 ? RGB(0x39FF14).cg : RGB(0xEF233C).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 5. Tabletop

    private static func renderTabletop() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x165E48),
            backBottom: RGB(0x093024),
            frontTop: RGB(0x14614A),
            frontMid: RGB(0x0D4534),
            frontBottom: RGB(0x06241B),
            backRimAlpha: 0.24,
            frontTopHighlightAlpha: 0.30,
            frontBorderAlpha: 0.16,
            peekContent: { c in
                drawPaperSheet(c, rect: CGRect(x: 150, y: 618, width: 724, height: 140), tint: RGB(0xFAF3E3), corner: 22)
                c.saveGState()
                c.setStrokeColor(RGB(0xC99B3B, alpha: 0.50).cg)
                c.setLineWidth(2.5)
                c.move(to: CGPoint(x: 190, y: 734))
                c.addLine(to: CGPoint(x: 834, y: 734))
                c.strokePath()
                c.restoreGState()
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.085, seed: 2505, blend: .softLight)

        // Velvet table overhead pool light
        drawRadialGradient(
            ctx,
            colors: [RGB(0x2FA37E, alpha: 0.34), RGB(0x06241B, alpha: 0.0)],
            center: CGPoint(x: 512, y: 448),
            radius: 390
        )
        ctx.restoreGState()

        // Ornate thin gold stitched border
        let borderRect = frontBounds.insetBy(dx: 28, dy: 28)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: borderRect, cornerWidth: 38, cornerHeight: 38, transform: nil))
        ctx.setStrokeColor(RGB(0xE8C76A, alpha: 0.55).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Corner sparkles
        drawSparkle(ctx, center: CGPoint(x: borderRect.minX + 34, y: borderRect.maxY - 34), size: 12, color: RGB(0xF6D479, alpha: 0.72))
        drawSparkle(ctx, center: CGPoint(x: borderRect.maxX - 34, y: borderRect.maxY - 34), size: 12, color: RGB(0xF6D479, alpha: 0.72))
        drawSparkle(ctx, center: CGPoint(x: borderRect.minX + 34, y: borderRect.minY + 34), size: 12, color: RGB(0xF6D479, alpha: 0.72))
        drawSparkle(ctx, center: CGPoint(x: borderRect.maxX - 34, y: borderRect.minY + 34), size: 12, color: RGB(0xF6D479, alpha: 0.72))

        // Faceted Ivory & Gold D20 Icosahedron
        drawD20(ctx, center: CGPoint(x: 512, y: 432), radius: 186)

        return ctx.makeImage()!
    }

    private static func drawD20(_ ctx: CGContext, center: CGPoint, radius: CGFloat) {
        // Outer hexagon vertices (pointing up)
        let outer: [CGPoint] = (0..<6).map { i in
            let a = (.pi / 2.0) + CGFloat(i) * (.pi / 3.0)
            return CGPoint(x: center.x + cos(a) * radius, y: center.y + sin(a) * radius)
        }
        // Inner main triangle vertices (shifted slightly up-centered)
        let rIn = radius * 0.58
        let inner: [CGPoint] = (0..<3).map { i in
            let a = (.pi / 2.0) + CGFloat(i) * (2.0 * .pi / 3.0)
            return CGPoint(x: center.x + cos(a) * rIn, y: center.y + sin(a) * rIn - 4)
        }

        let outline = drawPolygonPath(outer)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 32, color: RGB(0x000000, alpha: 0.52).cg)
        ctx.addPath(outline)
        ctx.setFillColor(RGB(0xF6ECDA).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Facets with directional ivory-to-warm-shadow shading
        let facets: [([CGPoint], RGB)] = [
            // Center face (bright cream)
            ([inner[0], inner[1], inner[2]], RGB(0xFFFDF7)),
            // Upper-left crown
            ([outer[0], outer[1], inner[0]], RGB(0xFBF4E4)),
            ([outer[1], inner[1], inner[0]], RGB(0xF3E6CD)),
            // Upper-right crown
            ([outer[0], inner[0], outer[5]], RGB(0xEDE0C5)),
            ([outer[5], inner[0], inner[2]], RGB(0xDFCBA8)),
            // Left lower
            ([outer[1], outer[2], inner[1]], RGB(0xE8D7B8)),
            ([outer[2], outer[3], inner[1]], RGB(0xD3BC96)),
            // Bottom bridge
            ([inner[1], outer[3], inner[2]], RGB(0xC6AD86)),
            // Right lower
            ([outer[5], inner[2], outer[4]], RGB(0xCDB58F)),
            ([outer[4], inner[2], outer[3]], RGB(0xB89C73)),
        ]

        for (pts, color) in facets {
            ctx.saveGState()
            ctx.addPath(drawPolygonPath(pts))
            ctx.setFillColor(color.cg)
            ctx.fillPath()
            ctx.setStrokeColor(RGB(0xD4A23E).cg)
            ctx.setLineWidth(4.5)
            ctx.setLineJoin(.round)
            ctx.addPath(drawPolygonPath(pts))
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Crisp metallic gold outer rim
        ctx.saveGState()
        ctx.addPath(outline)
        ctx.setLineWidth(9.0)
        ctx.setLineJoin(.round)
        ctx.replacePathWithStrokedPath()
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFF3B8), RGB(0xDAA538), RGB(0x8E5D16), RGB(0xF3CE6E)],
            start: CGPoint(x: center.x - radius, y: center.y + radius),
            end: CGPoint(x: center.x + radius, y: center.y - radius)
        )
        ctx.restoreGState()

        // Bold "20" centered in the front upward triangle
        let centroid = CGPoint(
            x: (inner[0].x + inner[1].x + inner[2].x) / 3.0,
            y: (inner[0].y + inner[1].y + inner[2].y) / 3.0
        )
        drawCenteredText(
            ctx,
            text: "20",
            center: CGPoint(x: centroid.x, y: centroid.y + 4),
            size: 76,
            weight: .heavy,
            color: RGB(0x8C5D14),
            kern: -2.0,
            serif: true
        )
        drawCenteredText(
            ctx,
            text: "20",
            center: CGPoint(x: centroid.x, y: centroid.y + 6.5),
            size: 76,
            weight: .heavy,
            color: RGB(0xC99228),
            kern: -2.0,
            serif: true
        )
    }

    // MARK: - 6. High Score

    private static func renderHighScore() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x7E22CE),
            backBottom: RGB(0x3B0764),
            frontTop: RGB(0x6D28D9),
            frontMid: RGB(0x3B1A7A),
            frontBottom: RGB(0x16143E),
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.34,
            frontBorderAlpha: 0.16,
            peekContent: { c in
                let r = CGRect(x: 150, y: 616, width: 724, height: 140)
                let p = CGPath(roundedRect: r, cornerWidth: 22, cornerHeight: 22, transform: nil)
                c.saveGState()
                c.setShadow(offset: CGSize(width: 0, height: -4), blur: 12, color: RGB(0x000000, alpha: 0.38).cg)
                c.addPath(p)
                c.setFillColor(RGB(0x181530).cg)
                c.fillPath()
                c.restoreGState()
                c.saveGState()
                c.addPath(p)
                c.clip()
                drawLinearGradient(
                    c,
                    colors: [RGB(0x22D3EE), RGB(0xE879F9)],
                    start: CGPoint(x: r.minX, y: r.maxY),
                    end: CGPoint(x: r.maxX, y: r.maxY)
                )
                c.setFillColor(RGB(0x181530).cg)
                c.fill(CGRect(x: r.minX, y: r.minY, width: r.width, height: r.height - 16))
                c.restoreGState()
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        // Synthwave cyan horizon glow + perspective grid on lower section
        drawRadialGradient(
            ctx,
            colors: [RGB(0x22D3EE, alpha: 0.32), RGB(0x22D3EE, alpha: 0.0)],
            center: CGPoint(x: 512, y: 318),
            radius: 360
        )

        let horizonY: CGFloat = 310
        ctx.setStrokeColor(RGB(0x22D3EE, alpha: 0.28).cg)
        ctx.setLineWidth(2.5)
        for i in 0..<5 {
            let t = CGFloat(i) / 4.0
            let gy = horizonY - (t * t) * 155
            ctx.move(to: CGPoint(x: folderLeft, y: gy))
            ctx.addLine(to: CGPoint(x: folderRight, y: gy))
        }
        for i in -5...5 {
            ctx.move(to: CGPoint(x: 512 + CGFloat(i) * 44, y: horizonY))
            ctx.addLine(to: CGPoint(x: 512 + CGFloat(i) * 145, y: folderBottom))
        }
        ctx.strokePath()

        // Subtle CRT scanlines
        ctx.setFillColor(RGB(0x000000, alpha: 0.07).cg)
        var sy = frontBounds.minY
        while sy < frontBounds.maxY {
            ctx.fill(CGRect(x: frontBounds.minX, y: sy, width: frontBounds.width, height: 3))
            sy += 9
        }
        ctx.restoreGState()

        // Pixel arcade joystick sprite
        drawPixelJoystick(ctx, center: CGPoint(x: 512, y: 446), pixel: 22)

        // Flanking pixel sparkles
        let starColor = RGB(0xFDE047)
        let leftStar = CGPoint(x: 248, y: 548)
        let rightStar = CGPoint(x: 774, y: 534)
        for sc in [leftStar, rightStar] {
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 12, color: starColor.alpha(0.8).cg)
            ctx.setFillColor(starColor.cg)
            ctx.fill(CGRect(x: sc.x - 8, y: sc.y - 24, width: 16, height: 48))
            ctx.fill(CGRect(x: sc.x - 24, y: sc.y - 8, width: 48, height: 16))
            ctx.restoreGState()
        }

        return ctx.makeImage()!
    }

    private static func drawPixelJoystick(_ ctx: CGContext, center: CGPoint, pixel: CGFloat) {
        // 15 cols x 15 rows pixel sprite (row 0 = top)
        // P=pink ball, H=ball highlight, D=deep pink, S=chrome shaft, B=dark base, C=cyan base rim, Y=yellow btn, M=magenta btn
        let sprite: [String] = [
            ".....PPP.......",
            "....PHPPP......",
            "....PPPPP......",
            "....PPPPP......",
            ".....DPD.......",
            "......S........",
            "......S........",
            "......S........",
            "....CCCCC......",
            "..CCCCCCCCCCC..",
            ".CBBBBBBBBBBBC.",
            ".CBBBBBYYBBMBC.",
            ".CBBBBBBBBBBBC.",
            ".CCCCCCCCCCCCC.",
        ]

        let palette: [Character: RGB] = [
            "P": RGB(0xEC4899),
            "H": RGB(0xFBCFE8),
            "D": RGB(0xBE185D),
            "S": RGB(0xE2E8F0),
            "B": RGB(0x1E1B4B),
            "C": RGB(0x22D3EE),
            "Y": RGB(0xFDE047),
            "M": RGB(0xF472B6),
        ]

        let rows = sprite.count
        let cols = sprite[0].count
        let originX = center.x - CGFloat(cols) * pixel * 0.5
        let originY = center.y + CGFloat(rows) * pixel * 0.5

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x000000, alpha: 0.48).cg)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        for (r, rowStr) in sprite.enumerated() {
            for (col, ch) in rowStr.enumerated() {
                guard let color = palette[ch] else { continue }
                let rect = CGRect(
                    x: originX + CGFloat(col) * pixel,
                    y: originY - CGFloat(r + 1) * pixel,
                    width: pixel + 0.5,
                    height: pixel + 0.5
                )
                ctx.setFillColor(color.cg)
                ctx.fill(rect)
            }
        }
        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }

    // MARK: - 7. Voice & Team

    private static func renderHeadset() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x3B465A),
            backBottom: RGB(0x1E2532),
            frontTop: RGB(0x333E50),
            frontMid: RGB(0x212938),
            frontBottom: RGB(0x121822),
            backRimAlpha: 0.22,
            frontTopHighlightAlpha: 0.28,
            frontBorderAlpha: 0.14,
            peekContent: { c in
                let r = CGRect(x: 152, y: 618, width: 720, height: 138)
                let p = CGPath(roundedRect: r, cornerWidth: 22, cornerHeight: 22, transform: nil)
                c.saveGState()
                c.setShadow(offset: CGSize(width: 0, height: -4), blur: 12, color: RGB(0x000000, alpha: 0.35).cg)
                c.addPath(p)
                c.setFillColor(RGB(0xE2E8F0).cg)
                c.fillPath()
                c.restoreGState()
                // Tiny blue status bar on peek card
                c.saveGState()
                c.setFillColor(RGB(0x3B82F6).cg)
                c.addPath(CGPath(roundedRect: CGRect(x: 192, y: 728, width: 120, height: 10), cornerWidth: 5, cornerHeight: 5, transform: nil))
                c.fillPath()
                c.restoreGState()
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.04, seed: 2507)
        drawRadialGradient(
            ctx,
            colors: [RGB(0x38BDF8, alpha: 0.28), RGB(0x2563EB, alpha: 0.0)],
            center: CGPoint(x: 512, y: 444),
            radius: 310
        )

        // Subtle acoustic dot grid in bottom corners
        ctx.setFillColor(RGB(0x93C5FD, alpha: 0.10).cg)
        for row in 0..<5 {
            for col in 0..<5 {
                let d: CGFloat = 18
                ctx.addEllipse(in: CGRect(x: folderLeft + 44 + CGFloat(col) * d, y: folderBottom + 44 + CGFloat(row) * d, width: 5, height: 5))
                ctx.addEllipse(in: CGRect(x: folderRight - 130 + CGFloat(col) * d, y: folderBottom + 44 + CGFloat(row) * d, width: 5, height: 5))
            }
        }
        ctx.fillPath()
        ctx.restoreGState()

        // Electric blue headset emblem
        let c = CGPoint(x: 512, y: 432)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: RGB(0x000000, alpha: 0.48).cg)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)

        // Flanking soundwave arcs
        let waves = CGMutablePath()
        let leftWaveCenter = CGPoint(x: c.x - 166, y: c.y - 16)
        let rightWaveCenter = CGPoint(x: c.x + 166, y: c.y - 16)
        let waveR: CGFloat = 52
        waves.move(to: CGPoint(x: leftWaveCenter.x + cos(2.35) * waveR, y: leftWaveCenter.y + sin(2.35) * waveR))
        waves.addArc(center: leftWaveCenter, radius: waveR, startAngle: 2.35, endAngle: 3.93, clockwise: false)
        waves.move(to: CGPoint(x: rightWaveCenter.x + cos(-0.78) * waveR, y: rightWaveCenter.y + sin(-0.78) * waveR))
        waves.addArc(center: rightWaveCenter, radius: waveR, startAngle: -0.78, endAngle: 0.78, clockwise: false)
        ctx.saveGState()
        ctx.addPath(waves)
        ctx.setStrokeColor(RGB(0x38BDF8, alpha: 0.55).cg)
        ctx.setLineWidth(7.5)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Headband arch
        let band = CGMutablePath()
        band.addArc(center: CGPoint(x: c.x, y: c.y + 12), radius: 146, startAngle: 0.08, endAngle: .pi - 0.08, clockwise: false)
        ctx.saveGState()
        ctx.addPath(band)
        ctx.setLineWidth(30)
        ctx.setLineCap(.round)
        ctx.replacePathWithStrokedPath()
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x7DD3FC), RGB(0x3B82F6), RGB(0x1D4ED8)],
            start: CGPoint(x: c.x - 160, y: c.y + 180),
            end: CGPoint(x: c.x + 160, y: c.y + 10)
        )
        ctx.restoreGState()

        // Headband inner cushion
        let cushion = CGMutablePath()
        cushion.addArc(center: CGPoint(x: c.x, y: c.y + 12), radius: 128, startAngle: 1.05, endAngle: .pi - 1.05, clockwise: false)
        ctx.saveGState()
        ctx.addPath(cushion)
        ctx.setStrokeColor(RGB(0x0F172A).cg)
        ctx.setLineWidth(14)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Metallic adjustment sliders
        for side: CGFloat in [-1, 1] {
            let sx = c.x + side * 145
            ctx.setFillColor(RGB(0xCBD5E1).cg)
            ctx.addPath(CGPath(roundedRect: CGRect(x: sx - 8, y: c.y + 4, width: 16, height: 34), cornerWidth: 5, cornerHeight: 5, transform: nil))
            ctx.fillPath()
        }

        // Earcups (outer metallic shell + inner cushion + glowing LED ring)
        for side: CGFloat in [-1, 1] {
            let ex = c.x + side * 136
            let ey = c.y - 24
            // Inner dark cushion
            let padRect = CGRect(x: ex - side * 26 - 24, y: ey - 68, width: 48, height: 136)
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: padRect, cornerWidth: 24, cornerHeight: 24, transform: nil))
            ctx.setFillColor(RGB(0x0F172A).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Outer blue shell
            let cupRect = CGRect(x: ex - 34, y: ey - 76, width: 68, height: 152)
            let cupPath = CGPath(roundedRect: cupRect, cornerWidth: 30, cornerHeight: 30, transform: nil)
            ctx.saveGState()
            ctx.addPath(cupPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0x7DD3FC), RGB(0x2563EB), RGB(0x1E3A8A)],
                start: CGPoint(x: cupRect.minX, y: cupRect.maxY),
                end: CGPoint(x: cupRect.maxX, y: cupRect.minY)
            )
            ctx.restoreGState()

            // Glowing LED accent strip
            let ledRect = CGRect(x: ex + side * 12 - 5, y: ey - 38, width: 10, height: 76)
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 12, color: RGB(0x38BDF8, alpha: 0.95).cg)
            ctx.addPath(CGPath(roundedRect: ledRect, cornerWidth: 5, cornerHeight: 5, transform: nil))
            ctx.setFillColor(RGB(0xE0F2FE).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        // Boom microphone
        let boom = CGMutablePath()
        boom.move(to: CGPoint(x: c.x - 126, y: c.y - 84))
        boom.addCurve(
            to: CGPoint(x: c.x - 16, y: c.y - 134),
            control1: CGPoint(x: c.x - 118, y: c.y - 132),
            control2: CGPoint(x: c.x - 64, y: c.y - 136)
        )
        ctx.saveGState()
        ctx.addPath(boom)
        ctx.setStrokeColor(RGB(0xCBD5E1).cg)
        ctx.setLineWidth(11)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Mic tip capsule with glowing indicator
        let micRect = CGRect(x: c.x - 32, y: c.y - 148, width: 46, height: 28)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: micRect, cornerWidth: 14, cornerHeight: 14, transform: nil))
        ctx.setFillColor(RGB(0x0F172A).cg)
        ctx.fillPath()
        ctx.setShadow(offset: .zero, blur: 10, color: RGB(0x38BDF8, alpha: 0.95).cg)
        ctx.addEllipse(in: CGRect(x: c.x - 2, y: c.y - 140, width: 12, height: 12))
        ctx.setFillColor(RGB(0x7DD3FC).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.endTransparencyLayer()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - 8. Achievements

    private static func renderTrophy() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x313136),
            backBottom: RGB(0x18181B),
            frontTop: RGB(0x2D2D32),
            frontMid: RGB(0x1D1D21),
            frontBottom: RGB(0x101013),
            backRimAlpha: 0.22,
            frontTopHighlightAlpha: 0.26,
            frontBorderAlpha: 0.14,
            peekContent: { c in
                drawPaperSheet(c, rect: CGRect(x: 152, y: 618, width: 720, height: 140), tint: RGB(0xFFF6DE), corner: 22)
                c.saveGState()
                c.setFillColor(RGB(0xF59E0B, alpha: 0.85).cg)
                c.fill(CGRect(x: 186, y: 730, width: 652, height: 10))
                c.restoreGState()
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.05, seed: 2508)

        // Warm gold halo + subtle sunbeam rays
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFBBF24, alpha: 0.34), RGB(0xD97706, alpha: 0.06), RGB(0x000000, alpha: 0.0)],
            center: CGPoint(x: 512, y: 454),
            radius: 360
        )

        let rayCenter = CGPoint(x: 512, y: 460)
        ctx.setFillColor(RGB(0xFDE68A, alpha: 0.04).cg)
        for i in 0..<12 {
            let a0 = CGFloat(i) * (.pi / 6.0)
            let a1 = a0 + 0.18
            let ray = CGMutablePath()
            ray.move(to: rayCenter)
            ray.addLine(to: CGPoint(x: rayCenter.x + cos(a0) * 520, y: rayCenter.y + sin(a0) * 520))
            ray.addLine(to: CGPoint(x: rayCenter.x + cos(a1) * 520, y: rayCenter.y + sin(a1) * 520))
            ray.closeSubpath()
            ctx.addPath(ray)
        }
        ctx.fillPath()
        ctx.restoreGState()

        // Gleaming Gold Trophy Cup
        let c = CGPoint(x: 512, y: 432)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: RGB(0x000000, alpha: 0.56).cg)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)

        // Sweeping curved handles
        for side: CGFloat in [-1, 1] {
            let handle = CGMutablePath()
            handle.move(to: CGPoint(x: c.x + side * 98, y: c.y + 128))
            handle.addCurve(
                to: CGPoint(x: c.x + side * 74, y: c.y - 2),
                control1: CGPoint(x: c.x + side * 204, y: c.y + 132),
                control2: CGPoint(x: c.x + side * 196, y: c.y - 16)
            )
            ctx.saveGState()
            ctx.addPath(handle)
            ctx.setLineWidth(24)
            ctx.setLineCap(.round)
            ctx.replacePathWithStrokedPath()
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFF3B8), RGB(0xF59E0B), RGB(0x92400E)],
                start: CGPoint(x: c.x + side * 170, y: c.y + 140),
                end: CGPoint(x: c.x + side * 90, y: c.y - 20)
            )
            ctx.restoreGState()
        }

        // Stem + collar
        let stem = CGPath(roundedRect: CGRect(x: c.x - 24, y: c.y - 102, width: 48, height: 84), cornerWidth: 10, cornerHeight: 10, transform: nil)
        ctx.saveGState()
        ctx.addPath(stem)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x92400E), RGB(0xFDE68A), RGB(0xD97706), RGB(0x78350F)],
            start: CGPoint(x: c.x - 24, y: c.y),
            end: CGPoint(x: c.x + 24, y: c.y)
        )
        ctx.restoreGState()

        // Stepped pedestal base
        let topBase = CGPath(roundedRect: CGRect(x: c.x - 68, y: c.y - 120, width: 136, height: 32), cornerWidth: 10, cornerHeight: 10, transform: nil)
        let botBase = CGPath(roundedRect: CGRect(x: c.x - 102, y: c.y - 168, width: 204, height: 54), cornerWidth: 12, cornerHeight: 12, transform: nil)
        ctx.saveGState()
        ctx.addPath(topBase)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xB45309), RGB(0xFDE68A), RGB(0xD97706), RGB(0x78350F)],
            start: CGPoint(x: c.x - 70, y: c.y),
            end: CGPoint(x: c.x + 70, y: c.y)
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(botBase)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x3F2B1D), RGB(0x271911), RGB(0x140C07)],
            start: CGPoint(x: c.x, y: c.y - 114),
            end: CGPoint(x: c.x, y: c.y - 168)
        )
        ctx.restoreGState()

        // Engraved gold nameplate on base
        let plate = CGPath(roundedRect: CGRect(x: c.x - 62, y: c.y - 152, width: 124, height: 22), cornerWidth: 5, cornerHeight: 5, transform: nil)
        ctx.saveGState()
        ctx.addPath(plate)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFDE68A), RGB(0xF59E0B), RGB(0xB45309)],
            start: CGPoint(x: c.x - 62, y: c.y - 140),
            end: CGPoint(x: c.x + 62, y: c.y - 140)
        )
        ctx.restoreGState()

        // Flared cup bowl
        let bowl = CGMutablePath()
        bowl.move(to: CGPoint(x: c.x - 116, y: c.y + 158))
        bowl.addLine(to: CGPoint(x: c.x + 116, y: c.y + 158))
        bowl.addCurve(
            to: CGPoint(x: c.x + 36, y: c.y - 36),
            control1: CGPoint(x: c.x + 112, y: c.y + 38),
            control2: CGPoint(x: c.x + 76, y: c.y - 20)
        )
        bowl.addLine(to: CGPoint(x: c.x - 36, y: c.y - 36))
        bowl.addCurve(
            to: CGPoint(x: c.x - 116, y: c.y + 158),
            control1: CGPoint(x: c.x - 76, y: c.y - 20),
            control2: CGPoint(x: c.x - 112, y: c.y + 38)
        )
        bowl.closeSubpath()

        ctx.saveGState()
        ctx.addPath(bowl)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xB45309), RGB(0xFDE68A), RGB(0xFFFBEB), RGB(0xF59E0B), RGB(0x78350F)],
            locations: [0.0, 0.25, 0.36, 0.72, 1.0],
            start: CGPoint(x: c.x - 118, y: c.y + 80),
            end: CGPoint(x: c.x + 118, y: c.y + 40)
        )
        // Curved glossy highlight strip
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.42).cg)
        ctx.addEllipse(in: CGRect(x: c.x - 76, y: c.y + 8, width: 32, height: 132))
        ctx.fillPath()
        ctx.restoreGState()

        // Cup top rim lip
        let rim = CGPath(roundedRect: CGRect(x: c.x - 126, y: c.y + 148, width: 252, height: 22), cornerWidth: 11, cornerHeight: 11, transform: nil)
        ctx.saveGState()
        ctx.addPath(rim)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFBEB), RGB(0xFBBF24), RGB(0xB45309)],
            start: CGPoint(x: c.x, y: c.y + 170),
            end: CGPoint(x: c.x, y: c.y + 148)
        )
        ctx.restoreGState()

        // Embossed star emblem on bowl
        let star = drawStarPath(center: CGPoint(x: c.x, y: c.y + 62), outerRadius: 42, innerRadius: 19, points: 5)
        ctx.saveGState()
        ctx.addPath(star)
        ctx.setFillColor(RGB(0x92400E, alpha: 0.75).cg)
        ctx.fillPath()
        ctx.addPath(star)
        ctx.setStrokeColor(RGB(0xFFFBEB, alpha: 0.65).cg)
        ctx.setLineWidth(2.5)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.endTransparencyLayer()
        ctx.restoreGState()

        // Sparkle accents
        drawSparkle(ctx, center: CGPoint(x: c.x - 178, y: c.y + 142), size: 22, color: RGB(0xFEF08A))
        drawSparkle(ctx, center: CGPoint(x: c.x + 176, y: c.y + 106), size: 16, color: RGB(0xFFFBEB))

        return ctx.makeImage()!
    }

    // MARK: - 9. Save Files

    private static func renderSaveFiles() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x1E3363),
            backBottom: RGB(0x0E1836),
            frontTop: RGB(0x1A2C56),
            frontMid: RGB(0x111E3D),
            frontBottom: RGB(0x091024),
            backRimAlpha: 0.24,
            frontTopHighlightAlpha: 0.30,
            frontBorderAlpha: 0.14,
            peekContent: { c in
                let r = CGRect(x: 156, y: 616, width: 712, height: 142)
                let p = CGPath(roundedRect: r, cornerWidth: 20, cornerHeight: 20, transform: nil)
                c.saveGState()
                c.setShadow(offset: CGSize(width: 0, height: -4), blur: 12, color: RGB(0x000000, alpha: 0.4).cg)
                c.addPath(p)
                c.setFillColor(RGB(0x142640).cg)
                c.fillPath()
                c.restoreGState()
                // Glowing emerald save-slot LED bar
                c.saveGState()
                c.setShadow(offset: .zero, blur: 10, color: RGB(0x10B981, alpha: 0.9).cg)
                c.addPath(CGPath(roundedRect: CGRect(x: 196, y: 730, width: 170, height: 10), cornerWidth: 5, cornerHeight: 5, transform: nil))
                c.setFillColor(RGB(0x34D399).cg)
                c.fillPath()
                c.restoreGState()
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.04, seed: 2509)

        // Emerald checkpoint glow
        drawRadialGradient(
            ctx,
            colors: [RGB(0x10B981, alpha: 0.36), RGB(0x059669, alpha: 0.08), RGB(0x000000, alpha: 0.0)],
            center: CGPoint(x: 512, y: 446),
            radius: 320
        )

        // Subtle circuit trace lines along edges
        ctx.setStrokeColor(RGB(0x34D399, alpha: 0.14).cg)
        ctx.setLineWidth(3.5)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        let traces: [[CGPoint]] = [
            [CGPoint(x: folderLeft + 46, y: 540), CGPoint(x: folderLeft + 112, y: 540), CGPoint(x: folderLeft + 150, y: 502)],
            [CGPoint(x: folderLeft + 46, y: 310), CGPoint(x: folderLeft + 128, y: 310), CGPoint(x: folderLeft + 168, y: 350)],
            [CGPoint(x: folderRight - 46, y: 540), CGPoint(x: folderRight - 112, y: 540), CGPoint(x: folderRight - 150, y: 502)],
            [CGPoint(x: folderRight - 46, y: 310), CGPoint(x: folderRight - 128, y: 310), CGPoint(x: folderRight - 168, y: 350)],
        ]
        for pts in traces {
            ctx.move(to: pts[0])
            for pt in pts.dropFirst() { ctx.addLine(to: pt) }
            ctx.strokePath()
            ctx.setFillColor(RGB(0x34D399, alpha: 0.25).cg)
            ctx.addEllipse(in: CGRect(x: pts.last!.x - 6, y: pts.last!.y - 6, width: 12, height: 12))
            ctx.fillPath()
        }
        ctx.restoreGState()

        // Glowing Emerald Faceted Heart / Checkpoint Gem
        let c = CGPoint(x: 512, y: 444)

        // Checkpoint pedestal glow ring
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: c.x - 108, y: c.y - 196, width: 216, height: 42))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0x34D399, alpha: 0.45), RGB(0x10B981, alpha: 0.0)],
            center: CGPoint(x: c.x, y: c.y - 175),
            radius: 108
        )
        ctx.restoreGState()

        let heart = drawPolygonPath([
            CGPoint(x: c.x, y: c.y - 148),
            CGPoint(x: c.x + 154, y: c.y + 8),
            CGPoint(x: c.x + 154, y: c.y + 86),
            CGPoint(x: c.x + 86, y: c.y + 148),
            CGPoint(x: c.x, y: c.y + 92),
            CGPoint(x: c.x - 86, y: c.y + 148),
            CGPoint(x: c.x - 154, y: c.y + 86),
            CGPoint(x: c.x - 154, y: c.y + 8),
        ])

        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 34, color: RGB(0x10B981, alpha: 0.72).cg)
        ctx.addPath(heart)
        ctx.setFillColor(RGB(0x10B981).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Inner facets for crisp gem geometry
        let midTop = CGPoint(x: c.x, y: c.y + 24)
        let innerBot = CGPoint(x: c.x, y: c.y - 68)
        let facets: [([CGPoint], RGB)] = [
            ([CGPoint(x: c.x - 86, y: c.y + 148), CGPoint(x: c.x, y: c.y + 92), midTop, CGPoint(x: c.x - 96, y: c.y + 62)], RGB(0xA7F3D0)),
            ([CGPoint(x: c.x - 86, y: c.y + 148), CGPoint(x: c.x - 96, y: c.y + 62), CGPoint(x: c.x - 154, y: c.y + 86)], RGB(0x6EE7B7)),
            ([CGPoint(x: c.x - 154, y: c.y + 86), CGPoint(x: c.x - 96, y: c.y + 62), CGPoint(x: c.x - 154, y: c.y + 8)], RGB(0x34D399)),
            ([CGPoint(x: c.x - 96, y: c.y + 62), midTop, innerBot, CGPoint(x: c.x - 154, y: c.y + 8)], RGB(0x10B981)),
            ([CGPoint(x: c.x - 154, y: c.y + 8), innerBot, CGPoint(x: c.x, y: c.y - 148)], RGB(0x059669)),
            ([CGPoint(x: c.x, y: c.y + 92), CGPoint(x: c.x + 86, y: c.y + 148), CGPoint(x: c.x + 96, y: c.y + 62), midTop], RGB(0x6EE7B7)),
            ([CGPoint(x: c.x + 86, y: c.y + 148), CGPoint(x: c.x + 154, y: c.y + 86), CGPoint(x: c.x + 96, y: c.y + 62)], RGB(0x34D399)),
            ([CGPoint(x: c.x + 154, y: c.y + 86), CGPoint(x: c.x + 154, y: c.y + 8), CGPoint(x: c.x + 96, y: c.y + 62)], RGB(0x10B981)),
            ([midTop, CGPoint(x: c.x + 96, y: c.y + 62), CGPoint(x: c.x + 154, y: c.y + 8), innerBot], RGB(0x059669)),
            ([innerBot, CGPoint(x: c.x + 154, y: c.y + 8), CGPoint(x: c.x, y: c.y - 148)], RGB(0x047857)),
        ]
        for (pts, col) in facets {
            let fp = drawPolygonPath(pts)
            ctx.saveGState()
            ctx.addPath(fp)
            ctx.setFillColor(col.cg)
            ctx.fillPath()
            ctx.setStrokeColor(RGB(0xECFDF5, alpha: 0.28).cg)
            ctx.setLineWidth(2.0)
            ctx.addPath(fp)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Bright center specular core
        let core = drawDiamond(ctx, center: CGPoint(x: c.x, y: c.y + 12), rx: 32, ry: 42)
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 16, color: RGB(0xECFDF5, alpha: 0.9).cg)
        ctx.addPath(core)
        ctx.setFillColor(RGB(0xECFDF5, alpha: 0.85).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Floating motes
        let motes: [(CGFloat, CGFloat, CGFloat)] = [
            (c.x - 196, c.y + 110, 12.0),
            (c.x + 194, c.y + 92, 10.0),
            (c.x + 172, c.y - 98, 8.0),
        ]
        for (mx, my, mr) in motes {
            ctx.saveGState()
            ctx.addPath(drawDiamond(ctx, center: CGPoint(x: mx, y: my), rx: mr, ry: mr * 1.25))
            ctx.setFillColor(RGB(0x6EE7B7, alpha: 0.88).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 10. Streaming

    private static func renderStreaming() -> CGImage {
        let ctx = makeContext(size: Int(S))
        let (_, front) = drawBaseFolder(
            ctx,
            backTop: RGB(0x282632),
            backBottom: RGB(0x131218),
            frontTop: RGB(0x22222A),
            frontMid: RGB(0x14141A),
            frontBottom: RGB(0x0B0B0F),
            backRimAlpha: 0.20,
            frontTopHighlightAlpha: 0.24,
            frontBorderAlpha: 0.12,
            peekContent: { c in
                let r = CGRect(x: 150, y: 618, width: 724, height: 140)
                let p = CGPath(roundedRect: r, cornerWidth: 22, cornerHeight: 22, transform: nil)
                c.saveGState()
                c.setShadow(offset: CGSize(width: 0, height: -4), blur: 12, color: RGB(0x000000, alpha: 0.38).cg)
                c.addPath(p)
                c.setFillColor(RGB(0x2A2933).cg)
                c.fillPath()
                c.restoreGState()
                // Tiny broadcast status lights
                let dots: [(CGFloat, RGB)] = [(202, RGB(0xFF3358)), (236, RGB(0xFBBF24)), (270, RGB(0x10B981))]
                for (dx, col) in dots {
                    c.saveGState()
                    c.addEllipse(in: CGRect(x: dx - 8, y: 726, width: 16, height: 16))
                    c.setFillColor(col.cg)
                    c.fillPath()
                    c.restoreGState()
                }
            }
        )

        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()
        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.045, seed: 2510)

        // Ruby broadcast studio glow
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFF2D55, alpha: 0.32), RGB(0xBE123C, alpha: 0.08), RGB(0x000000, alpha: 0.0)],
            center: CGPoint(x: 512, y: 400),
            radius: 340
        )
        ctx.restoreGState()

        // Top glowing "LIVE" badge pill
        let badgeRect = CGRect(x: 512 - 122, y: 518, width: 244, height: 84)
        let badgePath = CGPath(roundedRect: badgeRect, cornerWidth: 42, cornerHeight: 42, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 24, color: RGB(0xFF2D55, alpha: 0.62).cg)
        ctx.addPath(badgePath)
        ctx.setFillColor(RGB(0xE11D48).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(badgePath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFF4769), RGB(0xE11D48), RGB(0x9F1239)],
            start: CGPoint(x: 512, y: badgeRect.maxY),
            end: CGPoint(x: 512, y: badgeRect.minY)
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(badgePath)
        ctx.setStrokeColor(RGB(0xFFE4E6, alpha: 0.38).cg)
        ctx.setLineWidth(2.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Glowing white dot inside pill
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 10, color: RGB(0xFFFFFF, alpha: 0.9).cg)
        ctx.addEllipse(in: CGRect(x: badgeRect.minX + 34, y: badgeRect.midY - 12, width: 24, height: 24))
        ctx.setFillColor(RGB(0xFFFFFF).cg)
        ctx.fillPath()
        ctx.restoreGState()

        drawCenteredText(
            ctx,
            text: "LIVE",
            center: CGPoint(x: badgeRect.midX + 18, y: badgeRect.midY),
            size: 46,
            weight: .heavy,
            color: RGB(0xFFFFFF),
            kern: 3.0
        )

        // Concentric pulse wave arcs around glowing ruby center dot
        let pc = CGPoint(x: 512, y: 348)
        let ringRadii: [(CGFloat, CGFloat)] = [(78, 0.90), (132, 0.62), (186, 0.36)]
        for (r, alpha) in ringRadii {
            let arcs = CGMutablePath()
            let aStart: CGFloat = -0.62
            let aEnd: CGFloat = 0.62
            arcs.move(to: CGPoint(x: pc.x + cos(aStart) * r, y: pc.y + sin(aStart) * r))
            arcs.addArc(center: pc, radius: r, startAngle: aStart, endAngle: aEnd, clockwise: false)
            let bStart: CGFloat = .pi - 0.62
            let bEnd: CGFloat = .pi + 0.62
            arcs.move(to: CGPoint(x: pc.x + cos(bStart) * r, y: pc.y + sin(bStart) * r))
            arcs.addArc(center: pc, radius: r, startAngle: bStart, endAngle: bEnd, clockwise: false)
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 14, color: RGB(0xFF2D55, alpha: alpha * 0.85).cg)
            ctx.addPath(arcs)
            ctx.setStrokeColor(RGB(0xFF4769, alpha: alpha).cg)
            ctx.setLineWidth(14)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Center glowing ruby core orb
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 28, color: RGB(0xFF2D55, alpha: 0.92).cg)
        ctx.addEllipse(in: CGRect(x: pc.x - 42, y: pc.y - 42, width: 84, height: 84))
        ctx.setFillColor(RGB(0xFF2D55).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: pc.x - 42, y: pc.y - 42, width: 84, height: 84))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFE4E6), RGB(0xFF3358), RGB(0x9F1239)],
            center: CGPoint(x: pc.x - 14, y: pc.y + 16),
            radius: 62
        )
        ctx.restoreGState()

        // Horizontal pulse ECG/audio line extending under the orb
        let wave = CGMutablePath()
        wave.move(to: CGPoint(x: folderLeft + 74, y: 220))
        wave.addLine(to: CGPoint(x: 344, y: 220))
        wave.addLine(to: CGPoint(x: 382, y: 248))
        wave.addLine(to: CGPoint(x: 422, y: 190))
        wave.addLine(to: CGPoint(x: 462, y: 266))
        wave.addLine(to: CGPoint(x: 504, y: 176))
        wave.addLine(to: CGPoint(x: 548, y: 256))
        wave.addLine(to: CGPoint(x: 590, y: 196))
        wave.addLine(to: CGPoint(x: 626, y: 240))
        wave.addLine(to: CGPoint(x: 660, y: 220))
        wave.addLine(to: CGPoint(x: folderRight - 74, y: 220))

        strokeNeonPath(
            ctx,
            path: wave,
            colors: [RGB(0xFF2D55, alpha: 0.25), RGB(0xFF4769), RGB(0xFFE4E6), RGB(0xFF4769), RGB(0xFF2D55, alpha: 0.25)],
            start: CGPoint(x: folderLeft + 74, y: 220),
            end: CGPoint(x: folderRight - 74, y: 220),
            coreWidth: 6.5,
            glowWidth: 10.5,
            glowBlur: 14,
            glowColor: RGB(0xFF2D55, alpha: 0.72)
        )

        return ctx.makeImage()!
    }
}
