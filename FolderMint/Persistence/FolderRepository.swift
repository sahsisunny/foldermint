import Foundation
import SwiftData

@MainActor
final class FolderRepository {
    let modelContext: ModelContext
    let storagePaths: StoragePaths
    let bundle: Bundle

    init(
        modelContext: ModelContext,
        storagePaths: StoragePaths = .defaultApplicationSupport(),
        bundle: Bundle = .main
    ) {
        self.modelContext = modelContext
        self.storagePaths = storagePaths
        self.bundle = bundle
        try? storagePaths.ensureDirectoriesExist()
    }

    // MARK: - Seeding

    func seedBundledCatalogIfNeeded() {
        guard let manifestURL = bundle.resourceURL?.appendingPathComponent("IconPacks/catalog.json"),
              let data = try? Data(contentsOf: manifestURL),
              let manifest = try? JSONDecoder().decode(CatalogManifest.self, from: data) else {
            return
        }

        let existingPacks = (try? modelContext.fetch(FetchDescriptor<IconPack>())) ?? []
        var packsByID = Dictionary(uniqueKeysWithValues: existingPacks.map { ($0.id, $0) })

        for p in manifest.packs {
            if let existing = packsByID[p.id] {
                existing.name = p.name
                existing.packDescription = p.description
                existing.coverImagePath = p.coverImagePath
                existing.sortOrder = p.sortOrder
                existing.isBundled = p.isBundled ?? true
                existing.downloadURL = p.downloadURL
                existing.downloadSizeBytes = p.downloadSizeBytes
                existing.sha256 = p.sha256
            } else {
                let created = IconPack(
                    id: p.id,
                    name: p.name,
                    packDescription: p.description,
                    coverImagePath: p.coverImagePath,
                    sortOrder: p.sortOrder,
                    isBundled: p.isBundled ?? true,
                    downloadURL: p.downloadURL,
                    downloadSizeBytes: p.downloadSizeBytes,
                    sha256: p.sha256
                )
                modelContext.insert(created)
                packsByID[p.id] = created
            }
        }

        let existingIcons = (try? modelContext.fetch(FetchDescriptor<FolderIcon>())) ?? []
        var iconsByID = Dictionary(uniqueKeysWithValues: existingIcons.map { ($0.id, $0) })

        for icon in manifest.icons {
            let pack = packsByID[icon.packID]
            if let existing = iconsByID[icon.id] {
                existing.name = icon.name
                existing.category = icon.category
                existing.imagePath = icon.imagePath
                existing.previewImagePath = icon.previewImagePath
                existing.tags = icon.tags ?? []
                existing.packID = icon.packID
                existing.pack = pack
            } else {
                let created = FolderIcon(
                    id: icon.id,
                    name: icon.name,
                    category: icon.category,
                    imagePath: icon.imagePath,
                    previewImagePath: icon.previewImagePath,
                    tags: icon.tags ?? [],
                    isFavorite: false,
                    isImported: false,
                    createdAt: Date(),
                    lastUsedAt: nil,
                    packID: icon.packID,
                    pack: pack
                )
                modelContext.insert(created)
                iconsByID[icon.id] = created
            }
        }

        // Refresh previously applied bundled icon paths (e.g. PNG -> WebP migration) so Recent Folders thumbnails stay live.
        let existingItems = (try? modelContext.fetch(FetchDescriptor<FolderItem>())) ?? []
        for item in existingItems {
            if let iconID = item.appliedIconID,
               let icon = iconsByID[iconID],
               !icon.isImported,
               let resolved = storagePaths.resolveIconURL(imagePath: icon.imagePath, isImported: false, bundle: bundle),
               item.appliedImagePath != resolved.path {
                item.appliedImagePath = resolved.path
            }
        }

        let validIconIDs = Set(manifest.icons.map(\.id))
        let validPackIDs = Set(manifest.packs.map(\.id))

        // Remove obsolete bundled icons (never touch user-created/imported custom icons).
        for existing in existingIcons where !existing.isImported && !validIconIDs.contains(existing.id) {
            modelContext.delete(existing)
        }

        // Remove obsolete merged/empty packs.
        for existing in existingPacks where !validPackIDs.contains(existing.id) {
            modelContext.delete(existing)
        }

        try? modelContext.save()
    }

