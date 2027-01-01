import AppKit
import CoreGraphics
import Foundation

struct FolderTypeDef {
    let id: String
    let name: String
    let symbol: String
    let topHex: UInt32
    let midHex: UInt32
    let bottomHex: UInt32
    let backTopHex: UInt32
    let backBottomHex: UInt32
    let paperTintHex: UInt32
    let symbolTintHex: UInt32
    let glowHex: UInt32
    let symbolScale: CGFloat
    let weight: NSFont.Weight
    let tags: [String]
}

// Helper for crisp, harmonious macOS folder icon rendering matching FolderMint's catalog craft.
func renderFolderTypeIcon(_ def: FolderTypeDef) -> CGImage {
    let ctx = makeContext(size: Int(S))
    let back = folderBackPath()
    let front = folderFrontPath()

    // 1. Ambient shadow underneath folder
    drawAmbientFolderShadow(ctx)

    // 2. Back shell
    ctx.saveGState()
    ctx.addPath(back)
    ctx.clip()
    drawLinearGradient(
        ctx,
        colors: [RGB(def.backTopHex), RGB(def.backBottomHex)],
        start: CGPoint(x: 512, y: tabTopY),
        end: CGPoint(x: 512, y: folderBottom)
    )
    // Soft top tab illumination
    drawRadialGradient(
        ctx,
        colors: [RGB(0xFFFFFF, alpha: 0.24), RGB(0xFFFFFF, alpha: 0.0)],
        center: CGPoint(x: 240, y: tabTopY - 20),
        radius: 260
    )
    ctx.restoreGState()
    drawBackLipRim(ctx, path: back, alpha: 0.30)

    // 3. Crisp peeking document sheet between back & front shell
    let paperRect = CGRect(x: 132, y: 540, width: 760, height: 220)
    drawPaperSheet(ctx, rect: paperRect, tint: RGB(def.paperTintHex), corner: 28)

    // 4. Subtle front panel drop shadow onto paper
    drawFrontDropShadow(ctx, front: front)

    // 5. Front shell with luminous 3-stop vertical gradient + diagonal ambient highlight
    ctx.saveGState()
    ctx.addPath(front)
    ctx.clip()

    drawLinearGradient(
        ctx,
        colors: [RGB(def.topHex), RGB(def.midHex), RGB(def.bottomHex)],
        locations: [0.0, 0.52, 1.0],
        start: CGPoint(x: 512, y: folderFrontTop),
        end: CGPoint(x: 512, y: folderBottom)
    )

    // Upper-left studio key light
    drawRadialGradient(
        ctx,
        colors: [RGB(def.glowHex, alpha: 0.40), RGB(def.glowHex, alpha: 0.0)],
        center: CGPoint(x: 280, y: 650),
        radius: 500
    )

    // Lower-right soft vignette for 3D depth
    drawRadialGradient(
        ctx,
        colors: [RGB(0x000000, alpha: 0.0), RGB(0x000000, alpha: 0.22)],
        center: CGPoint(x: 490, y: 490),
        radius: 610
    )

    // Soft glass arc sheen near the upper lip
    ctx.saveGState()
    let sheenRect = CGRect(x: 110, y: 520, width: 804, height: 260)
    ctx.addEllipse(in: sheenRect)
    ctx.clip()
    drawLinearGradient(
        ctx,
        colors: [RGB(0xFFFFFF, alpha: 0.20), RGB(0xFFFFFF, alpha: 0.0)],
        start: CGPoint(x: 512, y: folderFrontTop),
        end: CGPoint(x: 512, y: 520)
    )
    ctx.restoreGState()

    // Subtle recessed central medallion disc for crisp figure-ground contrast
    let center = CGPoint(x: 512, y: 432)
    let medallionR: CGFloat = 178
    let discRect = CGRect(x: center.x - medallionR, y: center.y - medallionR, width: medallionR * 2, height: medallionR * 2)
    ctx.saveGState()
    ctx.addEllipse(in: discRect)
    ctx.setFillColor(RGB(0x000000, alpha: 0.14).cg)
    ctx.fillPath()
    ctx.addEllipse(in: discRect.insetBy(dx: 1.5, dy: 1.5))
    ctx.setStrokeColor(RGB(0xFFFFFF, alpha: 0.18).cg)
    ctx.setLineWidth(2.5)
    ctx.strokePath()
    ctx.restoreGState()

    // Subtle inner bevel ring
    ctx.saveGState()
    ctx.addEllipse(in: discRect.insetBy(dx: 3, dy: 3))
    ctx.clip()
    drawLinearGradient(
        ctx,
        colors: [RGB(0xFFFFFF, alpha: 0.12), RGB(0x000000, alpha: 0.10)],
        start: CGPoint(x: center.x, y: discRect.maxY),
        end: CGPoint(x: center.x, y: discRect.minY)
    )
    ctx.restoreGState()

    // Crisp embossed SF Symbol centered inside the medallion
    drawSFSymbol(
        ctx,
        name: def.symbol,
        center: center,
        size: def.symbolScale,
        weight: def.weight,
        color: RGB(def.symbolTintHex, alpha: 0.96),
        shadowColor: RGB(0x000000, alpha: 0.28),
        shadowOffset: CGSize(width: 0, height: -5),
        shadowBlur: 14,
        highlightColor: RGB(0x000000, alpha: 0.14)
    )

    // Subtle inner recessed top shadow band under lip
    ctx.restoreGState()

    // 6. Specular front lip highlights & crisp border
    drawFrontLipHighlights(ctx, path: front, topHighlightAlpha: 0.50, borderAlpha: 0.20)

    return ctx.makeImage()!
}

