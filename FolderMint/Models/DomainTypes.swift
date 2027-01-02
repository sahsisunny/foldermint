import Foundation

enum FolderItemStatus: String, Codable, Sendable, CaseIterable {
    case active
    case missing
    case moved
    case failedApply
    case failedRestore

    var displayLabel: String {
        switch self {
        case .active: return "Applied"
        case .missing: return "Missing"
        case .moved: return "Moved"
        case .failedApply: return "Apply failed"
        case .failedRestore: return "Restore failed"
        }
    }

    var isHealthy: Bool {
        self == .active || self == .moved
    }
}

enum SidebarSection: String, Identifiable, CaseIterable, Sendable {
    case browse
    case myFolders
    case iconPacks
    case customIcons
    case favorites
    case recentlyUsed
    case settings
    case about

    var id: String { rawValue }

    static var librarySections: [SidebarSection] {
        [.browse, .myFolders, .iconPacks, .customIcons, .favorites, .recentlyUsed]
    }

    var title: String {
        switch self {
        case .browse: return "Browse"
        case .myFolders: return "My Folders"
        case .iconPacks: return "Icon Packs"
        case .customIcons: return "Custom Icons"
        case .favorites: return "Favourites"
        case .recentlyUsed: return "Recently Used"
        case .settings: return "Settings"
        case .about: return "About"
        }
    }

    var symbolName: String {
        switch self {
        case .browse: return "square.grid.2x2"
        case .myFolders: return "folder.badge.gearshape"
        case .iconPacks: return "shippingbox"
        case .customIcons: return "wand.and.stars"
        case .favorites: return "heart"
        case .recentlyUsed: return "clock"
        case .settings: return "gearshape"
        case .about: return "info.circle"
        }
    }
}

enum CustomIconKind: String, CaseIterable, Identifiable, Sendable {
    case symbol = "Symbol"
    case emoji = "Emoji"
    case monogram = "Monogram"
    case color = "Color"
    case image = "Image"

    var id: String { rawValue }

    var title: String { rawValue }

    var subtitle: String {
        switch self {
        case .symbol: return "SF Symbol emblem"
        case .emoji: return "Any emoji badge"
        case .monogram: return "Text label (1–5 chars)"
        case .color: return "Solid or gradient shell"
        case .image: return "PNG, JPEG, or HEIC"
        }
    }

    var sfSymbol: String {
        switch self {
        case .symbol: return "star.square.on.square"
        case .emoji: return "face.smiling"
        case .monogram: return "textformat"
        case .color: return "paintpalette"
        case .image: return "photo.badge.plus"
        }
    }

    var accentHex: UInt32 {
        switch self {
        case .symbol: return 0x6366F1
        case .emoji: return 0xF59E0B
        case .monogram: return 0x0EA5E9
        case .color: return 0x10B981
        case .image: return 0xEC4899
        }
    }
}

enum AppAppearance: String, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

enum FolderMintError: LocalizedError, Sendable {
    case notAFolder(String)
    case folderMissing(String)
    case permissionDenied(String, recovery: String)
    case readOnlyLocation(String)
    case systemProtected(String)
    case iCloudRootBlocked(String)
    case unsupportedImageFormat(String)
    case corruptImage(String)
    case imageTooLarge(String)
    case iconLoadFailed(String)
    case applyFailed(String)
    case restoreFailed(String)
    case backupFailed(String)

    var errorDescription: String? {
        switch self {
        case .notAFolder(let name):
            return "“\(name)” isn’t a folder."
        case .folderMissing(let path):
            return "The folder at \(path) can’t be found."
        case .permissionDenied(let name, let recovery):
            return "FolderMint doesn’t have permission to modify “\(name)”. \(recovery)"
        case .readOnlyLocation(let name):
            return "“\(name)” is on a read-only volume or locked location and can’t be changed."
        case .systemProtected(let name):
            return "“\(name)” is a protected macOS location and can’t be customised."
        case .iCloudRootBlocked(let name):
            return "macOS protects the iCloud-synced \(name) folder itself. Pick a folder inside \(name) instead."
        case .unsupportedImageFormat(let ext):
            let suffix = ext.isEmpty ? "this file" : ".\(ext.lowercased()) files"
            return "FolderMint doesn’t support \(suffix). Choose a PNG, JPEG, or HEIC image."
        case .corruptImage(let name):
            return "“\(name)” couldn’t be read as a valid image. Try exporting it again as PNG, JPEG, or HEIC."
        case .imageTooLarge(let detail):
            return "This image is too large to import safely (\(detail)). Choose an image under 25 MB."
        case .iconLoadFailed(let name):
            return "Couldn’t load artwork for “\(name)”."
        case .applyFailed(let name):
            return "Couldn’t apply the icon to “\(name)”. Check folder permissions and try again."
        case .restoreFailed(let name):
            return "Couldn’t restore “\(name)”. The record was kept so you can retry."
        case .backupFailed(let name):
            return "Couldn’t back up the existing icon for “\(name)”, so no changes were made."
        }
    }
}

