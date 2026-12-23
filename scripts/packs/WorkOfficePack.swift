import AppKit
import CoreGraphics
import Foundation

enum WorkOfficePack {
    private struct Palette {
        let backTop: RGB
        let backBottom: RGB
        let frontTop: RGB
        let frontMid: RGB
        let frontBottom: RGB
        let accent: RGB
        let accentLight: RGB
        let accentDark: RGB
        let highlightGlow: RGB
        let isLight: Bool
        let textureKind: TextureKind
        let noiseSeed: UInt64
        let backRimAlpha: CGFloat
        let frontTopHighlightAlpha: CGFloat
        let frontBorderAlpha: CGFloat
        let showLeftSpine: Bool
        let spineColor: RGB
        let spineTrim: RGB
        let bandColor: RGB?
        let bandTrim: RGB?
        let brassCornerProtectors: Bool
        let peekTabs: [PeekTab]
        let sheetTint: RGB
        let sheetLineColor: RGB
        let sheetTilt: CGFloat
    }

    private enum TextureKind {
        case fineLeather
        case linenWeave
        case cottonBond
        case herringbone
        case architecturalMatte
    }

    private struct PeekTab {
        let x: CGFloat
        let width: CGFloat
        let height: CGFloat
        let color: RGB
        let borderColor: RGB
    }

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packID = "pack-work-office"
        let category = "Work & Office"
        let coverRel = "IconPacks/Covers/work-office-cover.png"

        let pack = PackSpec(
            id: packID,
            name: "Work & Office",
            description: "Ten sharp executive folders for finance, meetings, invoices, contracts, and daily operations.",
            coverImagePath: coverRel,
            isPaid: true,
            sortOrder: 9
        )

        let definitions: [(id: String, name: String, render: () -> CGImage)] = [
            ("work-briefcase", "Briefcase", renderBriefcase),
            ("work-finance", "Finance", renderFinance),
            ("work-invoices", "Invoices", renderInvoices),
            ("work-contracts", "Contracts", renderContracts),
            ("work-meetings", "Meetings", renderMeetings),
            ("work-clients", "Clients", renderClients),
            ("work-hr", "People", renderPeople),
            ("work-reports", "Reports", renderReports),
            ("work-strategy", "Strategy", renderStrategy),
            ("work-expenses", "Expenses", renderExpenses),
        ]

        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var imageByID: [String: CGImage] = [:]

