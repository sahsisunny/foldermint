import AppKit
import CoreGraphics
import Foundation

enum IndianFolkArtPack {
    private enum Motif {
        case warli
        case madhubani
        case kolam
        case gond
        case paisley
        case blockprint
        case kutch
        case pichwai
        case kalamkari
        case mandala
    }

    private struct FolkTheme {
        let id: String
        let name: String
        let motif: Motif
        let backTop: UInt32
        let backBottom: UInt32
        let frontTop: UInt32
        let frontBottom: UInt32
        let isLight: Bool
        let seed: UInt64
    }

    private static let themes: [FolkTheme] = [
        FolkTheme(
            id: "folk-warli",
            name: "Warli",
            motif: .warli,
            backTop: 0x7A301D,
            backBottom: 0x571E11,
            frontTop: 0xA8472B,
            frontBottom: 0x7C2E1B,
            isLight: false,
            seed: 12001
        ),
        FolkTheme(
            id: "folk-madhubani",
            name: "Madhubani",
            motif: .madhubani,
            backTop: 0xD4AE60,
            backBottom: 0xB88E40,
            frontTop: 0xF5E3B8,
            frontBottom: 0xE2C47F,
            isLight: true,
            seed: 12002
        ),
        FolkTheme(
            id: "folk-kolam",
            name: "Kolam",
            motif: .kolam,
            backTop: 0x1A2030,
            backBottom: 0x0F131E,
            frontTop: 0x262E44,
            frontBottom: 0x141926,
            isLight: false,
            seed: 12003
        ),
        FolkTheme(
            id: "folk-gond",
            name: "Gond",
            motif: .gond,
            backTop: 0x0A423D,
            backBottom: 0x062B28,
            frontTop: 0x116960,
            frontBottom: 0x093B37,
            isLight: false,
            seed: 12004
        ),
        FolkTheme(
            id: "folk-paisley",
            name: "Paisley",
            motif: .paisley,
            backTop: 0x8F184B,
            backBottom: 0x5E0D32,
            frontTop: 0xE57A14,
            frontBottom: 0xB03E08,
            isLight: true,
            seed: 12005
        ),
        FolkTheme(
            id: "folk-blockprint",
            name: "Block Print",
            motif: .blockprint,
            backTop: 0x162945,
            backBottom: 0x0E1B30,
            frontTop: 0x223E66,
            frontBottom: 0x142640,
            isLight: true,
            seed: 12006
        ),
        FolkTheme(
            id: "folk-kutch",
            name: "Mirror Work",
            motif: .kutch,
            backTop: 0x4E0E27,
            backBottom: 0x330819,
            frontTop: 0x7A183B,
            frontBottom: 0x4D0D25,
            isLight: false,
            seed: 12007
        ),
        FolkTheme(
            id: "folk-pichwai",
            name: "Lotus Pond",
            motif: .pichwai,
            backTop: 0x27574C,
            backBottom: 0x1B3E36,
            frontTop: 0x428777,
            frontBottom: 0x295E53,
            isLight: true,
            seed: 12008
        ),
        FolkTheme(
            id: "folk-kalamkari",
            name: "Kalamkari",
            motif: .kalamkari,
            backTop: 0x3E1112,
            backBottom: 0x27090A,
            frontTop: 0x671F20,
            frontBottom: 0x3B0E10,
            isLight: false,
            seed: 12009
        ),
        FolkTheme(
            id: "folk-mandala",
            name: "Mandala",
            motif: .mandala,
            backTop: 0x1D0C2B,
            backBottom: 0x11061A,
            frontTop: 0x321747,
            frontBottom: 0x180A26,
            isLight: false,
            seed: 12010
        ),
    ]

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packDir = resourcesDir.appendingPathComponent("IconPacks/IndianFolkArt")
        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for theme in themes {
            let image = renderFolkFolder(theme)
            let relPath = "IconPacks/IndianFolkArt/\(theme.id).png"
            try savePNG(image, to: packDir.appendingPathComponent("\(theme.id).png"))

            specs.append(IconSpec(
                id: theme.id,
                name: theme.name,
                category: "Indian Folk Art",
                packID: "pack-indian-folk-art",
                imagePath: relPath,
                isPaid: true
            ))
            rendered.append((theme.id, image))
            byID[theme.id] = image
        }

        let coverImage = renderFolkCover(
            left: byID["folk-warli"] ?? rendered[0].1,
            right: byID["folk-paisley"] ?? rendered[0].1,
            center: byID["folk-mandala"] ?? rendered[0].1
        )
        try savePNG(coverImage, to: coversDir.appendingPathComponent("indian-folk-art-cover.png"))

        let pack = PackSpec(
            id: "pack-indian-folk-art",
            name: "Indian Folk Art",
            description: "Ten vibrant heritage folders inspired by Warli, Madhubani, Kolam, Gond, Paisley, and block print motifs.",
            coverImagePath: "IconPacks/Covers/indian-folk-art-cover.png",
            isPaid: true,
            sortOrder: 12
        )
        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Core Folder Renderer

