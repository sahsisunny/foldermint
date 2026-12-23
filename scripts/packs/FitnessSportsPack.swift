import AppKit
import CoreGraphics
import Foundation

enum FitnessSportsPack {
    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packID = "pack-fitness-sports"
        let category = "Fitness & Sports"
        let packDir = resourcesDir.appendingPathComponent("IconPacks/FitnessSports")
        try ensureDir(packDir)
        try ensureDir(coversDir)

        let specs: [(id: String, name: String, draw: () -> CGImage)] = [
            ("fit-gym", "Strength", renderGym),
            ("fit-running", "Running", renderRunning),
            ("fit-cricket", "Cricket", renderCricket),
            ("fit-football", "Football", renderFootball),
            ("fit-yoga", "Yoga", renderYoga),
            ("fit-cycling", "Cycling", renderCycling),
            ("fit-swim", "Swimming", renderSwim),
            ("fit-tennis", "Tennis", renderTennis),
            ("fit-basketball", "Hoops", renderBasketball),
            ("fit-stats", "PRs & Logs", renderStats),
        ]

        var icons: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var byID: [String: CGImage] = [:]

        for spec in specs {
            let image = spec.draw()
            let relPath = "IconPacks/FitnessSports/\(spec.id).png"
            try savePNG(image, to: resourcesDir.appendingPathComponent(relPath))
            icons.append(
                IconSpec(
                    id: spec.id,
                    name: spec.name,
                    category: category,
                    packID: packID,
                    imagePath: relPath,
                    isPaid: true
                )
            )
            rendered.append((spec.id, image))
            byID[spec.id] = image
        }

        let coverImages = [
            byID["fit-gym"]!,
            byID["fit-tennis"]!,
            byID["fit-basketball"]!,
        ]
        let cover = renderCover(
            bgTop: 0x0F1F2E,
            bgBottom: 0x071019,
            accentGlow: 0xA3E635,
            images: coverImages
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("fitness-sports-cover.png"))

