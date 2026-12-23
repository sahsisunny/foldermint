import AppKit
import CoreGraphics
import Foundation

enum StudentPack {
    private struct StationeryStyle {
        let backTop: RGB
        let backBottom: RGB
        let frontTop: RGB
        let frontMid: RGB
        let frontBottom: RGB
        let highlightGlow: RGB
        let isLight: Bool
        let noiseSeed: UInt64
        let backRimAlpha: CGFloat
        let frontTopHighlightAlpha: CGFloat
        let frontBorderAlpha: CGFloat
        let sheetTint: RGB
        let sheetTilt: CGFloat
        let binderRingCount: Int
        let hasRuledLines: Bool
        let ruledLineColor: RGB
        let marginLineColor: RGB?
        let hasGraphGrid: Bool
        let graphMinorColor: RGB
        let graphMajorColor: RGB
        let highlighterTabs: [HighlighterTab]
        let bookmarkRibbon: BookmarkRibbon?
        let leftBookSpineColor: RGB?
    }

    private struct HighlighterTab {
        let x: CGFloat
        let width: CGFloat
        let height: CGFloat
        let color: RGB
        let stripeColor: RGB
    }

    private struct BookmarkRibbon {
        let x: CGFloat
        let width: CGFloat
        let drop: CGFloat
        let color: RGB
        let edgeHighlight: RGB
    }

