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
        case .monogram: return "Text label (1–4 chars)"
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

    var id: String {
        switch self {
        case .previewApply(let icon, _): return "preview-\(icon.id)"
        case .customCreator(let payload): return "custom-\(payload.id.uuidString)"
        case .aiGenerator: return "ai-generator"
        }
    }

    var sidebarActionID: String {
        switch self {
        case .previewApply: return "chooseFolders"
        case .customCreator: return "createCustom"
        case .aiGenerator: return "aiGenerate"
        }
    }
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
    }

    let version: Int
    let packs: [PackDTO]
    let icons: [IconDTO]
}

struct UpdateCheckResult: Sendable {
    enum State: Sendable {
        case upToDate(currentVersion: String)
        case updateAvailable(version: String, notes: String, downloadURL: URL)
        case notConfigured
        case failed(String)
    }

    let state: State
    let checkedAt: Date
}