        let pack = PackSpec(
            id: packID,
            name: "Fitness & Sports",
            description: "Ten energetic folders for workouts, running, cricket, football, yoga, cycling, and match highlights.",
            coverImagePath: "IconPacks/Covers/fitness-sports-cover.png",
            isPaid: true,
            sortOrder: 27
        )
        return PackOutput(pack: pack, icons: icons, rendered: rendered)
    }

    // MARK: - Shared Shell

    private static let frontCenterY: CGFloat = (folderFrontTop + folderBottom) * 0.5 - 6

    private static func drawShell(
        backTop: UInt32,
        backBottom: UInt32,
        frontTop: UInt32,
        frontMid: UInt32? = nil,
        frontBottom: UInt32,
        sheetTint: RGB? = RGB(0xF8FAFC),
        sheetBorder: RGB? = nil,
        isLight: Bool = false,
        noiseOpacity: CGFloat = 0.04,
        noiseSeed: UInt64 = 2701,
        backDetail: ((CGContext) -> Void)? = nil,
        sheetDetail: ((CGContext, CGRect) -> Void)? = nil,
        frontArtwork: (CGContext, CGPath, CGRect) -> Void
    ) -> CGImage {
        let ctx = makeContext(size: Int(S))
        let back = folderBackPath()
        let front = folderFrontPath()
        let backBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom)
        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        drawAmbientFolderShadow(ctx)

        // Back flap
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(backTop), RGB(backBottom)],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        if let backDetail {
            backDetail(ctx)
        }
        addSubtleNoise(ctx, rect: backBounds, opacity: noiseOpacity * 0.9, seed: noiseSeed)
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: isLight ? 0.45 : 0.24)
        if isLight {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Peeking sheet inside pocket
        if let sheetTint {
            let sheetRect = CGRect(x: folderLeft + 46, y: folderFrontTop - 68, width: (folderRight - folderLeft) - 92, height: 118)
            drawPaperSheet(ctx, rect: sheetRect, tint: sheetTint, corner: 26)
            if let sheetBorder {
                let insetPath = CGPath(roundedRect: sheetRect.insetBy(dx: 8, dy: 8), cornerWidth: 18, cornerHeight: 18, transform: nil)
                ctx.saveGState()
                ctx.addPath(insetPath)
                ctx.setStrokeColor(sheetBorder.cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()
            }
            if let sheetDetail {
                let sheetClip = CGPath(roundedRect: sheetRect, cornerWidth: 26, cornerHeight: 26, transform: nil)
                ctx.saveGState()
                ctx.addPath(sheetClip)
                ctx.clip()
                sheetDetail(ctx, sheetRect)
                ctx.restoreGState()
            }
        }

        drawFrontDropShadow(ctx, front: front)

        // Front panel
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        let colors: [RGB] = frontMid.map { [RGB(frontTop), RGB($0), RGB(frontBottom)] } ?? [RGB(frontTop), RGB(frontBottom)]
        drawLinearGradient(
            ctx,
            colors: colors,
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )

        frontArtwork(ctx, front, frontBounds)

        addSubtleNoise(ctx, rect: frontBounds, opacity: noiseOpacity, seed: noiseSeed &+ 41)
        ctx.restoreGState()

        drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: isLight ? 0.56 : 0.34, borderAlpha: isLight ? 0.22 : 0.14)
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

    // MARK: - Helpers

    private static func fillCircle(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: RGB) {
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func polygonPath(center: CGPoint, radius: CGFloat, sides: Int, rotation: CGFloat = .pi / 2) -> CGPath {
        let p = CGMutablePath()
        for i in 0..<sides {
            let a = rotation + CGFloat(i) * (2 * .pi / CGFloat(sides))
            let pt = CGPoint(x: center.x + cos(a) * radius, y: center.y + sin(a) * radius)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    // MARK: - 1. Strength (Matte Charcoal + Electric Lime + Dumbbell)

    private static func renderGym() -> CGImage {
        drawShell(
            backTop: 0x262B33,
            backBottom: 0x15181E,
            frontTop: 0x2F353F,
            frontMid: 0x1E232A,
            frontBottom: 0x12151A,
            sheetTint: RGB(0xA3E635),
            sheetBorder: RGB(0x16191F, alpha: 0.35),
            noiseOpacity: 0.045,
            noiseSeed: 2711,
            backDetail: { ctx in
                drawCarbonWeave(ctx, rect: CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom), cellSize: 16, opacity: 0.16)
            },
            sheetDetail: { ctx, rect in
                drawLinearGradient(ctx, colors: [RGB(0xD9F99D), RGB(0xA3E635), RGB(0x65A30D)], start: CGPoint(x: rect.minX, y: rect.maxY), end: CGPoint(x: rect.maxX, y: rect.minY))
                // Crisp subtle notch stripes on card
                ctx.setFillColor(RGB(0x111827, alpha: 0.22).cg)
                for i in 0..<5 {
                    let x = rect.maxX - 180 + CGFloat(i) * 28
                    ctx.move(to: CGPoint(x: x, y: rect.minY))
                    ctx.addLine(to: CGPoint(x: x + 14, y: rect.minY))
                    ctx.addLine(to: CGPoint(x: x + 46, y: rect.maxY))
                    ctx.addLine(to: CGPoint(x: x + 32, y: rect.maxY))
                    ctx.closePath()
                }
                ctx.fillPath()
            }
        ) { ctx, _, bounds in
            // Subtle matte carbon weave texture
            drawCarbonWeave(ctx, rect: bounds, cellSize: 18, opacity: 0.10)

            // Dramatic lime energy corner glow
            drawRadialGradient(
                ctx,
                colors: [RGB(0xA3E635, alpha: 0.22), RGB(0xA3E635, alpha: 0.0)],
                center: CGPoint(x: 512, y: frontCenterY),
                radius: 310
            )

            // Crisp diagonal lime speed bars in bottom-right & top-left corners
            ctx.saveGState()
            let limeSlash = CGMutablePath()
            limeSlash.move(to: CGPoint(x: folderLeft, y: folderBottom + 110))
            limeSlash.addLine(to: CGPoint(x: folderLeft + 210, y: folderBottom))
            limeSlash.addLine(to: CGPoint(x: folderLeft + 150, y: folderBottom))
            limeSlash.addLine(to: CGPoint(x: folderLeft, y: folderBottom + 78))
            limeSlash.closeSubpath()
            ctx.addPath(limeSlash)
            ctx.setFillColor(RGB(0xA3E635, alpha: 0.85).cg)
            ctx.fillPath()

            let limeSlash2 = CGMutablePath()
            limeSlash2.move(to: CGPoint(x: folderLeft, y: folderBottom + 148))
            limeSlash2.addLine(to: CGPoint(x: folderLeft + 278, y: folderBottom))
            limeSlash2.addLine(to: CGPoint(x: folderLeft + 258, y: folderBottom))
            limeSlash2.addLine(to: CGPoint(x: folderLeft, y: folderBottom + 136))
            limeSlash2.closeSubpath()
            ctx.addPath(limeSlash2)
            ctx.setFillColor(RGB(0xBEF264, alpha: 0.35).cg)
            ctx.fillPath()

            // Slim electric lime accent rule under top rim
            ctx.setFillColor(RGB(0xA3E635, alpha: 0.90).cg)
            ctx.fill(CGRect(x: folderLeft + 62, y: folderFrontTop - 28, width: 128, height: 6))
            ctx.restoreGState()

            // Outer chamfered matte plate ring framing subtle depth
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: bounds.insetBy(dx: 34, dy: 34), cornerWidth: 38, cornerHeight: 38, transform: nil))
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.06).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Hero angled dumbbell
            ctx.saveGState()
            ctx.translateBy(x: 512, y: frontCenterY + 6)
            ctx.rotate(by: 0.24) // ~14 degrees energetic tilt

            // Drop shadow layer matching plate geometry
            let plateDefs: [(x: CGFloat, w: CGFloat, h: CGFloat, isInner: Bool)] = [
                (-162, 46, 232, true),
                (116, 46, 232, true),
                (-212, 42, 168, false),
                (170, 42, 168, false),
            ]
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 30, color: RGB(0x000000, alpha: 0.58).cg)
            let shadowBar = CGPath(roundedRect: CGRect(x: -234, y: -18, width: 468, height: 36), cornerWidth: 10, cornerHeight: 10, transform: nil)
            ctx.addPath(shadowBar)
            ctx.setFillColor(RGB(0x0B0D11).cg)
            ctx.fillPath()
            for plate in plateDefs {
                ctx.addPath(CGPath(roundedRect: CGRect(x: plate.x, y: -plate.h / 2, width: plate.w, height: plate.h), cornerWidth: 15, cornerHeight: 15, transform: nil))
                ctx.fillPath()
            }
            ctx.restoreGState()

            // Steel grip handle
            let barRect = CGRect(x: -130, y: -20, width: 260, height: 40)
            let barPath = CGPath(roundedRect: barRect, cornerWidth: 8, cornerHeight: 8, transform: nil)
            ctx.saveGState()
            ctx.addPath(barPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xE2E8F0), RGB(0x94A3B8), RGB(0x475569), RGB(0x1E293B)],
                locations: [0.0, 0.30, 0.68, 1.0],
                start: CGPoint(x: 0, y: 20),
                end: CGPoint(x: 0, y: -20)
            )
            // Knurling crosshatch on center grip
            ctx.setStrokeColor(RGB(0x0F172A, alpha: 0.34).cg)
            ctx.setLineWidth(2.0)
            var kx: CGFloat = -94
            while kx <= 94 {
                ctx.move(to: CGPoint(x: kx, y: -22))
                ctx.addLine(to: CGPoint(x: kx + 18, y: 22))
                ctx.move(to: CGPoint(x: kx + 18, y: -22))
                ctx.addLine(to: CGPoint(x: kx, y: 22))
                kx += 14
            }
            ctx.strokePath()
            // Electric lime collar rings near ends
            ctx.setFillColor(RGB(0xA3E635).cg)
            ctx.fill(CGRect(x: -116, y: -20, width: 10, height: 40))
            ctx.fill(CGRect(x: 106, y: -20, width: 10, height: 40))
            ctx.restoreGState()

            // End stub caps extending outside plates
            for side in [-1.0, 1.0] as [CGFloat] {
                let capRect = CGRect(x: side < 0 ? -236 : 210, y: -18, width: 26, height: 36)
                let capPath = CGPath(roundedRect: capRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
                ctx.saveGState()
                ctx.addPath(capPath)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0xCBD5E1), RGB(0x64748B), RGB(0x1E293B)],
                    start: CGPoint(x: 0, y: 18),
                    end: CGPoint(x: 0, y: -18)
                )
                ctx.restoreGState()
            }

            // Inner + outer weight plates with crisp lime accent bands
            for plate in plateDefs {
                let pr = CGRect(x: plate.x, y: -plate.h / 2, width: plate.w, height: plate.h)
                let pp = CGPath(roundedRect: pr, cornerWidth: 15, cornerHeight: 15, transform: nil)
                ctx.saveGState()
                ctx.addPath(pp)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x475569), RGB(0x272E38), RGB(0x11151B)],
                    locations: [0.0, 0.45, 1.0],
                    start: CGPoint(x: plate.x, y: pr.maxY),
                    end: CGPoint(x: plate.x, y: pr.minY)
                )
                // Glossy top bevel edge
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.16).cg)
                ctx.fill(CGRect(x: pr.minX, y: pr.maxY - 18, width: pr.width, height: 18))
                // Electric lime accent stripe along outer face
                let stripeW: CGFloat = plate.isInner ? 9 : 8
                let stripeX = plate.x < 0 ? pr.minX + 10 : pr.maxX - 10 - stripeW
                ctx.setFillColor(RGB(0xA3E635).cg)
                ctx.fill(CGRect(x: stripeX, y: pr.minY + 26, width: stripeW, height: pr.height - 52))
                ctx.restoreGState()

                ctx.saveGState()
                ctx.addPath(pp)
                ctx.setStrokeColor(RGB(0x000000, alpha: 0.45).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()
            }

            ctx.restoreGState()
        }
    }

    // MARK: - 2. Running (Sunrise Coral/Orange + Diagonal Track Lanes)

    private static func renderRunning() -> CGImage {
        drawShell(
            backTop: 0xD94B2B,
            backBottom: 0x8F2414,
            frontTop: 0xFF7E5F,
            frontMid: 0xF95D3A,
            frontBottom: 0xC83A1E,
            sheetTint: RGB(0xFFF6ED),
            sheetBorder: RGB(0xEA580C, alpha: 0.28),
            noiseOpacity: 0.045,
            noiseSeed: 2722,
            sheetDetail: { ctx, rect in
                // Race bib corner strips
                ctx.setFillColor(RGB(0xF97316, alpha: 0.72).cg)
                ctx.fill(CGRect(x: rect.minX + 42, y: rect.minY + 52, width: 120, height: 10))
                ctx.setFillColor(RGB(0x1E293B, alpha: 0.25).cg)
                ctx.fill(CGRect(x: rect.maxX - 130, y: rect.minY + 52, width: 88, height: 10))
            }
        ) { ctx, _, bounds in
            // Warm sunrise glow at upper-right horizon
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFDE047, alpha: 0.42), RGB(0xFB923C, alpha: 0.16), RGB(0xFB923C, alpha: 0.0)],
                center: CGPoint(x: folderRight - 140, y: folderFrontTop - 70),
                radius: 420
            )

            // Subtle lower track rubber grit band darkening
            drawLinearGradient(
                ctx,
                colors: [RGB(0x7C1D0E, alpha: 0.0), RGB(0x7C1D0E, alpha: 0.30)],
                start: CGPoint(x: 512, y: folderBottom + 230),
                end: CGPoint(x: 512, y: folderBottom)
            )

            // Sweeping diagonal running track lane stripes from bottom-left to upper-right
            ctx.saveGState()
            ctx.setLineCap(.round)

            struct LaneCurve {
                let start: CGPoint
                let ctrl1: CGPoint
                let ctrl2: CGPoint
                let end: CGPoint
                let width: CGFloat
                let alpha: CGFloat
            }

            let lanes: [LaneCurve] = [
                LaneCurve(start: CGPoint(x: 40, y: 125), ctrl1: CGPoint(x: 340, y: 195), ctrl2: CGPoint(x: 590, y: 420), end: CGPoint(x: 985, y: 560), width: 18, alpha: 0.94),
                LaneCurve(start: CGPoint(x: 40, y: 230), ctrl1: CGPoint(x: 300, y: 295), ctrl2: CGPoint(x: 545, y: 500), end: CGPoint(x: 980, y: 635), width: 16, alpha: 0.88),
                LaneCurve(start: CGPoint(x: 40, y: 340), ctrl1: CGPoint(x: 260, y: 395), ctrl2: CGPoint(x: 495, y: 585), end: CGPoint(x: 920, y: 725), width: 13, alpha: 0.78),
                LaneCurve(start: CGPoint(x: 40, y: 452), ctrl1: CGPoint(x: 215, y: 505), ctrl2: CGPoint(x: 430, y: 665), end: CGPoint(x: 785, y: 745), width: 10, alpha: 0.62),
                LaneCurve(start: CGPoint(x: 210, y: 110), ctrl1: CGPoint(x: 465, y: 190), ctrl2: CGPoint(x: 695, y: 375), end: CGPoint(x: 990, y: 472), width: 20, alpha: 0.92),
            ]

            for lane in lanes {
                // Dark recessed paint shadow
                ctx.saveGState()
                ctx.move(to: CGPoint(x: lane.start.x, y: lane.start.y - 4))
                ctx.addCurve(
                    to: CGPoint(x: lane.end.x, y: lane.end.y - 4),
                    control1: CGPoint(x: lane.ctrl1.x, y: lane.ctrl1.y - 4),
                    control2: CGPoint(x: lane.ctrl2.x, y: lane.ctrl2.y - 4)
                )
                ctx.setStrokeColor(RGB(0x7C2D12, alpha: 0.24).cg)
                ctx.setLineWidth(lane.width + 4)
                ctx.strokePath()
                ctx.restoreGState()

                // Crisp painted ivory-white lane stripe
                ctx.saveGState()
                ctx.move(to: lane.start)
                ctx.addCurve(to: lane.end, control1: lane.ctrl1, control2: lane.ctrl2)
                ctx.setStrokeColor(RGB(0xFFFBEB, alpha: lane.alpha).cg)
                ctx.setLineWidth(lane.width)
                ctx.strokePath()
                ctx.restoreGState()
            }

            // Crisp angled start/finish ticks crossing mid-lower track
            ctx.setStrokeColor(RGB(0xFFFBEB, alpha: 0.92).cg)
            ctx.setLineWidth(10)
            ctx.setLineCap(.butt)
            ctx.move(to: CGPoint(x: 270, y: 540))
            ctx.addLine(to: CGPoint(x: 560, y: 165))
            ctx.setLineDash(phase: 0, lengths: [22, 18])
            ctx.strokePath()
            ctx.setLineDash(phase: 0, lengths: [])

            // Stylized crisp forward speed chevron / runner badge
            let badgeCenter = CGPoint(x: 736, y: 276)
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x7C2D12, alpha: 0.32).cg)
            fillCircle(ctx, center: badgeCenter, radius: 52, color: RGB(0xFFFBEB, alpha: 0.95))
            ctx.setShadow(offset: .zero, blur: 0, color: nil)

            // Double speed chevron inside sun badge
            ctx.setStrokeColor(RGB(0xEA580C).cg)
            ctx.setLineWidth(10)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            for dx in [-10, 12] as [CGFloat] {
                ctx.move(to: CGPoint(x: badgeCenter.x + dx - 12, y: badgeCenter.y + 18))
                ctx.addLine(to: CGPoint(x: badgeCenter.x + dx + 8, y: badgeCenter.y))
                ctx.addLine(to: CGPoint(x: badgeCenter.x + dx - 12, y: badgeCenter.y - 18))
            }
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    // MARK: - 3. Cricket (Lush Pitch Emerald + Crimson Leather Cricket Ball)

    private static func renderCricket() -> CGImage {
        drawShell(
            backTop: 0x166534,
            backBottom: 0x052E16,
            frontTop: 0x1CA854,
            frontMid: 0x12813F,
            frontBottom: 0x0A4D25,
            sheetTint: RGB(0xF6EFE0),
            sheetBorder: RGB(0x166534, alpha: 0.20),
            noiseOpacity: 0.04,
            noiseSeed: 2733,
            backDetail: { ctx in
                ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.045).cg)
                var x = folderLeft
                var i = 0
                while x < folderRight {
                    if i % 2 == 0 {
                        ctx.fill(CGRect(x: x, y: folderBottom, width: 73, height: tabTopY - folderBottom))
                    }
                    x += 73
                    i += 1
                }
            },
            sheetDetail: { ctx, rect in
                // Subtle wicket crease lines on ivory willow card
                ctx.setStrokeColor(RGB(0x166534, alpha: 0.22).cg)
                ctx.setLineWidth(3.0)
                ctx.move(to: CGPoint(x: rect.minX + 60, y: rect.minY + 58))
                ctx.addLine(to: CGPoint(x: rect.maxX - 60, y: rect.minY + 58))
                ctx.strokePath()
            }
        ) { ctx, _, bounds in
            // Mowed turf vertical stripes
            ctx.saveGState()
            let stripeW: CGFloat = 78
            var sx = folderLeft
            var idx = 0
            while sx < folderRight {
                ctx.setFillColor(RGB(idx % 2 == 0 ? 0xFFFFFF : 0x000000, alpha: idx % 2 == 0 ? 0.065 : 0.05).cg)
                ctx.fill(CGRect(x: sx, y: bounds.minY, width: stripeW, height: bounds.height))
                sx += stripeW
                idx += 1
            }
            ctx.restoreGState()

            // Crisp chalk white popping crease line across bottom
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xF8FAFC, alpha: 0.42).cg)
            ctx.setLineWidth(7.0)
            ctx.move(to: CGPoint(x: folderLeft + 40, y: folderBottom + 86))
            ctx.addLine(to: CGPoint(x: folderRight - 40, y: folderBottom + 86))
            ctx.strokePath()
            ctx.restoreGState()

            // Contact shadow on pitch
            let center = CGPoint(x: 512, y: frontCenterY + 6)
            let radius: CGFloat = 158
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: center.x - 148, y: center.y - radius - 26, width: 296, height: 52))
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0x022C13, alpha: 0.56), RGB(0x022C13, alpha: 0.0)],
                center: CGPoint(x: center.x, y: center.y - radius),
                radius: 150
            )
            ctx.restoreGState()

            // Cricket ball drop shadow
            let ballRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 34, color: RGB(0x032612, alpha: 0.52).cg)
            ctx.addEllipse(in: ballRect)
            ctx.setFillColor(RGB(0x991B1B).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Crimson leather sphere fill & specular polish
            ctx.saveGState()
            ctx.addEllipse(in: ballRect)
            ctx.clip()

            drawRadialGradient(
                ctx,
                colors: [RGB(0xF45B5B), RGB(0xC81E2E), RGB(0x88101C), RGB(0x45050C)],
                center: CGPoint(x: center.x - 54, y: center.y + 62),
                radius: radius * 1.48
            )

            // Fine leather pebble grain clipped inside ball
            drawPebbleLeatherTexture(ctx, rect: ballRect, opacity: 0.14, seed: 2734)

            // Glossy lacquered sheen on upper-left cheek
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF, alpha: 0.42), RGB(0xFFFFFF, alpha: 0.0)],
                center: CGPoint(x: center.x - 66, y: center.y + 72),
                radius: 90
            )

            // Subtle dark stitched seam band across tilted equator
            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.rotate(by: 0.52) // ~30 deg diagonal seam

            // Recessed leather join groove
            ctx.setStrokeColor(RGB(0x2D0307, alpha: 0.62).cg)
            ctx.setLineWidth(14)
            ctx.move(to: CGPoint(x: -radius - 20, y: 0))
            ctx.addLine(to: CGPoint(x: radius + 20, y: 0))
            ctx.strokePath()

            // Subtle stitched ridge highlight between rows
            ctx.setStrokeColor(RGB(0xE11D48, alpha: 0.45).cg)
            ctx.setLineWidth(5)
            ctx.move(to: CGPoint(x: -radius - 20, y: 0))
            ctx.addLine(to: CGPoint(x: radius + 20, y: 0))
            ctx.strokePath()

            // Double outer + inner raised ivory thread stitch rows
            for rowOffset in [-16, -8, 8, 16] as [CGFloat] {
                let isOuter = abs(rowOffset) > 10
                ctx.setStrokeColor(RGB(0x300509, alpha: 0.42).cg)
                ctx.setLineWidth(6.5)
                ctx.setLineCap(.round)
                ctx.setLineDash(phase: isOuter ? 6 : 0, lengths: [10, 12])
                ctx.move(to: CGPoint(x: -radius - 10, y: rowOffset - 1.5))
                ctx.addLine(to: CGPoint(x: radius + 10, y: rowOffset - 1.5))
                ctx.strokePath()

                ctx.setStrokeColor(RGB(isOuter ? 0xFDE68A : 0xFFFBEB).cg)
                ctx.setLineWidth(4.8)
                ctx.setLineDash(phase: isOuter ? 6 : 0, lengths: [10, 12])
                ctx.move(to: CGPoint(x: -radius - 10, y: rowOffset))
                ctx.addLine(to: CGPoint(x: radius + 10, y: rowOffset))
                ctx.strokePath()
            }
            ctx.setLineDash(phase: 0, lengths: [])
            ctx.restoreGState()

            // Inner ambient spherical edge shadow
            ctx.setStrokeColor(RGB(0x2B0207, alpha: 0.45).cg)
            ctx.setLineWidth(14)
            ctx.addEllipse(in: ballRect)
            ctx.strokePath()

            ctx.restoreGState()
        }
    }

    // MARK: - 4. Football (Turf Green + Clean Geometric Pentagon/Hex Soccer Ball)

    private static func renderFootball() -> CGImage {
        drawShell(
            backTop: 0x15803D,
            backBottom: 0x064E26,
            frontTop: 0x26C961,
            frontMid: 0x19A34A,
            frontBottom: 0x0E6B32,
            sheetTint: RGB(0xF8FAFC),
            sheetBorder: RGB(0x16A34A, alpha: 0.24),
            noiseOpacity: 0.035,
            noiseSeed: 2744,
            sheetDetail: { ctx, rect in
                ctx.setStrokeColor(RGB(0x16A34A, alpha: 0.25).cg)
                ctx.setLineWidth(3.0)
                ctx.move(to: CGPoint(x: rect.midX, y: rect.minY))
                ctx.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
                ctx.strokePath()
            }
        ) { ctx, _, bounds in
            // Clean alternating mowing stripes
            ctx.saveGState()
            let stripeW: CGFloat = 88
            var x = folderLeft
            var i = 0
            while x < folderRight {
                ctx.setFillColor(RGB(i % 2 == 0 ? 0xFFFFFF : 0x000000, alpha: i % 2 == 0 ? 0.08 : 0.05).cg)
                ctx.fill(CGRect(x: x, y: bounds.minY, width: stripeW, height: bounds.height))
                x += stripeW
                i += 1
            }
            ctx.restoreGState()

            let center = CGPoint(x: 512, y: frontCenterY + 6)
            // Chalk pitch markings behind ball
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.42).cg)
            ctx.setLineWidth(7.0)
            ctx.move(to: CGPoint(x: folderLeft + 24, y: center.y))
            ctx.addLine(to: CGPoint(x: folderRight - 24, y: center.y))
            ctx.strokePath()
            ctx.addEllipse(in: CGRect(x: center.x - 220, y: center.y - 220, width: 440, height: 440))
            ctx.strokePath()
            ctx.restoreGState()

            let radius: CGFloat = 160
            let ballRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)

            // Contact turf shadow
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: center.x - 140, y: center.y - radius - 26, width: 280, height: 50))
            ctx.clip()
            drawRadialGradient(
                ctx,
                colors: [RGB(0x052E16, alpha: 0.55), RGB(0x052E16, alpha: 0.0)],
                center: CGPoint(x: center.x, y: center.y - radius),
                radius: 145
            )
            ctx.restoreGState()

            // Drop shadow
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 32, color: RGB(0x052E16, alpha: 0.46).cg)
            ctx.addEllipse(in: ballRect)
            ctx.setFillColor(RGB(0xFFFFFF).cg)
            ctx.fillPath()
            ctx.restoreGState()

            // Ball base ivory-white shading + clean geometric pentagons & panel seams
            ctx.saveGState()
            ctx.addEllipse(in: ballRect)
            ctx.clip()

            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF), RGB(0xF1F5F9), RGB(0xCBD5E1), RGB(0x94A3B8)],
                center: CGPoint(x: center.x - 46, y: center.y + 56),
                radius: radius * 1.45
            )

            // Center pentagon
            let innerR: CGFloat = 58
            let rot: CGFloat = .pi / 2
            let centerPent = polygonPath(center: center, radius: innerR, sides: 5, rotation: rot)

            // Radiating seam lines from center pentagon vertices out to outer pentagon anchors
            ctx.setStrokeColor(RGB(0x334155, alpha: 0.48).cg)
            ctx.setLineWidth(5.5)
            ctx.setLineJoin(.round)
            for k in 0..<5 {
                let a = rot + CGFloat(k) * (2 * .pi / 5)
                let p1 = CGPoint(x: center.x + cos(a) * innerR, y: center.y + sin(a) * innerR)
                let p2 = CGPoint(x: center.x + cos(a) * (radius * 0.72), y: center.y + sin(a) * (radius * 0.72))
                ctx.move(to: p1)
                ctx.addLine(to: p2)

                // Secondary hex wing edges curving toward sphere rim
                let aLeft = a - 0.36
                let aRight = a + 0.36
                ctx.move(to: p2)
                ctx.addLine(to: CGPoint(x: center.x + cos(aLeft) * (radius * 1.06), y: center.y + sin(aLeft) * (radius * 1.06)))
                ctx.move(to: p2)
                ctx.addLine(to: CGPoint(x: center.x + cos(aRight) * (radius * 1.06), y: center.y + sin(aRight) * (radius * 1.06)))
            }
            ctx.strokePath()

            // Fill 5 outer pentagons clipped on perimeter
            for k in 0..<5 {
                let a = rot + CGFloat(k) * (2 * .pi / 5)
                let outerCenter = CGPoint(x: center.x + cos(a) * (radius * 1.03), y: center.y + sin(a) * (radius * 1.03))
                let outerPent = polygonPath(center: outerCenter, radius: 50, sides: 5, rotation: a + .pi)
                ctx.saveGState()
                ctx.addPath(outerPent)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(0x374151), RGB(0x111827)],
                    start: CGPoint(x: outerCenter.x, y: outerCenter.y + 40),
                    end: CGPoint(x: outerCenter.x, y: outerCenter.y - 40)
                )
                ctx.restoreGState()
            }

            // Fill central pentagon with crisp matte charcoal gradient
            ctx.saveGState()
            ctx.addPath(centerPent)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0x3F4856), RGB(0x1E242E), RGB(0x0F1319)],
                start: CGPoint(x: center.x - 20, y: center.y + 52),
                end: CGPoint(x: center.x + 20, y: center.y - 52)
            )
            ctx.restoreGState()

            ctx.addPath(centerPent)
            ctx.setStrokeColor(RGB(0x0F172A, alpha: 0.65).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()

            // Soft specular glint + spherical rim shade
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF, alpha: 0.28), RGB(0xFFFFFF, alpha: 0.0)],
                center: CGPoint(x: center.x - 52, y: center.y + 62),
                radius: 82
            )
            ctx.setStrokeColor(RGB(0x0F172A, alpha: 0.16).cg)
            ctx.setLineWidth(10)
            ctx.addEllipse(in: ballRect)
            ctx.strokePath()

            ctx.restoreGState()
        }
    }

    // MARK: - 5. Yoga (Calm Eucalyptus Sage + Minimalist Lotus / Balance Figure)

    private static func renderYoga() -> CGImage {
        drawShell(
            backTop: 0x73927F,
            backBottom: 0x557160,
            frontTop: 0xA9C2B3,
            frontMid: 0x8AA997,
            frontBottom: 0x6A8A77,
            sheetTint: RGB(0xF8F5EE),
            sheetBorder: RGB(0x6A8A77, alpha: 0.22),
            isLight: true,
            noiseOpacity: 0.04,
            noiseSeed: 2755
        ) { ctx, _, bounds in
            let center = CGPoint(x: 512, y: frontCenterY - 12)

            // Soft serene sunlight halo behind emblem
            drawRadialGradient(
                ctx,
                colors: [RGB(0xF3F9F5, alpha: 0.56), RGB(0xD8EAE0, alpha: 0.18), RGB(0xD8EAE0, alpha: 0.0)],
                center: CGPoint(x: center.x, y: center.y + 18),
                radius: 265
            )

            // Thin meditation ripple arcs
            ctx.saveGState()
            for r in [176, 224] as [CGFloat] {
                ctx.addEllipse(in: CGRect(x: center.x - r, y: center.y + 18 - r, width: r * 2, height: r * 2))
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: r == 176 ? 0.34 : 0.18).cg)
                ctx.setLineWidth(r == 176 ? 2.5 : 1.8)
                ctx.strokePath()
            }
            ctx.restoreGState()

            // Minimalist cream lotus petals
            func drawPetal(angle: CGFloat, length: CGFloat, width: CGFloat, alpha: CGFloat, fillTop: UInt32, fillBottom: UInt32) {
                ctx.saveGState()
                ctx.translateBy(x: center.x, y: center.y - 68)
                ctx.rotate(by: angle)
                let p = CGMutablePath()
                p.move(to: .zero)
                p.addCurve(
                    to: CGPoint(x: 0, y: length),
                    control1: CGPoint(x: -width, y: length * 0.35),
                    control2: CGPoint(x: -width * 0.55, y: length * 0.80)
                )
                p.addCurve(
                    to: .zero,
                    control1: CGPoint(x: width * 0.55, y: length * 0.80),
                    control2: CGPoint(x: width, y: length * 0.35)
                )
                p.closeSubpath()

                ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: RGB(0x2F4838, alpha: 0.16).cg)
                ctx.addPath(p)
                ctx.setFillColor(RGB(fillTop, alpha: alpha).cg)
                ctx.fillPath()
                ctx.setShadow(offset: .zero, blur: 0, color: nil)

                ctx.saveGState()
                ctx.addPath(p)
                ctx.clip()
                drawLinearGradient(
                    ctx,
                    colors: [RGB(fillTop, alpha: alpha), RGB(fillBottom, alpha: alpha)],
                    start: CGPoint(x: 0, y: length),
                    end: CGPoint(x: 0, y: 0)
                )
                ctx.restoreGState()

                ctx.addPath(p)
                ctx.setStrokeColor(RGB(0x52705D, alpha: 0.22).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()
            }

            // Outer wide lotus leaves
            drawPetal(angle: 1.12, length: 162, width: 58, alpha: 0.82, fillTop: 0xF5F2EA, fillBottom: 0xDCE6DE)
            drawPetal(angle: -1.12, length: 162, width: 58, alpha: 0.82, fillTop: 0xF5F2EA, fillBottom: 0xDCE6DE)

            // Mid petals
            drawPetal(angle: 0.56, length: 186, width: 62, alpha: 0.94, fillTop: 0xFCFBF7, fillBottom: 0xE2ECE6)
            drawPetal(angle: -0.56, length: 186, width: 62, alpha: 0.94, fillTop: 0xFCFBF7, fillBottom: 0xE2ECE6)

            // Tall serene center petal
            drawPetal(angle: 0.0, length: 204, width: 60, alpha: 1.0, fillTop: 0xFFFFFF, fillBottom: 0xEAF1EC)

            // Minimalist head/balance stone dot hovering gently above lotus crown
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: RGB(0x2F4838, alpha: 0.16).cg)
            fillCircle(ctx, center: CGPoint(x: center.x, y: center.y + 174), radius: 21, color: RGB(0xFFFDF8))
            ctx.restoreGState()

            // Calm thin baseline arc underneath lotus
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.62).cg)
            ctx.setLineWidth(4.0)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: center.x - 132, y: center.y - 86))
            ctx.addQuadCurve(to: CGPoint(x: center.x + 132, y: center.y - 86), control: CGPoint(x: center.x, y: center.y - 102))
            ctx.strokePath()
            ctx.restoreGState()

            // Subtle inset thin frame line
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: bounds.insetBy(dx: 38, dy: 38), cornerWidth: 34, cornerHeight: 34, transform: nil))
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.22).cg)
            ctx.setLineWidth(1.8)
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    // MARK: - 6. Cycling (Sky-Cobalt + Crisp Twin Wheels Frame Silhouette)

    private static func renderCycling() -> CGImage {
        drawShell(
            backTop: 0x1E40AF,
            backBottom: 0x172554,
            frontTop: 0x38BDF8,
            frontMid: 0x2563EB,
            frontBottom: 0x1E40AF,
            sheetTint: RGB(0xF0F9FF),
            sheetBorder: RGB(0x0284C7, alpha: 0.25),
            noiseOpacity: 0.035,
            noiseSeed: 2766
        ) { ctx, _, _ in
            // Dynamic aerodynamic wind streak lines
            ctx.saveGState()
            ctx.setLineCap(.round)
            let windLines: [(y: CGFloat, x1: CGFloat, x2: CGFloat, w: CGFloat, alpha: CGFloat)] = [
                (542, 165, 315, 6, 0.34),
                (506, 128, 250, 5, 0.22),
                (398, 120, 218, 4, 0.26),
                (588, 690, 845, 5, 0.24),
                (322, 742, 875, 4, 0.20),
            ]
            for line in windLines {
                ctx.setStrokeColor(RGB(0xE0F2FE, alpha: line.alpha).cg)
                ctx.setLineWidth(line.w)
                ctx.move(to: CGPoint(x: line.x1, y: line.y))
                ctx.addLine(to: CGPoint(x: line.x2, y: line.y))
                ctx.strokePath()
            }
            ctx.restoreGState()

            // Crisp white road-bike silhouette
            ctx.saveGState()
            let rearHub = CGPoint(x: 344, y: 368)
            let frontHub = CGPoint(x: 680, y: 368)
            let wheelR: CGFloat = 104
            let bottomBracket = CGPoint(x: 492, y: 362)
            let seatCluster = CGPoint(x: 444, y: 504)
            let headTop = CGPoint(x: 632, y: 520)
            let headBot = CGPoint(x: 644, y: 472)

            ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 20, color: RGB(0x0B1E5B, alpha: 0.40).cg)

            // Twin wheels
            for hub in [rearHub, frontHub] {
                // Fine spokes
                ctx.saveGState()
                ctx.setStrokeColor(RGB(0xE0F2FE, alpha: 0.44).cg)
                ctx.setLineWidth(2.2)
                for i in 0..<8 {
                    let a = CGFloat(i) * (.pi / 4)
                    ctx.move(to: CGPoint(x: hub.x + cos(a) * wheelR, y: hub.y + sin(a) * wheelR))
                    ctx.addLine(to: CGPoint(x: hub.x - cos(a) * wheelR, y: hub.y - sin(a) * wheelR))
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Tire & rim circle
                ctx.addEllipse(in: CGRect(x: hub.x - wheelR, y: hub.y - wheelR, width: wheelR * 2, height: wheelR * 2))
                ctx.setStrokeColor(RGB(0xFFFFFF).cg)
                ctx.setLineWidth(18)
                ctx.strokePath()

                // Subtle sky accent inner rim
                ctx.addEllipse(in: CGRect(x: hub.x - (wheelR - 11), y: hub.y - (wheelR - 11), width: (wheelR - 11) * 2, height: (wheelR - 11) * 2))
                ctx.setStrokeColor(RGB(0x7DD3FC, alpha: 0.72).cg)
                ctx.setLineWidth(3.0)
                ctx.strokePath()
            }

            // Road diamond frame
            ctx.setStrokeColor(RGB(0xFFFFFF).cg)
            ctx.setLineWidth(16)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)

            // Rear triangle
            ctx.move(to: rearHub)
            ctx.addLine(to: bottomBracket)
            ctx.addLine(to: seatCluster)
            ctx.addLine(to: rearHub)
            ctx.strokePath()

            // Main triangle + fork
            ctx.move(to: bottomBracket)
            ctx.addLine(to: headBot)
            ctx.addLine(to: headTop)
            ctx.addLine(to: seatCluster)
            ctx.strokePath()

            // Fork to front axle
            ctx.move(to: headBot)
            ctx.addLine(to: frontHub)
            ctx.strokePath()

            // Seatpost + saddle
            ctx.setLineWidth(13)
            let seatTop = CGPoint(x: 432, y: 542)
            ctx.move(to: seatCluster)
            ctx.addLine(to: seatTop)
            ctx.strokePath()

            ctx.setLineWidth(15)
            ctx.move(to: CGPoint(x: 398, y: 544))
            ctx.addLine(to: CGPoint(x: 468, y: 544))
            ctx.strokePath()

            // Stem + drop handlebars
            ctx.setLineWidth(13)
            let stemTop = CGPoint(x: 626, y: 554)
            let barFront = CGPoint(x: 668, y: 554)
            ctx.move(to: headTop)
            ctx.addLine(to: stemTop)
            ctx.addLine(to: barFront)
            ctx.strokePath()
            ctx.addArc(center: CGPoint(x: 668, y: 526), radius: 28, startAngle: .pi / 2, endAngle: -.pi / 2, clockwise: true)
            ctx.strokePath()

            // Hubs + crank dot
            for hub in [rearHub, frontHub] {
                fillCircle(ctx, center: hub, radius: 13, color: RGB(0xFFFFFF))
                fillCircle(ctx, center: hub, radius: 5, color: RGB(0x1D4ED8))
            }
            fillCircle(ctx, center: bottomBracket, radius: 18, color: RGB(0xFFFFFF))
            fillCircle(ctx, center: bottomBracket, radius: 7, color: RGB(0x1D4ED8))
            ctx.restoreGState()

            // Ground speed line beneath tires
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xE0F2FE, alpha: 0.45).cg)
            ctx.setLineWidth(5.0)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 210, y: 248))
            ctx.addLine(to: CGPoint(x: 814, y: 248))
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    // MARK: - 7. Swimming (Crisp Pool Aqua + Lane Divider Lines & Wave)

    private static func renderSwim() -> CGImage {
        drawShell(
            backTop: 0x0E7490,
            backBottom: 0x155E75,
            frontTop: 0x5EEAD4,
            frontMid: 0x06B6D4,
            frontBottom: 0x0284C7,
            sheetTint: RGB(0xF0FDFF),
            sheetBorder: RGB(0x0891B2, alpha: 0.20),
            isLight: true,
            noiseOpacity: 0.03,
            noiseSeed: 2777
        ) { ctx, _, bounds in
            // Luminous caustic light bands across pool water
            ctx.saveGState()
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFFFFFF, alpha: 0.34), RGB(0xCFFAFE, alpha: 0.0)],
                center: CGPoint(x: 340, y: 580),
                radius: 340
            )
            drawRadialGradient(
                ctx,
                colors: [RGB(0xE0F2FE, alpha: 0.24), RGB(0xE0F2FE, alpha: 0.0)],
                center: CGPoint(x: 710, y: 490),
                radius: 280
            )

            // Subtle dark lane tile T-stripe on deep pool floor beneath lanes
            ctx.setStrokeColor(RGB(0x0C4A6E, alpha: 0.16).cg)
            ctx.setLineWidth(28)
            ctx.move(to: CGPoint(x: 110, y: 432))
            ctx.addLine(to: CGPoint(x: 910, y: 432))
            ctx.strokePath()

            // Crisp horizontal buoyant lane divider ropes (white / coral-red / gold floats)
            func drawLaneRope(y: CGFloat, tilt: CGFloat, floatH: CGFloat, floatW: CGFloat) {
                ctx.saveGState()
                ctx.translateBy(x: 512, y: y)
                ctx.rotate(by: tilt)

                // Soft shadow in water beneath rope
                ctx.setStrokeColor(RGB(0x0E4F70, alpha: 0.24).cg)
                ctx.setLineWidth(14)
                ctx.move(to: CGPoint(x: -470, y: -12))
                ctx.addLine(to: CGPoint(x: 470, y: -12))
                ctx.strokePath()

                // Inner cable
                ctx.setStrokeColor(RGB(0x0C4A6E, alpha: 0.50).cg)
                ctx.setLineWidth(4)
                ctx.move(to: CGPoint(x: -470, y: 0))
                ctx.addLine(to: CGPoint(x: 470, y: 0))
                ctx.strokePath()

                var fx: CGFloat = -450
                var idx = 0
                while fx < 450 {
                    let isRed = (idx % 6 == 0 || idx % 6 == 1)
                    let isGold = (idx % 6 == 4)
                    let colorHex: UInt32 = isRed ? 0xFB7185 : (isGold ? 0xFDE047 : 0xF8FAFC)
                    let shadowHex: UInt32 = isRed ? 0xBE123C : (isGold ? 0xCA8A04 : 0xCBD5E1)
                    let r = CGRect(x: fx, y: -floatH / 2, width: floatW, height: floatH)
                    let p = CGPath(roundedRect: r, cornerWidth: floatH * 0.44, cornerHeight: floatH * 0.44, transform: nil)
                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.clip()
                    drawLinearGradient(
                        ctx,
                        colors: [RGB(colorHex).blended(with: RGB(0xFFFFFF), amount: 0.35), RGB(colorHex), RGB(shadowHex)],
                        start: CGPoint(x: fx, y: r.maxY),
                        end: CGPoint(x: fx, y: r.minY)
                    )
                    ctx.restoreGState()
                    fx += floatW + 5
                    idx += 1
                }
                ctx.restoreGState()
            }

            drawLaneRope(y: 556, tilt: 0.03, floatH: 24, floatW: 36)
            drawLaneRope(y: 432, tilt: -0.02, floatH: 28, floatW: 40)

            // Smooth layered crest wave ribbons along bottom third
            let wave1 = CGMutablePath()
            wave1.move(to: CGPoint(x: bounds.minX - 10, y: 316))
            wave1.addCurve(to: CGPoint(x: 512, y: 332), control1: CGPoint(x: 240, y: 378), control2: CGPoint(x: 370, y: 274))
            wave1.addCurve(to: CGPoint(x: bounds.maxX + 10, y: 318), control1: CGPoint(x: 660, y: 392), control2: CGPoint(x: 800, y: 276))
            wave1.addLine(to: CGPoint(x: bounds.maxX + 10, y: bounds.minY - 10))
            wave1.addLine(to: CGPoint(x: bounds.minX - 10, y: bounds.minY - 10))
            wave1.closeSubpath()

            ctx.saveGState()
            ctx.addPath(wave1)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xE0F2FE, alpha: 0.65), RGB(0x38BDF8, alpha: 0.32), RGB(0x0369A1, alpha: 0.45)],
                start: CGPoint(x: 512, y: 365),
                end: CGPoint(x: 512, y: bounds.minY)
            )
            ctx.restoreGState()

            // Foam white crest line on wave 1
            ctx.move(to: CGPoint(x: bounds.minX - 10, y: 316))
            ctx.addCurve(to: CGPoint(x: 512, y: 332), control1: CGPoint(x: 240, y: 378), control2: CGPoint(x: 370, y: 274))
            ctx.addCurve(to: CGPoint(x: bounds.maxX + 10, y: 318), control1: CGPoint(x: 660, y: 392), control2: CGPoint(x: 800, y: 276))
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.88).cg)
            ctx.setLineWidth(10)
            ctx.strokePath()

            // Foreground silky wave 2
            let wave2 = CGMutablePath()
            wave2.move(to: CGPoint(x: bounds.minX - 10, y: 236))
            wave2.addCurve(to: CGPoint(x: 512, y: 256), control1: CGPoint(x: 270, y: 186), control2: CGPoint(x: 380, y: 304))
            wave2.addCurve(to: CGPoint(x: bounds.maxX + 10, y: 242), control1: CGPoint(x: 665, y: 204), control2: CGPoint(x: 785, y: 294))
            wave2.addLine(to: CGPoint(x: bounds.maxX + 10, y: bounds.minY - 10))
            wave2.addLine(to: CGPoint(x: bounds.minX - 10, y: bounds.minY - 10))
            wave2.closeSubpath()

            ctx.saveGState()
            ctx.addPath(wave2)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0x0EA5E9, alpha: 0.65), RGB(0x0369A1, alpha: 0.82)],
                start: CGPoint(x: 512, y: 278),
                end: CGPoint(x: 512, y: bounds.minY)
            )
            ctx.restoreGState()

            ctx.move(to: CGPoint(x: bounds.minX - 10, y: 236))
            ctx.addCurve(to: CGPoint(x: 512, y: 256), control1: CGPoint(x: 270, y: 186), control2: CGPoint(x: 380, y: 304))
            ctx.addCurve(to: CGPoint(x: bounds.maxX + 10, y: 242), control1: CGPoint(x: 665, y: 204), control2: CGPoint(x: 785, y: 294))
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.72).cg)
            ctx.setLineWidth(7)
            ctx.strokePath()

            ctx.restoreGState()
        }
    }

    // MARK: - 8. Tennis (Electric Chartreuse + Crisp Curved White Tennis Seam)

    private static func renderTennis() -> CGImage {
        drawShell(
            backTop: 0x99BA12,
            backBottom: 0x6F8B08,
            frontTop: 0xE7FB46,
            frontMid: 0xC8EA1E,
            frontBottom: 0x9CC20B,
            sheetTint: RGB(0xFAFCF2),
            sheetBorder: RGB(0x84A80C, alpha: 0.25),
            isLight: true,
            noiseOpacity: 0.065,
            noiseSeed: 2788
        ) { ctx, _, bounds in
            // Fuzzy felt nap speckles across chartreuse surface
            ctx.saveGState()
            var s: UInt64 = 2788123
            for _ in 0..<420 {
                s = s &* 6364136223846793005 &+ 1442695040888963407
                let x = bounds.minX + CGFloat(s % 876)
                s = s &* 6364136223846793005 &+ 1442695040888963407
                let y = bounds.minY + CGFloat(s % 568)
                let isLightSpeck = (s >> 60) % 2 == 0
                fillCircle(ctx, center: CGPoint(x: x, y: y), radius: 2.2, color: RGB(isLightSpeck ? 0xFFFFFF : 0x4D6600, alpha: isLightSpeck ? 0.18 : 0.12))
            }
            ctx.restoreGState()

            // Soft spherical top-left athletic studio highlight
            drawRadialGradient(
                ctx,
                colors: [RGB(0xF8FFAA, alpha: 0.45), RGB(0xF8FFAA, alpha: 0.0)],
                center: CGPoint(x: 340, y: 585),
                radius: 400
            )

            // Crisp twin curved tennis ball seam arcs sweeping edge-to-edge
            let leftArc = CGMutablePath()
            leftArc.move(to: CGPoint(x: 112, y: 742))
            leftArc.addCurve(
                to: CGPoint(x: 170, y: 120),
                control1: CGPoint(x: 496, y: 572),
                control2: CGPoint(x: 496, y: 296)
            )

            let rightArc = CGMutablePath()
            rightArc.move(to: CGPoint(x: 842, y: 742))
            rightArc.addCurve(
                to: CGPoint(x: 904, y: 120),
                control1: CGPoint(x: 526, y: 572),
                control2: CGPoint(x: 530, y: 296)
            )

            for seam in [leftArc, rightArc] {
                // Dark recessed seam groove border
                ctx.saveGState()
                ctx.addPath(seam)
                ctx.setStrokeColor(RGB(0x526B00, alpha: 0.28).cg)
                ctx.setLineWidth(44)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                // Slight inner bevel highlight shadow
                ctx.saveGState()
                ctx.addPath(seam)
                ctx.setStrokeColor(RGB(0x889955, alpha: 0.30).cg)
                ctx.setLineWidth(34)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                // Crisp pure ivory-white felt seam ribbon
                ctx.saveGState()
                ctx.addPath(seam)
                ctx.setStrokeColor(RGB(0xF8FAFC).cg)
                ctx.setLineWidth(28)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.restoreGState()

                // Fine subtle white thread center sheen
                ctx.saveGState()
                ctx.addPath(seam)
                ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.85).cg)
                ctx.setLineWidth(8)
                ctx.setLineCap(.round)
                ctx.setLineDash(phase: 0, lengths: [16, 12])
                ctx.strokePath()
                ctx.setLineDash(phase: 0, lengths: [])
                ctx.restoreGState()
            }
        }
    }

    // MARK: - 9. Hoops (Pebbled Burnt Orange Leather + Matte Black Ball Seams)

    private static func renderBasketball() -> CGImage {
        drawShell(
            backTop: 0x9A3412,
            backBottom: 0x5E1E08,
            frontTop: 0xF97316,
            frontMid: 0xDD530B,
            frontBottom: 0xA83606,
            sheetTint: RGB(0xFFF7ED),
            sheetBorder: RGB(0xC2410C, alpha: 0.25),
            noiseOpacity: 0.04,
            noiseSeed: 2799
        ) { ctx, _, bounds in
            // Rich pebbled basketball leather grain across full front
            drawPebbleLeatherTexture(ctx, rect: bounds, opacity: 0.30, seed: 2799)

            // Studio specular sheen
            drawRadialGradient(
                ctx,
                colors: [RGB(0xFED7AA, alpha: 0.28), RGB(0xFED7AA, alpha: 0.0)],
                center: CGPoint(x: 375, y: 605),
                radius: 360
            )

            // Authentic bold matte-black recessed basketball seam channels
            let centerY: CGFloat = frontCenterY + 6
            let seams = CGMutablePath()
            // Horizontal equator curve
            seams.move(to: CGPoint(x: folderLeft - 10, y: centerY + 12))
            seams.addQuadCurve(to: CGPoint(x: folderRight + 10, y: centerY + 12), control: CGPoint(x: 512, y: centerY - 22))
            // Vertical center meridian
            seams.move(to: CGPoint(x: 512, y: folderFrontTop + 10))
            seams.addLine(to: CGPoint(x: 512, y: folderBottom - 10))
            // Left sweeping C-seam
            seams.move(to: CGPoint(x: 238, y: folderFrontTop + 10))
            seams.addCurve(
                to: CGPoint(x: 256, y: folderBottom - 10),
                control1: CGPoint(x: 420, y: centerY + 130),
                control2: CGPoint(x: 420, y: centerY - 130)
            )
            // Right sweeping C-seam
            seams.move(to: CGPoint(x: 786, y: folderFrontTop + 10))
            seams.addCurve(
                to: CGPoint(x: 768, y: folderBottom - 10),
                control1: CGPoint(x: 604, y: centerY + 130),
                control2: CGPoint(x: 604, y: centerY - 130)
            )

            // Subtle warm bevel highlight lip along recessed groove
            ctx.saveGState()
            ctx.translateBy(x: 0, y: -3)
            ctx.addPath(seams)
            ctx.setStrokeColor(RGB(0xFDBA74, alpha: 0.34).cg)
            ctx.setLineWidth(25)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()

            // Main matte rubber black channel
            ctx.saveGState()
            ctx.addPath(seams)
            ctx.setStrokeColor(RGB(0x1C1714).cg)
            ctx.setLineWidth(19)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()

            // Inner deep center valley shading
            ctx.saveGState()
            ctx.addPath(seams)
            ctx.setStrokeColor(RGB(0x090706, alpha: 0.65).cg)
            ctx.setLineWidth(6)
            ctx.setLineCap(.round)
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    // MARK: - 10. PRs & Logs (Midnight Slate + Glowing Emerald Heartbeat Pulse)

    private static func renderStats() -> CGImage {
        drawShell(
            backTop: 0x1E293B,
            backBottom: 0x0B1120,
            frontTop: 0x202A3A,
            frontMid: 0x111827,
            frontBottom: 0x080C14,
            sheetTint: RGB(0xD1FAE5),
            sheetBorder: RGB(0x10B981, alpha: 0.35),
            noiseOpacity: 0.035,
            noiseSeed: 2810,
            sheetDetail: { ctx, rect in
                ctx.setStrokeColor(RGB(0x059669, alpha: 0.32).cg)
                ctx.setLineWidth(2.5)
                var gx = rect.minX + 52
                while gx < rect.maxX - 40 {
                    ctx.move(to: CGPoint(x: gx, y: rect.minY))
                    ctx.addLine(to: CGPoint(x: gx, y: rect.maxY))
                    gx += 64
                }
                ctx.strokePath()
            }
        ) { ctx, _, bounds in
            // Subtle telemetry coordinate grid
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0x10B981, alpha: 0.09).cg)
            ctx.setLineWidth(1.5)
            var gx = bounds.minX + 44
            while gx < bounds.maxX {
                ctx.move(to: CGPoint(x: gx, y: bounds.minY))
                ctx.addLine(to: CGPoint(x: gx, y: bounds.maxY))
                gx += 56
            }
            var gy = bounds.minY + 42
            while gy < bounds.maxY {
                ctx.move(to: CGPoint(x: bounds.minX, y: gy))
                ctx.addLine(to: CGPoint(x: bounds.maxX, y: gy))
                gy += 56
            }
            ctx.strokePath()
            ctx.restoreGState()

            // Emerald ambient core aura
            drawRadialGradient(
                ctx,
                colors: [RGB(0x10B981, alpha: 0.28), RGB(0x10B981, alpha: 0.0)],
                center: CGPoint(x: 512, y: frontCenterY + 12),
                radius: 310
            )

            // Heartbeat ECG pulse waveform path
            let baseY: CGFloat = frontCenterY - 8
            let pts: [CGPoint] = [
                CGPoint(x: folderLeft + 24, y: baseY),
                CGPoint(x: 262, y: baseY),
                CGPoint(x: 306, y: baseY + 52),
                CGPoint(x: 344, y: baseY),
                CGPoint(x: 388, y: baseY),
                CGPoint(x: 422, y: baseY - 62),
                CGPoint(x: 472, y: baseY + 166), // Peak PR spike
                CGPoint(x: 526, y: baseY - 126),
                CGPoint(x: 572, y: baseY),
                CGPoint(x: 626, y: baseY),
                CGPoint(x: 668, y: baseY + 70),
                CGPoint(x: 710, y: baseY),
                CGPoint(x: folderRight - 24, y: baseY),
            ]
            let pulse = CGMutablePath()
            pulse.move(to: pts[0])
            for pt in pts.dropFirst() {
                pulse.addLine(to: pt)
            }

            // Soft glowing gradient area beneath waveform
            let fillArea = pulse.mutableCopy()!
            fillArea.addLine(to: CGPoint(x: folderRight - 24, y: folderBottom))
            fillArea.addLine(to: CGPoint(x: folderLeft + 24, y: folderBottom))
            fillArea.closeSubpath()
            ctx.saveGState()
            ctx.addPath(fillArea)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0x10B981, alpha: 0.28), RGB(0x10B981, alpha: 0.0)],
                start: CGPoint(x: 512, y: baseY + 160),
                end: CGPoint(x: 512, y: folderBottom + 36)
            )
            ctx.restoreGState()

            // Outer emerald halo glow stroke
            ctx.saveGState()
            ctx.addPath(pulse)
            ctx.setShadow(offset: .zero, blur: 28, color: RGB(0x10B981, alpha: 0.90).cg)
            ctx.setStrokeColor(RGB(0x34D399, alpha: 0.55).cg)
            ctx.setLineWidth(20)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.strokePath()
            ctx.restoreGState()

            // Sharp core luminous pulse line
            ctx.saveGState()
            ctx.addPath(pulse)
            ctx.setStrokeColor(RGB(0x6EE7B7).cg)
            ctx.setLineWidth(11)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.strokePath()
            ctx.restoreGState()

            // White-hot center core filament
            ctx.saveGState()
            ctx.addPath(pulse)
            ctx.setStrokeColor(RGB(0xECFDF5).cg)
            ctx.setLineWidth(4.5)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.strokePath()
            ctx.restoreGState()

            // Glowing PR peak ring dot
            let peak = pts[6]
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 18, color: RGB(0x34D399, alpha: 0.95).cg)
            fillCircle(ctx, center: peak, radius: 15, color: RGB(0xECFDF5))
            ctx.addEllipse(in: CGRect(x: peak.x - 26, y: peak.y - 26, width: 52, height: 52))
            ctx.setStrokeColor(RGB(0x34D399, alpha: 0.65).cg)
            ctx.setLineWidth(3.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Minimalist bottom stat bars (subtle PR streak indicator)
            ctx.saveGState()
            let barHeights: [CGFloat] = [20, 32, 26, 44, 58]
            for (idx, bh) in barHeights.enumerated() {
                let bx = folderLeft + 62 + CGFloat(idx) * 24
                let r = CGRect(x: bx, y: folderBottom + 44, width: 13, height: bh)
                let col = idx == barHeights.count - 1 ? RGB(0x34D399, alpha: 0.92) : RGB(0x10B981, alpha: 0.42)
                ctx.addPath(CGPath(roundedRect: r, cornerWidth: 5, cornerHeight: 5, transform: nil))
                ctx.setFillColor(col.cg)
                ctx.fillPath()
            }
            ctx.restoreGState()
        }
    }
}