    static func generate(resourcesDir: URL, coversDir: URL) throws -> PackOutput {
        let packID = "pack-student"
        let category = "Student"
        let coverRel = "IconPacks/Covers/student-cover.png"

        let pack = PackSpec(
            id: packID,
            name: "Student",
            description: "Ten friendly study folders for lectures, exams, homework, labs, textbooks, and campus life.",
            coverImagePath: coverRel,
            isPaid: true,
            sortOrder: 10
        )

        let definitions: [(id: String, name: String, render: () -> CGImage)] = [
            ("study-lectures", "Lectures", renderLectures),
            ("study-exams", "Exams", renderExams),
            ("study-notes", "Notes", renderNotes),
            ("study-math", "Math", renderMath),
            ("study-science", "Science", renderScience),
            ("study-history", "History", renderHistory),
            ("study-literature", "Reading", renderReading),
            ("study-assignments", "Homework", renderHomework),
            ("study-graduation", "Thesis", renderThesis),
            ("study-planner", "Planner", renderPlanner),
        ]

        var specs: [IconSpec] = []
        var rendered: [(String, CGImage)] = []
        var imageByID: [String: CGImage] = [:]

        for def in definitions {
            let relPath = "IconPacks/Student/\(def.id).png"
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

        let cover = renderStudentCover(
            notes: imageByID["study-notes"]!,
            science: imageByID["study-science"]!,
            lectures: imageByID["study-lectures"]!
        )
        try savePNG(cover, to: coversDir.appendingPathComponent("student-cover.png"))

        return PackOutput(pack: pack, icons: specs, rendered: rendered)
    }

    // MARK: - 1. Lectures

    private static func renderLectures() -> CGImage {
        let style = StationeryStyle(
            backTop: RGB(0x2E6CA8),
            backBottom: RGB(0x1D4A78),
            frontTop: RGB(0x458ED2),
            frontMid: RGB(0x3274B5),
            frontBottom: RGB(0x23558A),
            highlightGlow: RGB(0xA9D6FF, alpha: 0.28),
            isLight: false,
            noiseSeed: 10101,
            backRimAlpha: 0.30,
            frontTopHighlightAlpha: 0.42,
            frontBorderAlpha: 0.16,
            sheetTint: RGB(0xFCFBF5),
            sheetTilt: -0.015,
            binderRingCount: 5,
            hasRuledLines: false,
            ruledLineColor: RGB(0xFFFFFF, alpha: 0.08),
            marginLineColor: nil,
            hasGraphGrid: false,
            graphMinorColor: RGB(0x000000, alpha: 0.0),
            graphMajorColor: RGB(0x000000, alpha: 0.0),
            highlighterTabs: [
                HighlighterTab(x: 688, width: 122, height: 60, color: RGB(0xFFE047), stripeColor: RGB(0xFFF39C))
            ],
            bookmarkRibbon: nil,
            leftBookSpineColor: nil
        )
        return renderStudyFolder(style: style) { ctx, center in
            drawLectureBoardEmblem(ctx, center: CGPoint(x: center.x + 18, y: center.y + 4))
        }
    }

    // MARK: - 2. Exams

    private static func renderExams() -> CGImage {
        let style = StationeryStyle(
            backTop: RGB(0xC94736),
            backBottom: RGB(0x8F2E21),
            frontTop: RGB(0xEC6854),
            frontMid: RGB(0xD8523F),
            frontBottom: RGB(0xAD3829),
            highlightGlow: RGB(0xFFC2B5, alpha: 0.26),
            isLight: false,
            noiseSeed: 10102,
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.40,
            frontBorderAlpha: 0.16,
            sheetTint: RGB(0xFFFDF7),
            sheetTilt: 0.016,
            binderRingCount: 0,
            hasRuledLines: true,
            ruledLineColor: RGB(0xFFFFFF, alpha: 0.11),
            marginLineColor: nil,
            hasGraphGrid: false,
            graphMinorColor: RGB(0x000000, alpha: 0.0),
            graphMajorColor: RGB(0x000000, alpha: 0.0),
            highlighterTabs: [
                HighlighterTab(x: 562, width: 112, height: 54, color: RGB(0xFFE14D), stripeColor: RGB(0xFFF4A8)),
                HighlighterTab(x: 686, width: 112, height: 58, color: RGB(0x7CE3B5), stripeColor: RGB(0xC4F7DF))
            ],
            bookmarkRibbon: nil,
            leftBookSpineColor: nil
        )
        return renderStudyFolder(style: style) { ctx, center in
            drawExamEmblem(ctx, center: center)
        }
    }

    // MARK: - 3. Notes (Light notebook sheet with ruled lines + margin)

    private static func renderNotes() -> CGImage {
        let style = StationeryStyle(
            backTop: RGB(0xE8E1CF),
            backBottom: RGB(0xD1C8B4),
            frontTop: RGB(0xFCF9F0),
            frontMid: RGB(0xF6F1E4),
            frontBottom: RGB(0xEAE2CF),
            highlightGlow: RGB(0xFFFFFF, alpha: 0.50),
            isLight: true,
            noiseSeed: 10103,
            backRimAlpha: 0.56,
            frontTopHighlightAlpha: 0.72,
            frontBorderAlpha: 0.24,
            sheetTint: RGB(0xFFFFFF),
            sheetTilt: -0.014,
            binderRingCount: 0,
            hasRuledLines: true,
            ruledLineColor: RGB(0x66A7DE, alpha: 0.42),
            marginLineColor: RGB(0xE87A88, alpha: 0.58),
            hasGraphGrid: false,
            graphMinorColor: RGB(0x000000, alpha: 0.0),
            graphMajorColor: RGB(0x000000, alpha: 0.0),
            highlighterTabs: [
                HighlighterTab(x: 690, width: 118, height: 58, color: RGB(0x52D6B8), stripeColor: RGB(0xA6F2E0))
            ],
            bookmarkRibbon: nil,
            leftBookSpineColor: nil
        )
        return renderStudyFolder(style: style) { ctx, center in
            // Three punched binder holes along left margin
            for hy in [270, 434, 598] as [CGFloat] {
                let holeRect = CGRect(x: folderLeft + 44, y: hy - 18, width: 36, height: 36)
                ctx.saveGState()
                ctx.addEllipse(in: holeRect)
                ctx.setFillColor(RGB(0xD4CCBB).cg)
                ctx.fillPath()
                ctx.addEllipse(in: holeRect.insetBy(dx: 2, dy: 2))
                ctx.setStrokeColor(RGB(0x000000, alpha: 0.14).cg)
                ctx.setLineWidth(2.0)
                ctx.strokePath()
                ctx.restoreGState()
            }
            drawPencilNotesEmblem(ctx, center: CGPoint(x: center.x + 28, y: center.y - 4))
        }
    }

    // MARK: - 4. Math (Light graph-paper grid folder)

    private static func renderMath() -> CGImage {
        let style = StationeryStyle(
            backTop: RGB(0xDCE6F0),
            backBottom: RGB(0xC2D2E2),
            frontTop: RGB(0xF5FAFE),
            frontMid: RGB(0xEAF3FA),
            frontBottom: RGB(0xD8E7F3),
            highlightGlow: RGB(0xFFFFFF, alpha: 0.50),
            isLight: true,
            noiseSeed: 10104,
            backRimAlpha: 0.56,
            frontTopHighlightAlpha: 0.72,
            frontBorderAlpha: 0.24,
            sheetTint: RGB(0xFFFDF2),
            sheetTilt: 0.015,
            binderRingCount: 0,
            hasRuledLines: false,
            ruledLineColor: RGB(0x000000, alpha: 0.0),
            marginLineColor: nil,
            hasGraphGrid: true,
            graphMinorColor: RGB(0x4D94C7, alpha: 0.18),
            graphMajorColor: RGB(0x2B74AB, alpha: 0.34),
            highlighterTabs: [
                HighlighterTab(x: 682, width: 120, height: 56, color: RGB(0xFF9F68), stripeColor: RGB(0xFFD0B2))
            ],
            bookmarkRibbon: nil,
            leftBookSpineColor: nil
        )
        return renderStudyFolder(style: style) { ctx, center in
            drawMathSymbolsEmblem(ctx, center: center)
        }
    }

    // MARK: - 5. Science

    private static func renderScience() -> CGImage {
        let style = StationeryStyle(
            backTop: RGB(0x168274),
            backBottom: RGB(0x0D544B),
            frontTop: RGB(0x26B09D),
            frontMid: RGB(0x199383),
            frontBottom: RGB(0x106B5F),
            highlightGlow: RGB(0x98F5E1, alpha: 0.26),
            isLight: false,
            noiseSeed: 10105,
            backRimAlpha: 0.30,
            frontTopHighlightAlpha: 0.42,
            frontBorderAlpha: 0.16,
            sheetTint: RGB(0xF6FBF9),
            sheetTilt: -0.016,
            binderRingCount: 0,
            hasRuledLines: false,
            ruledLineColor: RGB(0x000000, alpha: 0.0),
            marginLineColor: nil,
            hasGraphGrid: true,
            graphMinorColor: RGB(0xFFFFFF, alpha: 0.06),
            graphMajorColor: RGB(0xFFFFFF, alpha: 0.12),
            highlighterTabs: [
                HighlighterTab(x: 678, width: 122, height: 58, color: RGB(0xB8F04A), stripeColor: RGB(0xE1FFA0))
            ],
            bookmarkRibbon: nil,
            leftBookSpineColor: nil
        )
        return renderStudyFolder(style: style) { ctx, center in
            drawScienceFlaskEmblem(ctx, center: CGPoint(x: center.x, y: center.y - 4))
        }
    }

    // MARK: - 6. History

    private static func renderHistory() -> CGImage {
        let style = StationeryStyle(
            backTop: RGB(0x8C5633),
            backBottom: RGB(0x5E361D),
            frontTop: RGB(0xB8764A),
            frontMid: RGB(0x9B5E38),
            frontBottom: RGB(0x734224),
            highlightGlow: RGB(0xFFD2A6, alpha: 0.22),
            isLight: false,
            noiseSeed: 10106,
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.36,
            frontBorderAlpha: 0.15,
            sheetTint: RGB(0xFBF2DE),
            sheetTilt: 0.014,
            binderRingCount: 0,
            hasRuledLines: false,
            ruledLineColor: RGB(0x000000, alpha: 0.0),
            marginLineColor: nil,
            hasGraphGrid: false,
            graphMinorColor: RGB(0x000000, alpha: 0.0),
            graphMajorColor: RGB(0x000000, alpha: 0.0),
            highlighterTabs: [],
            bookmarkRibbon: BookmarkRibbon(
                x: 204,
                width: 58,
                drop: 186,
                color: RGB(0xA62D38),
                edgeHighlight: RGB(0xDE6873)
            ),
            leftBookSpineColor: RGB(0x5A331C)
        )
        return renderStudyFolder(style: style) { ctx, center in
            drawHistoryTempleEmblem(ctx, center: CGPoint(x: center.x + 14, y: center.y - 4))
        }
    }

    // MARK: - 7. Reading (Literature)

    private static func renderReading() -> CGImage {
        let style = StationeryStyle(
            backTop: RGB(0x702C42),
            backBottom: RGB(0x471828),
            frontTop: RGB(0x9E4360),
            frontMid: RGB(0x82324B),
            frontBottom: RGB(0x5C2034),
            highlightGlow: RGB(0xF4B6CA, alpha: 0.22),
            isLight: false,
            noiseSeed: 10107,
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.36,
            frontBorderAlpha: 0.15,
            sheetTint: RGB(0xFCF7EB),
            sheetTilt: -0.012,
            binderRingCount: 0,
            hasRuledLines: false,
            ruledLineColor: RGB(0x000000, alpha: 0.0),
            marginLineColor: nil,
            hasGraphGrid: false,
            graphMinorColor: RGB(0x000000, alpha: 0.0),
            graphMajorColor: RGB(0x000000, alpha: 0.0),
            highlighterTabs: [],
            bookmarkRibbon: BookmarkRibbon(
                x: 752,
                width: 56,
                drop: 198,
                color: RGB(0xE8BE55),
                edgeHighlight: RGB(0xFFF0B3)
            ),
            leftBookSpineColor: RGB(0x4D1A2B)
        )
        return renderStudyFolder(style: style) { ctx, center in
            drawOpenBookEmblem(ctx, center: CGPoint(x: center.x + 10, y: center.y - 6))
        }
    }

    // MARK: - 8. Homework (Assignments)

    private static func renderHomework() -> CGImage {
        let style = StationeryStyle(
            backTop: RGB(0xD48B22),
            backBottom: RGB(0x9C5E0E),
            frontTop: RGB(0xFAB948),
            frontMid: RGB(0xEA9E2E),
            frontBottom: RGB(0xC67814),
            highlightGlow: RGB(0xFFF0B8, alpha: 0.32),
            isLight: false,
            noiseSeed: 10108,
            backRimAlpha: 0.34,
            frontTopHighlightAlpha: 0.48,
            frontBorderAlpha: 0.18,
            sheetTint: RGB(0xFFFDF5),
            sheetTilt: 0.015,
            binderRingCount: 0,
            hasRuledLines: true,
            ruledLineColor: RGB(0x7A4708, alpha: 0.14),
            marginLineColor: nil,
            hasGraphGrid: false,
            graphMinorColor: RGB(0x000000, alpha: 0.0),
            graphMajorColor: RGB(0x000000, alpha: 0.0),
            highlighterTabs: [
                HighlighterTab(x: 564, width: 108, height: 54, color: RGB(0x52B7FF), stripeColor: RGB(0xB3E0FF)),
                HighlighterTab(x: 682, width: 108, height: 60, color: RGB(0xFF7B9C), stripeColor: RGB(0xFFC2D1))
            ],
            bookmarkRibbon: nil,
            leftBookSpineColor: nil
        )
        return renderStudyFolder(style: style) { ctx, center in
            drawHomeworkChecklistEmblem(ctx, center: center)
        }
    }

    // MARK: - 9. Thesis (Graduation)

    private static func renderThesis() -> CGImage {
        let style = StationeryStyle(
            backTop: RGB(0x283666),
            backBottom: RGB(0x161E3D),
            frontTop: RGB(0x3B4D8C),
            frontMid: RGB(0x2D3C70),
            frontBottom: RGB(0x1D284D),
            highlightGlow: RGB(0xA4B8FF, alpha: 0.24),
            isLight: false,
            noiseSeed: 10109,
            backRimAlpha: 0.28,
            frontTopHighlightAlpha: 0.36,
            frontBorderAlpha: 0.15,
            sheetTint: RGB(0xFBF9F2),
            sheetTilt: -0.012,
            binderRingCount: 0,
            hasRuledLines: false,
            ruledLineColor: RGB(0x000000, alpha: 0.0),
            marginLineColor: nil,
            hasGraphGrid: false,
            graphMinorColor: RGB(0x000000, alpha: 0.0),
            graphMajorColor: RGB(0x000000, alpha: 0.0),
            highlighterTabs: [],
            bookmarkRibbon: BookmarkRibbon(
                x: 744,
                width: 54,
                drop: 184,
                color: RGB(0xC93844),
                edgeHighlight: RGB(0xF07882)
            ),
            leftBookSpineColor: RGB(0x1B2447)
        )
        return renderStudyFolder(style: style) { ctx, center in
            drawThesisFrame(ctx)
            drawGraduationCapEmblem(ctx, center: CGPoint(x: center.x + 12, y: center.y - 6))
        }
    }

    // MARK: - 10. Planner

    private static func renderPlanner() -> CGImage {
        let style = StationeryStyle(
            backTop: RGB(0x6355AD),
            backBottom: RGB(0x41367A),
            frontTop: RGB(0x8A7CD4),
            frontMid: RGB(0x7264BD),
            frontBottom: RGB(0x524594),
            highlightGlow: RGB(0xDACFFF, alpha: 0.28),
            isLight: false,
            noiseSeed: 10110,
            backRimAlpha: 0.30,
            frontTopHighlightAlpha: 0.42,
            frontBorderAlpha: 0.16,
            sheetTint: RGB(0xFCF9FF),
            sheetTilt: 0.014,
            binderRingCount: 4,
            hasRuledLines: false,
            ruledLineColor: RGB(0x000000, alpha: 0.0),
            marginLineColor: nil,
            hasGraphGrid: false,
            graphMinorColor: RGB(0x000000, alpha: 0.0),
            graphMajorColor: RGB(0x000000, alpha: 0.0),
            highlighterTabs: [
                HighlighterTab(x: 560, width: 92, height: 50, color: RGB(0x6BE0B8), stripeColor: RGB(0xBFFAE5)),
                HighlighterTab(x: 660, width: 92, height: 56, color: RGB(0xFFE059), stripeColor: RGB(0xFFF3B0)),
                HighlighterTab(x: 760, width: 92, height: 62, color: RGB(0xFF8AA8), stripeColor: RGB(0xFFCCD9))
            ],
            bookmarkRibbon: BookmarkRibbon(
                x: 242,
                width: 46,
                drop: 152,
                color: RGB(0xFFE059),
                edgeHighlight: RGB(0xFFF6C2)
            ),
            leftBookSpineColor: nil
        )
        return renderStudyFolder(style: style) { ctx, center in
            drawPlannerEmblem(ctx, center: CGPoint(x: center.x + 22, y: center.y - 2))
        }
    }

    // MARK: - Shared Study Folder Shell

    private static func renderStudyFolder(
        style: StationeryStyle,
        drawEmblem: (CGContext, CGPoint) -> Void
    ) -> CGImage {
        let ctx = makeContext(size: Int(S))
        let back = folderBackPath()
        let front = folderFrontPath(topY: folderFrontTop)
        let fullBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: tabTopY - folderBottom)
        let frontBounds = CGRect(x: folderLeft, y: folderBottom, width: folderRight - folderLeft, height: folderFrontTop - folderBottom)

        // 1. Ambient folder shadow
        drawAmbientFolderShadow(ctx)

        // 2. Folder back panel
        ctx.saveGState()
        ctx.addPath(back)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [style.backTop, style.backBottom],
            start: CGPoint(x: 512, y: tabTopY),
            end: CGPoint(x: 512, y: folderBottom)
        )
        addSubtleNoise(ctx, rect: fullBounds, opacity: 0.045, seed: style.noiseSeed, blend: .softLight)
        ctx.restoreGState()