    private static func renderFolkFolder(_ theme: FolkTheme) -> CGImage {
        let ctx = makeContext(size: Int(S))
        let back = folderBackPath()
        let front = folderFrontPath()
        let frontRect = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        // 1. Ambient shadow
        drawAmbientFolderShadow(ctx)

        // 2. Back shell
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(theme.backTop), RGB(theme.backBottom)],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.14), RGB(0xFFFFFF, alpha: 0.0)],
            center: CGPoint(x: 240, y: tabTopY - 20),
            radius: 260
        )
        addSubtleNoise(ctx, rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom), opacity: 0.06, seed: theme.seed &+ 13)
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: theme.isLight ? 0.35 : 0.24)
        if theme.isLight {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // 3. Subtle handmade paper peek edge between shells
        let paperTint: RGB = theme.isLight ? RGB(0xFFFDF5) : RGB(0xF6ECD8)
        drawPaperSheet(ctx, rect: CGRect(x: 132, y: 650, width: 760, height: 92), tint: paperTint, corner: 18)

        // 4. Front drop shadow
        drawFrontDropShadow(ctx, front: front)

        // 5. Front artwork panel
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        drawLinearGradient(
            ctx,
            colors: [RGB(theme.frontTop), RGB(theme.frontBottom)],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )

        // Soft warm vignette focus light
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: theme.isLight ? 0.22 : 0.12), RGB(0x000000, alpha: 0.0)],
            center: CGPoint(x: 512, y: 454),
            radius: 420
        )

        switch theme.motif {
        case .warli: drawWarli(ctx, rect: frontRect)
        case .madhubani: drawMadhubani(ctx, rect: frontRect)
        case .kolam: drawKolam(ctx, rect: frontRect)
        case .gond: drawGond(ctx, rect: frontRect)
        case .paisley: drawPaisley(ctx, rect: frontRect)
        case .blockprint: drawBlockPrint(ctx, rect: frontRect)
        case .kutch: drawKutchMirrorWork(ctx, rect: frontRect)
        case .pichwai: drawPichwaiLotus(ctx, rect: frontRect)
        case .kalamkari: drawKalamkari(ctx, rect: frontRect)
        case .mandala: drawMandala(ctx, rect: frontRect)
        }

        // Tactile organic pigment / cloth grain
        addSubtleNoise(ctx, rect: frontRect, opacity: 0.065, seed: theme.seed, blend: .softLight)
        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: theme.isLight ? 0.42 : 0.26, borderAlpha: theme.isLight ? 0.20 : 0.14)

        if theme.isLight {
            ctx.saveGState()
            ctx.addPath(front)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        return ctx.makeImage()!
    }

    // MARK: - 1. Warli (Terracotta Mud + Rice-Paste Sun Circle & Tarpa Dance)

    private static func drawWarli(_ ctx: CGContext, rect: CGRect) {
        let paste = RGB(0xFAF2DF)
        let center = CGPoint(x: 512, y: 432)

        // Subtle horizontal mud-wall trowel striations
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.06).cg)
        ctx.setLineWidth(3.0)
        var sy = rect.minY + 12
        while sy < rect.maxY {
            ctx.move(to: CGPoint(x: rect.minX, y: sy))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: sy))
            sy += 22
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Outer Warli double border line + triangle sawtooth edge bands
        let inset = rect.insetBy(dx: 38, dy: 34)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: inset, cornerWidth: 34, cornerHeight: 34, transform: nil))
        ctx.setStrokeColor(paste.alpha(0.90).cg)
        ctx.setLineWidth(5.5)
        ctx.strokePath()

        let inner = inset.insetBy(dx: 22, dy: 22)
        ctx.addPath(CGPath(roundedRect: inner, cornerWidth: 24, cornerHeight: 24, transform: nil))
        ctx.setLineWidth(3.5)
        ctx.strokePath()

        // Top & bottom rhythmic Warli triangles
        let step: CGFloat = 28
        var tx = inset.minX + 38
        while tx + step <= inset.maxX - 38 {
            drawTriangle(ctx, p1: CGPoint(x: tx, y: inset.maxY), p2: CGPoint(x: tx + step, y: inset.maxY), p3: CGPoint(x: tx + step / 2, y: inset.maxY - 22), fill: paste.alpha(0.92))
            drawTriangle(ctx, p1: CGPoint(x: tx, y: inset.minY), p2: CGPoint(x: tx + step, y: inset.minY), p3: CGPoint(x: tx + step / 2, y: inset.minY + 22), fill: paste.alpha(0.92))
            tx += step + 4
        }
        // Left & right tiny dot pairs along border band
        var ty = inset.minY + 46
        while ty <= inset.maxY - 46 {
            ctx.addEllipse(in: CGRect(x: inset.minX + 6, y: ty - 4.5, width: 9, height: 9))
            ctx.addEllipse(in: CGRect(x: inset.maxX - 15, y: ty - 4.5, width: 9, height: 9))
            ty += 24
        }
        ctx.setFillColor(paste.cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Concentric Warli sun-mandala rings
        ctx.saveGState()
        for r in [188.0, 174.0, 118.0] {
            let rad = CGFloat(r)
            ctx.addEllipse(in: CGRect(x: center.x - rad, y: center.y - rad, width: rad * 2, height: rad * 2))
        }
        ctx.setStrokeColor(paste.cg)
        ctx.setLineWidth(3.5)
        ctx.strokePath()

        // Alternating radial sun rays around outer ring
        let rayCount = 32
        for i in 0..<rayCount {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / CGFloat(rayCount))
            let r1: CGFloat = 188
            let r2: CGFloat = (i % 2 == 0) ? 212 : 200
            ctx.move(to: CGPoint(x: center.x + cos(a) * r1, y: center.y + sin(a) * r1))
            ctx.addLine(to: CGPoint(x: center.x + cos(a) * r2, y: center.y + sin(a) * r2))
        }
        ctx.setLineWidth(3.5)
        ctx.setLineCap(.round)
        ctx.strokePath()

        // Ring of 10 stylized Tarpa dancers (joined-triangle torsos + dancing legs + linked arms)
        let dancerCount = 10
        let ringR: CGFloat = 148
        for i in 0..<dancerCount {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / CGFloat(dancerCount))
            ctx.saveGState()
            ctx.translateBy(x: center.x + cos(a) * ringR, y: center.y + sin(a) * ringR)
            ctx.rotate(by: a - CGFloat.pi / 2)
            drawWarliFigure(ctx, scale: 0.60, color: paste)
            ctx.restoreGState()
        }

        // Inner solar rosette center
        let sunCount = 12
        for i in 0..<sunCount {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / CGFloat(sunCount))
            let p1 = CGPoint(x: center.x + cos(a - 0.14) * 58, y: center.y + sin(a - 0.14) * 58)
            let p2 = CGPoint(x: center.x + cos(a + 0.14) * 58, y: center.y + sin(a + 0.14) * 58)
            let p3 = CGPoint(x: center.x + cos(a) * 102, y: center.y + sin(a) * 102)
            drawTriangle(ctx, p1: p1, p2: p2, p3: p3, fill: paste)
        }
        ctx.addEllipse(in: CGRect(x: center.x - 42, y: center.y - 42, width: 84, height: 84))
        ctx.setFillColor(RGB(0x8C3620).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: center.x - 36, y: center.y - 36, width: 72, height: 72))
        ctx.setStrokeColor(paste.cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()
        ctx.addEllipse(in: CGRect(x: center.x - 16, y: center.y - 16, width: 32, height: 32))
        ctx.setFillColor(paste.cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Flanking delicate Warli harvest trees in left & right spaces
        drawWarliTree(ctx, base: CGPoint(x: 196, y: 244), scale: 0.88, color: paste.alpha(0.90))
        drawWarliTree(ctx, base: CGPoint(x: 828, y: 244), scale: 0.88, color: paste.alpha(0.90))
    }

    private static func drawWarliFigure(_ ctx: CGContext, scale: CGFloat, color: RGB) {
        ctx.saveGState()
        ctx.scaleBy(x: scale, y: scale)
        // Upper & lower inverted triangle torso
        drawTriangle(ctx, p1: CGPoint(x: -18, y: 22), p2: CGPoint(x: 18, y: 22), p3: CGPoint(x: 0, y: 0), fill: color)
        drawTriangle(ctx, p1: CGPoint(x: 0, y: 0), p2: CGPoint(x: -18, y: -22), p3: CGPoint(x: 18, y: -22), fill: color)
        // Head
        ctx.addEllipse(in: CGRect(x: -9, y: 26, width: 18, height: 18))
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        // Raised linking arms & bent dancing legs
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(4.5)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.move(to: CGPoint(x: -16, y: 20))
        ctx.addLine(to: CGPoint(x: -36, y: 8))
        ctx.addLine(to: CGPoint(x: -44, y: 24))
        ctx.move(to: CGPoint(x: 16, y: 20))
        ctx.addLine(to: CGPoint(x: 36, y: 8))
        ctx.addLine(to: CGPoint(x: 44, y: 24))
        ctx.move(to: CGPoint(x: -10, y: -22))
        ctx.addLine(to: CGPoint(x: -18, y: -38))
        ctx.addLine(to: CGPoint(x: -8, y: -48))
        ctx.move(to: CGPoint(x: 10, y: -22))
        ctx.addLine(to: CGPoint(x: 18, y: -38))
        ctx.addLine(to: CGPoint(x: 24, y: -46))
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawWarliTree(_ ctx: CGContext, base: CGPoint, scale: CGFloat, color: RGB) {
        ctx.saveGState()
        ctx.translateBy(x: base.x, y: base.y)
        ctx.scaleBy(x: scale, y: scale)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(5)
        ctx.setLineCap(.round)
        // Main curving trunk + branching fronds
        ctx.move(to: .zero)
        ctx.addQuadCurve(to: CGPoint(x: 0, y: 170), control: CGPoint(x: -10, y: 85))
        ctx.strokePath()
        ctx.setLineWidth(3.5)
        for i in 0..<5 {
            let y = CGFloat(54 + i * 26)
            let span = CGFloat(44 - i * 6)
            ctx.move(to: CGPoint(x: -2, y: y))
            ctx.addQuadCurve(to: CGPoint(x: -span, y: y + 26), control: CGPoint(x: -span * 0.5, y: y + 4))
            ctx.move(to: CGPoint(x: 2, y: y))
            ctx.addQuadCurve(to: CGPoint(x: span, y: y + 26), control: CGPoint(x: span * 0.5, y: y + 4))
        }
        ctx.strokePath()
        // Dot tips along crown
        ctx.setFillColor(color.cg)
        for i in 0..<5 {
            let y = CGFloat(80 + i * 26)
            let span = CGFloat(44 - i * 6)
            ctx.addEllipse(in: CGRect(x: -span - 5, y: y - 5, width: 10, height: 10))
            ctx.addEllipse(in: CGRect(x: span - 5, y: y - 5, width: 10, height: 10))
        }
        ctx.addEllipse(in: CGRect(x: -6, y: 172, width: 12, height: 12))
        ctx.fillPath()
        ctx.restoreGState()
    }

    // MARK: - 2. Madhubani (Ochre Parchment + Double Border + Kachni Lotus & Twin Fish)

    private static func drawMadhubani(_ ctx: CGContext, rect: CGRect) {
        let ink = RGB(0x1E1612)
        let crimson = RGB(0xB92830)
        let turmeric = RGB(0xD88718)
        let leafGreen = RGB(0x2E6B4F)
        let cream = RGB(0xFAF0D7)

        // Authentic Madhubani double black/crimson geometric frame
        let outer = rect.insetBy(dx: 34, dy: 30)
        let mid = outer.insetBy(dx: 24, dy: 24)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: outer, cornerWidth: 34, cornerHeight: 34, transform: nil))
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(5.5)
        ctx.strokePath()

        ctx.addPath(CGPath(roundedRect: outer.insetBy(dx: 12, dy: 12), cornerWidth: 26, cornerHeight: 26, transform: nil))
        ctx.setStrokeColor(crimson.cg)
        ctx.setLineWidth(10)
        ctx.strokePath()

        ctx.addPath(CGPath(roundedRect: mid, cornerWidth: 20, cornerHeight: 20, transform: nil))
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()

        // Diagonal tick-marks inside border band
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(2.6)
        var x = outer.minX + 36
        while x < outer.maxX - 36 {
            ctx.move(to: CGPoint(x: x, y: outer.maxY))
            ctx.addLine(to: CGPoint(x: x + 12, y: mid.maxY))
            ctx.move(to: CGPoint(x: x, y: outer.minY))
            ctx.addLine(to: CGPoint(x: x + 12, y: mid.minY))
            x += 22
        }
        var y = outer.minY + 38
        while y < outer.maxY - 38 {
            ctx.move(to: CGPoint(x: outer.minX, y: y))
            ctx.addLine(to: CGPoint(x: mid.minX, y: y + 12))
            ctx.move(to: CGPoint(x: outer.maxX, y: y))
            ctx.addLine(to: CGPoint(x: mid.maxX, y: y + 12))
            y += 22
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Symmetrical leafy corner accents
        for sx in [-1.0, 1.0] {
            for sy in [-1.0, 1.0] {
                let cx = 512 + CGFloat(sx) * 320
                let cy = 432 + CGFloat(sy) * 184
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: cx - 18, y: cy - 18, width: 36, height: 36))
                ctx.setFillColor(turmeric.cg)
                ctx.fillPath()
                ctx.addEllipse(in: CGRect(x: cx - 18, y: cy - 18, width: 36, height: 36))
                ctx.setStrokeColor(ink.cg)
                ctx.setLineWidth(3)
                ctx.strokePath()
                ctx.addEllipse(in: CGRect(x: cx - 7, y: cy - 7, width: 14, height: 14))
                ctx.setFillColor(crimson.cg)
                ctx.fillPath()
                ctx.restoreGState()
            }
        }

        // Flanking sacred lotus leaves
        let leafAngles: [CGFloat] = [-0.62, 0.62]
        for (idx, a) in leafAngles.enumerated() {
            let side: CGFloat = idx == 0 ? -1 : 1
            ctx.saveGState()
            ctx.translateBy(x: 512 + side * 158, y: 404)
            ctx.rotate(by: a)
            let p = petalPath(length: 120, width: 64)
            ctx.addPath(p)
            ctx.setFillColor(leafGreen.cg)
            ctx.fillPath()
            ctx.addPath(p)
            ctx.setStrokeColor(ink.cg)
            ctx.setLineWidth(4)
            ctx.strokePath()
            // Fine kachni parallel veins
            ctx.setStrokeColor(ink.cg)
            ctx.setLineWidth(2)
            ctx.move(to: CGPoint(x: 0, y: 12))
            ctx.addLine(to: CGPoint(x: 0, y: 108))
            for vy in stride(from: CGFloat(24), through: CGFloat(92), by: 16) {
                ctx.move(to: CGPoint(x: 0, y: vy))
                ctx.addLine(to: CGPoint(x: -18, y: vy + 10))
                ctx.move(to: CGPoint(x: 0, y: vy))
                ctx.addLine(to: CGPoint(x: 18, y: vy + 10))
            }
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Mirrored twin fish motifs (classic Madhubani prosperity symbol)
        drawMadhubaniFish(ctx, center: CGPoint(x: 312, y: 468), flipX: false, ink: ink, crimson: crimson, turmeric: turmeric, cream: cream)
        drawMadhubaniFish(ctx, center: CGPoint(x: 712, y: 468), flipX: true, ink: ink, crimson: crimson, turmeric: turmeric, cream: cream)

        // Central symmetric Madhubani kachni lotus blossom
        let lc = CGPoint(x: 512, y: 440)
        // Outer crimson petal ring (12 petals)
        for i in 0..<12 {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / 12.0)
            ctx.saveGState()
            ctx.translateBy(x: lc.x, y: lc.y)
            ctx.rotate(by: a)
            let p = petalPath(length: 146, width: 52)
            ctx.addPath(p)
            ctx.setFillColor((i % 2 == 0 ? crimson : turmeric).cg)
            ctx.fillPath()
            ctx.saveGState()
            ctx.addPath(p)
            ctx.clip()
            // Fine diagonal kachni hatching lines
            ctx.setStrokeColor(ink.alpha(0.35).cg)
            ctx.setLineWidth(1.6)
            for hy in stride(from: CGFloat(14), through: CGFloat(140), by: 11) {
                ctx.move(to: CGPoint(x: -30, y: hy))
                ctx.addLine(to: CGPoint(x: 30, y: hy + 10))
            }
            ctx.strokePath()
            ctx.restoreGState()
            ctx.addPath(p)
            ctx.setStrokeColor(ink.cg)
            ctx.setLineWidth(3.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Inner cream petal ring
        for i in 0..<8 {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / 8.0) + CGFloat.pi / 8.0
            ctx.saveGState()
            ctx.translateBy(x: lc.x, y: lc.y)
            ctx.rotate(by: a)
            let p = petalPath(length: 92, width: 42)
            ctx.addPath(p)
            ctx.setFillColor(cream.cg)
            ctx.fillPath()
            ctx.addPath(p)
            ctx.setStrokeColor(ink.cg)
            ctx.setLineWidth(3.2)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Concentric black & gold flower core
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: lc.x - 42, y: lc.y - 42, width: 84, height: 84))
        ctx.setFillColor(turmeric.cg)
        ctx.fillPath()
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(4)
        ctx.strokePath()
        ctx.addEllipse(in: CGRect(x: lc.x - 20, y: lc.y - 20, width: 40, height: 40))
        ctx.setFillColor(crimson.cg)
        ctx.fillPath()
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(3)
        ctx.strokePath()
        ctx.restoreGState()

        // Lower water wave arcs grounding the lotus pond
        ctx.saveGState()
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(3.0)
        for row in 0..<2 {
            let wy = 248 + CGFloat(row) * 20
            var wx: CGFloat = 176
            while wx < 840 {
                ctx.move(to: CGPoint(x: wx + 22, y: wy))
                ctx.addArc(center: CGPoint(x: wx, y: wy), radius: 22, startAngle: 0, endAngle: CGFloat.pi, clockwise: false)
                wx += 44
            }
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawMadhubaniFish(
        _ ctx: CGContext,
        center: CGPoint,
        flipX: Bool,
        ink: RGB,
        crimson: RGB,
        turmeric: RGB,
        cream: RGB
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.scaleBy(x: flipX ? -0.92 : 0.92, y: 0.92)
        ctx.rotate(by: -0.26)

        // Tail fin
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: -44, y: 0))
        tail.addLine(to: CGPoint(x: -86, y: 34))
        tail.addQuadCurve(to: CGPoint(x: -86, y: -34), control: CGPoint(x: -66, y: 0))
        tail.closeSubpath()
        ctx.addPath(tail)
        ctx.setFillColor(turmeric.cg)
        ctx.fillPath()
        ctx.addPath(tail)
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(3.5)
        ctx.strokePath()

        // Fish body almond
        let body = CGMutablePath()
        body.move(to: CGPoint(x: 62, y: 0))
        body.addQuadCurve(to: CGPoint(x: -48, y: 0), control: CGPoint(x: 4, y: 48))
        body.addQuadCurve(to: CGPoint(x: 62, y: 0), control: CGPoint(x: 4, y: -48))
        body.closeSubpath()
        ctx.addPath(body)
        ctx.setFillColor(crimson.cg)
        ctx.fillPath()

        // Scale hatch arcs clipped inside body
        ctx.saveGState()
        ctx.addPath(body)
        ctx.clip()
        ctx.setStrokeColor(cream.alpha(0.9).cg)
        ctx.setLineWidth(2.4)
        for sx in stride(from: CGFloat(-26), through: CGFloat(14), by: 16) {
            ctx.move(to: CGPoint(x: sx + cos(CGFloat(-1.1)) * 22, y: sin(CGFloat(-1.1)) * 22))
            ctx.addArc(center: CGPoint(x: sx, y: 0), radius: 22, startAngle: -1.1, endAngle: 1.1, clockwise: false)
        }
        ctx.strokePath()
        ctx.restoreGState()

        ctx.addPath(body)
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(4.0)
        ctx.strokePath()

        // Large expressive Madhubani eye
        ctx.addEllipse(in: CGRect(x: 24, y: -7, width: 16, height: 16))
        ctx.setFillColor(cream.cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: 24, y: -7, width: 16, height: 16))
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(2.6)
        ctx.strokePath()
        ctx.addEllipse(in: CGRect(x: 29, y: -2, width: 7, height: 7))
        ctx.setFillColor(ink.cg)
        ctx.fillPath()

        ctx.restoreGState()
    }

    // MARK: - 3. Kolam (Deep Indigo Stone + Crisp Symmetrical Rice-Flour Looping Rangoli)

    private static func drawKolam(_ ctx: CGContext, rect: CGRect) {
        let chalk = RGB(0xF8F7F2)
        let kumkum = RGB(0xD43F34)
        let turmeric = RGB(0xE8AD30)
        let center = CGPoint(x: 512, y: 432)

        // Subtle stone threshold border frame
        let frame = rect.insetBy(dx: 40, dy: 34)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 34, cornerHeight: 34, transform: nil))
        ctx.setStrokeColor(chalk.alpha(0.24).cg)
        ctx.setLineWidth(2.5)
        ctx.setLineDash(phase: 0, lengths: [10, 10])
        ctx.strokePath()
        ctx.restoreGState()

        // Corner micro-kolam petal flourishes
        for sx in [-1.0, 1.0] {
            for sy in [-1.0, 1.0] {
                let cx = 512 + CGFloat(sx) * 336
                let cy = 432 + CGFloat(sy) * 188
                for i in 0..<4 {
                    let a = CGFloat(i) * CGFloat.pi / 2 + CGFloat.pi / 4
                    ctx.saveGState()
                    ctx.translateBy(x: cx, y: cy)
                    ctx.rotate(by: a)
                    let p = petalPath(length: 30, width: 16)
                    ctx.addPath(p)
                    ctx.setStrokeColor(chalk.alpha(0.58).cg)
                    ctx.setLineWidth(2.5)
                    ctx.strokePath()
                    ctx.restoreGState()
                }
                ctx.addEllipse(in: CGRect(x: cx - 4.5, y: cy - 4.5, width: 9, height: 9))
                ctx.setFillColor(turmeric.cg)
                ctx.fillPath()
            }
        }

        // Authentic Pulli dot grid (rotated diamond 1-3-5-3-1 matrix)
        let step: CGFloat = 68
        var dots: [CGPoint] = []
        for row in -2...2 {
            let halfCols = 2 - abs(row)
            for col in -halfCols...halfCols {
                dots.append(CGPoint(x: center.x + CGFloat(col) * step, y: center.y + CGFloat(row) * step))
            }
        }

        // Continuous Sikku Kolam looping diamond & clover strokes (double-line chalk glow)
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 8, color: chalk.alpha(0.28).cg)
        ctx.setStrokeColor(chalk.cg)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // Outer four-lobe looping figure-8 path around the diamond pullis
        let outerLoop = CGMutablePath()
        let R: CGFloat = step * 2.55
        let lobe: CGFloat = step * 1.48
        outerLoop.move(to: CGPoint(x: center.x, y: center.y + R))
        outerLoop.addCurve(
            to: CGPoint(x: center.x + R, y: center.y),
            control1: CGPoint(x: center.x + lobe * 0.72, y: center.y + R),
            control2: CGPoint(x: center.x + R, y: center.y + lobe * 0.72)
        )
        outerLoop.addCurve(
            to: CGPoint(x: center.x, y: center.y - R),
            control1: CGPoint(x: center.x + R, y: center.y - lobe * 0.72),
            control2: CGPoint(x: center.x + lobe * 0.72, y: center.y - R)
        )
        outerLoop.addCurve(
            to: CGPoint(x: center.x - R, y: center.y),
            control1: CGPoint(x: center.x - lobe * 0.72, y: center.y - R),
            control2: CGPoint(x: center.x - R, y: center.y - lobe * 0.72)
        )
        outerLoop.addCurve(
            to: CGPoint(x: center.x, y: center.y + R),
            control1: CGPoint(x: center.x - R, y: center.y + lobe * 0.72),
            control2: CGPoint(x: center.x - lobe * 0.72, y: center.y + R)
        )
        ctx.addPath(outerLoop)
        ctx.setLineWidth(7.5)
        ctx.strokePath()

        // Diagonal braided infinity loops enclosing cardinal dots
        for a in [CGFloat(0), CGFloat.pi / 4, CGFloat.pi / 2, 3 * CGFloat.pi / 4] {
            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.rotate(by: a)
            let ovalW: CGFloat = (a == 0 || a == CGFloat.pi / 2) ? 390 : 284
            let ovalH: CGFloat = (a == 0 || a == CGFloat.pi / 2) ? 108 : 132
            ctx.addEllipse(in: CGRect(x: -ovalW / 2, y: -ovalH / 2, width: ovalW, height: ovalH))
            ctx.setLineWidth(6.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Inner crisp square-diamond Sikku knot
        let midR: CGFloat = step * 1.65
        let sq1 = CGMutablePath()
        sq1.move(to: CGPoint(x: center.x, y: center.y + midR))
        sq1.addLine(to: CGPoint(x: center.x + midR, y: center.y))
        sq1.addLine(to: CGPoint(x: center.x, y: center.y - midR))
        sq1.addLine(to: CGPoint(x: center.x - midR, y: center.y))
        sq1.closeSubpath()
        ctx.addPath(sq1)
        ctx.setLineWidth(5.5)
        ctx.strokePath()

        let sq2 = CGRect(x: center.x - midR * 0.68, y: center.y - midR * 0.68, width: midR * 1.36, height: midR * 1.36)
        ctx.addPath(CGPath(roundedRect: sq2, cornerWidth: 16, cornerHeight: 16, transform: nil))
        ctx.setLineWidth(5.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Crisp dot grid (pullis) glowing at every intersection
        for (i, d) in dots.enumerated() {
            let isCenter = (i == dots.count / 2)
            let rad: CGFloat = isCenter ? 14 : 8.5
            ctx.addEllipse(in: CGRect(x: d.x - rad, y: d.y - rad, width: rad * 2, height: rad * 2))
            ctx.setFillColor((isCenter ? kumkum : chalk).cg)
            ctx.fillPath()
            if isCenter {
                ctx.addEllipse(in: CGRect(x: d.x - rad, y: d.y - rad, width: rad * 2, height: rad * 2))
                ctx.setStrokeColor(turmeric.cg)
                ctx.setLineWidth(3.5)
                ctx.strokePath()
            }
        }

        // Cardinal kumkum bindis on the outer four tips
        for pt in [
            CGPoint(x: center.x, y: center.y + R),
            CGPoint(x: center.x, y: center.y - R),
            CGPoint(x: center.x + R, y: center.y),
            CGPoint(x: center.x - R, y: center.y),
        ] {
            ctx.addEllipse(in: CGRect(x: pt.x - 10, y: pt.y - 10, width: 20, height: 20))
            ctx.setFillColor(kumkum.cg)
            ctx.fillPath()
            ctx.addEllipse(in: CGRect(x: pt.x - 10, y: pt.y - 10, width: 20, height: 20))
            ctx.setStrokeColor(chalk.cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
        }
    }

    // MARK: - 4. Gond (Emerald Teal + Rhythmic Dashed Bird & Mahua Leaves)

    private static func drawGond(_ ctx: CGContext, rect: CGRect) {
        let cream = RGB(0xFBF2DC)
        let mango = RGB(0xF4A236)
        let coral = RGB(0xE85C3D)
        let turq = RGB(0x2EC4B6)
        let deepInk = RGB(0x062422)

        // Subtle sweeping background dotted vine arcs
        ctx.saveGState()
        ctx.setStrokeColor(turq.alpha(0.32).cg)
        ctx.setLineWidth(3.0)
        ctx.setLineDash(phase: 0, lengths: [6, 12])
        ctx.move(to: CGPoint(x: rect.minX + 30, y: 270))
        ctx.addCurve(to: CGPoint(x: rect.maxX - 30, y: 580), control1: CGPoint(x: 320, y: 660), control2: CGPoint(x: 680, y: 190))
        ctx.strokePath()
        ctx.restoreGState()

        // Sweeping Gond Mahua leaves framing left & right
        drawGondLeaf(ctx, origin: CGPoint(x: 208, y: 238), angle: -0.44, scale: 1.05, fill: turq, stroke: deepInk, dashColor: cream)
        drawGondLeaf(ctx, origin: CGPoint(x: 822, y: 288), angle: 0.56, scale: 0.94, fill: mango, stroke: deepInk, dashColor: deepInk.alpha(0.65))

        // Curving Gond stylized bird silhouette (center hero)
        ctx.saveGState()
        ctx.translateBy(x: 500, y: 422)

        // Flowing triple-tail plumes with rhythmic dashes
        for i in 0..<3 {
            let offset = CGFloat(i) * 0.24 - 0.16
            ctx.saveGState()
            ctx.translateBy(x: -54, y: -38)
            ctx.rotate(by: 2.38 + offset)
            let plume = petalPath(length: 215 - CGFloat(i) * 18, width: 48)
            ctx.addPath(plume)
            ctx.setFillColor((i == 0 ? coral : (i == 1 ? mango : turq)).cg)
            ctx.fillPath()
            ctx.saveGState()
            ctx.addPath(plume)
            ctx.clip()
            drawGondDashPattern(ctx, bounds: CGRect(x: -36, y: 0, width: 72, height: 220), color: cream, spacing: 16, dashed: true)
            ctx.restoreGState()
            ctx.addPath(plume)
            ctx.setStrokeColor(deepInk.cg)
            ctx.setLineWidth(4)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Curved bird body + neck + head
        let body = CGMutablePath()
        body.move(to: CGPoint(x: -66, y: -36))
        body.addCurve(to: CGPoint(x: 88, y: 122), control1: CGPoint(x: -20, y: 92), control2: CGPoint(x: 42, y: 170))
        body.addCurve(to: CGPoint(x: 138, y: 146), control1: CGPoint(x: 108, y: 158), control2: CGPoint(x: 128, y: 162))
        body.addCurve(to: CGPoint(x: 122, y: 74), control1: CGPoint(x: 160, y: 128), control2: CGPoint(x: 152, y: 88))
        body.addCurve(to: CGPoint(x: -66, y: -36), control1: CGPoint(x: 102, y: -62), control2: CGPoint(x: -14, y: -116))
        body.closeSubpath()

        ctx.addPath(body)
        ctx.setFillColor(coral.cg)
        ctx.fillPath()
        ctx.saveGState()
        ctx.addPath(body)
        ctx.clip()
        // Rhythmic fine white dashed strokes sweeping along bird body
        drawGondDashPattern(ctx, bounds: CGRect(x: -90, y: -110, width: 260, height: 280), color: cream.alpha(0.92), spacing: 16, dashed: true)
        ctx.restoreGState()
        ctx.addPath(body)
        ctx.setStrokeColor(deepInk.cg)
        ctx.setLineWidth(5)
        ctx.strokePath()

        // Bold crested plume dots atop head
        for (ox, oy) in [(98, 176), (118, 190), (140, 184)] {
            ctx.setStrokeColor(mango.cg)
            ctx.setLineWidth(4)
            ctx.move(to: CGPoint(x: 112, y: 152))
            ctx.addLine(to: CGPoint(x: CGFloat(ox), y: CGFloat(oy)))
            ctx.strokePath()
            ctx.addEllipse(in: CGRect(x: CGFloat(ox) - 8, y: CGFloat(oy) - 8, width: 16, height: 16))
            ctx.setFillColor(cream.cg)
            ctx.fillPath()
        }

        // Sharp curved beak & expressive round eye
        let beak = CGMutablePath()
        beak.move(to: CGPoint(x: 146, y: 132))
        beak.addLine(to: CGPoint(x: 196, y: 114))
        beak.addLine(to: CGPoint(x: 146, y: 104))
        beak.closeSubpath()
        ctx.addPath(beak)
        ctx.setFillColor(mango.cg)
        ctx.fillPath()
        ctx.addPath(beak)
        ctx.setStrokeColor(deepInk.cg)
        ctx.setLineWidth(3.5)
        ctx.strokePath()

        ctx.addEllipse(in: CGRect(x: 108, y: 116, width: 22, height: 22))
        ctx.setFillColor(cream.cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: 115, y: 123, width: 10, height: 10))
        ctx.setFillColor(deepInk.cg)
        ctx.fillPath()

        // Layered patterned mango wing panel
        let wing = CGMutablePath()
        wing.move(to: CGPoint(x: 56, y: 36))
        wing.addCurve(to: CGPoint(x: -54, y: -12), control1: CGPoint(x: 24, y: 58), control2: CGPoint(x: -24, y: 24))
        wing.addCurve(to: CGPoint(x: 56, y: 36), control1: CGPoint(x: -14, y: -56), control2: CGPoint(x: 68, y: -26))
        wing.closeSubpath()
        ctx.addPath(wing)
        ctx.setFillColor(mango.cg)
        ctx.fillPath()
        ctx.saveGState()
        ctx.addPath(wing)
        ctx.clip()
        // Gond signature dot-clusters inside wing
        ctx.setFillColor(deepInk.alpha(0.76).cg)
        var wy: CGFloat = -50
        while wy < 56 {
            var wx: CGFloat = -58
            while wx < 68 {
                ctx.addEllipse(in: CGRect(x: wx, y: wy, width: 6, height: 6))
                wx += 14
            }
            wy += 14
        }
        ctx.fillPath()
        ctx.restoreGState()
        ctx.addPath(wing)
        ctx.setStrokeColor(deepInk.cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()

        ctx.restoreGState()
    }

    private static func drawGondLeaf(
        _ ctx: CGContext,
        origin: CGPoint,
        angle: CGFloat,
        scale: CGFloat,
        fill: RGB,
        stroke: RGB,
        dashColor: RGB
    ) {
        ctx.saveGState()
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.rotate(by: angle)
        ctx.scaleBy(x: scale, y: scale)
        let leaf = petalPath(length: 224, width: 92)
        ctx.addPath(leaf)
        ctx.setFillColor(fill.cg)
        ctx.fillPath()
        ctx.saveGState()
        ctx.addPath(leaf)
        ctx.clip()
        ctx.setStrokeColor(stroke.alpha(0.55).cg)
        ctx.setLineWidth(3.5)
        ctx.move(to: .zero)
        ctx.addLine(to: CGPoint(x: 0, y: 214))
        ctx.strokePath()
        drawGondDashPattern(ctx, bounds: CGRect(x: -54, y: 0, width: 108, height: 224), color: dashColor, spacing: 18, dashed: true)
        ctx.restoreGState()
        ctx.addPath(leaf)
        ctx.setStrokeColor(stroke.cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawGondDashPattern(_ ctx: CGContext, bounds: CGRect, color: RGB, spacing: CGFloat, dashed: Bool) {
        ctx.saveGState()
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(3.2)
        ctx.setLineCap(.round)
        if dashed {
            ctx.setLineDash(phase: 0, lengths: [9, 8])
        }
        var y = bounds.minY
        while y < bounds.maxY {
            ctx.move(to: CGPoint(x: bounds.minX, y: y))
            ctx.addQuadCurve(to: CGPoint(x: bounds.maxX, y: y + 10), control: CGPoint(x: bounds.midX, y: y - 16))
            y += spacing
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 5. Paisley (Royal Saffron & Magenta + Ornate Teardrop Kairi Motif)

    private static func drawPaisley(_ ctx: CGContext, rect: CGRect) {
        let magenta = RGB(0x9E144E)
        let ruby = RGB(0x6D0B35)
        let gold = RGB(0xF8CC4E)
        let ivory = RGB(0xFFF4D6)

        // Subtle royal gold woven top & bottom bands
        let topBand = CGRect(x: rect.minX, y: rect.maxY - 54, width: rect.width, height: 54)
        let botBand = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: 54)
        ctx.saveGState()
        ctx.setFillColor(ruby.cg)
        ctx.fill(topBand)
        ctx.fill(botBand)
        ctx.setFillColor(gold.cg)
        ctx.fill(CGRect(x: rect.minX, y: topBand.minY - 5, width: rect.width, height: 6))
        ctx.fill(CGRect(x: rect.minX, y: botBand.maxY - 1, width: rect.width, height: 6))
        // Diamond pip row inside bands
        var bx = rect.minX + 42
        while bx < rect.maxX - 30 {
            for by in [topBand.midY, botBand.midY] {
                let d = CGMutablePath()
                d.move(to: CGPoint(x: bx, y: by + 11))
                d.addLine(to: CGPoint(x: bx + 11, y: by))
                d.addLine(to: CGPoint(x: bx, y: by - 11))
                d.addLine(to: CGPoint(x: bx - 11, y: by))
                d.closeSubpath()
                ctx.addPath(d)
            }
            bx += 38
        }
        ctx.setFillColor(gold.cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Flanking mini mirrored paisleys
        drawOrnatePaisley(ctx, center: CGPoint(x: 256, y: 404), scale: 0.44, angle: 0.36, fill: magenta, inner: ruby, gold: gold, ivory: ivory)
        drawOrnatePaisley(ctx, center: CGPoint(x: 768, y: 404), scale: 0.44, angle: -0.36, fill: magenta, inner: ruby, gold: gold, ivory: ivory, flipX: true)

        // Center hero sculptural paisley (kairi)
        drawOrnatePaisley(ctx, center: CGPoint(x: 506, y: 422), scale: 1.0, angle: -0.06, fill: magenta, inner: ruby, gold: gold, ivory: ivory)
    }

    private static func drawOrnatePaisley(
        _ ctx: CGContext,
        center: CGPoint,
        scale: CGFloat,
        angle: CGFloat,
        fill: RGB,
        inner: RGB,
        gold: RGB,
        ivory: RGB,
        flipX: Bool = false
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: angle)
        ctx.scaleBy(x: flipX ? -scale : scale, y: scale)

        let outer = paisleyPath(scale: 1.0)
        // Outer beaded halo dots
        ctx.saveGState()
        ctx.addPath(paisleyPath(scale: 1.12))
        ctx.setStrokeColor(ivory.alpha(0.85).cg)
        ctx.setLineWidth(7.5)
        ctx.setLineCap(.round)
        ctx.setLineDash(phase: 0, lengths: [1, 22])
        ctx.strokePath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 26, color: RGB(0x000000, alpha: 0.34).cg)
        ctx.addPath(outer)
        ctx.setFillColor(fill.cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Double gold & ivory outline
        ctx.addPath(outer)
        ctx.setStrokeColor(gold.cg)
        ctx.setLineWidth(11)
        ctx.strokePath()
        ctx.addPath(outer)
        ctx.setStrokeColor(ivory.cg)
        ctx.setLineWidth(3.5)
        ctx.strokePath()

        // Second nested chamber
        let mid = paisleyPath(scale: 0.72)
        ctx.saveGState()
        ctx.translateBy(x: -6, y: -6)
        ctx.addPath(mid)
        ctx.setFillColor(inner.cg)
        ctx.fillPath()
        ctx.addPath(mid)
        ctx.setStrokeColor(gold.cg)
        ctx.setLineWidth(5)
        ctx.strokePath()
        ctx.restoreGState()

        // Floral rosette inside base belly of paisley
        let rc = CGPoint(x: -6, y: -38)
        for i in 0..<8 {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / 8.0)
            ctx.saveGState()
            ctx.translateBy(x: rc.x, y: rc.y)
            ctx.rotate(by: a)
            let p = petalPath(length: 62, width: 26)
            ctx.addPath(p)
            ctx.setFillColor((i % 2 == 0 ? gold : ivory).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.addEllipse(in: CGRect(x: rc.x - 18, y: rc.y - 18, width: 36, height: 36))
        ctx.setFillColor(fill.cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: rc.x - 10, y: rc.y - 10, width: 20, height: 20))
        ctx.setFillColor(gold.cg)
        ctx.fillPath()

        ctx.restoreGState()
    }

    private static func paisleyPath(scale s: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -14 * s, y: -158 * s))
        p.addCurve(to: CGPoint(x: 118 * s, y: -22 * s), control1: CGPoint(x: 78 * s, y: -162 * s), control2: CGPoint(x: 128 * s, y: -96 * s))
        p.addCurve(to: CGPoint(x: 42 * s, y: 176 * s), control1: CGPoint(x: 108 * s, y: 58 * s), control2: CGPoint(x: 92 * s, y: 138 * s))
        p.addCurve(to: CGPoint(x: -36 * s, y: 116 * s), control1: CGPoint(x: 16 * s, y: 196 * s), control2: CGPoint(x: -54 * s, y: 168 * s))
        p.addCurve(to: CGPoint(x: -120 * s, y: -28 * s), control1: CGPoint(x: -18 * s, y: 62 * s), control2: CGPoint(x: -124 * s, y: 64 * s))
        p.addCurve(to: CGPoint(x: -14 * s, y: -158 * s), control1: CGPoint(x: -116 * s, y: -104 * s), control2: CGPoint(x: -78 * s, y: -156 * s))
        p.closeSubpath()
        return p
    }

    // MARK: - 6. Block Print (Indigo & Ivory Jaipur Repeating Diamond Floral Woodblock)

    private static func drawBlockPrint(_ ctx: CGContext, rect: CGRect) {
        let ivory = RGB(0xF5EFE0)
        let midBlue = RGB(0x466B96)
        let madder = RGB(0xC25949)
        let indigo = RGB(0x162945)

        // Subtle cotton slub horizontal weave
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.05).cg)
        ctx.setLineWidth(1.5)
        var wy = rect.minY
        while wy < rect.maxY {
            ctx.move(to: CGPoint(x: rect.minX, y: wy))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: wy))
            wy += 6
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Repeating Jaipur ogee/diamond woodblock lattice
        let cellW: CGFloat = 112
        let cellH: CGFloat = 112
        let rows = 6
        let cols = 10
        let startX = rect.minX - 24
        let startY = rect.minY + 46

        ctx.saveGState()
        for r in 0..<rows {
            for c in 0..<cols {
                let cx = startX + CGFloat(c) * cellW + (r % 2 == 1 ? cellW / 2 : 0)
                let cy = startY + CGFloat(r) * (cellH * 0.72)

                // Diamond ogee frame
                let d = CGMutablePath()
                d.move(to: CGPoint(x: cx, y: cy + cellH * 0.36))
                d.addLine(to: CGPoint(x: cx + cellW * 0.5, y: cy))
                d.addLine(to: CGPoint(x: cx, y: cy - cellH * 0.36))
                d.addLine(to: CGPoint(x: cx - cellW * 0.5, y: cy))
                d.closeSubpath()
                ctx.addPath(d)
                ctx.setStrokeColor(ivory.alpha(0.76).cg)
                ctx.setLineWidth(3.0)
                ctx.strokePath()

                // Carved woodblock 8-petal floral stamp inside each diamond
                for i in 0..<6 {
                    let a = CGFloat(i) * (2.0 * CGFloat.pi / 6.0)
                    ctx.saveGState()
                    ctx.translateBy(x: cx, y: cy)
                    ctx.rotate(by: a)
                    let p = petalPath(length: 28, width: 15)
                    ctx.addPath(p)
                    ctx.setFillColor(((r + c) % 2 == 0 ? ivory : ivory.blended(with: midBlue, amount: 0.25)).cg)
                    ctx.fillPath()
                    ctx.restoreGState()
                }
                ctx.addEllipse(in: CGRect(x: cx - 7, y: cy - 7, width: 14, height: 14))
                ctx.setFillColor(((r + c) % 3 == 0 ? madder : indigo).cg)
                ctx.fillPath()
            }
        }
        ctx.restoreGState()

        // Classic Jaipur hand-printed ivory border bands top & bottom
        let bandH: CGFloat = 68
        for by in [rect.minY, rect.maxY - bandH] {
            ctx.saveGState()
            ctx.setFillColor(ivory.cg)
            ctx.fill(CGRect(x: rect.minX, y: by, width: rect.width, height: bandH))
            ctx.setFillColor(indigo.cg)
            ctx.fill(CGRect(x: rect.minX, y: by + 10, width: rect.width, height: 5))
            ctx.fill(CGRect(x: rect.minX, y: by + bandH - 15, width: rect.width, height: 5))
            var bx = rect.minX + 26
            while bx < rect.maxX - 18 {
                drawTriangle(ctx, p1: CGPoint(x: bx, y: by + 20), p2: CGPoint(x: bx + 22, y: by + 20), p3: CGPoint(x: bx + 11, y: by + 48), fill: indigo)
                ctx.addEllipse(in: CGRect(x: bx + 22, y: by + 28, width: 12, height: 12))
                ctx.setFillColor(madder.cg)
                ctx.fillPath()
                bx += 44
            }
            ctx.restoreGState()
        }
    }

    // MARK: - 7. Mirror Work / Kutch (Crimson-Plum + Embroidered Yellow Diamonds & Shisha Mirrors)

    private static func drawKutchMirrorWork(_ ctx: CGContext, rect: CGRect) {
        let yellow = RGB(0xF6BE22)
        let turq = RGB(0x1AC2CE)
        let green = RGB(0x28A745)
        let ivory = RGB(0xFFF3D8)
        let center = CGPoint(x: 512, y: 432)

        // Embroidered zigzag border frame
        let outer = rect.insetBy(dx: 36, dy: 30)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: outer, cornerWidth: 32, cornerHeight: 32, transform: nil))
        ctx.setStrokeColor(yellow.cg)
        ctx.setLineWidth(6.5)
        ctx.setLineDash(phase: 0, lengths: [16, 10])
        ctx.strokePath()

        let inner = outer.insetBy(dx: 18, dy: 18)
        ctx.addPath(CGPath(roundedRect: inner, cornerWidth: 24, cornerHeight: 24, transform: nil))
        ctx.setStrokeColor(turq.cg)
        ctx.setLineWidth(4)
        ctx.setLineDash(phase: 0, lengths: [10, 8])
        ctx.strokePath()
        ctx.restoreGState()

        // Diagonal embroidered yellow diamond trellis background
        ctx.saveGState()
        ctx.setStrokeColor(yellow.alpha(0.75).cg)
        ctx.setLineWidth(5)
        for ox in [-232.0, 0.0, 232.0] {
            let cx = center.x + CGFloat(ox)
            let d = CGMutablePath()
            d.move(to: CGPoint(x: cx, y: center.y + 132))
            d.addLine(to: CGPoint(x: cx + 116, y: center.y))
            d.addLine(to: CGPoint(x: cx, y: center.y - 132))
            d.addLine(to: CGPoint(x: cx - 116, y: center.y))
            d.closeSubpath()
            ctx.addPath(d)
            ctx.setFillColor(RGB(0x520C28, alpha: 0.72).cg)
            ctx.fillPath()
            ctx.addPath(d)
            ctx.setStrokeColor(yellow.cg)
            ctx.setLineWidth(6)
            ctx.strokePath()

            // Mini embroidered side triangles
            for sy in [-1.0, 1.0] {
                drawTriangle(
                    ctx,
                    p1: CGPoint(x: cx - 32, y: center.y + CGFloat(sy) * 144),
                    p2: CGPoint(x: cx + 32, y: center.y + CGFloat(sy) * 144),
                    p3: CGPoint(x: cx, y: center.y + CGFloat(sy) * 184),
                    fill: (ox == 0 ? green : turq)
                )
            }
        }
        ctx.restoreGState()

        // Radiating embroidered yellow & green diamond star behind central mirror
        let star = drawStarPath(center: center, outerRadius: 118, innerRadius: 72, points: 8)
        ctx.saveGState()
        ctx.addPath(star)
        ctx.setFillColor(yellow.cg)
        ctx.fillPath()
        ctx.addPath(star)
        ctx.setStrokeColor(ivory.cg)
        ctx.setLineWidth(3.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Center hero shisha mirror
        drawShishaMirror(ctx, center: center, radius: 56, ringColor: turq, stitchColor: ivory)

        // Flanking diamond mirrors
        drawShishaMirror(ctx, center: CGPoint(x: center.x - 232, y: center.y), radius: 38, ringColor: green, stitchColor: yellow)
        drawShishaMirror(ctx, center: CGPoint(x: center.x + 232, y: center.y), radius: 38, ringColor: green, stitchColor: yellow)

        // Secondary corner mini shisha mirrors
        for (ox, oy) in [(-116, 128), (116, 128), (-116, -128), (116, -128)] {
            drawShishaMirror(ctx, center: CGPoint(x: center.x + CGFloat(ox), y: center.y + CGFloat(oy)), radius: 22, ringColor: yellow, stitchColor: turq)
        }
    }

    private static func drawShishaMirror(_ ctx: CGContext, center: CGPoint, radius: CGFloat, ringColor: RGB, stitchColor: RGB) {
        // Buttonhole radial embroidery stitch ring
        let stitches = max(12, Int(radius * 0.42))
        ctx.saveGState()
        ctx.setStrokeColor(stitchColor.cg)
        ctx.setLineWidth(radius > 30 ? 4.2 : 2.8)
        ctx.setLineCap(.round)
        for i in 0..<stitches {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / CGFloat(stitches))
            ctx.move(to: CGPoint(x: center.x + cos(a) * (radius - 2), y: center.y + sin(a) * (radius - 2)))
            ctx.addLine(to: CGPoint(x: center.x + cos(a) * (radius + 12), y: center.y + sin(a) * (radius + 12)))
        }
        ctx.strokePath()

        // Outer stitched collar
        let collarR = radius + 6
        ctx.addEllipse(in: CGRect(x: center.x - collarR, y: center.y - collarR, width: collarR * 2, height: collarR * 2))
        ctx.setStrokeColor(ringColor.cg)
        ctx.setLineWidth(radius > 30 ? 6 : 4)
        ctx.strokePath()

        // Glass mirror reflection disk
        let mr = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        ctx.saveGState()
        ctx.addEllipse(in: mr)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xF0F9FF), RGB(0x94B8D4), RGB(0x3D5570), RGB(0xE0F2FE)],
            start: CGPoint(x: mr.minX, y: mr.maxY),
            end: CGPoint(x: mr.maxX, y: mr.minY)
        )
        // Diagonal crisp sparkle glint bar
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: -0.68)
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.78).cg)
        ctx.fill(CGRect(x: -radius * 0.16, y: -radius * 1.1, width: radius * 0.28, height: radius * 2.2))
        ctx.fill(CGRect(x: radius * 0.26, y: -radius * 1.1, width: radius * 0.10, height: radius * 2.2))
        ctx.restoreGState()
        ctx.restoreGState()
    }

    // MARK: - 8. Lotus Pond / Pichwai (Muted Jade Water + Blooming Pink Lotuses & Gold Rim)

    private static func drawPichwaiLotus(_ ctx: CGContext, rect: CGRect) {
        let gold = RGB(0xE8BE55)
        let padGreen = RGB(0x2D6D58)
        let padRim = RGB(0x63A685)
        let rose = RGB(0xF39AB0)
        let deepPink = RGB(0xC9476E)
        let ivory = RGB(0xFFF3E4)
        let center = CGPoint(x: 512, y: 422)

        // Gold Pichwai double border frame
        let outer = rect.insetBy(dx: 36, dy: 30)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: outer, cornerWidth: 34, cornerHeight: 34, transform: nil))
        ctx.setStrokeColor(gold.cg)
        ctx.setLineWidth(5.5)
        ctx.strokePath()
        ctx.addPath(CGPath(roundedRect: outer.insetBy(dx: 14, dy: 14), cornerWidth: 26, cornerHeight: 26, transform: nil))
        ctx.setStrokeColor(gold.alpha(0.60).cg)
        ctx.setLineWidth(2.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Delicate concentric jade pond ripples
        ctx.saveGState()
        ctx.setStrokeColor(ivory.alpha(0.18).cg)
        ctx.setLineWidth(2.5)
        for rx in [180.0, 250.0, 320.0] {
            let w = CGFloat(rx)
            let h = w * 0.42
            ctx.addEllipse(in: CGRect(x: center.x - w, y: 318 - h / 2, width: w * 2, height: h))
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Symmetric notched floating lotus pads
        drawLotusPad(ctx, center: CGPoint(x: 274, y: 316), rx: 108, ry: 52, notchAngle: 0.35, fill: padGreen, rim: padRim, vein: gold.alpha(0.45))
        drawLotusPad(ctx, center: CGPoint(x: 750, y: 316), rx: 108, ry: 52, notchAngle: CGFloat.pi - 0.35, fill: padGreen, rim: padRim, vein: gold.alpha(0.45))
        drawLotusPad(ctx, center: CGPoint(x: 512, y: 292), rx: 138, ry: 60, notchAngle: -0.45, fill: padGreen.blended(with: RGB(0x0E2E24), amount: 0.16), rim: padRim, vein: gold.alpha(0.5))

        // Curved lotus stems
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0x5B9E7B).cg)
        ctx.setLineWidth(8)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 512, y: 266))
        ctx.addLine(to: CGPoint(x: 512, y: 406))
        ctx.move(to: CGPoint(x: 416, y: 272))
        ctx.addQuadCurve(to: CGPoint(x: 316, y: 446), control: CGPoint(x: 344, y: 320))
        ctx.move(to: CGPoint(x: 608, y: 272))
        ctx.addQuadCurve(to: CGPoint(x: 708, y: 446), control: CGPoint(x: 680, y: 320))
        ctx.strokePath()
        ctx.restoreGState()

        // Flanking graceful pink lotus buds
        drawLotusBud(ctx, base: CGPoint(x: 316, y: 440), angle: 0.24, scale: 0.88, light: rose, dark: deepPink, gold: gold)
        drawLotusBud(ctx, base: CGPoint(x: 708, y: 440), angle: -0.24, scale: 0.88, light: rose, dark: deepPink, gold: gold)

        // Central symmetric full blooming Pichwai pink lotus
        drawFullLotus(ctx, center: CGPoint(x: 512, y: 414), scale: 1.0, light: ivory.blended(with: rose, amount: 0.65), mid: rose, dark: deepPink, gold: gold)

        // Delicate gold pollen/water sparkles across top sky water
        for (px, py, rad) in [(394, 594, 6), (630, 594, 6), (222, 548, 5), (802, 548, 5), (512, 622, 8)] {
            ctx.addEllipse(in: CGRect(x: CGFloat(px - rad), y: CGFloat(py - rad), width: CGFloat(rad * 2), height: CGFloat(rad * 2)))
            ctx.setFillColor(gold.alpha(0.86).cg)
            ctx.fillPath()
        }
    }

    private static func drawLotusPad(
        _ ctx: CGContext,
        center: CGPoint,
        rx: CGFloat,
        ry: CGFloat,
        notchAngle: CGFloat,
        fill: RGB,
        rim: RGB,
        vein: RGB
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.scaleBy(x: 1.0, y: ry / rx)
        let pad = CGMutablePath()
        pad.move(to: .zero)
        pad.addArc(center: .zero, radius: rx, startAngle: notchAngle + 0.16, endAngle: notchAngle + 2 * CGFloat.pi - 0.16, clockwise: false)
        pad.closeSubpath()
        ctx.addPath(pad)
        ctx.setFillColor(fill.cg)
        ctx.fillPath()
        ctx.addPath(pad)
        ctx.setStrokeColor(rim.cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()
        ctx.setStrokeColor(vein.cg)
        ctx.setLineWidth(2.2)
        for i in 0..<8 {
            let a = notchAngle + 0.6 + CGFloat(i) * 0.68
            ctx.move(to: .zero)
            ctx.addLine(to: CGPoint(x: cos(a) * rx * 0.88, y: sin(a) * rx * 0.88))
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawLotusBud(
        _ ctx: CGContext,
        base: CGPoint,
        angle: CGFloat,
        scale: CGFloat,
        light: RGB,
        dark: RGB,
        gold: RGB
    ) {
        ctx.saveGState()
        ctx.translateBy(x: base.x, y: base.y)
        ctx.rotate(by: angle)
        ctx.scaleBy(x: scale, y: scale)
        // Outer side petals
        for side in [-1.0, 1.0] {
            ctx.saveGState()
            ctx.rotate(by: CGFloat(side) * 0.28)
            let p = petalPath(length: 108, width: 48)
            ctx.addPath(p)
            ctx.setFillColor(dark.cg)
            ctx.fillPath()
            ctx.addPath(p)
            ctx.setStrokeColor(gold.alpha(0.75).cg)
            ctx.setLineWidth(2.2)
            ctx.strokePath()
            ctx.restoreGState()
        }
        let main = petalPath(length: 126, width: 56)
        ctx.addPath(main)
        ctx.setFillColor(light.cg)
        ctx.fillPath()
        ctx.addPath(main)
        ctx.setStrokeColor(gold.cg)
        ctx.setLineWidth(2.8)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawFullLotus(
        _ ctx: CGContext,
        center: CGPoint,
        scale: CGFloat,
        light: RGB,
        mid: RGB,
        dark: RGB,
        gold: RGB
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.scaleBy(x: scale, y: scale)

        // Back row fanned dark pink petals
        let backAngles: [CGFloat] = [-1.12, -0.74, -0.36, 0, 0.36, 0.74, 1.12]
        for a in backAngles {
            ctx.saveGState()
            ctx.rotate(by: a)
            let p = petalPath(length: 158 - abs(a) * 28, width: 56)
            ctx.addPath(p)
            ctx.setFillColor(dark.cg)
            ctx.fillPath()
            ctx.addPath(p)
            ctx.setStrokeColor(gold.alpha(0.85).cg)
            ctx.setLineWidth(2.4)
            ctx.strokePath()
            ctx.restoreGState()
        }
        // Front row luminous rose petals
        let midAngles: [CGFloat] = [-0.88, -0.44, 0, 0.44, 0.88]
        for a in midAngles {
            ctx.saveGState()
            ctx.rotate(by: a)
            let p = petalPath(length: 134 - abs(a) * 22, width: 62)
            ctx.addPath(p)
            ctx.setFillColor(mid.cg)
            ctx.fillPath()
            ctx.addPath(p)
            ctx.setStrokeColor(gold.cg)
            ctx.setLineWidth(2.6)
            ctx.strokePath()
            ctx.restoreGState()
        }
        // Center bright blush petal cup + golden stamen crest
        let cup = petalPath(length: 98, width: 54)
        ctx.addPath(cup)
        ctx.setFillColor(light.cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: -24, y: 12, width: 48, height: 32))
        ctx.setFillColor(gold.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    // MARK: - 9. Kalamkari (Antique Maroon + Mustard Temple Arch & Tree of Life Vine)

    private static func drawKalamkari(_ ctx: CGContext, rect: CGRect) {
        let mustard = RGB(0xDC9C28)
        let ivory = RGB(0xF2E0B9)
        let olive = RGB(0x5B703D)
        let slate = RGB(0x2E4A5C)
        let ink = RGB(0x1E0A0B)

        // Outer mustard frame line
        let frame = rect.insetBy(dx: 36, dy: 30)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 34, cornerHeight: 34, transform: nil))
        ctx.setStrokeColor(mustard.cg)
        ctx.setLineWidth(6)
        ctx.strokePath()

        // Classic Kalamkari scalloped cusped mihrab arch
        let arch = CGMutablePath()
        arch.move(to: CGPoint(x: 184, y: 214))
        arch.addLine(to: CGPoint(x: 184, y: 454))
        arch.addQuadCurve(to: CGPoint(x: 274, y: 584), control: CGPoint(x: 196, y: 556))
        arch.addQuadCurve(to: CGPoint(x: 416, y: 618), control: CGPoint(x: 342, y: 626))
        arch.addQuadCurve(to: CGPoint(x: 512, y: 660), control: CGPoint(x: 468, y: 632))
        arch.addQuadCurve(to: CGPoint(x: 608, y: 618), control: CGPoint(x: 556, y: 632))
        arch.addQuadCurve(to: CGPoint(x: 750, y: 584), control: CGPoint(x: 682, y: 626))
        arch.addQuadCurve(to: CGPoint(x: 840, y: 454), control: CGPoint(x: 828, y: 556))
        arch.addLine(to: CGPoint(x: 840, y: 214))
        arch.closeSubpath()

        ctx.addPath(arch)
        ctx.setFillColor(RGB(0x471214).cg)
        ctx.fillPath()
        ctx.addPath(arch)
        ctx.setStrokeColor(mustard.cg)
        ctx.setLineWidth(12)
        ctx.strokePath()
        ctx.addPath(arch)
        ctx.setStrokeColor(ivory.alpha(0.86).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Corner spandrel mustard dots outside arch
        for sx in [-1.0, 1.0] {
            let cx = 512 + CGFloat(sx) * 336
            ctx.addEllipse(in: CGRect(x: cx - 18, y: 590, width: 36, height: 36))
            ctx.setFillColor(mustard.cg)
            ctx.fillPath()
            ctx.addEllipse(in: CGRect(x: cx - 8, y: 600, width: 16, height: 16))
            ctx.setFillColor(ivory.cg)
            ctx.fillPath()
        }

        // Grounding stepped temple-hill base inside arch
        ctx.saveGState()
        for (w, h, col) in [(320.0, 44.0, olive), (210.0, 62.0, slate), (112.0, 74.0, mustard)] {
            let hillPath = CGPath(
                ellipseIn: CGRect(x: 512 - CGFloat(w / 2), y: 184, width: CGFloat(w), height: CGFloat(h * 1.4)),
                transform: nil
            )
            ctx.addPath(hillPath)
            ctx.setFillColor(col.cg)
            ctx.fillPath()
            ctx.addPath(hillPath)
            ctx.setStrokeColor(ink.cg)
            ctx.setLineWidth(3)
            ctx.strokePath()
        }
        ctx.restoreGState()

        // Symmetrical winding S-curve Tree of Life vines
        ctx.saveGState()
        ctx.setStrokeColor(mustard.cg)
        ctx.setLineWidth(10)
        ctx.setLineCap(.round)
        // Main stem
        ctx.move(to: CGPoint(x: 512, y: 254))
        ctx.addLine(to: CGPoint(x: 512, y: 544))
        // Left & right scrolling boughs
        for side in [-1.0, 1.0] {
            let s = CGFloat(side)
            ctx.move(to: CGPoint(x: 512, y: 318))
            ctx.addCurve(to: CGPoint(x: 512 + s * 172, y: 406), control1: CGPoint(x: 512 + s * 78, y: 302), control2: CGPoint(x: 512 + s * 144, y: 344))
            ctx.move(to: CGPoint(x: 512, y: 402))
            ctx.addCurve(to: CGPoint(x: 512 + s * 124, y: 514), control1: CGPoint(x: 512 + s * 68, y: 410), control2: CGPoint(x: 512 + s * 116, y: 454))
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Olive & slate pen-inked stylized leaves along boughs
        let leaves: [(CGFloat, CGFloat, CGFloat, RGB)] = [
            (436, 336, 0.92, olive), (588, 336, -0.92, olive),
            (378, 376, 1.18, slate), (646, 376, -1.18, slate),
            (450, 444, 0.68, olive), (574, 444, -0.68, olive),
            (474, 514, 0.36, slate), (550, 514, -0.36, slate),
        ]
        for (lx, ly, a, col) in leaves {
            ctx.saveGState()
            ctx.translateBy(x: lx, y: ly)
            ctx.rotate(by: a)
            let p = petalPath(length: 68, width: 32)
            ctx.addPath(p)
            ctx.setFillColor(col.cg)
            ctx.fillPath()
            ctx.addPath(p)
            ctx.setStrokeColor(ink.cg)
            ctx.setLineWidth(3)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Antique ivory & mustard Kalamkari floral rosettes at vine tips
        drawKalamkariFlower(ctx, center: CGPoint(x: 512, y: 556), radius: 52, outer: ivory, inner: mustard, ink: ink)
        drawKalamkariFlower(ctx, center: CGPoint(x: 336, y: 412), radius: 38, outer: mustard, inner: ivory, ink: ink)
        drawKalamkariFlower(ctx, center: CGPoint(x: 688, y: 412), radius: 38, outer: mustard, inner: ivory, ink: ink)
        drawKalamkariFlower(ctx, center: CGPoint(x: 384, y: 520), radius: 32, outer: ivory, inner: olive, ink: ink)
        drawKalamkariFlower(ctx, center: CGPoint(x: 640, y: 520), radius: 32, outer: ivory, inner: olive, ink: ink)
    }

    private static func drawKalamkariFlower(_ ctx: CGContext, center: CGPoint, radius: CGFloat, outer: RGB, inner: RGB, ink: RGB) {
        ctx.saveGState()
        for i in 0..<8 {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / 8.0)
            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.rotate(by: a)
            let p = petalPath(length: radius, width: radius * 0.48)
            ctx.addPath(p)
            ctx.setFillColor(outer.cg)
            ctx.fillPath()
            ctx.addPath(p)
            ctx.setStrokeColor(ink.cg)
            ctx.setLineWidth(2.6)
            ctx.strokePath()
            ctx.restoreGState()
        }
        ctx.addEllipse(in: CGRect(x: center.x - radius * 0.34, y: center.y - radius * 0.34, width: radius * 0.68, height: radius * 0.68))
        ctx.setFillColor(inner.cg)
        ctx.fillPath()
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(2.6)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 10. Mandala (Midnight Plum + Concentric Layered Gold & Turquoise Petal Mandala)

    private static func drawMandala(_ ctx: CGContext, rect: CGRect) {
        let gold = RGB(0xEAB344)
        let brightGold = RGB(0xFCE28B)
        let turq = RGB(0x18B7B0)
        let deepTeal = RGB(0x0E7478)
        let coral = RGB(0xE86A7D)
        let center = CGPoint(x: 512, y: 432)

        // Corner gold quarter-mandala flourishes
        for sx in [-1.0, 1.0] {
            for sy in [-1.0, 1.0] {
                let cx = 512 + CGFloat(sx) * 412
                let cy = 432 + CGFloat(sy) * 260
                for r in [88.0, 62.0] {
                    let rad = CGFloat(r)
                    ctx.saveGState()
                    ctx.addEllipse(in: CGRect(x: cx - rad, y: cy - rad, width: rad * 2, height: rad * 2))
                    ctx.setStrokeColor(gold.alpha(0.36).cg)
                    ctx.setLineWidth(3.0)
                    ctx.strokePath()
                    ctx.restoreGState()
                }
                ctx.addEllipse(in: CGRect(x: cx - 22, y: cy - 22, width: 44, height: 44))
                ctx.setFillColor(turq.alpha(0.35).cg)
                ctx.fillPath()
            }
        }

        // Soft glowing aura behind mandala
        drawRadialGradient(
            ctx,
            colors: [turq.alpha(0.28), gold.alpha(0.12), RGB(0x000000, alpha: 0.0)],
            center: center,
            radius: 260
        )

        // Layer 1: Outermost halo pearl ring (32 dots)
        ctx.saveGState()
        for i in 0..<32 {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / 32.0)
            let px = center.x + cos(a) * 234
            let py = center.y + sin(a) * 234
            ctx.addEllipse(in: CGRect(x: px - 5.5, y: py - 5.5, width: 11, height: 11))
            ctx.setFillColor((i % 2 == 0 ? brightGold : turq).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()

        // Layer 2: 16 pointed gold lotus petals
        for i in 0..<16 {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / 16.0)
            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.rotate(by: a)
            let p = petalPath(length: 218, width: 52)
            ctx.addPath(p)
            ctx.setFillColor((i % 2 == 0 ? gold : deepTeal).cg)
            ctx.fillPath()
            ctx.addPath(p)
            ctx.setStrokeColor(brightGold.cg)
            ctx.setLineWidth(2.6)
            ctx.strokePath()
            // Inner nested teardrop highlight
            let pIn = petalPath(length: 176, width: 26)
            ctx.addPath(pIn)
            ctx.setStrokeColor(RGB(0x1E0B2E, alpha: 0.65).cg)
            ctx.setLineWidth(2.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Layer 3: Concentric golden & turquoise beaded bands
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - 160, y: center.y - 160, width: 320, height: 320))
        ctx.setFillColor(RGB(0x210F33).cg)
        ctx.fillPath()
        ctx.setStrokeColor(brightGold.cg)
        ctx.setLineWidth(5)
        ctx.strokePath()

        ctx.addEllipse(in: CGRect(x: center.x - 144, y: center.y - 144, width: 288, height: 288))
        ctx.setStrokeColor(turq.cg)
        ctx.setLineWidth(3.5)
        ctx.setLineDash(phase: 0, lengths: [8, 10])
        ctx.strokePath()
        ctx.restoreGState()

        // Layer 4: 12 layered turquoise & gold ornate tear petals with coral tip gems
        for i in 0..<12 {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / 12.0)
            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.rotate(by: a)
            let p = petalPath(length: 136, width: 52)
            ctx.addPath(p)
            ctx.setFillColor(turq.cg)
            ctx.fillPath()
            ctx.addPath(p)
            ctx.setStrokeColor(brightGold.cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()

            ctx.addEllipse(in: CGRect(x: -7, y: 102, width: 14, height: 14))
            ctx.setFillColor(coral.cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        // Layer 5: Inner golden 12-point star rosette
        let star = drawStarPath(center: center, outerRadius: 96, innerRadius: 56, points: 12)
        ctx.saveGState()
        ctx.addPath(star)
        ctx.setFillColor(gold.cg)
        ctx.fillPath()
        ctx.addPath(star)
        ctx.setStrokeColor(RGB(0xFFF6D6).cg)
        ctx.setLineWidth(2.6)
        ctx.strokePath()
        ctx.restoreGState()

        // Layer 6: Glowing turquoise core + bright gold bindu center
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - 42, y: center.y - 42, width: 84, height: 84))
        ctx.setFillColor(deepTeal.cg)
        ctx.fillPath()
        ctx.setStrokeColor(brightGold.cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()

        ctx.addEllipse(in: CGRect(x: center.x - 20, y: center.y - 20, width: 40, height: 40))
        ctx.setFillColor(brightGold.cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: center.x - 8, y: center.y - 8, width: 16, height: 16))
        ctx.setFillColor(coral.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    // MARK: - Geometry Helpers

    private static func petalPath(length: CGFloat, width: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: .zero)
        p.addCurve(
            to: CGPoint(x: 0, y: length),
            control1: CGPoint(x: -width * 0.72, y: length * 0.34),
            control2: CGPoint(x: -width * 0.44, y: length * 0.78)
        )
        p.addCurve(
            to: .zero,
            control1: CGPoint(x: width * 0.44, y: length * 0.78),
            control2: CGPoint(x: width * 0.72, y: length * 0.34)
        )
        p.closeSubpath()
        return p
    }

    private static func drawTriangle(_ ctx: CGContext, p1: CGPoint, p2: CGPoint, p3: CGPoint, fill: RGB) {
        let t = CGMutablePath()
        t.move(to: p1)
        t.addLine(to: p2)
        t.addLine(to: p3)
        t.closeSubpath()
        ctx.addPath(t)
        ctx.setFillColor(fill.cg)
        ctx.fillPath()
    }

    // MARK: - Custom Heritage Tapestry Cover (1200x720)

    private static func renderFolkCover(left: CGImage, right: CGImage, center: CGImage) -> CGImage {
        let w = 1200
        let h = 720
        let wf = CGFloat(w)
        let hf = CGFloat(h)
        let ctx = makeRectContext(width: w, height: h)

        drawLinearGradient(
            ctx,
            colors: [RGB(0x2B1539), RGB(0x1C102B), RGB(0x110A1C)],
            locations: [0.0, 0.55, 1.0],
            start: CGPoint(x: 0, y: hf),
            end: CGPoint(x: wf, y: 0)
        )

        // Warm heritage glows behind the fanned icons
        drawRadialGradient(ctx, colors: [RGB(0xD96B27, alpha: 0.30), RGB(0xD96B27, alpha: 0.0)], center: CGPoint(x: 290, y: 340), radius: 420)
        drawRadialGradient(ctx, colors: [RGB(0xF59E0B, alpha: 0.28), RGB(0xF59E0B, alpha: 0.0)], center: CGPoint(x: 910, y: 340), radius: 420)
        drawRadialGradient(ctx, colors: [RGB(0x18B7B0, alpha: 0.24), RGB(0xEAB344, alpha: 0.16), RGB(0x000000, alpha: 0.0)], center: CGPoint(x: 600, y: 375), radius: 470)

        // Subtle gold tapestry border frame on cover edges
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: CGRect(x: 26, y: 26, width: wf - 52, height: hf - 52), cornerWidth: 18, cornerHeight: 18, transform: nil))
        ctx.setStrokeColor(RGB(0xEAB344, alpha: 0.24).cg)
        ctx.setLineWidth(2.5)
        ctx.setLineDash(phase: 0, lengths: [12, 10])
        ctx.strokePath()
        ctx.restoreGState()

        let placements: [(image: CGImage, x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
            (left, 315, 326, 396, 0.14),
            (right, 885, 326, 396, -0.14),
            (center, 600, 358, 464, 0.0),
        ]
        for p in placements {
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: p.y)
            ctx.rotate(by: p.angle)
            ctx.setShadow(offset: CGSize(width: 0, height: -24), blur: 44, color: RGB(0x000000, alpha: 0.46).cg)
            ctx.draw(p.image, in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
            ctx.restoreGState()
        }

        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: wf, height: hf), opacity: 0.04, seed: 12099)
        return ctx.makeImage()!
    }
}