let defs: [FolderTypeDef] = [
    // Developer (6)
    .init(id: "ft-code", name: "Code", symbol: "chevron.left.forwardslash.chevron.right", topHex: 0x6366F1, midHex: 0x4F46E5, bottomHex: 0x312E81, backTopHex: 0x4338CA, backBottomHex: 0x1E1B4B, paperTintHex: 0xEEF2FF, symbolTintHex: 0xFFFFFF, glowHex: 0xA5B4FC, symbolScale: 210, weight: .bold, tags: ["code", "coding", "source", "src", "programming", "dev", "developer", "swift", "python", "folder-types"]),
    .init(id: "ft-git", name: "Git Repos", symbol: "arrow.triangle.branch", topHex: 0x475569, midHex: 0x334155, bottomHex: 0x0F172A, backTopHex: 0x334155, backBottomHex: 0x020617, paperTintHex: 0xF1F5F9, symbolTintHex: 0xF8FAFC, glowHex: 0x94A3B8, symbolScale: 205, weight: .semibold, tags: ["git", "github", "gitlab", "repo", "repos", "branch", "commit", "developer", "folder-types"]),
    .init(id: "ft-terminal", name: "Terminal", symbol: "terminal.fill", topHex: 0x334155, midHex: 0x1E293B, bottomHex: 0x020617, backTopHex: 0x1E293B, backBottomHex: 0x020617, paperTintHex: 0xE2E8F0, symbolTintHex: 0x34D399, glowHex: 0x64748B, symbolScale: 205, weight: .semibold, tags: ["terminal", "shell", "cli", "script", "scripts", "zsh", "bash", "developer", "folder-types"]),
    .init(id: "ft-web-dashboard", name: "Web & Dashboard", symbol: "globe", topHex: 0x3B82F6, midHex: 0x2563EB, bottomHex: 0x1E3A8A, backTopHex: 0x1D4ED8, backBottomHex: 0x172554, paperTintHex: 0xEFF6FF, symbolTintHex: 0xFFFFFF, glowHex: 0x93C5FD, symbolScale: 215, weight: .medium, tags: ["web", "website", "html", "css", "js", "ts", "mjs", "frontend", "dashboard", "react", "next", "developer", "folder-types"]),
    .init(id: "ft-database", name: "Database", symbol: "cylinder.split.1x2.fill", topHex: 0x14B8A6, midHex: 0x0F766E, bottomHex: 0x134E4A, backTopHex: 0x0D9488, backBottomHex: 0x042F2E, paperTintHex: 0xF0FDFA, symbolTintHex: 0xFFFFFF, glowHex: 0x5EEAD4, symbolScale: 205, weight: .medium, tags: ["database", "db", "sql", "postgres", "mongo", "data", "backend", "api", "developer", "folder-types"]),
    .init(id: "ft-ai-ml", name: "AI & ML", symbol: "cpu.fill", topHex: 0x8B5CF6, midHex: 0x7C3AED, bottomHex: 0x4C1D95, backTopHex: 0x6D28D9, backBottomHex: 0x2E1065, paperTintHex: 0xF5F3FF, symbolTintHex: 0xFFFFFF, glowHex: 0xC4B5FD, symbolScale: 210, weight: .medium, tags: ["ai", "ml", "llm", "model", "models", "neural", "jupyter", "python", "developer", "folder-types"]),

    // Design (4)
    .init(id: "ft-design", name: "Design", symbol: "paintbrush.pointed.fill", topHex: 0xF472B6, midHex: 0xEC4899, bottomHex: 0x9D174D, backTopHex: 0xDB2777, backBottomHex: 0x831843, paperTintHex: 0xFDF2F8, symbolTintHex: 0xFFFFFF, glowHex: 0xFBCFE8, symbolScale: 210, weight: .medium, tags: ["design", "art", "creative", "studio", "illustration", "graphics", "folder-types"]),
    .init(id: "ft-ui-mockups", name: "UI & Mockups", symbol: "rectangle.on.rectangle.angled", topHex: 0xEC4899, midHex: 0xDB2777, bottomHex: 0x831843, backTopHex: 0xBE185D, backBottomHex: 0x500724, paperTintHex: 0xFCE7F3, symbolTintHex: 0xFFFFFF, glowHex: 0xF9A8D4, symbolScale: 215, weight: .medium, tags: ["ui", "ux", "figma", "sketch", "wireframe", "prototype", "mockup", "design", "folder-types"]),
    .init(id: "ft-branding", name: "Brand & Logos", symbol: "paintpalette.fill", topHex: 0xFB7185, midHex: 0xE11D48, bottomHex: 0x881337, backTopHex: 0xBE123C, backBottomHex: 0x4C0519, paperTintHex: 0xFFF1F2, symbolTintHex: 0xFFFFFF, glowHex: 0xFECDD3, symbolScale: 210, weight: .medium, tags: ["brand", "branding", "logo", "logos", "color", "palette", "identity", "design", "folder-types"]),
    .init(id: "ft-fonts-assets", name: "Fonts & Assets", symbol: "textformat", topHex: 0xC084FC, midHex: 0x9333EA, bottomHex: 0x581C87, backTopHex: 0x7E22CE, backBottomHex: 0x3B0764, paperTintHex: 0xFAF5FF, symbolTintHex: 0xFFFFFF, glowHex: 0xE9D5FF, symbolScale: 215, weight: .semibold, tags: ["font", "fonts", "typography", "typeface", "asset", "assets", "icon", "icons", "design", "folder-types"]),

    // Photos (3)
    .init(id: "ft-photos", name: "Photos", symbol: "photo.on.rectangle.angled", topHex: 0xA78BFA, midHex: 0x7C3AED, bottomHex: 0x4C1D95, backTopHex: 0x6D28D9, backBottomHex: 0x2E1065, paperTintHex: 0xF5F3FF, symbolTintHex: 0xFFFFFF, glowHex: 0xDDD6FE, symbolScale: 215, weight: .medium, tags: ["photo", "photos", "picture", "pictures", "image", "images", "album", "gallery", "folder-types"]),
    .init(id: "ft-camera-raw", name: "Camera & RAW", symbol: "camera.fill", topHex: 0x818CF8, midHex: 0x4F46E5, bottomHex: 0x312E81, backTopHex: 0x4338CA, backBottomHex: 0x1E1B4B, paperTintHex: 0xEEF2FF, symbolTintHex: 0xFFFFFF, glowHex: 0xC7D2FE, symbolScale: 210, weight: .medium, tags: ["camera", "raw", "shoot", "photoshoot", "dslr", "cr2", "dng", "heic", "jpg", "jpeg", "photos", "folder-types"]),
    .init(id: "ft-screenshots", name: "Screenshots", symbol: "viewfinder", topHex: 0x38BDF8, midHex: 0x0284C7, bottomHex: 0x0C4A6E, backTopHex: 0x0369A1, backBottomHex: 0x082F49, paperTintHex: 0xF0F9FF, symbolTintHex: 0xFFFFFF, glowHex: 0xBAE6FD, symbolScale: 215, weight: .semibold, tags: ["screenshot", "screenshots", "capture", "screen", "snap", "png", "photos", "folder-types"]),

    // Video (3)
    .init(id: "ft-videos", name: "Videos", symbol: "film.fill", topHex: 0xFB7185, midHex: 0xE11D48, bottomHex: 0x881337, backTopHex: 0xBE123C, backBottomHex: 0x4C0519, paperTintHex: 0xFFF1F2, symbolTintHex: 0xFFFFFF, glowHex: 0xFECDD3, symbolScale: 215, weight: .medium, tags: ["video", "videos", "movie", "movies", "film", "cinema", "mp4", "mov", "mkv", "folder-types"]),
    .init(id: "ft-video-edit", name: "Video Edit", symbol: "video.fill", topHex: 0xF43F5E, midHex: 0xBE123C, bottomHex: 0x881337, backTopHex: 0x9F1239, backBottomHex: 0x4C0519, paperTintHex: 0xFFE4E6, symbolTintHex: 0xFFFFFF, glowHex: 0xFDA4AF, symbolScale: 210, weight: .medium, tags: ["edit", "editing", "footage", "broll", "clip", "clips", "reel", "shorts", "youtube", "vlog", "video", "folder-types"]),
    .init(id: "ft-recordings", name: "Recordings", symbol: "record.circle.fill", topHex: 0xEF4444, midHex: 0xDC2626, bottomHex: 0x7F1D1D, backTopHex: 0xB91C1C, backBottomHex: 0x450A0A, paperTintHex: 0xFEF2F2, symbolTintHex: 0xFFFFFF, glowHex: 0xFCA5A5, symbolScale: 215, weight: .medium, tags: ["recording", "recordings", "screencast", "stream", "webinar", "demo", "video", "folder-types"]),

    // Audio (3)
    .init(id: "ft-music", name: "Music", symbol: "music.note", topHex: 0xFB923C, midHex: 0xF97316, bottomHex: 0x9A3412, backTopHex: 0xEA580C, backBottomHex: 0x7C2D12, paperTintHex: 0xFFF7ED, symbolTintHex: 0xFFFFFF, glowHex: 0xFED7AA, symbolScale: 215, weight: .semibold, tags: ["music", "song", "songs", "track", "tracks", "album", "playlist", "mp3", "flac", "audio", "folder-types"]),
    .init(id: "ft-podcasts", name: "Podcasts", symbol: "mic.fill", topHex: 0xF97316, midHex: 0xEA580C, bottomHex: 0x7C2D12, backTopHex: 0xC2410C, backBottomHex: 0x431407, paperTintHex: 0xFFEDD5, symbolTintHex: 0xFFFFFF, glowHex: 0xFDBA74, symbolScale: 210, weight: .medium, tags: ["podcast", "podcasts", "voice", "memo", "memos", "recording", "interview", "audio", "folder-types"]),
    .init(id: "ft-audio-sfx", name: "Audio & SFX", symbol: "waveform", topHex: 0xFBBF24, midHex: 0xD97706, bottomHex: 0x78350F, backTopHex: 0xB45309, backBottomHex: 0x451A03, paperTintHex: 0xFFFBEB, symbolTintHex: 0xFFFFFF, glowHex: 0xFDE68A, symbolScale: 215, weight: .semibold, tags: ["audio", "sound", "sfx", "beat", "beats", "sample", "samples", "wav", "mix", "folder-types"]),

    // Documents (4)
    .init(id: "ft-documents", name: "Documents", symbol: "doc.text.fill", topHex: 0x38BDF8, midHex: 0x0EA5E9, bottomHex: 0x0369A1, backTopHex: 0x0284C7, backBottomHex: 0x0C4A6E, paperTintHex: 0xF0F9FF, symbolTintHex: 0xFFFFFF, glowHex: 0xBAE6FD, symbolScale: 210, weight: .medium, tags: ["document", "documents", "doc", "docs", "pdf", "report", "letter", "form", "folder-types"]),
    .init(id: "ft-notes", name: "Notes", symbol: "note.text", topHex: 0x7DD3FC, midHex: 0x0284C7, bottomHex: 0x075985, backTopHex: 0x0369A1, backBottomHex: 0x0C4A6E, paperTintHex: 0xE0F2FE, symbolTintHex: 0xFFFFFF, glowHex: 0xBAE6FD, symbolScale: 210, weight: .medium, tags: ["note", "notes", "writing", "draft", "drafts", "markdown", "md", "txt", "essay", "documents", "folder-types"]),
    .init(id: "ft-guides", name: "Guides & IDs", symbol: "text.book.closed.fill", topHex: 0x60A5FA, midHex: 0x1D4ED8, bottomHex: 0x1E3A8A, backTopHex: 0x1E40AF, backBottomHex: 0x172554, paperTintHex: 0xEFF6FF, symbolTintHex: 0xFFFFFF, glowHex: 0xBFDBFE, symbolScale: 205, weight: .medium, tags: ["manual", "manuals", "guide", "guides", "handbook", "certificate", "id", "kyc", "wiki", "documents", "folder-types"]),
    .init(id: "ft-spreadsheets", name: "Spreadsheets", symbol: "tablecells.fill", topHex: 0x34D399, midHex: 0x059669, bottomHex: 0x064E3B, backTopHex: 0x047857, backBottomHex: 0x022C22, paperTintHex: 0xECFDF5, symbolTintHex: 0xFFFFFF, glowHex: 0xA7F3D0, symbolScale: 210, weight: .medium, tags: ["sheet", "sheets", "spreadsheet", "csv", "excel", "xlsx", "numbers", "table", "documents", "folder-types"]),

    // Finance (4)
    .init(id: "ft-finance", name: "Finance", symbol: "banknote.fill", topHex: 0x34D399, midHex: 0x10B981, bottomHex: 0x047857, backTopHex: 0x059669, backBottomHex: 0x064E3B, paperTintHex: 0xECFDF5, symbolTintHex: 0xFFFFFF, glowHex: 0xA7F3D0, symbolScale: 220, weight: .medium, tags: ["finance", "money", "banking", "bank", "accounting", "ledger", "salary", "budget", "folder-types"]),
    .init(id: "ft-invoices", name: "Invoices", symbol: "doc.richtext.fill", topHex: 0x2DD4BF, midHex: 0x059669, bottomHex: 0x065F46, backTopHex: 0x047857, backBottomHex: 0x064E3B, paperTintHex: 0xF0FDFA, symbolTintHex: 0xFFFFFF, glowHex: 0x99F6E4, symbolScale: 205, weight: .medium, tags: ["invoice", "invoices", "bill", "bills", "billing", "receipt", "receipts", "payment", "finance", "folder-types"]),
    .init(id: "ft-taxes", name: "Taxes & Payslips", symbol: "percent", topHex: 0x4ADE80, midHex: 0x15803D, bottomHex: 0x14532D, backTopHex: 0x166534, backBottomHex: 0x052E16, paperTintHex: 0xF0FDF4, symbolTintHex: 0xFFFFFF, glowHex: 0xBBF7D0, symbolScale: 200, weight: .bold, tags: ["tax", "taxes", "itr", "gst", "payslip", "payslips", "w2", "1099", "audit", "statement", "finance", "folder-types"]),
    .init(id: "ft-investments", name: "Investments", symbol: "chart.line.uptrend.xyaxis", topHex: 0x2DD4BF, midHex: 0x0D9488, bottomHex: 0x115E59, backTopHex: 0x0F766E, backBottomHex: 0x042F2E, paperTintHex: 0xCCFBF1, symbolTintHex: 0xFFFFFF, glowHex: 0x99F6E4, symbolScale: 215, weight: .semibold, tags: ["invest", "investment", "stocks", "crypto", "portfolio", "savings", "expense", "expenses", "finance", "folder-types"]),

    // Work & Office (4)
    .init(id: "ft-work", name: "Work & Office", symbol: "briefcase.fill", topHex: 0x64748B, midHex: 0x334155, bottomHex: 0x0F172A, backTopHex: 0x475569, backBottomHex: 0x0F172A, paperTintHex: 0xF1F5F9, symbolTintHex: 0xFFFFFF, glowHex: 0xCBD5E1, symbolScale: 210, weight: .medium, tags: ["work", "office", "job", "career", "business", "corporate", "folder-types"]),
    .init(id: "ft-clients", name: "Clients", symbol: "person.2.fill", topHex: 0x64748B, midHex: 0x475569, bottomHex: 0x1E293B, backTopHex: 0x334155, backBottomHex: 0x0F172A, paperTintHex: 0xE2E8F0, symbolTintHex: 0xFFFFFF, glowHex: 0xCBD5E1, symbolScale: 220, weight: .medium, tags: ["client", "clients", "people", "hr", "team", "hiring", "candidate", "vendor", "crm", "work", "folder-types"]),
    .init(id: "ft-meetings", name: "Meetings", symbol: "person.3.fill", topHex: 0x3B82F6, midHex: 0x1D4ED8, bottomHex: 0x1E3A8A, backTopHex: 0x1E40AF, backBottomHex: 0x172554, paperTintHex: 0xEFF6FF, symbolTintHex: 0xFFFFFF, glowHex: 0x93C5FD, symbolScale: 225, weight: .medium, tags: ["meeting", "meetings", "presentation", "deck", "slides", "keynote", "pptx", "pitch", "work", "folder-types"]),
    .init(id: "ft-contracts", name: "Contracts", symbol: "signature", topHex: 0x71717A, midHex: 0x3F3F46, bottomHex: 0x18181B, backTopHex: 0x52525B, backBottomHex: 0x09090B, paperTintHex: 0xF4F4F5, symbolTintHex: 0xFDE68A, glowHex: 0xD4D4D8, symbolScale: 220, weight: .semibold, tags: ["contract", "contracts", "legal", "nda", "agreement", "resume", "cv", "proposal", "work", "folder-types"]),

    // Study (3)
    .init(id: "ft-books", name: "Books", symbol: "book.closed.fill", topHex: 0x2DD4BF, midHex: 0x0D9488, bottomHex: 0x115E59, backTopHex: 0x0F766E, backBottomHex: 0x042F2E, paperTintHex: 0xF0FDFA, symbolTintHex: 0xFFFFFF, glowHex: 0x99F6E4, symbolScale: 205, weight: .medium, tags: ["book", "books", "ebook", "epub", "reading", "library", "study", "literature", "folder-types"]),
    .init(id: "ft-courses", name: "Courses", symbol: "graduationcap.fill", topHex: 0x2DD4BF, midHex: 0x14B8A6, bottomHex: 0x0F766E, backTopHex: 0x0D9488, backBottomHex: 0x134E4A, paperTintHex: 0xCCFBF1, symbolTintHex: 0xFFFFFF, glowHex: 0x99F6E4, symbolScale: 220, weight: .medium, tags: ["course", "courses", "lecture", "lectures", "college", "school", "university", "exam", "thesis", "study", "folder-types"]),
    .init(id: "ft-research", name: "Research & Lab", symbol: "flask.fill", topHex: 0x22D3EE, midHex: 0x0891B2, bottomHex: 0x164E63, backTopHex: 0x0E7490, backBottomHex: 0x083344, paperTintHex: 0xECFEFF, symbolTintHex: 0xFFFFFF, glowHex: 0xA5F3FC, symbolScale: 205, weight: .medium, tags: ["lab", "science", "math", "homework", "assignment", "research", "paper", "tutorial", "study", "folder-types"]),

    // Archive (5)
    .init(id: "ft-archives", name: "Archives", symbol: "archivebox.fill", topHex: 0x94A3B8, midHex: 0x64748B, bottomHex: 0x334155, backTopHex: 0x475569, backBottomHex: 0x1E293B, paperTintHex: 0xF1F5F9, symbolTintHex: 0xFFFFFF, glowHex: 0xE2E8F0, symbolScale: 210, weight: .medium, tags: ["archive", "archives", "old", "legacy", "misc", "unsorted", "history", "folder-types"]),
    .init(id: "ft-zips", name: "Zips & Bundles", symbol: "doc.zipper", topHex: 0xA1A1AA, midHex: 0x52525B, bottomHex: 0x27272A, backTopHex: 0x71717A, backBottomHex: 0x18181B, paperTintHex: 0xF4F4F5, symbolTintHex: 0xFFFFFF, glowHex: 0xE4E4E7, symbolScale: 205, weight: .medium, tags: ["zip", "zips", "tar", "gz", "rar", "7z", "compressed", "bundle", "export", "archive", "folder-types"]),
    .init(id: "ft-installers", name: "Installers", symbol: "shippingbox.fill", topHex: 0x78716C, midHex: 0x57534E, bottomHex: 0x292524, backTopHex: 0x44403C, backBottomHex: 0x1C1917, paperTintHex: 0xF5F5F4, symbolTintHex: 0xFFFFFF, glowHex: 0xD6D3D1, symbolScale: 215, weight: .medium, tags: ["installer", "installers", "dmg", "pkg", "setup", "setups", "app", "iso", "archive", "folder-types"]),
    .init(id: "ft-backups", name: "Backups & Dumps", symbol: "externaldrive.fill", topHex: 0x64748B, midHex: 0x3F3F46, bottomHex: 0x18181B, backTopHex: 0x52525B, backBottomHex: 0x09090B, paperTintHex: 0xE4E4E7, symbolTintHex: 0xFFFFFF, glowHex: 0xA1A1AA, symbolScale: 215, weight: .medium, tags: ["backup", "backups", "bak", "snapshot", "dump", "disk", "drive", "archive", "folder-types"]),
    .init(id: "ft-downloads", name: "Downloads", symbol: "arrow.down.circle.fill", topHex: 0x38BDF8, midHex: 0x0284C7, bottomHex: 0x075985, backTopHex: 0x0369A1, backBottomHex: 0x0C4A6E, paperTintHex: 0xF0F9FF, symbolTintHex: 0xFFFFFF, glowHex: 0xBAE6FD, symbolScale: 215, weight: .medium, tags: ["download", "downloads", "inbox", "temp", "tmp", "unsorted", "archive", "folder-types"]),

    // Travel (2)
    .init(id: "ft-travel", name: "Travel", symbol: "airplane", topHex: 0x22D3EE, midHex: 0x06B6D4, bottomHex: 0x0E7490, backTopHex: 0x0891B2, backBottomHex: 0x164E63, paperTintHex: 0xECFEFF, symbolTintHex: 0xFFFFFF, glowHex: 0xA5F3FC, symbolScale: 215, weight: .medium, tags: ["travel", "trip", "trips", "flight", "flights", "vacation", "holiday", "boarding", "folder-types"]),
    .init(id: "ft-maps", name: "Maps & Visa", symbol: "map.fill", topHex: 0x38BDF8, midHex: 0x0891B2, bottomHex: 0x155E75, backTopHex: 0x0E7490, backBottomHex: 0x083344, paperTintHex: 0xF0F9FF, symbolTintHex: 0xFFFFFF, glowHex: 0xBAE6FD, symbolScale: 215, weight: .medium, tags: ["passport", "visa", "map", "maps", "itinerary", "hotel", "booking", "rail", "travel", "folder-types"]),

    // Gaming (2)
    .init(id: "ft-gaming", name: "Gaming", symbol: "gamecontroller.fill", topHex: 0xA78BFA, midHex: 0x7C3AED, bottomHex: 0x4338CA, backTopHex: 0x6D28D9, backBottomHex: 0x312E81, paperTintHex: 0xF5F3FF, symbolTintHex: 0xFFFFFF, glowHex: 0xDDD6FE, symbolScale: 220, weight: .medium, tags: ["game", "games", "gaming", "steam", "controller", "console", "esports", "folder-types"]),
    .init(id: "ft-saves-mods", name: "Saves & Mods", symbol: "opticaldisc.fill", topHex: 0x8B5CF6, midHex: 0x6D28D9, bottomHex: 0x3B0764, backTopHex: 0x5B21B6, backBottomHex: 0x2E1065, paperTintHex: 0xEDE9FE, symbolTintHex: 0xFFFFFF, glowHex: 0xC4B5FD, symbolScale: 215, weight: .medium, tags: ["save", "saves", "rom", "roms", "mod", "mods", "emulator", "patch", "gaming", "folder-types"]),

    // Food & Kitchen (2)
    .init(id: "ft-recipes", name: "Recipes", symbol: "fork.knife", topHex: 0xFBBF24, midHex: 0xD97706, bottomHex: 0x92400E, backTopHex: 0xB45309, backBottomHex: 0x451A03, paperTintHex: 0xFFFBEB, symbolTintHex: 0xFFFFFF, glowHex: 0xFDE68A, symbolScale: 210, weight: .semibold, tags: ["food", "recipe", "recipes", "cooking", "kitchen", "meal", "dining", "menu", "folder-types"]),
    .init(id: "ft-coffee-tea", name: "Coffee & Tea", symbol: "cup.and.saucer.fill", topHex: 0xD97706, midHex: 0xB45309, bottomHex: 0x78350F, backTopHex: 0x92400E, backBottomHex: 0x451A03, paperTintHex: 0xFEF3C7, symbolTintHex: 0xFFFFFF, glowHex: 0xFCD34D, symbolScale: 215, weight: .medium, tags: ["coffee", "tea", "chai", "matcha", "drink", "drinks", "cafe", "espresso", "food", "folder-types"]),

    // Fitness & Health (2)
    .init(id: "ft-fitness", name: "Fitness", symbol: "figure.run", topHex: 0x4ADE80, midHex: 0x22C55E, bottomHex: 0x15803D, backTopHex: 0x16A34A, backBottomHex: 0x14532D, paperTintHex: 0xF0FDF4, symbolTintHex: 0xFFFFFF, glowHex: 0xBBF7D0, symbolScale: 215, weight: .semibold, tags: ["fitness", "gym", "workout", "workouts", "running", "cardio", "training", "sports", "folder-types"]),
    .init(id: "ft-health", name: "Health", symbol: "heart.text.square.fill", topHex: 0xF87171, midHex: 0xDC2626, bottomHex: 0x7F1D1D, backTopHex: 0xB91C1C, backBottomHex: 0x450A0A, paperTintHex: 0xFEF2F2, symbolTintHex: 0xFFFFFF, glowHex: 0xFECACA, symbolScale: 210, weight: .medium, tags: ["health", "medical", "doctor", "lab", "prescription", "wellness", "diet", "fitness", "folder-types"]),

    // Personal (3)
    .init(id: "ft-home", name: "Personal & Home", symbol: "house.fill", topHex: 0xFB7185, midHex: 0xF43F5E, bottomHex: 0xBE123C, backTopHex: 0xE11D48, backBottomHex: 0x881337, paperTintHex: 0xFFF1F2, symbolTintHex: 0xFFFFFF, glowHex: 0xFECDD3, symbolScale: 210, weight: .medium, tags: ["personal", "private", "home", "house", "family", "apartment", "life", "folder-types"]),
    .init(id: "ft-events", name: "Wedding & Events", symbol: "sparkles", topHex: 0xF472B6, midHex: 0xEC4899, bottomHex: 0x9D174D, backTopHex: 0xDB2777, backBottomHex: 0x831843, paperTintHex: 0xFDF2F8, symbolTintHex: 0xFFFFFF, glowHex: 0xFBCFE8, symbolScale: 215, weight: .semibold, tags: ["wedding", "shadi", "shaadi", "invite", "invites", "invitation", "event", "party", "birthday", "diwali", "festival", "personal", "folder-types"]),
    .init(id: "ft-important", name: "Important", symbol: "star.fill", topHex: 0xFCD34D, midHex: 0xF59E0B, bottomHex: 0xB45309, backTopHex: 0xD97706, backBottomHex: 0x78350F, paperTintHex: 0xFFFBEB, symbolTintHex: 0xFFFFFF, glowHex: 0xFEF08A, symbolScale: 210, weight: .medium, tags: ["important", "starred", "priority", "pinned", "favorites", "favourite", "general", "folder-types"]),
]

