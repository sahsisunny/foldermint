import AppKit
import CoreGraphics
import Foundation

enum CreatorPack {
    private enum Motif {
        case video
        case audio
        case photo
        case thumbnails
        case scripts
        case sponsorships
        case analytics
        case assets
        case music
        case social
    }

    private struct CreatorTheme {
        let id: String
        let name: String
        let motif: Motif
        let primary: UInt32
        let secondary: UInt32
        let highlight: UInt32
        let tabAccent: UInt32
        let noiseSeed: UInt64
    }

    private static let themes: [CreatorTheme] = [
        CreatorTheme(
            id: "creator-video",
            name: "Video Edit",
            motif: .video,
            primary: 0xFF3B5C,
            secondary: 0xFF9F1C,
            highlight: 0x00E5FF,
            tabAccent: 0xFF3B5C,
            noiseSeed: 11001
        ),
        CreatorTheme(
            id: "creator-audio",
            name: "Podcast",
            motif: .audio,
            primary: 0xA855F7,
            secondary: 0xEC4899,
            highlight: 0xE9D5FF,
            tabAccent: 0xC084FC,
            noiseSeed: 11002
        ),
        CreatorTheme(
            id: "creator-photo",
            name: "Raw Photos",
            motif: .photo,
            primary: 0x06B6D4,
            secondary: 0x3B82F6,
            highlight: 0xCFFAFE,
            tabAccent: 0x22D3EE,
            noiseSeed: 11003
        ),
        CreatorTheme(
            id: "creator-thumbnails",
            name: "Thumbnails",
            motif: .thumbnails,
            primary: 0xFBBF24,
            secondary: 0xF97316,
            highlight: 0xF43F5E,
            tabAccent: 0xFBBF24,
            noiseSeed: 11004
        ),
        CreatorTheme(
            id: "creator-scripts",
            name: "Scripts",
            motif: .scripts,
            primary: 0x10B981,
            secondary: 0x6366F1,
            highlight: 0xF5EFE6,
            tabAccent: 0x34D399,
            noiseSeed: 11005
        ),
        CreatorTheme(
            id: "creator-sponsorships",
            name: "Brand Deals",
            motif: .sponsorships,
            primary: 0xF59E0B,
            secondary: 0x10B981,
            highlight: 0xFDE68A,
            tabAccent: 0xFBBF24,
            noiseSeed: 11006
        ),
        CreatorTheme(
            id: "creator-analytics",
            name: "Analytics",
            motif: .analytics,
            primary: 0x10B981,
            secondary: 0x22D3EE,
            highlight: 0xA3E635,
            tabAccent: 0x10B981,
            noiseSeed: 11007
        ),
        CreatorTheme(
            id: "creator-assets",
            name: "B-Roll",
            motif: .assets,
            primary: 0x6366F1,
            secondary: 0xD946EF,
            highlight: 0x38BDF8,
            tabAccent: 0x818CF8,
            noiseSeed: 11008
        ),
        CreatorTheme(
            id: "creator-music",
            name: "Sound FX",
            motif: .music,
            primary: 0x14B8A6,
            secondary: 0xA3E635,
            highlight: 0x06B6D4,
            tabAccent: 0x2DD4BF,
            noiseSeed: 11009
        ),
        CreatorTheme(
            id: "creator-social",
            name: "Reels & Shorts",
            motif: .social,
            primary: 0xFF2E93,
            secondary: 0xFF6B35,
            highlight: 0x7C3AED,
            tabAccent: 0xFF4D9E,
            noiseSeed: 11010
        ),
    ]

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packDir = resourcesDir.appendingPathComponent("IconPacks/Creator")
        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for theme in themes {
            let image = renderCreatorFolder(theme)
            let relPath = "IconPacks/Creator/\(theme.id).png"
            try savePNG(image, to: packDir.appendingPathComponent("\(theme.id).png"))

            specs.append(IconSpec(
                id: theme.id,
                name: theme.name,
                category: "Creator",
                packID: "pack-creator",
                imagePath: relPath,
                isPaid: true
            ))
            rendered.append((theme.id, image))
            byID[theme.id] = image
        }

        let coverImage = renderCreatorCover(
            left: byID["creator-video"] ?? rendered[0].1,
            right: byID["creator-audio"] ?? rendered[0].1,
            center: byID["creator-social"] ?? rendered[0].1
        )
        try savePNG(coverImage, to: coversDir.appendingPathComponent("creator-cover.png"))

        let pack = PackSpec(
            id: "pack-creator",
            name: "Creator",
            description: "Ten bold studio folders for video editing, podcasts, photography, thumbnails, scripts, and brand kits.",
            coverImagePath: "IconPacks/Covers/creator-cover.png",
            isPaid: true,
            sortOrder: 11
        )
        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Main Folder Renderer

    private static func renderCreatorFolder(_ theme: CreatorTheme) -> CGImage {
        let ctx = makeContext(size: Int(S))
        let back = folderBackPath()
        let front = folderFrontPath()
        let primary = RGB(theme.primary)
        let secondary = RGB(theme.secondary)
        let tabAccent = RGB(theme.tabAccent)

        // 1. Ambient shadow
        drawAmbientFolderShadow(ctx)

        // 2. Back shell — dark anodized studio slate with tab accent bleed
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()

        drawLinearGradient(
            ctx,
            colors: [
                RGB(0x282C37).blended(with: tabAccent, amount: 0.14),
                RGB(0x181B23).blended(with: tabAccent, amount: 0.06),
                RGB(0x0E1016),
            ],
            locations: [0.0, 0.45, 1.0],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )

        // Soft studio rim glow along tab top
        drawRadialGradient(
            ctx,
            colors: [tabAccent.alpha(0.30), tabAccent.alpha(0.0)],
            center: CGPoint(x: 245, y: tabTopY - 12),
            radius: 260
        )

        // Subtle anodized hairline grain
        drawBrushedMetalLines(ctx, rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom), opacity: 0.04)

        // Top studio tab tally bar + live indicator dot
        let tallyRect = CGRect(x: 138, y: 814, width: 120, height: 10)
        ctx.addPath(CGPath(roundedRect: tallyRect, cornerWidth: 5, cornerHeight: 5, transform: nil))
        ctx.setFillColor(tabAccent.alpha(0.88).cg)
        ctx.fillPath()