        for def in definitions {
            let relPath = "IconPacks/WorkOffice/\(def.id).png"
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

        let cover = renderWorkCover(
            finance: imageByID["work-finance"]!,
            invoices: imageByID["work-invoices"]!,
            briefcase: imageByID["work-briefcase"]!
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("work-office-cover.png"))

        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - 1. Briefcase

    private static func renderBriefcase() -> CGImage {
        let palette = Palette(
            backTop: RGB(0x213556),
            backBottom: RGB(0x111C30),
            frontTop: RGB(0x2B426B),
            frontMid: RGB(0x1F3252),
            frontBottom: RGB(0x132038),
            accent: RGB(0xD4AF5A),
            accentLight: RGB(0xF5E0A3),
            accentDark: RGB(0x8C6B23),
            highlightGlow: RGB(0x7DA7E8, alpha: 0.22),
            isLight: false,
            textureKind: .fineLeather,
            noiseSeed: 9101,
            backRimAlpha: 0.26,
            frontTopHighlightAlpha: 0.34,
            frontBorderAlpha: 0.14,
            showLeftSpine: false,
            spineColor: RGB(0x16243D),
            spineTrim: RGB(0xD4AF5A),
            bandColor: RGB(0x16253E, alpha: 0.92),
            bandTrim: RGB(0xD4AF5A, alpha: 0.72),
            brassCornerProtectors: true,
            peekTabs: [
                PeekTab(x: 690, width: 122, height: 64, color: RGB(0x8E3B46), borderColor: RGB(0x000000, alpha: 0.18))
            ],
            sheetTint: RGB(0xFAF6EC),
            sheetLineColor: RGB(0xC9D1DE, alpha: 0.65),
            sheetTilt: -0.018
        )
        return renderExecutiveFolder(palette: palette) { ctx, center in
            drawExecutiveMedallion(ctx, center: center, radius: 176, fillTop: RGB(0x192A46), fillBottom: RGB(0x0E192B), ringColor: RGB(0xD4AF5A))
            drawBriefcaseEmblem(ctx, center: center)
        }
    }

    // MARK: - 2. Finance

    private static func renderFinance() -> CGImage {
        let palette = Palette(
            backTop: RGB(0x1B5947),
            backBottom: RGB(0x0D3328),
            frontTop: RGB(0x236B56),
            frontMid: RGB(0x195241),
            frontBottom: RGB(0x10382C),
            accent: RGB(0xDFBC68),
            accentLight: RGB(0xFAF0C8),
            accentDark: RGB(0x967527),
            highlightGlow: RGB(0x6EE7B7, alpha: 0.18),
            isLight: false,
            textureKind: .linenWeave,
            noiseSeed: 9102,
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.32,
            frontBorderAlpha: 0.14,
            showLeftSpine: false,
            spineColor: RGB(0x0E352A),
            spineTrim: RGB(0xDFBC68),
            bandColor: nil,
            bandTrim: nil,
            brassCornerProtectors: false,
            peekTabs: [
                PeekTab(x: 610, width: 112, height: 56, color: RGB(0xDFBC68), borderColor: RGB(0x000000, alpha: 0.16)),
                PeekTab(x: 734, width: 112, height: 50, color: RGB(0x4C8C76), borderColor: RGB(0x000000, alpha: 0.16))
            ],
            sheetTint: RGB(0xF8FAF5),
            sheetLineColor: RGB(0x9EC2B2, alpha: 0.58),
            sheetTilt: 0.015
        )
        return renderExecutiveFolder(palette: palette) { ctx, center in
            drawInnerHairlineFrame(ctx, color: RGB(0xDFBC68, alpha: 0.30))
            drawFinanceChartEmblem(ctx, center: center)
        }
    }

    // MARK: - 3. Invoices

    private static func renderInvoices() -> CGImage {
        let palette = Palette(
            backTop: RGB(0xECE7DB),
            backBottom: RGB(0xD8D1C2),
            frontTop: RGB(0xFAF8F2),
            frontMid: RGB(0xF2EEE4),
            frontBottom: RGB(0xE4DDD0),
            accent: RGB(0x28476B),
            accentLight: RGB(0x4F739D),
            accentDark: RGB(0x182D46),
            highlightGlow: RGB(0xFFFFFF, alpha: 0.50),
            isLight: true,
            textureKind: .cottonBond,
            noiseSeed: 9103,
            backRimAlpha: 0.55,
            frontTopHighlightAlpha: 0.72,
            frontBorderAlpha: 0.25,
            showLeftSpine: false,
            spineColor: RGB(0x28476B),
            spineTrim: RGB(0xC6A253),
            bandColor: RGB(0x243F5E, alpha: 0.96),
            bandTrim: RGB(0xC9A759, alpha: 0.85),
            brassCornerProtectors: false,
            peekTabs: [
                PeekTab(x: 696, width: 120, height: 58, color: RGB(0x2E5D4E), borderColor: RGB(0x000000, alpha: 0.12))
            ],
            sheetTint: RGB(0xFFFFFF),
            sheetLineColor: RGB(0xBCC6D4, alpha: 0.65),
            sheetTilt: -0.014
        )
        return renderExecutiveFolder(palette: palette) { ctx, center in
            // Subtle staple accent on top left front lip
            drawSteelStaple(ctx, x: 152, y: folderFrontTop - 44)
            drawInvoiceEmblem(ctx, center: CGPoint(x: center.x, y: center.y + 8))
        }
    }

    // MARK: - 4. Contracts

    private static func renderContracts() -> CGImage {
        let palette = Palette(
            backTop: RGB(0x363A43),
            backBottom: RGB(0x1E2127),
            frontTop: RGB(0x414650),
            frontMid: RGB(0x31353E),
            frontBottom: RGB(0x21242B),
            accent: RGB(0xD8B464),
            accentLight: RGB(0xF6E2AC),
            accentDark: RGB(0x94732A),
            highlightGlow: RGB(0xE8D7B2, alpha: 0.16),
            isLight: false,
            textureKind: .herringbone,
            noiseSeed: 9104,
            backRimAlpha: 0.25,
            frontTopHighlightAlpha: 0.30,
            frontBorderAlpha: 0.14,
            showLeftSpine: true,
            spineColor: RGB(0x23262E),
            spineTrim: RGB(0xD8B464),
            bandColor: nil,
            bandTrim: nil,
            brassCornerProtectors: true,
            peekTabs: [
                PeekTab(x: 704, width: 118, height: 56, color: RGB(0x96343A), borderColor: RGB(0x000000, alpha: 0.22))
            ],
            sheetTint: RGB(0xFBF8F0),
            sheetLineColor: RGB(0xCFC7B7, alpha: 0.65),
            sheetTilt: 0.012
        )
        return renderExecutiveFolder(palette: palette) { ctx, center in
            drawInnerHairlineFrame(ctx, color: RGB(0xD8B464, alpha: 0.24), leftInset: 116)
            drawContractEmblem(ctx, center: CGPoint(x: center.x + 14, y: center.y))
        }
    }

    // MARK: - 5. Meetings

    private static func renderMeetings() -> CGImage {
        let palette = Palette(
            backTop: RGB(0x3C6488),
            backBottom: RGB(0x213B52),
            frontTop: RGB(0x4C79A1),
            frontMid: RGB(0x385F82),
            frontBottom: RGB(0x25425C),
            accent: RGB(0xF4F7FA),
            accentLight: RGB(0xFFFFFF),
            accentDark: RGB(0xA9BCD0),
            highlightGlow: RGB(0xB8DCFF, alpha: 0.24),
            isLight: false,
            textureKind: .architecturalMatte,
            noiseSeed: 9105,
            backRimAlpha: 0.30,
            frontTopHighlightAlpha: 0.38,
            frontBorderAlpha: 0.16,
            showLeftSpine: false,
            spineColor: RGB(0x284763),
            spineTrim: RGB(0xD4AF5A),
            bandColor: nil,
            bandTrim: nil,
            brassCornerProtectors: false,
            peekTabs: [
                PeekTab(x: 618, width: 108, height: 54, color: RGB(0xD9B45D), borderColor: RGB(0x000000, alpha: 0.16)),
                PeekTab(x: 736, width: 108, height: 50, color: RGB(0xDCE6F0), borderColor: RGB(0x000000, alpha: 0.12))
            ],
            sheetTint: RGB(0xF4F8FC),
            sheetLineColor: RGB(0xAFC3D8, alpha: 0.62),
            sheetTilt: -0.015
        )
        return renderExecutiveFolder(palette: palette) { ctx, center in
            drawStatusCreaseBar(ctx, y: folderBottom + 56, dotColor: RGB(0xE8C163))
            drawMeetingCalendarEmblem(ctx, center: CGPoint(x: center.x, y: center.y + 10))
        }
    }

    // MARK: - 6. Clients

    private static func renderClients() -> CGImage {
        let palette = Palette(
            backTop: RGB(0x244A5D),
            backBottom: RGB(0x132A36),
            frontTop: RGB(0x2D5B70),
            frontMid: RGB(0x204557),
            frontBottom: RGB(0x152F3C),
            accent: RGB(0xDFBC6F),
            accentLight: RGB(0xF8E8BA),
            accentDark: RGB(0x94722D),
            highlightGlow: RGB(0x88CFE0, alpha: 0.20),
            isLight: false,
            textureKind: .linenWeave,
            noiseSeed: 9106,
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.34,
            frontBorderAlpha: 0.15,
            showLeftSpine: false,
            spineColor: RGB(0x183442),
            spineTrim: RGB(0xDFBC6F),
            bandColor: RGB(0x17323F, alpha: 0.88),
            bandTrim: RGB(0xDFBC6F, alpha: 0.68),
            brassCornerProtectors: false,
            peekTabs: [
                PeekTab(x: 688, width: 126, height: 56, color: RGB(0xDFBC6F), borderColor: RGB(0x000000, alpha: 0.16))
            ],
            sheetTint: RGB(0xFAF8F3),
            sheetLineColor: RGB(0xC2CDD4, alpha: 0.60),
            sheetTilt: 0.020
        )
        return renderExecutiveFolder(palette: palette) { ctx, center in
            drawExecutiveMedallion(ctx, center: center, radius: 174, fillTop: RGB(0x1A3846), fillBottom: RGB(0x0F222C), ringColor: RGB(0xDFBC6F))
            drawClientsEmblem(ctx, center: center)
        }
    }

    // MARK: - 7. People (HR)

    private static func renderPeople() -> CGImage {
        let palette = Palette(
            backTop: RGB(0x465162),
            backBottom: RGB(0x28303B),
            frontTop: RGB(0x556377),
            frontMid: RGB(0x414C5E),
            frontBottom: RGB(0x2C3442),
            accent: RGB(0xF6F7FA),
            accentLight: RGB(0xFFFFFF),
            accentDark: RGB(0xB8C2D1),
            highlightGlow: RGB(0xCBD7EA, alpha: 0.22),
            isLight: false,
            textureKind: .cottonBond,
            noiseSeed: 9107,
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.36,
            frontBorderAlpha: 0.16,
            showLeftSpine: false,
            spineColor: RGB(0x2D3645),
            spineTrim: RGB(0x6E97C2),
            bandColor: nil,
            bandTrim: nil,
            brassCornerProtectors: false,
            peekTabs: [
                PeekTab(x: 560, width: 96, height: 56, color: RGB(0x5882B0), borderColor: RGB(0x000000, alpha: 0.16)),
                PeekTab(x: 666, width: 96, height: 52, color: RGB(0x2C7A63), borderColor: RGB(0x000000, alpha: 0.16)),
                PeekTab(x: 772, width: 96, height: 48, color: RGB(0xD6B05A), borderColor: RGB(0x000000, alpha: 0.16))
            ],
            sheetTint: RGB(0xF8F9FB),
            sheetLineColor: RGB(0xC0C8D4, alpha: 0.65),
            sheetTilt: -0.012
        )
        return renderExecutiveFolder(palette: palette) { ctx, center in
            drawInnerHairlineFrame(ctx, color: RGB(0xFFFFFF, alpha: 0.14))
            drawPeopleBadgeEmblem(ctx, center: CGPoint(x: center.x, y: center.y - 6))
        }
    }

    // MARK: - 8. Reports

    private static func renderReports() -> CGImage {
        let palette = Palette(
            backTop: RGB(0x29436B),
            backBottom: RGB(0x16253E),
            frontTop: RGB(0x335384),
            frontMid: RGB(0x253E66),
            frontBottom: RGB(0x172947),
            accent: RGB(0xE0BE6F),
            accentLight: RGB(0xFAF0C8),
            accentDark: RGB(0x9C7B2E),
            highlightGlow: RGB(0x91B8F0, alpha: 0.22),
            isLight: false,
            textureKind: .herringbone,
            noiseSeed: 9108,
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.34,
            frontBorderAlpha: 0.16,
            showLeftSpine: true,
            spineColor: RGB(0x1C3254),
            spineTrim: RGB(0xE0BE6F),
            bandColor: nil,
            bandTrim: nil,
            brassCornerProtectors: false,
            peekTabs: [
                PeekTab(x: 684, width: 122, height: 58, color: RGB(0x3A836B), borderColor: RGB(0x000000, alpha: 0.18))
            ],
            sheetTint: RGB(0xF9F8F3),
            sheetLineColor: RGB(0xBCC6D8, alpha: 0.65),
            sheetTilt: 0.014
        )
        return renderExecutiveFolder(palette: palette) { ctx, center in
            drawReportsEmblem(ctx, center: CGPoint(x: center.x + 18, y: center.y))
        }
    }

    // MARK: - 9. Strategy

    private static func renderStrategy() -> CGImage {
        let palette = Palette(
            backTop: RGB(0x263E40),
            backBottom: RGB(0x132224),
            frontTop: RGB(0x2F4E50),
            frontMid: RGB(0x223A3C),
            frontBottom: RGB(0x152527),
            accent: RGB(0xDCBA69),
            accentLight: RGB(0xF7E8BC),
            accentDark: RGB(0x8D6E25),
            highlightGlow: RGB(0x82C7C2, alpha: 0.18),
            isLight: false,
            textureKind: .architecturalMatte,
            noiseSeed: 9109,
            backRimAlpha: 0.26,
            frontTopHighlightAlpha: 0.32,
            frontBorderAlpha: 0.15,
            showLeftSpine: false,
            spineColor: RGB(0x172A2B),
            spineTrim: RGB(0xDCBA69),
            bandColor: nil,
            bandTrim: nil,
            brassCornerProtectors: true,
            peekTabs: [
                PeekTab(x: 696, width: 118, height: 54, color: RGB(0xDCBA69), borderColor: RGB(0x000000, alpha: 0.18))
            ],
            sheetTint: RGB(0xF7F8F5),
            sheetLineColor: RGB(0xB4C5C4, alpha: 0.58),
            sheetTilt: -0.016
        )
        return renderExecutiveFolder(palette: palette) { ctx, center in
            // Subtle architectural quadrant lines on front face
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xDCBA69, alpha: 0.10).cg)
            ctx.setLineWidth(1.5)
            ctx.move(to: CGPoint(x: center.x, y: folderBottom + 36))
            ctx.addLine(to: CGPoint(x: center.x, y: folderFrontTop - 36))
            ctx.move(to: CGPoint(x: folderLeft + 46, y: center.y))
            ctx.addLine(to: CGPoint(x: folderRight - 46, y: center.y))
            ctx.strokePath()
            ctx.restoreGState()

            drawStrategyCompassEmblem(ctx, center: center)
        }
    }

    // MARK: - 10. Expenses

    private static func renderExpenses() -> CGImage {
        let palette = Palette(
            backTop: RGB(0xE6E2D8),
            backBottom: RGB(0xCFC9BC),
            frontTop: RGB(0xF6F3EC),
            frontMid: RGB(0xECE7DC),
            frontBottom: RGB(0xDBD5C7),
            accent: RGB(0x1E654F),
            accentLight: RGB(0x3B9679),
            accentDark: RGB(0x124032),
            highlightGlow: RGB(0xFFFFFF, alpha: 0.45),
            isLight: true,
            textureKind: .cottonBond,
            noiseSeed: 9110,
            backRimAlpha: 0.52,
            frontTopHighlightAlpha: 0.70,
            frontBorderAlpha: 0.24,
            showLeftSpine: false,
            spineColor: RGB(0x2F353F),
            spineTrim: RGB(0xC9A654),
            bandColor: RGB(0x2D333C, alpha: 0.96),
            bandTrim: RGB(0x1E654F, alpha: 0.92),
            brassCornerProtectors: false,
            peekTabs: [
                PeekTab(x: 682, width: 124, height: 58, color: RGB(0x1F6952), borderColor: RGB(0x000000, alpha: 0.14))
            ],
            sheetTint: RGB(0xFCFDFB),
            sheetLineColor: RGB(0xB4CCC2, alpha: 0.65),
            sheetTilt: 0.016
        )
        return renderExecutiveFolder(palette: palette) { ctx, center in
            drawExpensesEmblem(ctx, center: CGPoint(x: center.x, y: center.y + 8))
        }
    }

    // MARK: - Shared Executive Folder Shell

    private static func renderExecutiveFolder(
        palette: Palette,
        drawEmblem: (CGContext, CGPoint) -> Void
    ) -> CGImage {
        let ctx = makeContext(size: Int(S))
        let back = folderBackPath()
        let front = folderFrontPath(topY: folderFrontTop)
        let fullBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom)
        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        // 1. Ambient shadow
        drawAmbientFolderShadow(ctx)

        // 2. Folder back panel
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [palette.backTop, palette.backBottom],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        applySurfaceTexture(ctx, rect: fullBounds, kind: palette.textureKind, isLight: palette.isLight, seed: palette.noiseSeed)
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: palette.backRimAlpha)
        if palette.isLight {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // 3. Peeking colored index tabs
        for tab in palette.peekTabs {
            let tabRect = CGRect(x: tab.x, y: folderFrontTop - 36, width: tab.width, height: tab.height + 36)
            let tp = CGPath(roundedRect: tabRect, cornerWidth: 18, cornerHeight: 18, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 8, color: RGB(0x000000, alpha: 0.18).cg)
            ctx.addPath(tp)
            ctx.setFillColor(tab.color.cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(tp)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [tab.color.blended(with: RGB(0xFFFFFF), amount: 0.18), tab.color.blended(with: RGB(0x000000), amount: 0.12)],
                start: CGPoint(x: tabRect.midX, y: tabRect.maxY),
                end: CGPoint(x: tabRect.midX, y: tabRect.minY)
            )
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(tp)
            ctx.setStrokeColor(tab.borderColor.cg)
            ctx.setLineWidth(1.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // 4. Peeking executive paper sheet
        ctx.saveGState()
        ctx.translateBy(x: 512, y: 690)
        ctx.rotate(by: palette.sheetTilt)
        let sheetRect = CGRect(x: -366, y: -90, width: 732, height: 158)
        drawPaperSheet(ctx, rect: sheetRect, tint: palette.sheetTint, corner: 20)
        // Subtle executive header lines on peeking sheet
        ctx.setStrokeColor(palette.sheetLineColor.cg)
        ctx.setLineWidth(2.5)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: sheetRect.minX + 36, y: sheetRect.maxY - 26))
        ctx.addLine(to: CGPoint(x: sheetRect.minX + 188, y: sheetRect.maxY - 26))
        ctx.move(to: CGPoint(x: sheetRect.minX + 36, y: sheetRect.maxY - 46))
        ctx.addLine(to: CGPoint(x: sheetRect.maxX - 44, y: sheetRect.maxY - 46))
        ctx.strokePath()
        ctx.restoreGState()

        // 5. Front drop shadow on sheet
        drawFrontDropShadow(ctx, front: front)

        // 6. Front panel base gradient & texture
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

        // Soft upper studio sheen
        drawRadialGradient(
            ctx,
            colors: [palette.highlightGlow, palette.highlightGlow.alpha(0.0)],
            center: CGPoint(x: 340, y: 650),
            radius: 490
        )

        applySurfaceTexture(ctx, rect: frontBounds, kind: palette.textureKind, isLight: palette.isLight, seed: palette.noiseSeed &+ 41)

        // Left tailored buckram spine strip
        if palette.showLeftSpine {
            let spineRect = CGRect(x: folderLeft, y: folderBottom, width: 76, height: folderFrontTop - folderBottom)
            ctx.saveGState()
            ctx.addRect(spineRect)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [
                    palette.spineColor.blended(with: RGB(0xFFFFFF), amount: 0.08),
                    palette.spineColor,
                    palette.spineColor.blended(with: RGB(0x000000), amount: 0.22)
                ],
                start: CGPoint(x: spineRect.minX, y: spineRect.midY),
                end: CGPoint(x: spineRect.maxX, y: spineRect.midY)
            )
            ctx.restoreGState()
            // Twin foil lines along spine seam
            ctx.setStrokeColor(palette.spineTrim.alpha(0.85).cg)
            ctx.setLineWidth(3.0)
            ctx.move(to: CGPoint(x: spineRect.maxX, y: folderBottom))
            ctx.addLine(to: CGPoint(x: spineRect.maxX, y: folderFrontTop))
            ctx.strokePath()
            ctx.setStrokeColor(palette.spineTrim.alpha(0.32).cg)
            ctx.setLineWidth(1.5)
            ctx.move(to: CGPoint(x: spineRect.maxX - 10, y: folderBottom))
            ctx.addLine(to: CGPoint(x: spineRect.maxX - 10, y: folderFrontTop))
            ctx.strokePath()
        }

        // Bottom architectural accent band
        if let band = palette.bandColor {
            let bandH: CGFloat = 68
            let bandRect = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: bandH)
            ctx.setFillColor(band.cg)
            ctx.fill(bandRect)
            if let trim = palette.bandTrim {
                ctx.setFillColor(trim.cg)
                ctx.fill(CGRect(x: folderLeft, y: folderBottom + bandH, width: folderRight - folderLeft, height: 5))
            }
        }

        // Optional brass corner protectors (bottom corners)
        if palette.brassCornerProtectors {
            drawBrassCornerProtector(ctx, isLeft: true)
            drawBrassCornerProtector(ctx, isLeft: false)
        }

        // Custom emblem
        let emblemCenter = CGPoint(x: 512, y: (folderFrontTop + folderBottom) * 0.5 + (palette.bandColor != nil ? 22 : 0))
        drawEmblem(ctx, emblemCenter)

        ctx.restoreGState()

        // 7. Front bevel & subtle rim highlights
        drawFrontLipHighlights(
            ctx,
            path: front,
            topHighlightAlpha: palette.frontTopHighlightAlpha,
            borderAlpha: palette.frontBorderAlpha
        )

        // Subtle outer border for light folders
        if palette.isLight {
            ctx.saveGState()
            ctx.addPath(front)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Brass top-tab corner accent bar (clean visual anchor at 32px)
        let tabBarRect = CGRect(x: folderLeft + 44, y: tabTopY - 38, width: 120, height: 11)
        let tabBarPath = CGPath(roundedRect: tabBarRect, cornerWidth: 5.5, cornerHeight: 5.5, transform: nil)
        ctx.saveGState()
        ctx.addPath(tabBarPath)
        ctx.setFillColor((palette.isLight ? palette.accent : palette.accent.blended(with: RGB(0xFFFFFF), amount: 0.14)).alpha(0.88).cg)
        ctx.fillPath()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - Surface Textures & Trim

    private static func applySurfaceTexture(_ ctx: CGContext, rect: CGRect, kind: TextureKind, isLight: Bool, seed: UInt64) {
        switch kind {
        case .fineLeather:
            drawPebbleLeatherTexture(ctx, rect: rect, opacity: 0.12, seed: seed)
        case .linenWeave:
            ctx.saveGState()
            ctx.setStrokeColor(RGB(isLight ? 0x000000 : 0xFFFFFF, alpha: isLight ? 0.025 : 0.035).cg)
            ctx.setLineWidth(1.0)
            var y = rect.minY
            while y < rect.maxY {
                ctx.move(to: CGPoint(x: rect.minX, y: y))
                ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
                y += 10
            }
            var x = rect.minX
            while x < rect.maxX {
                ctx.move(to: CGPoint(x: x, y: rect.minY))
                ctx.addLine(to: CGPoint(x: x, y: rect.maxY))
                x += 10
            }
            ctx.strokePath()
            ctx.restoreGState()
            addSubtleNoise(ctx, rect: rect, opacity: 0.055, seed: seed, blend: .softLight)
        case .cottonBond:
            addSubtleNoise(ctx, rect: rect, opacity: isLight ? 0.045 : 0.06, seed: seed, blend: .softLight)
        case .herringbone:
            drawTwillPattern(ctx, rect: rect, lineColor: RGB(0xFFFFFF, alpha: 0.04), spacing: 12, lineWidth: 2.0, seed: seed)
        case .architecturalMatte:
            ctx.saveGState()
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.03).cg)
            ctx.setLineWidth(1.0)
            let step: CGFloat = 44
            var y = rect.minY
            while y < rect.maxY {
                ctx.move(to: CGPoint(x: rect.minX, y: y))
                ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
                y += step
            }
            var x = rect.minX
            while x < rect.maxX {
                ctx.move(to: CGPoint(x: x, y: rect.minY))
                ctx.addLine(to: CGPoint(x: x, y: rect.maxY))
                x += step
            }
            ctx.strokePath()
            ctx.restoreGState()
            addSubtleNoise(ctx, rect: rect, opacity: 0.05, seed: seed, blend: .softLight)
        }
    }

    private static func drawInnerHairlineFrame(_ ctx: CGContext, color: RGB, leftInset: CGFloat = 40) {
        let rect = CGRect(
            x: folderLeft + leftInset,
            y: folderBottom + 36,
            width: (folderRight - 40) - (folderLeft + leftInset),
            height: (folderFrontTop - 36) - (folderBottom + 36)
        )
        let path = CGPath(roundedRect: rect, cornerWidth: 32, cornerHeight: 32, transform: nil)
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(2.0)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawBrassCornerProtector(_ ctx: CGContext, isLeft: Bool) {
        let p = CGMutablePath()
        let size: CGFloat = 104
        if isLeft {
            p.move(to: CGPoint(x: folderLeft, y: folderBottom))
            p.addLine(to: CGPoint(x: folderLeft + size, y: folderBottom))
            p.addLine(to: CGPoint(x: folderLeft, y: folderBottom + size))
        } else {
            p.move(to: CGPoint(x: folderRight, y: folderBottom))
            p.addLine(to: CGPoint(x: folderRight - size, y: folderBottom))
            p.addLine(to: CGPoint(x: folderRight, y: folderBottom + size))
        }
        p.closeSubpath()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xF5E0A3), RGB(0xC9A048), RGB(0x7C5E1D)],
            start: CGPoint(x: isLeft ? folderLeft : folderRight, y: folderBottom + size),
            end: CGPoint(x: isLeft ? folderLeft + size : folderRight - size, y: folderBottom)
        )
        ctx.restoreGState()

        let rivetCenter = CGPoint(x: isLeft ? folderLeft + 34 : folderRight - 34, y: folderBottom + 34)
        drawMetallicRivet(ctx, center: rivetCenter, radius: 9, baseColor: 0xB8913A)
    }

    private static func drawSteelStaple(_ ctx: CGContext, x: CGFloat, y: CGFloat) {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 4, color: RGB(0x000000, alpha: 0.25).cg)
        ctx.translateBy(x: x, y: y)
        ctx.rotate(by: -0.35)
        let r = CGRect(x: -24, y: -4.5, width: 48, height: 9)
        let p = CGPath(roundedRect: r, cornerWidth: 4, cornerHeight: 4, transform: nil)
        ctx.addPath(p)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0xE8EEF5), RGB(0x9BA6B4), RGB(0x6D7785)], start: CGPoint(x: 0, y: 5), end: CGPoint(x: 0, y: -5))
        ctx.restoreGState()
    }

    private static func drawStatusCreaseBar(_ ctx: CGContext, y: CGFloat, dotColor: RGB) {
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.16).cg)
        ctx.setLineWidth(2.5)
        ctx.move(to: CGPoint(x: folderLeft + 52, y: y))
        ctx.addLine(to: CGPoint(x: folderRight - 52, y: y))
        ctx.strokePath()

        let dotRect = CGRect(x: folderRight - 84, y: y - 10, width: 20, height: 20)
        ctx.addEllipse(in: dotRect)
        ctx.setFillColor(dotColor.cg)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func drawExecutiveMedallion(_ ctx: CGContext, center: CGPoint, radius: CGFloat, fillTop: RGB, fillBottom: RGB, ringColor: RGB) {
        let outer = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x000000, alpha: 0.34).cg)
        ctx.addEllipse(in: outer)
        ctx.setFillColor(fillBottom.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: outer)
        ctx.clip()
        drawLinearGradient(ctx, colors: [fillTop, fillBottom], start: CGPoint(x: center.x, y: outer.maxY), end: CGPoint(x: center.x, y: outer.minY))
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: outer)
        ctx.setStrokeColor(ringColor.alpha(0.88).cg)
        ctx.setLineWidth(5.5)
        ctx.strokePath()

        let inner = outer.insetBy(dx: 14, dy: 14)
        ctx.addEllipse(in: inner)
        ctx.setStrokeColor(ringColor.alpha(0.28).cg)
        ctx.setLineWidth(1.5)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - Bespoke Executive Emblems

    private static func drawBriefcaseEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y - 6)

        // Handle arch
        let handlePath = CGMutablePath()
        handlePath.addRoundedRect(in: CGRect(x: -50, y: 52, width: 100, height: 60), cornerWidth: 20, cornerHeight: 20)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: RGB(0x000000, alpha: 0.38).cg)
        ctx.addPath(handlePath)
        ctx.setStrokeColor(RGB(0xE8C872).cg)
        ctx.setLineWidth(18)
        ctx.strokePath()
        ctx.restoreGState()

        // Main body
        let bodyRect = CGRect(x: -118, y: -74, width: 236, height: 152)
        let bodyPath = CGPath(roundedRect: bodyRect, cornerWidth: 26, cornerHeight: 26, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x000000, alpha: 0.42).cg)
        ctx.addPath(bodyPath)
        ctx.setFillColor(RGB(0xD4AF5A).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bodyPath)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0xF6E1A4), RGB(0xD4AF5A), RGB(0xA68132)],
            start: CGPoint(x: 0, y: bodyRect.maxY),
            end: CGPoint(x: 0, y: bodyRect.minY)
        )
        // Upper lid flap
        let flap = CGMutablePath()
        flap.move(to: CGPoint(x: -124, y: 84))
        flap.addLine(to: CGPoint(x: 124, y: 84))
        flap.addLine(to: CGPoint(x: 124, y: 12))
        flap.addQuadCurve(to: CGPoint(x: -124, y: 12), control: CGPoint(x: 0, y: -18))
        flap.closeSubpath()
        ctx.addPath(flap)
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.16).cg)
        ctx.fillPath()
        ctx.addPath(flap)
        ctx.setStrokeColor(RGB(0x6E5118, alpha: 0.55).cg)
        ctx.setLineWidth(4.0)
        ctx.strokePath()
        ctx.restoreGState()

        // Center brass clasp plate
        let claspRect = CGRect(x: -24, y: -22, width: 48, height: 42)
        let claspPath = CGPath(roundedRect: claspRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 6, color: RGB(0x000000, alpha: 0.30).cg)
        ctx.addPath(claspPath)
        ctx.setFillColor(RGB(0x1B2D4C).cg)
        ctx.fillPath()
        ctx.addPath(claspPath)
        ctx.setStrokeColor(RGB(0xFAF0CB).cg)
        ctx.setLineWidth(4.0)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.restoreGState()
    }

    private static func drawFinanceChartEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y - 10)

        // Baseline rule
        ctx.setStrokeColor(RGB(0xFAF0C8, alpha: 0.85).cg)
        ctx.setLineWidth(12)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: -162, y: -124))
        ctx.addLine(to: CGPoint(x: 162, y: -124))
        ctx.strokePath()

        // Three rising beveled bars
        let bars: [(x: CGFloat, h: CGFloat, top: RGB, bot: RGB)] = [
            (-132, 102, RGB(0xA6D5C0), RGB(0x5B9F82)),
            (-40, 166, RGB(0xFAF0C8), RGB(0xDFBC68)),
            (52, 232, RGB(0xFBE8A6), RGB(0xC99E3D)),
        ]
        for b in bars {
            let rect = CGRect(x: b.x, y: -116, width: 70, height: b.h)
            let p = CGPath(roundedRect: rect, cornerWidth: 14, cornerHeight: 14, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x000000, alpha: 0.30).cg)
            ctx.addPath(p)
            ctx.setFillColor(b.bot.cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(p)
            ctx.clip()
            drawLinearGradient(ctx, colors: [b.top, b.bot], start: CGPoint(x: rect.midX, y: rect.maxY), end: CGPoint(x: rect.midX, y: rect.minY))
            ctx.restoreGState()
        }

        // Bold sweeping upward trend arrow
        let arrowLine = CGMutablePath()
        arrowLine.move(to: CGPoint(x: -146, y: 12))
        arrowLine.addLine(to: CGPoint(x: -22, y: 88))
        arrowLine.addLine(to: CGPoint(x: 34, y: 54))
        arrowLine.addLine(to: CGPoint(x: 138, y: 148))
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: RGB(0x000000, alpha: 0.34).cg)
        ctx.addPath(arrowLine)
        ctx.setStrokeColor(RGB(0xFFFFFF).cg)
        ctx.setLineWidth(18)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.strokePath()

        let head = CGMutablePath()
        head.move(to: CGPoint(x: 84, y: 152))
        head.addLine(to: CGPoint(x: 144, y: 152))
        head.addLine(to: CGPoint(x: 144, y: 92))
        ctx.addPath(head)
        ctx.setStrokeColor(RGB(0xFFFFFF).cg)
        ctx.setLineWidth(18)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()

        ctx.restoreGState()
    }

    private static func drawInvoiceEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        // Notched receipt silhouette
        let left: CGFloat = -114
        let right: CGFloat = 114
        let top: CGFloat = 148
        let bot: CGFloat = -132
        let p = CGMutablePath()
        p.move(to: CGPoint(x: left + 22, y: top))
        p.addLine(to: CGPoint(x: right - 22, y: top))
        p.addArc(tangent1End: CGPoint(x: right, y: top), tangent2End: CGPoint(x: right, y: top - 22), radius: 22)
        p.addLine(to: CGPoint(x: right, y: bot))
        let teeth = 6
        let step = (right - left) / CGFloat(teeth)
        for i in stride(from: teeth - 1, through: 0, by: -1) {
            let xMid = left + (CGFloat(i) + 0.5) * step
            let xStart = left + CGFloat(i) * step
            p.addLine(to: CGPoint(x: xMid, y: bot - 20))
            p.addLine(to: CGPoint(x: xStart, y: bot))
        }
        p.addLine(to: CGPoint(x: left, y: top - 22))
        p.addArc(tangent1End: CGPoint(x: left, y: top), tangent2End: CGPoint(x: left + 22, y: top), radius: 22)
        p.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x16293D, alpha: 0.22).cg)
        ctx.addPath(p)
        ctx.setFillColor(RGB(0x28476B).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x2F527B), RGB(0x1B324D)], start: CGPoint(x: 0, y: top), end: CGPoint(x: 0, y: bot - 20))
        ctx.restoreGState()

        // Bold ivory header stripe inside invoice
        let hdr = CGPath(roundedRect: CGRect(x: -74, y: 78, width: 102, height: 24), cornerWidth: 10, cornerHeight: 10, transform: nil)
        ctx.addPath(hdr)
        ctx.setFillColor(RGB(0xE8C974).cg)
        ctx.fillPath()

        // Crisp invoice line items
        ctx.setStrokeColor(RGB(0xEBF1F8, alpha: 0.88).cg)
        ctx.setLineWidth(12)
        ctx.setLineCap(.round)
        let rows: [(y: CGFloat, rightX: CGFloat)] = [
            (32, 72),
            (-12, 52),
            (-56, 72),
        ]
        for row in rows {
            ctx.move(to: CGPoint(x: -74, y: row.y))
            ctx.addLine(to: CGPoint(x: row.rightX - 44, y: row.y))
            ctx.strokePath()
            ctx.addEllipse(in: CGRect(x: row.rightX - 18, y: row.y - 7, width: 14, height: 14))
            ctx.setFillColor(RGB(0xDFBC68).cg)
            ctx.fillPath()
        }

        // Emerald PAID circular stamp badge overlapping lower right
        let badgeCenter = CGPoint(x: 84, y: -92)
        let badgeRect = CGRect(x: badgeCenter.x - 56, y: badgeCenter.y - 56, width: 112, height: 112)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: RGB(0x000000, alpha: 0.28).cg)
        ctx.addEllipse(in: badgeRect)
        ctx.setFillColor(RGB(0x236E56).cg)
        ctx.fillPath()
        ctx.addEllipse(in: badgeRect)
        ctx.setStrokeColor(RGB(0xFAF8F2).cg)
        ctx.setLineWidth(6)
        ctx.strokePath()

        // Crisp check mark
        ctx.setStrokeColor(RGB(0xFFFFFF).cg)
        ctx.setLineWidth(13)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.move(to: CGPoint(x: badgeCenter.x - 22, y: badgeCenter.y))
        ctx.addLine(to: CGPoint(x: badgeCenter.x - 5, y: badgeCenter.y - 18))
        ctx.addLine(to: CGPoint(x: badgeCenter.x + 25, y: badgeCenter.y + 18))
        ctx.strokePath()
        ctx.restoreGState()

        ctx.restoreGState()
    }

    private static func drawContractEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y + 4)

        // Document body
        let docRect = CGRect(x: -128, y: -138, width: 230, height: 286)
        let docPath = CGPath(roundedRect: docRect, cornerWidth: 26, cornerHeight: 26, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x000000, alpha: 0.36).cg)
        ctx.addPath(docPath)
        ctx.setFillColor(RGB(0xFBF8F0).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Top gold title bar & text rules
        ctx.setFillColor(RGB(0xD8B464).cg)
        ctx.addPath(CGPath(roundedRect: CGRect(x: -92, y: 86, width: 120, height: 20), cornerWidth: 8, cornerHeight: 8, transform: nil))
        ctx.fillPath()

        ctx.setStrokeColor(RGB(0x8E939E).cg)
        ctx.setLineWidth(11)
        ctx.setLineCap(.round)
        for y in [46, 8, -30] as [CGFloat] {
            ctx.move(to: CGPoint(x: -92, y: y))
            ctx.addLine(to: CGPoint(x: y == -30 ? 4 : 64, y: y))
        }
        ctx.strokePath()

        // Elegant handwritten signature flourish
        ctx.setStrokeColor(RGB(0x283244).cg)
        ctx.setLineWidth(9)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        let sig = CGMutablePath()
        sig.move(to: CGPoint(x: -92, y: -86))
        sig.addCurve(to: CGPoint(x: -36, y: -74), control1: CGPoint(x: -74, y: -48), control2: CGPoint(x: -54, y: -112))
        sig.addCurve(to: CGPoint(x: 16, y: -88), control1: CGPoint(x: -16, y: -56), control2: CGPoint(x: -2, y: -96))
        ctx.addPath(sig)
        ctx.strokePath()

        // Crimson wax seal with dual ribbon tails
        let sealCenter = CGPoint(x: 88, y: -74)
        let ribbon = CGMutablePath()
        ribbon.move(to: CGPoint(x: sealCenter.x - 16, y: sealCenter.y - 24))
        ribbon.addLine(to: CGPoint(x: sealCenter.x - 40, y: sealCenter.y - 102))
        ribbon.addLine(to: CGPoint(x: sealCenter.x - 16, y: sealCenter.y - 84))
        ribbon.addLine(to: CGPoint(x: sealCenter.x - 2, y: sealCenter.y - 108))
        ribbon.addLine(to: CGPoint(x: sealCenter.x + 8, y: sealCenter.y - 32))
        ribbon.closeSubpath()

        ribbon.move(to: CGPoint(x: sealCenter.x + 4, y: sealCenter.y - 24))
        ribbon.addLine(to: CGPoint(x: sealCenter.x + 26, y: sealCenter.y - 106))
        ribbon.addLine(to: CGPoint(x: sealCenter.x + 44, y: sealCenter.y - 86))
        ribbon.addLine(to: CGPoint(x: sealCenter.x + 62, y: sealCenter.y - 98))
        ribbon.addLine(to: CGPoint(x: sealCenter.x + 26, y: sealCenter.y - 20))
        ribbon.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 12, color: RGB(0x000000, alpha: 0.34).cg)
        ctx.addPath(ribbon)
        ctx.setFillColor(RGB(0x8D262D).cg)
        ctx.fillPath()
        ctx.restoreGState()

        let sealStar = drawStarPath(center: sealCenter, outerRadius: 56, innerRadius: 46, points: 12)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: RGB(0x000000, alpha: 0.36).cg)
        ctx.addPath(sealStar)
        ctx.setFillColor(RGB(0xA6323A).cg)
        ctx.fillPath()
        ctx.restoreGState()

        let innerSeal = CGRect(x: sealCenter.x - 36, y: sealCenter.y - 36, width: 72, height: 72)
        ctx.addEllipse(in: innerSeal)
        ctx.setStrokeColor(RGB(0xF6E2AC, alpha: 0.85).cg)
        ctx.setLineWidth(4.5)
        ctx.strokePath()

        ctx.restoreGState()
    }

    private static func drawMeetingCalendarEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y - 8)

        let cardRect = CGRect(x: -146, y: -130, width: 292, height: 248)
        let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 34, cornerHeight: 34, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x000000, alpha: 0.28).cg)
        ctx.addPath(cardPath)
        ctx.setFillColor(RGB(0xF7FAFC).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.clip()
        // Navy header bar
        let headerRect = CGRect(x: cardRect.minX, y: cardRect.maxY - 74, width: cardRect.width, height: 74)
        ctx.saveGState()
        ctx.addRect(headerRect)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [RGB(0x28496B), RGB(0x1B334D)],
            start: CGPoint(x: 0, y: headerRect.maxY),
            end: CGPoint(x: 0, y: headerRect.minY)
        )
        ctx.restoreGState()
        ctx.restoreGState()

        // Binding lugs
        for lx in [-72, 72] as [CGFloat] {
            let lug = CGPath(roundedRect: CGRect(x: lx - 14, y: cardRect.maxY - 24, width: 28, height: 54), cornerWidth: 14, cornerHeight: 14, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 6, color: RGB(0x000000, alpha: 0.24).cg)
            ctx.addPath(lug)
            ctx.setFillColor(RGB(0xE8C46A).cg)
            ctx.fillPath()
            ctx.addPath(lug)
            ctx.setStrokeColor(RGB(0x1B334D).cg)
            ctx.setLineWidth(4.5)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Clean 3x2 day tiles with gold meeting highlight
        let cellW: CGFloat = 56
        let cellH: CGFloat = 44
        let gapX: CGFloat = 22
        let gapY: CGFloat = 22
        let startX: CGFloat = -((cellW * 3 + gapX * 2) * 0.5)
        let startY: CGFloat = -10
        for row in 0..<2 {
            for col in 0..<3 {
                let x = startX + CGFloat(col) * (cellW + gapX)
                let y = startY - CGFloat(row) * (cellH + gapY)
                let tile = CGPath(roundedRect: CGRect(x: x, y: y - cellH, width: cellW, height: cellH), cornerWidth: 11, cornerHeight: 11, transform: nil)
                let isMeeting = (row == 0 && col == 1)
                ctx.addPath(tile)
                ctx.setFillColor((isMeeting ? RGB(0xDFB552) : RGB(0xC9D7E5)).cg)
                ctx.fillPath()
            }
        }

        ctx.restoreGState()
    }

    private static func drawClientsEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y - 10)

        // Back partner silhouette (warm brass gold)
        ctx.saveGState()
        ctx.setFillColor(RGB(0xDFBC6F).cg)
        ctx.addEllipse(in: CGRect(x: 18, y: 24, width: 68, height: 68))
        ctx.fillPath()
        let rightShoulders = CGMutablePath()
        rightShoulders.addRoundedRect(in: CGRect(x: -6, y: -64, width: 116, height: 76), cornerWidth: 36, cornerHeight: 36)
        ctx.addPath(rightShoulders)
        ctx.fillPath()
        ctx.restoreGState()

        // Front primary client silhouette (crisp ivory)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: -4, height: -4), blur: 10, color: RGB(0x000000, alpha: 0.34).cg)
        ctx.setFillColor(RGB(0xFAF8F2).cg)
        ctx.addEllipse(in: CGRect(x: -62, y: 12, width: 82, height: 82))
        ctx.fillPath()
        let leftShoulders = CGMutablePath()
        leftShoulders.addRoundedRect(in: CGRect(x: -96, y: -88, width: 150, height: 90), cornerWidth: 42, cornerHeight: 42)
        ctx.addPath(leftShoulders)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.restoreGState()
    }

    private static func drawPeopleBadgeEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        // Lanyard clip above card
        let clipPath = CGPath(roundedRect: CGRect(x: -26, y: 126, width: 52, height: 52), cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.saveGState()
        ctx.addPath(clipPath)
        ctx.setFillColor(RGB(0xC8D2DF).cg)
        ctx.fillPath()
        ctx.addPath(CGPath(roundedRect: CGRect(x: -11, y: 146, width: 22, height: 18), cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.setFillColor(RGB(0x414C5E).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Badge card
        let cardRect = CGRect(x: -124, y: -136, width: 248, height: 280)
        let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 30, cornerHeight: 30, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x000000, alpha: 0.30).cg)
        ctx.addPath(cardPath)
        ctx.setFillColor(RGB(0xFAFBFD).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Slot cutout
        ctx.addPath(CGPath(roundedRect: CGRect(x: -36, y: 110, width: 72, height: 16), cornerWidth: 8, cornerHeight: 8, transform: nil))
        ctx.setFillColor(RGB(0x414C5E).cg)
        ctx.fillPath()

        // Avatar circle backdrop
        let avatarRect = CGRect(x: -54, y: -4, width: 108, height: 100)
        ctx.addPath(CGPath(roundedRect: avatarRect, cornerWidth: 22, cornerHeight: 22, transform: nil))
        ctx.setFillColor(RGB(0x527EAE).cg)
        ctx.fillPath()

        ctx.addEllipse(in: CGRect(x: -22, y: 40, width: 44, height: 44))
        ctx.setFillColor(RGB(0xFFFFFF).cg)
        ctx.fillPath()
        ctx.addPath(CGPath(roundedRect: CGRect(x: -36, y: -2, width: 72, height: 38), cornerWidth: 19, cornerHeight: 19, transform: nil))
        ctx.fillPath()

        // Name & role lines
        ctx.addPath(CGPath(roundedRect: CGRect(x: -74, y: -46, width: 148, height: 18), cornerWidth: 9, cornerHeight: 9, transform: nil))
        ctx.setFillColor(RGB(0x364152).cg)
        ctx.fillPath()

        ctx.addPath(CGPath(roundedRect: CGRect(x: -52, y: -80, width: 104, height: 14), cornerWidth: 7, cornerHeight: 7, transform: nil))
        ctx.setFillColor(RGB(0xB4BFCE).cg)
        ctx.fillPath()

        // Verified emerald status bar
        ctx.addPath(CGPath(roundedRect: CGRect(x: -28, y: -112, width: 56, height: 10), cornerWidth: 5, cornerHeight: 5, transform: nil))
        ctx.setFillColor(RGB(0x2C7A63).cg)
        ctx.fillPath()

        ctx.restoreGState()
    }

    private static func drawReportsEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        // Crisp pie chart base (ivory)
        let pieCenter = CGPoint(x: -44, y: 6)
        let pieRadius: CGFloat = 112
        let basePie = CGMutablePath()
        basePie.move(to: pieCenter)
        basePie.addArc(center: pieCenter, radius: pieRadius, startAngle: CGFloat.pi * 0.52, endAngle: CGFloat.pi * 1.52, clockwise: false)
        basePie.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x000000, alpha: 0.34).cg)
        ctx.addPath(basePie)
        ctx.setFillColor(RGB(0xF8F7F2).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Emerald lower-right wedge
        let emWedge = CGMutablePath()
        emWedge.move(to: pieCenter)
        emWedge.addArc(center: pieCenter, radius: pieRadius, startAngle: -0.02, endAngle: -CGFloat.pi * 0.45, clockwise: true)
        emWedge.closeSubpath()
        ctx.addPath(emWedge)
        ctx.setFillColor(RGB(0x3D9477).cg)
        ctx.fillPath()

        // Popped brass-gold highlight slice
        let popped = CGPoint(x: pieCenter.x + 18, y: pieCenter.y + 18)
        let goldWedge = CGMutablePath()
        goldWedge.move(to: popped)
        goldWedge.addArc(center: popped, radius: pieRadius - 6, startAngle: 0.04, endAngle: CGFloat.pi * 0.48, clockwise: false)
        goldWedge.closeSubpath()
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: RGB(0x000000, alpha: 0.32).cg)
        ctx.addPath(goldWedge)
        ctx.setFillColor(RGB(0xE4C16B).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Crisp executive summary bars on the right
        let bars: [(y: CGFloat, w: CGFloat, c: RGB)] = [
            (74, 88, RGB(0xE4C16B)),
            (22, 112, RGB(0xF8F7F2)),
            (-30, 76, RGB(0x9BB5D9)),
            (-82, 98, RGB(0x4CA385)),
        ]
        for b in bars {
            let p = CGPath(roundedRect: CGRect(x: 92, y: b.y, width: b.w, height: 22), cornerWidth: 11, cornerHeight: 11, transform: nil)
            ctx.addPath(p)
            ctx.setFillColor(b.c.cg)
            ctx.fillPath()
        }

        ctx.restoreGState()
    }

    private static func drawStrategyCompassEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        // Outer precision bezel
        let r: CGFloat = 148
        let ringRect = CGRect(x: -r, y: -r, width: r * 2, height: r * 2)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x000000, alpha: 0.34).cg)
        ctx.addEllipse(in: ringRect)
        ctx.setFillColor(RGB(0x182C2E).cg)
        ctx.fillPath()
        ctx.addEllipse(in: ringRect)
        ctx.setStrokeColor(RGB(0xE2C16E).cg)
        ctx.setLineWidth(14)
        ctx.strokePath()
        ctx.restoreGState()

        // Cardinal tick marks
        ctx.setStrokeColor(RGB(0xE2C16E, alpha: 0.72).cg)
        ctx.setLineWidth(5)
        ctx.setLineCap(.round)
        for angle in [0, CGFloat.pi * 0.5, CGFloat.pi, CGFloat.pi * 1.5] {
            let x1 = cos(angle) * (r - 36)
            let y1 = sin(angle) * (r - 36)
            let x2 = cos(angle) * (r - 18)
            let y2 = sin(angle) * (r - 18)
            ctx.move(to: CGPoint(x: x1, y: y1))
            ctx.addLine(to: CGPoint(x: x2, y: y2))
        }
        ctx.strokePath()

        // Tilted precision compass diamond needle (NE brass, SW ivory)
        ctx.saveGState()
        ctx.rotate(by: -0.68)

        let north = CGMutablePath()
        north.move(to: CGPoint(x: 0, y: 112))
        north.addLine(to: CGPoint(x: 34, y: 0))
        north.addLine(to: CGPoint(x: -34, y: 0))
        north.closeSubpath()
        ctx.addPath(north)
        ctx.setFillColor(RGB(0xF6DE99).cg)
        ctx.fillPath()

        let south = CGMutablePath()
        south.move(to: CGPoint(x: 0, y: -112))
        south.addLine(to: CGPoint(x: 34, y: 0))
        south.addLine(to: CGPoint(x: -34, y: 0))
        south.closeSubpath()
        ctx.addPath(south)
        ctx.setFillColor(RGB(0xE8ECEC).cg)
        ctx.fillPath()

        ctx.restoreGState()

        // Center pivot jewel
        ctx.addEllipse(in: CGRect(x: -16, y: -16, width: 32, height: 32))
        ctx.setFillColor(RGB(0x182C2E).cg)
        ctx.fillPath()
        ctx.addEllipse(in: CGRect(x: -8, y: -8, width: 16, height: 16))
        ctx.setFillColor(RGB(0xE2C16E).cg)
        ctx.fillPath()

        ctx.restoreGState()
    }

    private static func drawExpensesEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        // Back forest-emerald corporate card tilted subtly
        ctx.saveGState()
        ctx.translateBy(x: -24, y: 26)
        ctx.rotate(by: 0.14)
        let backCard = CGPath(roundedRect: CGRect(x: -132, y: -76, width: 248, height: 152), cornerWidth: 22, cornerHeight: 22, transform: nil)
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x000000, alpha: 0.18).cg)
        ctx.addPath(backCard)
        ctx.setFillColor(RGB(0x1F6952).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Front charcoal executive card
        let frontRect = CGRect(x: -138, y: -84, width: 256, height: 162)
        let frontCard = CGPath(roundedRect: frontRect, cornerWidth: 22, cornerHeight: 22, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x182028, alpha: 0.28).cg)
        ctx.addPath(frontCard)
        ctx.setFillColor(RGB(0x2D333C).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(frontCard)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0x3E4652), RGB(0x232830)], start: CGPoint(x: 0, y: frontRect.maxY), end: CGPoint(x: 0, y: frontRect.minY))
        // Magnetic accent strip
        ctx.setFillColor(RGB(0x191D24).cg)
        ctx.fill(CGRect(x: frontRect.minX, y: frontRect.maxY - 48, width: frontRect.width, height: 26))
        ctx.restoreGState()

        // Gold EMV chip
        let chipRect = CGRect(x: -104, y: -12, width: 52, height: 38)
        ctx.addPath(CGPath(roundedRect: chipRect, cornerWidth: 8, cornerHeight: 8, transform: nil))
        ctx.setFillColor(RGB(0xDFBA62).cg)
        ctx.fillPath()
        ctx.setStrokeColor(RGB(0x7A5E1D, alpha: 0.55).cg)
        ctx.setLineWidth(2.5)
        ctx.move(to: CGPoint(x: chipRect.midX, y: chipRect.minY))
        ctx.addLine(to: CGPoint(x: chipRect.midX, y: chipRect.maxY))
        ctx.move(to: CGPoint(x: chipRect.minX, y: chipRect.midY))
        ctx.addLine(to: CGPoint(x: chipRect.maxX, y: chipRect.midY))
        ctx.strokePath()

        // Masked card dots
        for i in 0..<4 {
            let x = -102 + CGFloat(i) * 32
            ctx.addEllipse(in: CGRect(x: x, y: -54, width: 12, height: 12))
        }
        ctx.setFillColor(RGB(0xE8ECEF, alpha: 0.85).cg)
        ctx.fillPath()

        // Protruding brass-gold coin with crisp vector "$"
        let coinCenter = CGPoint(x: 92, y: -62)
        let coinRect = CGRect(x: coinCenter.x - 62, y: coinCenter.y - 62, width: 124, height: 124)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x000000, alpha: 0.28).cg)
        ctx.addEllipse(in: coinRect)
        ctx.setFillColor(RGB(0xD4AF5A).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addEllipse(in: coinRect)
        ctx.clip()
        drawRadialGradient(
            ctx,
            colors: [RGB(0xFAF0C4), RGB(0xD8B45E), RGB(0x9E7A2A)],
            center: CGPoint(x: coinCenter.x - 18, y: coinCenter.y + 22),
            radius: 92
        )
        ctx.restoreGState()

        ctx.addEllipse(in: coinRect.insetBy(dx: 8, dy: 8))
        ctx.setStrokeColor(RGB(0x7E5F1D, alpha: 0.45).cg)
        ctx.setLineWidth(3.0)
        ctx.strokePath()

        // Crisp vector "$" glyph
        ctx.setStrokeColor(RGB(0x3D2E0C).cg)
        ctx.setLineWidth(9.5)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: coinCenter.x, y: coinCenter.y + 38))
        ctx.addLine(to: CGPoint(x: coinCenter.x, y: coinCenter.y - 38))
        ctx.strokePath()

        let sCurve = CGMutablePath()
        sCurve.move(to: CGPoint(x: coinCenter.x + 18, y: coinCenter.y + 18))
        sCurve.addCurve(
            to: CGPoint(x: coinCenter.x - 16, y: coinCenter.y + 14),
            control1: CGPoint(x: coinCenter.x + 16, y: coinCenter.y + 30),
            control2: CGPoint(x: coinCenter.x - 16, y: coinCenter.y + 30)
        )
        sCurve.addCurve(
            to: CGPoint(x: coinCenter.x + 16, y: coinCenter.y - 14),
            control1: CGPoint(x: coinCenter.x - 16, y: coinCenter.y - 2),
            control2: CGPoint(x: coinCenter.x + 16, y: coinCenter.y + 2)
        )
        sCurve.addCurve(
            to: CGPoint(x: coinCenter.x - 18, y: coinCenter.y - 18),
            control1: CGPoint(x: coinCenter.x + 16, y: coinCenter.y - 30),
            control2: CGPoint(x: coinCenter.x - 16, y: coinCenter.y - 30)
        )
        ctx.addPath(sCurve)
        ctx.strokePath()

        ctx.restoreGState()
    }

    // MARK: - Pack Cover Renderer

    private static func renderWorkCover(finance: CGImage, invoices: CGImage, briefcase: CGImage) -> CGImage {
        let w = 1200
        let h = 720
        let wf = CGFloat(w)
        let hf = CGFloat(h)
        let ctx = makeRectContext(width: w, height: h)

        drawLinearGradient(
            ctx,
            colors: [RGB(0x182538), RGB(0x0D1521)],
            start: CGPoint(x: 0, y: hf),
            end: CGPoint(x: wf, y: 0)
        )

        // Subtle architectural hairline grid
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xA6C0E0, alpha: 0.06).cg)
        ctx.setLineWidth(1.0)
        var x: CGFloat = 0
        while x <= wf {
            ctx.move(to: CGPoint(x: x, y: 0))
            ctx.addLine(to: CGPoint(x: x, y: hf))
            x += 60
        }
        var y: CGFloat = 0
        while y <= hf {
            ctx.move(to: CGPoint(x: 0, y: y))
            ctx.addLine(to: CGPoint(x: wf, y: y))
            y += 60
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Warm brass + emerald + steel-blue glows
        drawRadialGradient(ctx, colors: [RGB(0x2D8A6B, alpha: 0.24), RGB(0x2D8A6B, alpha: 0.0)], center: CGPoint(x: 310, y: 340), radius: 380)
        drawRadialGradient(ctx, colors: [RGB(0x7DA7D9, alpha: 0.22), RGB(0x7DA7D9, alpha: 0.0)], center: CGPoint(x: 900, y: 340), radius: 380)
        drawRadialGradient(ctx, colors: [RGB(0xD4AF5A, alpha: 0.28), RGB(0xD4AF5A, alpha: 0.0)], center: CGPoint(x: 600, y: 380), radius: 440)

        let placements: [(img: CGImage, x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
            (finance, 315, 325, 392, 0.14),
            (invoices, 885, 325, 392, -0.14),
            (briefcase, 600, 355, 458, 0.0),
        ]
        for p in placements {
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: p.y)
            ctx.rotate(by: p.angle)
            ctx.setShadow(offset: CGSize(width: 0, height: -22), blur: 40, color: RGB(0x000000, alpha: 0.42).cg)
            ctx.draw(p.img, in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
            ctx.restoreGState()
        }

        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: wf, height: hf), opacity: 0.035, seed: 9199)
        return ctx.makeImage()!
    }
}
