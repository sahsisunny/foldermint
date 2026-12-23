import Foundation

enum AppConfig {
    static let appName = "FolderMint"
    static let tagline = "Make every folder yours."
    static let supportFolderName = "FolderMint"
    static let legacySupportFolderName = "Folder Studio"

    static var versionString: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }

    static var buildString: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }

    static let developerName = "Sunny Sahsi"
    static let developerWebsiteURL = URL(string: "https://sunnysahsi.com")!
    static let developerWebsiteDisplayLabel = "sunnysahsi.com"
    static let developerGitHubURL = URL(string: "https://github.com/sahsisunny")!
    static let developerTwitterURL = URL(string: "https://twitter.com/sahsisunny")!
    static let developerEmailURL = URL(string: "mailto:sahsisunny@gmail.com")!

    /// Production website & utility endpoints.
    static let websiteURL = URL(string: "https://foldermint.sunnysahsi.com")!
    static let websiteDisplayLabel = "foldermint.sunnysahsi.com"
    static let downloadPageURL = URL(string: "https://foldermint.sunnysahsi.com/download")!
    static let changelogURL = URL(string: "https://foldermint.sunnysahsi.com/changelog")!
    static let supportURL = URL(string: "https://foldermint.sunnysahsi.com/support")!
    static let privacyPolicyURL = URL(string: "https://foldermint.sunnysahsi.com/privacy")!
    static let termsURL = URL(string: "https://foldermint.sunnysahsi.com/terms")!
    static let repositoryURL: URL? = URL(string: "https://github.com/sahsisunny/foldermint")
    static let updateFeedURL: URL? = URL(string: "https://foldermint.sunnysahsi.com/update-manifest.json")
    static let privacySummary = "FolderMint keeps all folder names, paths, bookmarks, imported images, and icon backups on this Mac. No analytics or crash reports are collected."

    static let maxImportFileSizeBytes: Int = 25 * 1024 * 1024
    static let maxImportPixelDimension: Int = 12_000
    static let targetIconPixelSize: Int = 1024
}

struct StoragePaths: Sendable {
    let rootURL: URL
    let backupsURL: URL
    let importsURL: URL
    let thumbnailsURL: URL
    let downloadedPacksURL: URL

    init(rootURL: URL) {
        self.rootURL = rootURL
        self.backupsURL = rootURL.appendingPathComponent("Backups", isDirectory: true)
        self.importsURL = rootURL.appendingPathComponent("Imports", isDirectory: true)
        self.thumbnailsURL = rootURL.appendingPathComponent("Thumbnails", isDirectory: true)
        self.downloadedPacksURL = rootURL.appendingPathComponent("DownloadedPacks", isDirectory: true)
    }

    static func defaultApplicationSupport() -> StoragePaths {
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support", isDirectory: true)
        return StoragePaths(rootURL: appSupport.appendingPathComponent(AppConfig.supportFolderName, isDirectory: true))
    }

    /// One-time non-destructive migration from pre-rebrand `Folder Studio` data into `FolderMint`.
    static func migrateLegacyFolderStudioStoreIfNeeded(to destination: StoragePaths) {
        let fm = FileManager.default
        guard !fm.fileExists(atPath: destination.rootURL.path) else { return }
        let legacyRoot = destination.rootURL
            .deletingLastPathComponent()
            .appendingPathComponent(AppConfig.legacySupportFolderName, isDirectory: true)
        guard fm.fileExists(atPath: legacyRoot.path) else { return }

        do {
            try fm.copyItem(at: legacyRoot, to: destination.rootURL)
            for suffix in ["", "-shm", "-wal"] {
                let oldStore = destination.rootURL.appendingPathComponent("FolderStudio.store\(suffix)")
                let newStore = destination.rootURL.appendingPathComponent("FolderMint.store\(suffix)")
                if fm.fileExists(atPath: oldStore.path) && !fm.fileExists(atPath: newStore.path) {
                    try fm.moveItem(at: oldStore, to: newStore)
                }
            }
        } catch {
            // Never block launch if legacy data copy fails; original folder remains untouched.
        }
    }

    func ensureDirectoriesExist() throws {
        let fm = FileManager.default
        for dir in [rootURL, backupsURL, importsURL, thumbnailsURL, downloadedPacksURL] {
            if !fm.fileExists(atPath: dir.path) {
                try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            }
        }
    }

    func resolveIconURL(imagePath: String, isImported: Bool, bundle: Bundle = .main) -> URL? {
        if isImported {
            let url = URL(fileURLWithPath: imagePath)
            if FileManager.default.fileExists(atPath: url.path) {
                return url
            }
            let relativeCandidate = importsURL.appendingPathComponent(imagePath)
            return FileManager.default.fileExists(atPath: relativeCandidate.path) ? relativeCandidate : nil
        }

        if let resURL = bundle.resourceURL {
            let full = resURL.appendingPathComponent(imagePath)
            if FileManager.default.fileExists(atPath: full.path) {
                return full
            }
        }
        let downloaded = downloadedPacksURL.appendingPathComponent(imagePath)
        if FileManager.default.fileExists(atPath: downloaded.path) {
            return downloaded
        }
        return nil
    }
}

enum DefaultsKey {
    static let appearance = "foldermint.appearance"
    static let hasCompletedOnboarding = "foldermint.hasCompletedOnboarding"
}