        ctx.addEllipse(in: CGRect(x: 112, y: 811, width: 16, height: 16))
        ctx.setFillColor(tabAccent.cg)
        ctx.fillPath()

        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.24)

        // 3. Peeking studio media insert strip between back & front
        drawStudioPeekStrip(ctx, primary: primary, secondary: secondary, highlight: RGB(theme.highlight))

        // 4. Front drop shadow
        drawFrontDropShadow(ctx, front: front)

        // 5. Front shell — vibrant dark studio panel
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        let frontRect = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        drawLinearGradient(
            ctx,
            colors: [
                RGB(0x232734).blended(with: primary, amount: 0.09),
                RGB(0x161922).blended(with: secondary, amount: 0.05),
                RGB(0x0D0F16),
            ],
            locations: [0.0, 0.56, 1.0],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )

        // Dramatic dual studio LED key-lights
        drawRadialGradient(
            ctx,
            colors: [primary.alpha(0.30), primary.alpha(0.0)],
            center: CGPoint(x: 340, y: 500),
            radius: 420
        )
        drawRadialGradient(
            ctx,
            colors: [secondary.alpha(0.24), secondary.alpha(0.0)],
            center: CGPoint(x: 740, y: 310),
            radius: 400
        )

        // Subtle studio grid & matte finish
        drawStudioGrid(ctx, rect: frontRect, step: 64, lineAlpha: 0.032)
        drawBrushedMetalLines(ctx, rect: frontRect, opacity: 0.028)

        // Top glowing accent bevel edge inside front lip
        drawLinearGradient(
            ctx,
            colors: [primary.alpha(0.85), secondary.alpha(0.85), RGB(theme.highlight, alpha: 0.72)],
            start: CGPoint(x: folderLeft, y: folderFrontTop - 4),
            end: CGPoint(x: folderRight, y: folderFrontTop - 4)
        )
        // Re-cover interior below the 7px bevel strip
        let lowerPanel = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: (folderFrontTop - folderBottom) - 7)
        ctx.saveGState()
        ctx.clip(to: lowerPanel)
        drawLinearGradient(
            ctx,
            colors: [
                RGB(0x212532).blended(with: primary, amount: 0.08),
                RGB(0x141720).blended(with: secondary, amount: 0.05),
                RGB(0x0C0E14),
            ],
            locations: [0.0, 0.56, 1.0],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )
        drawRadialGradient(
            ctx,
            colors: [primary.alpha(0.28), primary.alpha(0.0)],
            center: CGPoint(x: 345, y: 495),
            radius: 410
        )
        drawRadialGradient(
            ctx,
            colors: [secondary.alpha(0.22), secondary.alpha(0.0)],
            center: CGPoint(x: 730, y: 315),
            radius: 390
        )
        drawStudioGrid(ctx, rect: lowerPanel, step: 64, lineAlpha: 0.030)
        ctx.restoreGState()

        // Corner calibration ticks
        drawCornerTicks(ctx, insetRect: frontRect.insetBy(dx: 38, dy: 34), color: RGB(0xFFFFFF, alpha: 0.20), length: 22)

        // Hero Studio Motif
        switch theme.motif {
        case .video: drawVideoMotif(ctx, theme: theme)
        case .audio: drawAudioMotif(ctx, theme: theme)
        case .photo: drawPhotoMotif(ctx, theme: theme)
        case .thumbnails: drawThumbnailsMotif(ctx, theme: theme)
        case .scripts: drawScriptsMotif(ctx, theme: theme)
        case .sponsorships: drawSponsorshipsMotif(ctx, theme: theme)
        case .analytics: drawAnalyticsMotif(ctx, theme: theme)
        case .assets: drawAssetsMotif(ctx, theme: theme)
        case .music: drawMusicMotif(ctx, theme: theme)
        case .social: drawSocialMotif(ctx, theme: theme)
        }

        // Studio matte surface noise
        addSubtleNoise(ctx, rect: frontRect, opacity: 0.045, seed: theme.noiseSeed, blend: .softLight)
        ctx.restoreGState()

        // Crisp front rim highlights
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.30, borderAlpha: 0.16)

        return ctx.makeImage()!
    }

    // MARK: - Shared Studio Helpers

    private static func drawBrushedMetalLines(_ ctx: CGContext, rect: CGRect, opacity: CGFloat) {
        ctx.saveGState()
        ctx.setLineWidth(1.0)
        var y = rect.minY
        var i = 0
        while y < rect.maxY {
            let bright = (i % 3 == 0)
            ctx.setStrokeColor(RGB(bright ? 0xFFFFFF : 0x000000, alpha: opacity).cg)
            ctx.move(to: CGPoint(x: rect.minX, y: y))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
            ctx.strokePath()
            y += 4.5
            i += 1
        }
        ctx.restoreGState()
    }

    private static func drawStudioGrid(_ ctx: CGContext, rect: CGRect, step: CGFloat, lineAlpha: CGFloat) {
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: lineAlpha).cg)
        ctx.setLineWidth(1.0)
        var x = rect.minX + 32
        while x < rect.maxX {
            ctx.move(to: CGPoint(x: x, y: rect.minY))
            ctx.addLine(to: CGPoint(x: x, y: rect.maxY))
            x += step
        }
        var y = rect.minY + 32
        while y < rect.maxY {
            ctx.move(to: CGPoint(x: rect.minX, y: y))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
            y += step
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawStudioPeekStrip(_ ctx: CGContext, primary: RGB, secondary: RGB, highlight: RGB) {
        let stripRect = CGRect(x: 158, y: 696, width: 708, height: 60)
        let stripPath = CGPath(roundedRect: stripRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 12, color: RGB(0x000000, alpha: 0.45).cg)
        ctx.addPath(stripPath)
        ctx.setFillColor(RGB(0x2A2F3D).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(stripPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [primary.alpha(0.92), secondary.alpha(0.92), highlight.alpha(0.82)],
            start: CGPoint(x: stripRect.minX, y: stripRect.midY),
            end: CGPoint(x: stripRect.maxX, y: stripRect.midY)
        )
        // Subtle film/slate divider notches
        ctx.setFillColor(RGB(0x0C0E14, alpha: 0.25).cg)
        var x: CGFloat = stripRect.minX + 34
        while x < stripRect.maxX - 24 {
            ctx.fill(CGRect(x: x, y: stripRect.maxY - 22, width: 22, height: 10))
            x += 48
        }
        ctx.restoreGState()
    }

    private static func drawCornerTicks(_ ctx: CGContext, insetRect r: CGRect, color: RGB, length: CGFloat) {
        ctx.saveGState()
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(2.5)
        ctx.setLineCap(.round)

        // Bottom-left
        ctx.move(to: CGPoint(x: r.minX, y: r.minY + length))
        ctx.addLine(to: CGPoint(x: r.minX, y: r.minY))
        ctx.addLine(to: CGPoint(x: r.minX + length, y: r.minY))
        // Bottom-right
        ctx.move(to: CGPoint(x: r.maxX - length, y: r.minY))
        ctx.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        ctx.addLine(to: CGPoint(x: r.maxX, y: r.minY + length))
        // Top-left
        ctx.move(to: CGPoint(x: r.minX, y: r.maxY - length))
        ctx.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        ctx.addLine(to: CGPoint(x: r.minX + length, y: r.maxY))
        // Top-right
        ctx.move(to: CGPoint(x: r.maxX - length, y: r.maxY))
        ctx.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        ctx.addLine(to: CGPoint(x: r.maxX, y: r.maxY - length))

        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func fillGlowingRoundedRect(
        _ ctx: CGContext,
        rect: CGRect,
        radius: CGFloat,
        colors: [RGB],
        glowColor: RGB? = nil,
        glowBlur: CGFloat = 18
    ) {
        let p = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        if let g = glowColor {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: glowBlur, color: g.cg)
            ctx.addPath(p)
            ctx.setFillColor(colors[0].cg)
            ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: colors,
            start: CGPoint(x: rect.minX, y: rect.maxY),
            end: CGPoint(x: rect.maxX, y: rect.minY)
        )
        // Subtle glossy top sheen
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.28), RGB(0xFFFFFF, alpha: 0.0)],
            start: CGPoint(x: rect.midX, y: rect.maxY),
            end: CGPoint(x: rect.midX, y: rect.midY)
        )
        ctx.restoreGState()
    }

    // MARK: - 1. Video Edit (Clapperboard Stripes + NLE Timeline)

    private static func drawVideoMotif(_ ctx: CGContext, theme: CreatorTheme) {
        let coral = RGB(theme.primary)
        let amber = RGB(theme.secondary)
        let cyan = RGB(theme.highlight)

        // Elevated slate card housing
        let card = CGRect(x: 204, y: 244, width: 616, height: 376)
        let cardPath = CGPath(roundedRect: card, cornerWidth: 34, cornerHeight: 34, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 36, color: RGB(0x000000, alpha: 0.56).cg)
        ctx.addPath(cardPath)
        ctx.setFillColor(RGB(0x161923).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x252B3B), RGB(0x141720)],
            start: CGPoint(x: card.midX, y: card.maxY),
            end: CGPoint(x: card.midX, y: card.minY)
        )

        // Top clapperboard diagonal stripe band
        let band = CGRect(x: card.minX, y: card.maxY - 96, width: card.width, height: 96)
        ctx.saveGState()
        ctx.clip(to: band)
        ctx.setFillColor(RGB(0xF8FAFC).cg)
        ctx.fill(band)
        var sx = band.minX - 60
        var idx = 0
        while sx < band.maxX + 80 {
            let stripe = CGMutablePath()
            stripe.move(to: CGPoint(x: sx, y: band.minY))
            stripe.addLine(to: CGPoint(x: sx + 48, y: band.minY))
            stripe.addLine(to: CGPoint(x: sx + 88, y: band.maxY))
            stripe.addLine(to: CGPoint(x: sx + 40, y: band.maxY))
            stripe.closeSubpath()
            ctx.addPath(stripe)
            ctx.setFillColor((idx % 2 == 0 ? RGB(0x11131A) : coral).cg)
            ctx.fillPath()
            sx += 108
            idx += 1
        }
        ctx.restoreGState()

        // Crisp hinge seam + rivet
        ctx.setFillColor(RGB(0x090B10).cg)
        ctx.fill(CGRect(x: card.minX, y: band.minY - 6, width: card.width, height: 8))
        ctx.addEllipse(in: CGRect(x: card.minX + 26, y: band.minY - 12, width: 22, height: 22))
        ctx.setFillColor(RGB(0x94A3B8).cg)
        ctx.fillPath()

        // Multi-track NLE timeline clip bars
        let trackY: [CGFloat] = [440, 366, 294]
        let trackH: CGFloat = 46

        // Track 1: Video coral/orange segments
        fillGlowingRoundedRect(ctx, rect: CGRect(x: 242, y: trackY[0], width: 230, height: trackH), radius: 12, colors: [coral, amber], glowColor: coral.alpha(0.42), glowBlur: 14)
        fillGlowingRoundedRect(ctx, rect: CGRect(x: 486, y: trackY[0], width: 294, height: trackH), radius: 12, colors: [amber, coral], glowColor: amber.alpha(0.36), glowBlur: 14)

        // Track 2: B-Roll / FX cyan bar
        fillGlowingRoundedRect(ctx, rect: CGRect(x: 312, y: trackY[1], width: 320, height: trackH), radius: 12, colors: [cyan, RGB(0x3B82F6)], glowColor: cyan.alpha(0.40), glowBlur: 14)
        fillGlowingRoundedRect(ctx, rect: CGRect(x: 646, y: trackY[1], width: 134, height: trackH), radius: 12, colors: [RGB(0x818CF8), cyan.blended(with: RGB(0x6366F1), amount: 0.4)], glowBlur: 10)

        // Track 3: Audio emerald waveform bar
        let aRect = CGRect(x: 242, y: trackY[2], width: 538, height: trackH)
        fillGlowingRoundedRect(ctx, rect: aRect, radius: 12, colors: [RGB(0x10B981), RGB(0x059669)], glowColor: RGB(0x10B981, alpha: 0.30), glowBlur: 12)
        ctx.saveGState()
        ctx.setFillColor(RGB(0xD1FAE5, alpha: 0.85).cg)
        var wx = aRect.minX + 18
        var k = 0
        while wx < aRect.maxX - 18 {
            let amp: CGFloat = 8 + CGFloat((k * 13) % 19)
            ctx.fill(CGRect(x: wx, y: aRect.midY - amp * 0.5, width: 6, height: amp))
            wx += 14
            k += 1
        }
        ctx.restoreGState()

        // Vertical glowing playhead line + top handle + keyframe diamonds
        let px: CGFloat = 478
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 16, color: RGB(0xFFFFFF, alpha: 0.65).cg)
        ctx.setFillColor(RGB(0xFFFFFF).cg)
        ctx.fill(CGRect(x: px - 3, y: card.minY + 18, width: 6, height: 274))
        let head = CGMutablePath()
        head.move(to: CGPoint(x: px - 18, y: 518))
        head.addLine(to: CGPoint(x: px + 18, y: 518))
        head.addLine(to: CGPoint(x: px + 18, y: 500))
        head.addLine(to: CGPoint(x: px, y: 486))
        head.addLine(to: CGPoint(x: px - 18, y: 500))
        head.closeSubpath()
        ctx.addPath(head)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.restoreGState()

        // Card crisp glass border
        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.16).cg)
        ctx.setLineWidth(2.5)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 2. Podcast (Condenser Mic + Symmetric Waveform)

    private static func drawAudioMotif(_ ctx: CGContext, theme: CreatorTheme) {
        let violet = RGB(theme.primary)
        let magenta = RGB(theme.secondary)
        let lavender = RGB(theme.highlight)

        let cx: CGFloat = 512
        let cy: CGFloat = 442

        // Symmetric radiant waveform bars behind/flanking mic
        let barHeights: [CGFloat] = [68, 128, 206, 152, 92]
        for side in [-1.0, 1.0] {
            for (i, h) in barHeights.enumerated() {
                let bx = cx + CGFloat(side) * (152 + CGFloat(i) * 38) - 10
                let by = cy - h / 2 - 4
                let t = CGFloat(i) / CGFloat(barHeights.count - 1)
                let col = violet.blended(with: magenta, amount: t)
                fillGlowingRoundedRect(
                    ctx,
                    rect: CGRect(x: bx, y: by, width: 20, height: h),
                    radius: 10,
                    colors: [lavender.blended(with: col, amount: 0.45), col],
                    glowColor: col.alpha(0.55),
                    glowBlur: 18
                )
            }
        }

        // Studio mic halo ring
        ctx.saveGState()
        drawRadialGradient(
            ctx,
            colors: [magenta.alpha(0.32), violet.alpha(0.14), violet.alpha(0.0)],
            center: CGPoint(x: cx, y: cy + 28),
            radius: 180
        )
        ctx.restoreGState()

        // U-yoke cradle & stand
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 20, color: RGB(0x000000, alpha: 0.50).cg)
        let yoke = CGMutablePath()
        yoke.addArc(center: CGPoint(x: cx, y: cy + 6), radius: 106, startAngle: CGFloat.pi, endAngle: 0, clockwise: false)
        ctx.addPath(yoke)
        ctx.setStrokeColor(RGB(0xE2E8F0).cg)
        ctx.setLineWidth(18)
        ctx.setLineCap(.round)
        ctx.strokePath()

        // Vertical stem + weighted base pill
        ctx.move(to: CGPoint(x: cx, y: cy - 100))
        ctx.addLine(to: CGPoint(x: cx, y: 266))
        ctx.strokePath()
        let baseRect = CGRect(x: cx - 76, y: 248, width: 152, height: 26)
        ctx.addPath(CGPath(roundedRect: baseRect, cornerWidth: 13, cornerHeight: 13, transform: nil))
        ctx.setFillColor(RGB(0xCBD5E1).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Condenser mic capsule
        let capRect = CGRect(x: cx - 72, y: cy - 52, width: 144, height: 242)
        let capPath = CGPath(roundedRect: capRect, cornerWidth: 72, cornerHeight: 72, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: RGB(0x000000, alpha: 0.55).cg)
        ctx.addPath(capPath)
        ctx.setFillColor(violet.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(capPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [lavender, violet, magenta.blended(with: RGB(0x1E1B4B), amount: 0.4)],
            start: CGPoint(x: capRect.minX, y: capRect.maxY),
            end: CGPoint(x: capRect.maxX, y: capRect.minY)
        )
        // Metallic acoustic mesh grille lines across upper 62%
        ctx.setFillColor(RGB(0x120A24, alpha: 0.42).cg)
        var gy = capRect.maxY - 36
        while gy > capRect.minY + 96 {
            ctx.addPath(CGPath(roundedRect: CGRect(x: cx - 50, y: gy, width: 100, height: 10), cornerWidth: 5, cornerHeight: 5, transform: nil))
            ctx.fillPath()
            gy -= 24
        }
        // Glossy vertical rim highlight
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.40), RGB(0xFFFFFF, alpha: 0.0)],
            start: CGPoint(x: capRect.minX + 12, y: capRect.midY),
            end: CGPoint(x: capRect.minX + 58, y: capRect.midY)
        )
        // Subtle "LIVE" glowing LED dot on lower capsule body
        ctx.addEllipse(in: CGRect(x: cx - 10, y: capRect.minY + 34, width: 20, height: 20))
        ctx.setFillColor(RGB(0xFF4D6D).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(capPath)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.34).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 3. Raw Photos (Aperture Iris Rings + Viewfinder Brackets)

    private static func drawPhotoMotif(_ ctx: CGContext, theme: CreatorTheme) {
        let cyan = RGB(theme.primary)
        let cobalt = RGB(theme.secondary)
        let ice = RGB(theme.highlight)

        let center = CGPoint(x: 512, y: 434)

        // Viewfinder corner framing brackets
        drawCornerTicks(ctx, insetRect: CGRect(x: 248, y: 234, width: 528, height: 400), color: cyan.alpha(0.68), length: 44)

        // Outer lens barrel metallic ring
        let outerR: CGFloat = 196
        let outerRect = CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 36, color: RGB(0x000000, alpha: 0.62).cg)
        ctx.addEllipse(in: outerRect)
        ctx.setFillColor(RGB(0x161B26).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: outerRect)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x475569), RGB(0x1E293B), RGB(0x0F172A), RGB(0x334155)],
            start: CGPoint(x: outerRect.minX, y: outerRect.maxY),
            end: CGPoint(x: outerRect.maxX, y: outerRect.minY)
        )
        ctx.restoreGState()

        // Glowing cyan precision ring
        let midR: CGFloat = 166
        let midRect = CGRect(x: center.x - midR, y: center.y - midR, width: midR * 2, height: midR * 2)
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 18, color: cyan.alpha(0.65).cg)
        ctx.addEllipse(in: midRect)
        ctx.setStrokeColor(cyan.cg)
        ctx.setLineWidth(6)
        ctx.strokePath()
        ctx.restoreGState()

        // Aperture optical chamber
        let innerR: CGFloat = 152
        let innerRect = CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2)
        ctx.saveGState()
        ctx.addEllipse(in: innerRect)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0x0B192C), RGB(0x050912)],
            center: center,
            radius: innerR
        )

        // 8 Overlapping curved aperture blades
        let bladeCount = 8
        for i in 0..<bladeCount {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / CGFloat(bladeCount))
            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.rotate(by: a)

            let blade = CGMutablePath()
            blade.move(to: CGPoint(x: -8, y: 66))
            blade.addLine(to: CGPoint(x: 138, y: 92))
            blade.addArc(center: .zero, radius: innerR + 4, startAngle: 0.58, endAngle: 1.56, clockwise: false)
            blade.addLine(to: CGPoint(x: -24, y: 62))
            blade.closeSubpath()

            ctx.addPath(blade)
            let t = CGFloat(i % 2) * 0.25
            let baseCol = cobalt.blended(with: cyan, amount: 0.35 + t).blended(with: RGB(0x0B1220), amount: 0.48)
            ctx.setFillColor(baseCol.cg)
            ctx.fillPath()
            ctx.addPath(blade)
            ctx.setStrokeColor(ice.alpha(0.58).cg)
            ctx.setLineWidth(2.6)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Optical glass center core glow + specular glints
        let coreR: CGFloat = 62
        ctx.addEllipse(in: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2))
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [ice.alpha(0.95), cyan, cobalt.blended(with: RGB(0x1E1B4B), amount: 0.55)],
            center: CGPoint(x: center.x - 16, y: center.y + 18),
            radius: coreR * 1.4
        )
        ctx.addEllipse(in: CGRect(x: center.x - 32, y: center.y + 10, width: 32, height: 22))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.72).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: center.x + 12, y: center.y - 26, width: 14, height: 14))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.48).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Outer lens focus tick ring
        ctx.saveGState()
        for i in 0..<24 {
            let a = CGFloat(i) * (2.0 * CGFloat.pi / 24.0)
            let r1: CGFloat = 176
            let r2: CGFloat = (i % 3 == 0) ? 190 : 184
            ctx.move(to: CGPoint(x: center.x + cos(a) * r1, y: center.y + sin(a) * r1))
            ctx.addLine(to: CGPoint(x: center.x + cos(a) * r2, y: center.y + sin(a) * r2))
        }
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.28).cg)
        ctx.setLineWidth(2.2)
        ctx.strokePath()
        ctx.restoreGState()

        // Subtle focus crosshair dot at top-right of viewfinder
        ctx.addEllipse(in: CGRect(x: 738, y: 598, width: 14, height: 14))
        ctx.setFillColor(RGB(0xFF4D6D).cg)
        ctx.fillPath()
    }

    // MARK: - 4. Thumbnails (Bold Frame Grid + Play Hero Frame)

    private static func drawThumbnailsMotif(_ ctx: CGContext, theme: CreatorTheme) {
        let amber = RGB(theme.primary)
        let orange = RGB(theme.secondary)
        let pink = RGB(theme.highlight)

        // Bold asymmetric 2-column grid of vibrant 16:9 thumbnail frames
        let hero = CGRect(x: 198, y: 374, width: 410, height: 242)
        let sideTop = CGRect(x: 632, y: 504, width: 194, height: 112)
        let sideMid = CGRect(x: 632, y: 374, width: 194, height: 112)
        let botLeft = CGRect(x: 198, y: 242, width: 298, height: 112)
        let botRight = CGRect(x: 520, y: 242, width: 306, height: 112)

        // Hero thumbnail card with sunset mountain + bold badge play
        let heroPath = CGPath(roundedRect: hero, cornerWidth: 26, cornerHeight: 26, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: orange.alpha(0.38).cg)
        ctx.addPath(heroPath)
        ctx.setFillColor(amber.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(heroPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [amber, orange, pink],
            start: CGPoint(x: hero.minX, y: hero.maxY),
            end: CGPoint(x: hero.maxX, y: hero.minY)
        )
        // Bold rising sun circle
        ctx.addEllipse(in: CGRect(x: hero.maxX - 150, y: hero.maxY - 120, width: 96, height: 96))
        ctx.setFillColor(RGB(0xFFF7D6, alpha: 0.90).cg)
        ctx.fillPath()
        // Layered dark silhouette hills
        let hills = CGMutablePath()
        hills.move(to: CGPoint(x: hero.minX, y: hero.minY))
        hills.addLine(to: CGPoint(x: hero.minX, y: hero.minY + 96))
        hills.addLine(to: CGPoint(x: hero.minX + 132, y: hero.minY + 158))
        hills.addLine(to: CGPoint(x: hero.minX + 258, y: hero.minY + 72))
        hills.addLine(to: CGPoint(x: hero.minX + 344, y: hero.minY + 122))
        hills.addLine(to: CGPoint(x: hero.maxX, y: hero.minY + 64))
        hills.addLine(to: CGPoint(x: hero.maxX, y: hero.minY))
        hills.closeSubpath()
        ctx.addPath(hills)
        ctx.setFillColor(RGB(0x1E1226, alpha: 0.72).cg)
        ctx.fillPath()

        // Bold title line placeholders
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.92).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: hero.minX + 28, y: hero.maxY - 62, width: 156, height: 22), cornerWidth: 11, cornerHeight: 11, transform: nil))
        ctx.fillPath()
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.55).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: hero.minX + 28, y: hero.maxY - 94, width: 108, height: 16), cornerWidth: 8, cornerHeight: 8, transform: nil))
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(heroPath)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.86).cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Selection handles on hero frame
        let handles: [CGPoint] = [
            CGPoint(x: hero.minX, y: hero.minY),
            CGPoint(x: hero.maxX, y: hero.minY),
            CGPoint(x: hero.minX, y: hero.maxY),
            CGPoint(x: hero.maxX, y: hero.maxY),
        ]
        for h in handles {
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: h.x - 10, y: h.y - 10, width: 20, height: 20))
            ctx.setFillColor(RGB(0xFFFFFF).cg)
            ctx.fillPath()
            ctx.addEllipse(in: CGRect(x: h.x - 10, y: h.y - 10, width: 20, height: 20))
            ctx.setStrokeColor(amber.cg)
            ctx.setLineWidth(3.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Secondary vibrant thumbnail slots
        fillGlowingRoundedRect(ctx, rect: sideTop, radius: 18, colors: [RGB(0x38BDF8), RGB(0x6366F1)], glowColor: RGB(0x38BDF8, alpha: 0.25), glowBlur: 12)
        fillGlowingRoundedRect(ctx, rect: sideMid, radius: 18, colors: [RGB(0xEC4899), RGB(0x8B5CF6)], glowColor: RGB(0xEC4899, alpha: 0.25), glowBlur: 12)
        fillGlowingRoundedRect(ctx, rect: botLeft, radius: 18, colors: [RGB(0x10B981), RGB(0x06B6D4)], glowColor: RGB(0x10B981, alpha: 0.22), glowBlur: 12)
        fillGlowingRoundedRect(ctx, rect: botRight, radius: 18, colors: [RGB(0xF97316), RGB(0xE11D48)], glowColor: RGB(0xF97316, alpha: 0.22), glowBlur: 12)

        // Subtle inner play triangle glyph on bottom-right & dot on sideTop
        drawPlayTriangle(ctx, center: CGPoint(x: sideTop.midX, y: sideTop.midY), radius: 22, color: RGB(0xFFFFFF, alpha: 0.88))
        drawPlayTriangle(ctx, center: CGPoint(x: sideMid.midX, y: sideMid.midY), radius: 22, color: RGB(0xFFFFFF, alpha: 0.88))
        drawPlayTriangle(ctx, center: CGPoint(x: botLeft.midX, y: botLeft.midY), radius: 22, color: RGB(0xFFFFFF, alpha: 0.88))
        drawPlayTriangle(ctx, center: CGPoint(x: botRight.midX, y: botRight.midY), radius: 22, color: RGB(0xFFFFFF, alpha: 0.88))
    }

    private static func drawPlayTriangle(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: RGB) {
        let tri = CGMutablePath()
        tri.move(to: CGPoint(x: center.x - radius * 0.65, y: center.y + radius * 0.82))
        tri.addLine(to: CGPoint(x: center.x + radius * 0.92, y: center.y))
        tri.addLine(to: CGPoint(x: center.x - radius * 0.65, y: center.y - radius * 0.82))
        tri.closeSubpath()
        ctx.saveGState()
        ctx.addPath(tri)
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    // MARK: - 5. Scripts (Screenplay Page + Emerald Fountain Pen)

    private static func drawScriptsMotif(_ ctx: CGContext, theme: CreatorTheme) {
        let emerald = RGB(theme.primary)
        let indigo = RGB(theme.secondary)
        let ivory = RGB(theme.highlight)

        // Back duplicate draft sheet tilted subtly
        ctx.saveGState()
        ctx.translateBy(x: 520, y: 428)
        ctx.rotate(by: -0.09)
        let backSheet = CGRect(x: -168, y: -202, width: 336, height: 404)
        fillGlowingRoundedRect(ctx, rect: backSheet, radius: 24, colors: [indigo.alpha(0.72), emerald.alpha(0.55)], glowColor: indigo.alpha(0.32), glowBlur: 22)
        ctx.restoreGState()

        // Main crisp screenplay page
        ctx.saveGState()
        ctx.translateBy(x: 492, y: 432)
        ctx.rotate(by: 0.04)

        let page = CGRect(x: -172, y: -202, width: 344, height: 404)
        let pagePath = CGPath(roundedRect: page, cornerWidth: 22, cornerHeight: 22, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 36, color: RGB(0x000000, alpha: 0.54).cg)
        ctx.addPath(pagePath)
        ctx.setFillColor(ivory.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(pagePath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFDF8), RGB(0xEAE2D2)],
            start: CGPoint(x: page.midX, y: page.maxY),
            end: CGPoint(x: page.midX, y: page.minY)
        )

        // Classic 3-hole screenplay brass/dark punch marks
        for py in [118.0, 0.0, -118.0] {
            ctx.addEllipse(in: CGRect(x: page.minX + 18, y: CGFloat(py) - 10, width: 20, height: 20))
            ctx.setFillColor(RGB(0x181B23, alpha: 0.86).cg)
            ctx.fillPath()
        }

        // Emerald scene heading highlight bar ("INT. STUDIO - DAY")
        ctx.addPath(CGPath(roundedRect: CGRect(x: page.minX + 60, y: page.maxY - 68, width: 220, height: 22), cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.setFillColor(emerald.cg)
        ctx.fillPath()

        // Action lines (left-aligned)
        let ink = RGB(0x1F2937, alpha: 0.80)
        ctx.setFillColor(ink.cg)
        ctx.fill(CGRect(x: page.minX + 60, y: page.maxY - 106, width: 244, height: 11))
        ctx.fill(CGRect(x: page.minX + 60, y: page.maxY - 128, width: 214, height: 11))

        // Character cue (centered bold)
        ctx.setFillColor(indigo.cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: -54, y: 42, width: 132, height: 14), cornerWidth: 5, cornerHeight: 5, transform: nil))
        ctx.fillPath()

        // Dialogue block (indented centered column)
        ctx.setFillColor(ink.cg)
        ctx.fill(CGRect(x: -66, y: 14, width: 178, height: 10))
        ctx.fill(CGRect(x: -66, y: -8, width: 162, height: 10))
        ctx.fill(CGRect(x: -66, y: -30, width: 136, height: 10))

        // Second scene heading + beat lines
        ctx.addPath(CGPath(roundedRect: CGRect(x: page.minX + 60, y: -82, width: 184, height: 18), cornerWidth: 5, cornerHeight: 5, transform: nil))
        ctx.setFillColor(emerald.alpha(0.85).cg)
        ctx.fillPath()
        ctx.setFillColor(RGB(0x374151, alpha: 0.65).cg)
        ctx.fill(CGRect(x: page.minX + 60, y: -116, width: 238, height: 10))
        ctx.fill(CGRect(x: page.minX + 60, y: -138, width: 196, height: 10))
        ctx.fill(CGRect(x: page.minX + 60, y: -160, width: 218, height: 10))
        ctx.restoreGState()

        ctx.restoreGState()

        // Angled glowing studio stylus / pen nib overlapping bottom-right
        ctx.saveGState()
        ctx.translateBy(x: 682, y: 344)
        ctx.rotate(by: 0.64)
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 20, color: RGB(0x000000, alpha: 0.55).cg)
        fillGlowingRoundedRect(ctx, rect: CGRect(x: -18, y: -74, width: 36, height: 224), radius: 14, colors: [emerald, indigo], glowColor: emerald.alpha(0.45), glowBlur: 18)
        let nib = CGMutablePath()
        nib.move(to: CGPoint(x: -16, y: -74))
        nib.addLine(to: CGPoint(x: 16, y: -74))
        nib.addLine(to: CGPoint(x: 0, y: -124))
        nib.closeSubpath()
        ctx.addPath(nib)
        ctx.setFillColor(RGB(0xFDE68A).cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    // MARK: - 6. Brand Deals (Luxury Gold Seal + Verified Deal Emblem)

    private static func drawSponsorshipsMotif(_ ctx: CGContext, theme: CreatorTheme) {
        let gold = RGB(theme.primary)
        let emerald = RGB(theme.secondary)
        let champagne = RGB(theme.highlight)

        let center = CGPoint(x: 512, y: 436)

        // Subtle fanned diagonal foil accent ribbons behind seal
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: -0.22)
        fillGlowingRoundedRect(ctx, rect: CGRect(x: -242, y: -88, width: 484, height: 176), radius: 34, colors: [RGB(0x272013), RGB(0x141008)], glowColor: gold.alpha(0.28), glowBlur: 24)
        ctx.addPath(CGPath(roundedRect: CGRect(x: -224, y: -70, width: 448, height: 140), cornerWidth: 26, cornerHeight: 26, transform: nil))
        ctx.setStrokeColor(gold.alpha(0.42).cg)
        ctx.setLineWidth(3)
        ctx.strokePath()
        ctx.restoreGState()

        // Outer scalloped gold rosette seal
        let sealPath = drawStarPath(center: center, outerRadius: 182, innerRadius: 152, points: 14)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 34, color: gold.alpha(0.40).cg)
        ctx.addPath(sealPath)
        ctx.setFillColor(gold.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(sealPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [champagne, gold, RGB(0xB45309)],
            start: CGPoint(x: center.x - 160, y: center.y + 160),
            end: CGPoint(x: center.x + 160, y: center.y - 160)
        )
        ctx.restoreGState()

        // Inner dark emerald-onyx medallion face
        let rIn: CGFloat = 128
        let inRect = CGRect(x: center.x - rIn, y: center.y - rIn, width: rIn * 2, height: rIn * 2)
        ctx.saveGState()
        ctx.addEllipse(in: inRect)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [emerald.blended(with: RGB(0x0B1512), amount: 0.48), RGB(0x0B1110)],
            center: CGPoint(x: center.x - 24, y: center.y + 32),
            radius: rIn * 1.4
        )
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: inRect)
        ctx.setStrokeColor(champagne.alpha(0.75).cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()
        ctx.restoreGState()

        // Bold faceted brand diamond + verified shimmer inside medallion
        let dPath = CGMutablePath()
        dPath.move(to: CGPoint(x: center.x - 42, y: center.y + 44))
        dPath.addLine(to: CGPoint(x: center.x + 42, y: center.y + 44))
        dPath.addLine(to: CGPoint(x: center.x + 68, y: center.y + 10))
        dPath.addLine(to: CGPoint(x: center.x, y: center.y - 68))
        dPath.addLine(to: CGPoint(x: center.x - 68, y: center.y + 10))
        dPath.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 18, color: champagne.alpha(0.55).cg)
        ctx.addPath(dPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFBEB), champagne, gold],
            start: CGPoint(x: center.x, y: center.y + 52),
            end: CGPoint(x: center.x, y: center.y - 68)
        )
        // Facet lines
        ctx.setStrokeColor(RGB(0x92400E, alpha: 0.42).cg)
        ctx.setLineWidth(3.0)
        ctx.move(to: CGPoint(x: center.x - 68, y: center.y + 10))
        ctx.addLine(to: CGPoint(x: center.x + 68, y: center.y + 10))
        ctx.move(to: CGPoint(x: center.x - 24, y: center.y + 10))
        ctx.addLine(to: CGPoint(x: center.x, y: center.y - 68))
        ctx.move(to: CGPoint(x: center.x + 24, y: center.y + 10))
        ctx.addLine(to: CGPoint(x: center.x, y: center.y - 68))
        ctx.move(to: CGPoint(x: center.x - 42, y: center.y + 44))
        ctx.addLine(to: CGPoint(x: center.x - 24, y: center.y + 10))
        ctx.move(to: CGPoint(x: center.x + 42, y: center.y + 44))
        ctx.addLine(to: CGPoint(x: center.x + 24, y: center.y + 10))
        ctx.strokePath()
        ctx.restoreGState()

        // Sparkling 4-point corner glints
        drawSparkle(ctx, center: CGPoint(x: 726, y: 584), radius: 34, color: champagne)
        drawSparkle(ctx, center: CGPoint(x: 288, y: 292), radius: 22, color: emerald.blended(with: RGB(0xFFFFFF), amount: 0.35))
    }

    private static func drawSparkle(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: RGB) {
        let p = drawStarPath(center: center, outerRadius: radius, innerRadius: radius * 0.24, points: 4)
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 14, color: color.alpha(0.75).cg)
        ctx.addPath(p)
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    // MARK: - 7. Analytics (Ascending Bars + Glowing Sparkline Curve)

    private static func drawAnalyticsMotif(_ ctx: CGContext, theme: CreatorTheme) {
        let emerald = RGB(theme.primary)
        let cyan = RGB(theme.secondary)
        let lime = RGB(theme.highlight)

        let chartRect = CGRect(x: 212, y: 244, width: 600, height: 374)
        let chartPath = CGPath(roundedRect: chartRect, cornerWidth: 32, cornerHeight: 32, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 34, color: RGB(0x000000, alpha: 0.50).cg)
        ctx.addPath(chartPath)
        ctx.setFillColor(RGB(0x111820, alpha: 0.88).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(chartPath)
        ctx.clip()

        // Horizontal dashed gridlines
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.10).cg)
        ctx.setLineWidth(2.0)
        ctx.setLineDash(phase: 0, lengths: [8, 10])
        for row in 1...4 {
            let gy = chartRect.minY + CGFloat(row) * 74
            ctx.move(to: CGPoint(x: chartRect.minX + 36, y: gy))
            ctx.addLine(to: CGPoint(x: chartRect.maxX - 36, y: gy))
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Translucent ascending studio bars
        let barValues: [CGFloat] = [88, 134, 112, 198, 174, 266]
        for (i, h) in barValues.enumerated() {
            let bx = chartRect.minX + 52 + CGFloat(i) * 86
            let bRect = CGRect(x: bx, y: chartRect.minY + 34, width: 52, height: h)
            let p = CGPath(roundedRect: bRect, cornerWidth: 12, cornerHeight: 12, transform: nil)
            ctx.saveGState()
            ctx.addPath(p)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [cyan.alpha(0.45), emerald.alpha(0.16)],
                start: CGPoint(x: bRect.midX, y: bRect.maxY),
                end: CGPoint(x: bRect.midX, y: bRect.minY)
            )
            ctx.restoreGState()
        }

        // Bold sparkline curve points
        let pts: [CGPoint] = [
            CGPoint(x: chartRect.minX + 78, y: chartRect.minY + 116),
            CGPoint(x: chartRect.minX + 164, y: chartRect.minY + 168),
            CGPoint(x: chartRect.minX + 250, y: chartRect.minY + 148),
            CGPoint(x: chartRect.minX + 336, y: chartRect.minY + 238),
            CGPoint(x: chartRect.minX + 422, y: chartRect.minY + 216),
            CGPoint(x: chartRect.minX + 508, y: chartRect.minY + 314),
        ]

        // Area fill beneath sparkline
        let area = CGMutablePath()
        area.move(to: CGPoint(x: pts[0].x, y: chartRect.minY + 34))
        for pt in pts { area.addLine(to: pt) }
        area.addLine(to: CGPoint(x: pts[pts.count - 1].x, y: chartRect.minY + 34))
        area.closeSubpath()
        ctx.saveGState()
        ctx.addPath(area)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [lime.alpha(0.42), emerald.alpha(0.02)],
            start: CGPoint(x: chartRect.midX, y: chartRect.maxY),
            end: CGPoint(x: chartRect.midX, y: chartRect.minY + 34)
        )
        ctx.restoreGState()

        // Glowing line stroke
        let line = CGMutablePath()
        line.move(to: pts[0])
        for i in 1..<pts.count { line.addLine(to: pts[i]) }
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 18, color: lime.alpha(0.85).cg)
        ctx.addPath(line)
        ctx.setStrokeColor(lime.cg)
        ctx.setLineWidth(12)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Glowing node circles on sparkline
        for (i, pt) in pts.enumerated() {
            let r: CGFloat = (i == pts.count - 1) ? 18 : 10
            ctx.addEllipse(in: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
            ctx.setFillColor(RGB(0x0B131A).cg)
            ctx.fillPath()
            ctx.addEllipse(in: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
            ctx.setStrokeColor((i == pts.count - 1 ? lime : cyan).cg)
            ctx.setLineWidth(i == pts.count - 1 ? 6 : 4)
            ctx.strokePath()
        }
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(chartPath)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.16).cg)
        ctx.setLineWidth(2.5)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 8. B-Roll (Fanned Cinema Filmstrips)

    private static func drawAssetsMotif(_ ctx: CGContext, theme: CreatorTheme) {
        let indigo = RGB(theme.primary)
        let fuchsia = RGB(theme.secondary)
        let sky = RGB(theme.highlight)

        // Rear tilted strip
        ctx.saveGState()
        ctx.translateBy(x: 468, y: 422)
        ctx.rotate(by: -0.14)
        drawFilmstripCard(ctx, size: CGSize(width: 470, height: 274), colors: [fuchsia, indigo])
        ctx.restoreGState()

        // Front hero strip
        ctx.saveGState()
        ctx.translateBy(x: 540, y: 444)
        ctx.rotate(by: 0.06)
        drawFilmstripCard(ctx, size: CGSize(width: 486, height: 282), colors: [sky, indigo])
        ctx.restoreGState()
    }

    private static func drawFilmstripCard(_ ctx: CGContext, size: CGSize, colors: [RGB]) {
        let rect = CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height)
        let path = CGPath(roundedRect: rect, cornerWidth: 24, cornerHeight: 24, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 32, color: RGB(0x000000, alpha: 0.56).cg)
        ctx.addPath(path)
        ctx.setFillColor(RGB(0x131620).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x1E2331), RGB(0x11141C)],
            start: CGPoint(x: rect.midX, y: rect.maxY),
            end: CGPoint(x: rect.midX, y: rect.minY)
        )

        // Top & bottom sprocket perforations
        let holeW: CGFloat = 28
        let holeH: CGFloat = 20
        var hx = rect.minX + 26
        ctx.setFillColor(RGB(0x07080D).cg)
        while hx + holeW < rect.maxX - 18 {
            ctx.addPath(CGPath(roundedRect: CGRect(x: hx, y: rect.maxY - 34, width: holeW, height: holeH), cornerWidth: 5, cornerHeight: 5, transform: nil))
            ctx.addPath(CGPath(roundedRect: CGRect(x: hx, y: rect.minY + 14, width: holeW, height: holeH), cornerWidth: 5, cornerHeight: 5, transform: nil))
            hx += 52
        }
        ctx.fillPath()

        // Two glowing wide cinema frames inside filmstrip
        let fW = (rect.width - 66) / 2
        let fH = rect.height - 96
        let f1 = CGRect(x: rect.minX + 22, y: rect.minY + 48, width: fW, height: fH)
        let f2 = CGRect(x: f1.maxX + 22, y: rect.minY + 48, width: fW, height: fH)
        fillGlowingRoundedRect(ctx, rect: f1, radius: 14, colors: colors, glowColor: colors[0].alpha(0.35), glowBlur: 12)
        fillGlowingRoundedRect(ctx, rect: f2, radius: 14, colors: [colors[1], colors[0]], glowColor: colors[1].alpha(0.35), glowBlur: 12)

        // Minimal stylized horizon/play accent inside each frame
        ctx.addEllipse(in: CGRect(x: f1.midX - 24, y: f1.midY - 24, width: 48, height: 48))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.24).cg)
        ctx.fillPath()
        drawPlayTriangle(ctx, center: CGPoint(x: f2.midX + 2, y: f2.midY), radius: 28, color: RGB(0xFFFFFF, alpha: 0.90))
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.20).cg)
        ctx.setLineWidth(2.5)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - 9. Sound FX (Studio EQ Faders + Sonic Ripples)

    private static func drawMusicMotif(_ ctx: CGContext, theme: CreatorTheme) {
        let teal = RGB(theme.primary)
        let lime = RGB(theme.secondary)
        let cyan = RGB(theme.highlight)

        let center = CGPoint(x: 512, y: 432)

        // Concentric sonic ripple rings behind EQ panel
        for (i, r) in [250.0, 206.0, 162.0].enumerated() {
            let rad = CGFloat(r)
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: center.x - rad, y: center.y - rad, width: rad * 2, height: rad * 2))
            ctx.setStrokeColor((i % 2 == 0 ? teal : lime).alpha(0.22 - CGFloat(i) * 0.04).cg)
            ctx.setLineWidth(3.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Studio mixing console fader bank (4 columns)
        let colX: [CGFloat] = [312, 444, 576, 708]
        let knobPos: [CGFloat] = [0.68, 0.34, 0.84, 0.52]
        let trackBottom: CGFloat = 258
        let trackHeight: CGFloat = 344

        for (i, x) in colX.enumerated() {
            // Recessed groove
            let groove = CGRect(x: x - 14, y: trackBottom, width: 28, height: trackHeight)
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: groove, cornerWidth: 14, cornerHeight: 14, transform: nil))
            ctx.setFillColor(RGB(0x0A0E14).cg)
            ctx.fillPath()
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.12).cg)
            ctx.setLineWidth(2)
            ctx.strokePath()
            ctx.restoreGState()

            // Glowing LED active fill
            let fillH = trackHeight * knobPos[i]
            let colTop = (i % 2 == 0) ? lime : cyan
            fillGlowingRoundedRect(
                ctx,
                rect: CGRect(x: x - 10, y: trackBottom + 4, width: 20, height: fillH),
                radius: 10,
                colors: [colTop, teal],
                glowColor: colTop.alpha(0.55),
                glowBlur: 18
            )

            // Side mini LED level ticks
            for t in 0..<10 {
                let ty = trackBottom + 16 + CGFloat(t) * 32
                let lit = (ty <= trackBottom + fillH + 8)
                ctx.setFillColor((lit ? colTop : RGB(0x334155, alpha: 0.55)).cg)
                ctx.fill(CGRect(x: x + 28, y: ty, width: 14, height: 6))
                ctx.fill(CGRect(x: x - 42, y: ty, width: 14, height: 6))
            }

            // Tactile machined studio fader knob
            let ky = trackBottom + fillH
            let knob = CGRect(x: x - 34, y: ky - 22, width: 68, height: 44)
            let kPath = CGPath(roundedRect: knob, cornerWidth: 12, cornerHeight: 12, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x000000, alpha: 0.62).cg)
            ctx.addPath(kPath)
            ctx.setFillColor(RGB(0xE2E8F0).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(kPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xF8FAFC), RGB(0x94A3B8)],
                start: CGPoint(x: knob.midX, y: knob.maxY),
                end: CGPoint(x: knob.midX, y: knob.minY)
            )
            ctx.setFillColor(RGB(0x0F172A).cg)
            ctx.fill(CGRect(x: knob.minX + 12, y: knob.midY - 3, width: knob.width - 24, height: 6))
            ctx.restoreGState()
        }
    }

    // MARK: - 10. Reels & Shorts (Fanned 9:16 Vertical Cards)

    private static func drawSocialMotif(_ ctx: CGContext, theme: CreatorTheme) {
        let pink = RGB(theme.primary)
        let orange = RGB(theme.secondary)
        let purple = RGB(theme.highlight)

        // Left tilted 9:16 card
        ctx.saveGState()
        ctx.translateBy(x: 348, y: 422)
        ctx.rotate(by: 0.16)
        fillGlowingRoundedRect(ctx, rect: CGRect(x: -108, y: -182, width: 216, height: 364), radius: 28, colors: [purple, pink.blended(with: purple, amount: 0.4)], glowColor: purple.alpha(0.38), glowBlur: 24)
        ctx.addPath(CGPath(roundedRect: CGRect(x: -108, y: -182, width: 216, height: 364), cornerWidth: 28, cornerHeight: 28, transform: nil))
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.25).cg)
        ctx.setLineWidth(3)
        ctx.strokePath()
        ctx.restoreGState()

        // Right tilted 9:16 card
        ctx.saveGState()
        ctx.translateBy(x: 676, y: 422)
        ctx.rotate(by: -0.16)
        fillGlowingRoundedRect(ctx, rect: CGRect(x: -108, y: -182, width: 216, height: 364), radius: 28, colors: [orange, pink], glowColor: orange.alpha(0.38), glowBlur: 24)
        ctx.addPath(CGPath(roundedRect: CGRect(x: -108, y: -182, width: 216, height: 364), cornerWidth: 28, cornerHeight: 28, transform: nil))
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.25).cg)
        ctx.setLineWidth(3)
        ctx.strokePath()
        ctx.restoreGState()

        // Center hero vertical 9:16 reel frame
        let card = CGRect(x: 392, y: 236, width: 240, height: 400)
        let cardPath = CGPath(roundedRect: card, cornerWidth: 34, cornerHeight: 34, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -20), blur: 38, color: RGB(0x000000, alpha: 0.62).cg)
        ctx.addPath(cardPath)
        ctx.setFillColor(pink.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [orange, pink, purple],
            locations: [0.0, 0.50, 1.0],
            start: CGPoint(x: card.maxX, y: card.maxY),
            end: CGPoint(x: card.minX, y: card.minY)
        )
        // Soft glossy diagonal light sweep
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.36), RGB(0xFFFFFF, alpha: 0.0)],
            center: CGPoint(x: card.minX + 46, y: card.maxY - 68),
            radius: 170
        )

        // Centered frosted play disc
        let discR: CGFloat = 54
        ctx.addEllipse(in: CGRect(x: card.midX - discR, y: card.midY - discR + 12, width: discR * 2, height: discR * 2))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.26).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: card.midX - discR, y: card.midY - discR + 12, width: discR * 2, height: discR * 2))
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.72).cg)
        ctx.setLineWidth(3.5)
        ctx.strokePath()
        drawPlayTriangle(ctx, center: CGPoint(x: card.midX + 4, y: card.midY + 12), radius: 30, color: RGB(0xFFFFFF))

        // Vertical UI micro-dots on right edge (like / comment / share)
        for i in 0..<3 {
            let dy = card.minY + 108 + CGFloat(i) * 34
            ctx.addEllipse(in: CGRect(x: card.maxX - 38, y: dy, width: 16, height: 16))
            ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.80).cg)
            ctx.fillPath()
        }

        // Bottom caption bars + thin progress indicator
        ctx.addPath(CGPath(roundedRect: CGRect(x: card.minX + 24, y: card.minY + 46, width: 124, height: 12), cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.88).cg)
        ctx.fillPath()
        ctx.addPath(CGPath(roundedRect: CGRect(x: card.minX + 24, y: card.minY + 26, width: 82, height: 10), cornerWidth: 5, cornerHeight: 5, transform: nil))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.56).cg)
        ctx.fillPath()

        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.34).cg)
        ctx.fill(CGRect(x: card.minX + 20, y: card.maxY - 26, width: card.width - 40, height: 6))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.94).cg)
        ctx.fill(CGRect(x: card.minX + 20, y: card.maxY - 26, width: (card.width - 40) * 0.62, height: 6))
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.58).cg)
        ctx.setLineWidth(4)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - Custom Studio Cover (1200x720)

    private static func renderCreatorCover(left: CGImage, right: CGImage, center: CGImage) -> CGImage {
        let w = 1200
        let h = 720
        let wf = CGFloat(w)
        let hf = CGFloat(h)
        let ctx = makeRectContext(width: w, height: h)

        drawLinearGradient(
            ctx,
            colors: [RGB(0x181B26), RGB(0x0F111A), RGB(0x08090F)],
            locations: [0.0, 0.55, 1.0],
            start: CGPoint(x: 0, y: hf),
            end: CGPoint(x: wf, y: 0)
        )

        drawStudioGrid(ctx, rect: CGRect(x: 0, y: 0, width: wf, height: hf), step: 60, lineAlpha: 0.032)

        // Tri-color studio rim lighting glows
        drawRadialGradient(ctx, colors: [RGB(0xFF3B5C, alpha: 0.30), RGB(0xFF3B5C, alpha: 0.0)], center: CGPoint(x: 280, y: 340), radius: 420)
        drawRadialGradient(ctx, colors: [RGB(0xA855F7, alpha: 0.28), RGB(0xA855F7, alpha: 0.0)], center: CGPoint(x: 920, y: 340), radius: 420)
        drawRadialGradient(ctx, colors: [RGB(0xFF6B35, alpha: 0.24), RGB(0xFF2E93, alpha: 0.16), RGB(0x7C3AED, alpha: 0.0)], center: CGPoint(x: 600, y: 380), radius: 460)

        let placements: [(image: CGImage, x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
            (left, 315, 326, 396, 0.14),
            (right, 885, 326, 396, -0.14),
            (center, 600, 358, 462, 0.0),
        ]
        for p in placements {
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: p.y)
            ctx.rotate(by: p.angle)
            ctx.setShadow(offset: CGSize(width: 0, height: -24), blur: 44, color: RGB(0x000000, alpha: 0.48).cg)
            ctx.draw(p.image, in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
            ctx.restoreGState()
        }

        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: wf, height: hf), opacity: 0.036, seed: 11099)
        return ctx.makeImage()!
    }
}
