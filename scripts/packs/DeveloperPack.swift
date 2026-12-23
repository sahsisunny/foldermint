import AppKit
import CoreGraphics
import Foundation

enum DeveloperPack {
    private struct DevFolderTheme {
        let id: String
        let name: String
        let symbol: String
        let symbolSize: CGFloat
        let symbolWeight: NSFont.Weight
        let symbolOffsetY: CGFloat
        let primary: UInt32
        let secondary: UInt32
        let highlight: UInt32
        let midAccent: UInt32?
        let shellTint: UInt32
        let noiseSeed: UInt64
        let dotGlowSecondary: Bool

        init(
            id: String,
            name: String,
            symbol: String,
            symbolSize: CGFloat = 310,
            symbolWeight: NSFont.Weight = .semibold,
            symbolOffsetY: CGFloat = 0,
            primary: UInt32,
            secondary: UInt32,
            highlight: UInt32,
            midAccent: UInt32? = nil,
            shellTint: UInt32? = nil,
            noiseSeed: UInt64,
            dotGlowSecondary: Bool = false
        ) {
            self.id = id
            self.name = name
            self.symbol = symbol
            self.symbolSize = symbolSize
            self.symbolWeight = symbolWeight
            self.symbolOffsetY = symbolOffsetY
            self.primary = primary
            self.secondary = secondary
            self.highlight = highlight
            self.midAccent = midAccent
            self.shellTint = shellTint ?? primary
            self.noiseSeed = noiseSeed
            self.dotGlowSecondary = dotGlowSecondary
        }
    }

    private static let themes: [DevFolderTheme] = [
        DevFolderTheme(
            id: "dev-frontend",
            name: "Frontend",
            symbol: "curlybraces",
            symbolSize: 312,
            symbolWeight: .bold,
            primary: 0x38BDF8,
            secondary: 0x2563EB,
            highlight: 0xE0F2FE,
            midAccent: 0x0EA5E9,
            noiseSeed: 7001
        ),
        DevFolderTheme(
            id: "dev-backend",
            name: "Backend",
            symbol: "server.rack",
            symbolSize: 304,
            symbolWeight: .semibold,
            primary: 0x10B981,
            secondary: 0x047857,
            highlight: 0xD1FAE5,
            midAccent: 0x34D399,
            noiseSeed: 7002
        ),
        DevFolderTheme(
            id: "dev-api",
            name: "API",
            symbol: "network",
            symbolSize: 312,
            symbolWeight: .bold,
            primary: 0xA855F7,
            secondary: 0x6D28D9,
            highlight: 0xF3E8FF,
            midAccent: 0xC084FC,
            noiseSeed: 7003
        ),
        DevFolderTheme(
            id: "dev-database",
            name: "Database",
            symbol: "cylinder.split.1x2.fill",
            symbolSize: 294,
            symbolWeight: .medium,
            primary: 0xF59E0B,
            secondary: 0xB45309,
            highlight: 0xFEF3C7,
            midAccent: 0xFBBF24,
            noiseSeed: 7004
        ),
        DevFolderTheme(
            id: "dev-mobile",
            name: "Mobile",
            symbol: "iphone",
            symbolSize: 320,
            symbolWeight: .semibold,
            primary: 0x22D3EE,
            secondary: 0x2563EB,
            highlight: 0xCFFAFE,
            midAccent: 0x06B6D4,
            noiseSeed: 7005
        ),
        DevFolderTheme(
            id: "dev-cloud",
            name: "Cloud",
            symbol: "cloud.fill",
            symbolSize: 326,
            symbolWeight: .medium,
            symbolOffsetY: 4,
            primary: 0x0EA5E9,
            secondary: 0x0D9488,
            highlight: 0xE0F2FE,
            midAccent: 0x2DD4BF,
            noiseSeed: 7006
        ),
        DevFolderTheme(
            id: "dev-ai",
            name: "AI & ML",
            symbol: "cpu.fill",
            symbolSize: 312,
            symbolWeight: .medium,
            primary: 0xEC4899,
            secondary: 0x6366F1,
            highlight: 0xFCE7F3,
            midAccent: 0xA855F7,
            shellTint: 0x8B5CF6,
            noiseSeed: 7007,
            dotGlowSecondary: true
        ),
        DevFolderTheme(
            id: "dev-git",
            name: "Git Repos",
            symbol: "arrow.triangle.branch",
            symbolSize: 312,
            symbolWeight: .bold,
            primary: 0xFB7142,
            secondary: 0xDC2626,
            highlight: 0xFFEDD5,
            midAccent: 0xF97316,
            noiseSeed: 7008
        ),
        DevFolderTheme(
            id: "dev-testing",
            name: "Testing",
            symbol: "checkmark.shield.fill",
            symbolSize: 312,
            symbolWeight: .medium,
            primary: 0x4ADE80,
            secondary: 0x0F766E,
            highlight: 0xECFCCB,
            midAccent: 0x2DD4BF,
            shellTint: 0x22C55E,
            noiseSeed: 7009
        ),
        DevFolderTheme(
            id: "dev-security",
            name: "Security",
            symbol: "lock.shield.fill",
            symbolSize: 312,
            symbolWeight: .medium,
            primary: 0xF43F5E,
            secondary: 0xF59E0B,
            highlight: 0xFFE4E6,
            midAccent: 0xE11D48,
            shellTint: 0xE11D48,
            noiseSeed: 7010,
            dotGlowSecondary: true
        ),
    ]

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packDir = resourcesDir.appendingPathComponent("IconPacks/Developer")
        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for theme in themes {
            let image = renderDeveloperFolder(theme)
            let relPath = "IconPacks/Developer/\(theme.id).png"
            try savePNG(image, to: packDir.appendingPathComponent("\(theme.id).png"))

            let spec = IconSpec(
                id: theme.id,
                name: theme.name,
                category: "Developer",
                packID: "pack-developer",
                imagePath: relPath,
                isPaid: true
            )
            specs.append(spec)
            rendered.append((theme.id, image))
            byID[theme.id] = image
        }