@main
struct FolderTypesGenerator {
    static func main() throws {
        let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let tmpOut = FileManager.default.temporaryDirectory.appendingPathComponent("foldermint-ft-png", isDirectory: true)
        try? FileManager.default.removeItem(at: tmpOut)
        try ensureDir(tmpOut)

        let webpDir = cwd.appendingPathComponent("FolderMint/Resources/IconPacks/FolderTypes", isDirectory: true)
        let coversDir = cwd.appendingPathComponent("FolderMint/Resources/IconPacks/Covers", isDirectory: true)
        try ensureDir(webpDir)
        try ensureDir(coversDir)

        print("Generating \(defs.count) Folder Types icons...")
        var byID: [String: CGImage] = [:]
        var manifestEntries: [[String: Any]] = []

        for def in defs {
            let img = renderFolderTypeIcon(def)
            byID[def.id] = img
            let pngURL = tmpOut.appendingPathComponent("\(def.id).png")
            let webpURL = webpDir.appendingPathComponent("\(def.id).webp")
            try savePNG(img, to: pngURL)

            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/cwebp")
            proc.arguments = ["-quiet", "-lossless", "-z", "6", pngURL.path, "-o", webpURL.path]
            try proc.run()
            proc.waitUntilExit()
            guard proc.terminationStatus == 0 else {
                throw NSError(domain: "FolderTypesGen", code: 1, userInfo: [NSLocalizedDescriptionKey: "cwebp failed for \(def.id)"])
            }

            let relPath = "IconPacks/FolderTypes/\(def.id).webp"
            manifestEntries.append([
                "id": def.id,
                "name": def.name,
                "category": "Folder Types",
                "packID": "pack-folder-types",
                "imagePath": relPath,
                "previewImagePath": relPath,
                "tags": def.tags,
            ])
        }

        // Cover image (1200x720)
        let coverImg = renderCover(
            bgTop: 0x0F172A,
            bgBottom: 0x1E293B,
            accentGlow: 0x3B82F6,
            images: [byID["ft-finance"]!, byID["ft-photos"]!, byID["ft-code"]!]
        )
        let coverPNG = tmpOut.appendingPathComponent("folder-types-cover.png")
        let coverWebP = coversDir.appendingPathComponent("folder-types-cover.webp")
        try savePNG(coverImg, to: coverPNG)

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/cwebp")
        proc.arguments = ["-quiet", "-q", "88", coverPNG.path, "-o", coverWebP.path]
        try proc.run()
        proc.waitUntilExit()
        guard proc.terminationStatus == 0 else {
            throw NSError(domain: "FolderTypesGen", code: 2, userInfo: [NSLocalizedDescriptionKey: "cwebp failed for cover"])
        }

        let entriesURL = tmpOut.appendingPathComponent("folder-types-manifest.json")
        let entriesData = try JSONSerialization.data(withJSONObject: manifestEntries, options: [.prettyPrinted, .sortedKeys])
        try entriesData.write(to: entriesURL)

        print("✓ Generated \(defs.count) lossless WebP icons -> \(webpDir.path)")
        print("✓ Generated cover -> \(coverWebP.path)")
        print("✓ Manifest snippet -> \(entriesURL.path)")
    }
}
