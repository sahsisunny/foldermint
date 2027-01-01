import AppKit
import Foundation

#if canImport(FoundationModels) && compiler(>=6.2)
import FoundationModels
#endif

struct BulkIconCandidate: Sendable, Hashable {
    let id: String
    let name: String
    let category: String
    let packID: String?
    let tags: [String]
    let isImported: Bool
    let isLocallyAvailable: Bool

    init(
        id: String,
        name: String,
        category: String,
        packID: String?,
        tags: [String] = [],
        isImported: Bool,
        isLocallyAvailable: Bool
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.packID = packID
        self.tags = tags
        self.isImported = isImported
        self.isLocallyAvailable = isLocallyAvailable
    }
}

struct BulkClassificationOutput: Sendable {
    let category: BulkFolderCategory
    let confidence: Double
    let source: BulkClassificationSource
    let reason: String
}

/// Strictly first-level folder scanner, on-device AI categorizer (Apple Intelligence on macOS 26+
/// with deterministic Smart Rules fallback on all macOS 14+ systems), icon matcher, and
/// procedural category icon renderer.
enum FolderCategorizer {
    private static let maxDirectEntriesToInspect = 40
    private static let maxTopExtensions = 6
    private static let maxSampleFileNames = 8
    private static let aiBatchSize = 4

    // MARK: - Availability