        let coverImage = renderDeveloperCover(
            frontend: byID["dev-frontend"] ?? rendered[0].1,
            ai: byID["dev-ai"] ?? rendered[0].1,
            backend: byID["dev-backend"] ?? rendered[0].1
        )
        try savePNG(coverImage, to: coversDir.appendingPathComponent("developer-cover.png"))

        let pack = PackSpec(
            id: "pack-developer",
            name: "Developer",
            description: "Ten crisp workspace folders built for codebases, APIs, cloud infrastructure, mobile apps, and AI projects.",
            coverImagePath: "IconPacks/Covers/developer-cover.png",
            isPaid: true,
            sortOrder: 5
        )
        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - Folder Renderer

    private static func renderDeveloperFolder(_ theme: DevFolderTheme) -> CGImage {
        let ctx = makeContext(size: Int(S))
        let back = folderBackPath()
        let front = folderFrontPath()

        let primary = RGB(theme.primary)
        let secondary = RGB(theme.secondary)
        let highlight = RGB(theme.highlight)
        let shellTint = RGB(theme.shellTint)
        let mid = RGB(theme.midAccent ?? theme.primary)

        // 1. Grounded ambient shadow
        drawAmbientFolderShadow(ctx)

        // 2. Back shell — deep matte graphite with subtle syntax tint
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()

        let backTop = RGB(0x282E3A).blended(with: shellTint, amount: 0.08)
        let backMid = RGB(0x1B2029).blended(with: shellTint, amount: 0.05)
        let backBot = RGB(0x11151C).blended(with: shellTint, amount: 0.03)
        drawLinearGradient(
            ctx,
            colors: [backTop, backMid, backBot],
            locations: [0.0, 0.45, 1.0],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )

        // Subtle tab top catchlight sheen
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.09), RGB(0xFFFFFF, alpha: 0.0)],
            center: CGPoint(x: 240, y: tabTopY - 24),
            radius: 260
        )

        // Upward glow cast by the syntax lip onto the interior back shell
        drawRadialGradient(
            ctx,
            colors: [primary.alpha(0.32), secondary.alpha(0.08), primary.alpha(0.0)],
            center: CGPoint(x: 512, y: folderFrontTop + 14),
            radius: 420
        )

        addSubtleNoise(
            ctx,
            rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom),
            opacity: 0.04,
            seed: theme.noiseSeed
        )
        ctx.restoreGState()
        drawBackLipRim(ctx, path: back, alpha: 0.22)

        // 3. Peeking dark IDE editor card tucked behind front lip
        drawPeekingEditorCard(ctx, primary: primary, secondary: secondary)

        // 4. Front shell drop shadow
        drawFrontDropShadow(ctx, front: front)

        // 5. Front shell — sleek matte graphite/charcoal IDE panel
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        let frontTop = RGB(0x252B36).blended(with: shellTint, amount: 0.07)
        let frontMid = RGB(0x191D26).blended(with: shellTint, amount: 0.05)
        let frontBot = RGB(0x101319).blended(with: shellTint, amount: 0.03)
        drawLinearGradient(
            ctx,
            colors: [frontTop, frontMid, frontBot],
            locations: [0.0, 0.52, 1.0],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )

        // Subtle diagonal machined-anodized sheen across upper half
        drawLinearGradient(
            ctx,
            colors: [RGB(0xFFFFFF, alpha: 0.055), RGB(0xFFFFFF, alpha: 0.0)],
            start: CGPoint(x: folderLeft + 40, y: folderFrontTop),
            end: CGPoint(x: folderRight - 140, y: folderBottom + 220)
        )

        // Fine anodized surface grain
        addSubtleNoise(
            ctx,
            rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom),
            opacity: 0.045,
            seed: theme.noiseSeed &+ 101
        )

        // Hairline blueprint grid + syntax-illuminated dot matrix on front face
        let emblemCenter = CGPoint(x: 512, y: 396 + theme.symbolOffsetY)
        drawIdeGridAndDotMatrix(
            ctx,
            primary: primary,
            secondary: secondary,
            center: emblemCenter,
            useDualGlow: theme.dotGlowSecondary
        )

        // Soft radial color bloom behind the bright emblem
        if theme.dotGlowSecondary {
            drawRadialGradient(
                ctx,
                colors: [primary.alpha(0.30), primary.alpha(0.09), primary.alpha(0.0)],
                center: CGPoint(x: emblemCenter.x - 68, y: emblemCenter.y + 42),
                radius: 300
            )
            drawRadialGradient(
                ctx,
                colors: [secondary.alpha(0.28), secondary.alpha(0.08), secondary.alpha(0.0)],
                center: CGPoint(x: emblemCenter.x + 74, y: emblemCenter.y - 36),
                radius: 300
            )
        } else {
            drawRadialGradient(
                ctx,
                colors: [primary.alpha(0.30), secondary.alpha(0.11), primary.alpha(0.0)],
                center: emblemCenter,
                radius: 325
            )
        }
        drawRadialGradient(
            ctx,
            colors: [highlight.alpha(0.18), primary.alpha(0.16), primary.alpha(0.0)],
            center: emblemCenter,
            radius: 170
        )

        // Downward ambient bleed beneath the glowing top lip accent bar
        drawLinearGradient(
            ctx,
            colors: [primary.alpha(0.28), primary.alpha(0.08), primary.alpha(0.0)],
            locations: [0.0, 0.38, 1.0],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderFrontTop - 88)
        )

        // Glowing syntax-colored top lip accent bar
        let lipRect = CGRect(x: folderLeft, y: folderFrontTop - 10, width: folderRight - folderLeft, height: 10)
        ctx.saveGState()
        ctx.clip(to: lipRect)
        drawLinearGradient(
            ctx,
            colors: [
                secondary.alpha(0.95),
                primary,
                highlight.blended(with: primary, amount: 0.35),
                mid,
                secondary.alpha(0.95),
            ],
            locations: [0.0, 0.24, 0.50, 0.76, 1.0],
            start: CGPoint(x: folderLeft, y: folderFrontTop - 5),
            end: CGPoint(x: folderRight, y: folderFrontTop - 5)
        )
        ctx.restoreGState()

        // Crisp luminous top edge filament inside the lip bar
        let filamentRect = CGRect(x: folderLeft, y: folderFrontTop - 3, width: folderRight - folderLeft, height: 3)
        ctx.saveGState()
        ctx.clip(to: filamentRect)
        drawLinearGradient(
            ctx,
            colors: [
                RGB(0xFFFFFF, alpha: 0.16),
                RGB(0xFFFFFF, alpha: 0.68),
                RGB(0xFFFFFF, alpha: 0.16),
            ],
            locations: [0.0, 0.5, 1.0],
            start: CGPoint(x: folderLeft, y: folderFrontTop - 1.5),
            end: CGPoint(x: folderRight, y: folderFrontTop - 1.5)
        )
        ctx.restoreGState()

        // Subtle macOS IDE window bar chrome (traffic light dots + header rule + status pill)
        drawWindowChromeHeader(ctx, primary: primary, secondary: secondary)

        // Subtle inner corner bezel highlight and bottom depth shadow
        ctx.saveGState()
        let innerBezel = folderFrontPath(topY: folderFrontTop - 2, insetX: 2, insetBottom: 2, cornerRadius: 56)
        ctx.addPath(innerBezel)
        ctx.setStrokeColor(primary.alpha(0.11).cg)
        ctx.setLineWidth(1.5)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.restoreGState()

        // Clean outer lip rim & subtle bottom darkening
        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.14, borderAlpha: 0.15)

        // 6. Crisp glowing vector/SF Symbol emblem
        drawGlowingGradientSymbol(
            ctx,
            name: theme.symbol,
            center: emblemCenter,
            size: theme.symbolSize,
            weight: theme.symbolWeight,
            gradientColors: [highlight, primary, mid, secondary],
            glowColor: primary,
            secondaryGlowColor: secondary
        )

        return ctx.makeImage()!
    }

    // MARK: - Developer Sub-Layers

    private static func drawPeekingEditorCard(_ ctx: CGContext, primary: RGB, secondary: RGB) {
        let cardRect = CGRect(x: 120, y: 568, width: 784, height: 180)
        let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 26, cornerHeight: 26, transform: nil)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 6), blur: 18, color: RGB(0x000000, alpha: 0.36).cg)
        ctx.addPath(cardPath)
        ctx.setFillColor(RGB(0x1E232E).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x2B3140), RGB(0x191D26)],
            start: CGPoint(x: cardRect.midX, y: cardRect.maxY),
            end: CGPoint(x: cardRect.midX, y: cardRect.minY)
        )

        // Subtle glowing top rim along peeking editor sheet
        let stripRect = CGRect(x: cardRect.minX, y: cardRect.maxY - 4, width: cardRect.width, height: 4)
        ctx.saveGState()
        ctx.clip(to: stripRect)
        drawLinearGradient(
            ctx,
            colors: [secondary.alpha(0.35), primary.alpha(0.68), secondary.alpha(0.35)],
            locations: [0.0, 0.5, 1.0],
            start: CGPoint(x: cardRect.minX, y: cardRect.maxY - 2),
            end: CGPoint(x: cardRect.maxX, y: cardRect.maxY - 2)
        )
        ctx.restoreGState()

        // Minimal IDE tab chips peeking neatly above the front lip
        let activeTab = CGRect(x: 162, y: 724, width: 132, height: 12)
        ctx.addPath(CGPath(roundedRect: activeTab, cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.setFillColor(primary.alpha(0.72).cg)
        ctx.fillPath()

        let inactiveTab1 = CGRect(x: 312, y: 725, width: 88, height: 10)
        ctx.addPath(CGPath(roundedRect: inactiveTab1, cornerWidth: 5, cornerHeight: 5, transform: nil))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.16).cg)
        ctx.fillPath()

        let inactiveTab2 = CGRect(x: 416, y: 725, width: 68, height: 10)
        ctx.addPath(CGPath(roundedRect: inactiveTab2, cornerWidth: 5, cornerHeight: 5, transform: nil))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.10).cg)
        ctx.fillPath()

        ctx.restoreGState()
    }

    private static func drawIdeGridAndDotMatrix(
        _ ctx: CGContext,
        primary: RGB,
        secondary: RGB,
        center: CGPoint,
        useDualGlow: Bool
    ) {
        let minX: CGFloat = folderLeft + 26
        let maxX: CGFloat = folderRight - 26
        let minY: CGFloat = folderBottom + 24
        let maxY: CGFloat = 632
        let step: CGFloat = 48

        // Hairline grid lines
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.032).cg)
        ctx.setLineWidth(1.0)

        var x: CGFloat = 512 - step * 8
        while x <= maxX {
            if x >= minX {
                ctx.move(to: CGPoint(x: x, y: minY))
                ctx.addLine(to: CGPoint(x: x, y: maxY))
            }
            x += step
        }

        var y: CGFloat = center.y - step * 5
        while y <= maxY {
            if y >= minY {
                ctx.move(to: CGPoint(x: minX, y: y))
                ctx.addLine(to: CGPoint(x: maxX, y: y))
            }
            y += step
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Intersection dot matrix softly tinted near the central radial bloom
        ctx.saveGState()
        y = center.y - step * 5
        while y <= maxY {
            if y >= minY {
                x = 512 - step * 8
                while x <= maxX {
                    if x >= minX {
                        let dx = x - center.x
                        let dy = y - center.y
                        let dist = sqrt(dx * dx + dy * dy)
                        let prox = max(0.0, min(1.0, 1.0 - dist / 390.0))
                        let tintSource = (useDualGlow && dx > 20) ? secondary : primary
                        let dotColor = RGB(0xFFFFFF).blended(with: tintSource, amount: 0.25 + prox * 0.70)
                        let alpha = 0.045 + prox * 0.20
                        let radius: CGFloat = 1.6 + prox * 0.9
                        ctx.addEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
                        ctx.setFillColor(dotColor.alpha(alpha).cg)
                        ctx.fillPath()
                    }
                    x += step
                }
            }
            y += step
        }
        ctx.restoreGState()
    }

    private static func drawWindowChromeHeader(_ ctx: CGContext, primary: RGB, secondary: RGB) {
        let dotY: CGFloat = 668
        let dotRadius: CGFloat = 9.5
        let dots: [(x: CGFloat, color: UInt32)] = [
            (148, 0xFF5F57),
            (182, 0xFEBC2E),
            (216, 0x28C840),
        ]

        for dot in dots {
            let rect = CGRect(x: dot.x - dotRadius, y: dotY - dotRadius, width: dotRadius * 2, height: dotRadius * 2)
            let base = RGB(dot.color)
            ctx.saveGState()
            ctx.addEllipse(in: rect)
            ctx.setFillColor(base.alpha(0.92).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Crisp micro inner specular sheen
            ctx.saveGState()
            ctx.addEllipse(in: rect)
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF, alpha: 0.42), RGB(0xFFFFFF, alpha: 0.0)],
                center: CGPoint(x: dot.x - 3.0, y: dotY + 3.5),
                radius: dotRadius * 1.15
            )
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addEllipse(in: rect)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.30).cg)
            ctx.setLineWidth(1.2)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Minimal right-aligned status indicator pill + tiny glowing syntax LED
        let pillRect = CGRect(x: 804, y: dotY - 4.5, width: 52, height: 9)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: pillRect, cornerWidth: 4.5, cornerHeight: 4.5, transform: nil))
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.13).cg)
        ctx.fillPath()

        let ledCenter = CGPoint(x: 874, y: dotY)
        drawRadialGradient(
            ctx,
            colors: [primary.alpha(0.55), primary.alpha(0.0)],
            center: ledCenter,
            radius: 14
        )
        let ledRect = CGRect(x: ledCenter.x - 5, y: ledCenter.y - 5, width: 10, height: 10)
        ctx.addEllipse(in: ledRect)
        ctx.setFillColor(primary.alpha(0.95).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Hairline header rule fading softly at both edges
        let dividerRect = CGRect(x: folderLeft + 28, y: 633.5, width: (folderRight - folderLeft) - 56, height: 1.5)
        ctx.saveGState()
        ctx.clip(to: dividerRect)
        drawLinearGradient(
            ctx,
            colors: [
                RGB(0xFFFFFF, alpha: 0.0),
                RGB(0xFFFFFF, alpha: 0.075),
                primary.alpha(0.18),
                secondary.alpha(0.10),
                RGB(0xFFFFFF, alpha: 0.0),
            ],
            locations: [0.0, 0.16, 0.48, 0.80, 1.0],
            start: CGPoint(x: dividerRect.minX, y: dividerRect.midY),
            end: CGPoint(x: dividerRect.maxX, y: dividerRect.midY)
        )
        ctx.restoreGState()
    }

    private static func drawGlowingGradientSymbol(
        _ ctx: CGContext,
        name: String,
        center: CGPoint,
        size: CGFloat,
        weight: NSFont.Weight,
        gradientColors: [RGB],
        glowColor: RGB,
        secondaryGlowColor: RGB
    ) {
        let cfg = NSImage.SymbolConfiguration(pointSize: size, weight: weight)
        guard let sym = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(cfg) else {
            print("WARNING: missing SF Symbol '\(name)'")
            return
        }

        let repSize = sym.size
        let maxDim = max(repSize.width, repSize.height)
        let scale = maxDim > 0 ? size / maxDim : 1.0
        let w = repSize.width * scale
        let h = repSize.height * scale
        let drawRect = CGRect(x: center.x - w / 2, y: center.y - h / 2, width: w, height: h)

        // Render clean white alpha mask (matching ArtCore orientation)
        let maskImg = NSImage(size: NSSize(width: w, height: h))
        maskImg.lockFocus()
        let nsRect = NSRect(origin: .zero, size: NSSize(width: w, height: h))
        sym.draw(in: nsRect, from: .zero, operation: .sourceOver, fraction: 1.0)
        NSColor.white.set()
        nsRect.fill(using: .sourceAtop)
        maskImg.unlockFocus()
        var proposed = CGRect(origin: .zero, size: CGSize(width: w, height: h))
        guard let maskCG = maskImg.cgImage(forProposedRect: &proposed, context: nil, hints: nil) else {
            return
        }

        // Build crisp 2x oversampled gradient-filled symbol image
        let pxW = max(1, Int(ceil(w * 2.0)))
        let pxH = max(1, Int(ceil(h * 2.0)))
        let gCtx = makeRectContext(width: pxW, height: pxH)
        let fullRect = CGRect(x: 0, y: 0, width: CGFloat(pxW), height: CGFloat(pxH))
        gCtx.draw(maskCG, in: fullRect)
        gCtx.setBlendMode(.sourceIn)
        let locs: [CGFloat]? = gradientColors.count == 4 ? [0.0, 0.30, 0.66, 1.0] : nil
        drawLinearGradient(
            gCtx,
            colors: gradientColors,
            locations: locs,
            start: CGPoint(x: 0, y: CGFloat(pxH)),
            end: CGPoint(x: CGFloat(pxW), y: 0)
        )
        guard let gradCG = gCtx.makeImage() else { return }

        // Deep grounding shadow
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 28, color: RGB(0x000000, alpha: 0.56).cg)
        ctx.draw(gradCG, in: drawRect)
        ctx.restoreGState()

        // Outer neon-syntax halo glow
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 0), blur: 26, color: glowColor.alpha(0.46).cg)
        ctx.draw(gradCG, in: drawRect)
        ctx.restoreGState()

        // Crisp subtle top edge lift with secondary tint shadow
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: secondaryGlowColor.alpha(0.32).cg)
        ctx.draw(gradCG, in: drawRect)
        ctx.restoreGState()
    }

    // MARK: - Custom IDE Slate Cover Renderer (1200x720)

    private static func renderDeveloperCover(frontend: CGImage, ai: CGImage, backend: CGImage) -> CGImage {
        let w = 1200
        let h = 720
        let wf = CGFloat(w)
        let hf = CGFloat(h)
        let ctx = makeRectContext(width: w, height: h)

        // Sleek dark IDE slate gradient backdrop
        drawLinearGradient(
            ctx,
            colors: [RGB(0x161B26), RGB(0x0F131B), RGB(0x090C11)],
            locations: [0.0, 0.55, 1.0],
            start: CGPoint(x: 0, y: hf),
            end: CGPoint(x: wf, y: 0)
        )

        // Matching subtle hairline grid & dot matrix
        ctx.saveGState()
        let step: CGFloat = 52
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.028).cg)
        ctx.setLineWidth(1.0)
        var gx: CGFloat = 24
        while gx < wf {
            ctx.move(to: CGPoint(x: gx, y: 0))
            ctx.addLine(to: CGPoint(x: gx, y: hf))
            gx += step
        }
        var gy: CGFloat = 24
        while gy < hf {
            ctx.move(to: CGPoint(x: 0, y: gy))
            ctx.addLine(to: CGPoint(x: wf, y: gy))
            gy += step
        }
        ctx.strokePath()

        gy = 24
        while gy < hf {
            gx = 24
            while gx < wf {
                let r: CGFloat = 1.6
                ctx.addEllipse(in: CGRect(x: gx - r, y: gy - r, width: r * 2, height: r * 2))
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.065).cg)
                ctx.fillPath()
                gx += step
            }
            gy += step
        }
        ctx.restoreGState()

        // Tri-color ambient syntax glow behind fanned hero folders
        drawRadialGradient(
            ctx,
            colors: [RGB(0x38BDF8, alpha: 0.28), RGB(0x38BDF8, alpha: 0.0)],
            center: CGPoint(x: 300, y: 340),
            radius: 410
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0x10B981, alpha: 0.24), RGB(0x10B981, alpha: 0.0)],
            center: CGPoint(x: 900, y: 340),
            radius: 410
        )
        drawRadialGradient(
            ctx,
            colors: [RGB(0xEC4899, alpha: 0.26), RGB(0x6366F1, alpha: 0.14), RGB(0x6366F1, alpha: 0.0)],
            center: CGPoint(x: 600, y: 390),
            radius: 470
        )

        // Subtle vignette framing
        drawRadialGradient(
            ctx,
            colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.36)],
            center: CGPoint(x: wf * 0.5, y: hf * 0.5),
            radius: wf * 0.68
        )

        // Fanned folders: dev-frontend (left), dev-backend (right), dev-ai (center hero)
        let placements: [(image: CGImage, x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
            (frontend, 315, 325, 396, 0.14),
            (backend, 885, 325, 396, -0.14),
            (ai, 600, 358, 464, 0.0),
        ]
        for p in placements {
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: p.y)
            ctx.rotate(by: p.angle)
            ctx.setShadow(offset: CGSize(width: 0, height: -24), blur: 44, color: RGB(0x000000, alpha: 0.44).cg)
            ctx.draw(p.image, in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
            ctx.restoreGState()
        }

        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: wf, height: hf), opacity: 0.035, seed: 7077)
        return ctx.makeImage()!
    }
}