struct SelectedFolder: Identifiable, Hashable, Sendable {
    let id: UUID
    let url: URL
    var name: String { url.lastPathComponent }
    var path: String { url.path }
    var isValid: Bool
    var validationMessage: String?

    init(id: UUID = UUID(), url: URL, isValid: Bool = true, validationMessage: String? = nil) {
        self.id = id
        self.url = url.standardizedFileURL
        self.isValid = isValid
        self.validationMessage = validationMessage
    }
}

struct CustomImageEditorPayload: Identifiable {
    let id = UUID()
    let initialKind: CustomIconKind
    let sourceURL: URL?
    let existingIcon: FolderIcon?
    var suggestedName: String? = nil
    var subtypeOverride: String? = nil
}

enum InlineWorkspaceRoute: Identifiable {
    case previewApply(icon: FolderIcon, folders: [SelectedFolder])
    case customCreator(CustomImageEditorPayload)
    case aiGenerator
    case bulkCategorize

    var id: String {
        switch self {
        case .previewApply(let icon, _): return "preview-\(icon.id)"
        case .customCreator(let payload): return "custom-\(payload.id.uuidString)"
        case .aiGenerator: return "ai-generator"
        case .bulkCategorize: return "bulk-categorize"
        }
    }

    var sidebarActionID: String {
        switch self {
        case .previewApply: return "chooseFolders"
        case .customCreator: return "createCustom"
        case .aiGenerator: return "aiGenerate"
        case .bulkCategorize: return "bulkCategorize"
        }
    }
}

// MARK: - Bulk AI Categorization Types

