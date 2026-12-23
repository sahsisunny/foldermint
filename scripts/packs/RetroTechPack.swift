import AppKit
import CoreGraphics
import Foundation

enum RetroTechPack {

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
        case floppy
        case cassette
        case crt
        case synth
        case vinyl
        case polaroid
        case gamepad
        case vhs
        case dial
        case pixel
    }

    // MARK: - Entry Point

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packDir = resourcesDir.appendingPathComponent("IconPacks/RetroTech")
        try ensureDir(packDir)

        let variants: [Variant] = [
            Variant(
                id: "retro-floppy",
                name: "Floppy Disk",
                backTop: 0x1D4ED8,
                backBottom: 0x153599,
                frontTop: 0x2B67EB,
                frontBottom: 0x1A47BD,
                isLight: false,
                rimTopAlpha: 0.36,
                seed: 2201,
                style: .floppy
            ),
            Variant(
                id: "retro-cassette",
                name: "Mixtape",
                backTop: 0x23262E,
                backBottom: 0x13151A,
                frontTop: 0x333742,
                frontBottom: 0x1B1E25,
                isLight: false,
                rimTopAlpha: 0.28,
                seed: 2202,
                style: .cassette
            ),
            Variant(
                id: "retro-crt",
                name: "Classic CRT",
                backTop: 0xDDD4C2,
                backBottom: 0xBFB49E,
                frontTop: 0xECE4D4,
                frontBottom: 0xCCC1AC,
                isLight: true,
                rimTopAlpha: 0.56,
                seed: 2203,
                style: .crt
            ),
            Variant(
                id: "retro-synth",
                name: "Analog Synth",
                backTop: 0x2C3038,
                backBottom: 0x16181D,
                frontTop: 0x353942,
                frontBottom: 0x1B1E24,
                isLight: false,
                rimTopAlpha: 0.30,
                seed: 2204,
                style: .synth
            ),
            Variant(
                id: "retro-vinyl",
                name: "LP Deck",
                backTop: 0xD8DCE3,
                backBottom: 0xAAB2BD,
                frontTop: 0xE7EBF0,
                frontBottom: 0xBAC2CC,
                isLight: true,
                rimTopAlpha: 0.54,
                seed: 2205,
                style: .vinyl
            ),
            Variant(
                id: "retro-polaroid",
                name: "Instant Cam",
                backTop: 0xECE5D6,
                backBottom: 0xD3C9B4,
                frontTop: 0xF7F2E8,
                frontBottom: 0xDCD3C0,
                isLight: true,
                rimTopAlpha: 0.58,
                seed: 2206,
                style: .polaroid
            ),
            Variant(
                id: "retro-gamepad",
                name: "8-Bit Pad",
                backTop: 0xC4C7CE,
                backBottom: 0x999EA7,
                frontTop: 0xE4E6EA,
                frontBottom: 0xC6CAD2,
                isLight: true,
                rimTopAlpha: 0.52,
                seed: 2207,
                style: .gamepad
            ),
            Variant(
                id: "retro-vhs",
                name: "VHS Sleeve",
                backTop: 0x23252C,
                backBottom: 0x131418,
                frontTop: 0x282A31,
                frontBottom: 0x14151A,
                isLight: false,
                rimTopAlpha: 0.24,
                seed: 2208,
                style: .vhs
            ),
            Variant(
                id: "retro-dial",
                name: "Radio Dial",
                backTop: 0x563522,
                backBottom: 0x2F1B10,
                frontTop: 0x452D1E,
                frontBottom: 0x23160E,
                isLight: false,
                rimTopAlpha: 0.28,
                seed: 2209,
                style: .dial
            ),
            Variant(
                id: "retro-pixel",
                name: "Pixel Grid",
                backTop: 0x211D3B,
                backBottom: 0x100E21,
                frontTop: 0x262340,
                frontBottom: 0x121022,
                isLight: false,
                rimTopAlpha: 0.28,
                seed: 2210,
                style: .pixel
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
                category: "Retro Tech",
                packID: "pack-retro-tech",
                imagePath: "IconPacks/RetroTech/\(v.id).png",
                isPaid: true
            ))
            rendered.append((v.id, img))
            imageMap[v.id] = img
        }

        let coverImages = ["retro-floppy", "retro-cassette", "retro-crt"].compactMap { imageMap[$0] }
        let cover = renderCover(bgTop: 0x1E1B24, bgBottom: 0x0E0C12, accentGlow: 0xF59E0B, images: coverImages)
        try savePNG(cover, to: coversDir.appendingPathComponent("retro-tech-cover.png"))

        let pack = PackSpec(
            id: "pack-retro-tech",
            name: "Retro Tech",
            description: "Ten nostalgic hardware folders celebrating floppy disks, CRT monitors, cassettes, pixel grids, and beige plastics.",
            coverImagePath: "IconPacks/Covers/retro-tech-cover.png",
            isPaid: true,
            sortOrder: 22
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
        addSubtleNoise(ctx, rect: backBounds, opacity: 0.045, seed: v.seed &+ 5)
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: v.isLight ? 0.44 : 0.24)
        if v.isLight {
            drawSubtleDarkBorder(ctx, path: back)
        }

        // Subtle tucked liner sheet for authentic hardware packaging feel
        drawTuckedHardwareSheet(ctx, style: v.style)

        // Front panel shadow
        drawFrontDropShadow(ctx, front: front)

        // Front hardware chassis + details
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
        case .floppy: drawFloppy(ctx, bounds: frontBounds)
        case .cassette: drawCassette(ctx, bounds: frontBounds)
        case .crt: drawCRT(ctx, bounds: frontBounds)
        case .synth: drawSynth(ctx, bounds: frontBounds)
        case .vinyl: drawVinyl(ctx, bounds: frontBounds)
        case .polaroid: drawPolaroid(ctx, bounds: frontBounds)
        case .gamepad: drawGamepad(ctx, bounds: frontBounds)
        case .vhs: drawVHS(ctx, bounds: frontBounds)
        case .dial: drawRadioDial(ctx, bounds: frontBounds)
        case .pixel: drawPixelGrid(ctx, bounds: frontBounds)
        }

        addSubtleNoise(ctx, rect: frontBounds, opacity: 0.042, seed: v.seed &+ 17)
        ctx.restoreGState()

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
        case .synth:
            drawWoodGrainStrip(ctx, rect: CGRect(x: folderLeft, y: folderFrontTop - 20, width: 64, height: 185), base: 0x6E3F24, grain: 0x3F2212)
        case .vhs:
            // Tiny cream spine sticker on the folder tab
            let sticker = CGPath(roundedRect: CGRect(x: 118, y: 760, width: 220, height: 58), cornerWidth: 10, cornerHeight: 10, transform: nil)
            ctx.saveGState()
            ctx.addPath(sticker)
            ctx.setFillColor(RGB(0xF5EFE2, alpha: 0.92).cg)
            ctx.fillPath()
            ctx.setFillColor(RGB(0xE63946).cg)
            ctx.fill(CGRect(x: 118, y: 804, width: 220, height: 14))
            ctx.restoreGState()
        case .crt:
            // Vent ridge lines on top beige shell
            ctx.saveGState()
            ctx.setFillColor(RGB(0x8D8270, alpha: 0.26).cg)
            for i in 0..<5 {
                let x = 132 + CGFloat(i) * 34
                ctx.addPath(CGPath(roundedRect: CGRect(x: x, y: 760, width: 12, height: 56), cornerWidth: 6, cornerHeight: 6, transform: nil))
            }
            ctx.fillPath()
            ctx.restoreGState()
        default:
            break
        }
    }

    private static func drawTuckedHardwareSheet(_ ctx: CGContext, style: Style) {
        let tint: RGB?
        switch style {
        case .floppy: tint = RGB(0xE2E8F0)
        case .cassette: tint = RGB(0xF5EFE6)
        case .vhs: tint = RGB(0xEDE6D6)
        case .polaroid: tint = RGB(0xFFFFFF)
        default: tint = nil
        }
        if let tint {
            drawPaperSheet(ctx, rect: CGRect(x: 132, y: 636, width: 760, height: 106), tint: tint, corner: 22)
        }
    }

    // MARK: - 1. Floppy Disk (Cobalt 3.5" + Brushed Metal Shutter & Label)

    private static func drawFloppy(_ ctx: CGContext, bounds: CGRect) {
        // Recessed shutter bed
        let bedRect = CGRect(x: 236, y: 492, width: 552, height: 226)
        ctx.saveGState()
        ctx.setFillColor(RGB(0x102A78, alpha: 0.72).cg)
        ctx.addPath(CGPath(roundedRect: bedRect, cornerWidth: 16, cornerHeight: 16, transform: nil))
        ctx.fillPath()
        ctx.restoreGState()

        // Sliding brushed aluminum shutter
        let shutterRect = CGRect(x: 274, y: 500, width: 470, height: 218)
        let shutterPath = CGPath(roundedRect: shutterRect, cornerWidth: 14, cornerHeight: 14, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x07184A, alpha: 0.42).cg)
        ctx.addPath(shutterPath)
        ctx.setFillColor(RGB(0xCBD5E1).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(shutterPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xF1F5F9), RGB(0xCBD5E1), RGB(0x94A3B8), RGB(0xDCE3EB)],
            locations: [0.0, 0.36, 0.78, 1.0],
            start: CGPoint(x: shutterRect.minX, y: shutterRect.midY),
            end: CGPoint(x: shutterRect.maxX, y: shutterRect.midY)
        )
        drawBrushedMetalLines(ctx, rect: shutterRect, vertical: false, alpha: 0.14)

        // Recessed shutter cutout slot exposing dark magnetic disk film
        let slotRect = CGRect(x: 560, y: 528, width: 112, height: 156)
        let slotPath = CGPath(roundedRect: slotRect, cornerWidth: 12, cornerHeight: 12, transform: nil)
        ctx.addPath(slotPath)
        ctx.setFillColor(RGB(0x162447).cg)
        ctx.fillPath()
        ctx.addPath(slotPath)
        ctx.setStrokeColor(RGB(0x475569, alpha: 0.8).cg)
        ctx.setLineWidth(3)
        ctx.strokePath()

        // Vertical folded seam crease left of shutter
        ctx.setFillColor(RGB(0x64748B, alpha: 0.38).cg)
        ctx.fill(CGRect(x: 344, y: shutterRect.minY, width: 3, height: shutterRect.height))
        ctx.restoreGState()

        // Recessed bottom cream write-on label tray
        let trayRect = CGRect(x: 170, y: 162, width: 684, height: 292)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: trayRect, cornerWidth: 22, cornerHeight: 22, transform: nil))
        ctx.setFillColor(RGB(0x0D2468, alpha: 0.48).cg)
        ctx.fillPath()
        ctx.restoreGState()

        let labelRect = trayRect.insetBy(dx: 10, dy: 10)
        let labelPath = CGPath(roundedRect: labelRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.saveGState()
        ctx.addPath(labelPath)
        ctx.setFillColor(RGB(0xFAF7F0).cg)
        ctx.fillPath()
        ctx.clip()

        // Retro red & amber header stripes across top of label
        ctx.setFillColor(RGB(0xEF4444).cg)
        ctx.fill(CGRect(x: labelRect.minX, y: labelRect.maxY - 58, width: labelRect.width, height: 58))
        ctx.setFillColor(RGB(0xF59E0B).cg)
        ctx.fill(CGRect(x: labelRect.minX, y: labelRect.maxY - 72, width: labelRect.width, height: 14))

        // Crisp cyan ruled lines
        ctx.setStrokeColor(RGB(0x38BDF8, alpha: 0.56).cg)
        ctx.setLineWidth(2.5)
        for i in 0..<3 {
            let ly = labelRect.minY + 46 + CGFloat(i) * 46
            ctx.move(to: CGPoint(x: labelRect.minX + 34, y: ly))
            ctx.addLine(to: CGPoint(x: labelRect.maxX - 34, y: ly))
        }
        ctx.strokePath()

        drawLabelText(ctx, text: "HD 3.5\"", rect: CGRect(x: labelRect.minX + 34, y: labelRect.maxY - 48, width: 200, height: 34), size: 28, color: 0xFFFFFF, align: .left)
        ctx.restoreGState()

        // Bottom corner write-protect notches
        ctx.saveGState()
        ctx.setFillColor(RGB(0x0D1B4A, alpha: 0.85).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: 108, y: 184, width: 38, height: 42), cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.addPath(CGPath(roundedRect: CGRect(x: 878, y: 184, width: 38, height: 42), cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.fillPath()
        ctx.restoreGState()
        _ = bounds
    }

    // MARK: - 2. Mixtape (Charcoal Body + Twin Window Reels & Orange Tape Strip)

    private static func drawCassette(_ ctx: CGContext, bounds: CGRect) {
        // Subtle molded outer body frame
        let shellInset = CGRect(x: 112, y: 184, width: 800, height: 492)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: shellInset, cornerWidth: 34, cornerHeight: 34, transform: nil))
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.08).cg)
        ctx.setLineWidth(3)
        ctx.strokePath()
        ctx.restoreGState()

        // 4 tiny corner brushed-steel screws
        let screwPts = [
            CGPoint(x: 126, y: 660), CGPoint(x: 898, y: 660),
            CGPoint(x: 126, y: 198), CGPoint(x: 898, y: 198),
        ]
        for pt in screwPts {
            drawMicroScrew(ctx, center: pt, radius: 11)
        }

        // Cream cassette label with signature orange/amber retro tape stripes
        let labelRect = CGRect(x: 162, y: 312, width: 700, height: 326)
        let labelPath = CGPath(roundedRect: labelRect, cornerWidth: 24, cornerHeight: 24, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x000000, alpha: 0.35).cg)
        ctx.addPath(labelPath)
        ctx.setFillColor(RGB(0xF6EFE2).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(labelPath)
        ctx.clip()

        // Retro orange/tangerine/gold bottom stripe band
        ctx.setFillColor(RGB(0xEA580C).cg)
        ctx.fill(CGRect(x: labelRect.minX, y: labelRect.minY, width: labelRect.width, height: 64))
        ctx.setFillColor(RGB(0xF97316).cg)
        ctx.fill(CGRect(x: labelRect.minX, y: labelRect.minY + 64, width: labelRect.width, height: 22))
        ctx.setFillColor(RGB(0xFBBF24).cg)
        ctx.fill(CGRect(x: labelRect.minX, y: labelRect.minY + 86, width: labelRect.width, height: 10))

        // Ruled title header line
        ctx.setStrokeColor(RGB(0x9CA3AF, alpha: 0.55).cg)
        ctx.setLineWidth(2)
        ctx.move(to: CGPoint(x: labelRect.minX + 36, y: labelRect.maxY - 62))
        ctx.addLine(to: CGPoint(x: labelRect.maxX - 36, y: labelRect.maxY - 62))
        ctx.strokePath()
        drawLabelText(ctx, text: "A  •  90 MIN", rect: CGRect(x: labelRect.minX + 38, y: labelRect.maxY - 52, width: 240, height: 34), size: 24, color: 0x374151, align: .left)
        drawLabelText(ctx, text: "SIDE A", rect: CGRect(x: labelRect.maxX - 180, y: labelRect.minY + 14, width: 140, height: 36), size: 26, color: 0xFFFBEB, align: .right)
        ctx.restoreGState()

        // Recessed twin-reel window
        let winRect = CGRect(x: 242, y: 416, width: 540, height: 144)
        let winPath = CGPath(roundedRect: winRect, cornerWidth: 26, cornerHeight: 26, transform: nil)
        ctx.saveGState()
        ctx.addPath(winPath)
        ctx.setFillColor(RGB(0x16181F).cg)
        ctx.fillPath()
        ctx.clip()

        // Coiled brown magnetic tape rings (left fuller than right)
        drawTapeSpool(ctx, center: CGPoint(x: 348, y: 488), hubRadius: 46, tapeRadius: 112)
        drawTapeSpool(ctx, center: CGPoint(x: 676, y: 488), hubRadius: 46, tapeRadius: 72)

        // Inner window glass sheen & orange tick strip
        ctx.setStrokeColor(RGB(0xF97316, alpha: 0.55).cg)
        ctx.setLineWidth(3)
        for i in 0..<5 {
            let tx = 472 + CGFloat(i) * 20
            ctx.move(to: CGPoint(x: tx, y: 462))
            ctx.addLine(to: CGPoint(x: tx, y: i == 2 ? 506 : 494))
        }
        ctx.strokePath()
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.08).cg)
        let glare = CGMutablePath()
        glare.move(to: CGPoint(x: 242, y: 560))
        glare.addLine(to: CGPoint(x: 540, y: 560))
        glare.addLine(to: CGPoint(x: 420, y: 416))
        glare.addLine(to: CGPoint(x: 242, y: 416))
        glare.closeSubpath()
        ctx.addPath(glare)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(winPath)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.65).cg)
        ctx.setLineWidth(5)
        ctx.strokePath()
        ctx.restoreGState()

        // Bottom raised trapezoidal tape-head bridge
        let bridge = CGMutablePath()
        bridge.move(to: CGPoint(x: 274, y: 148))
        bridge.addLine(to: CGPoint(x: 318, y: 266))
        bridge.addLine(to: CGPoint(x: 706, y: 266))
        bridge.addLine(to: CGPoint(x: 750, y: 148))
        bridge.closeSubpath()
        ctx.saveGState()
        ctx.addPath(bridge)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x3D4250), RGB(0x20232B)],
            start: CGPoint(x: 512, y: 266),
            end: CGPoint(x: 512, y: 148)
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bridge)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.14).cg)
        ctx.setLineWidth(2.5)
        ctx.strokePath()
        // Alignment guide holes inside bridge
        ctx.setFillColor(RGB(0x0C0D11).cg)
        ctx.addEllipse(in: CGRect(x: 374, y: 190, width: 32, height: 32))
        ctx.addEllipse(in: CGRect(x: 618, y: 190, width: 32, height: 32))
        ctx.addEllipse(in: CGRect(x: 498, y: 204, width: 28, height: 28))
        ctx.fillPath()
        ctx.restoreGState()
        _ = bounds
    }

    // MARK: - 3. Classic CRT (Warm Beige Bezel + Glowing Green Phosphor Screen)

    private static func drawCRT(_ ctx: CGContext, bounds: CGRect) {
        // Subtle recessed lower front bezel shadow
        let bezelOuter = CGRect(x: 162, y: 278, width: 700, height: 384)
        let bezelOuterPath = CGPath(roundedRect: bezelOuter, cornerWidth: 46, cornerHeight: 46, transform: nil)
        ctx.saveGState()
        ctx.addPath(bezelOuterPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x9C9280), RGB(0xE8E0D0)],
            start: CGPoint(x: 512, y: bezelOuter.maxY),
            end: CGPoint(x: 512, y: bezelOuter.minY)
        )
        ctx.restoreGState()

        // Dark charcoal recessed CRT glass frame
        let bezelInner = bezelOuter.insetBy(dx: 24, dy: 24)
        let bezelInnerPath = CGPath(roundedRect: bezelInner, cornerWidth: 34, cornerHeight: 34, transform: nil)
        ctx.saveGState()
        ctx.addPath(bezelInnerPath)
        ctx.setFillColor(RGB(0x161918).cg)
        ctx.fillPath()
        ctx.clip()

        // Glowing green phosphor screen
        let screenRect = bezelInner.insetBy(dx: 16, dy: 16)
        let screenPath = CGPath(roundedRect: screenRect, cornerWidth: 28, cornerHeight: 28, transform: nil)
        ctx.saveGState()
        ctx.addPath(screenPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x052818), RGB(0x073D25), RGB(0x031B10)],
            start: CGPoint(x: 512, y: screenRect.maxY),
            end: CGPoint(x: 512, y: screenRect.minY)
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0x4ADE80, alpha: 0.34), RGB(0x10B981, alpha: 0.14), RGB(0x031B10, alpha: 0.0)],
            center: CGPoint(x: 512, y: screenRect.midY),
            radius: 310
        )

        // Glowing terminal prompt `>_` + blinking cursor block
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 18, color: RGB(0x4ADE80, alpha: 0.85).cg)
        ctx.setStrokeColor(RGB(0x86EFAC).cg)
        ctx.setLineWidth(18)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.move(to: CGPoint(x: 280, y: 526))
        ctx.addLine(to: CGPoint(x: 346, y: 472))
        ctx.addLine(to: CGPoint(x: 280, y: 418))
        ctx.strokePath()

        ctx.setFillColor(RGB(0x4ADE80).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: 382, y: 412, width: 78, height: 22), cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.fillPath()
        ctx.setFillColor(RGB(0x86EFAC, alpha: 0.92).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: 382, y: 454, width: 42, height: 74), cornerWidth: 5, cornerHeight: 5, transform: nil))
        ctx.fillPath()

        // Subtle secondary green status bars
        ctx.setFillColor(RGB(0x4ADE80, alpha: 0.42).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: 274, y: 360, width: 220, height: 12), cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.addPath(CGPath(roundedRect: CGRect(x: 510, y: 360, width: 112, height: 12), cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.fillPath()
        ctx.restoreGState()

        // Crisp horizontal CRT scanlines
        drawScanlines(ctx, rect: screenRect, spacing: 8, alpha: 0.16)

        // Convex glass highlight crescent
        let glass = CGMutablePath()
        glass.move(to: CGPoint(x: screenRect.minX, y: screenRect.maxY))
        glass.addLine(to: CGPoint(x: screenRect.minX + 260, y: screenRect.maxY))
        glass.addQuadCurve(
            to: CGPoint(x: screenRect.minX, y: screenRect.minY + 120),
            control: CGPoint(x: screenRect.minX + 120, y: screenRect.midY + 60)
        )
        glass.closeSubpath()
        ctx.addPath(glass)
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.08).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.restoreGState()

        // Chin floppy slot + green LED + rainbow square badge
        let slotPath = CGPath(roundedRect: CGRect(x: 528, y: 204, width: 268, height: 22), cornerWidth: 6, cornerHeight: 6, transform: nil)
        ctx.saveGState()
        ctx.addPath(slotPath)
        ctx.setFillColor(RGB(0x2D2A24).cg)
        ctx.fillPath()
        ctx.addPath(slotPath)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.35).cg)
        ctx.setLineWidth(2)
        ctx.strokePath()

        // Tiny glowing green power LED
        ctx.setShadow(offset: .zero, blur: 10, color: RGB(0x22C55E, alpha: 0.9).cg)
        ctx.addEllipse(in: CGRect(x: 822, y: 204, width: 20, height: 20))
        ctx.setFillColor(RGB(0x4ADE80).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Mini vintage rainbow stripe square badge bottom-left chin
        let badgeColors: [UInt32] = [0x22C55E, 0xFACC15, 0xF97316, 0xEF4444, 0xA855F7, 0x3B82F6]
        ctx.saveGState()
        let bRect = CGRect(x: 190, y: 192, width: 54, height: 48)
        ctx.addPath(CGPath(roundedRect: bRect, cornerWidth: 8, cornerHeight: 8, transform: nil))
        ctx.clip()
        for (i, hex) in badgeColors.enumerated() {
            let h = bRect.height / CGFloat(badgeColors.count)
            ctx.setFillColor(RGB(hex).cg)
            ctx.fill(CGRect(x: bRect.minX, y: bRect.maxY - CGFloat(i + 1) * h, width: bRect.width, height: h + 0.5))
        }
        ctx.restoreGState()

        // Subtle side cooling vents left chin
        ctx.saveGState()
        ctx.setFillColor(RGB(0x8C8270, alpha: 0.45).cg)
        for i in 0..<5 {
            ctx.addPath(CGPath(roundedRect: CGRect(x: 274 + CGFloat(i) * 18, y: 196, width: 8, height: 38), cornerWidth: 4, cornerHeight: 4, transform: nil))
        }
        ctx.fillPath()
        ctx.restoreGState()
        _ = bounds
    }

    // MARK: - 4. Analog Synth (Brushed Walnut Sides + Crisp Piano Keys & Knobs)

    private static func drawSynth(_ ctx: CGContext, bounds: CGRect) {
        // Left & right brushed walnut end-cheeks
        drawWoodGrainStrip(ctx, rect: CGRect(x: folderLeft, y: folderBottom, width: 70, height: folderFrontTop - folderBottom), base: 0x7A4728, grain: 0x3B1F10)
        drawWoodGrainStrip(ctx, rect: CGRect(x: folderRight - 70, y: folderBottom, width: 70, height: folderFrontTop - folderBottom), base: 0x7A4728, grain: 0x3B1F10)

        // Brass seam trims separating wood from anodized deck
        ctx.saveGState()
        ctx.setFillColor(RGB(0xD4A46A, alpha: 0.55).cg)
        ctx.fill(CGRect(x: folderLeft + 68, y: folderBottom, width: 4, height: folderFrontTop - folderBottom))
        ctx.fill(CGRect(x: folderRight - 72, y: folderBottom, width: 4, height: folderFrontTop - folderBottom))
        ctx.restoreGState()

        // Subtle section header pinstripe across upper deck
        let deckLeft: CGFloat = folderLeft + 92
        let deckRight: CGFloat = folderRight - 92
        ctx.saveGState()
        ctx.setFillColor(RGB(0xF97316).cg)
        ctx.fill(CGRect(x: deckLeft, y: 658, width: deckRight - deckLeft, height: 8))
        ctx.setFillColor(RGB(0xFACC15).cg)
        ctx.fill(CGRect(x: deckLeft, y: 644, width: 170, height: 6))
        ctx.setFillColor(RGB(0x38BDF8).cg)
        ctx.fill(CGRect(x: deckLeft + 186, y: 644, width: 180, height: 6))
        ctx.setFillColor(RGB(0x10B981).cg)
        ctx.fill(CGRect(x: deckLeft + 382, y: 644, width: deckRight - deckLeft - 382, height: 6))
        ctx.restoreGState()

        // 5 tactile knurled analog rotary knobs
        let angles: [CGFloat] = [-0.8, 0.25, 1.15, -0.35, 0.72]
        let knobCount = 5
        let knobSpan = (deckRight - deckLeft) - 80
        for i in 0..<knobCount {
            let kx = deckLeft + 40 + knobSpan * CGFloat(i) / CGFloat(knobCount - 1)
            drawSynthKnob(ctx, center: CGPoint(x: kx, y: 556), radius: 38, angle: angles[i])
        }

        // Twin glowing amber/red indicator LEDs
        for (lx, hex) in [(deckLeft + 16, UInt32(0xEF4444)), (deckLeft + 52, UInt32(0x22C55E))] {
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 8, color: RGB(hex, alpha: 0.9).cg)
            ctx.addEllipse(in: CGRect(x: lx, y: 472, width: 16, height: 16))
            ctx.setFillColor(RGB(hex).cg)
            ctx.fillPath()
            ctx.restoreGState()
        }

        // Recessed dark keybed housing
        let keybed = CGRect(x: deckLeft, y: 196, width: deckRight - deckLeft, height: 248)
        let keybedPath = CGPath(roundedRect: keybed, cornerWidth: 14, cornerHeight: 14, transform: nil)
        ctx.saveGState()
        ctx.addPath(keybedPath)
        ctx.setFillColor(RGB(0x0B0D11).cg)
        ctx.fillPath()
        ctx.clip()

        // 8 crisp ivory white piano keys
        let numWhite = 8
        let gap: CGFloat = 5
        let innerW = keybed.width - 14
        let kw = (innerW - gap * CGFloat(numWhite - 1)) / CGFloat(numWhite)
        for i in 0..<numWhite {
            let kx = keybed.minX + 7 + CGFloat(i) * (kw + gap)
            let kRect = CGRect(x: kx, y: keybed.minY + 8, width: kw, height: keybed.height - 16)
            let kPath = CGPath(roundedRect: kRect, cornerWidth: 8, cornerHeight: 8, transform: nil)
            ctx.saveGState()
            ctx.addPath(kPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFFDF8), RGB(0xECE6D8), RGB(0xCFC7B8)],
                locations: [0.0, 0.84, 1.0],
                start: CGPoint(x: kRect.midX, y: kRect.maxY),
                end: CGPoint(x: kRect.midX, y: kRect.minY)
            )
            ctx.restoreGState()
        }

        // 5 sculpted black sharp keys (2 + 3 grouping)
        let blackIndices = [0, 1, 3, 4, 5]
        let bw = kw * 0.64
        let bh = keybed.height * 0.56
        for idx in blackIndices {
            let bx = keybed.minX + 7 + CGFloat(idx + 1) * (kw + gap) - gap / 2 - bw / 2
            let bRect = CGRect(x: bx, y: keybed.maxY - bh - 4, width: bw, height: bh)
            let bPath = CGPath(roundedRect: bRect, cornerWidth: 7, cornerHeight: 7, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 2, height: -5), blur: 8, color: RGB(0x000000, alpha: 0.45).cg)
            ctx.addPath(bPath)
            ctx.setFillColor(RGB(0x1E222A).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(bPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0x3F4654), RGB(0x14171D)],
                start: CGPoint(x: bRect.midX, y: bRect.maxY),
                end: CGPoint(x: bRect.midX, y: bRect.minY)
            )
            ctx.restoreGState()
        }

        ctx.restoreGState()
        _ = bounds
    }

    // MARK: - 5. LP Deck (Silver Brushed Tonearm + Spinning Grooves)

    private static func drawVinyl(_ ctx: CGContext, bounds: CGRect) {
        drawBrushedMetalLines(ctx, rect: bounds, vertical: false, alpha: 0.14)

        let center = CGPoint(x: 446, y: 428)
        let platterR: CGFloat = 240
        let vinylR: CGFloat = 222

        // Strobe platter silver ring
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: RGB(0x000000, alpha: 0.24).cg)
        ctx.addEllipse(in: CGRect(x: center.x - platterR, y: center.y - platterR, width: platterR * 2, height: platterR * 2))
        ctx.setFillColor(RGB(0x8D96A3).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Tiny strobe dots along chrome edge
        ctx.saveGState()
        ctx.setFillColor(RGB(0xF8FAFC, alpha: 0.85).cg)
        for i in 0..<36 {
            let a = CGFloat(i) * (.pi * 2 / 36)
            let dx = center.x + cos(a) * (platterR - 9)
            let dy = center.y + sin(a) * (platterR - 9)
            ctx.addEllipse(in: CGRect(x: dx - 2.6, y: dy - 2.6, width: 5.2, height: 5.2))
        }
        ctx.fillPath()
        ctx.restoreGState()

        // Obsidian vinyl record disc
        let discRect = CGRect(x: center.x - vinylR, y: center.y - vinylR, width: vinylR * 2, height: vinylR * 2)
        ctx.saveGState()
        ctx.addEllipse(in: discRect)
        ctx.setFillColor(RGB(0x13151B).cg)
        ctx.fillPath()
        ctx.clip()

        // Crisp concentric grooves
        for r in stride(from: CGFloat(92), through: vinylR - 6, by: 6.5) {
            ctx.addEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: (Int(r) % 2 == 0) ? 0.08 : 0.035).cg)
            ctx.setLineWidth(1.4)
            ctx.strokePath()
        }

        // Iconic twin diagonal glossy reflection wedges on spinning grooves
        for sign: CGFloat in [-1, 1] {
            let cone = CGMutablePath()
            cone.move(to: center)
            let a1 = (sign > 0 ? 0.45 : .pi + 0.45)
            let a2 = a1 + 0.48
            cone.addLine(to: CGPoint(x: center.x + cos(a1) * vinylR * 1.15, y: center.y + sin(a1) * vinylR * 1.15))
            cone.addLine(to: CGPoint(x: center.x + cos(a2) * vinylR * 1.15, y: center.y + sin(a2) * vinylR * 1.15))
            cone.closeSubpath()
            ctx.addPath(cone)
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.14).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()

        // Warm terracotta & cream LP center label
        let lr: CGFloat = 78
        let lRect = CGRect(x: center.x - lr, y: center.y - lr, width: lr * 2, height: lr * 2)
        ctx.saveGState()
        ctx.addEllipse(in: lRect)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xEA580C), RGB(0xB91C1C)],
            start: CGPoint(x: center.x, y: lRect.maxY),
            end: CGPoint(x: center.x, y: lRect.minY)
        )
        ctx.setFillColor(RGB(0xFDE68A, alpha: 0.90).cg)
        ctx.fill(CGRect(x: lRect.minX, y: center.y - 16, width: lRect.width, height: 32))
        ctx.restoreGState()

        // Spindle pin
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - 13, y: center.y - 13, width: 26, height: 26))
        ctx.setFillColor(RGB(0xE2E8F0).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: center.x - 6, y: center.y - 6, width: 12, height: 12))
        ctx.setFillColor(RGB(0x475569).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Pitch fader groove on lower-right deck
        let faderRect = CGRect(x: 822, y: 204, width: 32, height: 186)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: faderRect, cornerWidth: 10, cornerHeight: 10, transform: nil))
        ctx.setFillColor(RGB(0x6B7280, alpha: 0.35).cg)
        ctx.fillPath()
        ctx.setFillColor(RGB(0x1F2937).cg)
        ctx.fill(CGRect(x: 836, y: 218, width: 4, height: 158))
        let knob = CGPath(roundedRect: CGRect(x: 810, y: 294, width: 56, height: 28), cornerWidth: 6, cornerHeight: 6, transform: nil)
        ctx.addPath(knob)
        ctx.setFillColor(RGB(0x374151).cg)
        ctx.fillPath()
        ctx.setFillColor(RGB(0xF8FAFC).cg)
        ctx.fill(CGRect(x: 816, y: 306, width: 44, height: 4))
        ctx.restoreGState()

        // Glowing green power strobe indicator bottom-left
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 8, color: RGB(0x22C55E, alpha: 0.8).cg)
        ctx.addEllipse(in: CGRect(x: 138, y: 200, width: 24, height: 24))
        ctx.setFillColor(RGB(0x16A34A).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // S-curved brushed silver tonearm resting onto groove
        let pivot = CGPoint(x: 794, y: 572)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: -4, height: -8), blur: 12, color: RGB(0x000000, alpha: 0.30).cg)
        ctx.addEllipse(in: CGRect(x: pivot.x - 56, y: pivot.y - 56, width: 112, height: 112))
        ctx.setFillColor(RGB(0x94A3B8).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: pivot.x - 36, y: pivot.y - 36, width: 72, height: 72))
        ctx.setFillColor(RGB(0x475569).cg)
        ctx.fillPath()

        let arm = CGMutablePath()
        arm.move(to: pivot)
        arm.addCurve(to: CGPoint(x: 682, y: 400), control1: CGPoint(x: 790, y: 468), control2: CGPoint(x: 744, y: 452))
        arm.addLine(to: CGPoint(x: 618, y: 332))
        ctx.addPath(arm)
        ctx.setStrokeColor(RGB(0xE2E8F0).cg)
        ctx.setLineWidth(18)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.addPath(arm)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.65).cg)
        ctx.setLineWidth(5)
        ctx.strokePath()

        // Angled matte-charcoal cartridge headshell
        ctx.saveGState()
        ctx.translateBy(x: 604, y: 318)
        ctx.rotate(by: -0.78)
        ctx.addPath(CGPath(roundedRect: CGRect(x: -18, y: -38, width: 36, height: 64), cornerWidth: 8, cornerHeight: 8, transform: nil))
        ctx.setFillColor(RGB(0x1F2937).cg)
        ctx.fillPath()
        ctx.restoreGState()
        ctx.restoreGState()
    }

    // MARK: - 6. Instant Cam (Cream Body + Rainbow Stripe & Dark Lens)

    private static func drawPolaroid(_ ctx: CGContext, bounds: CGRect) {
        // Signature vertical 6-color rainbow stripe running down center
        let rainbow: [UInt32] = [0xEF4444, 0xF97316, 0xFACC15, 0x22C55E, 0x3B82F6, 0x7C3AED]
        let stripeTotalW: CGFloat = 114
        let stripeX = 512 - stripeTotalW / 2
        let sw = stripeTotalW / CGFloat(rainbow.count)
        ctx.saveGState()
        for (i, hex) in rainbow.enumerated() {
            ctx.setFillColor(RGB(hex).cg)
            ctx.fill(CGRect(x: stripeX + CGFloat(i) * sw, y: 210, width: sw + 0.5, height: 340))
        }
        ctx.restoreGState()

        // Top cream lip molding seam line
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xBDB29C, alpha: 0.55).cg)
        ctx.setLineWidth(3)
        ctx.move(to: CGPoint(x: folderLeft, y: 618))
        ctx.addLine(to: CGPoint(x: folderRight, y: 618))
        ctx.strokePath()
        ctx.restoreGState()

        // Recessed upper-left viewfinder window
        let vfRect = CGRect(x: 190, y: 492, width: 138, height: 100)
        let vfPath = CGPath(roundedRect: vfRect, cornerWidth: 20, cornerHeight: 20, transform: nil)
        ctx.saveGState()
        ctx.addPath(vfPath)
        ctx.setFillColor(RGB(0x27272A).cg)
        ctx.fillPath()
        let vfGlass = vfRect.insetBy(dx: 16, dy: 14)
        ctx.addPath(CGPath(roundedRect: vfGlass, cornerWidth: 12, cornerHeight: 12, transform: nil))
        ctx.setFillColor(RGB(0x1E293B).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: vfGlass.minX + 18, y: vfGlass.maxY - 30, width: 22, height: 16))
        ctx.setFillColor(RGB(0x38BDF8, alpha: 0.45).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Coral-red circular shutter button upper-right
        let btnCenter = CGPoint(x: 786, y: 540)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x000000, alpha: 0.28).cg)
        ctx.addEllipse(in: CGRect(x: btnCenter.x - 48, y: btnCenter.y - 48, width: 96, height: 96))
        ctx.setFillColor(RGB(0xC7BFA9).cg)
        ctx.fillPath()
        ctx.restoreGState()

        let innerBtn = CGRect(x: btnCenter.x - 36, y: btnCenter.y - 36, width: 72, height: 72)
        ctx.saveGState()
        ctx.addEllipse(in: innerBtn)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFB7185), RGB(0xE11D48), RGB(0x9F1239)],
            center: CGPoint(x: btnCenter.x - 10, y: btnCenter.y + 12),
            radius: 56
        )
        ctx.restoreGState()

        // Large central dark multi-element camera lens
        let lensC = CGPoint(x: 512, y: 468)
        let lensR: CGFloat = 148
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x000000, alpha: 0.34).cg)
        ctx.addEllipse(in: CGRect(x: lensC.x - lensR, y: lensC.y - lensR, width: lensR * 2, height: lensR * 2))
        ctx.setFillColor(RGB(0x27272A).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Stepped dark barrel rings
        for (r, hex) in [(132.0, UInt32(0x18181B)), (112.0, UInt32(0x3F3F46)), (94.0, UInt32(0x111827))] {
            let rr = CGFloat(r)
            ctx.addEllipse(in: CGRect(x: lensC.x - rr, y: lensC.y - rr, width: rr * 2, height: rr * 2))
            ctx.setFillColor(RGB(hex).cg)
            ctx.fillPath()
        }

        // Coated anti-reflective lens glass
        let glassR: CGFloat = 80
        let glassRect = CGRect(x: lensC.x - glassR, y: lensC.y - glassR, width: glassR * 2, height: glassR * 2)
        ctx.saveGState()
        ctx.addEllipse(in: glassRect)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0x38BDF8, alpha: 0.55), RGB(0x4338CA, alpha: 0.45), RGB(0x090D16)],
            center: CGPoint(x: lensC.x - 16, y: lensC.y + 18),
            radius: 112
        )
        ctx.addEllipse(in: CGRect(x: lensC.x - 52, y: lensC.y + 12, width: 46, height: 30))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.52).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: lensC.x + 16, y: lensC.y - 42, width: 22, height: 14))
        ctx.setFillColor(RGB(0x67E8F9, alpha: 0.36).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Horizontal dark film-ejection slot along bottom
        let slotPath = CGPath(roundedRect: CGRect(x: 156, y: 178, width: 712, height: 42), cornerWidth: 12, cornerHeight: 12, transform: nil)
        ctx.saveGState()
        ctx.addPath(slotPath)
        ctx.setFillColor(RGB(0x1F2024).cg)
        ctx.fillPath()
        ctx.setFillColor(RGB(0x09090B).cg)
        ctx.fill(CGRect(x: 184, y: 192, width: 656, height: 14))
        ctx.restoreGState()
        _ = bounds
    }

    // MARK: - 7. 8-Bit Pad (Retro Grey Bezel + D-Pad & Plum Buttons)

    private static func drawGamepad(_ ctx: CGContext, bounds: CGRect) {
        // Classic recessed dark-slate faceplate panel
        let plateRect = CGRect(x: 132, y: 244, width: 760, height: 374)
        let platePath = CGPath(roundedRect: plateRect, cornerWidth: 30, cornerHeight: 30, transform: nil)
        ctx.saveGState()
        ctx.addPath(platePath)
        ctx.setFillColor(RGB(0x282B33).cg)
        ctx.fillPath()
        ctx.clip()

        // Subtle retro plum/crimson horizontal header band
        ctx.setFillColor(RGB(0x8E2952).cg)
        ctx.fill(CGRect(x: plateRect.minX, y: plateRect.maxY - 34, width: plateRect.width, height: 18))
        ctx.setFillColor(RGB(0xC23B58).cg)
        ctx.fill(CGRect(x: plateRect.minX, y: plateRect.maxY - 16, width: plateRect.width, height: 16))

        // Crisp subtle grey mid-band framing Select/Start
        ctx.setFillColor(RGB(0x3B3F4A).cg)
        ctx.fill(CGRect(x: 422, y: 318, width: 180, height: 190))
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(platePath)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.25).cg)
        ctx.setLineWidth(4)
        ctx.strokePath()
        ctx.restoreGState()

        // Left sculpted 3D D-pad cross
        let dc = CGPoint(x: 290, y: 418)
        let armLen: CGFloat = 104
        let armW: CGFloat = 68
        let dpad = CGMutablePath()
        dpad.addRoundedRect(in: CGRect(x: dc.x - armLen, y: dc.y - armW / 2, width: armLen * 2, height: armW), cornerWidth: 14, cornerHeight: 14)
        dpad.addRoundedRect(in: CGRect(x: dc.x - armW / 2, y: dc.y - armLen, width: armW, height: armLen * 2), cornerWidth: 14, cornerHeight: 14)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 12, color: RGB(0x000000, alpha: 0.45).cg)
        ctx.addPath(dpad)
        ctx.setFillColor(RGB(0x14161B).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Recessed center thumb dimple
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: dc.x - 24, y: dc.y - 24, width: 48, height: 48))
        ctx.setFillColor(RGB(0x0A0B0E, alpha: 0.72).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Center SELECT / START pill buttons in recessed cream tray
        let trayRect = CGRect(x: 432, y: 368, width: 160, height: 56)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: trayRect, cornerWidth: 12, cornerHeight: 12, transform: nil))
        ctx.setFillColor(RGB(0xD8DAE0).cg)
        ctx.fillPath()
        for bx in [454.0, 522.0] {
            ctx.addPath(CGPath(roundedRect: CGRect(x: CGFloat(bx), y: 386, width: 48, height: 20), cornerWidth: 10, cornerHeight: 10, transform: nil))
            ctx.setFillColor(RGB(0x2B2E36).cg)
            ctx.fillPath()
        }
        ctx.restoreGState()

        // Right twin plum-magenta glossy buttons (B & A diagonal)
        for btn in [(CGPoint(x: 684, y: 394), "B"), (CGPoint(x: 786, y: 454), "A")] {
            let c = btn.0
            // Recessed silver-cream button well
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: c.x - 52, y: c.y - 52, width: 104, height: 104))
            ctx.setFillColor(RGB(0xD8DAE0).cg)
            ctx.fillPath()
            ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x000000, alpha: 0.36).cg)
            ctx.addEllipse(in: CGRect(x: c.x - 42, y: c.y - 42, width: 84, height: 84))
            ctx.setFillColor(RGB(0x9D245A).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: c.x - 42, y: c.y - 42, width: 84, height: 84))
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xEC4899), RGB(0x9D245A), RGB(0x5B1335)],
                center: CGPoint(x: c.x - 12, y: c.y + 14),
                radius: 62
            )
            ctx.restoreGState()
        }
        _ = bounds
    }

    // MARK: - 8. VHS Sleeve (Bold Tri-Color Retro Stripe Band)

    private static func drawVHS(_ ctx: CGContext, bounds: CGRect) {
        // Subtle matte cardboard inner edge frame
        let frame = bounds.insetBy(dx: 28, dy: 28)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 34, cornerHeight: 34, transform: nil))
        ctx.setStrokeColor(RGB(0xF5EFE2, alpha: 0.14).cg)
        ctx.setLineWidth(3)
        ctx.strokePath()
        ctx.restoreGState()

        // Bold sweeping diagonal tri-color retro stripe band
        ctx.saveGState()
        ctx.translateBy(x: 512, y: 422)
        ctx.rotate(by: 0.30)
        let stripeW: CGFloat = 1160
        let bandColors: [(CGFloat, CGFloat, UInt32)] = [
            (72, 62, 0xE63946),   // bold vermilion red
            (10, 58, 0xF77F00),   // tangerine orange
            (-52, 58, 0xFCBF49),  // warm retro gold
            (-66, 8, 0xFEF3C7),   // crisp cream separator
        ]
        for b in bandColors {
            ctx.setFillColor(RGB(b.2).cg)
            ctx.fill(CGRect(x: -stripeW / 2, y: b.0, width: stripeW, height: b.1))
        }
        ctx.restoreGState()

        // Crisp top-left "VHS" badge pill
        let badge = CGRect(x: 132, y: 582, width: 156, height: 66)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: badge, cornerWidth: 12, cornerHeight: 12, transform: nil))
        ctx.setFillColor(RGB(0xF5EFE2).cg)
        ctx.fillPath()
        drawLabelText(ctx, text: "VHS", rect: CGRect(x: badge.minX, y: badge.minY + 8, width: badge.width, height: 48), size: 42, color: 0x18191D, align: .center)
        ctx.restoreGState()

        // Clean bottom-right cassette specs block
        drawLabelText(ctx, text: "T-120", rect: CGRect(x: 688, y: 204, width: 196, height: 50), size: 40, color: 0xF5EFE2, align: .right)
        drawLabelText(ctx, text: "HIGH GRADE • HI-FI", rect: CGRect(x: 560, y: 178, width: 324, height: 26), size: 19, color: 0xFCD34D, align: .right)
    }

    // MARK: - 9. Radio Dial (Warm Amber Backlit Frequency Ticks)

    private static func drawRadioDial(_ ctx: CGContext, bounds: CGRect) {
        drawWoodGrainStrip(ctx, rect: bounds, base: 0x4A2E1E, grain: 0x26150C)

        // Metallic anodized dial bezel
        let bezelRect = CGRect(x: 124, y: 312, width: 776, height: 326)
        let bezelPath = CGPath(roundedRect: bezelRect, cornerWidth: 24, cornerHeight: 24, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 16, color: RGB(0x000000, alpha: 0.45).cg)
        ctx.addPath(bezelPath)
        ctx.setFillColor(RGB(0xA89F91).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bezelPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xD6CEC0), RGB(0x6B6257)],
            start: CGPoint(x: 512, y: bezelRect.maxY),
            end: CGPoint(x: 512, y: bezelRect.minY)
        )
        ctx.restoreGState()

        // Warm amber backlit glass window
        let winRect = bezelRect.insetBy(dx: 22, dy: 22)
        let winPath = CGPath(roundedRect: winRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.saveGState()
        ctx.addPath(winPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x451A03), RGB(0x92400E), RGB(0x451A03)],
            start: CGPoint(x: winRect.minX, y: winRect.midY),
            end: CGPoint(x: winRect.maxX, y: winRect.midY)
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFEF3C7, alpha: 0.90), RGB(0xF59E0B, alpha: 0.65), RGB(0x451A03, alpha: 0.0)],
            center: CGPoint(x: winRect.midX, y: winRect.midY),
            radius: 410
        )

        // FM & AM frequency baseline rules
        let fmY: CGFloat = 508
        let amY: CGFloat = 398
        let scaleLeft: CGFloat = winRect.minX + 94
        let scaleRight: CGFloat = winRect.maxX - 42
        let tickSpan = scaleRight - scaleLeft
        ctx.setStrokeColor(RGB(0x2D1406, alpha: 0.85).cg)
        ctx.setLineWidth(3.5)
        ctx.move(to: CGPoint(x: scaleLeft, y: fmY))
        ctx.addLine(to: CGPoint(x: scaleRight, y: fmY))
        ctx.move(to: CGPoint(x: scaleLeft, y: amY))
        ctx.addLine(to: CGPoint(x: scaleRight, y: amY))
        ctx.strokePath()

        // Crisp frequency tick marks
        for i in 0...25 {
            let tx = scaleLeft + tickSpan * CGFloat(i) / 25.0
            let major = i % 5 == 0
            ctx.setStrokeColor(RGB(0x2D1406, alpha: major ? 0.92 : 0.62).cg)
            ctx.setLineWidth(major ? 4.0 : 2.2)
            ctx.move(to: CGPoint(x: tx, y: fmY))
            ctx.addLine(to: CGPoint(x: tx, y: fmY + (major ? 26 : 14)))
            ctx.move(to: CGPoint(x: tx, y: amY))
            ctx.addLine(to: CGPoint(x: tx, y: amY + (major ? 22 : 12)))
            ctx.strokePath()
        }

        let fmLabels = ["88", "92", "96", "100", "104", "108"]
        for (i, label) in fmLabels.enumerated() {
            let lx = scaleLeft + tickSpan * CGFloat(i) / 5.0
            drawLabelText(ctx, text: label, rect: CGRect(x: lx - 30, y: fmY + 34, width: 60, height: 28), size: 24, color: 0x2D1406, align: .center)
        }
        let amLabels = ["55", "70", "90", "115", "140", "160"]
        for (i, label) in amLabels.enumerated() {
            let lx = scaleLeft + tickSpan * CGFloat(i) / 5.0
            drawLabelText(ctx, text: label, rect: CGRect(x: lx - 30, y: amY - 38, width: 60, height: 26), size: 22, color: 0x3B1A08, align: .center)
        }
        drawLabelText(ctx, text: "FM", rect: CGRect(x: winRect.minX + 20, y: fmY + 8, width: 52, height: 28), size: 21, color: 0x7C2D12, align: .left)
        drawLabelText(ctx, text: "AM", rect: CGRect(x: winRect.minX + 20, y: amY - 6, width: 52, height: 28), size: 21, color: 0x7C2D12, align: .left)

        // Glowing coral-red vertical tuning needle
        let needleX: CGFloat = 588
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 10, color: RGB(0xEF4444, alpha: 0.85).cg)
        ctx.setFillColor(RGB(0xEF4444).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: needleX - 5, y: winRect.minY + 18, width: 10, height: winRect.height - 36), cornerWidth: 5, cornerHeight: 5, transform: nil))
        ctx.fillPath()
        ctx.restoreGState()

        // Horizontal dial glass glare streak
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.14).cg)
        ctx.fill(CGRect(x: winRect.minX, y: winRect.maxY - 62, width: winRect.width, height: 34))
        ctx.restoreGState()

        // Flanking knurled brass volume & tuning knobs beneath dial
        drawSynthKnob(ctx, center: CGPoint(x: 240, y: 224), radius: 44, angle: -0.45, capHex: 0xD9B382)
        drawSynthKnob(ctx, center: CGPoint(x: 784, y: 224), radius: 44, angle: 0.75, capHex: 0xD9B382)

        // Clean horizontal brushed metal speaker grille slots between knobs
        ctx.saveGState()
        ctx.setFillColor(RGB(0x160E09, alpha: 0.72).cg)
        for i in 0..<5 {
            let sy = 192 + CGFloat(i) * 16
            ctx.addPath(CGPath(roundedRect: CGRect(x: 346, y: sy, width: 332, height: 7), cornerWidth: 3.5, cornerHeight: 3.5, transform: nil))
        }
        ctx.fillPath()
        ctx.restoreGState()
    }

    // MARK: - 10. Pixel Grid (CRT Scanline Checkerboard + Glowing Pixel Heart)

    private static func drawPixelGrid(_ ctx: CGContext, bounds: CGRect) {
        let vpRect = CGRect(x: 132, y: 204, width: 760, height: 452)
        let vpPath = CGPath(roundedRect: vpRect, cornerWidth: 30, cornerHeight: 30, transform: nil)

        // Subtle arcade violet glow frame
        ctx.saveGState()
        ctx.addPath(vpPath)
        ctx.setStrokeColor(RGB(0xA855F7, alpha: 0.36).cg)
        ctx.setLineWidth(8)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(vpPath)
        ctx.clip()

        // Crisp 8-bit CRT checkerboard grid
        let cell: CGFloat = 38
        let rows = Int(ceil(vpRect.height / cell))
        let cols = Int(ceil(vpRect.width / cell))
        for r in 0..<rows {
            for c in 0..<cols {
                let even = (r + c) % 2 == 0
                ctx.setFillColor(RGB(even ? 0x2B1E52 : 0x1E143A).cg)
                ctx.fill(CGRect(
                    x: vpRect.minX + CGFloat(c) * cell,
                    y: vpRect.minY + CGFloat(r) * cell,
                    width: cell + 0.5,
                    height: cell + 0.5
                ))
            }
        }

        // Soft radiant magenta-rose phosphor bloom behind pixel heart
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFF3366, alpha: 0.45), RGB(0xA855F7, alpha: 0.16), RGB(0x1E143A, alpha: 0.0)],
            center: CGPoint(x: vpRect.midX, y: vpRect.midY + 6),
            radius: 260
        )

        // Razor-sharp 11x9 pixel heart matrix
        let pattern: [String] = [
            "..XXX.XXX..",
            ".XWWXXXRXX.",
            "XWXXRXXXXRX",
            "XRXXXXXXXXX",
            "XRXXXXXXXXX",
            ".XXXXXXXXD.",
            "..XXXXXD...",
            "...XXXD....",
            "....XD.....",
        ]
        let pSize: CGFloat = 38
        let gridW = CGFloat(pattern[0].count) * pSize
        let gridH = CGFloat(pattern.count) * pSize
        let originX = vpRect.midX - gridW / 2
        let originY = vpRect.midY + gridH / 2 - pSize + 4

        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 16, color: RGB(0xFF3366, alpha: 0.65).cg)
        for (rowIdx, rowStr) in pattern.enumerated() {
            for (colIdx, ch) in rowStr.enumerated() {
                guard ch != "." else { continue }
                let hex: UInt32
                switch ch {
                case "W": hex = 0xFFFFFF
                case "R": hex = 0xFF6B8B
                case "D": hex = 0xBE123C
                default: hex = 0xFF3366
                }
                let px = originX + CGFloat(colIdx) * pSize
                let py = originY - CGFloat(rowIdx) * pSize
                let pRect = CGRect(x: px + 1.5, y: py + 1.5, width: pSize - 3.0, height: pSize - 3.0)
                ctx.setFillColor(RGB(hex).cg)
                ctx.fill(pRect)
                // Crisp subtle bevel shine inside tile
                if ch != "W" {
                    ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.16).cg)
                    ctx.fill(CGRect(x: pRect.minX, y: pRect.maxY - 5, width: pRect.width, height: 5))
                }
            }
        }
        ctx.restoreGState()

        // CRT scanlines + top sheen
        drawScanlines(ctx, rect: vpRect, spacing: 7.5, alpha: 0.22)
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.06).cg)
        ctx.fill(CGRect(x: vpRect.minX, y: vpRect.maxY - 64, width: vpRect.width, height: 64))
        ctx.restoreGState()
        _ = bounds
    }

    // MARK: - Hardware Helpers

    private static func drawBrushedMetalLines(_ ctx: CGContext, rect: CGRect, vertical: Bool, alpha: CGFloat) {
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: alpha).cg)
        ctx.setLineWidth(1.2)
        var pos = vertical ? rect.minX : rect.minY
        let end = vertical ? rect.maxX : rect.maxY
        var i = 0
        while pos < end {
            if i % 2 == 0 {
                if vertical {
                    ctx.move(to: CGPoint(x: pos, y: rect.minY))
                    ctx.addLine(to: CGPoint(x: pos, y: rect.maxY))
                } else {
                    ctx.move(to: CGPoint(x: rect.minX, y: pos))
                    ctx.addLine(to: CGPoint(x: rect.maxX, y: pos))
                }
            }
            pos += 3.5
            i += 1
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawWoodGrainStrip(_ ctx: CGContext, rect: CGRect, base: UInt32, grain: UInt32) {
        ctx.saveGState()
        ctx.addRect(rect)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(base).blended(with: RGB(0xFFFFFF), amount: 0.12), RGB(base), RGB(grain)],
            start: CGPoint(x: rect.minX, y: rect.maxY),
            end: CGPoint(x: rect.maxX, y: rect.minY)
        )
        ctx.setStrokeColor(RGB(grain, alpha: 0.34).cg)
        ctx.setLineWidth(2.6)
        var y = rect.minY
        var wave = 0
        while y < rect.maxY {
            ctx.move(to: CGPoint(x: rect.minX, y: y))
            ctx.addQuadCurve(
                to: CGPoint(x: rect.maxX, y: y + (wave % 2 == 0 ? 10 : -8)),
                control: CGPoint(x: rect.midX, y: y + (wave % 2 == 0 ? -12 : 12))
            )
            y += 14
            wave += 1
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawScanlines(_ ctx: CGContext, rect: CGRect, spacing: CGFloat, alpha: CGFloat) {
        ctx.saveGState()
        ctx.setFillColor(RGB(0x000000, alpha: alpha).cg)
        var y = rect.minY
        while y < rect.maxY {
            ctx.fill(CGRect(x: rect.minX, y: y, width: rect.width, height: spacing * 0.34))
            y += spacing
        }
        ctx.restoreGState()
    }

    private static func drawMicroScrew(_ ctx: CGContext, center: CGPoint, radius: CGFloat) {
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        ctx.setFillColor(RGB(0x64748B).cg)
        ctx.fillPath()
        ctx.setStrokeColor(RGB(0x1E293B).cg)
        ctx.setLineWidth(2.5)
        ctx.move(to: CGPoint(x: center.x - radius * 0.65, y: center.y))
        ctx.addLine(to: CGPoint(x: center.x + radius * 0.65, y: center.y))
        ctx.move(to: CGPoint(x: center.x, y: center.y - radius * 0.65))
        ctx.addLine(to: CGPoint(x: center.x, y: center.y + radius * 0.65))
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawTapeSpool(_ ctx: CGContext, center: CGPoint, hubRadius: CGFloat, tapeRadius: CGFloat) {
        // Dark brown coiled magnetic tape reel behind hub
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - tapeRadius, y: center.y - tapeRadius, width: tapeRadius * 2, height: tapeRadius * 2))
        ctx.setFillColor(RGB(0x3B2314).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: center.x - tapeRadius, y: center.y - tapeRadius, width: tapeRadius * 2, height: tapeRadius * 2))
        ctx.setStrokeColor(RGB(0x784B2A, alpha: 0.4).cg)
        ctx.setLineWidth(2)
        ctx.strokePath()

        // White spool hub rim
        ctx.addEllipse(in: CGRect(x: center.x - hubRadius, y: center.y - hubRadius, width: hubRadius * 2, height: hubRadius * 2))
        ctx.setFillColor(RGB(0xF3F4F6).cg)
        ctx.fillPath()
        // Center cutout showing dark deck behind
        let holeR = hubRadius * 0.56
        ctx.addEllipse(in: CGRect(x: center.x - holeR, y: center.y - holeR, width: holeR * 2, height: holeR * 2))
        ctx.setFillColor(RGB(0x181A20).cg)
        ctx.fillPath()
        // 6 classic sprocket teeth around inner ring
        ctx.setFillColor(RGB(0xF3F4F6).cg)
        for i in 0..<6 {
            let a = CGFloat(i) * (.pi / 3)
            ctx.saveGState()
            ctx.translateBy(x: center.x + cos(a) * (holeR - 2), y: center.y + sin(a) * (holeR - 2))
            ctx.rotate(by: a)
            ctx.fill(CGRect(x: -8, y: -4.5, width: 12, height: 9))
            ctx.restoreGState()
        }
        ctx.restoreGState()
    }

    private static func drawSynthKnob(_ ctx: CGContext, center: CGPoint, radius: CGFloat, angle: CGFloat, capHex: UInt32 = 0xCBD5E1) {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x000000, alpha: 0.48).cg)
        ctx.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        ctx.setFillColor(RGB(0x181A20).cg)
        ctx.fillPath()
        ctx.restoreGState()

        let capR = radius * 0.72
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - capR, y: center.y - capR, width: capR * 2, height: capR * 2))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(capHex).blended(with: RGB(0xFFFFFF), amount: 0.36), RGB(capHex).blended(with: RGB(0x000000), amount: 0.30)],
            center: CGPoint(x: center.x - capR * 0.25, y: center.y + capR * 0.30),
            radius: capR * 1.4
        )
        ctx.restoreGState()

        // Crisp indicator pointer tick
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: angle)
        ctx.setFillColor(RGB(0xF97316).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: -3.5, y: capR * 0.28, width: 7, height: capR * 0.68), cornerWidth: 3.5, cornerHeight: 3.5, transform: nil))
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawLabelText(
        _ ctx: CGContext,
        text: String,
        rect: CGRect,
        size: CGFloat,
        color: UInt32,
        align: NSTextAlignment
    ) {
        let style = NSMutableParagraphStyle()
        style.alignment = align
        let font = NSFont.monospacedSystemFont(ofSize: size, weight: .bold)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: RGB(color).ns,
            .paragraphStyle: style,
        ]
        let ns = NSAttributedString(string: text, attributes: attrs)
        ctx.saveGState()
        let gc = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = gc
        ns.draw(in: rect)
        NSGraphicsContext.restoreGraphicsState()
        ctx.restoreGState()
    }
}