    // MARK: - Queries

    func fetchPacks() -> [IconPack] {
        let descriptor = FetchDescriptor<IconPack>(sortBy: [SortDescriptor(\.sortOrder)])
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func fetchIcons() -> [FolderIcon] {
        let descriptor = FetchDescriptor<FolderIcon>(sortBy: [SortDescriptor(\.createdAt, order: .forward)])
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func fetchFavorites() -> [FolderIcon] {
        let descriptor = FetchDescriptor<FolderIcon>(
            predicate: #Predicate { $0.isFavorite },
            sortBy: [SortDescriptor(\.name)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func fetchRecentlyUsedIcons(limit: Int = 20) -> [FolderIcon] {
        let all = fetchIcons()
        return all
            .filter { $0.lastUsedAt != nil }
            .sorted { ($0.lastUsedAt ?? .distantPast) > ($1.lastUsedAt ?? .distantPast) }
            .prefix(limit)
            .map { $0 }
    }

    func fetchFolderItems() -> [FolderItem] {
        let descriptor = FetchDescriptor<FolderItem>(sortBy: [SortDescriptor(\.customizedAt, order: .reverse)])
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    // MARK: - Icons

    func addImportedIcon(name: String, savedURL: URL) -> FolderIcon {
        addCustomIcon(name: name, subtype: CustomIconKind.image.rawValue, savedURL: savedURL)
    }

    func addCustomIcon(name: String, subtype: String, savedURL: URL) -> FolderIcon {
        let icon = FolderIcon(
            id: "custom-\(UUID().uuidString)",
            name: name,
            category: "Custom",
            imagePath: savedURL.path,
            isFavorite: false,
            isImported: true,
            customSubtype: subtype,
            createdAt: Date(),
            lastUsedAt: nil,
            packID: nil,
            pack: nil
        )
        modelContext.insert(icon)
        try? modelContext.save()
        return icon
    }

    func duplicateCustomIcon(_ icon: FolderIcon) -> FolderIcon? {
        guard icon.isImported else { return nil }
        let srcURL = URL(fileURLWithPath: icon.imagePath)
        let destURL = storagePaths.importsURL.appendingPathComponent("\(UUID().uuidString).png")
        do {
            try storagePaths.ensureDirectoriesExist()
            try FileManager.default.copyItem(at: srcURL, to: destURL)
            return addCustomIcon(
                name: "\(icon.name) Copy",
                subtype: icon.customSubtype ?? CustomIconKind.image.rawValue,
                savedURL: destURL
            )
        } catch {
            return nil
        }
    }

    func toggleFavorite(_ icon: FolderIcon) {
        icon.isFavorite.toggle()
        try? modelContext.save()
    }

    func markIconUsed(_ icon: FolderIcon) {
        icon.lastUsedAt = Date()
        try? modelContext.save()
    }

    func deleteImportedIcon(_ icon: FolderIcon) {
        guard icon.isImported else { return }
        try? FileManager.default.removeItem(atPath: icon.imagePath)
        modelContext.delete(icon)
        try? modelContext.save()
    }

    // MARK: - Folder Items

    /// Creates or updates a record ONLY after applying an icon has succeeded.
    /// Preserves the *original* backup when re-customising a folder that already has a tracked record!
    func recordSuccessfulApply(
        folderURL: URL,
        bookmark: Data?,
        appliedIcon: FolderIcon,
        resolvedIconURL: URL,
        hadPreviousCustomIcon: Bool,
        newBackupURL: URL?
    ) -> FolderItem {
        recordSuccessfulApplyRecord(
            folderURL: folderURL,
            bookmark: bookmark,
            appliedIconID: appliedIcon.id,
            appliedIcon: appliedIcon,
            resolvedIconURL: resolvedIconURL,
            hadPreviousCustomIcon: hadPreviousCustomIcon,
            newBackupURL: newBackupURL
        )
    }

    func recordSuccessfulBulkApply(
        folderURL: URL,
        bookmark: Data?,
        appliedIcon: FolderIcon?,
        resolvedIconURL: URL,
        hadPreviousCustomIcon: Bool,
        newBackupURL: URL?
    ) -> FolderItem {
        recordSuccessfulApplyRecord(
            folderURL: folderURL,
            bookmark: bookmark,
            appliedIconID: appliedIcon?.id,
            appliedIcon: appliedIcon,
            resolvedIconURL: resolvedIconURL,
            hadPreviousCustomIcon: hadPreviousCustomIcon,
            newBackupURL: newBackupURL
        )
    }

    private func recordSuccessfulApplyRecord(
        folderURL: URL,
        bookmark: Data?,
        appliedIconID: String?,
        appliedIcon: FolderIcon?,
        resolvedIconURL: URL,
        hadPreviousCustomIcon: Bool,
        newBackupURL: URL?
    ) -> FolderItem {
        let path = folderURL.standardizedFileURL.path
        let existing = fetchFolderItems().first { $0.folderPath == path }

        if let existing {
            // Preserve the original pre-FolderMint backup state on re-apply.
            if let newBackupURL {
                try? FileManager.default.removeItem(at: newBackupURL)
            }
            existing.folderName = folderURL.lastPathComponent
            existing.folderPath = path
            existing.bookmark = bookmark ?? existing.bookmark
            existing.appliedIconID = appliedIconID
            existing.appliedImagePath = resolvedIconURL.path
            existing.customizedAt = Date()
            existing.status = .active
            existing.lastError = nil
            appliedIcon?.lastUsedAt = Date()
            try? modelContext.save()
            return existing
        } else {
            let item = FolderItem(
                folderName: folderURL.lastPathComponent,
                folderPath: path,
                bookmark: bookmark,
                appliedIconID: appliedIconID,
                appliedImagePath: resolvedIconURL.path,
                previousIconPath: newBackupURL?.path,
                hadPreviousCustomIcon: hadPreviousCustomIcon,
                customizedAt: Date(),
                status: .active,
                lastError: nil
            )
            modelContext.insert(item)
            appliedIcon?.lastUsedAt = Date()
            try? modelContext.save()
            return item
        }
    }

    func markRestoreFailed(_ item: FolderItem, errorMessage: String) {
        item.status = .failedRestore
        item.lastError = errorMessage
        try? modelContext.save()
    }

    func removeFolderRecord(_ item: FolderItem, deleteBackup: Bool = true) {
        if deleteBackup, let path = item.previousIconPath {
            try? FileManager.default.removeItem(atPath: path)
        }
        modelContext.delete(item)
        try? modelContext.save()
    }

    func refreshStatuses(using folderManager: FolderManager) {
        let items = fetchFolderItems()
        var changed = false
        for item in items {
            let info = folderManager.resolveFolder(bookmark: item.bookmark, fallbackPath: item.folderPath)
            if info.status == .missing {
                if item.status != .missing && item.status != .failedRestore {
                    item.status = .missing
                    item.lastError = info.note
                    changed = true
                }
            } else {
                if info.url.path != item.folderPath {
                    item.folderPath = info.url.path
                    item.folderName = info.url.lastPathComponent
                    item.status = .moved
                    item.lastError = info.note
                    changed = true
                } else if item.status == .missing {
                    item.status = .active
                    item.lastError = nil
                    changed = true
                }
                if let refreshed = info.refreshedBookmark {
                    item.bookmark = refreshed
                    changed = true
                }
            }
        }
        if changed {
            try? modelContext.save()
        }
    }

    func clearHistoryAndBackups() {
        let items = fetchFolderItems()
        for item in items {
            if let path = item.previousIconPath {
                try? FileManager.default.removeItem(atPath: path)
            }
            modelContext.delete(item)
        }
        // Clean any leftover orphaned backup files.
        let fm = FileManager.default
        if let files = try? fm.contentsOfDirectory(at: storagePaths.backupsURL, includingPropertiesForKeys: nil) {
            for file in files {
                try? fm.removeItem(at: file)
            }
        }
        try? modelContext.save()
    }
}