enum BulkFolderCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case developer
    case design
    case photos
    case video
    case audio
    case documents
    case finance
    case work
    case study
    case archive
    case travel
    case gaming
    case food
    case fitness
    case personal
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .developer: return "Developer"
        case .design: return "Design"
        case .photos: return "Photos"
        case .video: return "Video"
        case .audio: return "Audio"
        case .documents: return "Documents"
        case .finance: return "Finance"
        case .work: return "Work & Office"
        case .study: return "Study"
        case .archive: return "Archive"
        case .travel: return "Travel"
        case .gaming: return "Gaming"
        case .food: return "Food & Kitchen"
        case .fitness: return "Fitness"
        case .personal: return "Personal"
        case .other: return "General"
        }
    }

    var sfSymbol: String {
        switch self {
        case .developer: return "chevron.left.forwardslash.chevron.right"
        case .design: return "paintbrush.pointed.fill"
        case .photos: return "photo.on.rectangle.angled"
        case .video: return "film.fill"
        case .audio: return "music.note"
        case .documents: return "doc.text.fill"
        case .finance: return "banknote.fill"
        case .work: return "briefcase.fill"
        case .study: return "book.closed.fill"
        case .archive: return "archivebox.fill"
        case .travel: return "airplane"
        case .gaming: return "gamecontroller.fill"
        case .food: return "fork.knife"
        case .fitness: return "figure.run"
        case .personal: return "heart.fill"
        case .other: return "folder.fill"
        }
    }

    var primaryColorHex: UInt32 {
        switch self {
        case .developer: return 0x4F46E5
        case .design: return 0xEC4899
        case .photos: return 0x8B5CF6
        case .video: return 0xE11D48
        case .audio: return 0xF97316
        case .documents: return 0x0EA5E9
        case .finance: return 0x10B981
        case .work: return 0x334155
        case .study: return 0x0D9488
        case .archive: return 0x64748B
        case .travel: return 0x06B6D4
        case .gaming: return 0x7C3AED
        case .food: return 0xD97706
        case .fitness: return 0x22C55E
        case .personal: return 0xF43F5E
        case .other: return 0x3B82F6
        }
    }

    var secondaryColorHex: UInt32 {
        switch self {
        case .developer: return 0x1E1B4B
        case .design: return 0x9D174D
        case .photos: return 0x4C1D95
        case .video: return 0x881337
        case .audio: return 0xC2410C
        case .documents: return 0x0369A1
        case .finance: return 0x047857
        case .work: return 0x0F172A
        case .study: return 0x115E59
        case .archive: return 0x334155
        case .travel: return 0x0E7490
        case .gaming: return 0x4338CA
        case .food: return 0x92400E
        case .fitness: return 0x15803D
        case .personal: return 0xBE123C
        case .other: return 0x1D4ED8
        }
    }

    var preferredIconIDs: [String] {
        switch self {
        case .developer: return ["ft-code", "ft-git", "ft-terminal", "ft-web-dashboard", "ft-database", "ft-ai-ml", "dev-git", "minimal-code"]
        case .design: return ["ft-design", "ft-ui-mockups", "ft-branding", "ft-fonts-assets", "minimal-design", "creator-thumbnails"]
        case .photos: return ["ft-photos", "ft-camera-raw", "ft-screenshots", "creator-photo", "retro-polaroid"]
        case .video: return ["ft-videos", "ft-video-edit", "ft-recordings", "creator-video", "creator-assets"]
        case .audio: return ["ft-music", "ft-podcasts", "ft-audio-sfx", "creator-audio", "creator-music"]
        case .documents: return ["ft-documents", "ft-notes", "ft-guides", "ft-spreadsheets", "minimal-documents", "minimal-notes"]
        case .finance: return ["ft-finance", "ft-invoices", "ft-taxes", "ft-investments", "work-finance", "work-invoices"]
        case .work: return ["ft-work", "ft-clients", "ft-meetings", "ft-contracts", "work-briefcase", "work-meetings"]
        case .study: return ["ft-books", "ft-courses", "ft-research", "study-lectures", "study-notes"]
        case .archive: return ["ft-archives", "ft-zips", "ft-installers", "ft-backups", "ft-downloads", "minimal-archive"]
        case .travel: return ["ft-travel", "ft-maps", "travel-passport", "travel-flights"]
        case .gaming: return ["ft-gaming", "ft-saves-mods", "game-rgb", "game-rpg"]
        case .food: return ["ft-recipes", "ft-coffee-tea", "food-recipes", "food-coffee"]
        case .fitness: return ["ft-fitness", "ft-health", "fit-gym", "fit-running"]
        case .personal: return ["ft-home", "ft-events", "ft-important", "style-journal", "wed-rings"]
        case .other: return ["ft-important", "minimal-slate", "minimal-sandstone", "minimal-paper"]
        }
    }

    var preferredPackIDs: [String] {
        switch self {
        case .developer: return ["pack-folder-types", "pack-developer", "pack-minimal"]
        case .design: return ["pack-folder-types", "pack-creator", "pack-aesthetic", "pack-minimal"]
        case .photos: return ["pack-folder-types", "pack-creator", "pack-aesthetic", "pack-retro-tech"]
        case .video: return ["pack-folder-types", "pack-creator", "pack-retro-tech"]
        case .audio: return ["pack-folder-types", "pack-creator", "pack-retro-tech", "pack-aesthetic"]
        case .documents: return ["pack-folder-types", "pack-minimal", "pack-paper-craft"]
        case .finance: return ["pack-folder-types", "pack-work-office", "pack-minimal"]
        case .work: return ["pack-folder-types", "pack-work-office", "pack-minimal"]
        case .study: return ["pack-folder-types", "pack-student", "pack-minimal"]
        case .archive: return ["pack-folder-types", "pack-minimal", "pack-paper-craft"]
        case .travel: return ["pack-folder-types", "pack-travel-rides"]
        case .gaming: return ["pack-folder-types", "pack-gaming", "pack-retro-tech"]
        case .food: return ["pack-folder-types", "pack-food-kitchen"]
        case .fitness: return ["pack-folder-types", "pack-fitness-sports"]
        case .personal: return ["pack-folder-types", "pack-style-self", "pack-cute-pastel", "pack-minimal"]
        case .other: return ["pack-folder-types", "pack-minimal", "pack-gradient"]
        }
    }
}

enum BulkClassificationSource: String, Sendable {
    case appleIntelligence
    case folderName
    case smartRules
    case manual

    var label: String {
        switch self {
        case .appleIntelligence: return "AI"
        case .folderName: return "Name"
        case .smartRules: return "Rule"
        case .manual: return "Manual"
        }
    }