        drawBackLipRim(ctx, path: back, alpha: style.backRimAlpha)
        if style.isLight {
            ctx.saveGState()
            ctx.addPath(back)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // 3. Highlighter sticky tabs peeking over top lip
        for tab in style.highlighterTabs {
            drawHighlighterTab(ctx, tab: tab)
        }

        // 4. Peeking loose-leaf paper sheet
        ctx.saveGState()
        ctx.translateBy(x: 512, y: 690)
        ctx.rotate(by: style.sheetTilt)
        let sheetRect = CGRect(x: -362, y: -88, width: 724, height: 156)
        drawPaperSheet(ctx, rect: sheetRect, tint: style.sheetTint, corner: 20)
        // Subtle ruled lines on the peeking loose-leaf sheet
        ctx.setStrokeColor(RGB(0x7DA7D9, alpha: 0.35).cg)
        ctx.setLineWidth(2.0)
        for ry in [sheetRect.maxY - 26, sheetRect.maxY - 46] {
            ctx.move(to: CGPoint(x: sheetRect.minX + 34, y: ry))
            ctx.addLine(to: CGPoint(x: sheetRect.maxX - 34, y: ry))
        }
        ctx.strokePath()
        ctx.restoreGState()

        // 5. Front drop shadow
        drawFrontDropShadow(ctx, front: front)

        // 6. Front panel base & stationery surface accents
        ctx.saveGState()
        ctx.addPath(front)
        ctx.clip()

        drawLinearGradient(
            ctx,
            colors: [style.frontTop, style.frontMid, style.frontBottom],
            locations: [0.0, 0.50, 1.0],
            start: CGPoint(x: 512, y: folderFrontTop),
            end: CGPoint(x: 512, y: folderBottom)
        )

        drawRadialGradient(
            ctx,
            colors: [style.highlightGlow, style.highlightGlow.alpha(0.0)],
            center: CGPoint(x: 340, y: 650),
            radius: 490
        )

        // Optional graph-paper grid
        if style.hasGraphGrid {
            drawGraphPaperGrid(ctx, rect: frontBounds, minorColor: style.graphMinorColor, majorColor: style.graphMajorColor)
        }

        // Optional ruled notebook lines + margin line
        if style.hasRuledLines {
            drawRuledLines(ctx, rect: frontBounds, lineColor: style.ruledLineColor, marginColor: style.marginLineColor)
        }

        // Optional hardcover textbook left spine
        if let spine = style.leftBookSpineColor {
            let spineRect = CGRect(x: folderLeft, y: folderBottom, width: 78, height: folderFrontTop - folderBottom)
            ctx.saveGState()
            ctx.addRect(spineRect)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [spine.blended(with: RGB(0xFFFFFF), amount: 0.08), spine, spine.blended(with: RGB(0x000000), amount: 0.22)],
                start: CGPoint(x: spineRect.minX, y: spineRect.midY),
                end: CGPoint(x: spineRect.maxX, y: spineRect.midY)
            )
            ctx.restoreGState()
            // Twin gold foil bands on hardcover spine
            ctx.setStrokeColor(RGB(0xE8C76A, alpha: 0.52).cg)
            ctx.setLineWidth(4.0)
            ctx.move(to: CGPoint(x: spineRect.maxX, y: folderBottom))
            ctx.addLine(to: CGPoint(x: spineRect.maxX, y: folderFrontTop))
            ctx.strokePath()
            for by in [folderBottom + 78, folderFrontTop - 78] {
                ctx.setFillColor(RGB(0xE8C76A, alpha: 0.45).cg)
                ctx.fill(CGRect(x: spineRect.minX, y: by, width: spineRect.width, height: 10))
            }
        }