    static var isAppleIntelligenceAvailable: Bool {
        #if canImport(FoundationModels) && compiler(>=6.2)
        if #available(macOS 26.0, *) {
            return SystemLanguageModel.default.isAvailable
        }
        #endif
        return false
    }

    static var engineStatusDescription: String {
        #if canImport(FoundationModels) && compiler(>=6.2)
        if #available(macOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                return "Apple Intelligence ready — runs 100% on-device."
            case .unavailable(let reason):
                switch reason {
                case .deviceNotEligible:
                    return "This Mac doesn’t support Apple Intelligence — using Smart Rules."
                case .appleIntelligenceNotEnabled:
                    return "Apple Intelligence is off — using Smart Rules (enable in System Settings for AI)."
                case .modelNotReady:
                    return "Apple Intelligence model is downloading — using Smart Rules for now."
                @unknown default:
                    return "Apple Intelligence unavailable — using Smart Rules."
                }
            }
        }
        #endif
        return "Using on-device Smart Rules (Apple Intelligence requires macOS 26+)."
    }

    // MARK: - Strict First-Level Folder Scanner

    /// Scans ONLY immediate child folders of `parentURL`.
    /// Never descends into nested subdirectories; skips hidden items, packages (`.app`, `.xcodeproj`, etc.), and symlinks.
    static func scanFirstLevelSubfolders(
        in parentURL: URL,
        permissionManager: PermissionManager = PermissionManager(),
        iconManager: IconManager = IconManager()
    ) throws -> [FirstLevelFolderSnapshot] {
        let fm = FileManager.default
        let standardizedParent = parentURL.standardizedFileURL

        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: standardizedParent.path, isDirectory: &isDir) else {
            throw FolderMintError.folderMissing(standardizedParent.path)
        }
        guard isDir.boolValue else {
            throw FolderMintError.notAFolder(standardizedParent.lastPathComponent)
        }

        let keys: [URLResourceKey] = [.isDirectoryKey, .isPackageKey, .isSymbolicLinkKey, .isHiddenKey]
        let directChildren = try fm.contentsOfDirectory(
            at: standardizedParent,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles]
        )

        var snapshots: [FirstLevelFolderSnapshot] = []
        snapshots.reserveCapacity(directChildren.count)

        for child in directChildren {
            let values = try? child.resourceValues(forKeys: Set(keys))
            guard values?.isDirectory == true,
                  values?.isPackage != true,
                  values?.isSymbolicLink != true,
                  values?.isHidden != true else {
                continue
            }

            let standardizedChild = child.standardizedFileURL
            let inspection = inspectDirectContents(of: standardizedChild)
            let hasCustom = iconManager.hasCustomIcon(at: standardizedChild)
            let validation = permissionManager.validateFolderURL(standardizedChild)

            let isValid: Bool
            let validationMessage: String?
            switch validation {
            case .success:
                isValid = true
                validationMessage = nil
            case .failure(let error):
                isValid = false
                validationMessage = error.localizedDescription
            }

            snapshots.append(
                FirstLevelFolderSnapshot(
                    id: standardizedChild.path,
                    url: standardizedChild,
                    name: standardizedChild.lastPathComponent,
                    directItemCount: inspection.itemCount,
                    topExtensions: inspection.topExtensions,
                    sampleFileNames: inspection.sampleFileNames,
                    hasExistingCustomIcon: hasCustom,
                    isValid: isValid,
                    validationMessage: validationMessage
                )
            )
        }

        snapshots.sort {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
        return snapshots
    }

    /// Peeks ONLY at immediate non-hidden entries inside a single first-level folder (never recurses).
    private static func inspectDirectContents(
        of folderURL: URL
    ) -> (itemCount: Int, topExtensions: [String], sampleFileNames: [String]) {
        let fm = FileManager.default
        let keys: [URLResourceKey] = [.isDirectoryKey, .isPackageKey]
        guard let entries = try? fm.contentsOfDirectory(
            at: folderURL,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles]
        ) else {
            return (0, [], [])
        }

        var extensionCounts: [String: Int] = [:]
        var sampleNames: [String] = []
        sampleNames.reserveCapacity(maxSampleFileNames)

        for entry in entries.prefix(maxDirectEntriesToInspect) {
            let values = try? entry.resourceValues(forKeys: Set(keys))
            let isDir = values?.isDirectory == true
            let isPackage = values?.isPackage == true

            // Record meaningful extensions for files and macOS packages (skip pure numeric version fragments like ".1").
            if !isDir || isPackage {
                let ext = entry.pathExtension.lowercased()
                let isNumericOnly = !ext.isEmpty && ext.allSatisfy(\.isNumber)
                if !ext.isEmpty && ext.count <= 12 && !isNumericOnly {
                    extensionCounts[ext, default: 0] += 1
                }
            }

            if sampleNames.count < maxSampleFileNames {
                let name = entry.lastPathComponent
                if name.count <= 40 {
                    sampleNames.append(name)
                } else {
                    sampleNames.append(String(name.prefix(37)) + "...")
                }
            }
        }

        let topExtensions = extensionCounts
            .sorted { lhs, rhs in
                if lhs.value != rhs.value { return lhs.value > rhs.value }
                return lhs.key < rhs.key
            }
            .prefix(maxTopExtensions)
            .map(\.key)

        return (entries.count, Array(topExtensions), sampleNames)
    }

    // MARK: - Classification Pipeline

    static func classifyFolders(
        _ snapshots: [FirstLevelFolderSnapshot],
        preferAppleIntelligence: Bool,
        onProgress: (@Sendable (_ completed: Int, _ total: Int, _ status: String) -> Void)? = nil
    ) async -> [String: BulkClassificationOutput] {
        guard !snapshots.isEmpty else { return [:] }
        let total = snapshots.count

        // Always start with deterministic Smart Rules so every folder has a reliable baseline.
        var results: [String: BulkClassificationOutput] = [:]
        results.reserveCapacity(total)
        for snapshot in snapshots {
            results[snapshot.id] = classifyWithRules(snapshot)
        }

        guard preferAppleIntelligence else {
            onProgress?(total, total, "Categorized \(total) of \(total) folders by name & rules.")
            return results
        }

        #if canImport(FoundationModels) && compiler(>=6.2)
        if #available(macOS 26.0, *), SystemLanguageModel.default.isAvailable {
            let totalBatches = max(1, (total + aiBatchSize - 1) / aiBatchSize)
            var batchStart = 0
            var batchIndex = 0
            var completed = 0

            while batchStart < total {
                if Task.isCancelled { break }
                let batchEnd = min(total, batchStart + aiBatchSize)
                let batch = Array(snapshots[batchStart..<batchEnd])
                batchIndex += 1

                onProgress?(
                    completed,
                    total,
                    "Analyzing with Apple Intelligence — \(completed)/\(total) folders (batch \(batchIndex)/\(totalBatches))…"
                )

                let aiBatch = await classifyBatchWithAppleIntelligence(batch)
                for (id, output) in aiBatch {
                    results[id] = output
                }

                completed = batchEnd
                onProgress?(
                    completed,
                    total,
                    "Analyzed \(completed)/\(total) folders with Apple Intelligence"
                )

                batchStart = batchEnd
            }
            return results
        }
        #endif

        onProgress?(total, total, "Categorized \(total) of \(total) folders by name & rules.")
        return results
    }

    #if canImport(FoundationModels) && compiler(>=6.2)
    @available(macOS 26.0, *)
    private static func classifyBatchWithAppleIntelligence(
        _ batch: [FirstLevelFolderSnapshot]
    ) async -> [String: BulkClassificationOutput] {
        let validKeys = BulkFolderCategory.allCases.map(\.rawValue).joined(separator: ", ")
        let instructions = """
        You classify macOS first-level folders into one best category key based on folder name and direct file hints.
        Allowed category keys: \(validKeys).
        Important rules:
        - Use folder name strongly when descriptive (e.g. Installers -> archive, Screenshots -> photos, Invoices -> finance, Shadi/Wedding -> personal).
        - Installers, disk images (.dmg, .pkg), archives (.zip, .tar), downloads, and tool dumps go in 'archive', NOT 'developer'.
        - Web code files (.html, .css, .js, .ts, .tsx, .mjs, .json) and dashboards/apps go in 'developer', NOT 'design'.
        - Use 'design' only for UI/graphic design assets (.fig, .sketch, .psd, .ai, .svg), mockups, branding, fonts, or art.
        - Use ONLY one exact lowercase key. Return one entry per folder index. Keep reasons 3-6 words.
        """

        var lines: [String] = []
        lines.reserveCapacity(batch.count)
        for (idx, snap) in batch.enumerated() {
            var parts: [String] = ["[\(idx)] name=\"\(snap.name)\""]
            if snap.directItemCount == 0 {
                parts.append("contents=empty")
            } else {
                var hint = "\(snap.directItemCount) items"
                if !snap.topExtensions.isEmpty {
                    hint += ", ext: \(snap.topExtensions.joined(separator: ", "))"
                }
                if !snap.sampleFileNames.isEmpty {
                    hint += ", files: \(snap.sampleFileNames.prefix(5).joined(separator: ", "))"
                }
                parts.append("contents=(\(hint))")
            }
            lines.append(parts.joined(separator: " "))
        }

        let prompt = "Classify these folders:\n" + lines.joined(separator: "\n")

        do {
            let session = LanguageModelSession(instructions: instructions)
            let options = GenerationOptions(temperature: 0.0)
            let response = try await session.respond(
                to: prompt,
                generating: AIFolderBatchResponse.self,
                options: options
            )

            var mapped: [String: BulkClassificationOutput] = [:]
            for entry in response.content.items {
                guard entry.index >= 0, entry.index < batch.count else { continue }
                guard let category = parseCategory(entry.category) else { continue }
                let snap = batch[entry.index]
                let cleanReason = entry.reason.trimmingCharacters(in: .whitespacesAndNewlines)
                mapped[snap.id] = BulkClassificationOutput(
                    category: category,
                    confidence: 0.9,
                    source: .appleIntelligence,
                    reason: cleanReason.isEmpty ? "Detected by Apple Intelligence" : cleanReason
                )
            }
            return mapped
        } catch {
            // Gracefully fall back to Smart Rules already computed for this batch.
            return [:]
        }
    }
    #endif

    static func parseCategory(_ raw: String) -> BulkFolderCategory? {
        let normalized = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "&", with: " ")
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "_", with: " ")
            .split(separator: " ")
            .joined(separator: " ")

        if let direct = BulkFolderCategory(rawValue: normalized) {
            return direct
        }

        let aliases: [String: BulkFolderCategory] = [
            "dev": .developer,
            "code": .developer,
            "coding": .developer,
            "software": .developer,
            "programming": .developer,
            "projects": .developer,
            "creative": .design,
            "ui": .design,
            "ux": .design,
            "graphics": .design,
            "photo": .photos,
            "pictures": .photos,
            "images": .photos,
            "photography": .photos,
            "media": .video,
            "videos": .video,
            "movies": .video,
            "film": .video,
            "music": .audio,
            "sound": .audio,
            "podcasts": .audio,
            "podcast": .audio,
            "doc": .documents,
            "docs": .documents,
            "notes": .documents,
            "writing": .documents,
            "money": .finance,
            "taxes": .finance,
            "tax": .finance,
            "invoices": .finance,
            "banking": .finance,
            "office": .work,
            "business": .work,
            "work office": .work,
            "work and office": .work,
            "education": .study,
            "school": .study,
            "college": .study,
            "university": .study,
            "books": .study,
            "learning": .study,
            "backup": .archive,
            "backups": .archive,
            "archives": .archive,
            "downloads": .archive,
            "installers": .archive,
            "trips": .travel,
            "vacation": .travel,
            "games": .gaming,
            "game": .gaming,
            "kitchen": .food,
            "recipes": .food,
            "food kitchen": .food,
            "food and kitchen": .food,
            "health": .fitness,
            "sports": .fitness,
            "workout": .fitness,
            "workouts": .fitness,
            "home": .personal,
            "family": .personal,
            "life": .personal,
            "general": .other,
            "misc": .other,
        ]
        return aliases[normalized]
    }

    // MARK: - Deterministic Smart Rules Classifier

    private struct CategoryRule {
        let category: BulkFolderCategory
        let exactNames: Set<String>
        let keywords: Set<String>
        let extensions: Set<String>
        let fileHints: Set<String>
    }

    private static let rules: [CategoryRule] = [
        CategoryRule(
            category: .developer,
            exactNames: ["developer", "dev", "code", "coding", "repos", "repositories", "github", "gitlab", "scripts", "sites", "workspace", "programming", "src", "apps", "dashboard"],
            keywords: ["dev", "code", "coding", "repo", "repos", "git", "github", "gitlab", "api", "backend", "frontend", "fullstack", "dashboard", "web", "app", "apps", "ios", "macos", "android", "flutter", "react", "next", "node", "python", "swift", "rust", "golang", "docker", "kubernetes", "k8s", "terraform", "sql", "database", "db", "script", "scripts", "cli", "sdk", "ml", "ai", "llm", "build", "builds", "server", "cloud", "xcode", "plugin", "extension", "bot", "source", "engineering", "terminal", "shell", "dotfiles"],
            extensions: ["swift", "py", "js", "ts", "tsx", "jsx", "mjs", "cjs", "go", "rs", "java", "kt", "c", "cpp", "h", "hpp", "m", "mm", "rb", "php", "cs", "sh", "zsh", "json", "yaml", "yml", "toml", "sql", "graphql", "proto", "dockerfile", "xcodeproj", "xcworkspace", "playground", "gradle", "cmake", "lock", "env", "html", "css", "scss", "vue", "svelte", "ipynb"],
            fileHints: ["package.json", "cargo.toml", "pyproject.toml", "project.yml", "dockerfile", "makefile", "go.mod", "gemfile", "podfile", "requirements.txt", "tsconfig.json", "readme.md"]
        ),
        CategoryRule(
            category: .design,
            exactNames: ["design", "designs", "ui", "ux", "figma", "mockups", "branding", "assets", "icons", "fonts", "illustrations", "graphics", "creative"],
            keywords: ["design", "designs", "designer", "ui", "ux", "figma", "sketch", "mockup", "mockups", "wireframe", "prototype", "brand", "branding", "logo", "logos", "icon", "icons", "font", "fonts", "typeface", "vector", "vectors", "illustration", "illustrations", "graphic", "graphics", "art", "artwork", "poster", "posters", "banner", "thumbnail", "thumbnails", "template", "templates", "psd", "canva", "blender", "3d", "render", "renders", "creative", "palette"],
            extensions: ["fig", "sketch", "psd", "psb", "ai", "eps", "svg", "xd", "indd", "blend", "obj", "fbx", "usdz", "glb", "gltf", "ttf", "otf", "woff", "woff2", "afdesign", "afphoto", "c4d", "procreate"],
            fileHints: ["design-system", "brand", "logo", "mockup", "wireframe", "icon", "thumbnail"]
        ),
        CategoryRule(
            category: .photos,
            exactNames: ["pictures", "photos", "photo", "images", "img", "screenshots", "camera", "albums", "wallpapers", "gallery", "portraits", "raw"],
            keywords: ["photo", "photos", "picture", "pictures", "pic", "pics", "image", "images", "img", "screenshot", "screenshots", "snap", "snaps", "camera", "album", "albums", "wallpaper", "wallpapers", "portrait", "portraits", "shoot", "photoshoot", "lightroom", "gallery", "memories", "selfie", "raw", "exif", "hdr", "scans", "scan", "dcim"],
            extensions: ["jpg", "jpeg", "png", "heic", "heif", "webp", "tiff", "tif", "gif", "cr2", "cr3", "nef", "arw", "dng", "raf", "orf", "rw2", "bmp", "ico", "icns", "photoslibrary", "lrdata"],
            fileHints: ["img_", "dsc_", "screenshot", "photo", "wallpaper"]
        ),
        CategoryRule(
            category: .video,
            exactNames: ["movies", "movie", "videos", "video", "films", "film", "clips", "footage", "b-roll", "broll", "reels", "shorts", "youtube", "recordings"],
            keywords: ["video", "videos", "movie", "movies", "film", "films", "clip", "clips", "footage", "broll", "reel", "reels", "short", "shorts", "youtube", "tiktok", "edit", "edits", "editing", "render", "premiere", "resolve", "davinci", "fcp", "finalcut", "motion", "aftereffects", "vlog", "vlogs", "recording", "recordings", "screencast", "screencasts", "cinema", "trailer", "episode", "episodes", "shows", "series"],
            extensions: ["mp4", "mov", "mkv", "avi", "webm", "m4v", "wmv", "flv", "mts", "m2ts", "prores", "prproj", "drp", "fcpbundle", "aep", "srt", "vtt"],
            fileHints: ["b-roll", "footage", "clip", "screen recording", "final cut"]
        ),
        CategoryRule(
            category: .audio,
            exactNames: ["music", "audio", "songs", "podcasts", "podcast", "samples", "beats", "sfx", "sound", "sounds", "voice", "tracks"],
            keywords: ["music", "audio", "song", "songs", "track", "tracks", "album", "albums", "playlist", "playlists", "podcast", "podcasts", "beat", "beats", "sample", "samples", "sfx", "sound", "sounds", "soundtrack", "voice", "voicenote", "voicenotes", "memo", "memos", "stem", "stems", "mix", "mixes", "master", "midi", "synth", "guitar", "piano", "logic", "ableton", "flstudio", "garageband", "vinyl", "flacs", "mp3s"],
            extensions: ["mp3", "wav", "flac", "m4a", "aac", "ogg", "opus", "aiff", "aif", "alac", "mid", "midi", "logicx", "als", "flp", "band"],
            fileHints: ["podcast", "sfx", "beat", "mix", "audio"]
        ),
        CategoryRule(
            category: .finance,
            exactNames: ["finance", "finances", "taxes", "tax", "invoices", "invoice", "receipts", "receipt", "billing", "expenses", "expense", "banking", "bank", "budget", "payroll", "accounting", "investments", "stocks", "crypto"],
            keywords: ["finance", "finances", "financial", "tax", "taxes", "itr", "gst", "invoice", "invoices", "receipt", "receipts", "bill", "bills", "billing", "expense", "expenses", "bank", "banking", "statement", "statements", "budget", "budgets", "payroll", "salary", "payslip", "payslips", "accounting", "ledger", "invest", "investment", "investments", "stock", "stocks", "portfolio", "crypto", "insurance", "loan", "mortgage", "rent", "payment", "payments", "money", "audit"],
            extensions: ["qfx", "ofx", "qbo", "numbers", "xlsx", "xls", "csv"],
            fileHints: ["invoice", "receipt", "tax", "statement", "payslip", "budget", "expense", "gst", "itr", "w2", "1099"]
        ),
        CategoryRule(
            category: .work,
            exactNames: ["work", "office", "clients", "client", "business", "company", "meetings", "meeting", "contracts", "contract", "proposals", "reports", "decks", "presentations", "hr", "hiring", "career", "resume", "job", "jobs", "admin", "operations", "marketing", "sales"],
            keywords: ["work", "office", "client", "clients", "business", "corp", "company", "meeting", "meetings", "contract", "contracts", "agreement", "legal", "nda", "proposal", "proposals", "pitch", "deck", "decks", "presentation", "presentations", "slides", "report", "reports", "strategy", "roadmap", "kpi", "okr", "hr", "hiring", "candidate", "candidates", "interview", "interviews", "resume", "cv", "career", "job", "jobs", "vendor", "vendors", "marketing", "sales", "crm", "ops", "admin", "team", "onboarding"],
            extensions: ["pptx", "ppt", "key", "docx", "doc", "xlsx", "xls"],
            fileHints: ["contract", "nda", "proposal", "resume", "cv", "deck", "presentation", "meeting", "minutes", "report"]
        ),
        CategoryRule(
            category: .study,
            exactNames: ["study", "school", "college", "university", "uni", "courses", "course", "classes", "class", "lectures", "lecture", "exams", "exam", "homework", "assignments", "thesis", "research", "papers", "books", "ebooks", "reading", "library", "tutorials"],
            keywords: ["study", "studying", "school", "college", "university", "uni", "semester", "course", "courses", "class", "classes", "lecture", "lectures", "exam", "exams", "quiz", "test", "homework", "assignment", "assignments", "lab", "labs", "thesis", "dissertation", "research", "paper", "papers", "syllabus", "textbook", "textbooks", "book", "books", "ebook", "ebooks", "reading", "math", "physics", "chemistry", "biology", "history", "science", "economics", "tutorial", "tutorials", "learn", "learning", "cert", "certification"],
            extensions: ["epub", "mobi", "azw3", "djvu", "bib", "tex", "ris", "apkg"],
            fileHints: ["syllabus", "lecture", "assignment", "homework", "exam", "thesis", "chapter", "slides", "paper"]
        ),
        CategoryRule(
            category: .documents,
            exactNames: ["documents", "document", "docs", "doc", "notes", "note", "writing", "drafts", "letters", "forms", "pdfs", "pdf", "text", "wiki", "obsidian", "journal", "manuals"],
            keywords: ["document", "documents", "doc", "docs", "note", "notes", "write", "writing", "draft", "drafts", "article", "articles", "blog", "essay", "essays", "letter", "letters", "form", "forms", "pdf", "pdfs", "manual", "manuals", "guide", "guides", "handout", "policy", "policies", "spec", "specs", "minutes", "memo", "records", "certificates", "certificate", "id", "ids", "kyc", "markdown", "notion", "obsidian"],
            extensions: ["pdf", "txt", "md", "markdown", "rtf", "rtfd", "pages", "odt", "docx", "doc", "csv"],
            fileHints: ["readme", "notes", "draft", "letter", "form", "guide", "manual"]
        ),
        CategoryRule(
            category: .archive,
            exactNames: ["archive", "archives", "archived", "backup", "backups", "old", "legacy", "trash", "downloads", "inbox", "temp", "tmp", "unsorted", "installer", "installers", "setups", "dmg", "zip", "zips", "misc", "dump"],
            keywords: ["archive", "archives", "archived", "backup", "backups", "bak", "old", "legacy", "previous", "history", "export", "exports", "download", "downloads", "installer", "installers", "setup", "setups", "pkg", "dmg", "iso", "zip", "zips", "compressed", "snapshot", "snapshots", "dump", "inbox", "temp", "tmp", "cache", "logs", "unsorted", "cleanup", "to-sort", "2019", "2020", "2021", "2022", "2023"],
            extensions: ["zip", "tar", "gz", "tgz", "bz2", "xz", "7z", "rar", "dmg", "pkg", "iso", "img", "bak", "log", "archive", "sparsebundle", "sparseimage"],
            fileHints: ["backup", "archive", "installer", "export", "old"]
        ),
        CategoryRule(
            category: .travel,
            exactNames: ["travel", "travels", "trip", "trips", "vacation", "vacations", "holiday", "holidays", "flights", "flight", "itinerary", "passports", "passport", "visa", "maps", "camping", "roadtrip"],
            keywords: ["travel", "travels", "trip", "trips", "vacation", "vacations", "holiday", "holidays", "tour", "flight", "flights", "ticket", "tickets", "boarding", "hotel", "hotels", "booking", "bookings", "airbnb", "itinerary", "passport", "passports", "visa", "visas", "map", "maps", "route", "roadtrip", "camping", "hike", "hiking", "trek", "trekking", "luggage", "destination", "cruise", "rail", "train", "bike", "ride", "rides"],
            extensions: ["gpx", "kml", "kmz", "pkpass"],
            fileHints: ["boarding", "itinerary", "ticket", "flight", "hotel", "visa", "passport", "booking"]
        ),
        CategoryRule(
            category: .gaming,
            exactNames: ["games", "game", "gaming", "roms", "mods", "saves", "steam", "emulators", "minecraft", "esports", "streaming"],
            keywords: ["game", "games", "gaming", "gamer", "rom", "roms", "mod", "mods", "save", "saves", "steam", "epic", "gog", "emulator", "emulators", "playstation", "xbox", "nintendo", "switch", "ps5", "unity", "unreal", "godot", "minecraft", "valorant", "fortnite", "fifa", "gta", "rpg", "fps", "esports", "twitch", "replay", "replays"],
            extensions: ["nes", "smc", "sfc", "gba", "nds", "cia", "nsp", "xci", "wad", "pk3", "sav", "replay", "unitypackage", "uasset"],
            fileHints: ["save", "mod", "rom", "steam", "replay"]
        ),
        CategoryRule(
            category: .food,
            exactNames: ["food", "recipes", "recipe", "cooking", "kitchen", "baking", "bakery", "coffee", "tea", "drinks", "cocktails", "dining", "restaurants", "menus", "groceries"],
            keywords: ["food", "foods", "recipe", "recipes", "cook", "cooking", "cookbook", "kitchen", "bake", "baking", "bakery", "meal", "meals", "mealprep", "diet", "nutrition", "grocery", "groceries", "coffee", "espresso", "matcha", "tea", "chai", "drink", "drinks", "cocktail", "cocktails", "wine", "dessert", "desserts", "cake", "pizza", "sushi", "menu", "menus", "restaurant", "restaurants"],
            extensions: ["paprikarecipes", "cook"],
            fileHints: ["recipe", "menu", "grocery", "ingredients", "meal"]
        ),
        CategoryRule(
            category: .fitness,
            exactNames: ["fitness", "gym", "workout", "workouts", "health", "medical", "sports", "sport", "running", "cycling", "yoga", "swimming", "wellness", "training"],
            keywords: ["fitness", "fit", "gym", "workout", "workouts", "exercise", "exercises", "strength", "cardio", "run", "running", "marathon", "cycle", "cycling", "bike", "yoga", "pilates", "swim", "swimming", "cricket", "football", "soccer", "tennis", "basketball", "hoops", "sport", "sports", "training", "health", "medical", "doctor", "lab", "prescription", "wellness", "strava", "garmin"],
            extensions: ["fit", "tcx"],
            fileHints: ["workout", "training", "medical", "lab", "prescription", "strava"]
        ),
        CategoryRule(
            category: .personal,
            exactNames: ["personal", "private", "family", "home", "house", "wedding", "shadi", "shaadi", "birthday", "events", "event", "friends", "gifts", "style", "fashion", "wardrobe", "skincare", "pets", "dog", "cat", "hobbies", "diwali", "christmas", "holi", "eid", "festival", "festivals", "celebration"],
            keywords: ["personal", "private", "family", "mom", "dad", "kids", "baby", "home", "house", "apartment", "renovation", "decor", "garden", "wedding", "shadi", "shaadi", "marriage", "sangeet", "mehndi", "invite", "invites", "invitation", "invitations", "bridal", "birthday", "anniversary", "party", "event", "events", "gift", "gifts", "shopping", "wishlist", "style", "fashion", "wardrobe", "outfit", "lookbook", "skincare", "beauty", "jewelry", "selfcare", "pet", "pets", "dog", "cat", "hobby", "hobbies", "diwali", "christmas", "holi", "eid", "festival", "festivals", "celebration", "holiday"],
            extensions: [],
            fileHints: ["wedding", "birthday", "invitation", "family", "home", "wishlist"]
        ),
    ]

    static func classifyWithRules(_ snapshot: FirstLevelFolderSnapshot) -> BulkClassificationOutput {
        let lowerName = snapshot.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let nameTokens = tokenize(snapshot.name)
        let extSet = Set(snapshot.topExtensions.map { $0.lowercased() })
        let lowerSamples = snapshot.sampleFileNames.map { $0.lowercased() }

        var bestCategory: BulkFolderCategory = .other
        var bestScore: Double = 0
        var bestSource: BulkClassificationSource = .smartRules
        var bestReason = "No strong match — placed in General"

        for rule in rules {
            var score: Double = 0
            var matchedName = false
            var reasonParts: [String] = []

            // Folder name is the primary signal when AI is unavailable or turned off.
            if rule.exactNames.contains(lowerName) {
                score += 10.0
                matchedName = true
                reasonParts.append("Folder name “\(snapshot.name)”")
            }

            let matchedKeywords = nameTokens.filter { rule.keywords.contains($0) }
            if !matchedKeywords.isEmpty {
                score += min(10.0, Double(matchedKeywords.count) * 5.0)
                matchedName = true
                if reasonParts.isEmpty {
                    let preview = matchedKeywords.prefix(2).joined(separator: ", ")
                    reasonParts.append("Folder name matches “\(preview)”")
                }
            }

            let matchedExts = snapshot.topExtensions.filter { rule.extensions.contains($0.lowercased()) }
            if !matchedExts.isEmpty {
                // Direct file extensions provide helpful secondary context (or primary signal for generic names).
                score += min(5.4, Double(matchedExts.count) * 1.8)
                let topMatched = matchedExts.prefix(2).map { ".\($0)" }.joined(separator: ", ")
                reasonParts.append("Contains \(topMatched) files")
            }

            let hasFileHint = lowerSamples.contains { sample in
                rule.fileHints.contains { hint in sample.contains(hint) }
            }
            if hasFileHint {
                score += 1.6
                if reasonParts.isEmpty {
                    reasonParts.append("File names match \(rule.category.displayName.lowercased())")
                }
            }

            // Extra bump when ALL inspected top extensions belong to one clear type (e.g. .swift + .json).
            if !extSet.isEmpty && matchedExts.count == extSet.count && rule.extensions.count >= 4 {
                score += 1.2
            }

            if score > bestScore {
                bestScore = score
                bestCategory = rule.category
                bestSource = matchedName ? .folderName : .smartRules
                bestReason = reasonParts.isEmpty
                    ? "Matches \(rule.category.displayName)"
                    : reasonParts.prefix(2).joined(separator: " · ")
            }
        }

        let confidence: Double
        if bestScore <= 0 {
            confidence = 0.25
        } else {
            confidence = min(0.95, 0.45 + (bestScore / 14.0) * 0.5)
        }

        return BulkClassificationOutput(
            category: bestCategory,
            confidence: confidence,
            source: bestSource,
            reason: bestReason
        )
    }

    /// Splits a folder name on punctuation, whitespace, and camelCase boundaries so `"Art"` never matches `"Party"`.
    static func tokenize(_ text: String) -> [String] {
        var spaced = ""
        let chars = Array(text)
        for i in chars.indices {
            let ch = chars[i]
            if i > 0, ch.isUppercase, chars[i - 1].isLowercase {
                spaced.append(" ")
            } else if i > 0, ch.isUppercase, chars[i - 1].isUppercase, i + 1 < chars.count, chars[i + 1].isLowercase {
                spaced.append(" ")
            }
            spaced.append(ch)
        }

        return spaced
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
    }

    // MARK: - Icon Matching

    /// Picks the best matching icon ID from `candidates` for a given folder category & name.
    /// When `availableOnly` is true, ignores remote icons not downloaded locally (caller renders a category fallback icon).
    static func assignIconID(
        for category: BulkFolderCategory,
        folderName: String,
        candidates: [BulkIconCandidate],
        availableOnly: Bool
    ) -> String? {
        let pool = availableOnly ? candidates.filter(\.isLocallyAvailable) : candidates
        guard !pool.isEmpty else { return nil }

        let byID = Dictionary(uniqueKeysWithValues: pool.map { ($0.id, $0) })
        let folderTokens = Set(tokenize(folderName))

        // 1. Exact folder name match (e.g. "Invoices" -> "Invoices" icon, "Diwali" -> "Diwali" icon).
        let normalizedFolder = tokenize(folderName).joined(separator: " ")
        if !normalizedFolder.isEmpty {
            if let exact = pool.first(where: { tokenize($0.name).joined(separator: " ") == normalizedFolder }) {
                return exact.id
            }
        }

        // 2. Strong name/tag overlap within the category's preferred packs, custom icons, or celebration/wedding packs.
        // Note: restrict generic pack fallback to curated `preferredIconIDs` so unrelated icons never slip in.
        let lowerFolder = folderName.lowercased()
        let allowedCategoryIconIDs = Set(category.preferredIconIDs)
        if !folderTokens.isEmpty {
            var eligiblePacks = Set(category.preferredPackIDs)
            if category == .personal {
                eligiblePacks.insert("pack-wedding")
                eligiblePacks.insert("pack-festivals")
            }
            var bestMatch: (id: String, score: Int)?
            for candidate in pool {
                let isFolderTypesPack = candidate.packID == "pack-folder-types"
                // Inside the bundled multi-category Folder Types pack, only score icons belonging to this category.
                if isFolderTypesPack && !allowedCategoryIconIDs.contains(candidate.id) {
                    continue
                }
                let isPreferredPack = candidate.packID.map { eligiblePacks.contains($0) } ?? false
                guard isPreferredPack || candidate.isImported else { continue }
                let iconTokens = Set(tokenize(candidate.name))
                let tagTokens = Set(candidate.tags.map { $0.lowercased() })
                let nameOverlap = folderTokens.intersection(iconTokens).count
                let tagOverlap = folderTokens.intersection(tagTokens).count
                let compoundHits = (nameOverlap == 0 && tagOverlap == 0 && isFolderTypesPack)
                    ? candidate.tags.filter { $0.count >= 4 && lowerFolder.contains($0) }.count
                    : 0
                guard nameOverlap > 0 || tagOverlap > 0 || compoundHits > 0 else { continue }
                let score = nameOverlap * 12 + tagOverlap * 6 + compoundHits * 4
                    + (isFolderTypesPack ? 4 : (isPreferredPack ? 2 : 0))
                if bestMatch == nil || score > bestMatch!.score {
                    bestMatch = (candidate.id, score)
                }
            }
            if let bestMatch {
                return bestMatch.id
            }
        }

        // 3. Curated preferred icon IDs for this category.
        for preferredID in category.preferredIconIDs {
            if byID[preferredID] != nil {
                return preferredID
            }
        }

        // 4. First available icon inside a dedicated thematic pack (never blindly grab an unrelated icon from generic packs).
        let genericPackIDs: Set<String> = ["pack-minimal", "pack-gradient", "pack-folder-types"]
        for packID in category.preferredPackIDs where !genericPackIDs.contains(packID) {
            if let icon = pool.first(where: { $0.packID == packID }) {
                return icon.id
            }
        }

        // No strong local match — let caller generate a cohesive category SF Symbol folder icon.
        return nil
    }

    // MARK: - 57 Curated Tagged Folder-Type Icon Presets

    static let iconPresets: [BulkFolderIconPreset] = [
        // Developer (6)
        .init(id: "preset-dev-code", name: "Code", category: .developer, sfSymbol: "chevron.left.forwardslash.chevron.right", primaryColorHex: 0x4F46E5, secondaryColorHex: 0x1E1B4B, tags: ["code", "coding", "source", "src", "programming", "dev", "developer", "swift", "python"]),
        .init(id: "preset-dev-git", name: "Git Repos", category: .developer, sfSymbol: "arrow.triangle.branch", primaryColorHex: 0x334155, secondaryColorHex: 0x0F172A, tags: ["git", "github", "gitlab", "repo", "repos", "branch", "commit", "developer"]),
        .init(id: "preset-dev-terminal", name: "Terminal", category: .developer, sfSymbol: "terminal.fill", primaryColorHex: 0x1E293B, secondaryColorHex: 0x020617, tags: ["terminal", "shell", "cli", "script", "scripts", "zsh", "bash", "developer"]),
        .init(id: "preset-dev-web", name: "Web & Dashboard", category: .developer, sfSymbol: "globe", primaryColorHex: 0x2563EB, secondaryColorHex: 0x1E3A8A, tags: ["web", "website", "html", "css", "js", "ts", "mjs", "frontend", "dashboard", "react", "next", "developer"]),
        .init(id: "preset-dev-database", name: "Database", category: .developer, sfSymbol: "cylinder.split.1x2.fill", primaryColorHex: 0x0F766E, secondaryColorHex: 0x134E4A, tags: ["database", "db", "sql", "postgres", "mongo", "data", "backend", "api", "developer"]),
        .init(id: "preset-dev-ai", name: "AI & ML", category: .developer, sfSymbol: "cpu.fill", primaryColorHex: 0x7C3AED, secondaryColorHex: 0x2E1065, tags: ["ai", "ml", "llm", "model", "models", "neural", "jupyter", "python", "developer"]),

        // Design (4)
        .init(id: "preset-design-studio", name: "Design", category: .design, sfSymbol: "paintbrush.pointed.fill", primaryColorHex: 0xEC4899, secondaryColorHex: 0x9D174D, tags: ["design", "art", "creative", "studio", "illustration", "graphics"]),
        .init(id: "preset-design-ui", name: "UI & Mockups", category: .design, sfSymbol: "rectangle.on.rectangle.angled", primaryColorHex: 0xDB2777, secondaryColorHex: 0x831843, tags: ["ui", "ux", "figma", "sketch", "wireframe", "prototype", "mockup", "design"]),
        .init(id: "preset-design-brand", name: "Brand & Logos", category: .design, sfSymbol: "paintpalette.fill", primaryColorHex: 0xE11D48, secondaryColorHex: 0x881337, tags: ["brand", "branding", "logo", "logos", "color", "palette", "identity", "design"]),
        .init(id: "preset-design-fonts", name: "Fonts & Assets", category: .design, sfSymbol: "textformat", primaryColorHex: 0xA855F7, secondaryColorHex: 0x581C87, tags: ["font", "fonts", "typography", "typeface", "asset", "assets", "icon", "icons", "design"]),

        // Photos (3)
        .init(id: "preset-photos-library", name: "Photos", category: .photos, sfSymbol: "photo.on.rectangle.angled", primaryColorHex: 0x8B5CF6, secondaryColorHex: 0x4C1D95, tags: ["photo", "photos", "picture", "pictures", "image", "images", "album", "gallery"]),
        .init(id: "preset-photos-camera", name: "Camera & RAW", category: .photos, sfSymbol: "camera.fill", primaryColorHex: 0x6366F1, secondaryColorHex: 0x312E81, tags: ["camera", "raw", "shoot", "photoshoot", "dslr", "cr2", "dng", "heic", "jpg", "jpeg", "photos"]),
        .init(id: "preset-photos-screenshots", name: "Screenshots", category: .photos, sfSymbol: "viewfinder", primaryColorHex: 0x0EA5E9, secondaryColorHex: 0x075985, tags: ["screenshot", "screenshots", "capture", "screen", "snap", "png", "photos"]),

        // Video (3)
        .init(id: "preset-video-film", name: "Video & Movies", category: .video, sfSymbol: "film.fill", primaryColorHex: 0xE11D48, secondaryColorHex: 0x881337, tags: ["video", "videos", "movie", "movies", "film", "cinema", "mp4", "mov", "mkv"]),
        .init(id: "preset-video-edit", name: "Video Editing", category: .video, sfSymbol: "video.fill", primaryColorHex: 0xF43F5E, secondaryColorHex: 0x9F1239, tags: ["edit", "editing", "footage", "broll", "clip", "clips", "reel", "shorts", "youtube", "vlog", "video"]),
        .init(id: "preset-video-screen", name: "Recordings", category: .video, sfSymbol: "record.circle.fill", primaryColorHex: 0xB91C1C, secondaryColorHex: 0x450A0A, tags: ["recording", "recordings", "screencast", "stream", "webinar", "demo", "video"]),

        // Audio (3)
        .init(id: "preset-audio-music", name: "Music", category: .audio, sfSymbol: "music.note", primaryColorHex: 0xF97316, secondaryColorHex: 0xC2410C, tags: ["music", "song", "songs", "track", "tracks", "album", "playlist", "mp3", "flac", "audio"]),
        .init(id: "preset-audio-podcast", name: "Podcasts", category: .audio, sfSymbol: "mic.fill", primaryColorHex: 0xEA580C, secondaryColorHex: 0x7C2D12, tags: ["podcast", "podcasts", "voice", "memo", "memos", "recording", "interview", "audio"]),
        .init(id: "preset-audio-sfx", name: "Audio & SFX", category: .audio, sfSymbol: "waveform", primaryColorHex: 0xD97706, secondaryColorHex: 0x78350F, tags: ["audio", "sound", "sfx", "beat", "beats", "sample", "samples", "wav", "mix"]),

        // Documents (4)
        .init(id: "preset-docs-general", name: "Documents", category: .documents, sfSymbol: "doc.text.fill", primaryColorHex: 0x0EA5E9, secondaryColorHex: 0x0369A1, tags: ["document", "documents", "doc", "docs", "pdf", "report", "letter", "form"]),
        .init(id: "preset-docs-notes", name: "Notes & Writing", category: .documents, sfSymbol: "note.text", primaryColorHex: 0x38BDF8, secondaryColorHex: 0x0284C7, tags: ["note", "notes", "writing", "draft", "drafts", "markdown", "md", "txt", "essay", "documents"]),
        .init(id: "preset-docs-guides", name: "Manuals & IDs", category: .documents, sfSymbol: "text.book.closed.fill", primaryColorHex: 0x0284C7, secondaryColorHex: 0x0C4A6E, tags: ["manual", "manuals", "guide", "guides", "handbook", "certificate", "id", "kyc", "wiki", "documents"]),
        .init(id: "preset-docs-sheets", name: "Spreadsheets", category: .documents, sfSymbol: "tablecells.fill", primaryColorHex: 0x059669, secondaryColorHex: 0x064E3B, tags: ["sheet", "sheets", "spreadsheet", "csv", "excel", "xlsx", "numbers", "table", "documents"]),

        // Finance (4)
        .init(id: "preset-fin-overview", name: "Finance", category: .finance, sfSymbol: "banknote.fill", primaryColorHex: 0x10B981, secondaryColorHex: 0x047857, tags: ["finance", "money", "banking", "bank", "accounting", "ledger", "salary", "budget"]),
        .init(id: "preset-fin-invoices", name: "Invoices", category: .finance, sfSymbol: "doc.richtext.fill", primaryColorHex: 0x059669, secondaryColorHex: 0x065F46, tags: ["invoice", "invoices", "bill", "bills", "billing", "receipt", "receipts", "payment", "finance"]),
        .init(id: "preset-fin-tax", name: "Taxes & Payslips", category: .finance, sfSymbol: "percent", primaryColorHex: 0x15803D, secondaryColorHex: 0x14532D, tags: ["tax", "taxes", "itr", "gst", "payslip", "payslips", "w2", "1099", "audit", "statement", "finance"]),
        .init(id: "preset-fin-invest", name: "Investments", category: .finance, sfSymbol: "chart.line.uptrend.xyaxis", primaryColorHex: 0x0D9488, secondaryColorHex: 0x115E59, tags: ["invest", "investment", "stocks", "crypto", "portfolio", "savings", "expense", "expenses", "finance"]),

        // Work & Office (4)
        .init(id: "preset-work-office", name: "Work & Office", category: .work, sfSymbol: "briefcase.fill", primaryColorHex: 0x334155, secondaryColorHex: 0x0F172A, tags: ["work", "office", "job", "career", "business", "corporate"]),
        .init(id: "preset-work-clients", name: "Clients & People", category: .work, sfSymbol: "person.2.fill", primaryColorHex: 0x475569, secondaryColorHex: 0x1E293B, tags: ["client", "clients", "people", "hr", "team", "hiring", "candidate", "vendor", "crm", "work"]),
        .init(id: "preset-work-meetings", name: "Meetings & Decks", category: .work, sfSymbol: "person.3.fill", primaryColorHex: 0x1D4ED8, secondaryColorHex: 0x1E3A8A, tags: ["meeting", "meetings", "presentation", "deck", "slides", "keynote", "pptx", "pitch", "work"]),
        .init(id: "preset-work-contracts", name: "Contracts & Legal", category: .work, sfSymbol: "signature", primaryColorHex: 0x3F3F46, secondaryColorHex: 0x18181B, tags: ["contract", "contracts", "legal", "nda", "agreement", "resume", "cv", "proposal", "work"]),

        // Study (3)
        .init(id: "preset-study-books", name: "Books & Reading", category: .study, sfSymbol: "book.closed.fill", primaryColorHex: 0x0D9488, secondaryColorHex: 0x115E59, tags: ["book", "books", "ebook", "epub", "reading", "library", "study", "literature"]),
        .init(id: "preset-study-courses", name: "Courses & Lectures", category: .study, sfSymbol: "graduationcap.fill", primaryColorHex: 0x14B8A6, secondaryColorHex: 0x0F766E, tags: ["course", "courses", "lecture", "lectures", "college", "school", "university", "exam", "thesis", "study"]),
        .init(id: "preset-study-lab", name: "Notes & Lab", category: .study, sfSymbol: "flask.fill", primaryColorHex: 0x0891B2, secondaryColorHex: 0x164E63, tags: ["lab", "science", "math", "homework", "assignment", "research", "paper", "tutorial", "study"]),

        // Archive (5)
        .init(id: "preset-arch-box", name: "Archive", category: .archive, sfSymbol: "archivebox.fill", primaryColorHex: 0x64748B, secondaryColorHex: 0x334155, tags: ["archive", "archives", "old", "legacy", "misc", "unsorted", "history"]),
        .init(id: "preset-arch-zip", name: "Zips & Bundles", category: .archive, sfSymbol: "doc.zipper", primaryColorHex: 0x52525B, secondaryColorHex: 0x27272A, tags: ["zip", "zips", "tar", "gz", "rar", "7z", "compressed", "bundle", "export", "archive"]),
        .init(id: "preset-arch-installers", name: "Installers", category: .archive, sfSymbol: "shippingbox.fill", primaryColorHex: 0x475569, secondaryColorHex: 0x1E293B, tags: ["installer", "installers", "dmg", "pkg", "setup", "setups", "app", "iso", "archive"]),
        .init(id: "preset-arch-backup", name: "Backups & Dumps", category: .archive, sfSymbol: "externaldrive.fill", primaryColorHex: 0x3F3F46, secondaryColorHex: 0x18181B, tags: ["backup", "backups", "bak", "snapshot", "dump", "disk", "drive", "archive"]),
        .init(id: "preset-arch-downloads", name: "Downloads & Inbox", category: .archive, sfSymbol: "arrow.down.circle.fill", primaryColorHex: 0x0284C7, secondaryColorHex: 0x0C4A6E, tags: ["download", "downloads", "inbox", "temp", "tmp", "unsorted", "archive"]),

        // Travel (3)
        .init(id: "preset-travel-trips", name: "Travel & Trips", category: .travel, sfSymbol: "airplane", primaryColorHex: 0x06B6D4, secondaryColorHex: 0x0E7490, tags: ["travel", "trip", "trips", "flight", "flights", "vacation", "holiday", "boarding"]),
        .init(id: "preset-travel-docs", name: "Passports & Maps", category: .travel, sfSymbol: "map.fill", primaryColorHex: 0x0891B2, secondaryColorHex: 0x155E75, tags: ["passport", "visa", "map", "maps", "itinerary", "hotel", "booking", "rail", "travel"]),
        .init(id: "preset-travel-outdoor", name: "Outdoor & Rides", category: .travel, sfSymbol: "tent.fill", primaryColorHex: 0x0F766E, secondaryColorHex: 0x134E4A, tags: ["camping", "hike", "trek", "roadtrip", "bike", "ride", "mountains", "coastal", "travel"]),

        // Gaming (3)
        .init(id: "preset-game-main", name: "Gaming", category: .gaming, sfSymbol: "gamecontroller.fill", primaryColorHex: 0x7C3AED, secondaryColorHex: 0x4338CA, tags: ["game", "games", "gaming", "steam", "controller", "console", "esports"]),
        .init(id: "preset-game-saves", name: "Saves & Mods", category: .gaming, sfSymbol: "opticaldisc.fill", primaryColorHex: 0x6D28D9, secondaryColorHex: 0x3B0764, tags: ["save", "saves", "rom", "roms", "mod", "mods", "emulator", "patch", "gaming"]),
        .init(id: "preset-game-trophies", name: "Streams & Scores", category: .gaming, sfSymbol: "trophy.fill", primaryColorHex: 0x9333EA, secondaryColorHex: 0x581C87, tags: ["trophy", "achievements", "twitch", "stream", "replay", "score", "gaming"]),

        // Food & Kitchen (3)
        .init(id: "preset-food-recipes", name: "Recipes", category: .food, sfSymbol: "fork.knife", primaryColorHex: 0xD97706, secondaryColorHex: 0x92400E, tags: ["food", "recipe", "recipes", "cooking", "kitchen", "meal", "dining", "menu"]),
        .init(id: "preset-food-drinks", name: "Coffee & Tea", category: .food, sfSymbol: "cup.and.saucer.fill", primaryColorHex: 0xB45309, secondaryColorHex: 0x78350F, tags: ["coffee", "tea", "chai", "matcha", "drink", "drinks", "cafe", "espresso", "food"]),
        .init(id: "preset-food-baking", name: "Bakery & Grocery", category: .food, sfSymbol: "basket.fill", primaryColorHex: 0xEA580C, secondaryColorHex: 0x9A3412, tags: ["bakery", "baking", "grocery", "groceries", "dessert", "cake", "ingredients", "food"]),

        // Fitness (3)
        .init(id: "preset-fit-workout", name: "Fitness & Gym", category: .fitness, sfSymbol: "figure.run", primaryColorHex: 0x22C55E, secondaryColorHex: 0x15803D, tags: ["fitness", "gym", "workout", "workouts", "running", "cardio", "training", "sports"]),
        .init(id: "preset-fit-strength", name: "Strength & Logs", category: .fitness, sfSymbol: "dumbbell.fill", primaryColorHex: 0x16A34A, secondaryColorHex: 0x14532D, tags: ["strength", "weights", "lifting", "crossfit", "yoga", "cycling", "strava", "fitness"]),
        .init(id: "preset-fit-health", name: "Health & Medical", category: .fitness, sfSymbol: "heart.text.square.fill", primaryColorHex: 0xDC2626, secondaryColorHex: 0x7F1D1D, tags: ["health", "medical", "doctor", "lab", "prescription", "wellness", "diet", "fitness"]),

        // Personal (4)
        .init(id: "preset-personal-home", name: "Personal & Home", category: .personal, sfSymbol: "house.fill", primaryColorHex: 0xF43F5E, secondaryColorHex: 0xBE123C, tags: ["personal", "private", "home", "house", "family", "apartment", "life"]),
        .init(id: "preset-personal-events", name: "Wedding & Events", category: .personal, sfSymbol: "sparkles", primaryColorHex: 0xEC4899, secondaryColorHex: 0x9D174D, tags: ["wedding", "shadi", "shaadi", "invite", "invites", "invitation", "event", "party", "birthday", "diwali", "festival", "personal"]),
        .init(id: "preset-personal-gifts", name: "Gifts & Shopping", category: .personal, sfSymbol: "gift.fill", primaryColorHex: 0xE11D48, secondaryColorHex: 0x881337, tags: ["gift", "gifts", "shopping", "wishlist", "order", "orders", "celebration", "personal"]),
        .init(id: "preset-personal-pets", name: "Pets & Hobbies", category: .personal, sfSymbol: "pawprint.fill", primaryColorHex: 0xFB7185, secondaryColorHex: 0xBE123C, tags: ["pet", "pets", "dog", "cat", "hobby", "hobbies", "style", "fashion", "wardrobe", "journal", "personal"]),

        // General (2)
        .init(id: "preset-other-general", name: "General", category: .other, sfSymbol: "folder.fill", primaryColorHex: 0x3B82F6, secondaryColorHex: 0x1D4ED8, tags: ["general", "folder", "default", "other", "misc"]),
        .init(id: "preset-other-starred", name: "Important", category: .other, sfSymbol: "star.fill", primaryColorHex: 0xF59E0B, secondaryColorHex: 0xB45309, tags: ["important", "starred", "priority", "pinned", "favorites", "favourite", "general"]),
    ]

    static func preset(for id: String) -> BulkFolderIconPreset? {
        iconPresets.first { $0.id == id }
    }

    static func presets(for category: BulkFolderCategory) -> [BulkFolderIconPreset] {
        iconPresets.filter { $0.category == category }
    }

    static func assignPresetID(
        for category: BulkFolderCategory,
        folderName: String,
        extensions: [String] = []
    ) -> String {
        let categoryPresets = presets(for: category)
        guard let fallback = categoryPresets.first?.id else {
            return "preset-other-general"
        }

        let lowerName = folderName.lowercased()
        let nameTokens = Set(tokenize(folderName))
        let extTokens = Set(extensions.map { $0.lowercased() })

        var best: (id: String, score: Int)?
        for preset in categoryPresets {
            var score = 0
            let tagSet = Set(preset.tags)
            let nameOverlap = nameTokens.intersection(tagSet).count
            score += nameOverlap * 8
            if nameOverlap == 0 {
                // Handle compound folder names like "slackdump" or "myphotos" without matching short substrings like "art".
                let compoundHits = preset.tags.filter { $0.count >= 4 && lowerName.contains($0) }.count
                score += compoundHits * 4
            }
            let extOverlap = extTokens.intersection(tagSet).count
            score += extOverlap * 5
            if score > 0 && (best == nil || score > best!.score) {
                best = (preset.id, score)
            }
        }
        return best?.id ?? fallback
    }

    static func relatedTags(for category: BulkFolderCategory, folderName: String) -> [String] {
        var seen = Set<String>()
        var tags: [String] = []
        func add(_ t: String) {
            let clean = t.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty && seen.insert(clean).inserted {
                tags.append(clean)
            }
        }
        for tok in tokenize(folderName) where tok.count >= 3 {
            add(tok)
        }
        add(category.rawValue)
        for preset in presets(for: category) {
            for t in preset.tags.prefix(3) {
                add(t)
            }
        }
        return Array(tags.prefix(10))
    }

    static func relatedLibraryIconIDs(
        for category: BulkFolderCategory,
        folderName: String,
        candidates: [BulkIconCandidate]
    ) -> [String] {
        let folderTokens = Set(tokenize(folderName))
        let catTokens = Set(presets(for: category).flatMap(\.tags)).union([category.rawValue])
        let preferredIDs = Dictionary(uniqueKeysWithValues: category.preferredIconIDs.enumerated().map { ($1, $0) })
        let preferredPacks = Set(category.preferredPackIDs)

        var scored: [(id: String, score: Int)] = []
        for candidate in candidates {
            var score = 0
            let tagSet = Set(candidate.tags.map { $0.lowercased() })
            let nameTokens = Set(tokenize(candidate.name))

            if let rank = preferredIDs[candidate.id] {
                score += 40 - rank * 3
            }
            if let packID = candidate.packID, preferredPacks.contains(packID) {
                // Multi-category bundled Folder Types pack should only boost icons curated for this category.
                if packID != "pack-folder-types" || preferredIDs[candidate.id] != nil {
                    score += 12
                }
            }
            let folderTagHits = folderTokens.intersection(tagSet).count + folderTokens.intersection(nameTokens).count
            score += folderTagHits * 14
            let catTagHits = catTokens.intersection(tagSet).count
            score += min(24, catTagHits * 5)

            if score >= 10 {
                scored.append((candidate.id, score))
            }
        }

        scored.sort { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            return lhs.id < rhs.id
        }
        return scored.map(\.id)
    }

    static func makePresetSpec(
        preset: BulkFolderIconPreset,
        texture: CustomTextureStyle = .smooth
    ) -> CustomFolderSpec {
        var spec = CustomFolderSpec()
        spec.kind = .symbol
        spec.texture = texture
        spec.primaryColorHex = preset.primaryColorHex
        spec.secondaryColorHex = preset.secondaryColorHex
        spec.useGradient = true
        spec.accentColorHex = 0xFFFFFF
        spec.showPaperTab = true
        spec.showShadow = true
        spec.showMedallion = true
        spec.showVignette = false
        spec.symbolName = preset.sfSymbol
        spec.scale = 1.0
        return spec
    }

    static func renderPresetPreviewImage(
        preset: BulkFolderIconPreset,
        texture: CustomTextureStyle = .smooth,
        size: Int = 256
    ) -> NSImage? {
        let spec = makePresetSpec(preset: preset, texture: texture)
        guard let cg = try? CustomIconRenderer.render(spec: spec, canvasSize: size) else {
            return nil
        }
        return NSImage(cgImage: cg, size: NSSize(width: size, height: size))
    }

    static func ensurePresetIconPNG(
        preset: BulkFolderIconPreset,
        texture: CustomTextureStyle = .smooth,
        outputDirectory: URL
    ) throws -> URL {
        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        let fileURL = outputDirectory.appendingPathComponent("\(preset.id)-\(texture.rawValue.lowercased()).png")
        if FileManager.default.fileExists(atPath: fileURL.path) {
            return fileURL
        }
        let spec = makePresetSpec(preset: preset, texture: texture)
        let cg = try CustomIconRenderer.render(spec: spec, canvasSize: AppConfig.targetIconPixelSize)
        try ImageProcessor().writePNG(cg, to: fileURL)
        return fileURL
    }

    // MARK: - Cohesive Procedural Category Icons

    static func makeCategorySpec(
        category: BulkFolderCategory,
        texture: CustomTextureStyle = .smooth
    ) -> CustomFolderSpec {
        var spec = CustomFolderSpec()
        spec.kind = .symbol
        spec.texture = texture
        spec.primaryColorHex = category.primaryColorHex
        spec.secondaryColorHex = category.secondaryColorHex
        spec.useGradient = true
        spec.accentColorHex = 0xFFFFFF
        spec.showPaperTab = true
        spec.showShadow = true
        spec.showMedallion = true
        spec.showVignette = false
        spec.symbolName = category.sfSymbol
        spec.scale = 1.0
        return spec
    }

    static func renderCategoryPreviewImage(
        category: BulkFolderCategory,
        texture: CustomTextureStyle = .smooth,
        size: Int = 256
    ) -> NSImage? {
        let spec = makeCategorySpec(category: category, texture: texture)
        guard let cg = try? CustomIconRenderer.render(spec: spec, canvasSize: size) else {
            return nil
        }
        return NSImage(cgImage: cg, size: NSSize(width: size, height: size))
    }

    static func ensureCategoryIconPNG(
        category: BulkFolderCategory,
        texture: CustomTextureStyle = .smooth,
        outputDirectory: URL
    ) throws -> URL {
        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        let fileURL = outputDirectory.appendingPathComponent("bulk-\(category.rawValue)-\(texture.rawValue.lowercased()).png")
        if FileManager.default.fileExists(atPath: fileURL.path) {
            return fileURL
        }
        let spec = makeCategorySpec(category: category, texture: texture)
        let cg = try CustomIconRenderer.render(spec: spec, canvasSize: AppConfig.targetIconPixelSize)
        try ImageProcessor().writePNG(cg, to: fileURL)
        return fileURL
    }
}

#if canImport(FoundationModels) && compiler(>=6.2)
@available(macOS 26.0, *)
@Generable
fileprivate struct AIFolderBatchResponse {
    @Guide(description: "One classification entry for every folder listed in the prompt.")
    var items: [AIFolderEntry]
}

@available(macOS 26.0, *)
@Generable
fileprivate struct AIFolderEntry {
    @Guide(description: "Zero-based index matching the folder line in the prompt.")
    var index: Int

    @Guide(description: "Exact category key: developer, design, photos, video, audio, documents, finance, work, study, archive, travel, gaming, food, fitness, personal, or other.")
    var category: String

    @Guide(description: "Short 3-6 word reason explaining why this category fits.")
    var reason: String
}
#endif