    var symbol: String {
        switch self {
        case .appleIntelligence: return "apple.intelligence"
        case .folderName: return "textformat"
        case .smartRules: return "wand.and.rays"
        case .manual: return "hand.tap"
        }
    }
}

enum BulkIconSourceMode: String, CaseIterable, Identifiable, Sendable {
    case generatedSet = "Cohesive Set"
    case readyLibrary = "Ready Library"
    case fullCatalog = "All Packs"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .generatedSet: return "Procedural SF Symbol folders (custom textures)"
        case .readyLibrary: return "Folder Types, Minimal & downloaded icons (instant)"
        case .fullCatalog: return "Match all 370 catalog icons (download if needed)"
        }
    }

    var symbol: String {
        switch self {
        case .generatedSet: return "paintpalette.fill"
        case .readyLibrary: return "square.grid.2x2.fill"
        case .fullCatalog: return "shippingbox.fill"
        }
    }
}

struct FirstLevelFolderSnapshot: Identifiable, Hashable, Sendable {
    let id: String
    let url: URL
    let name: String
    let directItemCount: Int
    let topExtensions: [String]
    let sampleFileNames: [String]
    let hasExistingCustomIcon: Bool
    let isValid: Bool
    let validationMessage: String?

    var contentsSummary: String {
        if directItemCount == 0 {
            return "Empty folder"
        }
        let itemLabel = directItemCount == 1 ? "1 item" : "\(directItemCount) items"
        if topExtensions.isEmpty {
            return itemLabel
        }
        return "\(itemLabel) · \(topExtensions.prefix(4).joined(separator: ", "))"
    }
}

enum BulkIconChoice: Hashable, Sendable {
    case inherit
    case generated
    case preset(String)
    case library(String)
}

struct BulkFolderIconPreset: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let category: BulkFolderCategory
    let sfSymbol: String
    let primaryColorHex: UInt32
    let secondaryColorHex: UInt32
    let tags: [String]
}

struct BulkFolderPlanItem: Identifiable, Sendable {
    var id: String { snapshot.id }
    let snapshot: FirstLevelFolderSnapshot
    var isSelected: Bool
    var category: BulkFolderCategory
    var confidence: Double
    var source: BulkClassificationSource
    var reason: String
    var assignedIconID: String?
    var assignedPresetID: String?
    var iconChoice: BulkIconChoice = .inherit
}

struct FolderActionResult: Identifiable, Sendable {
    let id = UUID()
    let folderName: String
    let folderPath: String
    let succeeded: Bool
    let message: String
}

struct ResolvedFolderInfo: Sendable {
    let url: URL
    let status: FolderItemStatus
    let refreshedBookmark: Data?
    let note: String?
}

struct CatalogManifest: Codable, Sendable {
    struct PackDTO: Codable, Sendable {
        let id: String
        let name: String
        let description: String
        let coverImagePath: String
        let sortOrder: Int
        let isBundled: Bool?
        let downloadURL: String?
        let downloadSizeBytes: Int?
        let sha256: String?
    }

    struct IconDTO: Codable, Sendable {
        let id: String
        let name: String
        let category: String
        let packID: String
        let imagePath: String
        let previewImagePath: String?
        let tags: [String]?
    }

    let version: Int
    let packs: [PackDTO]
    let icons: [IconDTO]
}

enum UpdateEdition: String, Codable, Sendable {
    case slim
    case full
}

struct UpdatePayload: Equatable, Sendable {
    let version: String
    let notes: String
    let edition: UpdateEdition
    let dmgURL: URL?
    let zipURL: URL?
    let zipSHA256: String?
    let zipSizeBytes: Int64?

    /// True only when an HTTPS zip archive and a valid 64-hex SHA-256 checksum are both present.
    var supportsInAppUpdate: Bool {
        guard let zipURL, zipURL.scheme?.lowercased() == "https",
              let zipSHA256, zipSHA256.count == 64,
              zipSHA256.allSatisfy({ $0.isHexDigit }) else {
            return false
        }
        return true
    }

    var fallbackDownloadURL: URL? {
        dmgURL ?? zipURL
    }
}

struct UpdateCheckResult: Sendable {
    enum State: Sendable {
        case upToDate(currentVersion: String)
        case updateAvailable(UpdatePayload)
        case notConfigured
        case failed(String)
    }

    let state: State
    let checkedAt: Date
}