        addSubtleNoise(ctx, rect: frontBounds, opacity: style.isLight ? 0.038 : 0.048, seed: style.noiseSeed &+ 37, blend: .softLight)

        // Optional draped silk bookmark ribbon inside front lip
        if let ribbon = style.bookmarkRibbon {
            drawBookmarkRibbon(ctx, ribbon: ribbon)
        }

        // Custom study emblem
        let emblemCenter = CGPoint(x: 512, y: (folderFrontTop + folderBottom) * 0.5)
        drawEmblem(ctx, emblemCenter)

        ctx.restoreGState()

        // 7. Front bevel highlight & subtle outer light border
        drawFrontLipHighlights(
            ctx,
            path: front,
            topHighlightAlpha: style.frontTopHighlightAlpha,
            borderAlpha: style.frontBorderAlpha
        )

        if style.isLight {
            ctx.saveGState()
            ctx.addPath(front)
            ctx.setStrokeColor(RGB(0x000000, alpha: 0.08).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // 8. Metallic spiral binder rings (protruding past left edge for real depth!)
        if style.binderRingCount > 0 {
            drawBinderRings(ctx, count: style.binderRingCount)
        }

        // Friendly top-left tab pill label accent
        let tabPill = CGPath(roundedRect: CGRect(x: folderLeft + 46, y: tabTopY - 39, width: 112, height: 12), cornerWidth: 6, cornerHeight: 6, transform: nil)
        ctx.saveGState()
        ctx.addPath(tabPill)
        ctx.setFillColor((style.isLight ? RGB(0x4D80B8, alpha: 0.60) : RGB(0xFFFFFF, alpha: 0.52)).cg)
        ctx.fillPath()
        ctx.restoreGState()

        return ctx.makeImage()!
    }

    // MARK: - Stationery Accent Helpers

    private static func drawHighlighterTab(_ ctx: CGContext, tab: HighlighterTab) {
        let rect = CGRect(x: tab.x, y: folderFrontTop - 36, width: tab.width, height: tab.height + 36)
        let path = CGPath(roundedRect: rect, cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 8, color: RGB(0x000000, alpha: 0.16).cg)
        ctx.addPath(path)
        ctx.setFillColor(tab.color.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        drawLinearGradient(ctx, colors: [tab.stripeColor, tab.color], start: CGPoint(x: rect.midX, y: rect.maxY), end: CGPoint(x: rect.midX, y: rect.minY))
        // Crisp glossy translucent highlighter sheen
        ctx.setFillColor(RGB(0xFFFFFF, alpha: 0.28).cg)
        ctx.fill(CGRect(x: rect.minX, y: rect.maxY - 18, width: rect.width, height: 8))
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0x000000, alpha: 0.10).cg)
        ctx.setLineWidth(1.5)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawRuledLines(_ ctx: CGContext, rect: CGRect, lineColor: RGB, marginColor: RGB?) {
        ctx.saveGState()
        ctx.setStrokeColor(lineColor.cg)
        ctx.setLineWidth(2.2)
        var y = rect.minY + 46
        while y < rect.maxY - 24 {
            ctx.move(to: CGPoint(x: rect.minX, y: y))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
            y += 50
        }
        ctx.strokePath()

        if let margin = marginColor {
            ctx.setStrokeColor(margin.cg)
            ctx.setLineWidth(3.0)
            ctx.move(to: CGPoint(x: rect.minX + 114, y: rect.minY))
            ctx.addLine(to: CGPoint(x: rect.minX + 114, y: rect.maxY))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    private static func drawGraphPaperGrid(_ ctx: CGContext, rect: CGRect, minorColor: RGB, majorColor: RGB) {
        ctx.saveGState()
        let minorStep: CGFloat = 28
        ctx.setStrokeColor(minorColor.cg)
        ctx.setLineWidth(1.2)
        var x = rect.minX
        var idx = 0
        while x < rect.maxX {
            if idx % 4 != 0 {
                ctx.move(to: CGPoint(x: x, y: rect.minY))
                ctx.addLine(to: CGPoint(x: x, y: rect.maxY))
            }
            x += minorStep
            idx += 1
        }
        var y = rect.minY
        idx = 0
        while y < rect.maxY {
            if idx % 4 != 0 {
                ctx.move(to: CGPoint(x: rect.minX, y: y))
                ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
            }
            y += minorStep
            idx += 1
        }
        ctx.strokePath()

        ctx.setStrokeColor(majorColor.cg)
        ctx.setLineWidth(2.2)
        x = rect.minX
        while x < rect.maxX {
            ctx.move(to: CGPoint(x: x, y: rect.minY))
            ctx.addLine(to: CGPoint(x: x, y: rect.maxY))
            x += minorStep * 4
        }
        y = rect.minY
        while y < rect.maxY {
            ctx.move(to: CGPoint(x: rect.minX, y: y))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: y))
            y += minorStep * 4
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawBookmarkRibbon(_ ctx: CGContext, ribbon: BookmarkRibbon) {
        let topY = folderFrontTop + 2
        let botY = topY - ribbon.drop
        let notchY = botY + 34
        let midX = ribbon.x + ribbon.width * 0.5

        let p = CGMutablePath()
        p.move(to: CGPoint(x: ribbon.x, y: topY))
        p.addLine(to: CGPoint(x: ribbon.x + ribbon.width, y: topY))
        p.addLine(to: CGPoint(x: ribbon.x + ribbon.width, y: botY))
        p.addLine(to: CGPoint(x: midX, y: notchY))
        p.addLine(to: CGPoint(x: ribbon.x, y: botY))
        p.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x000000, alpha: 0.30).cg)
        ctx.addPath(p)
        ctx.setFillColor(ribbon.color.cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        drawLinearGradient(
            ctx,
            colors: [ribbon.color.blended(with: RGB(0x000000), amount: 0.14), ribbon.color, ribbon.edgeHighlight, ribbon.color],
            start: CGPoint(x: ribbon.x, y: topY - 40),
            end: CGPoint(x: ribbon.x + ribbon.width, y: botY)
        )
        // Subtle stitched edge detail along ribbon sides
        ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.34).cg)
        ctx.setLineWidth(1.5)
        ctx.setLineDash(phase: 0, lengths: [6, 5])
        ctx.move(to: CGPoint(x: ribbon.x + 7, y: topY))
        ctx.addLine(to: CGPoint(x: ribbon.x + 7, y: botY + 8))
        ctx.move(to: CGPoint(x: ribbon.x + ribbon.width - 7, y: topY))
        ctx.addLine(to: CGPoint(x: ribbon.x + ribbon.width - 7, y: botY + 8))
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawBinderRings(_ ctx: CGContext, count: Int) {
        let minY = folderBottom + 106
        let maxY = folderFrontTop - 102
        let step = count > 1 ? (maxY - minY) / CGFloat(count - 1) : 0

        for i in 0..<count {
            let cy = minY + CGFloat(i) * step

            // Punched dark hole on cover
            let holeRect = CGRect(x: folderLeft + 34, y: cy - 17, width: 32, height: 34)
            ctx.saveGState()
            ctx.addEllipse(in: holeRect)
            ctx.setFillColor(RGB(0x0D1624, alpha: 0.72).cg)
            ctx.fillPath()
            ctx.addEllipse(in: holeRect)
            ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.25).cg)
            ctx.setLineWidth(2.0)
            ctx.strokePath()
            ctx.restoreGState()

            // Brushed metallic C-ring wrapping over the left folder edge
            let ringRect = CGRect(x: folderLeft - 38, y: cy - 11, width: 92, height: 22)
            let ringPath = CGPath(roundedRect: ringRect, cornerWidth: 11, cornerHeight: 11, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: RGB(0x000000, alpha: 0.36).cg)
            ctx.addPath(ringPath)
            ctx.setFillColor(RGB(0xCBD3DE).cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(ringPath)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [RGB(0xFFFFFF), RGB(0xD2DAE4), RGB(0x7C8899), RGB(0xAEB8C6)],
                locations: [0.0, 0.32, 0.76, 1.0],
                start: CGPoint(x: ringRect.midX, y: ringRect.maxY),
                end: CGPoint(x: ringRect.midX, y: ringRect.minY)
            )
            ctx.restoreGState()
        }
    }

    private static func drawThesisFrame(_ ctx: CGContext) {
        let rect = CGRect(
            x: folderLeft + 114,
            y: folderBottom + 36,
            width: (folderRight - 40) - (folderLeft + 114),
            height: (folderFrontTop - 36) - (folderBottom + 36)
        )
        let path = CGPath(roundedRect: rect, cornerWidth: 28, cornerHeight: 28, transform: nil)
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(RGB(0xE8C76A, alpha: 0.34).cg)
        ctx.setLineWidth(2.5)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: - Bespoke Student Emblems

    private static func drawLectureBoardEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        // Tripod legs behind whiteboard
        ctx.setStrokeColor(RGB(0xE6EEF7).cg)
        ctx.setLineWidth(14)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: -56, y: -56))
        ctx.addLine(to: CGPoint(x: -94, y: -140))
        ctx.move(to: CGPoint(x: 56, y: -56))
        ctx.addLine(to: CGPoint(x: 94, y: -140))
        ctx.move(to: CGPoint(x: 0, y: -62))
        ctx.addLine(to: CGPoint(x: 0, y: -124))
        ctx.strokePath()

        // Presentation screen body
        let boardRect = CGRect(x: -144, y: -58, width: 288, height: 186)
        let boardPath = CGPath(roundedRect: boardRect, cornerWidth: 26, cornerHeight: 26, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x000000, alpha: 0.28).cg)
        ctx.addPath(boardPath)
        ctx.setFillColor(RGB(0xFAFBFD).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Bold sky-blue play button inside lecture board
        let play = CGMutablePath()
        play.move(to: CGPoint(x: -34, y: 80))
        play.addLine(to: CGPoint(x: 50, y: 35))
        play.addLine(to: CGPoint(x: -34, y: -10))
        play.closeSubpath()
        ctx.saveGState()
        ctx.addPath(play)
        ctx.setFillColor(RGB(0x2E74BA).cg)
        ctx.fillPath()
        ctx.addPath(play)
        ctx.setStrokeColor(RGB(0x2E74BA).cg)
        ctx.setLineWidth(14)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()

        // Sunny yellow chalk marker tray bar
        let tray = CGPath(roundedRect: CGRect(x: -158, y: -74, width: 316, height: 22), cornerWidth: 11, cornerHeight: 11, transform: nil)
        ctx.addPath(tray)
        ctx.setFillColor(RGB(0xFFE047).cg)
        ctx.fillPath()

        ctx.restoreGState()
    }

    private static func drawExamEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        // Cream test sheet
        let sheetRect = CGRect(x: -128, y: -140, width: 256, height: 280)
        let sheetPath = CGPath(roundedRect: sheetRect, cornerWidth: 28, cornerHeight: 28, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: RGB(0x631910, alpha: 0.34).cg)
        ctx.addPath(sheetPath)
        ctx.setFillColor(RGB(0xFFFDF8).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Scantron answer lines with check bubbles
        for row in 0..<3 {
            let y = -18 - CGFloat(row) * 42
            ctx.addEllipse(in: CGRect(x: -88, y: y - 11, width: 22, height: 22))
            ctx.setFillColor((row == 1 ? RGB(0xFFE14D) : RGB(0x2BAE7D)).cg)
            ctx.fillPath()
            ctx.addPath(CGPath(roundedRect: CGRect(x: -48, y: y - 7, width: row == 2 ? 96 : 134, height: 14), cornerWidth: 7, cornerHeight: 7, transform: nil))
            ctx.setFillColor(RGB(0xD8CFC9).cg)
            ctx.fillPath()
        }

        // Bold geometric "A+" stamp badge
        let badge = CGRect(x: -64, y: 24, width: 128, height: 92)
        ctx.addPath(CGPath(roundedRect: badge, cornerWidth: 20, cornerHeight: 20, transform: nil))
        ctx.setFillColor(RGB(0xE04E3C, alpha: 0.14).cg)
        ctx.fillPath()
        ctx.addPath(CGPath(roundedRect: badge, cornerWidth: 20, cornerHeight: 20, transform: nil))
        ctx.setStrokeColor(RGB(0xD84434).cg)
        ctx.setLineWidth(5.5)
        ctx.strokePath()

        // Crisp vector "A"
        ctx.setStrokeColor(RGB(0xC93828).cg)
        ctx.setLineWidth(12)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.move(to: CGPoint(x: -40, y: 44))
        ctx.addLine(to: CGPoint(x: -16, y: 98))
        ctx.addLine(to: CGPoint(x: 8, y: 44))
        ctx.move(to: CGPoint(x: -31, y: 63))
        ctx.addLine(to: CGPoint(x: -1, y: 63))
        // Crisp vector "+"
        ctx.move(to: CGPoint(x: 34, y: 88))
        ctx.addLine(to: CGPoint(x: 34, y: 54))
        ctx.move(to: CGPoint(x: 17, y: 71))
        ctx.addLine(to: CGPoint(x: 51, y: 71))
        ctx.strokePath()

        ctx.restoreGState()
    }

    private static func drawPencilNotesEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        // Bold yellow highlighter swipe behind pencil
        ctx.saveGState()
        ctx.translateBy(x: -14, y: -76)
        ctx.rotate(by: -0.02)
        let hiSwipe = CGPath(roundedRect: CGRect(x: -136, y: -22, width: 256, height: 42), cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.addPath(hiSwipe)
        ctx.setFillColor(RGB(0xFFE45E, alpha: 0.72).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Crisp angled wooden pencil
        ctx.saveGState()
        ctx.rotate(by: 0.72)

        // Drop shadow for entire pencil body
        let fullShadow = CGPath(roundedRect: CGRect(x: -32, y: -154, width: 64, height: 300), cornerWidth: 20, cornerHeight: 20, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 4, height: -10), blur: 18, color: RGB(0x473920, alpha: 0.28).cg)
        ctx.addPath(fullShadow)
        ctx.setFillColor(RGB(0xF5B935).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Yellow faceted barrel
        let barrel = CGRect(x: -32, y: -74, width: 64, height: 186)
        ctx.setFillColor(RGB(0xF5B935).cg)
        ctx.fill(barrel)
        ctx.setFillColor(RGB(0xFFD66B).cg)
        ctx.fill(CGRect(x: -32, y: -74, width: 22, height: 186))
        ctx.setFillColor(RGB(0xD99718).cg)
        ctx.fill(CGRect(x: 12, y: -74, width: 20, height: 186))

        // Silver ferrule
        let ferrule = CGRect(x: -32, y: 112, width: 64, height: 28)
        ctx.saveGState()
        ctx.addRect(ferrule)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0xF5F7FA), RGB(0xA6B1BF), RGB(0xDDE3EB)], start: CGPoint(x: -32, y: 126), end: CGPoint(x: 32, y: 126))
        ctx.restoreGState()
        ctx.addRect(ferrule)
        ctx.setStrokeColor(RGB(0x6D7887, alpha: 0.45).cg)
        ctx.setLineWidth(2)
        ctx.strokePath()

        // Coral pink eraser
        let eraserPath = CGPath(roundedRect: CGRect(x: -32, y: 138, width: 64, height: 42), cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.addPath(eraserPath)
        ctx.setFillColor(RGB(0xF08090).cg)
        ctx.fillPath()

        // Cedar wood cone
        let cone = CGMutablePath()
        cone.move(to: CGPoint(x: -32, y: -74))
        cone.addLine(to: CGPoint(x: 32, y: -74))
        cone.addLine(to: CGPoint(x: 0, y: -158))
        cone.closeSubpath()
        ctx.addPath(cone)
        ctx.setFillColor(RGB(0xF2CFA3).cg)
        ctx.fillPath()

        // Graphite tip
        let tip = CGMutablePath()
        tip.move(to: CGPoint(x: -11, y: -128))
        tip.addLine(to: CGPoint(x: 11, y: -128))
        tip.addLine(to: CGPoint(x: 0, y: -158))
        tip.closeSubpath()
        ctx.addPath(tip)
        ctx.setFillColor(RGB(0x363A42).cg)
        ctx.fillPath()

        ctx.restoreGState()
        ctx.restoreGState()
    }

    private static func drawMathSymbolsEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        let tileSize: CGFloat = 126
        let gap: CGFloat = 24
        let off = (tileSize + gap) * 0.5

        let tiles: [(cx: CGFloat, cy: CGFloat, bg: RGB, fg: RGB, kind: Int)] = [
            (-off, off, RGB(0x2B63A6), RGB(0xFFFFFF), 0),   // +
            (off, off, RGB(0x3B82C4), RGB(0xFFFFFF), 1),    // −
            (-off, -off, RGB(0x238E85), RGB(0xFFFFFF), 2),  // ×
            (off, -off, RGB(0xF27046), RGB(0xFFFFFF), 3),   // =
        ]

        for t in tiles {
            let rect = CGRect(x: t.cx - tileSize * 0.5, y: t.cy - tileSize * 0.5, width: tileSize, height: tileSize)
            let p = CGPath(roundedRect: rect, cornerWidth: 28, cornerHeight: 28, transform: nil)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: RGB(0x1B3B5C, alpha: 0.22).cg)
            ctx.addPath(p)
            ctx.setFillColor(t.bg.cg)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(p)
            ctx.clip()
            drawLinearGradient(
                ctx,
                colors: [t.bg.blended(with: RGB(0xFFFFFF), amount: 0.14), t.bg],
                start: CGPoint(x: rect.midX, y: rect.maxY),
                end: CGPoint(x: rect.midX, y: rect.minY)
            )
            ctx.restoreGState()

            ctx.setStrokeColor(t.fg.cg)
            ctx.setLineWidth(14)
            ctx.setLineCap(.round)
            let arm: CGFloat = 28
            switch t.kind {
            case 0: // +
                ctx.move(to: CGPoint(x: t.cx - arm, y: t.cy))
                ctx.addLine(to: CGPoint(x: t.cx + arm, y: t.cy))
                ctx.move(to: CGPoint(x: t.cx, y: t.cy - arm))
                ctx.addLine(to: CGPoint(x: t.cx, y: t.cy + arm))
            case 1: // −
                ctx.move(to: CGPoint(x: t.cx - arm, y: t.cy))
                ctx.addLine(to: CGPoint(x: t.cx + arm, y: t.cy))
            case 2: // ×
                let d: CGFloat = 23
                ctx.move(to: CGPoint(x: t.cx - d, y: t.cy - d))
                ctx.addLine(to: CGPoint(x: t.cx + d, y: t.cy + d))
                ctx.move(to: CGPoint(x: t.cx + d, y: t.cy - d))
                ctx.addLine(to: CGPoint(x: t.cx - d, y: t.cy + d))
            default: // =
                ctx.move(to: CGPoint(x: t.cx - arm, y: t.cy + 13))
                ctx.addLine(to: CGPoint(x: t.cx + arm, y: t.cy + 13))
                ctx.move(to: CGPoint(x: t.cx - arm, y: t.cy - 13))
                ctx.addLine(to: CGPoint(x: t.cx + arm, y: t.cy - 13))
            }
            ctx.strokePath()
        }

        ctx.restoreGState()
    }

    private static func drawScienceFlaskEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y - 6)

        // Erlenmeyer flask silhouette
        let flask = CGMutablePath()
        flask.move(to: CGPoint(x: -40, y: 122))
        flask.addLine(to: CGPoint(x: -40, y: 42))
        flask.addLine(to: CGPoint(x: -124, y: -96))
        flask.addQuadCurve(to: CGPoint(x: -96, y: -136), control: CGPoint(x: -140, y: -128))
        flask.addLine(to: CGPoint(x: 96, y: -136))
        flask.addQuadCurve(to: CGPoint(x: 124, y: -96), control: CGPoint(x: 140, y: -128))
        flask.addLine(to: CGPoint(x: 40, y: 42))
        flask.addLine(to: CGPoint(x: 40, y: 122))
        flask.closeSubpath()

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x063831, alpha: 0.36).cg)
        ctx.addPath(flask)
        ctx.setFillColor(RGB(0xF0FCFA).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Glowing lime-emerald solution inside clipped flask
        ctx.saveGState()
        ctx.addPath(flask)
        ctx.clip()
        let liquid = CGMutablePath()
        liquid.move(to: CGPoint(x: -144, y: -12))
        liquid.addCurve(to: CGPoint(x: 144, y: -12), control1: CGPoint(x: -48, y: 18), control2: CGPoint(x: 48, y: -42))
        liquid.addLine(to: CGPoint(x: 144, y: -160))
        liquid.addLine(to: CGPoint(x: -144, y: -160))
        liquid.closeSubpath()
        ctx.addPath(liquid)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0xB8F04A), RGB(0x36CC8E)], start: CGPoint(x: 0, y: 16), end: CGPoint(x: 0, y: -136))
        ctx.restoreGState()

        // Graduation tick marks
        ctx.setStrokeColor(RGB(0x0E5248, alpha: 0.45).cg)
        ctx.setLineWidth(5)
        ctx.setLineCap(.round)
        for ty in [-88, -56, -24] as [CGFloat] {
            ctx.move(to: CGPoint(x: -66, y: ty))
            ctx.addLine(to: CGPoint(x: -36, y: ty))
        }
        ctx.strokePath()

        // Rim lip at top of neck
        let lip = CGPath(roundedRect: CGRect(x: -54, y: 112, width: 108, height: 22), cornerWidth: 11, cornerHeight: 11, transform: nil)
        ctx.addPath(lip)
        ctx.setFillColor(RGB(0xFFFFFF).cg)
        ctx.fillPath()

        // Bubbles inside & rising out of flask
        let bubbles: [(x: CGFloat, y: CGFloat, r: CGFloat, c: RGB)] = [
            (-26, -78, 16, RGB(0xEFFFBD, alpha: 0.85)),
            (28, -58, 22, RGB(0xEFFFBD, alpha: 0.85)),
            (0, -104, 11, RGB(0xFFFFFF, alpha: 0.80)),
            (-16, 152, 14, RGB(0xB8F04A)),
            (22, 174, 18, RGB(0xE1FFA0)),
        ]
        for b in bubbles {
            ctx.addEllipse(in: CGRect(x: b.x - b.r, y: b.y - b.r, width: b.r * 2, height: b.r * 2))
            ctx.setFillColor(b.c.cg)
            ctx.fillPath()
        }

        ctx.restoreGState()
    }

    private static func drawHistoryTempleEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 20, color: RGB(0x3D1F0D, alpha: 0.34).cg)

        // Triangular classical pediment roof
        let roof = CGMutablePath()
        roof.move(to: CGPoint(x: 0, y: 138))
        roof.addLine(to: CGPoint(x: 156, y: 58))
        roof.addLine(to: CGPoint(x: -156, y: 58))
        roof.closeSubpath()
        ctx.addPath(roof)
        ctx.setFillColor(RGB(0xFCF3DF).cg)
        ctx.fillPath()

        // Architrave beam
        ctx.addPath(CGPath(roundedRect: CGRect(x: -144, y: 34, width: 288, height: 24), cornerWidth: 8, cornerHeight: 8, transform: nil))
        ctx.setFillColor(RGB(0xF5E3C2).cg)
        ctx.fillPath()

        // Three classical fluted columns
        for cx in [-90, 0, 90] as [CGFloat] {
            let col = CGPath(roundedRect: CGRect(x: cx - 22, y: -88, width: 44, height: 124), cornerWidth: 8, cornerHeight: 8, transform: nil)
            ctx.addPath(col)
            ctx.setFillColor(RGB(0xFCF3DF).cg)
            ctx.fillPath()
            ctx.setFillColor(RGB(0xDFC49B, alpha: 0.65).cg)
            ctx.fill(CGRect(x: cx - 6, y: -76, width: 4, height: 100))
            ctx.fill(CGRect(x: cx + 6, y: -76, width: 4, height: 100))
        }

        // Two-stepped plinth base
        ctx.addPath(CGPath(roundedRect: CGRect(x: -144, y: -112, width: 288, height: 26), cornerWidth: 8, cornerHeight: 8, transform: nil))
        ctx.setFillColor(RGB(0xF5E3C2).cg)
        ctx.fillPath()
        ctx.addPath(CGPath(roundedRect: CGRect(x: -162, y: -138, width: 324, height: 26), cornerWidth: 9, cornerHeight: 9, transform: nil))
        ctx.setFillColor(RGB(0xFCF3DF).cg)
        ctx.fillPath()

        ctx.restoreGState()
        ctx.restoreGState()
    }

    private static func drawOpenBookEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x2E0B18, alpha: 0.36).cg)

        // Left curved page
        let leftPage = CGMutablePath()
        leftPage.move(to: CGPoint(x: 0, y: 84))
        leftPage.addCurve(to: CGPoint(x: -158, y: 112), control1: CGPoint(x: -44, y: 116), control2: CGPoint(x: -106, y: 120))
        leftPage.addLine(to: CGPoint(x: -158, y: -96))
        leftPage.addCurve(to: CGPoint(x: 0, y: -120), control1: CGPoint(x: -104, y: -88), control2: CGPoint(x: -44, y: -92))
        leftPage.closeSubpath()
        ctx.addPath(leftPage)
        ctx.setFillColor(RGB(0xFCF7EB).cg)
        ctx.fillPath()

        // Right curved page
        let rightPage = CGMutablePath()
        rightPage.move(to: CGPoint(x: 0, y: 84))
        rightPage.addCurve(to: CGPoint(x: 158, y: 112), control1: CGPoint(x: 44, y: 116), control2: CGPoint(x: 106, y: 120))
        rightPage.addLine(to: CGPoint(x: 158, y: -96))
        rightPage.addCurve(to: CGPoint(x: 0, y: -120), control1: CGPoint(x: 104, y: -88), control2: CGPoint(x: 44, y: -92))
        rightPage.closeSubpath()
        ctx.addPath(rightPage)
        ctx.setFillColor(RGB(0xF5ECD8).cg)
        ctx.fillPath()

        ctx.restoreGState()

        // Spine shadow line
        ctx.setStrokeColor(RGB(0x7A2E47, alpha: 0.45).cg)
        ctx.setLineWidth(6)
        ctx.move(to: CGPoint(x: 0, y: 84))
        ctx.addLine(to: CGPoint(x: 0, y: -118))
        ctx.strokePath()

        // Clean reading text line accents
        ctx.setStrokeColor(RGB(0xB39A89, alpha: 0.65).cg)
        ctx.setLineWidth(10)
        ctx.setLineCap(.round)
        for ry in [46, 8, -30, -68] as [CGFloat] {
            ctx.move(to: CGPoint(x: -122, y: ry))
            ctx.addLine(to: CGPoint(x: -34, y: ry - 6))
            ctx.move(to: CGPoint(x: 34, y: ry - 6))
            ctx.addLine(to: CGPoint(x: ry == -68 ? 92 : 122, y: ry))
        }
        ctx.strokePath()

        ctx.restoreGState()
    }

    private static func drawHomeworkChecklistEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y - 6)

        // Clipboard board
        let boardRect = CGRect(x: -128, y: -138, width: 256, height: 274)
        let boardPath = CGPath(roundedRect: boardRect, cornerWidth: 28, cornerHeight: 28, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x6E3E04, alpha: 0.30).cg)
        ctx.addPath(boardPath)
        ctx.setFillColor(RGB(0xFFFDF6).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Metallic steel clip
        let clipRect = CGRect(x: -56, y: 112, width: 112, height: 42)
        let clipPath = CGPath(roundedRect: clipRect, cornerWidth: 16, cornerHeight: 16, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 8, color: RGB(0x000000, alpha: 0.24).cg)
        ctx.addPath(clipPath)
        ctx.setFillColor(RGB(0xC6CFD9).cg)
        ctx.fillPath()
        ctx.addPath(clipPath)
        ctx.clip()
        drawLinearGradient(ctx, colors: [RGB(0xF5F7FA), RGB(0x9BA7B5)], start: CGPoint(x: 0, y: clipRect.maxY), end: CGPoint(x: 0, y: clipRect.minY))
        ctx.restoreGState()

        // Three bold homework checklist rows
        let rows: [(y: CGFloat, checked: Bool, color: RGB, barW: CGFloat)] = [
            (46, true, RGB(0x23A378), 116),
            (-22, true, RGB(0x2D88D6), 102),
            (-90, false, RGB(0xD8CCB8), 116),
        ]
        for r in rows {
            let boxRect = CGRect(x: -90, y: r.y - 20, width: 40, height: 40)
            ctx.addPath(CGPath(roundedRect: boxRect, cornerWidth: 11, cornerHeight: 11, transform: nil))
            ctx.setFillColor(r.checked ? r.color.cg : RGB(0xF0E8DA).cg)
            ctx.fillPath()
            if r.checked {
                ctx.setStrokeColor(RGB(0xFFFFFF).cg)
                ctx.setLineWidth(6.5)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                ctx.move(to: CGPoint(x: boxRect.minX + 10, y: boxRect.midY))
                ctx.addLine(to: CGPoint(x: boxRect.midX - 2, y: boxRect.minY + 11))
                ctx.addLine(to: CGPoint(x: boxRect.maxX - 9, y: boxRect.maxY - 11))
                ctx.strokePath()
            }
            ctx.addPath(CGPath(roundedRect: CGRect(x: -32, y: r.y - 9, width: r.barW, height: 18), cornerWidth: 9, cornerHeight: 9, transform: nil))
            ctx.setFillColor(r.checked ? RGB(0x6D6354).cg : RGB(0xC9BDAA).cg)
            ctx.fillPath()
        }

        ctx.restoreGState()
    }

    private static func drawGraduationCapEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y + 8)

        // Fitted cap base
        let base = CGMutablePath()
        base.move(to: CGPoint(x: -88, y: -2))
        base.addLine(to: CGPoint(x: -88, y: -76))
        base.addQuadCurve(to: CGPoint(x: 88, y: -76), control: CGPoint(x: 0, y: -122))
        base.addLine(to: CGPoint(x: 88, y: -2))
        base.closeSubpath()
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: RGB(0x0B1026, alpha: 0.38).cg)
        ctx.addPath(base)
        ctx.setFillColor(RGB(0xE8E4DA).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Mortarboard diamond top
        let board = CGMutablePath()
        board.move(to: CGPoint(x: 0, y: 112))
        board.addLine(to: CGPoint(x: 168, y: 26))
        board.addLine(to: CGPoint(x: 0, y: -56))
        board.addLine(to: CGPoint(x: -168, y: 26))
        board.closeSubpath()
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: RGB(0x0B1026, alpha: 0.34).cg)
        ctx.addPath(board)
        ctx.setFillColor(RGB(0xFAF8F2).cg)
        ctx.fillPath()
        ctx.restoreGState()

        // Gold cord & tassel draped off right edge
        ctx.setStrokeColor(RGB(0xEBCA68).cg)
        ctx.setLineWidth(10)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        let cord = CGMutablePath()
        cord.move(to: CGPoint(x: 0, y: 28))
        cord.addLine(to: CGPoint(x: 126, y: -4))
        cord.addLine(to: CGPoint(x: 126, y: -74))
        ctx.addPath(cord)
        ctx.strokePath()

        let tassel = CGMutablePath()
        tassel.move(to: CGPoint(x: 126, y: -64))
        tassel.addLine(to: CGPoint(x: 146, y: -116))
        tassel.addLine(to: CGPoint(x: 106, y: -116))
        tassel.closeSubpath()
        ctx.addPath(tassel)
        ctx.setFillColor(RGB(0xEBCA68).cg)
        ctx.fillPath()

        // Central gold button
        ctx.addEllipse(in: CGRect(x: -15, y: 13, width: 30, height: 30))
        ctx.setFillColor(RGB(0xEBCA68).cg)
        ctx.fillPath()

        ctx.restoreGState()
    }

    private static func drawPlannerEmblem(_ ctx: CGContext, center: CGPoint) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y - 6)

        let cardRect = CGRect(x: -136, y: -124, width: 272, height: 244)
        let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 32, cornerHeight: 32, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 22, color: RGB(0x2D225C, alpha: 0.34).cg)
        ctx.addPath(cardPath)
        ctx.setFillColor(RGB(0xFDFBFF).cg)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(cardPath)
        ctx.clip()
        // Coral top header strip
        ctx.setFillColor(RGB(0xF06E8A).cg)
        ctx.fill(CGRect(x: cardRect.minX, y: cardRect.maxY - 68, width: cardRect.width, height: 70))
        ctx.restoreGState()

        // Mini binding loops on top edge
        for lx in [-68, 68] as [CGFloat] {
            let lug = CGPath(roundedRect: CGRect(x: lx - 12, y: cardRect.maxY - 22, width: 24, height: 48), cornerWidth: 12, cornerHeight: 12, transform: nil)
            ctx.addPath(lug)
            ctx.setFillColor(RGB(0xFFE059).cg)
            ctx.fillPath()
            ctx.addPath(lug)
            ctx.setStrokeColor(RGB(0x524594).cg)
            ctx.setLineWidth(4.5)
            ctx.strokePath()
        }

        // Weekly planner squares + starred deadline highlight
        let cell: CGFloat = 46
        let gap: CGFloat = 22
        let startX = -((cell * 3 + gap * 2) * 0.5)
        let colors: [RGB] = [
            RGB(0xDFDAF2), RGB(0x7FE3BE), RGB(0xDFDAF2),
            RGB(0xDFDAF2), RGB(0xDFDAF2), RGB(0xFFE059),
        ]
        for row in 0..<2 {
            for col in 0..<3 {
                let idx = row * 3 + col
                let x = startX + CGFloat(col) * (cell + gap)
                let y = -12 - CGFloat(row) * (cell + gap)
                let tile = CGPath(roundedRect: CGRect(x: x, y: y - cell, width: cell, height: cell), cornerWidth: 12, cornerHeight: 12, transform: nil)
                ctx.addPath(tile)
                ctx.setFillColor(colors[idx].cg)
                ctx.fillPath()
            }
        }

        // Crisp star mark on highlighted deadline tile
        let starCenter = CGPoint(x: startX + 2 * (cell + gap) + cell * 0.5, y: -12 - (cell + gap) - cell * 0.5)
        ctx.addPath(drawStarPath(center: starCenter, outerRadius: 15, innerRadius: 6.5, points: 5))
        ctx.setFillColor(RGB(0xB8730D).cg)
        ctx.fillPath()

        ctx.restoreGState()
    }

    // MARK: - Pack Cover Renderer

    private static func renderStudentCover(notes: CGImage, science: CGImage, lectures: CGImage) -> CGImage {
        let w = 1200
        let h = 720
        let wf = CGFloat(w)
        let hf = CGFloat(h)
        let ctx = makeRectContext(width: w, height: h)

        drawLinearGradient(
            ctx,
            colors: [RGB(0x283B66), RGB(0x16223D)],
            start: CGPoint(x: 0, y: hf),
            end: CGPoint(x: wf, y: 0)
        )

        // Subtle notebook ruled lines across cover backdrop
        ctx.saveGState()
        ctx.setStrokeColor(RGB(0xB8D4F5, alpha: 0.08).cg)
        ctx.setLineWidth(1.5)
        var y: CGFloat = 30
        while y < hf {
            ctx.move(to: CGPoint(x: 0, y: y))
            ctx.addLine(to: CGPoint(x: wf, y: y))
            y += 42
        }
        ctx.strokePath()
        ctx.restoreGState()

        // Friendly campus highlighter glows
        drawRadialGradient(ctx, colors: [RGB(0xFFE059, alpha: 0.24), RGB(0xFFE059, alpha: 0.0)], center: CGPoint(x: 310, y: 340), radius: 380)
        drawRadialGradient(ctx, colors: [RGB(0x36CC8E, alpha: 0.26), RGB(0x36CC8E, alpha: 0.0)], center: CGPoint(x: 890, y: 340), radius: 380)
        drawRadialGradient(ctx, colors: [RGB(0x52B7FF, alpha: 0.30), RGB(0x52B7FF, alpha: 0.0)], center: CGPoint(x: 600, y: 375), radius: 440)

        let placements: [(img: CGImage, x: CGFloat, y: CGFloat, size: CGFloat, angle: CGFloat)] = [
            (notes, 315, 325, 392, 0.14),
            (science, 885, 325, 392, -0.14),
            (lectures, 600, 355, 458, 0.0),
        ]
        for p in placements {
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: p.y)
            ctx.rotate(by: p.angle)
            ctx.setShadow(offset: CGSize(width: 0, height: -22), blur: 40, color: RGB(0x000000, alpha: 0.38).cg)
            ctx.draw(p.img, in: CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size))
            ctx.restoreGState()
        }

        addSubtleNoise(ctx, rect: CGRect(x: 0, y: 0, width: wf, height: hf), opacity: 0.032, seed: 10199)
        return ctx.makeImage()!
    }
}
